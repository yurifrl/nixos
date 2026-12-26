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

  # Skip the inherited TrackPoint udev writes while testing PS/2 stalls.
  # The kernel still detects the stick and its buttons with driver defaults.
  hardware.trackpoint.enable = false;

  boot.extraModprobeConfig = ''
    # Allow manual fan tests while leaving normal cooling under firmware control.
    options thinkpad_acpi fan_control=1

    # Test the Synaptics pad over PS/2 after intermittent stalls on SMBus.
    options psmouse synaptics_intertouch=0
  '';

  # nixos-hardware turns throttled on for the T480's old thermal-throttling
  # firmware bug. Lenovo fixed that in the BIOS years ago, and the service
  # crashes on start with the current kernel, which makes every
  # `nixos-rebuild switch` report failure.
  services.throttled.enable = false;

  # Conservative initial offsets for the i7-8650U.  The service verifies the
  # requested MSR values on boot, so it will fail rather than silently claim
  # success when firmware's Plundervolt mitigation has voltage control locked.
  services.undervolt = {
    enable = true;
    coreOffset = -60; # NixOS applies this to both core and cache.
    uncoreOffset = -50;
    gpuOffset = -25;
    turbo = 0;
  };

  # Allow unattended undervolt tuning and package energy measurements.
  security.sudo.extraRules = [
    {
      users = [ "yuri" ];
      runAs = "root";
      commands = map (command: {
        inherit command;
        options = [ "NOPASSWD" ];
      }) [
        "/run/current-system/sw/bin/undervolt"
        "/run/current-system/sw/bin/cat /sys/class/powercap/intel-rapl\\:0/energy_uj"
      ];
    }
  ];

  services.fwupd.enable = true; # Lenovo ships T480 BIOS/Thunderbolt updates via LVFS
  services.fstrim.enable = true;

  system.stateVersion = "26.11";

  # Installer for this machine, in two formats:
  #   iso/      USB image (nixos-t480.iso)
  #   netboot/  kernel + initrd + iPXE script, booted over the network by a
  #             netboot.xyz stick through github.com/yurifrl/netboot.xyz-custom
  # CI publishes netboot/ to the fixed release tag in `netbootUrl`, so that
  # stick always boots the newest installer. Build with:
  #   nix build .#nixosConfigurations.t480.config.system.build.installerRelease
  system.build.installerRelease =
    let
      netbootUrl = "https://github.com/yurifrl/nixos/releases/download/t480-netboot";
      installer =
        image:
        (nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = {
            target = config;
          };
          modules = [
            ./installer.nix
            "${modulesPath}/installer/${image}"
          ];
        }).config.system.build;
      iso = installer "cd-dvd/installation-cd-minimal.nix";
      netboot = installer "netboot/netboot-minimal.nix";
    in
    pkgs.runCommand "t480-installer" { } ''
      mkdir -p $out/netboot
      ln -s ${iso.isoImage}/iso $out/iso
      ln -s ${netboot.kernel}/bzImage ${netboot.netbootRamdisk}/initrd $out/netboot/
      # Same script NixOS generates, with two changes:
      # - absolute URLs: iPXE resolves relative names against the redirected
      #   download URL, not the release URL.
      # - `imgfree` first: under UEFI, iPXE hands the kernel every loaded image
      #   as initrd, so the netboot.xyz menu scripts still in memory end up in
      #   front of ours and the kernel panics with "Unable to mount root fs".
      sed -e 's|^kernel |imgfree\nkernel ${netbootUrl}/|' \
        -e 's|^initrd initrd|initrd --name initrd ${netbootUrl}/initrd|' \
        ${netboot.netbootIpxeScript}/netboot.ipxe > $out/netboot/netboot.ipxe
      grep -q '^kernel ${netbootUrl}/bzImage ' $out/netboot/netboot.ipxe
      grep -qx 'imgfree' $out/netboot/netboot.ipxe
    '';
}
