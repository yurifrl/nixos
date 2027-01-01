{ pkgs, lib, ... }:
let
  # The repo part of the flake ref. The output comes from /etc/t480-variant
  # (./variant.nix), so an installed variant like t480-steam stays installed.
  repo = builtins.head (lib.splitString "#" (import ./flake-ref.nix));

  # Rebuild from the published flake, but on the nixos-unstable commit of this
  # very moment instead of the one in flake.lock: the laptop always gets the
  # newest packages, even between lock bumps in the repo. --refresh skips
  # Nix's one-hour cache of what "newest" resolved to.
  t480-upgrade = pkgs.writeShellApplication {
    name = "t480-upgrade";
    text = ''
      variant=$(cat /etc/t480-variant 2>/dev/null || echo t480)
      exec sudo nixos-rebuild switch --flake "${repo}#$variant" \
        --override-input nixpkgs-t480 github:NixOS/nixpkgs/nixos-unstable \
        --no-write-lock-file --refresh "$@"
    '';
  };
in
{
  imports = [
    ../shared/cly-linux.nix
    ./hardware.nix
    ./cache.nix
    ./desktop.nix
    ./wifi.nix
    ./dev.nix
    ./user.nix
    ./keyboard.nix
    ./generations.nix
    ./fingerprint.nix
    ./ide.nix
    ./powertop.nix
    ./variant.nix
    ./process-compose.nix
    ./agent-browser.nix
    ./wallpapers.nix
    ./rex.nix
    ./tailscale.nix
    # ./awtrix.nix # TC002 AWTRIX USB installer rule; uncomment with plugdev in user.nix
  ];

  # Newest packages win over caution: unfree is allowed, and packages nixpkgs
  # marks insecure (end-of-life, known CVEs) install instead of failing the
  # build.
  nixpkgs.config = {
    allowUnfree = true;
    allowInsecurePredicate = _: true;
  };

  programs.cly-linux.commands.t480.upgrade = {
    description = "Update this laptop to the newest config and packages";
    run = "${t480-upgrade}/bin/t480-upgrade";
  };

  time.timeZone = "America/Sao_Paulo";

  # Battery/power data over D-Bus: waybar battery, GNOME Power Statistics.
  services.upower.enable = true;

  environment.systemPackages = with pkgs; [
    git
    gh
    delta # git pager (core.pager = delta in the dotfiles .gitconfig)
    lazygit # git TUI (config in the dotfiles: ~/.config/lazygit/config.yml)
    neovim
    vim
    mise
    curl
    lsof # chromedev (dotfiles) finds the debug port's Chrome with it
    jq
    ripgrep
    silver-searcher-ng # ag: maintained The Silver Searcher fork
    fd
    htop
    go-task # Taskfiles (task nixos:rebuild in the dotfiles)
    just # command runner (justfiles)
    gnumake # make
    gcc # C compiler: nvim plugins build native code (telescope-fzf-native, treesitter parsers)
    git-lfs # the dotfiles and this repo keep large files in Git LFS
    zoxide # z / zi directory jumping (fish runs `zoxide init fish`)
    starship # shell prompt (fish runs `starship init fish`; config in the dotfiles)
    fzf # zi's interactive picker
    trash-cli # trash-put: nvim-tree and yazi trash/restore on Linux
  ];
}
