# No `mkDefault`/`mkForce` in profiles; priority hooks live only inside modules

*Proposed 2026-11. Amends ADR 0002: the `mkDefault`-in-profile / override-at-leaf pattern it prescribes is dropped. Everything else in ADR 0002 (the coherent-bundle criterion for modules, the `myConfig` namespace, the collection shape) remains standing.*

Profiles set plain values. The default-vs-override idiom — `lib.mkDefault` in a base/profile fact, `lib.mkForce` or a plain value at the leaf — is retired: it hides which value is actually in effect (every reader must mentally simulate module priorities instead of reading a value), and it turns "a base fact" into "a base fact unless someone disagrees", which is exactly the hidden coupling ADR 0003 removed between profiles.

`lib.mkDefault` and `lib.mkForce` remain available, but only **inside a real module**: a module author may use `mkDefault` for the fallback of an option it declares itself, because that option namespace is the module's own contract. No profile, host, or user reaches for priority operators to win a merge against another layer.

When a knob genuinely varies per leaf, there are two resolutions, in order of preference:

- **It is not a base fact — the leaf owns it.** The profile does not set it; every leaf sets its own plain value. Consistent with ADR 0003: the leaf's imports plus its own settings are the complete, readable inventory.
- **It is a coherent multi-knob bundle — promote it to a module** per ADR 0002's criterion, where the module declares the option and provides the default.

A single varying knob is deliberately *not* enough to trigger a module (that was ADR 0002's point and it stands); the first resolution is the default outcome — if that leaves every leaf repeating the same value, the value was a base fact after all and belongs in the profile, plain.

## Consequences

- Existing profile `mkDefault`s are converted to plain values on touch; `profiles/nixos/base.nix` (`time.timeZone`) and `profiles/nixos/server.nix` (`networking.firewall.enable`) are the known instances.
- `hosts/*/hardware-configuration.nix` files are `nixos-generate-config` output, not hand-written layers; their `mkDefault`s are untouched boilerplate, not a violation.
- The glossary's Profile entry ("plain values, or `mkDefault` where a leaf is expected to override") is updated to plain values only; the Option entry ("no layer reaches for them by default") already says this and stands.
- A future leaf that wants a different `EDITOR` than the base profile's plain `EDITOR = "hx"` cannot win the merge — that is intentional friction: make it a base fact or give it a module.
