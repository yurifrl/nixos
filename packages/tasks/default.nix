{ lib, src, bun2nix }:

let
  manifest = builtins.fromJSON (builtins.readFile "${src}/package.json");
in
bun2nix.mkDerivation {
  pname = "tasks";
  version = "${manifest.version}-unstable-${builtins.substring 0 8 src.lastModifiedDate}";
  inherit src;
  passthru.bun2nix = bun2nix;

  bunDeps = bun2nix.fetchBunDeps {
    bunNix = import ./bun.nix src;
  };
  # The CLI bundles directly from source. The optional lifecycle phase tries
  # to chmod dependencies hard-linked from the read-only Nix store.
  dontRunLifecycleScripts = true;
  module = "packages/cli/src/tk.ts";

  postInstall = ''
    mv "$out/bin/tasks" "$out/bin/tk"
  '';

  meta = {
    description = "Local-first issue tracker with dependency chains";
    homepage = "https://github.com/NSXBet/tasks";
    license = lib.licenses.mit;
    mainProgram = "tk";
    platforms = lib.platforms.linux;
  };
}
