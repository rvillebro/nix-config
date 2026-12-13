# rpi4 host leaf: the complete inventory of the machine — its profiles, its
# hardware, and the Users it declares — plus the Zigbee2MQTT bridge
# (ADR 0008) and the handful of plain per-box overrides true of this box.
{
  inputs,
  outputs,
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../../modules/nixos/home-manager-wiring.nix
    inputs.hardware.nixosModules.raspberry-pi-4
    ../../profiles/nixos/base.nix
    ../../profiles/nixos/server.nix
    ../../profiles/nixos/satellite.nix
    outputs.nixosModules
  ];

  # Declared Users: rav, at the system level and via home-manager.
  users.users.rav = {
    isNormalUser = true;
    description = "Rasmus Villebro";
    extraGroups = ["wheel"];
    # Satellite (ADR 0010): wheel has passwordless sudo, so every key here is
    # root on this box. Only core hosts and the owner's phone (herdr).
    openssh.authorizedKeys.keys = [
      # atlas
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM+ASWxPmbc8FIcpGTf/UhR6XVcNRiKOevlY+9cB5lAR rav@atlas"
      # xps13
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJrdj+7K7UUybLCi/MQrk4JTVQsbIFNbCAdlovPLB/qy rasmus-villebro@hotmail.com"
      # The owner's phone (herdr)
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHQUmHd14aU+h0IDgGxAALWuEKSm5bDAQWxZ4aDsACF0 herdr-mobile"
    ];
  };
  home-manager.users.rav = import ../../users/rav/rpi4.nix;

  nix.settings.trusted-users = ["rav"];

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

  # Herdr connects over SSH and needs hc on the non-interactive PATH.
  environment.systemPackages = [pkgs.unstable.herdr-core];

  services = {
    # Only the nix-managed keys (users.users.rav above) count: keys added by
    # hand to ~/.ssh/authorized_keys are ignored. mkForce because the openssh
    # module's default list includes that file.
    openssh = {
      enable = true;
      authorizedKeysFiles = lib.mkForce ["/etc/ssh/authorized_keys.d/%u"];
    };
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
        # tailscale. Both `!secret.yaml` values come from sops (below).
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

  # Secrets (ADR 0009). zigbee2mqtt reads `!secret.yaml <key>` from its data
  # dir, so sops renders secret.yaml and ExecStartPre copies it in on every
  # start. The MQTT password is shared with atlas's broker (mqtt.yaml); the
  # network key is rpi4-only and is stored as a YAML flow list in a string,
  # e.g. "[1, 2, ..., 16]", so the template renders it as a list.
  sops = {
    secrets = {
      "mosquitto/zigbee2mqtt".sopsFile = ../../secrets/mqtt.yaml;
      "zigbee2mqtt/network_key".sopsFile = ../../secrets/rpi4.yaml;
    };
    templates."zigbee2mqtt-secret.yaml" = {
      restartUnits = ["zigbee2mqtt.service"];
      content = ''
        mqtt_password: ${config.sops.placeholder."mosquitto/zigbee2mqtt"}
        network_key: ${config.sops.placeholder."zigbee2mqtt/network_key"}
      '';
    };
  };

  # The unit is sandboxed (PrivateUsers), so the root-owned rendered file is
  # handed over by systemd as a credential, then copied into the data dir by
  # ExecStartPre (as the service user, in the data dir).
  systemd.services.zigbee2mqtt.serviceConfig = {
    LoadCredential = ["secret.yaml:${config.sops.templates."zigbee2mqtt-secret.yaml".path}"];
    ExecStartPre = [
      "${pkgs.coreutils}/bin/install -m 0600 \${CREDENTIALS_DIRECTORY}/secret.yaml secret.yaml"
    ];
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "24.05";
}
