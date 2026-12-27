{ pkgs, src, sogen }:

pkgs.python3Packages.buildPythonApplication {
  pname = "sogen-dbg";
  version = "0.1.0-unstable-2026-12-26";
  pyproject = true;
  inherit src;

  build-system = with pkgs.python3Packages; [ setuptools ];
  dependencies = with pkgs.python3Packages; [ capstone pyside6 ];
  nativeBuildInputs = with pkgs; [ qt6.wrapQtAppsHook copyDesktopItems ];
  buildInputs = with pkgs.qt6; [ qtbase qtwayland ];

  # Use our pinned native analyzer even when the standalone Sogen CLI is
  # not installed in the user's profile. Explicit user overrides still work.
  postPatch = ''
    substituteInPlace src/sogen_dbg/ui.py \
      --replace-fail 'QLineEdit("analyzer")' 'QLineEdit("${sogen}/bin/sogen-analyzer")'
    substituteInPlace src/sogen_dbg/cli.py \
      --replace-fail 'default="analyzer"' 'default="${sogen}/bin/sogen-analyzer"'
  '';

  # These entry points are Python scripts, so merge Qt's plugin arguments
  # into the Python wrapper rather than relying on the ELF-only Qt hook.
  dontWrapQtApps = true;
  preFixup = ''
    makeWrapperArgs+=("''${qtWrapperArgs[@]}")
  '';

  desktopItems = [
    (pkgs.makeDesktopItem {
      name = "sogen-dbg";
      desktopName = "Sogen Debugger";
      comment = "Windows user-mode debugger for Sogen";
      exec = "sogen-dbg";
      icon = "applications-development";
      categories = [ "Development" "Debugger" ];
      terminal = false;
    })
  ];

  nativeCheckInputs = with pkgs.python3Packages; [ pytestCheckHook ];
  preCheck = ''
    export HOME="$(mktemp -d)"
    export QT_QPA_PLATFORM=offscreen
    export QT_PLUGIN_PATH="${pkgs.qt6.qtbase}/${pkgs.qt6.qtbase.qtPluginPrefix}"
    export PYTHONPATH="$PWD/src''${PYTHONPATH:+:$PYTHONPATH}"
  '';
  # The upstream live tests need a separately prepared Windows root and
  # compiled PE fixtures, which are not available in the Nix build sandbox.
  disabledTestPaths = [ "tests/test_live_sogen.py" ];
  pythonImportsCheck = [ "sogen_dbg.cli" "sogen_dbg.ui" ];

  meta = {
    description = "Qt and headless JSONL debugger for the Sogen emulator";
    homepage = "https://github.com/JavelinXIX/sogen-dbg";
    platforms = [ "x86_64-linux" ];
    mainProgram = "sogen-dbg";
  };
}
