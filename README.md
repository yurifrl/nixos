# NixOS Infrastructure

## Install the ThinkPad T480

Everything on the laptop's disk is erased. Do **Prepare the laptop** once, then
follow **Option 1** (works on Wi-Fi) or **Option 2** (needs an ethernet cable).

### Prepare the laptop (once)

1. Power on, tap **F1** to open the BIOS.
2. **Security → Secure Boot** → **Disabled**.
3. **Startup → UEFI/Legacy Boot** → **UEFI Only**.
4. **F10** to save.

To boot a USB stick: plug it in, power on, tap **F12**, pick the stick.
If it goes to Windows anyway: in Windows hold **Shift** and click **Restart**,
then **Use a device** → the USB stick.

### Option 1: USB installer (Wi-Fi or cable)

Download: <https://github.com/yurifrl/nixos/releases/download/t480-v0.1.0/nixos-t480.iso>

Write it to a USB stick (the stick is erased).

macOS — replace `disk4` with the stick shown by the first command:

```bash
curl -LO https://github.com/yurifrl/nixos/releases/download/t480-v0.1.0/nixos-t480.iso
diskutil list
diskutil unmountDisk /dev/disk4
sudo dd if=nixos-t480.iso of=/dev/rdisk4 bs=4m
diskutil eject /dev/disk4
```

Linux — replace `sdb` with the stick shown by the first command:

```bash
curl -LO https://github.com/yurifrl/nixos/releases/download/t480-v0.1.0/nixos-t480.iso
lsblk
sudo dd if=nixos-t480.iso of=/dev/sdb bs=4M status=progress oflag=sync
```

Windows: open the ISO with [Rufus](https://rufus.ie), press **Start**, choose
**Write in DD Image mode**.

Boot the laptop from the stick, then type:

```bash
impala              # only for Wi-Fi: pick the network, type the password, press q
sudo install-t480
```

If it says there is no internet, this shows what is failing:

```bash
net-check
```

`install-t480` asks for: the disk to erase, a disk encryption passphrase, and a
login password for `yuri`. When it says done:

```bash
reboot
```

Pull the stick out.

### Option 2: netboot.xyz (ethernet cable only)

The stick is written once and always boots the newest installer.

Download: <https://boot.netboot.xyz/ipxe/netboot.xyz.img>

macOS — replace `disk4` with the stick shown by the first command:

```bash
curl -LO https://boot.netboot.xyz/ipxe/netboot.xyz.img
diskutil list
diskutil unmountDisk /dev/disk4
sudo dd if=netboot.xyz.img of=/dev/rdisk4 bs=1m
diskutil eject /dev/disk4
```

Linux — replace `sdb` with the stick shown by the first command:

```bash
curl -LO https://boot.netboot.xyz/ipxe/netboot.xyz.img
lsblk
sudo dd if=netboot.xyz.img of=/dev/sdb bs=1M status=progress oflag=sync
```

Windows: open the `.img` with [Rufus](https://rufus.ie) and press **Start**.

On the laptop:

1. Plug in the ethernet cable. Boot from the stick.
2. In the netboot.xyz menu pick **Utilities (UEFI)** → **Set Github username** → type `yurifrl` → Enter.
3. Press **Esc** to go back to the main menu and pick **yurifrl's Custom Menu**.
4. Wait for the download (about 1.5 GB), then at the prompt type:

```bash
sudo install-t480
```

It asks the same three questions as Option 1. When it says done:

```bash
reboot
```

Pull the stick out.

### After the first boot

Type the disk passphrase, log in as `yuri`, then:

```bash
net-check             # test the connection
sudo tailscale up     # join the tailnet
t480-upgrade          # later: update to the newest packages
```

Super+Q opens a terminal, Super+R the launcher, Super+N the Wi-Fi picker.
More in [docs/t480.md](docs/t480.md).
