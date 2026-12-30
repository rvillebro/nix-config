# Umbriel home profile: the desktop session for graphical machines —
# theming, the Noctalia shell, idle locking, and clipboard tooling (ADR 0005).
# Imported explicitly by the User leaf (ADR 0003). The compositor config
# (keybinds, autostart, rules) is ./umbriel/config.toml, installed read-only
# as ~/.config/umbriel/nix.toml; see umbrielConfigStub below.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  # Exact cursor theme directory name under the package's share/icons —
  # xcursor resolves by directory name (case-sensitive), and the greeter
  # resolves the same way, so login and session cursors match.
  cursorName = "everforest-cursors";
  cursorSize = 24;

  # HinokiMoss wallpapers (pkgs/modules/default/hinokimoss-wallpapers), linked
  # at a stable path so a picked wallpaper survives rebuilds.
  wallpaperDir = "${config.xdg.dataHome}/wallpapers/hinokimoss";
  # Noctalia's directory_light/dark are ignored in auto mode, so this picks
  # the day or night version itself: at startup and whenever the theme flips.
  # It keeps the chosen design (enzan, enso, sansui) and swaps its -dark/-light
  # half; with no design chosen it starts at enzan; any other picture is left.
  wallpaperFollowMode = pkgs.writeShellScript "noctalia-wallpaper-follow-mode" ''
    noctalia=${config.programs.noctalia.package}/bin/noctalia
    dir=${wallpaperDir}
    mode=$($noctalia msg theme-mode-get)
    cur=$($noctalia msg wallpaper-get)
    case "$cur" in
      "$dir"/*-dark.png | "$dir"/*-light.png)
        name=''${cur##*/}
        name=''${name%-*}
        ;;
      */share/noctalia/assets/* | "") name=enzan ;;
      *) [ -e "$cur" ] && exit 0 || name=enzan ;;
    esac
    want="$dir/$name-$mode.png"
    [ "$cur" = "$want" ] || $noctalia msg wallpaper-set "$want"
  '';

  # Umbriel reads ~/.config/umbriel/config.toml, which stays a writable file
  # the user owns: Umbriel applies its includes first and the including file
  # last, so local experiments there sit on top of nix.toml and apply on save.
  # Noctalia's umbriel template also expects its noctalia.toml include there.
  # The stub is only written when config.toml is missing, never over it; on
  # every switch an existing config.toml that no longer includes nix.toml
  # gets a warning instead.
  umbrielConfigStub = pkgs.writeText "umbriel-config-stub.toml" ''
    # Local Umbriel config. The managed config is nix.toml, from
    # profiles/home/umbriel/config.toml in nix-config; edit that and rebuild
    # to make a change permanent. Settings below are applied on top of it.
    [include]
    files = ["nix.toml"]

    [include.optional]
    files = ["noctalia.toml"]
  '';
in {
  imports = [inputs.noctalia.homeModules.default];

  home.packages = with pkgs; [
    # Base GTK theme that Noctalia's GTK templates recolor (see gtk below).
    adw-gtk3
    wl-clipboard
    cliphist
    # Focus an app's existing window, or launch it if none is open. For
    # single-instance apps (e.g. herdr-app) whose second launch only pokes the
    # running instance over IPC without forwarding its XDG activation token:
    # the compositor rightly ignores the token-less self-raise, so ask Umbriel
    # to focus the window directly instead.
    (writeShellApplication {
      name = "umbriel-focus-or-spawn";
      runtimeInputs = [jq];
      text = ''
        if [ "$#" -lt 2 ]; then
          echo "usage: umbriel-focus-or-spawn <app-id> <command> [args...]" >&2
          exit 2
        fi
        app_id=$1
        shift
        id=$(umbriel windows --json \
          | jq -r --arg a "$app_id" 'first(.[] | select(.app_id == $a) | .id) // empty')
        if [ -n "$id" ]; then
          exec umbriel msg window-focus "$id"
        fi
        exec "$@"
      '';
    })
  ];

  home.pointerCursor = {
    enable = true;
    package = pkgs.everforest-cursors;
    name = cursorName;
    size = cursorSize;
    gtk.enable = true;
  };

  # GTK colors come from Noctalia's gtk3/gtk4 templates (theme.templates
  # below): at runtime they write ~/.config/gtk-{3,4}.0/noctalia.css plus a
  # gtk.css importing it, and switch the GSettings gtk-theme between adw-gtk3
  # and adw-gtk3-dark as theme.mode flips. So home-manager must not set a GTK
  # theme (it would pin gtk-theme in dconf and own gtk-4.0/gtk.css); it only
  # handles icons and installs the adw-gtk3 base theme.
  gtk = {
    enable = true;
    theme = null;
    gtk4.theme = null;
    iconTheme = {
      package = pkgs.papirus-icon-theme;
      name = "Papirus-Dark";
    };
  };

  # Apps read dark mode from the GSettings key
  # org.gnome.desktop.interface color-scheme (via the xdg-desktop-portal).
  # Noctalia owns that key now: with theme.sync_color_scheme (default on) it
  # writes prefer-light/prefer-dark as theme.mode "auto" flips with the sun,
  # so it is deliberately not pinned through dconf.settings here.

  # One JSON file per palette; pick another in Noctalia (Settings → Theme)
  # or by changing theme.custom_palette below.
  xdg = {
    configFile =
      lib.mapAttrs' (name: palette:
        lib.nameValuePair "noctalia/palettes/${name}.json" {text = builtins.toJSON palette;})
      (import ./noctalia-palettes.nix)
      // {"umbriel/nix.toml".source = ./umbriel/config.toml;};
    dataFile."wallpapers/hinokimoss".source = pkgs.hinokimoss-wallpapers;
  };

  programs = {
    noctalia = {
      enable = true;
      # Changes made in Noctalia's settings GUI land in
      # ~/.local/state/noctalia/settings.toml and override these values.
      settings = {
        shell = {
          font_family = "FiraCode Nerd Font";
          # Privilege prompts (pkexec and other polkit requests) need an agent in
          # the session; Noctalia has one built in, off by default.
          polkit_agent = true;
          # Soft rather than glass: panels mostly open over text-heavy
          # windows, where glass lets the text behind show through.
          panel.transparency_mode = "soft";
          # Spotlight-style launcher: one search field, a compact list and
          # icon-only category chips. No pins; usage ordering fills the start.
          launcher = {
            layout = "simple";
            categories = true;
            category_icons_only = true;
            app_grid = false;
            compact = true;
            sort_by_usage = true;
          };
          # Session (power) menu, opened from the bar's power button or
          # Mod+Escape (bound in ./umbriel/config.toml). Suspend locks
          # explicitly; lid-close and other external sleep lock too, through
          # lockscreen.lock_before_suspend (on by default). Escape suspends
          # straight from the lock screen, which shows no power buttons.
          session.actions = [
            {
              action = "lock";
              shortcut = "1";
            }
            {
              action = "logout";
              shortcut = "2";
            }
            {
              action = "lock_and_suspend";
              label = "Suspend";
              shortcut = "3";
              lockscreen_shortcut = "Escape";
            }
            {
              action = "reboot";
              shortcut = "4";
            }
            {
              action = "shutdown";
              variant = "primary";
              shortcut = "5";
            }
          ];
        };
        theme = {
          # Light by day, dark from sunset; the schedule comes from [location].
          mode = "auto";
          source = "custom";
          custom_palette = "HinokiMoss";
          # Recolor GTK3/GTK4 apps, Umbriel (window borders, title and tab bars,
          # overview), Ghostty, Helix, btop and Luciole from the palette, following the
          # mode. The umbriel template adds its include to
          # ~/.config/umbriel/config.toml itself; btop.conf is not nix-managed,
          # so the btop template selects its theme there.
          templates = {
            builtin_ids = ["gtk3" "gtk4" "umbriel" "ghostty" "helix" "btop" "luciole"];
            # herdr, herdr-app and Zed: community templates, fetched once from
            # api.noctalia.dev and cached in ~/.local/state/noctalia. Their
            # configs live outside nix: herdr-app and Zed select the noctalia
            # theme in their own settings.json.
            enable_community_templates = true;
            community_ids = ["herdr" "herdr-app" "zed"];
          };
        };
        # Sunrise/sunset for theme auto mode (and night light, weather).
        location.address = "Copenhagen, Denmark";
        # The picker (control center, or the launcher's /wall) browses the
        # HinokiMoss set; the hooks keep it on the half matching the theme.
        wallpaper.directory = wallpaperDir;
        hooks = {
          started = "${wallpaperFollowMode}";
          theme_mode_changed = "${wallpaperFollowMode}";
        };
        # "Ma" bar: one floating bar, no inner pills, few widgets. The bell sits
        # left of the clock; a power button replaces the control-center icon
        # (Mod+C still opens it). Bluetooth sits beside the network icon,
        # always shown so its right-click power toggle stays reachable.
        # Wallpaper, clipboard and brightness live in the control center (or
        # the launcher's /wall).
        bar.main = {
          radius = 16;
          margin_edge = 8;
          background_opacity = 0.84;
          capsule = false;
          widget_spacing = 10;
          start = ["launcher" "workspaces"];
          center = ["notifications" "clock"];
          end = ["media" "tray" "network" "bluetooth" "volume" "battery" "session"];
        };
        widget = {
          # Dots: an unlabeled pill for the active workspace.
          workspaces = {
            style = "regular";
            show_labels = false;
          };
          clock.format = "{:%A %d %b  %H:%M}";
          # Only there while something is actually playing.
          media = {
            hide_when_no_media = true;
            hide_when_idle = true;
          };
          # Glyph only; the label is revealed on hover.
          network.peek = true;
          bluetooth.peek = true;
          volume.peek = true;
          battery.peek = true;
        };
        # "Shoji" lock screen: the desktop frosts over (blurred, charcoal tint)
        # and fades in; a bare clock and date above a slim password field. No
        # power buttons, weather or media (Escape suspends, see session above).
        lockscreen = {
          blurred_desktop = true;
          blur_intensity = 0.8;
          tint_color = "surface";
          tint_intensity = 0.65;
          transition = ["fade"];
          transition_duration = 600;
        };
        # Positions are logical pixels on the 1920x1080 panel. Noctalia copies
        # this section into settings.toml, which would then shadow later edits
        # here; the activation step at the bottom drops that copy on switch.
        lockscreen_widgets = let
          # Text straight on the frosted background, no rounded box behind it.
          text = color: format: {
            inherit color format;
            shadow = false;
            background = false;
            center_text = true;
          };
          place = cy: box_width: box_height: {
            output = "eDP-1";
            cx = 960.0;
            inherit cy box_width box_height;
            rotation = 0.0;
          };
        in {
          enabled = true;
          widget_order = ["lock-time" "lock-date" "lockscreen-login-box@eDP-1"];
          widget = {
            lock-time =
              place 400.0 520.0 140.0
              // {
                type = "clock";
                settings = text "on_surface" "{:%H:%M}";
              };
            lock-date =
              place 500.0 420.0 26.0
              // {
                type = "clock";
                settings = text "on_surface_variant" "{:%A %d %b}";
              };
            "lockscreen-login-box@eDP-1" =
              place 640.0 460.0 60.0
              // {
                type = "login_box";
                settings = {
                  layout = "compact";
                  show_session_buttons = false;
                  show_media = false;
                  show_weather = false;
                  show_keyboard_layout = false;
                  show_login_button = false;
                  show_password_reveal = false;
                  center_password_text = true;
                  background_opacity = 0.0;
                  background_radius = 16.0;
                  input_opacity = 0.7;
                  input_radius = 14.0;
                };
              };
          };
        };
        # Quiet toasts under the clock; history in the control center,
        # grouped by app.
        notification = {
          show_app_name = false;
          show_actions = true;
          position = "top_center";
          group_by_app = true;
          border = true;
          border_color = "outline_variant";
        };
      };
    };

    # Apps Noctalia recolors from the palette (theme.templates above); the
    # templates write a theme named noctalia that flips with the mode.
    ghostty.settings.theme = "noctalia";
    helix.settings.theme = "noctalia";
  };

  # Noctalia persists the lock screen layout into its GUI state file, which
  # outranks the nix config above. Drop that copy on every switch so the
  # declared layout applies (Noctalia writes it back from the merged config).
  # Layout tweaks made in Noctalia's editor are lost at the next switch.
  home.activation = {
    umbrielConfigStub = lib.hm.dag.entryAfter ["writeBoundary"] ''
      cfg="${config.xdg.configHome}/umbriel/config.toml"
      if [ ! -e "$cfg" ]; then
        run install -Dm644 ${umbrielConfigStub} "$cfg"
      elif ! ${pkgs.gnugrep}/bin/grep -v '^[[:space:]]*#' "$cfg" \
        | ${pkgs.gnugrep}/bin/grep -q '"nix\.toml"'; then
        # Never rewrite the user's file; just say the nix config is unused.
        warnEcho "$cfg does not include nix.toml, so Umbriel ignores the nix-managed config. Add \"nix.toml\" to its [include] files."
      fi
    '';

    noctaliaLockscreenFromNix = lib.hm.dag.entryAfter ["writeBoundary"] ''
      state="$HOME/.local/state/noctalia/settings.toml"
      if [ -f "$state" ] && ${pkgs.gnugrep}/bin/grep -q '^\[lockscreen_widgets\]' "$state"; then
        run ${pkgs.gawk}/bin/awk '
          /^[[:space:]]*\[lockscreen_widgets[].]/ { skip = 1; next }
          /^[[:space:]]*\[/ { skip = 0 }
          !skip
        ' "$state" > "$state.tmp"
        run mv "$state.tmp" "$state"
      fi
    '';
  };

  # Idle daemon for the Umbriel session: it listens on ext-idle-notify-v1,
  # which Umbriel implements, so this Hyprland-packaged daemon works here
  # unchanged. DPMS is driven through Umbriel's own IPC (`umbriel msg
  # dpms-off`/`dpms-on`) instead of hyprctl.
  services.hypridle = {
    enable = true;
    settings = {
      # Noctalia answers loginctl lock-session while it is running.
      general = {
        # NOTE: lock_cmd must NOT be "loginctl lock-session". hypridle runs
        # lock_cmd every time it *receives* the logind Lock event, so pointing
        # it back at loginctl creates an infinite re-lock loop (unlocks, then
        # locks again immediately). Noctalia shows the lock screen on the
        # D-Bus Lock event itself, so hypridle needs no lock_cmd here.
        after_sleep_cmd = "umbriel msg dpms-on";
        ignore_dbus_inhibit = false;
      };
      listener = [
        {
          timeout = 300;
          on-timeout = "umbriel msg dpms-off";
          on-resume = "umbriel msg dpms-on";
        }
        {
          timeout = 600;
          on-timeout = "loginctl lock-session";
        }
      ];
    };
  };
}
