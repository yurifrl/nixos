# The laptop's single interactive user. No password in this (public) repo:
# `cly-linux t480 install` asks for one at install time, and with mutable users NixOS
# leaves it alone on rebuilds.
{ pkgs, ... }:
{
  programs.fish.enable = true;

  users.users.yuri = {
    isNormalUser = true;
    description = "Yuri";
    extraGroups = [
      "wheel"
      "video"
      "input"
      # "plugdev" # AWTRIX TC002 installer; uncomment with ./awtrix.nix in default.nix
    ];
    shell = pkgs.fish;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAvaTuBhwuQHdjIP1k9YQk9YMqmGiOate19iXe6T4IL/" # Local (same key as the other hosts)
    ];
  };
}
