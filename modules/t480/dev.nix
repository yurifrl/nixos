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
    pkgs.cly
    pkgs.herdr
    (pkgs.callPackage ../../packages/tern { })
    (pkgs.callPackage ../../packages/gortex { })
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.tasks
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.duccs
  ];
}
