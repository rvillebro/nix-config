## Agent skills

### Issue tracker

GitHub Issues (uses the `gh` CLI). See `docs/agents/issue-tracker.md`.

### Triage labels

Default canonical labels (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context; `CONTEXT.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

### Formatting

The flake's `formatter` output is alejandra; `nix fmt` runs it. Always point it at files (or `.` for the whole repo), with no args it reads stdin and fails:

```
nix fmt -- --check <files>   # verify (list files, or `.` for everything)
nix fmt <files>              # apply
```

The `--` forwards flags to alejandra; `nix fmt --check ...` without `--` fails (`unrecognised flag`).

### Grouping module options

In nix modules, write all options under the same top-level attribute together in one block (`services = { ... }`, `programs = { ... }`) instead of scattering `services.<name>.enable` lines across the file.

### Updating a NixOS host

To apply config changes to a NixOS machine from that machine (atlas, xps13, nixos-wsl), run from the repo root:

```
nixos-rebuild switch --sudo --flake .
```

`--flake .` selects the `nixosConfiguration` matching the current hostname, so no
`#<host>` suffix is needed. Do not use plain `sudo nixos-rebuild` here.

On core hosts (atlas, xps13) the owner runs `switch`; agents only build and diff.
Satellites (rpi4) are deployed from atlas instead, see below.

### Deploying a satellite

A Satellite (rpi4) may be redeployed by any agent on atlas without asking, with
this one command from the repo root (ADR 0010):

```
scripts/deploy-satellite rpi4
```

It deploys the working tree as it is (uncommitted changes included): it builds
on atlas, runs `nixos-rebuild test` on the satellite, checks that a fresh SSH
connection with `sudo -n true` still works, and only then runs `switch`. Both
`test` and `switch` deploy the store path it built. Extra arguments go to
`nixos-rebuild`.

- The flake only sees git-tracked files: `git add` new files before deploying,
  or the build leaves them out.
- Use only this wrapper. Don't call `nixos-rebuild --target-host` yourself, and
  never use it against a core host.
- If the lockout check fails, stop and tell the owner: the new config is active
  but not the boot default, and a power cycle of the satellite restores the
  previous generation.
- Don't add SSH keys, outbound credentials or private checkouts to a satellite,
  and don't widen its Tailscale access (`docs/tailscale-policy.md`).

### Verifying a config change

Evaluate a host/standalone attribute directly rather than reading the store path:

```
nix eval --raw '.#nixosConfigurations.<host>.config.<path>'          # NixOS hosts (xps13/rpi4/nixos-wsl)
nix eval --json '.#homeConfigurations."<profile>".config.<path>'    # standalone (rav@home, rav@t14s)
```

For systemd units, evaluate `<service>.serviceConfig` (not `systemd.units`/`unitText`). `nix run
.#formatter.*` and `nix eval` need `--check`/`--raw` care as shown.

### Parsing nix JSON output

`python3` and `jq` are **not** on the agent PATH. To read `nix eval --json` output, pipe it to a temp file
and use `nix run 'nixpkgs#jq' -- <filter> < /tmp/out.json`.
