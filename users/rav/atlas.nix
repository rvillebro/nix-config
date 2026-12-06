{
  imports = [../../profiles/home/base.nix];

  home = {
    username = "rav";
    homeDirectory = "/home/rav";
    stateVersion = "26.05";
  };

  programs.git.settings.user = {
    name = "Rasmus Villebro";
    email = "rasmus-villebro@hotmail.com";
  };
}
