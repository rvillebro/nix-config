# nix-config

Shared vocabulary for Rav's machine configuration repo. Terms here describe
concepts users and agents rely on when discussing desktop behaviour and
configuration.

## Language

### Window states (Umbriel)

**Fullscreen**:
A window state covering the entire screen, hiding the Noctalia panel, gaps,
and borders.
_Avoid_: calling a maximized window "fullscreen"

**Maximized**:
A window state at full column width within the layout, keeping the Noctalia
panel, gaps, and borders visible.
_Avoid_: "fullscreen" for this state

**Maximized to edges**:
A window state filling the screen except the Noctalia panel — gaps, struts,
and borders are dropped, but the panel stays visible.
_Avoid_: "borderless fullscreen"
