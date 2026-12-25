{ pkgs, legacyPkgs, ghidra }:
{ src ? null }:

let
  python = legacyPkgs.python310;
  py = python.pkgs;
  wheel = pname: version: platform: sha256: py.buildPythonPackage {
    inherit pname version;
    format = "wheel";
    src = legacyPkgs.fetchPypi {
      inherit pname version platform sha256;
      format = "wheel";
      dist = "cp310";
      python = "cp310";
      abi = "cp310";
    };
    nativeBuildInputs = [ legacyPkgs.autoPatchelfHook ];
    buildInputs = [ legacyPkgs.stdenv.cc.cc.lib ] ++ pkgs.lib.optionals (pname == "sogen") (
      map pkgs.lib.getLib (with legacyPkgs; [
        openxr-loader vulkan-loader dbus udev liburing libglvnd
        alsa-lib libjack2 pipewire libpulseaudio sndio
        xorg.libXtst xorg.libXScrnSaver xorg.libXrandr xorg.libXfixes
        xorg.libXi xorg.libXcursor xorg.libXext xorg.libX11
        libdrm libdecor libxkbcommon wayland
      ])
    );
    # The wheel includes SDL and Steam integration that probe these optional
    # legacy/proprietary drivers at runtime. They are not required for headless analysis.
    autoPatchelfIgnoreMissingDeps = pkgs.lib.optionals (pname == "sogen") [
      "libsteam_api.so"
      "libGLES_CM.so.1"
      "libsndio.so.7"
    ];
    dependencies = pkgs.lib.optional (pname == "jpype1") py.packaging;
    doCheck = false;
    pythonImportsCheck = [ (if pname == "jpype1" then "jpype" else pname) ];
  };
  sogen = wheel "sogen" "0.0.1.dev7832" "manylinux_2_38_x86_64"
    "da53b0d10e520815473db2ad67edb0321db6f5764107dfcd15de1d9635f81c6c";
  jpype = wheel "jpype1" "1.5.2" "manylinux_2_17_x86_64.manylinux2014_x86_64"
    "cdca93cc74f8db1f604d2ea6adb764dec4dec68528f1ee68308fa3d524095739";
  pyghidra = py.buildPythonPackage rec {
    pname = "pyghidra";
    version = "3.2.0";
    pyproject = true;
    src = legacyPkgs.fetchPypi {
      inherit pname version;
      hash = "sha256-EihZeU4xOUf4dci9GAerY4a5Zk0ayfGB9r8/rmoYPY4=";
    };
    build-system = [ py.setuptools ];
    pythonRelaxDeps = [ "jpype1" ];
    dependencies = [ jpype py.packaging py.typing-extensions ];
    doCheck = false;
    pythonImportsCheck = [ "pyghidra" ];
  };
  helper = py.buildPythonPackage {
    pname = "sogen-emu";
    version = "0.1.0.dev0";
    inherit src;
    pyproject = true;
    build-system = [ py.setuptools ];
    dependencies = [ pyghidra sogen jpype ];
    nativeCheckInputs = [ py.pytest ];
    checkPhase = ''
      runHook preCheck
      python -m unittest discover -s tests -v
      runHook postCheck
    '';
    pythonImportsCheck = [ "sogen_emu" ];
  };
  env = python.withPackages (_: [ sogen jpype pyghidra ] ++ pkgs.lib.optional (src != null) helper);
  javaHome = legacyPkgs.openjdk25.home or "${legacyPkgs.openjdk25}/lib/openjdk";
in
pkgs.runCommand (if src == null then "malnix-sogen-python" else "malnix-sogen-emu") {
  nativeBuildInputs = [ pkgs.makeWrapper ];
  meta.mainProgram = "malnix-sogen-python";
} ''
  mkdir -p "$out/bin"
  makeWrapper ${env}/bin/python "$out/bin/malnix-sogen-python" \
    --set GHIDRA_INSTALL_DIR "${ghidra}/lib/ghidra" \
    --set JAVA_HOME_OVERRIDE "${javaHome}" \
    --prefix PATH : "${legacyPkgs.openjdk25}/bin"
  makeWrapper "$out/bin/malnix-sogen-python" "$out/bin/malnix-sogen-pyghidra" \
    --add-flags "-m pyghidra"
''
