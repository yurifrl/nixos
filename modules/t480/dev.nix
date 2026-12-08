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
    pkgs.cly
    pkgs.herdr
    (pkgs.callPackage ../../packages/tern { })
  ];
}
