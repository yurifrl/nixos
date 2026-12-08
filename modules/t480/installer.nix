# Installer ISO for the t480: the stock minimal NixOS installer plus one
# command, `install-t480`, which wipes a disk, creates the partitions the
# target config expects, and installs the published flake onto it.
#
# `target` is the evaluated t480 config; partition labels and the LUKS mapping
# name are read from it so the installer can never drift from what the
# installed system mounts.
{
  pkgs,
  lib,
  modulesPath,
  target,
  ...
}:
let
  flakeRef = import ./flake-ref.nix;
  luksName = "cryptroot";
  rootLabel = baseNameOf target.boot.initrd.luks.devices.${luksName}.device;
  bootLabel = baseNameOf target.fileSystems."/boot".device;
  user = "yuri";

  install-t480 = pkgs.writeShellApplication {
    name = "install-t480";
    runtimeInputs = with pkgs; [
      gptfdisk
      cryptsetup
      dosfstools
      e2fsprogs
      util-linux
      curl
    ];
    text = ''
      if [ "$(id -u)" -ne 0 ]; then
        exec sudo "$0" "$@"
      fi

      if ! curl -fsS --max-time 10 -o /dev/null https://cache.nixos.org/nix-cache-info; then
        echo "No internet. Plug in ethernet, or join Wi-Fi with: nmtui"
        exit 1
      fi

      echo "Disks:"
      lsblk -d -e 7,11 -o NAME,SIZE,MODEL,TRAN
      echo
      read -r -p "Disk to ERASE and install on (e.g. nvme0n1): " name
      disk="/dev/$name"
      if [ ! -b "$disk" ]; then
        echo "$disk is not a disk"
        exit 1
      fi
      read -r -p "Everything on $disk will be destroyed. Type '$name' again to confirm: " again
      if [ "$again" != "$name" ]; then
        echo "Aborted, nothing was changed."
        exit 1
      fi

      wipefs -af "$disk"
      sgdisk --zap-all "$disk"
      sgdisk \
        -n 1:0:+1G -t 1:ef00 -c 1:${bootLabel} \
        -n 2:0:0 -t 2:8309 -c 2:${rootLabel} \
        "$disk"
      partprobe "$disk" || true
      udevadm settle
      boot=/dev/disk/by-partlabel/${bootLabel}
      root=/dev/disk/by-partlabel/${rootLabel}

      echo
      echo "Choose the disk encryption passphrase (asked on every boot)."
      cryptsetup luksFormat --type luks2 "$root"
      cryptsetup open "$root" ${luksName}

      mkfs.vfat -F 32 -n BOOT "$boot"
      mkfs.ext4 -F -L nixos /dev/mapper/${luksName}

      mount /dev/mapper/${luksName} /mnt
      mount --mkdir -o umask=0077 "$boot" /mnt/boot

      # Carry the installer's Wi-Fi networks over to the installed system.
      if compgen -G "/etc/NetworkManager/system-connections/*" > /dev/null; then
        install -d -m 700 /mnt/etc/NetworkManager/system-connections
        cp -a /etc/NetworkManager/system-connections/. /mnt/etc/NetworkManager/system-connections/
      fi

      nixos-install --flake ${flakeRef} --no-root-passwd

      echo
      echo "Choose the login password for ${user}."
      until nixos-enter --root /mnt -c "passwd ${user}"; do :; done

      echo
      echo "Done. Run 'reboot' and pull the USB stick out."
    '';
  };
in
{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix" ];

  networking.hostName = "t480-installer";

  # Wi-Fi through NetworkManager (`nmtui`), same as the installed system.
  networking.networkmanager.enable = true;
  networking.wireless.enable = lib.mkForce false;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  environment.systemPackages = [ install-t480 ];

  services.getty.helpLine = lib.mkForce ''

    ThinkPad T480 installer.
      1. Wi-Fi only? Run: nmtui
      2. Run: sudo install-t480
  '';
}
