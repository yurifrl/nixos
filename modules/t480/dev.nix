# Dev and agent tooling, reusing the workstation's package definitions.
{ pkgs, inputs, ... }:
{
  imports = [
    ../workstation/docker.nix
    ../workstation/cly.nix # overlay: pkgs.cly
    ../workstation/nix-ld.nix
    ../workstation/herdr-packages.nix # overlay: pkgs.herdr
  ];

  users.users.yuri.extraGroups = [ "docker" ];

  environment.systemPackages = [
    pkgs.claude-code
    (pkgs.callPackage ../../packages/codex { })
    # cly's flake declares a stale vendorHash at the rev locked here, so its
    # Go modules fail the hash check; this is the hash Nix computes for them.
    # Drop the override once github:yurifrl/cly fixes its vendorHash.
    # CI builds it and pushes it to the Cachix cache (./cache.nix), so the
    # laptop downloads it instead of fetching ~300 Go modules itself.
    (pkgs.cly.overrideAttrs {
      vendorHash = "sha256-u3yM4BSyEHR+ry6mW1mwnoJYqfnvK4thaQsiomeKYwY=";
    })
    pkgs.herdr
    (pkgs.callPackage ../../packages/tern { })
    (pkgs.callPackage ../../packages/gortex { })
    (pkgs.callPackage ../../packages/tasks {
      bun2nix = inputs.bun2nix.packages.${pkgs.stdenv.hostPlatform.system}.default;
    })
  ];
}
