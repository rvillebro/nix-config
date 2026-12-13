# Satellite NixOS profile (ADR 0010): a small, exposable host that agents on
# atlas may redeploy without a password, through scripts/deploy-satellite.
# Wheel gets passwordless sudo, and sshd is hardened like atlas (keys only,
# no root login). Only nix-managed keys count: ~/.ssh/authorized_keys is
# ignored, so a key added by hand never becomes root. Declares no options and
# sets no identity: which keys may log in belongs to the Host leaf.
{...}: {
  security.sudo.wheelNeedsPassword = false;

  services.openssh = {
    authorizedKeysInHomedir = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };
}
