# Tailscale policy

The tailnet policy that keeps satellites apart from core hosts (#73, #76). With
it, a compromised satellite can't reach atlas's SSH or any other core service
over the tailnet. Core hosts are tagged `tag:core` (atlas, xps13) and
satellites `tag:satellite` (rpi4). Core hosts reach satellites on every port.
Satellites reach core hosts only on the service ports they need, which today
is MQTT (1883). The owner's own untagged devices (the phone and anything else
logged in as the owner) keep reaching everything.

The hosts keep trusting `tailscale0` in their firewalls, because this policy
does the restricting. It is not managed as code: the text below is the source
of truth, and the owner pastes it into the admin console by hand.

## Policy

```hujson
// Tailnet policy for rvillebro/nix-config. Source of truth: docs/tailscale-policy.md.
// Tailscale policies are default-deny: anything not granted below is blocked.
{
	// Only the tailnet admin (the owner) may apply these tags.
	"tagOwners": {
		"tag:core":      ["autogroup:admin"], // atlas, xps13
		"tag:satellite": ["autogroup:admin"], // rpi4
	},

	"grants": [
		// The owner's untagged devices (phone etc.) reach every device on
		// every port, as they did under the default allow-all policy.
		{"src": ["autogroup:member"], "dst": ["*"], "ip": ["*"]},
		// ...and may keep using exit nodes ("*" doesn't cover the internet).
		{"src": ["autogroup:member"], "dst": ["autogroup:internet"], "ip": ["*"]},

		// Core hosts reach each other and the owner's devices as before.
		{"src": ["tag:core"], "dst": ["tag:core", "autogroup:member"], "ip": ["*"]},

		// Core hosts reach satellites on every port (SSH, deploys, the
		// zigbee2mqtt web UI on 8080, ...).
		{"src": ["tag:core"], "dst": ["tag:satellite"], "ip": ["*"]},

		// Satellites reach core hosts only on the service ports they need.
		// Today: Mosquitto on atlas (MQTT, 1883), for zigbee2mqtt on rpi4.
		// This targets all of tag:core rather than atlas alone. Scoping it to
		// atlas would need either a host alias with atlas's tailnet IP
		// (hardcoded, and silently wrong if the node is re-added) or a
		// third, atlas-only tag. xps13 runs no MQTT broker, so 1883 on xps13
		// leads nowhere; revisit with a per-service tag if core hosts grow
		// services that satellites must not reach.
		// Satellites get no grant to each other or to the owner's devices.
		{"src": ["tag:satellite"], "dst": ["tag:core"], "ip": ["tcp:1883"]},
	],

	// No "ssh" section: the hosts run OpenSSH, not Tailscale SSH.
}
```

Notes on what the policy does and doesn't cover:

- **zigbee2mqtt doesn't use the tailnet today.** rpi4 reaches Mosquitto at
  `mqtt://atlas.lan:1883` over the LAN (`hosts/rpi4/default.nix`), so the 1883
  grant only matters if that ever moves to the tailnet. It is kept so that a
  switch to the tailnet doesn't need a policy change, and because it is the
  only port rpi4 talks to atlas on. Nothing else in `hosts/rpi4` points at
  atlas.
- **The LAN is out of scope.** The policy only gates tailnet traffic. rpi4 can
  still reach atlas's LAN-open ports (SSH 22, 1883, 8123, 21063) over the LAN.
- **DNS keeps working.** MagicDNS is answered locally by each node's
  `100.100.100.100` resolver and isn't gated by grants, so satellites keep
  resolving tailnet names. No host in the repo sets custom DNS, subnet routes
  or exit nodes for satellites.
- **Return traffic is allowed.** Grants are stateful, so atlas's SSH sessions
  to rpi4 work without a reverse grant.
- **Taildrop** only sends between devices owned by the same user, so once
  tagged, atlas, xps13 and rpi4 can no longer send or receive Taildrop files.

## Applying it by hand

1. **Back up the current policy.** In the [admin console](https://login.tailscale.com/admin/acls/file),
   open *Access controls*, copy the existing policy file and keep it somewhere
   safe, so you can paste it back if something breaks. If it holds anything
   besides the default allow-all rule (custom `nodeAttrs`, `autoApprovers`,
   `hosts`, an `ssh` section you use), merge those into the policy above
   before pasting.
2. **Paste the policy.** Replace the policy file with the block above and
   save. Do this before tagging: a tag must exist in `tagOwners` before it
   can be applied to a device. Until the devices are tagged, nothing changes,
   because every device is still an untagged owner device.
3. **Tag the devices.** In *Machines*, for each device use the `...` menu,
   *Edit ACL tags*:
   - atlas: `tag:core`
   - xps13: `tag:core`
   - rpi4: `tag:satellite`

   Tagging changes two things for each device:
   - **Key expiry is disabled.** Tagged devices don't expire, so they won't
     drop off the tailnet when their node key would have expired. Note in
     #76 which devices had expiry enabled before.
   - **Ownership moves from your user to the tag.** The device no longer
     counts as yours: it falls out of `autogroup:member` and `autogroup:self`,
     loses Taildrop, and is reached only through the tag grants above.
4. **Verify** (each from the named host, over the tailnet):
   - atlas can SSH to rpi4: `ssh rpi4 true` from atlas.
   - xps13 can SSH to rpi4: `ssh rpi4 true` from xps13.
   - rpi4 can't open SSH to atlas over the tailnet. From rpi4,
     `timeout 5 bash -c "</dev/tcp/$(tailscale ip -4 atlas)/22"` must fail
     (time out), while
     `timeout 5 bash -c "</dev/tcp/$(tailscale ip -4 atlas)/1883"` succeeds.
     Use the tailnet IP: `ssh atlas` may resolve to the LAN address.
   - zigbee2mqtt on rpi4 stays connected to Mosquitto on atlas:
     `journalctl -u zigbee2mqtt -n 50` on rpi4 shows no MQTT disconnects, and
     Zigbee devices still update in Home Assistant on atlas.
   - Your phone still reaches atlas, xps13 and rpi4 (e.g. herdr over SSH to
     rpi4).

   If anything fails, paste the backed-up policy from step 1 back in, keeping
   the `tagOwners` block from above so the tags on the devices stay defined.
   An allow-all rule (`"*"` to `"*:*"`) covers tagged devices too.
