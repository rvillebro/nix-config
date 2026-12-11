# Secrets via sops-nix, keyed by SSH host keys

*Executed 2026-12. Replaces the hand-made secret files of ADR 0008.*

The repo is public, so secrets were kept out of it and created by hand on each
host (the Mosquitto password files on atlas, `secret.yaml` on rpi4). This had
three problems. Nothing recorded which secrets a host needs. A shared value
(the Zigbee2MQTT MQTT password) had to be kept in sync on two machines by
hand. And the Zigbee network key had no backup.

## Considered options

- **agenix**: one age file per secret, minimal. Rejected because it cannot
  render config files, and rpi4's `secret.yaml` combines a shared secret with
  a host-only one.
- **sops-nix** chosen: YAML files with only values encrypted (diffs stay
  readable), per-file recipients through `.sops.yaml` creation rules, and
  `sops.templates` to render files that mix several secrets.

## Decision

- The flake input `sops-nix` is imported by `profiles/nixos/base.nix`, so every
  host has the module. It stays inert until a host declares `sops.secrets`.
- Hosts decrypt with their SSH host key (the module's default, from
  `services.openssh.hostKeys`). `.sops.yaml` lists each host's key converted
  with `ssh-to-age`. The admin recipient is rav's SSH key, used natively by
  sops, so editing needs no separate age key.
- Files are split by who may read them:
  - `secrets/mqtt.yaml`: admin, atlas and rpi4. Holds the zigbee2mqtt MQTT
    password.
  - `secrets/atlas.yaml`: admin and atlas.
  - `secrets/rpi4.yaml`: admin and rpi4. Holds the Zigbee network key.
- Secrets are referenced by `config.sops.secrets.<name>.path` (under
  `/run/secrets`), never read into the Nix store. A sandboxed unit gets them
  through `LoadCredential` rather than reading `/run/secrets` directly.
- Only secrets needed at activation time belong here. Values needed while
  Nix evaluates the config (for example the private `cryptic` fetchGit)
  cannot use sops-nix.

## Working with it

```
nix run nixpkgs#sops -- secrets/<file>.yaml             # edit (decrypts with ~/.ssh/id_ed25519)
nix run nixpkgs#sops -- updatekeys secrets/<file>.yaml  # after changing .sops.yaml recipients
ssh-keyscan -t ed25519 <host> | nix run nixpkgs#ssh-to-age   # a new host's recipient
```

A reinstalled host gets a new host key, so it cannot decrypt until its
recipient is updated in `.sops.yaml` and the files are re-keyed. Restoring the
old `/etc/ssh/ssh_host_ed25519_key` avoids the re-key.
