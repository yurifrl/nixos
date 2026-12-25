# cly: personal dev CLI, packaged as a flake (github:yurifrl/cly). Consumed via
# its overlay so `pkgs.cly` is available to packages.nix, replacing the old
# curl-based `install.sh` download (which only shipped darwin binaries).
{ inputs, ... }:
{
  nixpkgs.overlays = [
    inputs.cly.overlays.default
    # Upstream's vendorHash is stale. Keep the fix shared by both hosts.
    (_: prev: {
      cly = prev.cly.overrideAttrs {
        vendorHash = "sha256-u3yM4BSyEHR+ry6mW1mwnoJYqfnvK4thaQsiomeKYwY=";
      };
    })
  ];
}
