# Steam, only in the `t480-steam` flake output (never the base image).
# Install:   task steam:install    (from ~/DotFiles: task nixos:steam:install)
# Uninstall: task steam:uninstall
# Game files in ~/.local/share/Steam stay on disk after uninstalling.
{ ... }:
{
  programs.steam = {
    enable = true; # also turns on 32-bit graphics and the controller udev rules
    remotePlay.openFirewall = true; # stream games from/to another PC on the LAN
  };

  # `gamemoderun %command%` in a game's launch options: CPU governor to
  # performance while the game runs.
  programs.gamemode.enable = true;
}
