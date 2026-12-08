# Wi-Fi through iwd (no wpa_supplicant, no NetworkManager) with `impala` as
# the terminal UI for picking a network. iwd only associates; addresses come
# from dhcpcd, NixOS's default DHCP client, which also covers ethernet.
#
# Shared by the installed system and the installer ISO, so the same tool works
# in both and `install-t480` can carry saved networks (/var/lib/iwd) across.
# The mkForce lines switch off the installer profile's NetworkManager.
{ pkgs, lib, ... }:
{
  networking.networkmanager.enable = lib.mkForce false;
  networking.wireless.enable = lib.mkForce false;
  networking.wireless.iwd.enable = true;

  environment.systemPackages = [ pkgs.impala ];
}
