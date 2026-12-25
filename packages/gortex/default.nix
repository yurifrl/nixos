# Gortex (https://gortex.dev): code-intelligence MCP server and CLI. Upstream
# ships no flake/package, only a static single-binary release tarball (no
# dynamic library dependencies, so no autoPatchelfHook). Each archive has its
# own digest. Renovate groups both architectures in the same PR.
{ lib
, stdenv
, fetchurl
}:

let
  release = {
    x86_64-linux = {
      asset = "gortex_linux_amd64.tar.gz";
      version = "0.64.14";
      sha256 = "b7afa946a6411108de6edcc61a614b93078d8aa1a891c6582d90a69b4e391ff9";
    };
    aarch64-linux = {
      asset = "gortex_linux_arm64.tar.gz";
      version = "0.64.14";
      sha256 = "a107140a50ef0e82834bca8764dc1edb61c00e8febfe884110846c12d60afdd4";
    };
  }.${stdenv.hostPlatform.system} or (throw "gortex: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation rec {
  pname = "gortex";
  inherit (release) version;

  src = fetchurl {
    url = "https://github.com/zzet/gortex/releases/download/v${version}/${release.asset}";
    inherit (release) sha256;
  };

  sourceRoot = ".";
  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 gortex $out/bin/gortex
    install -Dm644 LICENSE.md $out/share/licenses/gortex/LICENSE.md
    runHook postInstall
  '';

  meta = {
    description = "Code intelligence for AI coding agents";
    homepage = "https://gortex.dev";
    license = lib.licenses.asl20;
    mainProgram = "gortex";
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
