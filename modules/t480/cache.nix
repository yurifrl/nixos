# Binary cache with this repo's own builds (https://yurifrl.cachix.org).
# CI pushes the t480 system there, so the laptop downloads the packages
# cache.nixos.org does not carry (unfree, vendored and overridden ones)
# instead of compiling them. Shared by the installed system and the installer.
{
  nix.settings = {
    substituters = [ "https://yurifrl.cachix.org" ];
    trusted-public-keys = [ "yurifrl.cachix.org-1:/p2j67cqOFO+YbWOX01flQI+FKb93gQ3U3eu9Qi9Yk8=" ];
  };
}
