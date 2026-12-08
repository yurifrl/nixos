# ThinkPad T480 laptop: Hyprland desktop on bare metal.
# Like configuration-workstation.nix it does NOT import configuration.nix (that
# pulls in the DigitalOcean hardware module); it is built from its own
# `nixpkgs-t480` pin (see flake.nix), so it always tracks the newest packages
# without moving the servers.
{ ... }:
{
  imports = [
    ./modules/shared/ssh.nix
    ./modules/workstation/nix.nix
    ./modules/t480
  ];

  networking.hostName = "t480";
}
