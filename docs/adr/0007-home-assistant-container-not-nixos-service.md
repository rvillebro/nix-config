# Home Assistant runs as a podman container, not the NixOS service

*Executed 2026-12. Home Assistant moved from rpi4 to atlas with a complete
reset — no state was migrated; the Zigbee devices are re-paired once the
Zigbee bridge (below) lands.*

When moving Home Assistant hosting from rpi4 to atlas, we reconsidered the
container choice and kept it: HA runs as a podman oci-container (image pinned
to a version tag, bumped deliberately), not `services.home-assistant` and not
a dedicated microvm.

## Considered options

- **`services.home-assistant`** (NixOS service) was the tempting "pure nix"
  option, but rejected: nixpkgs lags upstream HA releases, the package is
  community-maintained and upstream explicitly does not support non-container
  installs, and many integrations need extra Python deps fought through
  `extraPackages`. Since HA config is UI-managed state either way (the
  onboarding-created config accumulates in the config volume), the service's
  declarative-purity advantage is mostly illusory.
- **A dedicated microvm** (hermes-style) was rejected as overkill: a whole
  guest eval, state disk, and networking for one service on a single-user
  trusted box.
- **Podman container** kept: upstream's supported install method, version
  controlled by image tag, custom integrations trivial, and the config was
  already battle-tested in this repo.

## Consequences

- HA lives in `modules/nixos/home-assistant.nix` under `myConfig.home-assistant`
  (enable / device / version); atlas enables it, rpi4 does not.
- The Zigbee dongle stays on rpi4: atlas sits in the basement, out of radio
  reach of the devices, while rpi4 is central on the ground floor. atlas runs
  HA without a device (`device` is null); bridging Zigbee to HA (planned:
  Zigbee2MQTT on rpi4, Mosquitto on atlas) is a follow-up. Until it lands,
  rpi4 keeps running its previously deployed HA and is not rebuilt.
- HA's firewall ports (8123, HomeKit, discovery) are set at the atlas leaf,
  not the module: the module carries no network posture, and each host owns
  its firewall decision at its leaf (both atlas and rpi4 run with the
  firewall on; the server profile no longer sets it).
- rpi4 dropped podman entirely — the binance collector is native systemd and
  no container consumers remained.
