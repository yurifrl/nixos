# Which flake output this t480 was built from: `t480` (the base image) or a
# variant with extras, like `t480-steam`. The running system records it in
# /etc/t480-variant so rebuilds (`task rebuild`, `cly-linux t480 upgrade`)
# keep the variant that is installed instead of falling back to the base.
{ lib, config, ... }:
{
  options.t480.variant = lib.mkOption {
    type = lib.types.str;
    default = "t480";
    description = "Flake output (nixosConfigurations.<name>) this system is built from.";
  };

  config.environment.etc."t480-variant".text = config.t480.variant;
}
