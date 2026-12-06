# Feature `desktop/themes`: Breeze cursor theme (cursors-only) and Paper icon theme
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.desktop.themes;

    # Extract only the static cursor files (~2 MB) to avoid pulling Qt6 / KDE Frameworks into /nix/store
    breezeCursors = pkgs.runCommandLocal "breeze-cursors-only" {} ''
      mkdir -p "$out/share/icons"
      cp -r "${pkgs.kdePackages.breeze}/share/icons/breeze_cursors" "$out/share/icons/breeze_cursors"
    '';
  in {
    options.desktop.themes.enable = lib.mkEnableOption "Cursor (Breeze) and icon (Paper) themes";

    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        # --- System-wide theme packages (GDM and polkit) ---
        environment.systemPackages = [
          breezeCursors # Breeze cursor theme (`breeze_cursors`) without KDE/Qt dependencies
          pkgs.paper-icon-theme # Paper icon theme
        ];
      })

      {
        # --- Cursor and icon configuration in Home Manager ---
        home-manager.users.${user.username} = {
          lib,
          pkgs,
          ...
        }:
          lib.mkIf cfg.enable {
            # --- Cursor theme (Breeze) ---
            home.pointerCursor = {
              enable = true;
              package = breezeCursors;
              name = "breeze_cursors";
              size = 24;
              gtk.enable = true;
              x11.enable = true;
            };

            # --- Icon theme (Paper) ---
            gtk.iconTheme = {
              package = pkgs.paper-icon-theme;
              name = "Paper";
            };
          };
      }
    ];
  };
}
