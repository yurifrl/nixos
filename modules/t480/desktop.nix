# Hyprland desktop for the laptop.
#
# The session is uwsm-managed (what the NixOS wiki recommends): uwsm starts
# Hyprland inside systemd's graphical-session.target, so the bar, idle daemon,
# and polkit agent below are ordinary user services declared here, and
# the Hyprland config has no autostart section.
#
# The files in ./config are system defaults under /etc/xdg. Each program reads
# ~/.config first, so copying a file there overrides it without a rebuild.
# Hyprland 0.57 dropped the old hyprland.conf format: its config is Lua, based
# on the upstream example (github.com/hyprwm/Hyprland example/hyprland.lua).
{ pkgs, ... }:
{
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  # Login screen. The command is the Exec line of the hyprland-uwsm session
  # entry that the Hyprland package ships.
  services.greetd = {
    enable = true;
    useTextGreeter = true;
    settings.default_session.command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd 'uwsm start -e -D Hyprland hyprland.desktop'";
  };

  environment.etc = {
    "xdg/hypr/hyprland.lua".source = ./config/hyprland.lua;
    "xdg/hypr/hypridle.conf".source = ./config/hypridle.conf;
    "xdg/hypr/hyprlock.conf".source = ./config/hyprlock.conf;
    "xdg/waybar/config.jsonc".source = ./config/waybar.jsonc;
    "xdg/waybar/style.css".source = ./config/waybar.css;
  };

  # Session services, all bound to graphical-session.target.
  programs.waybar.enable = true;
  programs.hyprlock.enable = true; # also enables the hypridle service
  # hypridle dims the screen with brightnessctl, which its unit PATH lacks.
  systemd.user.services.hypridle.path = [ pkgs.brightnessctl ];
  # brightnessctl's udev rule makes the backlight writable by the video group
  # (yuri is in it). Without it brightnessctl falls back to logind, which
  # refuses: uwsm runs Hyprland as a user service, outside the seat session,
  # so the brightness keys and hypridle's dimming failed.
  services.udev.packages = [ pkgs.brightnessctl ];
  # Password prompts for GUI apps that ask for admin rights.
  security.polkit.enable = true;
  # mako (notifications) is started on demand over D-Bus; with dbus-broker
  # that goes through its systemd user unit, so both must be registered.
  systemd.packages = [
    pkgs.hyprpolkitagent
    pkgs.mako
  ];
  services.dbus.packages = [ pkgs.mako ];
  systemd.user.services.hyprpolkitagent.wantedBy = [ "graphical-session.target" ];

  hardware.graphics.enable = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1"; # native Wayland for Electron apps

  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  programs.dconf.enable = true;
  # Extensions are force-installed through Firefox enterprise policies; they
  # update from addons.mozilla.org and cannot be removed from the browser.
  # Key: the extension's ID (about:debugging lists it for installed ones).
  programs.firefox = {
    enable = true;
    # Touchpad scroll as far as the compositor says, as the curve in DotFiles
    # touchpad/ expects. The default 40 is 4x that (GTK divides Wayland scroll
    # values by 10). autoConfig because Firefox's Preferences policy rejects
    # `apz.` prefs. Float prefs are strings.
    autoConfig = ''
      // touchpad scroll distance
      defaultPref("apz.gtk.pangesture.pixel_delta_mode_multiplier", "10.0");
    '';
    policies.ExtensionSettings = {
      # 1Password; unlocks through the desktop app below.
      "{d634138d-c276-4fc8-924b-40a0ea21d284}" = {
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/1password-x-password-manager/latest.xpi";
        installation_mode = "force_installed";
      };
    };
  };

  # Secret Service provider for 1Password. The app stores the account's 2FA
  # token in the system keyring; without one, saving fails with
  # ServiceUnknown and it asks for 2FA on every unlock. PAM starts the daemon
  # on login and unlocks the keyring with the login password (not fingerprint).
  services.gnome.gnome-keyring.enable = true;

  # 1Password desktop app and CLI (`op`; DotFiles reads its secrets with it).
  # The NixOS modules, not plain packages: they install the privileged
  # helpers that let the app unlock with the system password prompt and let
  # `op` authenticate through the unlocked app.
  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "yuri" ];
  };
  programs.thunar.enable = true;

  # Google Chrome reads these managed policies from /etc/opt/chrome.
  programs.chromium = {
    enable = true;
    extensions = [
      "aeblfdkhhhdcdjpifhhbdiojplfjncoa" # 1Password
      "cnjifjpddelmedmihgijeibhnjfabmlf" # Obsidian Web Clipper
      "hfjbmagddngcpeloejdejnfgbamkjaeg" # Vimium C
    ];
  };

  environment.systemPackages = with pkgs; [
    google-chrome # stable Google Chrome; agent-browser drives it (./agent-browser.nix)
    obsidian # Markdown knowledge base
    ghostty # terminal (Super+T)
    wofi # launcher (Super+Space)
    mako # notifications
    libnotify
    brightnessctl # brightness keys
    playerctl # media keys
    pavucontrol # volume mixer (click the volume in the bar)
    grim # screenshots (Print)
    slurp
    wl-clipboard
    wdisplays # arrange monitors (Fn+F7 opens it, bound in the dotfiles hyprland.lua)
    yazi # file manager with image previews (`yz` in fish; nixpkgs bundles ffmpeg, imagemagick, poppler, 7zz, resvg, chafa)
    glow # markdown previews in yazi
    adwaita-icon-theme # plain arrow cursor (XCURSOR_THEME in hyprland.lua)
  ];

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
    jetbrains-mono
    nerd-fonts.jetbrains-mono # icons in the bar (waybar)
  ];
}
