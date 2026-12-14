# Per-app power estimates without sudo. powertop needs root (perf events,
# MSRs), so a root service measures for 10s once a minute and leaves a
# world-readable CSV in /run/powertop/report.csv. The waybar battery tooltip
# (DotFiles home/.config/waybar/scripts/battery.sh) reads it.
#
# Watt estimates appear only after enough runs on battery (about 3x
# powertop's parameter count; each run here adds one). Its stderr (so no
# --quiet, which discards it) goes to the journal:
# `journalctl -u powertop-report | grep "To show power"` says how many
# measurements are still needed.
#
# That learning takes hours of battery time, so it survives a reinstall:
# ./powertop-data holds a snapshot of /var/cache/powertop, copied in on a
# machine that has none yet. The service leaves readable copies of the live
# files in /run/powertop, and `task powertop:save` snapshots those into
# ./powertop-data (commit it afterwards). The data is specific to this T480.
#
# Measurement only: powertop's --auto-tune (powerManagement.powertop) changes
# device power settings and is deliberately not enabled.
{ pkgs, lib, ... }:
let
  learned = [
    "saved_results.powertop"
    "saved_parameters.powertop"
  ];
  snapshots = lib.filter (f: builtins.pathExists (./powertop-data + "/${f}")) learned;
in
{
  environment.systemPackages = [ pkgs.powertop ]; # `sudo powertop` by hand

  # "C" copies only when the target does not exist: a fresh install starts
  # from the snapshot, a machine with its own data keeps it.
  systemd.tmpfiles.rules = [
    "d /var/cache/powertop 0755 root root -"
  ]
  ++ map (f: "C /var/cache/powertop/${f} 0644 root root - ${./powertop-data + "/${f}"}") snapshots;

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
        # Readable copies of what powertop has learned, for `task powertop:save`.
        for f in ${lib.concatStringsSep " " learned}; do
          [ -f /var/cache/powertop/$f ] && install -m 0644 /var/cache/powertop/$f /run/powertop/$f
        done
        true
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
