# Headless server. Home Assistant moved here from rpi4 via the
# home-assistant module (the Zigbee dongle stays on rpi4); hermes runs as a
# microvm. The Binance collector moved here from rpi4.
{
  inputs,
  outputs,
  config,
  pkgs,
  ...
}: let
  # rpi4's Wi-Fi (wlan0) and Ethernet (end0) MACs, for the satellite-lan
  # table below.
  rpi4Macs = "dc:a6:32:19:b9:f9, dc:a6:32:19:b9:f8";
in {
  imports = [
    inputs.disko.nixosModules.disko
    (import ./disko.nix {})
    ./hardware-configuration.nix
    ../../modules/nixos/home-manager-wiring.nix
    outputs.nixosModules
    ../../profiles/nixos/base.nix
    ./hermes-vm.nix
  ];

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    # Build rpi4's uncached aarch64 derivations (mainly its nixos-hardware
    # kernel) here under QEMU, deploying with --target-host rav@rpi4. Also
    # adds aarch64-linux to nix's extra-platforms.
    binfmt.emulatedSystems = ["aarch64-linux"];
  };

  networking = {
    hostName = "atlas";
    networkmanager.enable = true;
    firewall = {
      enable = true;
      # Home Assistant runs on the host network: 8123 is the web UI, 21063
      # the HomeKit Bridge. UDP: mDNS/zeroconf (5353) and SSDP (1900)
      # discovery replies are multicast, which conntrack does not match,
      # and Shelly CoIoT (5683) pushes are unsolicited. 1883 is Mosquitto,
      # for Zigbee2MQTT on rpi4 over the LAN (password-authenticated).
      allowedTCPPorts = [8123 21063 1883];
      allowedUDPPorts = [5353 1900 5683];
      # Allow the tailnet through the firewall without touching normal rules.
      trustedInterfaces = ["tailscale0"];
    };
    # Satellite isolation on the LAN (ADR 0010, #83): rpi4 may open only
    # MQTT (1883) to atlas; every other new connection from it is dropped.
    # Replies to connections atlas opens (SSH deploys) are unaffected.
    # Matched on rpi4's MACs (Wi-Fi and Ethernet) rather than an address, so it covers IPv4
    # and its rotating IPv6 privacy addresses without a DHCP reservation.
    # Defense in depth only: root on rpi4 can change its MAC. The real
    # boundary is that a satellite holds no credentials; a VLAN on the
    # router would be the real LAN fix. A drop in this extra table is final
    # even though the iptables firewall would otherwise accept.
    nftables = {
      enable = true;
      tables.satellite-lan = {
        family = "inet";
        content = ''
          chain input {
            type filter hook input priority -5; policy accept;
            ether saddr { ${rpi4Macs} } ct state new tcp dport 1883 accept
            ether saddr { ${rpi4Macs} } ct state new counter drop
          }
        '';
      };
    };
  };

  myConfig = {
    # No Zigbee device: the dongle stays on rpi4 (ground floor) for radio
    # reach, bridged in over MQTT by Zigbee2MQTT (ADR 0008).
    home-assistant.enable = true;

    # Binance market-data collectors (stream and rest); rav reads the data
    # through the module's `data` group.
    binance-collector = {
      stream = {
        enable = true;
        configFile = ./binance/stream_config.json;
      };
      rest = {
        enable = true;
        configFile = ./binance/rest_config.json;
      };
      readers = ["rav"];
    };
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
    tailscale = {
      enable = true;
      openFirewall = true;
    };
    # MQTT broker for Home Assistant and the Zigbee2MQTT bridge on rpi4
    # (ADR 0008), open on the LAN with one password-authenticated user per
    # client. Passwords come from sops (ADR 0009); mosquitto loads them via
    # LoadCredential, so the root-only secret files are fine.
    mosquitto = {
      enable = true;
      listeners = [
        {
          port = 1883;
          users = {
            zigbee2mqtt = {
              passwordFile = config.sops.secrets."mosquitto/zigbee2mqtt".path;
              acl = ["readwrite #"];
            };
            homeassistant = {
              passwordFile = config.sops.secrets."mosquitto/homeassistant".path;
              acl = ["readwrite #"];
            };
          };
        }
      ];
    };
  };

  # Secrets (ADR 0009). The zigbee2mqtt password is shared with rpi4, so it
  # lives in mqtt.yaml (encrypted to both hosts); the rest is atlas-only.
  sops.secrets = {
    "mosquitto/zigbee2mqtt" = {
      sopsFile = ../../secrets/mqtt.yaml;
      restartUnits = ["mosquitto.service"];
    };
    "mosquitto/homeassistant" = {
      sopsFile = ../../secrets/atlas.yaml;
      restartUnits = ["mosquitto.service"];
    };
  };

  # CUDA binary cache for NVIDIA packages (extra-*, so it appends to the
  # caches already set in the shared base profile).
  nix.settings = {
    extra-substituters = ["https://cache.nixos-cuda.org"];
    extra-trusted-public-keys = [
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  environment.systemPackages = [
    # Herdr connects over SSH and needs hc on the non-interactive PATH.
    pkgs.unstable.herdr-core
    # GPU monitor; NVIDIA-only build, the card is the only GPU of interest.
    pkgs.nvtopPackages.nvidia
  ];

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
