{ pkgs, ... }:
let
  # Rebuild from the published flake, but on the nixos-unstable commit of this
  # very moment instead of the one in flake.lock: the laptop always gets the
  # newest packages, even between lock bumps in the repo. --refresh skips
  # Nix's one-hour cache of what "newest" resolved to.
  t480-upgrade = pkgs.writeShellApplication {
    name = "t480-upgrade";
    text = ''
      exec sudo nixos-rebuild switch --flake ${import ./flake-ref.nix} \
        --override-input nixpkgs-t480 github:NixOS/nixpkgs/nixos-unstable \
        --no-write-lock-file --refresh "$@"
    '';
  };
in
{
  imports = [
    ./hardware.nix
    ./cache.nix
    ./desktop.nix
    ./wifi.nix
    ./dev.nix
    ./user.nix
  ];

  # Newest packages win over caution: unfree is allowed, and packages nixpkgs
  # marks insecure (end-of-life, known CVEs) install instead of failing the
  # build.
  nixpkgs.config = {
    allowUnfree = true;
    allowInsecurePredicate = _: true;
  };

  time.timeZone = "America/Sao_Paulo";

  services.tailscale.enable = true;

  environment.systemPackages = with pkgs; [
    t480-upgrade
    git
    gh
    _1password-cli # `op`: DotFiles reads its secrets from 1Password
    neovim
    vim
    mise
    curl
    jq
    ripgrep
    fd
    htop
  ];
}
