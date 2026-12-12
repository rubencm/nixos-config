# Dendritic core (`mightyiam/dendritic`): defines `meta.user`, cumulative `deferredModule` layers
# (`base` -> `minimal` -> `desktop`, and `base` -> `server`), and optional `vm` guest module.
{
  config,
  inputs,
  lib,
  ...
}: let
  user = config.meta.user;
in {
  options = {
    meta.user = {
      username = lib.mkOption {
        type = lib.types.str;
        default = "rubencm";
        description = "Primary system and Home Manager username.";
      };

      fullName = lib.mkOption {
        type = lib.types.str;
        default = "Ruben Calvo";
        description = "Full name for the primary user and Git author.";
      };

      email = lib.mkOption {
        type = lib.types.str;
        default = "rubencm@google.com";
        description = "Default Git email address.";
      };

      gitSigningKey = lib.mkOption {
        type = lib.types.str;
        default = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC4x/2e5T97PHbuhnTTVmA8kqZ9NE9tppfMT4ewEez6GUQj+Fz20fCiIBNyB4lUnjHo/SX5Z8lp7EvN/uJBI3gG3SrGTRXzDcxqp8Ey12zjRSH40/hUSKsXzk9YL89p5WjNtAYpvTlyaGT/05o56Tp9jU9jIGGJ2qKo5oNaaojJmOy6jcHZs4zIY1kwaWD6v31QzPPaVrAgfCmpTzdpP6IlY2BowhQLadDaYRde/uJyHv+LxsNZLXupRPWxWUdiuGPlZrSwLPGXvreygPMkpWbsJ3qd5wEgsbCvDYu4+SwY+t6WVJ5j/KDSTaW6u0KVs9kOu4XNxyUXcgitVCrUPZSEvVpO6YZKNImn/KiCKJo1eY2CcFm6dA/wxSKrxyqFAZ1cAsk6xiYWOiafwJDj53ba3sRTrrAZzi4EVexrdKSX7v3xloi/sJcVVcAR++7zAQnrKinYtUm3vv6VbEVhEulzUjV+J5ifwYLKjYbf2BFqFbLCG7uNc5XNNL6ZYUVX8FWa9Qo1CokzT+rkr7FsqLBPvjjhqpsRvsbJyaQ7NfblFwVYHWVGR5ob+SGla5G8V/KQMlGWsegQ3Va61O8zZqhaj5WnvaRPcoVRurk2PbqBd4cYDct+A6yX1BJArwAOWKZCmwY0prRKnkq+1tWESlBezfiph89ju5AkrPX9/qHvcw==";
        description = "Public SSH key used to sign Git commits (verified by comin before deploying).";
      };

      homeDirectory = lib.mkOption {
        type = lib.types.str;
        default = "/home/${config.meta.user.username}";
        description = "Home directory of the primary user.";
      };

      dirs = {
        desktop = lib.mkOption {
          type = lib.types.str;
          default = "${user.homeDirectory}/Desktop";
          description = "User Desktop directory (XDG_DESKTOP_DIR).";
        };

        downloads = lib.mkOption {
          type = lib.types.str;
          default = "${user.homeDirectory}/Downloads";
          description = "User Downloads directory (XDG_DOWNLOAD_DIR).";
        };

        templates = lib.mkOption {
          type = lib.types.str;
          default = "${user.homeDirectory}/Templates";
          description = "User Templates directory (XDG_TEMPLATES_DIR).";
        };

        public = lib.mkOption {
          type = lib.types.str;
          default = "${user.homeDirectory}/Public";
          description = "User Public share directory (XDG_PUBLICSHARE_DIR).";
        };

        dotfiles = lib.mkOption {
          type = lib.types.str;
          default = "${user.homeDirectory}/Dotfiles";
          description = "Private dotfiles directory kept outside this public repository.";
        };

        nixosConfig = lib.mkOption {
          type = lib.types.str;
          default = "${user.dirs.desktop}/repos/nixos-config";
          description = "Local checkout path of this NixOS configuration repository.";
        };
      };

      sshKeys = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDWJSOUonjikynMWMMTWNmKgipMwwQBsS+HajI1tnNlB/Cw9vVs8dWTXttec7EojFTovb7v7/cOiUaRn3s35qR81Aka8JCmZe1bK7R0TgQBIYahssYdELxLo2CxJCkeAr6QKLz8666sR+MPCzC3RsrsmbXXFofhNp5w5/qEgswM+UrttcfleXHisHSm3ro0s7KsdoKa2PeWnBHVNV3zHJpuzTBleYO0hFsOTMpgjqLUPbB8CMpiIhRMxoEC17PmtfyfxquywZ7R4FCarJrPep0ioztmCnhDYzfSP0fWLBuV+kLYtGkcQZaT6qPeUW4iLZtcfhmcqSAzT2zkEL/Z5ka4iFmQbg4vL/hV7sxhiyrE3fIqSKnyZBFV/I1MUXX80AyW8ViB2oZnsZHT2dn7d9ifacOldncHzaVLO9r8F5kwd9lJi0V6sch60w4wwVGL90wiw2LPtstdPoSpDnAkkdhdkaiDxBO1/kukxp0e4+97QmnqyfO3jkrISa/Ez3CFyTHqZLU6APABT2HkC4BP9o+NySLdAINv3c4PLmUygfyI7e67wcbJc+f+/hijitHnSh2+InTuxKpZhZCn0gNG8XJln7xdC+p8ZbRZlR4D07rUzHmCx+Adphk+hsDXO2hsLaGfblvOwfMJbt9DpYoxTl1fw4V8W9+M9SgVHXvXT8Tzxw== main"
        ];
        description = "Authorized public SSH keys for the primary user.";
      };
    };

    nixos = {
      base = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Base NixOS layer shared by all machines (Nix, networking, user, and toggleable feature options).";
      };

      minimal = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Intermediate NixOS layer between `base` and `desktop` (includes `nixos.base` + locales, timezone, console, Avahi, audio, and XDG).";
      };

      desktop = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Graphical NixOS layer with desktop environment (includes `nixos.minimal`).";
      };

      vm = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Optional NixOS virtual machine guest module (disables physical firmware blobs and `fwupd`).";
      };

      server = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Headless server NixOS layer (includes `nixos.base` + `srvos`-inspired hardening and resilience).";
      };
    };

    home = {
      base = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Base Home Manager layer (user, Zsh, and Git).";
      };

      minimal = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Intermediate Home Manager layer between `base` and `desktop` (XDG directories).";
      };

      desktop = lib.mkOption {
        type = lib.types.deferredModule;
        default = {};
        description = "Graphical Home Manager layer for desktop (`dconf` and GTK).";
      };
    };
  };

  config = {
    systems = [
      "x86_64-linux"
    ];

    # Connects Home Manager inside `nixos.base` and injects `home.base`
    nixos.base = {
      imports = [
        inputs.home-manager.nixosModules.home-manager
      ];

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "bak";
        overwriteBackup = true;
        users.${user.username}.imports = [config.home.base];
      };
    };

    # Cumulative layer inheritance without duplicating imports (`base` -> `minimal` -> `desktop`, and `base` -> `server`)
    nixos.minimal = {
      imports = [config.nixos.base];
      home-manager.users.${user.username}.imports = [config.home.minimal];
    };

    nixos.desktop = {
      imports = [config.nixos.minimal];
      home-manager.users.${user.username}.imports = [config.home.desktop];
    };

    nixos.server = {
      imports = [config.nixos.base];
    };
  };
}
