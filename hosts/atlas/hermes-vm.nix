{
  inputs,
  lib,
  outputs,
  pkgs,
  config,
  ...
}: let
  inherit (import ../hermes/settings.nix) tap uplink hostAddress guestAddress prefix dns adminKeyFile;
  vmUnit = "microvm@hermes.service";
  tapUnit = "microvm-tap-interfaces@hermes.service";
  networkUnit = "hermes-vm-network.service";
in {
  imports = [inputs.microvm.nixosModules.host];

  microvm.vms.hermes = {
    evaluatedConfig = outputs.nixosConfigurations.hermes;
    restartIfChanged = true;
  };

  # Global IPv4 forwarding must be on for the guest to reach the uplink
  # (per-interface forwarding is off unless the global switch is set).
  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = 1;
    "net.ipv4.conf.${tap}.forwarding" = 1;
    "net.ipv4.conf.${uplink}.forwarding" = 1;
  };

  networking = {
    networkmanager.unmanaged = ["interface-name:${tap}"];
    # Leave the Atlas host firewall unchanged (iptables backend) even though
    # nftables.enable above makes firewall.package default to pkgs.nftables,
    # whose PATH lacks the iptables binary the iptables backend needs.
    firewall = {
      backend = "iptables";
      package = pkgs.iptables;
    };
    nftables = {
      enable = true;
      tables.hermes-vm = {
        family = "inet";
        content = ''
          set non_public_v4 {
            type ipv4_addr
            flags interval
            elements = { 0.0.0.0/8, 10.0.0.0/8, 100.64.0.0/10, 127.0.0.0/8,
                         169.254.0.0/16, 172.16.0.0/12, 192.0.0.0/24, 192.0.2.0/24,
                         192.168.0.0/16, 198.18.0.0/15, 198.51.100.0/24,
                         203.0.113.0/24, 224.0.0.0/4, 240.0.0.0/4 }
          }

          chain input {
            type filter hook input priority -5; policy accept;
            # Allow replies to Atlas-initiated IPv4 connections (e.g. SSH), not new ones.
            iifname "${tap}" ip saddr ${guestAddress} ct state established,related accept
            iifname "${tap}" counter drop
          }

          chain forward {
            type filter hook forward priority -5; policy accept;
            # Use only the Wi-Fi uplink. Do not forward to/from the LAN, other VMs,
            # or VPN interfaces. IPv6 and spoofed source addresses fall through to drop.
            iifname "${tap}" ip daddr @non_public_v4 counter drop
            iifname "${tap}" oifname "${uplink}" ip saddr ${guestAddress} tcp dport { 80, 443 } accept
            iifname "${tap}" oifname "${uplink}" ip saddr ${guestAddress} ip daddr { ${lib.concatStringsSep ", " dns} } meta l4proto { tcp, udp } th dport 53 accept
            iifname "${tap}" oifname "${uplink}" ip saddr ${guestAddress} udp dport 123 accept
            iifname "${tap}" counter drop
            iifname "${uplink}" oifname "${tap}" ip daddr ${guestAddress} ct state established,related accept
            oifname "${tap}" counter drop
          }

          chain postrouting {
            type nat hook postrouting priority srcnat; policy accept;
            iifname "${tap}" oifname "${uplink}" ip saddr ${guestAddress} masquerade
          }
        '';
      };
    };
  };

  systemd = {
    # The disk will eventually contain model credentials and browser state.
    tmpfiles.settings."10-microvm"."${config.microvm.stateDir}/hermes".d.mode = lib.mkForce "0700";
    services = {
      "microvm@hermes" = {
        # Do not boot an inaccessible guest before an admin public key has been supplied.
        unitConfig.ConditionPathExists = adminKeyFile;
        bindsTo = [networkUnit];
        after = [networkUnit];
        serviceConfig.UMask = "0077";
      };

      hermes-vm-network = {
        description = "Configure the private link to the Hermes VM";
        requires = [tapUnit];
        bindsTo = ["nftables.service"];
        after = [tapUnit "nftables.service"];
        partOf = [vmUnit];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${lib.getExe' pkgs.iproute2 "ip"} address replace ${hostAddress}/${toString prefix} dev ${tap}";
        };
      };
    };
  };
}
