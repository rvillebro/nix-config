# Home Assistant as a podman oci-container: host-networked, with optional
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
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/dev/serial/by-id/usb-Itead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_V2_<serial>-if00-port0";
      description = ''
        Serial device of a local Zigbee coordinator, passed into the
        container as /dev/ttyACM0. Null (the default) passes no device, for
        a host whose Zigbee radio lives elsewhere.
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
    virtualisation = {
      podman = {
        enable = true;
        autoPrune.enable = true;
      };

      oci-containers = {
        backend = "podman";
        containers.home-assistant = {
          image = "ghcr.io/home-assistant/home-assistant:${cfg.version}";
          volumes = [
            "home-assistant:/config"
            "/etc/localtime:/etc/localtime:ro"
            "/run/dbus:/run/dbus:ro"
          ];
          extraOptions =
            ["--network=host"]
            ++ lib.optional (cfg.device != null) "--device=${cfg.device}:/dev/ttyACM0";
          serviceName = "home-assistant";
          pull = "newer";
          autoStart = true;
        };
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
