# Gortex (https://gortex.dev): code-intelligence MCP server and CLI. Upstream
# ships no flake/package, only a static single-binary release tarball (no
# dynamic library dependencies, so no autoPatchelfHook). The hash matches
# gortex_linux_<arch>.tar.gz in the release's checksums.txt.
{ lib
, stdenv
, fetchurl
}:

let
  arch = {
    x86_64-linux = "amd64";
    aarch64-linux = "arm64";
  }.${stdenv.hostPlatform.system} or (throw "gortex: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation rec {
  pname = "gortex";
  version = "0.64.14";

  src = fetchurl {
    url = "https://github.com/zzet/gortex/releases/download/v${version}/gortex_linux_${arch}.tar.gz";
    hash = "sha256-t6+pRqZBEQjebtzGGmFLkweNiqGokcZYLZCmm045H/k=";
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
