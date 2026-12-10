# Caps Lock acts as Ctrl everywhere: Hyprland, the greeter and the text
# console. keyd remaps at the kernel input level, so it works whichever
# Hyprland config is live (~/.config/hypr from the dotfiles replaces the
# /etc/xdg default, so an xkb kb_options there would not apply).
#
# The wireless key (Fn+F8) becomes F21. As wlan/rfkill the kernel's
# rfkill-input (CONFIG_RFKILL_INPUT=y) would toggle every radio off and on;
# as F21 it reaches Hyprland, which opens the Wi-Fi picker instead.
{ ... }:
{
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main = {
        capslock = "layer(control)";
        wlan = "f21";
        rfkill = "f21";
      };
    };
  };
}
