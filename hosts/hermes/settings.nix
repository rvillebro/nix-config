{
  tap = "tap-hermes";
  uplink = "wlp5s0"; # Atlas's Wi-Fi interface
  mac = "02:00:00:48:00:02";
  hostAddress = "10.77.48.1";
  guestAddress = "10.77.48.2";
  prefix = 30;
  dns = ["9.9.9.9" "149.112.112.112"];
  adminKeyFile = "/etc/hermes-vm/authorized_keys"; # Public keys only; provision on Atlas.
}
