# Satellite tier: agents deploy small hosts, core hosts stay manual

*Decided 2026-12 (issue #73). rpi4 is the first Satellite.*

Coding agents should be able to rebuild machines on their own, but every
rebuild needed the owner's sudo password. Rebuilding a NixOS machine is the
same as root on it: whoever can activate a config can put anything in it. So
the question is not how to wrap the rebuild safely, but which machines an
agent (or a prompt injection riding inside one) may hold root on.

## Decision

Hosts are split into two tiers.

- **Core hosts** (atlas, xps13) are unchanged. Sudo asks for a password, the
  owner runs `switch`, and agents may only build and diff.
- **Satellites** (rpi4) are small, exposable Hosts that any agent on atlas may
  redeploy without a password. Losing one to an attacker must not reach
  beyond it.

Out of scope: nixos-wsl (rebuilt by hand) and hermes (deployed as part of
atlas, and given no deploy rights).

### Satellite rules

1. **Passwordless sudo for wheel and hardened sshd** (keys only, no
   keyboard-interactive login, no root login), set by importing
   `profiles/nixos/satellite.nix`. The Profile also sets
   `services.openssh.authorizedKeysInHomedir = false`, a plain value (ADR
   0006), so sshd reads only the nix-managed file and keys added by hand to
   `~/.ssh/authorized_keys` are ignored. The Profile sets no identity.
2. **Keys only from core hosts and the owner's phone**, declared in the Host
   leaf (`users.users.rav.openssh.authorizedKeys.keys`). Every key listed is
   root on the satellite.
3. **No outbound credentials** apart from narrow service credentials, such as
   the Mosquitto password, which only allows MQTT. In particular no SSH key
   registered on GitHub (a satellite could otherwise push to this repo, whose
   commits are later deployed to core hosts), and no checkouts of private
   repos.
4. **Tailscale isolation.** Satellites are tagged `tag:satellite` and core
   hosts `tag:core`. Core may reach satellites on all ports; satellites get
   no outbound grants. The policy text lives in `docs/tailscale-policy.md`
   and is applied by hand in the admin console. The hosts keep trusting
   `tailscale0`; the ACL does the restricting. Home traffic between machines
   (such as zigbee2mqtt on rpi4 to Mosquitto on atlas) goes over the LAN;
   Tailscale is only for reaching them from outside home. On the LAN, atlas
   drops every new connection from a satellite except the service ports it
   needs (today MQTT 1883), matched on the satellite's MAC in an nftables
   table in atlas's Host leaf (#83). That is defense in depth only, since
   root on a satellite can change its MAC; a VLAN on the router would be the
   real LAN boundary.
5. **Deploys only through `scripts/deploy-satellite`, run from atlas.** It
   builds on atlas, runs `nixos-rebuild test`, checks a fresh SSH connection
   with `sudo -n true`, and only then runs `switch`. `test` and `switch` both
   deploy the store path built in the first step (`--store-path`), so what
   becomes the boot default is exactly what passed the check. A config that
   breaks SSH or sudo is never made the boot default, so a power cycle
   recovers. It
   deploys the working tree as it is, so satellites can be used to
   experiment. Deploying from xps13 is not supported, so atlas does not have
   to trust xps13 as a build client.

The first deploy that turns on passwordless sudo is run by the owner through
the same wrapper, with `--ask-sudo-password`.

## Considered options

- **An MCP server or deploy service on a core host** that agents call to
  deploy. Rejected: it runs as the owner's user and holds the owner's
  credentials, so it adds convenience, not a security boundary. An agent that
  can call it can deploy anything it can write. The boundary is the tier
  itself: what an agent can reach as root is only worth a satellite.
- **deploy-rs** for its automatic rollback ("magic rollback"). Rejected for
  now as a new tool for one Pi; the wrapper's test-then-switch plus a power
  cycle covers the same failure. Worth revisiting with more satellites.
  colmena and comin were not adopted for the same reason.
- **Passwordless sudo on core hosts, gated by branch protection or a separate
  agent identity.** Rejected: core hosts hold what the owner cares about, and
  any password-free root path there is open to prompt injection.

## Consequences

- Adding a new Satellite takes all of these:
  - its Host leaf imports `profiles/nixos/satellite.nix` and declares
    `users.users.rav` in `wheel` with `openssh.authorizedKeys.keys` listing
    only core hosts and the owner's phone;
  - it enables `services.openssh` and has a `nixosConfigurations` entry;
  - it is added to `SATELLITES` in `scripts/deploy-satellite`;
  - it is tagged `tag:satellite` in the Tailscale admin console and listed in
    `docs/tailscale-policy.md` (it gets no grants; services it needs on core
    hosts are reached over the LAN);
  - its Wi-Fi or Ethernet MAC gets the same rules in atlas's `satellite-lan`
    nftables table, opening only the ports it needs;
  - it is listed under Satellite in `CONTEXT.md` and in AGENTS.md's
    "Deploying a satellite";
  - the owner bootstraps it once with
    `scripts/deploy-satellite <host> --ask-sudo-password`, after atlas's key
    can log in.
- Every key on a satellite's list is root there; adding one is a decision
  reviewed in git.
- The wrapper's lockout check is the only safety net. There is no automatic
  rollback; recovery from a failed check is a power cycle.
