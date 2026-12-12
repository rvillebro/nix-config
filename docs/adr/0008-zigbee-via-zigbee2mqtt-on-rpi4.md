# Zigbee reaches Home Assistant via Zigbee2MQTT on rpi4

*Executed 2026-12, alongside the Home Assistant move to atlas (ADR 0007).
Secret handling superseded by ADR 0009: the MQTT passwords and the network
key now come from sops-nix instead of hand-made files.*

Home Assistant moved to atlas, but atlas sits in the basement, out of radio
reach of the Zigbee devices. rpi4, central on the ground floor, has always
reached them reliably, so the Sonoff dongle stays on rpi4 and its network has
to be carried to HA on atlas.

## Considered options

- **Move the dongle to atlas** (a USB extension at most) was rejected: the
  basement floor is the problem, and a radio there would lose devices that
  rpi4 reaches today.
- **Serial over TCP (`ser2net` on rpi4, ZHA on atlas via `socket://`)** was
  the smallest change, but rejected: the dongle is an EFR32 (EZSP/ember), whose
  serial protocol is timing-sensitive; HA's docs warn against networked
  coordinators, and a network hiccup can reset the Zigbee stack.
- **Zigbee2MQTT on rpi4, Mosquitto on atlas** chosen: the timing-sensitive
  radio stack runs next to the dongle and only MQTT messages cross the
  network, which tolerates latency and reconnects. Both are native NixOS
  services, so rpi4 still needs no container runtime. The devices were being
  re-paired anyway (ADR 0007's reset), so leaving ZHA cost nothing extra.

## Consequences

- rpi4 runs `services.zigbee2mqtt` (adapter `ember`, HA discovery on); atlas
  runs `services.mosquitto`, and HA's MQTT integration points at
  `localhost:1883`. Both are plain leaf config, not `myConfig` modules: each has
  one consumer and the nixpkgs modules already are the bundle (ADR 0002).
- MQTT crosses the plain LAN, not the tailnet, so Zigbee does not depend on
  tailscale being up: Zigbee2MQTT targets `atlas.lan` (router DNS) and atlas
  opens 1883 on the LAN. In exchange the broker is password-authenticated,
  one user per client (`zigbee2mqtt`, `homeassistant`). The clear-text
  password files live in `/var/lib/mosquitto-secrets/` on atlas, and
  Zigbee2MQTT reads its copy from `secret.yaml` (`mqtt_password`); both are
  created by hand, since the repo is public and has no secrets tooling yet.
- The Zigbee network key lives in `/var/lib/zigbee2mqtt/secret.yaml` on rpi4,
  not in the repo: it is seeded with `GENERATE` and zigbee2mqtt writes the key
  back. `pan_id`/`ext_pan_id` are fixed in nix instead, because the NixOS
  module recopies `configuration.yaml` on every start and would re-roll them.
  Losing `secret.yaml` means re-pairing every device, so it should be backed up.
- Devices are managed in the Zigbee2MQTT web UI on rpi4 (port 8080, tailnet
  only), not in HA.
