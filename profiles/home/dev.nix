# Dev home profile: shared headless tooling for every User.
{pkgs, ...}: {
  home = {
    sessionVariables = {
      PI_SKIP_VERSION_CHECK = "1";
    };
    packages = with pkgs; [
      unstable.pi-coding-agent
      unstable.nodejs
      unstable.bun
    ];
    file = {
      ".pi/agent/settings.json".text = builtins.toJSON {
        defaultProvider = "openrouter";
        defaultModel = "z-ai/glm-5.3-flash";
        defaultThinkingLevel = "high";
        packages = [
          "npm:pi-web-access"
          "npm:pi-subagents"
          {
            source = "git:github.com/mattpocock/skills@v1.3.2";
            skills = "skills/{productivity,engineering}/**";
          }
        ];
      };
      # Same release as the pi package above; the repo root is a Claude Code
      # plugin whose manifest selects the productivity + engineering skills.
      # Linked as one directory symlink instead of via
      # programs.claude-code.plugins: that option wraps the plugin in a store
      # dir of per-entry symlinks, so the manifest's ./skills/... paths resolve
      # outside the plugin and Claude Code rejects them ("Path escapes plugin
      # directory").
      ".claude/skills/mattpocock-skills".source = pkgs.fetchFromGitHub {
        owner = "mattpocock";
        repo = "skills";
        rev = "v1.3.2";
        hash = "sha256-ej0ATi0BWaAx+83dBwgCQxr9J2L2qEwKhUIeIRJ03Go=";
      };
    };
  };
  programs.claude-code = {
    enable = true;
    package = pkgs.unstable-small.claude-code;
  };
}
