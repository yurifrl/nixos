# Installer for the t480: the stock minimal NixOS installer plus one
# command, `install-t480`, which wipes a disk, creates the partitions the
# target config expects, and installs the published flake onto it.
#
# `target` is the evaluated t480 config; partition labels and the LUKS mapping
# name are read from it so the installer can never drift from what the
# installed system mounts.
{
  pkgs,
  lib,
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

      if [ ! -d /sys/firmware/efi/efivars ]; then
        echo "Not booted in UEFI mode. Reboot, press F12 and pick the UEFI entry for the USB stick."
        exit 1
      fi

      # The install downloads from GitHub, which is IPv4-only, so an IPv6
      # address alone is not enough. A fresh link can take a while to get its
      # IPv4 lease: wait for it instead of failing.
      wait_online() {
        for _ in $(seq 1 20); do
          if curl -4 -fsS --max-time 5 -o /dev/null https://api.github.com; then
            return 0
          fi
          echo "Waiting for the network..."
          sleep 3
        done
        echo "No internet. Plug in ethernet, or join Wi-Fi with: impala"
        echo "To see what is failing, run: net-check"
        return 1
      }
      wait_online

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

      # The installed system finds its partitions by label, so the labels must
      # be unique across every disk in the machine.
      for label in ${bootLabel} ${rootLabel}; do
        for dev in $(blkid -t PARTLABEL="$label" -o device || true); do
          case "$dev" in
            "$disk"*) ;;
            *)
              echo "$dev on another disk is already labelled $label. Wipe or relabel it first."
              exit 1
              ;;
          esac
        done
      done

      # Release anything a previous, failed run left mounted or open.
      umount -R /mnt 2>/dev/null || true
      cryptsetup close ${luksName} 2>/dev/null || true

      wipefs -af "$disk"
      sgdisk --zap-all "$disk"
      sgdisk \
        -n 1:0:+1G -t 1:ef00 -c 1:${bootLabel} \
        -n 2:0:0 -t 2:8309 -c 2:${rootLabel} \
        "$disk"
      partprobe "$disk" || true
      udevadm settle
      # Address the new partitions through the chosen disk, in creation order.
      mapfile -t parts < <(lsblk -lnpo NAME "$disk" | tail -n +2)
      if [ "''${#parts[@]}" -ne 2 ]; then
        echo "Expected 2 partitions on $disk, found ''${#parts[@]}."
        exit 1
      fi
      boot="''${parts[0]}"
      root="''${parts[1]}"

      echo
      echo "Choose the disk encryption passphrase (asked on every boot)."
      cryptsetup luksFormat --type luks2 "$root"
      cryptsetup open "$root" ${luksName}

      mkfs.vfat -F 32 -n BOOT "$boot"
      mkfs.ext4 -F -L nixos /dev/mapper/${luksName}

      mount /dev/mapper/${luksName} /mnt
      mount --mkdir -o umask=0077 "$boot" /mnt/boot

      # Carry the installer's Wi-Fi networks over to the installed system.
      if [ -d /var/lib/iwd ]; then
        install -d -m 700 /mnt/var/lib/iwd
        cp -a /var/lib/iwd/. /mnt/var/lib/iwd/
      fi

      wait_online
      nixos-install --flake ${flakeRef} --no-root-passwd

      echo
      echo "Choose the login password for ${user}."
      passwdCmd="/nix/var/nix/profiles/system/sw/bin/passwd ${user}"
      for attempt in 1 2 3; do
        if nixos-enter --root /mnt -c "$passwdCmd"; then
          break
        elif [ "$attempt" -eq 3 ]; then
          echo "The system is installed, but ${user} has no password yet. Set it before rebooting:"
          echo "  nixos-enter --root /mnt -c '$passwdCmd'"
          exit 1
        fi
      done

      echo
      echo "Done. Run 'reboot' and pull the USB stick out."
    '';
  };
in
{
  # The image format (ISO or netboot) is added by ./hardware.nix.
  imports = [ ./wifi.nix ];

  networking.hostName = "t480-installer";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  environment.systemPackages = [ install-t480 ];

  services.getty.helpLine = lib.mkForce ''

    ThinkPad T480 installer.
      1. Wi-Fi only? Run: impala
      2. Run: sudo install-t480
      Connection problems? Run: net-check
  '';
}
