# Gaming: Steam and Lightforge (native WoW / Battle.net launcher), only in the
# `t480-steam` flake output (never the base image).
# Install:   task steam:install    (from ~/DotFiles: task nixos:steam:install)
# Uninstall: task steam:uninstall
# Game files (~/.local/share/Steam, Lightforge's game folders) stay on disk
# after uninstalling.
{ inputs, pkgs, ... }:
{
  programs.steam = {
    # Also turns on 32-bit graphics (Lightforge needs it for Battle.net) and
    # the controller udev rules.
    enable = true;
  };

  # Lightforge's flake wraps it in steam-run-free, so Proton finds a 32-bit
  # loader on NixOS.
  environment.systemPackages = [
    inputs.lightforge.packages.${pkgs.stdenv.hostPlatform.system}.lightforge
  ];

  # `gamemoderun %command%` in a game's launch options: CPU governor to
  # performance while the game runs.
  programs.gamemode.enable = true;
}
