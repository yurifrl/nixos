{ lib, fetchFromGitHub, bun2nix }:

let
  source = fetchFromGitHub {
    owner = "NSXBet";
    repo = "tasks";
    rev = "3194c703638f73731a8799d10286b21844c1d3d7";
    hash = "sha256-CAA2PQUNOv024Nk9Vz49PrywjbPfRJfFNWI0TyNe4ms=";
  };

in
bun2nix.mkDerivation {
  pname = "tasks";
  version = "0.7.1-unstable-20261225";

  # Main is intentional: features such as `tk onboard` land there before an
  # upstream release artifact is published.
  src = source;

  bunDeps = bun2nix.fetchBunDeps {
    bunNix = ./bun.nix;
  };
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
