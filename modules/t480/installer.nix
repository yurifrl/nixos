# Installer for the t480: the stock minimal NixOS installer plus one
# command, `cly-linux t480 install`, which wipes a disk, creates the partitions the
# target config expects, and installs the published flake onto it. It starts
# by itself on the console, and running it again resumes a failed install.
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
      impala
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
      # IPv4 lease: wait for it, then offer the Wi-Fi picker.
      wait_online() {
        local tries=0 answer
        until curl -4 -fsS --max-time 5 -o /dev/null https://api.github.com; do
          tries=$((tries + 1))
          if [ "$tries" -lt 5 ]; then
            echo "Waiting for the network..."
            sleep 3
            continue
          fi
          tries=0
          echo
          echo "No internet connection. Plug in a cable, or pick a Wi-Fi network."
          read -r -p "[Enter] try again   [w] Wi-Fi picker   [q] quit: " answer
          case "$answer" in
            w) impala || true ;;
            q)
              echo "To see what is failing, run: cly-linux net check"
              exit 1
              ;;
          esac
        done
      }

      root=/dev/disk/by-partlabel/${rootLabel}
      boot=/dev/disk/by-partlabel/${bootLabel}

      # A disk this command already prepared can be resumed: the downloads from
      # the failed attempt are on it and are reused.
      mode=fresh
      if [ -b "$root" ] && cryptsetup isLuks "$root"; then
        echo "This laptop has a disk already prepared by install-t480."
        read -r -p "[Enter] resume the install   [s] start over (erases the disk)   [q] quit: " answer
        case "$answer" in
          "") mode=resume ;;
          s) mode=fresh ;;
          *) exit 1 ;;
        esac
      fi

      wait_online

      if [ "$mode" = resume ]; then
        if [ ! -b /dev/mapper/${luksName} ]; then
          echo "Type the disk encryption passphrase."
          cryptsetup open "$root" ${luksName}
        fi
        if ! mountpoint -q /mnt; then
          if ! mount /dev/mapper/${luksName} /mnt; then
            echo "The disk cannot be resumed. Run cly-linux t480 install again and choose start over."
            exit 1
          fi
        fi
        if ! mountpoint -q /mnt/boot; then
          mount --mkdir -o umask=0077 "$boot" /mnt/boot
        fi
      else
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

        # The installed system finds its partitions by label, so the labels
        # must be unique across every disk in the machine.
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

        echo
        echo "Choose the disk encryption passphrase (asked on every boot)."
        cryptsetup luksFormat --type luks2 "''${parts[1]}"
        cryptsetup open "''${parts[1]}" ${luksName}

        mkfs.vfat -F 32 -n BOOT "''${parts[0]}"
        mkfs.ext4 -F -L nixos /dev/mapper/${luksName}

        mount /dev/mapper/${luksName} /mnt
        mount --mkdir -o umask=0077 "''${parts[0]}" /mnt/boot
      fi

      # Carry the installer's Wi-Fi networks over to the installed system.
      if [ -d /var/lib/iwd ]; then
        install -d -m 700 /mnt/var/lib/iwd
        cp -a /var/lib/iwd/. /mnt/var/lib/iwd/
      fi

      # tarball-ttl 0: always install the newest config, never a cached copy
      # from an earlier attempt.
      attempt=1
      until nixos-install --flake ${flakeRef} --no-root-passwd --option tarball-ttl 0; do
        if [ "$attempt" -ge 3 ]; then
          echo
          echo "The install failed $attempt times. Run cly-linux t480 install again to resume."
          echo "To test the connection, run: cly-linux net check"
          exit 1
        fi
        attempt=$((attempt + 1))
        echo
        echo "The install failed. Trying again ($attempt of 3)..."
        sleep 5
        wait_online
      done

      if grep -q '^${user}:[^!*:]' /mnt/etc/shadow 2>/dev/null; then
        echo "${user} already has a password."
      else
        echo
        echo "Choose the login password for ${user}."
        until nixos-enter --root /mnt -c "/nix/var/nix/profiles/system/sw/bin/passwd ${user}"; do
          read -r -p "[Enter] try again   [q] quit (run cly-linux t480 install again later to resume): " answer
          if [ "$answer" = q ]; then
            exit 1
          fi
        done
      fi

      echo
      read -r -p "Done. Pull the USB stick out, then press Enter to reboot. " answer
      reboot
    '';
  };
in
{
  # The image format (ISO or netboot) is added by ./hardware.nix.
  imports = [
    ../shared/cly-linux.nix
    ./wifi.nix
    ./cache.nix
  ];

  networking.hostName = "t480-installer";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  programs.cly-linux.commands.t480.install = {
    description = "Install this laptop, or resume an install that stopped";
    run = "${install-t480}/bin/install-t480";
  };

  # Start the wizard on the console the installer logs in to.
  programs.bash.loginShellInit = ''
    if [[ $- == *i* && "$(tty)" == /dev/tty1 && $EUID -ne 0 ]]; then
      cly-linux t480 install || true
    fi
  '';

  # Up arrow recalls the commands worth knowing, most useful first.
  programs.bash.interactiveShellInit = ''
    history -s "cly-linux"
    history -s "cly-linux net wifi"
    history -s "cly-linux net check"
    history -s "cly-linux t480 install"
  '';

  services.getty.helpLine = lib.mkForce ''

    ThinkPad T480 installer. It starts by itself on this screen.
      Start or resume it: cly-linux t480 install
      Everything else: cly-linux
      The up arrow recalls these commands.
  '';
}
