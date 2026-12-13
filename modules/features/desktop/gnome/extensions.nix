# Feature `desktop/gnome/extensions`: GNOME Shell extensions and their declarative dconf settings
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.desktop.gnome;
  in {
    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs.gnomeExtensions; [
          appindicator # System tray icon support (AppIndicator)
          clipboard-indicator # Panel-integrated clipboard history
          dash-to-panel # Unified bottom taskbar for a classic desktop layout
          gtk4-desktop-icons-ng-ding # Desktop icons and files support
          just-perfection # Fine-grained GNOME Shell UI and Quick Settings customization
        ];
      })

      {
        home-manager.users.${user.username} = {lib, ...}:
          lib.mkIf cfg.enable {
            dconf.settings = {
              "org/gnome/shell".enabled-extensions = [
                "appindicatorsupport@rgcjonas.gmail.com"
                "clipboard-indicator@tudmotu.com"
                "dash-to-panel@jderose9.github.com"
                "gtk4-ding@smedius.gitlab.com"
                "just-perfection-desktop@just-perfection"
              ];

              "org/gnome/shell/extensions/dash-to-panel" = let
                # Keep `systemMenu` before `dateMenu` so the clock/calendar sits on the far right
                panelElements = [
                  {
                    element = "showAppsButton";
                    visible = true;
                    position = "stackedTL";
                  }
                  {
                    element = "activitiesButton";
                    visible = false;
                    position = "stackedTL";
                  }
                  {
                    element = "leftBox";
                    visible = true;
                    position = "stackedTL";
                  }
                  {
                    element = "taskbar";
                    visible = true;
                    position = "stackedTL";
                  }
                  {
                    element = "centerBox";
                    visible = true;
                    position = "stackedBR";
                  }
                  {
                    element = "rightBox";
                    visible = true;
                    position = "stackedBR";
                  }
                  {
                    element = "systemMenu";
                    visible = true;
                    position = "stackedBR";
                  }
                  {
                    element = "dateMenu";
                    visible = true;
                    position = "stackedBR";
                  }
                  {
                    element = "desktopButton";
                    visible = true;
                    position = "stackedBR";
                  }
                ];
              in {
                dot-size = 0;
                focus-highlight-dominant = true;
                focus-highlight-opacity = 50;
                group-apps = false;
                group-apps-use-launchers = true;
                hide-overview-on-startup = true;
                isolate-monitors = true;
                isolate-workspaces = true;
                middle-click-action = "QUIT";
                panel-element-positions = builtins.toJSON {
                  "0" = panelElements;
                  "1" = panelElements;
                };
                scroll-icon-action = "NOTHING";
                scroll-panel-action = "NOTHING";
                status-icon-padding = 8;
                taskbar-locked = true;
                tray-padding = 8;
              };

              "org/gnome/shell/extensions/appindicator" = {
                icon-contrast = 0.1;
                icon-opacity = 255;
                legacy-tray-enabled = false;
              };

              "org/gnome/shell/extensions/just-perfection" = {
                quick-settings-airplane-mode = false;
                quick-settings-dark-mode = false;
                quick-settings-do-not-disturb = false;
                quick-settings-night-light = false;
                startup-status = 0; # Start directly on the desktop instead of the Overview
                support-notifier-type = 0; # Disable release/donation notification popups
                theme = false; # Do not force pitch-black Alt-Tab/OSD cards over Stylix light/dark themes
              };
            };
          };
      }
    ];
  };
}
