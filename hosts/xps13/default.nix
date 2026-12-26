# xps13 host leaf: the complete inventory of the machine — its profiles, its
# hardware, and the Users it declares — plus the handful of plain per-box
# overrides true of only this box.
{inputs, ...}: {
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/home-manager-wiring.nix
    inputs.hardware.nixosModules.dell-xps-13-9370
    ../../profiles/nixos/base.nix
    ../../profiles/nixos/desktop.nix
    ../../profiles/nixos/media-server.nix # dormant, zero-consumer
  ];

  nix.settings = {
    trusted-users = ["rav"];

    # Umbriel's project binary cache — without it the compositor compiles a
    # large C++23 codebase locally. Matches the pinned `umbriel/cachix` input.
    # The noctalia cache serves both the Noctalia shell and the greeter
    # (verified: the greeter build is published there); matches the pinned
    # `noctalia/cachix` and `noctalia-greeter/cachix` inputs.
    extra-substituters = [
      "https://umbriel.cachix.org"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  # Declared Users: rav, at the system level and via home-manager.
  users.users.rav = {
    isNormalUser = true;
    description = "Rasmus Villebro";
    extraGroups = ["networkmanager" "wheel"];
  };
  home-manager.users.rav = import ../../users/rav/xps13.nix;

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    plymouth.enable = true;
    consoleLogLevel = 0;
    kernelParams = [
      "quiet"
      "udev.log_level=0"
    ];
  };

  networking = {
    hostName = "xps13";
    firewall.enable = false;
  };

  services = {
    # Firmware updates from LVFS. Only makes them available; installing one is
    # always a manual `fwupdmgr update`.
    fwupd.enable = true;

    tailscale = {
      enable = true;
      openFirewall = true;
    };
  };

  # xps13-specific nixpkgs additions (appended to the shared base overlays).
  nixpkgs.overlays = [inputs.nur.overlays.default];

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "24.05";
}
