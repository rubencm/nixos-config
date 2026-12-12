# Feature `disko`: declarative disk partitioning, LUKS2, and UEFI/BIOS bootloader layout (`disko` + `nixos-anywhere`)
{inputs, ...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.storage;

    rootFilesystem = {
      type = "filesystem";
      format = "ext4";
      extraArgs = ["-L" "nixos"];
      mountpoint = "/";
      mountOptions = cfg.rootMountOptions;
    };
  in {
    imports = [
      inputs.disko.nixosModules.disko
    ];

    options.storage = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to generate the declarative disko layout and bootloader configuration from `storage.*`.";
      };

      device = lib.mkOption {
        type = lib.types.str;
        default = "/dev/sda";
        description = "Primary target block device for disko.";
      };

      firmware = lib.mkOption {
        type = lib.types.enum [
          "uefi"
          "bios"
        ];
        default = "uefi";
        description = "Boot firmware mode (`uefi` with systemd-boot + ESP, or `bios` with GRUB + EF02).";
      };

      luks = {
        enable = lib.mkEnableOption "LUKS2 full-disk encryption on the root partition";

        passwordFile = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = "/tmp/secret.key";
          description = "Temporary file path in installer RAM holding the initial LUKS passphrase (used by `nixos-anywhere --disk-encryption-keys`).";
        };
      };

      rootMountOptions = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = ["noatime"];
        description = "Mount options for the ext4 root filesystem.";
      };
    };

    config = lib.mkIf cfg.enable {
      # --- Bootloader matching target firmware (`uefi` -> systemd-boot, `bios` -> GRUB on GPT EF02) ---
      boot.loader =
        if cfg.firmware == "uefi"
        then {
          systemd-boot = {
            enable = lib.mkDefault true;
            configurationLimit = lib.mkDefault 5;
            consoleMode = lib.mkDefault "max";
          };
          efi.canTouchEfiVariables = lib.mkDefault true;
        }
        else {
          systemd-boot.enable = lib.mkDefault false;
          efi.canTouchEfiVariables = lib.mkDefault false;
          grub = {
            enable = lib.mkDefault true;
            configurationLimit = lib.mkDefault 5;
          };
        };

      # --- Declarative GPT partition layout (`disko`) ---
      disko.devices.disk.main = {
        type = "disk";
        device = cfg.device;
        content = {
          type = "gpt";
          partitions =
            (lib.optionalAttrs (cfg.firmware == "bios") {
              bios = {
                size = "1M";
                type = "EF02"; # GRUB BIOS boot partition (`disko` sets `boot.loader.grub.devices` automatically)
              };
            })
            // (lib.optionalAttrs (cfg.firmware == "uefi") {
              ESP = {
                size = "1G";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  extraArgs = [
                    "-F"
                    "32"
                    "-n"
                    "BOOT"
                  ];
                  mountpoint = "/boot";
                  mountOptions = [
                    "fmask=0077"
                    "dmask=0077"
                  ];
                };
              };
            })
            // (
              if cfg.luks.enable
              then {
                luks = {
                  size = "100%";
                  content = {
                    type = "luks";
                    name = "luksdev";
                    passwordFile = cfg.luks.passwordFile;
                    extraFormatArgs = [
                      "--type"
                      "luks2"
                      "--label"
                      "NIXOS_LUKS"
                    ];
                    settings = {
                      allowDiscards = true;
                      bypassWorkqueues = true;
                    };
                    content = rootFilesystem;
                  };
                };
              }
              else {
                root = {
                  size = "100%";
                  content = rootFilesystem;
                };
              }
            );
        };
      };
    };
  };
}
