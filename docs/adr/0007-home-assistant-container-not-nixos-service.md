# Home Assistant runs as a podman container, not the NixOS service

*Executed 2026-12. Home Assistant moved from rpi4 to atlas with a complete
reset — no state was migrated; the Zigbee devices were re-paired once.*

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
- The firewall-open for port 8123 is set at the atlas leaf, not the profile:
  the profile carries no network posture; each host owns its own firewall
  decision at its leaf (atlas on, rpi4 overriding the server profile's
  firewall-off default).
- rpi4 dropped podman entirely — the binance collector is native systemd and
  no container consumers remained.
