# Host-wired User leaf for rpi4: base persona only. No dev profile: its
# unstable nodejs has no aarch64 binary cache hit and takes hours to compile
# on the Pi.
{
  imports = [
    ../../profiles/home/base.nix
  ];

  home = {
    username = "rav";
    homeDirectory = "/home/rav";
    # per-machine fact kept from the old hosts/rpi4/home leaf
    sessionVariables.TERM = "xterm-256color";
    stateVersion = "24.05";
  };

  programs.git.settings = {
    user.name = "Rasmus Villebro";
    user.email = "rasmus-villebro@hotmail.com";
  };
}
