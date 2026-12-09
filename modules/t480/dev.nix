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
    # cly is disabled for now: nothing publishes a prebuilt copy, so the
    # laptop compiles it and has to download ~300 Go modules, which failed
    # repeatedly during the first install (TLS corruption on its link).
    # Re-enable once it installs from a binary cache or the link is clean.
    # cly's flake also declares a stale vendorHash at the rev locked here;
    # this is the hash Nix computes for its Go modules.
    # (pkgs.cly.overrideAttrs {
    #   vendorHash = "sha256-u3yM4BSyEHR+ry6mW1mwnoJYqfnvK4thaQsiomeKYwY=";
    # })
    pkgs.herdr
    (pkgs.callPackage ../../packages/tern { })
  ];
}
