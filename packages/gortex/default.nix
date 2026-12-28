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
      version = "0.64.15";
      sha256 = "abab7496c329b02ab6927db2a8a129824c14f1948b50f0ddcf98ca12dd7ea181";
    };
    aarch64-linux = {
      asset = "gortex_linux_arm64.tar.gz";
      version = "0.64.15";
      sha256 = "28b1ca297a1249ba650e400da67c60ec61a69e8c09a330008dedafa36efa13e6";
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
