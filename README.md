# My nix-config

This is my nix configuration

## Table of Contents

- [NixOS on Atlas](docs/atlas-install.md)
- [NixOS on XP13](#nixos-on-xp13)
  - [Network](#network)
  - [Partitioning](#partitioning)
  - [Formatting](#formatting)
  - [Installation](#installation)
- [NixOS on Raspberry PI 4](#nixos-on-raspberry-pi-4)
  - [Prepare SD imade](#prepare-sd-imade)
  - [Installation](#installation-1)
- [NixOS on Windows Subsystems](#nixos-on-windows-subsystems)
  - [Build WSL image](#build-wsl-image)
- [Standalone Home Manager](#standalone-home-manager)
  - [First activation](#first-activation)
  - [Subsequent activations](#subsequent-activations)
  - [Notes](#notes)


# NixOS on XP13

To install fresh from NixOS minimal installer.
First initiate a sudo shell and load danish keys:

```bash
sudo loadkeys dk
sudo -i
loadkeys dk
```

## Network

To set up wireless network, enter the `wpa_cli`:
```bash
systemctl start wpa_supplicant
wpa_cli
```
To add a network do the following:
```bash
add_network
set_network 0 ssid "<network name>"
set_network 0 psk "<network password>"
set_network 0 key_mgmt WPA-PSK
enable_network 0
```

## Partitioning

```bash
parted -a optimal /dev/nvme0n1 -- mklabel gpt
parted -a optimal /dev/nvme0n1 -- mkpart root ext4 512MB -8GB
parted -a optimal /dev/nvme0n1 -- mkpart swap linux-swap -8GB 100%
parted -a optimal /dev/nvme0n1 -- mkpart ESP fat32 1MB 512MB
parted -a optimal /dev/nvme0n1 -- set 3 esp on
```

## Formatting

```bash
mkfs.ext4 -L nixos /dev/nvme0n1p1
mkswap -L swap /dev/nvme0n1p2
mkfs.fat -F 32 -n boot /dev/nvme0n1p3
```

## Installation

```bash
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot/efi
mount /dev/disk/by-label/boot /mnt/boot/efi'
swapon /dev/nvme0n1p2
nixos-install --flake github:rvillebro/nix-config#xps13
```

# NixOS on Raspberry PI 4

## Prepare SD imade

Find latest image at https://hydra.nixos.org/job/nixos/release-24.11/nixos.sd_image.aarch64-linux.
Download and unpack NixOS SD image.

```bash
nix shell nixpkgs#wget nixpkgs#zstd
wget <link>
zstd --decompress <filepath to image>
```

Flash SD image on SD card using RPI imager

```bash
nix shell nixpkgs#rpi-imager
rpi-imager
```

Select unpacked image and the SD card to flash.

Once done, put the SD card in the Raspberry PI and boot it.

## Installation

```bash
sudo nixos-rebuild boot --flake github:rvillebro/nix-config#rpi4
sudo reboot
```

Once rebooted, login to root and set a password for your user.

# NixOS on Windows Subsystems

## Build WSL image

Requires a system with flakes-enabled Nix. Inside this checkout, run:

```bash
sudo nix run .#nixosConfigurations.nixos-wsl.config.system.build.tarballBuilder
```

The resulting `nixos.wsl` file is placed in the working directory.

## Installation on Windows

With WSL 2.4.4 or later, in PowerShell:

```powershell
wsl --install --from-file nixos.wsl
```

For older WSL versions:

```powershell
wsl --import NixOS %USERPROFILE%\NixOS nixos.wsl --version 2
```

Then launch with `wsl -d NixOS` and set a password for your user.

# Standalone Home Manager

Besides the NixOS hosts, this flake exposes standalone Home Manager configurations for user profiles: `rav@home`, `rav@t14s` (work laptop), `rav@work-server-cpu` and `rav@work-server-gpu` (see `homeConfigurations` in `flake.nix`).

## First activation

On a machine where `home-manager` is not yet installed, run it straight from its flake:

```bash
nix run github:nix-community/home-manager/release-26.11 -- switch --flake github:rvillebro/nix-config#rav@home -b backup
```

If you have the repo cloned locally (e.g. when testing changes), point `--flake` at the checkout instead:

```bash
nix run github:nix-community/home-manager/release-26.11 -- switch --flake .#rav@home -b backup
```

`-b backup` renames existing files that would be overwritten to `<file>.backup` instead of aborting the switch.

## Subsequent activations

After the first activation, `home-manager` is available in the user profile, so from the repo root simply run:

```bash
home-manager switch --flake .#rav@home -b backup
```

## Notes

- The release branch in the `nix run` command (`release-26.11`) must match the `home-manager` input pinned in `flake.lock`.
- Home Manager does not update flake inputs automatically; run `nix flake update` in the repo before switching to pick up newer revisions.

