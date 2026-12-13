# Vertical feature `desktop`: graphical base (XKB, GDM + autologin, AppImage, and extra fonts)
# and default feature switches for desktop machines.
{config, ...}: let
  user = config.meta.user;
in {
  nixos.desktop = {
    lib,
    pkgs,
    ...
  }: {
    # --- Shell ---
    shell = {
      git-config.enable = lib.mkDefault true;
      utils.enable = lib.mkDefault true;
      zsh.enable = lib.mkDefault true;
      # Private dotfiles (live symlinks into ~/Dotfiles)
      dotfiles.enable = lib.mkDefault true;
    };

    # --- Desktop environment ---
    desktop = {
      gnome.enable = lib.mkDefault true;
      stylix.enable = lib.mkDefault true;
    };

    # --- Browsers ---
    browser = {
      chrome.enable = lib.mkDefault true;
      firefox.enable = lib.mkDefault false;
    };

    # --- Media ---
    media = {
      codecs.enable = lib.mkDefault true;
      vlc.enable = lib.mkDefault true;
    };

    # --- Office ---
    office = {
      apostrophe.enable = lib.mkDefault true;
      libreoffice.enable = lib.mkDefault true;
    };

    # --- Chat ---
    chat = {
      telegram.enable = lib.mkDefault true;
      discord.enable = lib.mkDefault true;
    };

    # --- Development ---
    dev = {
      antigravity.enable = lib.mkDefault true;
      intellij.enable = lib.mkDefault false;
      meld.enable = lib.mkDefault true;
      php.enable = lib.mkDefault true;
    };

    # --- Virtualization (disabled on host `vbox`) and containers ---
    vm = {
      virtualbox.enable = lib.mkDefault true;
      docker.enable = lib.mkDefault true;
    };

    # --- Games ---
    games.steam.enable = lib.mkDefault false;

    # --- Utilities ---
    utils.gparted.enable = lib.mkDefault false;

    # --- Programs (dconf and AppImages) ---
    programs = {
      dconf.enable = true;
      appimage = {
        enable = true;
        binfmt = true;
      };
    };

    # --- XDG portals ---
    # Route `xdg-open` through the desktop portal so AppImages and wrapped apps open links/files reliably
    xdg.portal.xdgOpenUsePortal = true;

    # --- Users ---
    users.users.${user.username}.extraGroups = ["disk"];

    # --- Services (XKB for Wayland/GDM and GDM with autologin) ---
    services = {
      xserver.xkb = {
        layout = "us";
        variant = "altgr-intl";
        options = "terminate:ctrl_alt_bksp";
      };

      displayManager = {
        gdm.enable = true;
        # GDM autologin matching the desktop-personal profile from Arch
        autoLogin = {
          enable = true;
          user = user.username;
        };
      };
    };

    # --- Systemd (prevents getty conflict on tty1 with GDM autologin) ---
    systemd.services = {
      "getty@tty1".enable = false;
      "autovt@tty1".enable = false;
    };

    # --- Spellchecking dictionaries (Spanish and English for LibreOffice, Apostrophe, and GNOME Text Editor) ---
    environment = {
      pathsToLink = ["/share/hyphen"];
      systemPackages = with pkgs; [
        hunspell # Spellchecker engine
        hunspellDicts.en_US # American English spellcheck dictionary
        hunspellDicts.en_GB-ise # British English spellcheck dictionary
        hunspellDicts.es_ES # Spanish (Spain) spellcheck dictionary
        hyphen # Hyphenation rules for LibreOffice and document editors
      ];
    };

    # --- Extra fonts (UI, monospace, and emoji fonts are managed by Stylix) ---
    fonts.packages = with pkgs; [
      nerd-fonts.symbols-only # Fallback Nerd Fonts glyphs for non-patched fonts
      corefonts # Classic Microsoft fonts (Arial, Times New Roman, Courier, etc.)
      # vista-fonts # Microsoft Windows Vista fonts (Calibri, Cambria, Candara, Consolas, Constantia, Corbel)
    ];
  };
}
