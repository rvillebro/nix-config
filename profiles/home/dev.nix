# Dev home profile: shared headless tooling for every User.
{pkgs, ...}:
{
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
    };
  };
  programs.claude-code = {
    enable = true;
    package = pkgs.unstable.claude-code;
  };
}
