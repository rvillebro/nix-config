# Hermes on Atlas

Atlas builds and runs the `hermes` NixOS guest with [MicroVM.nix](https://microvm-nix.github.io/microvm.nix/declarative.html) and QEMU/KVM. There is no VM installer or libvirt registration. The guest runs from a read-only system image with no host directory shares or GPU passthrough. Its 40 GiB state disk is `/var/lib/microvms/hermes/state.img` on Atlas; it holds the guest SSH host key and `/persist/hermes`, including `~/.hermes`. Back up the state disk with the VM stopped. The disk contains secrets once Hermes is configured.

## First boot

1. From your admin machine, copy **only the public key** you want to authorize (use the same key you can use from the admin machine; its private half stays there):

   ```bash
   scp ~/.ssh/id_ed25519.pub rav@atlas:hermes-admin.pub
   ```

2. On Atlas, install the public key and apply the configuration from the repo root:

   ```bash
   sudo install -d -m 0755 /etc/hermes-vm
   sudo install -m 0644 ~/hermes-admin.pub /etc/hermes-vm/authorized_keys
   nixos-rebuild switch --sudo --flake .
   systemctl status microvm@hermes.service hermes-vm-network.service
   ```

   The VM starts at boot and skips startup if the key file is absent. If you install or replace the file after deployment, run `sudo systemctl restart microvm@hermes.service` to load it. On future Atlas rebuilds, guest system changes apply by restarting the VM without replacing its state disk.

3. From the admin machine, connect through Atlas and verify public HTTPS works but a new connection to Atlas's SSH server fails:

   ```bash
   ssh -J rav@atlas rav@10.77.48.2
   curl -fsS --max-time 10 https://example.com/ >/dev/null
   curl -v --max-time 5 telnet://10.77.48.1:22  # Expected: timeout, not an SSH banner.
   ```

4. Still inside the guest, switch to the unprivileged Hermes account:

   ```bash
   sudo -iu hermes
   hermes --version
   hermes model
   hermes doctor
   hermes
   ```

   Select a hosted provider and enter its credential in the guest, not in Nix or Git. Once chat works, use a public page to check local browsing. Chromium is installed by Nix and does not need a browser provider. The initial setup does not run a messaging gateway or publish a dashboard.

## Network and operations

The guest has a dedicated routed link to Atlas, with no LAN bridge or inbound port forwards. Atlas initiates SSH; Hermes cannot initiate connections to Atlas. The guest can use IPv4 HTTP(S) and NTP over `wlp5s0`, and DNS via the configured public resolvers. The host drops IPv6 forwarding for this guest and blocks non-public IPv4 destinations (including Atlas's current LAN). Revisit these rules before changing the uplink or introducing publicly addressed LAN routes or a local model endpoint.

The guest lives at `hosts/hermes/default.nix`. Atlas's VM service and network policy live at `hosts/atlas/hermes-vm.nix`. Both use `hosts/hermes/settings.nix` for their link addresses. To inspect the VM from Atlas:

```bash
sudo journalctl -u microvm@hermes.service -u hermes-vm-network.service -b
sudo nft list table inet hermes-vm
```
