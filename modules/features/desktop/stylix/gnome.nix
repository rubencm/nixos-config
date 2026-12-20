# Feature `desktop/stylix/gnome`: GNOME Shell CSS fixes, GTK polarity/dynamic accent, and extension colors
{
  config,
  inputs,
  ...
}: let
  user = config.meta.user;
in {
  nixos.desktop = {
    config,
    lib,
    pkgs,
    ...
  }: let
    rawColors = config.lib.stylix.colors;
    colors = rawColors.withHashtag;
    isDark = config.stylix.polarity == "dark";
    fgRgb = "${rawColors.base05-rgb-r}, ${rawColors.base05-rgb-g}, ${rawColors.base05-rgb-b}";

    # Keep Stylix's compiled user-theme CSS (preserving GNOME's dynamic `-st-accent-color` tokens
    # so GNOME Settings' Accent Color picker works live) and append child-icon contrast fixes for
    # Dash to Panel and Clipboard Indicator without enabling overlays or recompiling `gnome-shell`.
    baseGnomeShellTheme = pkgs.callPackage "${inputs.stylix}/modules/gnome/theme.nix" {
      colors = rawColors;
      inputs = config.stylix.inputs;
    };
    gnomeShellCss = pkgs.runCommandLocal "${rawColors.slug}-stylix-gnome-shell.css" {} ''
      cat "${baseGnomeShellTheme}/share/gnome-shell/gnome-shell.css" > "$out"

      cat >> "$out" << 'EOF'

      /* Fix Dash to Panel hardcoded `#FFF` Show Apps 9-dot icon on light panels */
      .dashtopanelMainPanel .dash-item-container .show-apps .show-apps-icon,
      .dashtopanelMainPanel .dash-item-container .show-apps StIcon {
        color: ${colors.base05} !important;
      }

      /* Fix Clipboard Indicator hardcoded white icons and low-contrast empty state on light themes */
      .clipboard-indicator-hbox.private-mode .clipboard-indicator-icon {
        color: rgba(${fgRgb}, 0.4) !important;
      }
      .ci-main-menu-section StButton.ci-pin-btn StIcon {
        color: rgba(${fgRgb}, 0.45) !important;
      }
      .clipboard-indicator-empty-state StIcon,
      .clipboard-indicator-empty-state StLabel {
        color: ${colors.base04} !important;
      }
      EOF
    '';

    # Drop Stylix's hardcoded `@define-color accent_*` lines from GTK 4 so libadwaita 1.6+ apps
    # follow GNOME Settings' live Accent Color picker while keeping Stylix's surface/text palette.
    baseGtkCss = rawColors {
      template = builtins.readFile "${inputs.stylix}/modules/gtk/gtk.css.mustache";
      extension = ".css";
    };
    gtk4Css = pkgs.runCommandLocal "${rawColors.slug}-stylix-gtk4.css" {} ''
      grep -v '^@define-color accent_' "${baseGtkCss}" > "$out"
    '';

    panelTitleColor =
      if isDark
      then colors.base05
      else colors.base07;
  in {
    config = lib.mkIf config.desktop.stylix.enable {
      home-manager.users.${user.username} = {
        # Upstream Stylix always sets `adw-gtk3` even on dark themes, leaving light window-border highlights
        # in GTK 3 and preventing running GTK 3 apps from reloading `gtk.css` when switching polarity.
        gtk.theme.name = lib.mkForce (
          if isDark
          then "adw-gtk3-dark"
          else "adw-gtk3"
        );

        # Let GNOME Text Editor use its built-in Adwaita light/dark scheme
        stylix.targets.gnome-text-editor.enable = false;

        xdg = {
          configFile."gtk-4.0/gtk.css".source = lib.mkForce gtk4Css;
          dataFile."themes/Stylix/gnome-shell/gnome-shell.css".source = lib.mkForce gnomeShellCss;
        };

        dconf.settings =
          {
            # Stylix's GNOME Shell theme loads through the User Themes extension; declare it so the
            # Home Manager-managed `enabled-extensions` list (gnome/extensions.nix) does not drop it on rebuild
            "org/gnome/shell".enabled-extensions = [
              "user-theme@gnome-shell-extensions.gcampax.github.com"
            ];
          }
          // lib.optionalAttrs config.desktop.gnome.enable {
            # Dash to Panel hardcodes `#dddddd` for taskbar/preview titles and near-white `rgba(238,238,236,0.1)`
            # for hover/pressed states (both invisible on light themes); bind them to Stylix's foreground palette.
            "org/gnome/shell/extensions/dash-to-panel" = {
              group-apps-label-font-color = panelTitleColor;
              group-apps-label-font-color-minimized = colors.base04;
              highlight-appicon-hover-background-color = "rgba(${fgRgb}, 0.14)";
              highlight-appicon-pressed-background-color = "rgba(${fgRgb}, 0.24)";
              window-preview-title-font-color = panelTitleColor;
            };

            # Match desktop icon label color (`black` vs `white`) to the light/dark NixOS wallpaper
            "org/gnome/shell/extensions/gtk4-ding".dark-text-in-labels = !isDark;
          };
      };
    };
  };
}
