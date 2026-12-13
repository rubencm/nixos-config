# Vertical feature `base`: universal NixOS + Home Manager configuration
# Contributes its configuration to `nixos.base` and `home.base` without needing `specialArgs`.
{
  config,
  inputs,
  ...
}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: {
    # --- Default system tuning (overridable per host) ---
    tuning = {
      bbr.enable = lib.mkDefault true;
      logs.enable = lib.mkDefault true;
      oomd.enable = lib.mkDefault true;
    };

    # --- Nix and nixpkgs ---
    nixpkgs.config.allowUnfree = true;

    nix = {
      registry.nixpkgs.flake = inputs.nixpkgs;
      nixPath = ["nixpkgs=${inputs.nixpkgs}"];
      channel.enable = false;

      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        auto-optimise-store = true;
        trusted-users = [
          "root"
          "@wheel"
        ];
      };

      gc = {
        automatic = lib.mkDefault true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };
    };

    # --- Boot ---
    # Clean /tmp on boot whenever /tmp is not mounted as tmpfs in RAM
    boot.tmp.cleanOnBoot = lib.mkDefault (!config.boot.tmp.useTmpfs);

    # --- Networking and services ---
    networking = {
      nftables.enable = true;
      modemmanager.enable = false;
      networkmanager = {
        enable = true;
        wifi.backend = "iwd";
        settings.connectivity.enabled = false;
      };
    };

    systemd = {
      # Wipe leftover Nix build directories at boot after a crash or power loss
      tmpfiles.rules = [
        "D! /nix/var/nix/builds 0755 root root -"
      ];

      services = {
        NetworkManager-wait-online.enable = lib.mkIf config.networking.networkmanager.enable false;
        # Retry `nix-gc` if it fails due to an active build/lock instead of waiting another week
        nix-gc.serviceConfig.Restart = lib.mkDefault "on-failure";
      };
    };

    services.resolved.enable = true;

    # --- Security and users ---
    security = {
      sudo.enable = false;
      sudo-rs = {
        enable = true;
        wheelNeedsPassword = true;
      };
    };

    users.users.${user.username} = {
      isNormalUser = true;
      uid = 1000;
      description = user.fullName;
      initialPassword = lib.mkDefault "nixos"; # Change it after installing with `passwd`
      extraGroups =
        ["wheel"]
        ++ lib.optional config.networking.networkmanager.enable "networkmanager";
      openssh.authorizedKeys.keys = user.sshKeys;
    };

    # --- Environment and packages ---
    environment = {
      defaultPackages = [];
      variables.EDITOR = "nano";

      # Disable mDNS/LLMNR in systemd-resolved (avoids port 5353 collision with Avahi)
      etc."systemd/resolved.conf.d/10-local.conf".text = ''
        [Resolve]
        MulticastDNS=no
        LLMNR=no
      '';

      systemPackages = with pkgs; [
        killall
        git
        nano
        # vim
        wget
        curl
      ];
    };

    # --- Localization ---
    i18n.supportedLocales = lib.mkDefault [
      "C.UTF-8/UTF-8"
      "en_US.UTF-8/UTF-8"
      "es_ES.UTF-8/UTF-8"
    ];

    # --- Documentation and system ---
    documentation = {
      nixos.enable = false;
      doc.enable = false;
      info.enable = false;
    };
    system.stateVersion = "26.11";
  };

  home.base = {osConfig, ...}: {
    home = {
      username = user.username;
      homeDirectory = user.homeDirectory;
      stateVersion = osConfig.system.stateVersion;
      sessionPath = [
        "$HOME/.local/bin"
      ];
    };

    programs.home-manager.enable = true;
    systemd.user.startServices = "sd-switch";
  };
}
