# Keep only the 10 newest system generations (each rebuild adds one).
# The boot menu shows those 10; a daily job deletes older generations and
# garbage-collects, so their store paths are freed too. nix.gc can't do this:
# it only deletes by age (--delete-older-than), not by count.
{ config, ... }:
let
  keep = 10;
in
{
  boot.loader.systemd-boot.configurationLimit = keep;

  systemd.services.prune-generations = {
    description = "Delete NixOS system generations beyond the newest ${toString keep}, then collect garbage";
    serviceConfig.Type = "oneshot";
    path = [ config.nix.package ];
    script = ''
      nix-env --profile /nix/var/nix/profiles/system --delete-generations +${toString keep}
      nix-collect-garbage
    '';
  };

  systemd.timers.prune-generations = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true; # run at next boot if the laptop was off
    };
  };
}
