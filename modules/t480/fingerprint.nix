# Fingerprint reader: Synaptics/Validity 06cb:009a. Upstream libfprint does not
# support it, so this uses the community flake (input
# nixos-06cb-009a-fingerprint-sensor), which builds its drivers on its own
# NixOS 24.11 pin (it doesn't support unstable).
#
# Stage 2 (current): the normal fprintd with bingch's libfprint-tod driver,
# fed the calibration data that stage 1 produced. With fprintd enabled, NixOS
# would turn on fingerprint PAM for everything; below it is limited to
# login and sudo. The password still works for both.
#
# Stage 1 (done once, 2026-12-10): backend = "python-validity" uploaded the
# sensor firmware (factory reset + validity-sensors-firmware), enrolled a
# finger and wrote /var/lib/python-validity/calib-data.bin, copied here as
# ./calib-data.bin. Redo stage 1 only if the sensor is reset or replaced.
{ inputs, lib, ... }:
{
  imports = [
    inputs.nixos-06cb-009a-fingerprint-sensor.nixosModules."06cb-009a-fingerprint-sensor"
  ];

  config.services."06cb-009a-fingerprint-sensor" = {
    enable = true;
    backend = "libfprint-tod";
    calib-data-file = ./calib-data.bin;
  };

  # Fingerprint only for logging in. Enabling fprintd makes NixOS
  # default fprintAuth to true for every PAM service (sudo, hyprlock, polkit,
  # sshd, ...); this re-declares the option so each service defaults to false
  # (mkDefault beats the option's own default), then opts `login` back in:
  # greetd's PAM just delegates to it (auth substack login), and it also
  # covers the text console.
  options.security.pam.services = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      config.fprintAuth = lib.mkDefault false;
    });
  };

  config.security.pam.services.login.fprintAuth = true;

  # sudo: finger first, then the password. PAM can't offer both at once, so
  # keep the wait short: 10s and 2 tries (defaults 30s, 3) before the
  # password prompt.
  config.security.pam.services.sudo = {
    fprintAuth = true;
    rules.auth.fprintd.args = [ "timeout=10" "max-tries=2" ];
  };
}
