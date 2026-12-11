# Vertical feature `minimal`: intermediate layer between `base` and `desktop` (GNOME).
# Groups regional/console settings, Nix tooling (`shell.nix`), Avahi mDNS, audio, and XDG directories that do not belong to a minimal base server.
{
  nixos.minimal = {
    lib,
    pkgs,
    ...
  }: {
    # Nix tooling: `nh` + scheduled cleanup, `nix-locate`, and `,` comma (`shell/nix.nix`)
    shell.nix.enable = lib.mkDefault true;

    # --- Programs ---
    # Dynamic linker shim (`/lib64/ld-linux-x86-64.so.2`) for external prebuilt Linux binaries
    programs.nix-ld.enable = true;

    # --- Localization and console ---
    time.timeZone = "Europe/Madrid";

    i18n = {
      defaultLocale = "en_US.UTF-8";
      extraLocaleSettings = {
        LC_NUMERIC = "es_ES.UTF-8";
        LC_TIME = "es_ES.UTF-8";
        LC_MONETARY = "es_ES.UTF-8";
        LC_PAPER = "es_ES.UTF-8";
        LC_MEASUREMENT = "es_ES.UTF-8";
      };
    };

    console.keyMap = "us";

    # --- Services ---
    services = {
      # Local network mDNS discovery (personal machines only, not public VPSes)
      avahi = {
        enable = true;
        nssmdns4 = true;
        openFirewall = true;
      };

      # Audio with PipeWire + WirePlumber
      pulseaudio.enable = false;
      pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };
    };

    # --- Security ---
    security.rtkit.enable = true;

    # --- Environment and packages ---
    environment = {
      # Prevent automatic recreation of XDG user directories on login
      etc."xdg/user-dirs.conf".text = ''
        enabled=False
        filename_encoding=UTF-8
      '';

      systemPackages = with pkgs; [
        # --- Filesystems ---
        ntfs3g # Read/write support for NTFS partitions
        nfs-utils # Client and utilities for mounting NFS network shares
      ];
    };
  };

  home.minimal = {config, ...}: {
    # Custom XDG user directories matching ~/.config/user-dirs.dirs from Arch
    xdg.userDirs = {
      enable = true;
      createDirectories = true;
      desktop = "${config.home.homeDirectory}/Desktop";
      download = "${config.home.homeDirectory}/Downloads";
      templates = "${config.home.homeDirectory}/Templates";
      publicShare = "${config.home.homeDirectory}/Public";
      documents = "${config.home.homeDirectory}";
      music = "${config.home.homeDirectory}";
      pictures = "${config.home.homeDirectory}";
      videos = "${config.home.homeDirectory}";
      projects = null;
    };
  };
}
