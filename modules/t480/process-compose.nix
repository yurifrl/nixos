# process-compose: this laptop's background services, the Linux counterpart of
# the Mac's launchd plist. The process list lives in the dotfiles:
# ~/.config/process-compose/t480.yaml (the Mac has its own mac.yaml).
#
# A systemd user service starts it at boot (headless, port 8420) and restarts
# it if it crashes. Manage it with `systemctl --user {status,restart} process-compose`
# or `process-compose attach`.
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    process-compose
    stress-ng # T480 validation must work offline after garbage collection
    google-cloud-sdk # gcloud: GCS credentials for the sessions-sync process
  ];

  users.users.yuri.linger = true;
  systemd.user.services.process-compose = {
    description = "process-compose background services (~/.config/process-compose/t480.yaml)";
    wantedBy = [ "default.target" ];
    unitConfig.ConditionPathExists = "%h/.config/process-compose/t480.yaml";
    # Processes run user tools (~/.local/bin: cly, uv tools like headroom) and
    # system ones, like a login shell would see them.
    path = [ "%h/.local" "/run/wrappers" "/etc/profiles/per-user/%u" "/run/current-system/sw" ];
    serviceConfig = {
      ExecStart = "${pkgs.process-compose}/bin/process-compose up --tui=false -p 8420 -f %h/.config/process-compose/t480.yaml";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
