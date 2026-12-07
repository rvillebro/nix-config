# Headless server. The shared server profile currently deploys rpi4's
# Home Assistant and Zigbee hardware, so Atlas only imports the base profile.
{
  inputs,
  pkgs,
  ...
}: {
  imports = [
    inputs.disko.nixosModules.disko
    (import ./disko.nix {})
    ./hardware-configuration.nix
    ../../modules/nixos/home-manager-wiring.nix
    ../../profiles/nixos/base.nix
    ./hermes-vm.nix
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

  services = {
    openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };
    xserver.videoDrivers = ["nvidia"];
  };

  # CUDA binary cache for NVIDIA packages (extra-*, so it appends to the
  # caches already set in the shared base profile).
  nix.settings = {
    extra-substituters = ["https://cache.nixos-cuda.org"];
    extra-trusted-public-keys = [
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  # Herdr connects over SSH and needs hc on the non-interactive PATH.
  environment.systemPackages = [pkgs.unstable.herdr-core];

  virtualisation.libvirtd.enable = true;

  # NVIDIA GPU (headless compute). `open` requires Turing (RTX 20xx) or
  # newer; older cards need `open = false`. Kept explicit: the module
  # refuses to guess for driver >= 560.
  hardware = {
    graphics.enable = true;
    nvidia = {
      open = true;
      # Keeps the driver loaded on the headless box, avoiding init latency
      # and headless edge cases.
      nvidiaPersistenced = true;
    };
    # Lets Docker/Podman expose the GPU via `--device nvidia.com/gpu=all`.
    nvidia-container-toolkit.enable = true;
  };

  users.users.rav = {
    isNormalUser = true;
    linger = true; # Keep Herdr terminals running after the last SSH session ends.
    description = "Rasmus Villebro";
    extraGroups = ["wheel" "libvirtd" "networkmanager"];
  };
  home-manager.users.rav = import ../../users/rav/atlas.nix;

  system.stateVersion = "26.11";
}
