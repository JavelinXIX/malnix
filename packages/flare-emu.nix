{ python3Packages, src }:

python3Packages.buildPythonPackage {
  pname = "flare-emu";
  version = "unstable-1d24316";
  inherit src;

  # Upstream provides standalone Python modules, not a setup.py/pyproject.
  format = "other";
  dontBuild = true;
  dependencies = [ python3Packages.unicorn ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/${python3Packages.python.sitePackages}"
    install -m 644 flare_emu*.py "$out/${python3Packages.python.sitePackages}/"
    runHook postInstall
  '';

  # The Ghidra backend itself needs a running PyGhidra interpreter.
  pythonImportsCheck = [ "flare_emu" ];
}
