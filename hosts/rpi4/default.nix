# rpi4 host leaf: the complete inventory of the machine — its profiles, its
# hardware, and the Users it declares — plus the binance module wiring, the
# Zigbee2MQTT bridge (ADR 0008), and the handful of plain per-box overrides
# true of this box.
{
  inputs,
  outputs,
  pkgs,
  ...
}: {
  imports = [
    ../../modules/nixos/home-manager-wiring.nix
    inputs.hardware.nixosModules.raspberry-pi-4
    ../../profiles/nixos/base.nix
    ../../profiles/nixos/server.nix
    outputs.nixosModules
  ];

  # Declared Users: rav, at the system level and via home-manager.
  users.users.rav = {
    isNormalUser = true;
    description = "Rasmus Villebro";
    extraGroups = ["wheel"];
  };
  home-manager.users.rav = import ../../users/rav/rpi4.nix;

  nix.settings.trusted-users = ["rav"];

  myConfig.binance-collector = {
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

  boot = {
    # Kernel comes from nixos-hardware's raspberry-pi-4 module (nixpkgs
    # removed linux_rpi4).
    initrd.availableKernelModules = ["xhci_pci" "usbhid" "usb_storage"];
    loader = {
      grub.enable = false;
      generic-extlinux-compatible.enable = true;
    };
  };

  fileSystems."/" = {
    device = "/dev/disk/by-label/NIXOS_SD";
    fsType = "ext4";
    options = ["noatime"];
  };

  networking = {
    hostName = "rpi4";
    networkmanager.enable = true;
    # Firewall on; the tailnet is trusted. SSH (port 22) stays open on the
    # LAN too via openssh's default openFirewall, as a fallback if tailscale
    # is down.
    firewall = {
      enable = true;
      trustedInterfaces = ["tailscale0"];
    };
  };

  hardware.enableRedistributableFirmware = true;

  services = {
    openssh.enable = true;
    tailscale = {
      enable = true;
      openFirewall = true;
    };

    # Zigbee bridge (ADR 0008): the dongle stays here on the ground floor for
    # radio reach; Home Assistant on atlas consumes it over MQTT. The web UI
    # (8080) is reachable over the tailnet only.
    zigbee2mqtt = {
      enable = true;
      settings = {
        # Settings schema version (zigbee2mqtt's CURRENT_VERSION). Without it
        # every start re-runs the v1 migration on the freshly copied file; a
        # newer zigbee2mqtt migrates up from here on its own.
        version = 5;
        homeassistant.enabled = true;
        serial = {
          port = "/dev/serial/by-id/usb-Itead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_V2_ce0109eb7c4bef11be56c2a079f42d1b-if00-port0";
          adapter = "ember";
        };
        # Mosquitto on atlas over the LAN (router DNS), independent of
        # tailscale. The password must match atlas's
        # /var/lib/mosquitto-secrets/zigbee2mqtt; add it to secret.yaml by
        # hand as `mqtt_password: ...`.
        mqtt = {
          server = "mqtt://atlas.lan:1883";
          user = "zigbee2mqtt";
          password = "!secret.yaml mqtt_password";
        };
        frontend = {
          enabled = true;
          port = 8080;
        };
        advanced = {
          # Kept out of this (public) repo: secret.yaml in the data dir is
          # seeded with GENERATE below, and zigbee2mqtt writes the generated
          # key back into it on first start.
          network_key = "!secret.yaml network_key";
          # Not secret (broadcast in beacons), but fixed here: the module
          # recopies configuration.yaml on every start, so GENERATE would
          # re-roll them and orphan every paired device.
          pan_id = 2001; # 0x07d1
          ext_pan_id = [178 94 5 179 43 75 67 11];
        };
      };
    };
  };

  # Seed secret.yaml once so zigbee2mqtt generates the network key on its
  # first start (runs in the data dir as the service user, umask 0077).
  systemd.services.zigbee2mqtt.serviceConfig.ExecStartPre = [
    (pkgs.writeShellScript "zigbee2mqtt-seed-secret" ''
      [ -e secret.yaml ] || echo 'network_key: GENERATE' > secret.yaml
    '')
  ];

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "24.05";
}
