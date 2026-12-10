# Per-app power estimates without sudo. powertop needs root (perf events,
# MSRs), so a root service measures for 10s once a minute and leaves a
# world-readable CSV in /run/powertop/report.csv. The waybar battery tooltip
# (DotFiles home/.config/waybar/scripts/battery.sh) reads it.
#
# Watt estimates appear only after enough runs on battery (about 3x
# powertop's parameter count; each run here adds one). Its stderr (so no
# --quiet, which discards it) goes to the journal: `journalctl -u powertop-report | grep "To show power"` says how
# many measurements are still needed.
#
# Measurement only: powertop's --auto-tune (powerManagement.powertop) changes
# device power settings and is deliberately not enabled.
{ pkgs, ... }:
{
  environment.systemPackages = [ pkgs.powertop ]; # `sudo powertop` by hand

  systemd.services.powertop-report = {
    description = "Write a powertop CSV report to /run/powertop";
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "powertop";
      RuntimeDirectoryMode = "0755";
      RuntimeDirectoryPreserve = true; # keep the last report between runs
      UMask = "0022";
      Nice = 19;
      # Write then rename, so readers never see a half-written file.
      ExecStart = "${pkgs.writeShellScript "powertop-report" ''
        ${pkgs.powertop}/bin/powertop --time=10 --csv=/run/powertop/report.tmp >/dev/null
        mv /run/powertop/report.tmp /run/powertop/report.csv
      ''}";
    };
  };

  systemd.timers.powertop-report = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "1min";
      AccuracySec = "10s";
    };
  };
}
