# ThinkPad T480 hardware: UEFI + systemd-boot, LUKS root, Intel graphics.
#
# Disks are found by GPT partition label, never by device name, so the same
# config boots whether the machine has an NVMe or a SATA drive. The labels are
# the contract with the installer: ./installer.nix reads them from this config
# and creates partitions with exactly these names.
{
  config,
  lib,
  pkgs,
  inputs,
  nixpkgs,
  modulesPath,
  ...
}:
{
  imports = [
    "${modulesPath}/installer/scan/not-detected.nix" # redistributable firmware (Wi-Fi, Bluetooth)
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t480
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelModules = [ "kvm-intel" ];

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "nvme"
    "ahci"
    "usb_storage"
    "sd_mod"
    "rtsx_pci_sdmmc"
  ];
  boot.initrd.luks.devices.cryptroot = {
    device = "/dev/disk/by-partlabel/t480-root";
    allowDiscards = true;
  };

  fileSystems."/" = {
    device = "/dev/mapper/cryptroot";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-partlabel/t480-boot";
    fsType = "vfat";
    options = [ "umask=0077" ];
  };

  # Compressed RAM swap instead of a swap partition (no hibernation).
  zramSwap.enable = true;

  hardware.cpu.intel.updateMicrocode = true;
  services.fwupd.enable = true; # Lenovo ships T480 BIOS/Thunderbolt updates via LVFS
  services.fstrim.enable = true;

  system.stateVersion = "26.11";

  # Installer ISO for this machine. Build with:
  #   nix build .#nixosConfigurations.t480.config.system.build.installerIso
  system.build.installer =
    (nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = {
        target = config;
      };
      modules = [ ./installer.nix ];
    }).config.system.build;
  system.build.installerIso = config.system.build.installer.isoImage;
}
