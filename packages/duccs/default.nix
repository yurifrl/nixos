{ lib, linkFarm, fetchurl, src, bun2nix }:

let
  manifest = lib.importJSON "${src}/package.json";
  release = lib.fileContents "${src}/VERSION";

  # The in-browser compilers, which the build otherwise downloads. Upstream's own
  # lock pins each by hash, so they follow the source with nothing to update here.
  # Laid out as the download cache (cacache) the build reads before the network.
  toolchains = linkFarm "duccs-toolchains" (
    map (file: {
      name = "content-v2/sha256/${lib.substring 0 2 file.sha256}/${lib.substring 2 2 file.sha256}/${lib.substring 4 60 file.sha256}";
      path = fetchurl { inherit (file) url sha256; };
    }) (lib.concatMap (tool: tool.files) (
      lib.attrValues (lib.importJSON "${src}/plugins/coding/toolchains.lock.json").packages
    ))
  );

  # Native packages come in one build per platform, and the lock lists them all.
  # Bun installs only this machine's, so skip downloading the others (over 1 GB).
  isForeign = name:
    builtins.match ".*-(darwin|win32|android|freebsd|openharmony|linux-(arm|ppc64|riscv64|s390x)|linux-x64-musl).*" name != null;
  allPackages = import ./bun.nix src;
  bunNix = lib.setFunctionArgs
    (args: lib.filterAttrs (name: _: !isForeign name) (allPackages args))
    (lib.functionArgs allPackages);
in
bun2nix.mkDerivation {
  pname = "ducc";
  version = "${release}-unstable-${lib.substring 0 8 src.lastModifiedDate}";
  inherit src;
  passthru.bun2nix = bun2nix;

  # `core` is the same release around the program the desktop app starts.
  outputs = [ "out" "core" ];

  bunDeps = bun2nix.fetchBunDeps {
    inherit bunNix;
    overrides = bun2nix.patchedDependenciesToOverrides {
      patchedDependencies = lib.mapAttrs (_: patch: "${src}/${patch}") manifest.patchedDependencies;
    };
  };
  dontRunLifecycleScripts = true;

  env.DUCK_TOOLCHAIN_CACHE = toolchains;

  # What upstream calls a build of main. The program and its web app show it.
  postPatch = ''
    echo "${release}-nightly.${lib.substring 0 12 src.lastModifiedDate}" > VERSION
  '';

  buildPhase = ''
    runHook preBuild
    bun scripts/build-web.ts --offline
    bun scripts/build-cli.ts
    DUCK_CORE_OUT=dist/core bun scripts/build-core.ts
    runHook postBuild
  '';

  # The program finds its web release and plugins beside itself.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/lib"
    cp -a dist/cli/releases/* "$out/lib/ducc"
    ln -s ../lib/ducc/ducc "$out/bin/ducc"
    cp -a dist/core/releases/* "$core"
    runHook postInstall
  '';

  # Stripping or patchelf corrupts a program Bun compiled, and the release is
  # checked against the hashes of its files.
  dontFixup = true;

  meta = {
    description = "Ducks Under Central Command: the command line";
    homepage = "https://github.com/yurifrl/duccs";
    mainProgram = "ducc";
    platforms = [ "x86_64-linux" ];
  };
}
