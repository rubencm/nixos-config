# Feature `desktop/stylix/terminal`: GNOME Terminal font sizing and CLI contrast refinements (`delta`, `fzf`)
{config, ...}: let
  user = config.meta.user;
in {
  nixos.desktop = {
    config,
    lib,
    ...
  }: let
    colors = config.lib.stylix.colors.withHashtag;
    isDark = config.stylix.polarity == "dark";
    hasShellTool = tool: config.shell.utils.enable && builtins.elem tool config.shell.utils.tools;
  in {
    config = lib.mkIf config.desktop.stylix.enable {
      home-manager.users.${user.username} = {
        programs = {
          delta.options = lib.mkIf (hasShellTool "delta" && hasShellTool "bat") {
            light = !isDark;
            syntax-theme = "base16-stylix";
          };

          # Upstream Stylix dims unselected `fzf` lines to `base04` and uses `base0A` yellow for prompt/info
          fzf.colors = lib.mkIf (hasShellTool "fzf") {
            fg = lib.mkForce colors.base05;
            "fg+" = lib.mkForce colors.base07;
            info = lib.mkForce colors.base04;
            marker = lib.mkForce colors.base0B;
            pointer = lib.mkForce colors.base0D;
            prompt = lib.mkForce colors.base0D;
          };
        };

        dconf.settings = lib.optionalAttrs config.desktop.gnome.enable {
          # Stylix sets the desktop monospace size to `sizes.applications`; apply `sizes.terminal` here while
          # keeping `use-theme-colors = true` (default) so fg/bg follow the active GTK 3 theme live.
          "org/gnome/terminal/legacy/profiles:/:b1dcc9dd-5262-4d8d-a863-c897e6d979b9" = {
            font = "${config.stylix.fonts.monospace.name} ${toString config.stylix.fonts.sizes.terminal}";
            use-system-font = false;
          };
        };
      };
    };
  };
}
