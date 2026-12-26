{ pkgs, src }:

let
  # Build the Linux packet-queue binding against a supported interpreter.
  # Re-generate the C extension with current Cython rather than using the
  # generated C file from the 2023 source distribution.
  py = pkgs.python312Packages;
  netfilterqueue = py.buildPythonPackage {
    pname = "netfilterqueue";
    version = "1.1.0";
    pyproject = true;
    src = pkgs.fetchPypi {
      pname = "NetfilterQueue";
      version = "1.1.0";
      sha256 = "e30eff999325617f54bd95b3d8d3353214cc77b5e3188f90ec3a6f6288888d72";
    };
    build-system = [ py.setuptools py.wheel py.cython ];
    buildInputs = [ pkgs.libnetfilter_queue pkgs.libnfnetlink pkgs.libmnl ];
    postPatch = ''
      rm -f netfilterqueue/_impl.c
      # The old signature incorrectly returned int*; current Cython checks
      # callback signatures and exception specifications.
      substituteInPlace netfilterqueue/_impl.pxd \
        --replace-fail 'ctypedef int *nfq_callback(' 'ctypedef int nfq_callback(' \
        --replace-fail 'nfq_data *nfad, void *data)' 'nfq_data *nfad, void *data) except -1'
    '';
    # Upstream tests bind NFQUEUE and mutate iptables. Those need an isolated
    # VM with CAP_NET_ADMIN, not the unprivileged Nix builder.
    doCheck = false;
    pythonImportsCheck = [ "netfilterqueue" ];
  };
in
py.buildPythonApplication {
  pname = "fakenet-ng";
  version = "3.5";
  inherit src;
  pyproject = true;
  build-system = [ py.setuptools py.wheel ];
  dependencies = with py; [
    dpkt dnslib netifaces pyftpdlib cryptography pyopenssl jinja2
    netfilterqueue
  ];
  nativeBuildInputs = [ pkgs.makeWrapper ];
  makeWrapperArgs = [
    "--prefix" "PATH" ":" (pkgs.lib.makeBinPath [ pkgs.iptables pkgs.nettools pkgs.iproute2 ])
  ];
  postPatch = ''
    ${py.python.interpreter} ${./patch-fakenet.py}
  '';
  # Offline checks: exercise the real default configuration parser, Linux
  # binding imports and TLS certificate generation, without packet diversion.
  doCheck = true;
  checkPhase = ''
    runHook preCheck
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    ${py.python.interpreter} - <<'PY'
from fakenet.fakenet import Fakenet
from fakenet.diverters.linux import Diverter
from fakenet.listeners.ssl_utils import SSLWrapper
from netfilterqueue import NetfilterQueue
from pathlib import Path
import ssl

fn = Fakenet()
fn.parse_config("")
assert fn.listeners_config
wrapper = SSLWrapper({"networkmode": "multihost",
                      "static_ca": "No", "cert_dir": "configs/temp_certs"})
assert Path(wrapper.ca_cert).is_file()
cert, key = wrapper.create_cert("example.invalid", wrapper.ca_cert, wrapper.ca_key)
assert Path(cert).is_file() and Path(key).is_file()
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain(cert, key)
PY
    runHook postCheck
  '';
  # Retain the upstream command and provide a matching flake/app name.
  postInstall = ''
    test -f "$out/${py.python.sitePackages}/fakenet/configs/default.ini"
    test -d "$out/${py.python.sitePackages}/fakenet/defaultFiles"
    ln -s fakenet "$out/bin/fakenet-ng"
  '';
  meta = {
    description = "FakeNet-NG dynamic network traffic simulator for malware analysis";
    homepage = "https://github.com/mandiant/flare-fakenet-ng";
    license = pkgs.lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "fakenet";
  };
}
