{
  # Point-to-point link between Atlas and the Hermes guest.
  # A /30 is the smallest usable subnet, yielding exactly the two host
  # addresses below (.1 Atlas, .2 guest; .0 network, .3 broadcast). The range
  # is carved from RFC 1918 10/8 far from common LAN/VPN defaults (192.168/16,
  # 172.16/12, low 10.x) so it cannot collide with routes on Atlas; the whole
  # of 10/8 is already a non-public destination for the guest.
  # The MAC uses the locally-administered prefix 02: (no collision with real
  # NICs); its last octet mirrors the guest address .2.
  tap = "tap-hermes";
  uplink = "wlp5s0"; # Atlas's Wi-Fi interface
  mac = "02:00:00:48:00:02";
  hostAddress = "10.77.48.1";
  guestAddress = "10.77.48.2";
  prefix = 30;
  dns = ["9.9.9.9" "149.112.112.112"];
  adminKeyFile = "/etc/hermes-vm/authorized_keys"; # Public keys only; provision on Atlas.
}
