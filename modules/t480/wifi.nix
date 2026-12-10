# Wi-Fi through iwd (no wpa_supplicant, no NetworkManager) with `impala` as
# the terminal UI for picking a network. iwd only associates; addresses come
# from dhcpcd, NixOS's default DHCP client, which also covers ethernet.
#
# Shared by the installed system and the installer ISO, so the same tool works
# in both and the installer can carry saved networks (/var/lib/iwd) across.
# The mkForce lines switch off the installer profile's NetworkManager.
{ pkgs, lib, ... }:
let
  # `cly-linux net check`: says whether the connection works and, if not, which
  # layer is broken.
  net-check = pkgs.writeShellApplication {
    name = "net-check";
    runtimeInputs = with pkgs; [
      iproute2
      iputils
      curl
      gawk
      getent
    ];
    text = ''
      failed=0
      check() {
        local label="$1" hint="$2"
        shift 2
        if "$@" > /dev/null 2>&1; then
          echo "  OK    $label"
        else
          echo "  FAIL  $label"
          echo "        $hint"
          failed=1
        fi
      }

      echo "Interfaces:"
      ip -brief address | awk '$1 != "lo" { print "  " $0 }'
      echo

      gateway="$(ip -4 route show default | awk '{ print $3; exit }')"
      ipv4="$(ip -4 -brief address | awk '$1 != "lo" { print $3; exit }')"

      echo "Checks:"
      check "IPv4 address" "No address yet. Cable: wait a few seconds. Wi-Fi: run cly-linux net wifi." \
        test -n "$ipv4"
      check "Router (''${gateway:-none})" "No route to the router. Check the cable or Wi-Fi." \
        ping -4 -c 1 -W 3 "''${gateway:-0.0.0.0}"
      check "Internet (1.1.1.1)" "The router answers but the internet does not. Check the router." \
        ping -4 -c 1 -W 3 1.1.1.1
      check "DNS (github.com)" "Names do not resolve. Check /etc/resolv.conf." \
        getent ahostsv4 github.com
      check "GitHub over IPv4 (installs and upgrades)" "GitHub is unreachable, or the clock is wrong: $(date)" \
        curl -4 -fsS --max-time 10 -o /dev/null https://api.github.com
      check "Nix package cache" "cache.nixos.org is unreachable." \
        curl -fsS --max-time 10 -o /dev/null https://cache.nixos.org/nix-cache-info

      echo
      if [ "$failed" -eq 0 ]; then
        echo "Connection works."
      else
        echo "Connection has problems (see FAIL lines above)."
      fi
      exit "$failed"
    '';
  };
in
{
  networking.networkmanager.enable = lib.mkForce false;
  networking.wireless.enable = lib.mkForce false;
  networking.wireless.iwd.enable = true;

  # impala stays on PATH: the Hyprland bind and the bar launch it by name.
  environment.systemPackages = [ pkgs.impala ];

  programs.cly-linux.commands.net = {
    check = {
      description = "Test the internet connection and show what is failing";
      run = "${net-check}/bin/net-check";
    };
    wifi = {
      description = "Pick a Wi-Fi network";
      run = "${pkgs.impala}/bin/impala";
    };
  };
}
