# Ulanzi TC002 pixel clock flashed with AWTRIX NG.
# The udev rule matches the clock's USB installer/ROM mode (18d1:d002):
# uaccess grants the active local desktop session access through logind, and
# GROUP="plugdev" covers SSH or seat-less sessions. Rule from
# https://blueforcer.github.io/awtrix-ng/tc002/getting-started/tc002/
{ ... }:
{
  users.groups.plugdev = {};

  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="18d1", ATTR{idProduct}=="d002", MODE="0660", GROUP="plugdev", TAG+="uaccess"
  '';
}
