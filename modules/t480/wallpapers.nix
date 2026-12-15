# Wallpapers: the 4K NixOS artwork wallpapers. The lock screen shows a different one on
# every lock. `wallpaper-next` points ~/.cache/wallpaper/current.png at a random
# one (never the same twice in a row); hypridle's lock_cmd runs it before
# hyprlock, whose background shows that file (both in the dotfiles,
# home/.config/hypr/). Add or drop wallpapers in `names`.
{ pkgs, ... }:
let
  names = [
    "binary-black"
    "binary-blue"
    "binary-red"
    "binary-white"
    "catppuccin-frappe"
    "catppuccin-latte"
    "catppuccin-macchiato"
    "catppuccin-mocha"
    "gear"
    "moonscape"
    "nineish"
    "nineish-dark-gray"
    "nineish-solarized-dark"
    "nineish-solarized-light"
    "waterfall"
    "watersplash"
  ];

  wallpapers = pkgs.linkFarm "wallpapers-4k" (map (n: {
    name = "${n}.png";
    path = pkgs.nixos-artwork.wallpapers.${n}.gnomeFilePath;
  }) names);

  wallpaper-next = pkgs.writeShellApplication {
    name = "wallpaper-next";
    runtimeInputs = with pkgs; [ coreutils findutils gnugrep ];
    text = ''
      dir="''${XDG_CACHE_HOME:-$HOME/.cache}/wallpaper"
      mkdir -p "$dir"
      current=$(readlink "$dir/current.png" 2>/dev/null || true)
      next=$(find -L ${wallpapers} -name '*.png' | grep -vxF "$current" | shuf -n 1)
      ln -sfn "$next" "$dir/current.png"
      echo "$next"
    '';
  };
in
{
  environment.systemPackages = [ wallpaper-next ];

  # hypridle's service has its own fixed PATH; its lock_cmd calls this.
  systemd.user.services.hypridle.path = [ wallpaper-next ];

  # Desktop background: one fixed wallpaper from the set (the lock screen
  # rotates, the desktop doesn't). Change the file name to pick another.
  systemd.user.services.wallpaper = {
    description = "Desktop wallpaper (swaybg)";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.swaybg}/bin/swaybg --mode fill --image ${wallpapers}/binary-blue.png";
      Restart = "on-failure";
    };
  };
}
