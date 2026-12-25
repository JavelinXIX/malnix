{ pkgs }:

pkgs.clangStdenv.mkDerivation {
  pname = "sogen";
  version = "0.0.1.dev7832";
  src = pkgs.fetchPypi {
    pname = "sogen";
    version = "0.0.1.dev7832";
    sha256 = "873b4d234b4310bdd098127a1ef9f05141a8d58275abe26b77f986d109697f1e";
  };
  nativeBuildInputs = with pkgs; [ cmake ninja python3 pkg-config git perl ];
  cmakeFlags = [
    "-DSOGEN_BUILD_ID=6c397de19cb6710ff9d6677d239aed55a8865be1"
    "-DSOGEN_BUILD_TOOLS=ON"
    "-DSOGEN_BUILD_STATIC=ON"
    "-DSOGEN_ENABLE_PYTHON_BINDINGS=OFF"
    "-DSOGEN_ENABLE_RUST_CODE=OFF"
    "-DSOGEN_ENABLE_SDL3=OFF"
    "-DSOGEN_ENABLE_STEAM=OFF"
    "-DSOGEN_ENABLE_SYMBOLS=OFF"
    "-DSOGEN_ENABLE_REFLECTION=OFF"
    "-DSOGEN_ENABLE_SCCACHE=OFF"
    "-DSOGEN_ENABLE_AVX2=OFF"
  ];
  buildPhase = ''
    runHook preBuild
    cmake --build . --target analyzer --parallel "$NIX_BUILD_CORES"
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    install -Dm755 artifacts/analyzer "$out/bin/sogen"
    ln -s sogen "$out/bin/sogen-analyzer"
    runHook postInstall
  '';
  meta = {
    description = "Sogen user-space emulator analyzer CLI (headless)";
    homepage = "https://github.com/momo5502/sogen";
    license = pkgs.lib.licenses.gpl2Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "sogen";
  };
}
