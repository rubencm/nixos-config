# Vertical feature `minimal`: intermediate layer between `base` and `desktop` (GNOME).
# Groups regional/console settings, nh, nix-index, Avahi mDNS, audio, and XDG directories that do not belong to a minimal base server.
{
  config,
  inputs,
  ...
}: let
  user = config.meta.user;
in {
  nixos.minimal = {
    lib,
    pkgs,
    ...
  }: {
    imports = [
      inputs.nix-index-database.nixosModules.default
    ];

    # Delegate periodic garbage collection to `programs.nh.clean` instead of `nix.gc`
    nix.gc.automatic = false;

    # --- Programs ---
    programs = {
      # Nix CLI helper (`nh os switch`, `nh search`, `nh clean all`) with automatic `nom` + `nvd` diffs
      nh = {
        enable = true;
        flake = lib.mkDefault "${user.homeDirectory}/Desktop/repos/nixos-config";
        clean = {
          enable = true;
          dates = "weekly";
          extraArgs = "--keep 5 --keep-since 14d";
        };
      };

      # Pre-built `nix-locate`, Zsh/Bash `command-not-found`, and `,` (comma) ephemeral runner
      nix-index-database = {
        enable = true;
        comma.enable = true;
      };

      # Dynamic linker shim (`/lib64/ld-linux-x86-64.so.2`) for external prebuilt Linux binaries
      nix-ld.enable = true;
    };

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

        # --- Files and compression ---
        ncdu # Interactive disk usage analyzer by directory
        tree # Display directory and file structure as a tree
        unrar # Extractor for RAR compressed archives
        unzip # Extractor for ZIP compressed archives
        zip # Compressor for ZIP archives
        xz # Compressor and decompressor for .xz / .tar.xz files
        p7zip # 7-Zip (7z) utility for compressing and extracting multiple formats
        zstd # Fast Zstandard compression tool

        # --- Networking ---
        bind # DNS query and diagnostic utilities (dig, nslookup, host)
        (lib.lowPrio inetutils) # Classic networking utilities (telnet, ftp, whois, ping)
        nethogs # Network bandwidth usage monitor grouped by process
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
