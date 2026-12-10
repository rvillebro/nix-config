# Home Assistant as a podman oci-container: host-networked, with the Sonoff
# Zigbee dongle passthrough and a weekly restart timer. State is a plain
# podman volume; the image version is pinned and bumped deliberately.
{
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.myConfig.home-assistant;
in {
  options.myConfig.home-assistant = {
    enable = lib.mkEnableOption "the Home Assistant container";

    device = lib.mkOption {
      type = lib.types.str;
      default = "/dev/serial/by-id/usb-Itead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_V2_ce0109eb7c4bef11be56c2a079f42d1b-if00-port0";
      description = ''
        Serial device of the Zigbee coordinator, passed into the container
        as /dev/ttyACM0. Defaults to the Sonoff Zigbee 3.0 dongle's stable
        by-id path; a host with a different coordinator overrides it.
      '';
    };

    version = lib.mkOption {
      type = lib.types.str;
      default = "2026.12.1";
      description = ''
        Pinned ghcr image version. Not updated on rebuilds unless the
        version changes here; pull = "newer" re-checks the registry at
        start for a re-pushed tag.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.podman = {
      enable = true;
      autoPrune.enable = true;
    };

    virtualisation.oci-containers = {
      backend = "podman";
      containers.home-assistant = {
        image = "ghcr.io/home-assistant/home-assistant:${cfg.version}";
        volumes = [
          "home-assistant:/config"
          "/etc/localtime:/etc/localtime:ro"
          "/run/dbus:/run/dbus:ro"
        ];
        extraOptions = [
          "--network=host"
          "--device=${cfg.device}:/dev/ttyACM0"
        ];
        serviceName = "home-assistant";
        pull = "newer";
        autoStart = true;
      };
    };

    systemd = {
      timers.home-assistant-timer = {
        description = "Weekly home-assistant restart timer";
        timerConfig = {
          OnCalendar = "Sun 03:00:00";
          Persistent = false;
          Unit = "home-assistant-restart.service";
        };
        wantedBy = ["timers.target"];
      };

      services.home-assistant-restart = {
        description = "Home-assistant restart service";
        path = [pkgs.systemd];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "systemctl try-restart home-assistant.service";
        };
      };
    };
  };
}
