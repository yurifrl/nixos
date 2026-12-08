# Dev and agent tooling, reusing the workstation's package definitions.
{ pkgs, ... }:
{
  imports = [
    ../workstation/docker.nix
    ../workstation/cly.nix # overlay: pkgs.cly
    ../workstation/omp.nix # overlay: pkgs.omp (needs nix-ld)
    ../workstation/nix-ld.nix
    ../workstation/herdr-packages.nix # overlay: pkgs.herdr
  ];

  users.users.yuri.extraGroups = [ "docker" ];

  environment.systemPackages = [
    pkgs.claude-code
    pkgs.omp
    # cly's flake declares a stale vendorHash at the rev locked here, so its
    # Go modules fail the hash check; this is the hash Nix computes for them.
    # Drop the override once github:yurifrl/cly fixes its vendorHash.
    (pkgs.cly.overrideAttrs {
      vendorHash = "sha256-u3yM4BSyEHR+ry6mW1mwnoJYqfnvK4thaQsiomeKYwY=";
    })
    pkgs.herdr
    (pkgs.callPackage ../../packages/tern { })
  ];
}
