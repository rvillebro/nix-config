# Headless server. The shared server profile currently deploys rpi4's
# Home Assistant and Zigbee hardware, so Atlas only imports the base profile.
{inputs, ...}: {
  imports = [
    inputs.disko.nixosModules.disko
    (import ./disko.nix {})
    ./hardware-configuration.nix
    ../../modules/nixos/home-manager-wiring.nix
    ../../profiles/nixos/base.nix
  ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  networking = {
    hostName = "atlas";
    networkmanager.enable = true;
    firewall.enable = true;
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  virtualisation.libvirtd.enable = true;

  users.users.rav = {
    isNormalUser = true;
    description = "Rasmus Villebro";
    extraGroups = ["wheel" "libvirtd"];
  };
  home-manager.users.rav = import ../../users/rav/atlas.nix;

  system.stateVersion = "26.05";
}
