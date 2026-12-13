# Feature `desktop/stylix/terminal`: GNOME Terminal Base16 palette and CLI contrast refinements (`btop`, `delta`, `fzf`)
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
          # Stylix has no built-in GNOME Terminal target; bind the default profile to the active base16 palette
          # and Stylix's terminal monospace font size.
          "org/gnome/terminal/legacy/profiles:/:b1dcc9dd-5262-4d8d-a863-c897e6d979b9" = {
            background-color = colors.base00;
            bold-color-same-as-fg = true;
            cursor-background-color = colors.base05;
            cursor-colors-set = true;
            cursor-foreground-color = colors.base00;
            font = "${config.stylix.fonts.monospace.name} ${toString config.stylix.fonts.sizes.terminal}";
            foreground-color = colors.base05;
            highlight-background-color = colors.base02;
            highlight-colors-set = true;
            highlight-foreground-color = colors.base05;
            palette = [
              colors.base00
              colors.base08
              colors.base0B
              colors.base0A
              colors.base0D
              colors.base0E
              colors.base0C
              colors.base05
              colors.base03
              colors.base08
              colors.base0B
              colors.base0A
              colors.base0D
              colors.base0E
              colors.base0C
              colors.base07
            ];
            use-system-font = false;
            use-theme-colors = false;
          };
        };
      };
    };
  };
}
