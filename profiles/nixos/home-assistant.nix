# Home Assistant NixOS profile: podman oci-container, host-networked, with the
# Sonoff Zigbee dongle passthrough and a weekly restart timer. Imported by the
# atlas leaf; state is a fresh podman volume (nothing migrated from rpi4).
# The image is not updated on rebuilds unless the version tag changes here;
# pull = "newer" re-checks the registry at start for a re-pushed tag.
{pkgs, ...}: {
  virtualisation.podman = {
    enable = true;
    autoPrune.enable = true;
  };

  virtualisation.oci-containers = {
    backend = "podman";
    containers.home-assistant = {
      volumes = [
        "home-assistant:/config"
        "/etc/localtime:/etc/localtime:ro"
        "/run/dbus:/run/dbus:ro"
      ];
      image = "ghcr.io/home-assistant/home-assistant:2026.12.1";
      extraOptions = [
        "--network=host"
        "--device=/dev/serial/by-id/usb-Itead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_V2_ce0109eb7c4bef11be56c2a079f42d1b-if00-port0:/dev/ttyACM0"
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
}
