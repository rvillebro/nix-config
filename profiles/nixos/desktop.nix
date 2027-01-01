# Desktop NixOS profile: the graphical-desktop capability (xps13 only) — the
# Umbriel session with the system services its desktop shell depends on, and
# the greetd login (ADR 0005).
{
  inputs,
  pkgs,
  ...
}: {
  imports = [
    inputs.noctalia-greeter.nixosModules.default
    inputs.umbriel.nixosModules.default
  ];

  networking.networkmanager.enable = true;

  programs = {
    # Kept for Electron/GTK apps even after GNOME removal (ADR 0004). Umbriel's
    # module also enables it, but HM's dconf.settings needs the system service
    # and this is the desktop capability, so it is declared here too.
    dconf.enable = true;

    # Registers the Umbriel session for the greeter (ADR 0005). The module
    # pulls in Umbriel's own portal (screencast) plus the GTK portal, sets
    # config.umbriel itself, and enables polkit (via wayland-session.nix);
    # the user config comes from the home profile (profiles/home/umbriel.nix),
    # with a writable ~/.config/umbriel/config.toml on top for experiments.
    umbriel.enable = true;
  };

  # File manager, from the Noctalia/Umbriel team; recolored by Noctalia's luciole
  # template (profiles/home/umbriel.nix). Only in unstable so far. Opened from the
  # launcher or Mod+Shift+E (profiles/home/umbriel/config.toml).
  environment.systemPackages = [pkgs.unstable.luciole];
  # Without this, folders open in Zed, which also claims inode/directory. Set
  # system-wide so ~/.config/mimeapps.list stays writable by apps.
  xdg.mime.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";

  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
  ];

  # polkit is enabled by Umbriel's module (wayland-session.nix) and the
  # noctalia-greeter module, so it is not repeated here.
  security.rtkit.enable = true;

  hardware.bluetooth.enable = true;

  services = {
    printing.enable = true;
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
    power-profiles-daemon.enable = true;
    # GNOME used to pull this in implicitly. Battery state for the shell and
    # apps, and throttled (nixos-hardware xps-13-9370) crashes on start
    # without the org.freedesktop.UPower D-Bus name.
    upower.enable = true;
    # Luciole needs GVfs for Trash and network locations.
    gvfs.enable = true;

    # Not a GNOME leftover: greetd's PAM config unlocks the keyring at login
    # (enableGnomeKeyring defaults to this option in the greetd module), and
    # it backs Electron/Bitwarden safeStorage. Deliberate, keep.
    gnome.gnome-keyring.enable = true;

    displayManager.noctalia-greeter = {
      enable = true;
      # Matches the "Shoji" lock screen: HinokiMoss (dark only, the greeter
      # has no day/night mode) over the night Enzan wallpaper, FiraCode, no
      # logo or scheme picker. Declared here rather than via Noctalia's
      # Greeter Sync, which needs polkit and keeps its state outside nix.
      settings = let
        p = (import ../home/noctalia-palettes.nix).HinokiMoss.dark;
      in {
        session.default = "Umbriel";
        user.default = "rav";
        appearance = {
          scheme = "Synced";
          theme_mode = "dark";
          font_family = "FiraCode Nerd Font";
          hide_logo = true;
          scheme_selector_position = "hidden";
          power_buttons_position = "bottom-right";
          # The greeter's palette keys; surface_variant and outline map to
          # the shell's surface_container and outline_variant.
          palette = {
            inherit
              (p)
              primary
              on_primary
              secondary
              on_secondary
              tertiary
              on_tertiary
              error
              on_error
              surface
              on_surface
              on_surface_variant
              shadow
              hover
              on_hover
              ;
            surface_variant = p.surface_container;
            outline = p.outline_variant;
          };
          wallpaper = {
            path = "${pkgs.hinokimoss-wallpapers}/enzan-dark.png";
            fill_color = p.surface;
          };
        };
        # Date language comes from LC_TIME in /etc/locale.conf (Danish).
        clock = {
          time_format = "{:%H:%M}";
          date_format = "%A %d %b";
          time_font_size = 64;
        };
        keyboard.layout = "dk";
        cursor = {
          theme = "everforest-cursors";
          size = 24;
          path = pkgs.everforest-cursors;
        };
      };
    };
  };

  # Umbriel's module wires the portals itself: xdg-desktop-portal-umbriel for
  # screencast, xdg-desktop-portal-gtk (via wayland-session.nix) for
  # file-picker dialogs and the Settings (dark-mode) interface, and
  # config.umbriel = ["umbriel" "gtk"].
}
