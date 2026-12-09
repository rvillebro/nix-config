# Server NixOS profile: openssh for headless machines, with the firewall off
# (rpi4's posture; a host wanting the firewall on owns that decision at its
# leaf, per ADR 0006's plain-values rule).
{...}: {
  services.openssh.enable = true;

  # Plain value, not mkDefault (ADR 0006): open posture for this role.
  networking.firewall.enable = false;
}
