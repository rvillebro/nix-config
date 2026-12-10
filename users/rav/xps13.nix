# Host-wired User leaf for xps13: base + dev + gui + umbriel personas.
{pkgs, ...}: {
  imports = [
    ../../profiles/home/base.nix
    ../../profiles/home/dev.nix
    ../../profiles/home/gui.nix
    ../../profiles/home/umbriel.nix
  ];

  home = {
    username = "rav";
    homeDirectory = "/home/rav";
    stateVersion = "24.05";
  };

  home.packages = [
    pkgs.unstable.herdr-desktop
    pkgs.yazi
    pkgs.lazygit
  ];

  # Shadow the packaged herdr-app.desktop so launching from the app launcher
  # focuses the running window: herdr-app's own second-launch raise carries no
  # activation token, so Umbriel ignores it.
  xdg.desktopEntries.herdr-app = {
    name = "Herdr";
    comment = "Terminals and coding agents that keep running";
    exec = "umbriel-focus-or-spawn herdr-app herdr-app";
    icon = "herdr-app";
    categories = ["Development"];
    settings.StartupWMClass = "herdr-app";
  };

  programs = {
    delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        dark = true;
        navigate = true;
        line-numbers = true;
      };
    };

    lazygit = {
      enable = true;
      settings.git.diffRenderers = [
        {command = "delta --{{colorScheme}} --paging=never";}
      ];
    };

    zoxide = {
      enable = true;
      enableBashIntegration = true;
    };

    git.settings = {
      user.name = "Rasmus Villebro";
      user.email = "rasmus-villebro@hotmail.com";
    };
  };
}
