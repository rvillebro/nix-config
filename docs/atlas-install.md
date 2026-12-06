# Install Atlas

Atlas is a headless NixOS server. Keep a monitor and keyboard attached until
Wi-Fi and SSH work after installation. Use the x86-64 graphical NixOS installer
and boot it in UEFI mode (disable Secure Boot for this setup). Enable AMD SVM
in firmware for KVM.

## Connect the live installer to Wi-Fi

Use the live desktop's network menu to join your Wi-Fi. Open a terminal and
check that the adapter is connected and the Nix binary cache is reachable:

```bash
nmcli device status
curl -fsS https://cache.nixos.org/nix-cache-info
```

If no Wi-Fi adapter appears, check `rfkill list` and confirm Wi-Fi is enabled
in firmware before proceeding. The live installer's Wi-Fi profile does not
carry over to the installed system.

## Select the disk and install

Get a copy of this repo that includes the Atlas configuration. If the changes
are only on your admin machine, copy the updated working tree to the installer
instead of cloning an older revision. In a terminal in the repo root, identify
Atlas's 2 TB NVMe by model and serial number:

```bash
lsblk -d -o NAME,SIZE,MODEL,SERIAL,TRAN
ls -l /dev/disk/by-id/nvme-*
```

**Disko erases the selected disk.** Replace the placeholder below with the
verified whole-disk path, not a `-partN` entry. Stop if you're unsure which disk
is correct. Disko will ask for confirmation before wiping the disk, then create
and mount a 1 GiB EFI partition and an ext4 root partition on the remaining
space. No `nixos-generate-config` step is needed: Atlas already includes boot
hardware settings, and Disko supplies the filesystem configuration.

```bash
disk=/dev/disk/by-id/nvme-REPLACE_WITH_VERIFIED_DISK_ID
if test -d /sys/firmware/efi/efivars &&
  [[ "$disk" == /dev/disk/by-id/nvme-* ]] && test -b "$disk" &&
  test "$(lsblk -dn -o TYPE "$disk")" = disk &&
  ! mountpoint -q /mnt && ! mountpoint -q /mnt/boot; then
  sudo nix --extra-experimental-features 'nix-command flakes' \
    run --inputs-from "path:$PWD" disko -- --mode destroy,format,mount \
    --argstr disk "$disk" ./hosts/atlas/disko.nix &&
    findmnt --mountpoint /mnt &&
    findmnt --mountpoint /mnt/boot &&
    sudo nixos-install --flake path:.#atlas --no-root-passwd &&
    sudo nixos-enter --root /mnt -c 'passwd rav'
else
  echo 'Stopped: boot in UEFI mode, select the correct whole NVMe, and leave /mnt and /mnt/boot unmounted.' >&2
fi
```

If `nixos-install` fails after Disko has mounted both partitions, fix the error
and retry `nixos-install` without rerunning the destructive Disko step.

Set a strong password for console login and `sudo`. Reboot into Atlas (remove the
installer USB) and log in as `rav` at the console.

## Connect Atlas to Wi-Fi and test SSH

```bash
nmcli device wifi list
sudo nmcli --ask device wifi connect 'YOUR_SSID'
ip -br addr
```

NetworkManager prompts for the Wi-Fi password and saves the connection on Atlas
for automatic reconnection. Keep the password out of the repo and shell history.

Put the public SSH key for your admin machine in `~/.ssh/authorized_keys`, with
`~/.ssh` mode `0700` and the file mode `0600`. SSH password and root login are
disabled. Reboot once more and test `ssh rav@<atlas-ip>` from your admin machine
using Atlas's Wi-Fi IP before removing the monitor and keyboard.

Verify that `/dev/kvm` exists and `virsh -c qemu:///system list --all` works as
`rav`. Libvirt is enabled, but no guests are provisioned yet. Keep Hermes and
its headless browser in a dedicated guest when adding it; design its network
rules before giving it access to the LAN or host services.
