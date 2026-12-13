# Feature `desktop/gnome`: GNOME Wayland desktop environment, core apps, services, and base dconf settings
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
    options.desktop.gnome.enable = lib.mkEnableOption "GNOME desktop environment";

    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        # Enable Blur my Shell by default alongside GNOME (hosts can override with `false`)
        desktop.gnome-blur.enable = lib.mkDefault true;

        # --- GNOME services ---
        services = {
          desktopManager.gnome.enable = true;

          # Disable unused accessibility, geolocation, and speech daemons
          geoclue2.enable = false;
          orca.enable = false;
          speechd.enable = false;

          # Google Drive / GVFS integration, Spacebar preview (Sushi), and disable background file indexers and unused GNOME daemons/apps
          gvfs.enable = true;
          gnome = {
            core-apps.enable = false;
            gnome-initial-setup.enable = false;
            gnome-remote-desktop.enable = false;
            localsearch.enable = false;
            rygel.enable = false;
            sushi.enable = true;
            tinysparql.enable = false;
          };
        };

        # --- Keep GNOME login keyring password in sync when changing password with `passwd` ---
        security.pam.services.passwd.enableGnomeKeyring = true;

        # --- GNOME programs and GDK-Pixbuf image loaders ---
        programs = {
          seahorse.enable = true;
          gdk-pixbuf.modulePackages = [
            pkgs.webp-pixbuf-loader # WebP thumbnail and image loader support for GTK/GDK-Pixbuf
          ];
        };

        # --- GNOME core apps ---
        environment = {
          # Let Nautilus load extensions (e.g. gnome-terminal's "Open in Terminal");
          # upstream only sets this when `services.gnome.core-apps.enable` is true
          sessionVariables.NAUTILUS_4_EXTENSION_DIR = "${config.system.path}/lib/nautilus/extensions-4";

          gnome.excludePackages = with pkgs; [
            gnome-tour
            gnome-user-docs
            orca
          ];

          systemPackages = with pkgs; [
            nautilus # GNOME file manager (Files)
            loupe # GNOME image viewer
            papers # GNOME PDF and document viewer
            gnome-calculator # GNOME calculator
            gnome-disk-utility # GNOME Disks utility
            gnome-system-monitor # GNOME system resource monitor
            gnome-logs # GNOME systemd journal log viewer
            gnome-characters # GNOME character and emoji map
            gnome-font-viewer # GNOME font viewer
            gnome-tweaks # GNOME Tweaks configuration tool
            baobab # GNOME Disk Usage Analyzer
            gnome-terminal # Classic GNOME terminal emulator
            gnome-browser-connector # Connector to manage extensions from extensions.gnome.org
            gnome-text-editor # GNOME Text Editor
            file-roller # Graphical archive manager for GNOME/Nautilus
            ffmpegthumbnailer # Video thumbnail generator for Nautilus
          ];
        };
      })

      {
        # --- User-level GNOME configuration in Home Manager ---
        home-manager.users.${user.username} = {
          lib,
          pkgs,
          ...
        }: let
          gvariant = lib.hm.gvariant;
        in
          lib.mkIf cfg.enable {
            # --- XDG default terminal ---
            xdg.configFile = {
              "xdg-terminals.list".text = ''
                org.gnome.Terminal.desktop
              '';
              "GNOME-xdg-terminals.list".text = ''
                org.gnome.Terminal.desktop
              '';
            };

            # --- Nautilus sidebar bookmarks ---
            # GNOME Files manages user-dir sidebar places via GTK bookmarks; pin Desktop and Downloads
            gtk.gtk3.bookmarks = [
              "file://${user.dirs.desktop}"
              "file://${user.dirs.downloads}"
            ];

            # --- Nautilus templates ---
            # Empty "New file" template for the Nautilus "New Document" menu
            # (real 0644 file instead of a /nix/store symlink to avoid read-only copies)
            home.activation.gnomeTemplates = lib.hm.dag.entryAfter ["writeBoundary"] ''
              if [ ! -e "${user.dirs.templates}/New file" ]; then
                run ${pkgs.coreutils}/bin/install -Dm644 /dev/null "${user.dirs.templates}/New file"
              fi
            '';

            # --- GNOME dconf (only overrides relative to defaults) ---
            dconf.settings = {
              # Keyboard layout and XKB options (matches `services.xserver.xkb` in `desktop.nix`)
              "org/gnome/desktop/input-sources" = {
                sources = [(gvariant.mkTuple ["xkb" "us+altgr-intl"])]; # US International with AltGr (no dead keys)
                xkb-options = [
                  "terminate:ctrl_alt_bksp" # Allow Ctrl+Alt+Backspace to terminate the graphical session
                  "lv3:ralt_switch" # Use Right Alt as the 3rd-level (AltGr) modifier
                ];
              };

              # Note: `cursor-theme`, `cursor-size`, `icon-theme`, `color-scheme`, and `accent-color`
              # propagate to dconf automatically from `desktop/stylix/`.
              "org/gnome/desktop/interface" = {
                clock-show-date = false;
                enable-hot-corners = false;
                gtk-enable-primary-paste = false;
              };

              "org/gnome/desktop/wm/preferences" = {
                button-layout = "appmenu:minimize,maximize,close";
              };

              "org/gnome/desktop/privacy" = {
                old-files-age = gvariant.mkUint32 7;
                remember-recent-files = false;
                remove-old-temp-files = true;
                remove-old-trash-files = true;
              };

              "org/gnome/desktop/screensaver" = {
                lock-enabled = lib.mkDefault false;
              };

              "org/gnome/desktop/session" = {
                idle-delay = lib.mkDefault (gvariant.mkUint32 0);
              };

              "org/gnome/desktop/sound" = {
                allow-volume-above-100-percent = true;
              };

              "org/gnome/settings-daemon/plugins/power" = {
                power-button-action = "nothing";
                sleep-inactive-ac-type = "nothing";
              };

              "org/gnome/settings-daemon/plugins/media-keys" = {
                custom-keybindings = [
                  "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
                ];
              };

              "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
                binding = "<Primary><Alt>t";
                command = "gnome-terminal";
                name = "Terminal";
              };

              "org/gnome/terminal/legacy/profiles:/:b1dcc9dd-5262-4d8d-a863-c897e6d979b9" = {
                scrollback-unlimited = true;
              };

              "org/gnome/nautilus/preferences" = {
                search-filter-time-type = "created";
                show-create-link = true;
                show-delete-permanently = true;
                show-image-thumbnails = "always";
              };

              # Show hidden files by default (Nautilus reads the GTK4 file-chooser key; GTK3 dialogs read the legacy one)
              "org/gtk/gtk4/settings/file-chooser".show-hidden = true;
              "org/gtk/settings/file-chooser".show-hidden = true;

              "org/gnome/TextEditor" = {
                indent-style = "space";
                tab-width = gvariant.mkUint32 2;
              };
            };
          };
      }
    ];
  };
}
