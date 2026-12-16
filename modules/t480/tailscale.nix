# Tailscale: tailscaled starts at boot. Log in once with `tailscale up` (no
# sudo: yuri is the operator). The Tailscale tray icon (`tailscale systray`,
# Tailscale's own UI) sits in waybar's tray and runs with the desktop session.
{ config, ... }:
let
  tailscale = config.services.tailscale.package;
in
{
  services.tailscale = {
    enable = true;
    # Lets yuri run `tailscale up/down/set` and use the tray without sudo.
    extraSetFlags = [ "--operator=yuri" ];
  };

  systemd.user.services.tailscale-systray = {
    description = "Tailscale tray icon";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${tailscale}/bin/tailscale systray";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
