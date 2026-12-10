# Caps Lock acts as Ctrl everywhere: Hyprland, the greeter and the text
# console. keyd remaps at the kernel input level, so it works whichever
# Hyprland config is live (~/.config/hypr from the dotfiles replaces the
# /etc/xdg default, so an xkb kb_options there would not apply).
{ ... }:
{
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.capslock = "layer(control)";
    };
  };
}
