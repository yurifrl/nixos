# Dev and agent tooling, reusing the workstation's package definitions.
{ pkgs, inputs, ... }:
let
  ownPackages = inputs.self.packages.${pkgs.stdenv.hostPlatform.system};
in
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
    ownPackages.tasks
    ownPackages.duccs
    # Built on the laptop's own pin: its WebKit has to match the graphics drivers.
    (pkgs.callPackage ../../packages/duccs/desktop.nix { inherit (ownPackages) duccs; })
  ];
}
