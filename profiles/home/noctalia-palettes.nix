# Japandi palettes for the Noctalia shell: plain data, not a home profile.
# umbriel.nix writes each one to ~/.config/noctalia/palettes/<Name>.json;
# they share base = "Japandi" so the palette picker groups them. Every palette
# has a light (day) and dark (night) variant for theme.mode = "auto".
let
  mkPalette = dark: light: {
    version = 2;
    base = "Japandi";
    inherit dark light;
  };
in {
  # Pale oak, sage moss and fired clay. Calm and warm.
  HinokiMoss =
    mkPalette {
      primary = "#a3b18a";
      on_primary = "#1d2315";
      secondary = "#c9a77c";
      on_secondary = "#2a1f10";
      tertiary = "#c4876a";
      on_tertiary = "#2b150b";
      error = "#d0705e";
      on_error = "#2a0d07";
      surface = "#1d1b17";
      on_surface = "#e8e1d4";
      surface_container = "#2a2722";
      on_surface_variant = "#b3a998";
      outline_variant = "#4a443a";
      shadow = "#0d0c0a";
      hover = "#36322b";
      on_hover = "#e8e1d4";
      terminal = {
        background = "#1d1b17";
        foreground = "#e8e1d4";
        cursor = "#e8e1d4";
        cursor_text = "#1d1b17";
        selection_bg = "#4a443a";
        selection_fg = "#e8e1d4";
        normal = {
          black = "#2a2722";
          red = "#d0705e";
          green = "#a3b18a";
          yellow = "#d6b06a";
          blue = "#8aa0a8";
          magenta = "#c4876a";
          cyan = "#8fae9e";
          white = "#d8d0c2";
        };
        bright = {
          black = "#5c5548";
          red = "#e08a78";
          green = "#bac7a1";
          yellow = "#e4c588";
          blue = "#a3b6bd";
          magenta = "#d69f84";
          cyan = "#a8c3b5";
          white = "#f1ebe0";
        };
      };
    } {
      primary = "#5f7047";
      on_primary = "#f6f3ea";
      secondary = "#8a6a43";
      on_secondary = "#fbf6ee";
      tertiary = "#a35d40";
      on_tertiary = "#fdf3ee";
      error = "#b3402f";
      on_error = "#fdf1ee";
      surface = "#f3eee5";
      on_surface = "#2b2721";
      surface_container = "#e7e0d3";
      on_surface_variant = "#6e6556";
      outline_variant = "#cfc5b3";
      shadow = "#b8ae9c";
      hover = "#ddd5c6";
      on_hover = "#2b2721";
      terminal = {
        background = "#f3eee5";
        foreground = "#2b2721";
        cursor = "#2b2721";
        cursor_text = "#f3eee5";
        selection_bg = "#cfc5b3";
        selection_fg = "#2b2721";
        normal = {
          black = "#2b2721";
          red = "#b3402f";
          green = "#5f7047";
          yellow = "#94701c";
          blue = "#4b6a78";
          magenta = "#a35d40";
          cyan = "#4d7566";
          white = "#e7e0d3";
        };
        bright = {
          black = "#6e6556";
          red = "#c4513f";
          green = "#728458";
          yellow = "#a8822c";
          blue = "#5d7d8b";
          magenta = "#b56e50";
          cyan = "#5f8877";
          white = "#f3eee5";
        };
      };
    };

  # Ink-charcoal with a gold accent, rust and celadon. Moody, a little shine.
  SumiKintsugi =
    mkPalette {
      primary = "#d4a24c";
      on_primary = "#2a1d05";
      secondary = "#b07a5a";
      on_secondary = "#24130a";
      tertiary = "#8fa39a";
      on_tertiary = "#132019";
      error = "#d9674f";
      on_error = "#2a0b05";
      surface = "#161514";
      on_surface = "#ece6dc";
      surface_container = "#23211f";
      on_surface_variant = "#a9a196";
      outline_variant = "#3d3a36";
      shadow = "#050505";
      hover = "#2f2c29";
      on_hover = "#ece6dc";
      terminal = {
        background = "#161514";
        foreground = "#ece6dc";
        cursor = "#d4a24c";
        cursor_text = "#161514";
        selection_bg = "#3d3a36";
        selection_fg = "#ece6dc";
        normal = {
          black = "#23211f";
          red = "#d9674f";
          green = "#9aab7e";
          yellow = "#d4a24c";
          blue = "#7f98a8";
          magenta = "#b07a5a";
          cyan = "#8fa39a";
          white = "#d6cfc3";
        };
        bright = {
          black = "#57524b";
          red = "#e8826c";
          green = "#b2c296";
          yellow = "#e6ba6a";
          blue = "#9ab0be";
          magenta = "#c6937a";
          cyan = "#a9bcb3";
          white = "#f4efe7";
        };
      };
    } {
      primary = "#a87a22";
      on_primary = "#fffaf0";
      secondary = "#8c5638";
      on_secondary = "#fff5ee";
      tertiary = "#557268";
      on_tertiary = "#f1f8f5";
      error = "#b03a26";
      on_error = "#fff1ee";
      surface = "#efebe4";
      on_surface = "#1f1d1a";
      surface_container = "#e2ddd4";
      on_surface_variant = "#5f5a52";
      outline_variant = "#c9c2b6";
      shadow = "#b3ab9e";
      hover = "#d8d2c7";
      on_hover = "#1f1d1a";
      terminal = {
        background = "#efebe4";
        foreground = "#1f1d1a";
        cursor = "#1f1d1a";
        cursor_text = "#efebe4";
        selection_bg = "#c9c2b6";
        selection_fg = "#1f1d1a";
        normal = {
          black = "#1f1d1a";
          red = "#b03a26";
          green = "#5a6b3c";
          yellow = "#8f6514";
          blue = "#44627a";
          magenta = "#8c5638";
          cyan = "#557268";
          white = "#e2ddd4";
        };
        bright = {
          black = "#5f5a52";
          red = "#c24c37";
          green = "#6c7e4c";
          yellow = "#a87a22";
          blue = "#56758d";
          magenta = "#a0684a";
          cyan = "#67857a";
          white = "#efebe4";
        };
      };
    };

  # Persimmon, matcha and yuzu on warm brown. The most vibrant.
  KakiMatcha =
    mkPalette {
      primary = "#e8834a";
      on_primary = "#2b1206";
      secondary = "#9db86a";
      on_secondary = "#1a2408";
      tertiary = "#e0b55a";
      on_tertiary = "#2a1e04";
      error = "#e0604f";
      on_error = "#2c0a05";
      surface = "#1f1915";
      on_surface = "#f1e6da";
      surface_container = "#2d241e";
      on_surface_variant = "#bba895";
      outline_variant = "#4c3e33";
      shadow = "#0a0705";
      hover = "#3a2f27";
      on_hover = "#f1e6da";
      terminal = {
        background = "#1f1915";
        foreground = "#f1e6da";
        cursor = "#e8834a";
        cursor_text = "#1f1915";
        selection_bg = "#4c3e33";
        selection_fg = "#f1e6da";
        normal = {
          black = "#2d241e";
          red = "#e0604f";
          green = "#9db86a";
          yellow = "#e0b55a";
          blue = "#7fa0b0";
          magenta = "#c98a7a";
          cyan = "#86b8a4";
          white = "#e0d4c6";
        };
        bright = {
          black = "#66554a";
          red = "#ee7c6c";
          green = "#b6cd86";
          yellow = "#eccb7e";
          blue = "#9bb8c6";
          magenta = "#dba293";
          cyan = "#a2ccbb";
          white = "#fbf3ea";
        };
      };
    } {
      primary = "#c75d22";
      on_primary = "#fff6ee";
      secondary = "#5e7a2e";
      on_secondary = "#f6faee";
      tertiary = "#a77a14";
      on_tertiary = "#fffaf0";
      error = "#b8362a";
      on_error = "#fff1ee";
      surface = "#f6eee4";
      on_surface = "#2e2118";
      surface_container = "#ecdfd0";
      on_surface_variant = "#74604e";
      outline_variant = "#d8c6b2";
      shadow = "#c2ae98";
      hover = "#e3d4c2";
      on_hover = "#2e2118";
      terminal = {
        background = "#f6eee4";
        foreground = "#2e2118";
        cursor = "#c75d22";
        cursor_text = "#f6eee4";
        selection_bg = "#d8c6b2";
        selection_fg = "#2e2118";
        normal = {
          black = "#2e2118";
          red = "#b8362a";
          green = "#5e7a2e";
          yellow = "#a77a14";
          blue = "#3f6a80";
          magenta = "#a0503f";
          cyan = "#3f7a66";
          white = "#ecdfd0";
        };
        bright = {
          black = "#74604e";
          red = "#c94a3c";
          green = "#708c3e";
          yellow = "#b98c24";
          blue = "#517d93";
          magenta = "#b46251";
          cyan = "#518d78";
          white = "#f6eee4";
        };
      };
    };

  # Grey-green stone, sand and lichen, dusty clay accent. The most minimal.
  StoneLichen =
    mkPalette {
      primary = "#b5a58a";
      on_primary = "#221d13";
      secondary = "#8a9a8c";
      on_secondary = "#141c16";
      tertiary = "#b08b7a";
      on_tertiary = "#24150f";
      error = "#c8715f";
      on_error = "#290d07";
      surface = "#1b1c1a";
      on_surface = "#e3e3dc";
      surface_container = "#262825";
      on_surface_variant = "#a4a69c";
      outline_variant = "#3b3e39";
      shadow = "#080908";
      hover = "#323530";
      on_hover = "#e3e3dc";
      terminal = {
        background = "#1b1c1a";
        foreground = "#e3e3dc";
        cursor = "#e3e3dc";
        cursor_text = "#1b1c1a";
        selection_bg = "#3b3e39";
        selection_fg = "#e3e3dc";
        normal = {
          black = "#262825";
          red = "#c8715f";
          green = "#8a9a8c";
          yellow = "#c4ad7c";
          blue = "#8396a3";
          magenta = "#b08b7a";
          cyan = "#8aa5a0";
          white = "#d2d3cb";
        };
        bright = {
          black = "#555950";
          red = "#d88a79";
          green = "#a2b2a4";
          yellow = "#d4c196";
          blue = "#9cadb9";
          magenta = "#c3a192";
          cyan = "#a3bbb6";
          white = "#f0f0ea";
        };
      };
    } {
      primary = "#7c6a4c";
      on_primary = "#fbf9f3";
      secondary = "#56685a";
      on_secondary = "#f3f7f3";
      tertiary = "#8b5f4f";
      on_tertiary = "#fbf3ef";
      error = "#a8412f";
      on_error = "#fdf1ee";
      surface = "#f1f0eb";
      on_surface = "#232421";
      surface_container = "#e4e3dc";
      on_surface_variant = "#63655d";
      outline_variant = "#cdccc3";
      shadow = "#b5b4ab";
      hover = "#d9d8d0";
      on_hover = "#232421";
      terminal = {
        background = "#f1f0eb";
        foreground = "#232421";
        cursor = "#232421";
        cursor_text = "#f1f0eb";
        selection_bg = "#cdccc3";
        selection_fg = "#232421";
        normal = {
          black = "#232421";
          red = "#a8412f";
          green = "#56685a";
          yellow = "#87702f";
          blue = "#4d6473";
          magenta = "#8b5f4f";
          cyan = "#4f716b";
          white = "#e4e3dc";
        };
        bright = {
          black = "#63655d";
          red = "#ba5341";
          green = "#687b6c";
          yellow = "#9a8240";
          blue = "#5f7786";
          magenta = "#9e7161";
          cyan = "#61847e";
          white = "#f1f0eb";
        };
      };
    };
}
