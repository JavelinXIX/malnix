{ pkgs }:

# Nixpkgs' hayabusa is an unrelated system-information tool.
# Keep the upstream Yamato Security release's rules and configuration
# beside the actual executable.
pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "hayabusa";
  version = "4.6.0";

  src = pkgs.fetchurl {
    url = "https://github.com/Yamato-Security/hayabusa/releases/download/v${finalAttrs.version}/hayabusa-${finalAttrs.version}-lin-x64-musl.zip";
    hash = "sha256-dzdUPVuPn+W6Y+K6xNHix/luyrSimvpBlt6jkg07Tk8=";
  };

  nativeBuildInputs = [ pkgs.unzip ];
  dontUnpack = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    unzip -q "$src" -d extracted
    executable="$(find extracted -type f -name 'hayabusa-${finalAttrs.version}-lin-x64-musl' -print -quit)"
    test -n "$executable"
    distribution="$(dirname "$executable")"
    mkdir -p "$out/libexec/hayabusa" "$out/bin"
    cp -r "$distribution/." "$out/libexec/hayabusa/"
    chmod +x "$out/libexec/hayabusa/$(basename "$executable")"
    test -d "$out/libexec/hayabusa/rules"
    test -d "$out/libexec/hayabusa/config"
    ln -s "../libexec/hayabusa/$(basename "$executable")" "$out/bin/hayabusa"
    runHook postInstall
  '';

  meta = {
    description = "Windows event log forensics timeline and threat hunting tool";
    homepage = "https://github.com/Yamato-Security/hayabusa";
    mainProgram = "hayabusa";
    license = pkgs.lib.licenses.rpl15 or {
      shortName = "RPL-1.5";
      fullName = "Reciprocal Public License 1.5";
      free = true;
    };
    sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
  };
})
