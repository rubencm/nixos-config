# Feature `desktop/gnome/blur`: Blur my Shell extension and Stylix-aware light/dark blur pipelines
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.desktop.gnome-blur;
    stylixEnabled = config.desktop.stylix.enable or false;
    isDark = stylixEnabled && config.stylix.polarity == "dark";
    blurComponentStyle =
      if isDark
      then 2
      else 1;

    # Select light/dark blur pipelines explicitly from `stylix.polarity`
    # (`pipeline-auto-mode` misdetects GNOME Shell as dark when `color-scheme` is `'default'`).
    stylixPipeline = lib.optionalAttrs stylixEnabled {
      pipeline =
        if isDark
        then "pipeline_default"
        else "pipeline_default_light";
    };
  in {
    options.desktop.gnome-blur.enable = lib.mkEnableOption "GNOME Shell blur effects (Blur my Shell)";

    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs.gnomeExtensions; [
          blur-my-shell # Blur effect for Overview, App Folders, Panel, Popups, and Screenshot UI
        ];
      })

      {
        home-manager.users.${user.username} = {lib, ...}:
          lib.mkIf cfg.enable {
            # Only overrides relative to Blur my Shell / Dash to Panel schema defaults
            dconf.settings =
              {
                "org/gnome/shell".enabled-extensions = [
                  "blur-my-shell@aunetx"
                ];

                # Disable blur on Lockscreen and unused Window List extension
                "org/gnome/shell/extensions/blur-my-shell/lockscreen".blur = false;
                "org/gnome/shell/extensions/blur-my-shell/window-list".blur = false;

                "org/gnome/shell/extensions/blur-my-shell/appfolder" =
                  stylixPipeline
                  // lib.optionalAttrs stylixEnabled {
                    style-dialogs = blurComponentStyle;
                  };

                "org/gnome/shell/extensions/blur-my-shell/overview" =
                  stylixPipeline
                  // lib.optionalAttrs stylixEnabled {
                    style-components = blurComponentStyle;
                  };

                "org/gnome/shell/extensions/blur-my-shell/panel" =
                  {
                    static-blur = false;
                  }
                  // stylixPipeline
                  // lib.optionalAttrs stylixEnabled {
                    style-panel = blurComponentStyle;
                  };

                "org/gnome/shell/extensions/blur-my-shell/popup" =
                  {
                    preserve-shell-theme = true;
                    style-popup = 0;
                  }
                  // stylixPipeline;

                # Dash to Panel paints an opaque inline background by default (`opacity.desktop = 1.0`),
                # hiding the blur layer behind it; enable custom opacity (defaults to 0.4) so panel blur shows through.
                "org/gnome/shell/extensions/dash-to-panel".trans-use-custom-opacity = true;
              }
              // lib.optionalAttrs stylixEnabled {
                "org/gnome/shell/extensions/blur-my-shell/screenshot" = stylixPipeline;
              };
          };
      }
    ];
  };
}
