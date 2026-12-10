# Server NixOS profile: openssh for headless machines. The profile carries no
# firewall posture; each host owns that decision at its leaf (ADR 0006).
{...}: {
  services.openssh.enable = true;
}
