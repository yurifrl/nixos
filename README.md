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

Boot the laptop from the stick. The installer starts by itself and asks for:
the Wi-Fi network (only without a cable), the disk to erase, a disk encryption
passphrase, and a login password for `yuri`. At the end it reboots; pull the
stick out.

If it stops for any reason, start it again; it resumes where it failed and
keeps what it already downloaded:

```bash
cly-linux t480 install
```

To see what is wrong with the connection:

```bash
cly-linux net check
```

`cly-linux` on its own lists every command. The up arrow recalls them.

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
4. Wait for the download (about 550 MB). The installer starts by itself and
   works exactly as in Option 1, including `cly-linux t480 install` to resume.

### After the first boot

Type the disk passphrase, log in as `yuri`, then:

```bash
cly-linux                  # list every command
cly-linux net check        # test the connection
sudo tailscale up     # join the tailnet
gh auth login         # GitHub, needed to clone DotFiles
git clone https://github.com/yurifrl/DotFiles ~/DotFiles
git clone https://github.com/yurifrl/nixos ~/nixos
task -d ~/DotFiles nixos:upgrade   # later: pull, bump flake.lock, switch, push
```

Super+Q opens a terminal, Super+R the launcher, Super+N the Wi-Fi picker.
More in [docs/t480.md](docs/t480.md).
