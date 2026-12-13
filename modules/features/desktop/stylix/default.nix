# Feature `desktop/stylix`: core Stylix palette, wallpaper, fonts, cursor, icons, and opacity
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
    cfg = config.desktop.stylix;
  in {
    # Options only; inert until `stylix.enable` is set (also auto-imports the Home Manager module)
    imports = [inputs.stylix.nixosModules.stylix];

    options.desktop.stylix.enable = lib.mkEnableOption "Stylix system-wide theming";

    config = lib.mkIf cfg.enable {
      # On GNOME the NixOS Qt target already picks the `gnome` platform + Adwaita style from the palette;
      # the Home Manager Qt target only supports `qtct` and would warn, so leave Qt to the NixOS side.
      home-manager.users.${user.username}.stylix.targets.qt.enable = false;

      stylix = {
        enable = true;
        autoEnable = true; # Theme every supported target (GNOME, GTK, Qt, GDM, console, Chrome, VS Code…)
        # Stylix overlays patch gnome-shell (GDM theme), gtksourceview and nixos-icons, which changes
        # their hashes and forces local source builds of them and everything depending on them
        # (gdm, gnome-session, control-center, text-editor, meld…). Keep binary-cache packages instead;
        # the user session is still themed through Home Manager (user-theme extension, GTK, dconf).
        overlays.enable = false;

        # --- Palette and wallpaper ---
        # Alternatives to try: solarized-dark, catppuccin-mocha, gruvbox-dark-medium, nord, dracula…
        polarity = "light";
        base16Scheme = "${pkgs.base16-schemes}/share/themes/ayu-light.yaml";
        image =
          (
            if config.stylix.polarity == "dark"
            then pkgs.nixos-artwork.wallpapers.nineish-dark-gray
            else pkgs.nixos-artwork.wallpapers.nineish
          ).gnomeFilePath;
        imageScalingMode = "fill";

        # --- Fonts ---
        fonts = {
          serif = {
            package = pkgs.ibm-plex;
            name = "IBM Plex Serif";
          };
          sansSerif = {
            package = pkgs.ibm-plex;
            name = "IBM Plex Sans";
          };
          monospace = {
            package = pkgs.nerd-fonts.blex-mono; # IBM Plex Mono patched with Nerd Font glyphs
            name = "BlexMono Nerd Font";
          };
          emoji = {
            package = pkgs.twitter-color-emoji;
            name = "Twitter Color Emoji";
          };
          sizes = {
            applications = 11;
            desktop = 11;
            popups = 11;
            terminal = 12;
          };
        };

        # --- Cursor and icons ---
        cursor = {
          package = pkgs.capitaine-cursors;
          name = "capitaine-cursors"; # Also available: "capitaine-cursors-white"
          size = 24;
        };
        icons = {
          enable = true;
          package = pkgs.fluent-icon-theme;
          dark = "Fluent-dark";
          light = "Fluent-light";
          # package = pkgs.tela-icon-theme;
          # dark = "Tela-dark";
          # light = "Tela-light";
        };

        # --- Transparency (where the target supports it) ---
        opacity = {
          applications = 1.0;
          desktop = 1.0;
          popups = 1.0;
          terminal = 1.0;
        };
      };
    };
  };
}
