{
  imports = [
    ../../profiles/home/base.nix
    ../../profiles/home/dev.nix
  ];

  home = {
    username = "rav";
    homeDirectory = "/home/rav";
    stateVersion = "26.11";
  };

  programs.git.settings.user = {
    name = "Rasmus Villebro";
    email = "rasmus-villebro@hotmail.com";
  };
}
