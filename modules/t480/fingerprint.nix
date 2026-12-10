# Fingerprint reader: Synaptics/Validity 06cb:009a. Upstream libfprint does not
# support it, so this uses the community flake (input
# nixos-06cb-009a-fingerprint-sensor), which builds its drivers on its own
# NixOS 24.11 pin (it doesn't support unstable).
#
# Stage 1 (now): python-validity + open-fprintd. Uploads the sensor firmware,
# enrolls fingers (fprintd-enroll) and writes the calibration data to
# /var/lib/python-validity/calib-data.bin.
# Stage 2 (next): copy that file next to this module and switch to
#   backend = "libfprint-tod"; calib-data-file = ./calib-data.bin;
# which runs the normal fprintd, so NixOS's fingerprint PAM (sudo, hyprlock)
# works and enrolling needs authentication.
{ inputs, ... }:
{
  imports = [
    inputs.nixos-06cb-009a-fingerprint-sensor.nixosModules."06cb-009a-fingerprint-sensor"
  ];

  services."06cb-009a-fingerprint-sensor" = {
    enable = true;
    backend = "python-validity";
  };
}
