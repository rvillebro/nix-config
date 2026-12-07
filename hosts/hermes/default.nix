{
  inputs,
  lib,
  pkgs,
  ...
}: let
  inherit (import ./settings.nix) tap mac hostAddress guestAddress prefix dns adminKeyFile;
  adminCredential = "hermes-admin-keys";
  authorizedKeys = "/run/hermes-ssh/authorized_keys";
in {
  imports = [inputs.microvm.nixosModules.microvm];

  microvm = {
    hypervisor = "qemu";
    vcpu = 4;
    mem = 8192;
    storeOnDisk = true;
    interfaces = [
      {
        type = "tap";
        id = tap;
        inherit mac;
      }
    ];
    volumes = [
      {
        image = "state.img";
        mountPoint = "/persist";
        size = 40960;
      }
    ];
    credentialFiles.${adminCredential} = adminKeyFile;
  };

  boot.initrd.kernelModules = ["qemu_fw_cfg"];

  networking = {
    hostName = "hermes";
    useNetworkd = true;
    useDHCP = false;
    enableIPv6 = false;
    nameservers = dns;
    firewall.allowedTCPPorts = [22];
  };

  systemd = {
    network.networks."10-hermes" = {
      matchConfig.MACAddress = mac;
      address = ["${guestAddress}/${toString prefix}"];
      routes = [{Gateway = hostAddress;}];
      networkConfig.LinkLocalAddressing = "no";
    };
    services.hermes-ssh-keys = {
      description = "Load the guest admin's public SSH keys from the VM credential";
      requiredBy = ["sshd.service"];
      before = ["sshd.service"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        RuntimeDirectory = "hermes-ssh";
        LoadCredential = adminCredential;
      };
      script = ''
        install -m 0644 "$CREDENTIALS_DIRECTORY/${adminCredential}" ${authorizedKeys}
      '';
    };
    tmpfiles.rules = [
      "d /persist/ssh 0700 root root -"
      "d /persist/hermes 0700 hermes hermes -"
    ];
  };

  services.openssh = {
    enable = true;
    authorizedKeysFiles = lib.mkForce [authorizedKeys];
    hostKeys = [
      {
        path = "/persist/ssh/host_ed25519_key";
        type = "ed25519";
      }
    ];
    settings = {
      AllowUsers = ["rav"];
      DisableForwarding = true;
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  users = {
    mutableUsers = false;
    # The only login key arrives at runtime, outside the NixOS lockout check.
    allowNoPasswordLogin = true;
    groups.hermes.gid = 450;
    users = {
      rav = {
        isNormalUser = true;
        extraGroups = ["wheel"];
      };
      hermes = {
        isSystemUser = true;
        uid = 450;
        group = "hermes";
        home = "/persist/hermes";
        shell = pkgs.bashInteractive;
      };
    };
  };
  security.sudo.wheelNeedsPassword = false;

  environment = {
    systemPackages = [inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default pkgs.chromium pkgs.curl];
    # Hermes's built-in fallback for a browser provided by the system image.
    etc."hermes/chromium-executable-path".text = lib.getExe pkgs.chromium;
  };

  system.stateVersion = "26.11";
}
