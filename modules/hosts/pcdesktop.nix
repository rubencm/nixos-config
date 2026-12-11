# Host `pcdesktop`: future installation on physical PC (Intel i7-7700K + NVIDIA RTX 5060 + NVMe LUKS2)
{
  config,
  inputs,
  ...
}: let
  user = config.meta.user;
in {
  flake.nixosConfigurations.pcdesktop = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.nixos.desktop
      inputs.nixos-hardware.nixosModules.common-pc
      inputs.nixos-hardware.nixosModules.common-pc-ssd
      inputs.nixos-hardware.nixosModules.common-cpu-intel-cpu-only
      "${inputs.nixos-hardware}/common/gpu/nvidia/blackwell"
      (
        {pkgs, ...}: {
          # --- Networking ---
          networking.hostName = "pcdesktop";

          # --- Performance tuning ---
          tuning = {
            rebar.enable = true;
            tmpfs.enable = true;
            zram.enable = true;
          };

          # --- Storage (500 GB NVMe with UEFI + LUKS2; leaves 2 TB /dev/sda untouched) ---
          storage = {
            device = "/dev/nvme0n1";
            luks.enable = true;
            rootMountOptions = [
              "noatime"
              "commit=60"
            ];
          };

          # --- Backups (example; see README "Copias de seguridad con restic") ---
          # TODO: set up the Samba share on the NAS, then fill in the real server/share and uncomment.
          # restic has no SMB backend: the share is mounted on demand (automount) and used as a local path.
          # Credentials stay outside the repo: /var/lib/restic/smb-credentials (chmod 600) with
          #   username=<user>
          #   password=<password>
          # One-time: create /var/lib/restic/password, `nh os switch`, then `sudo restic-main init`.
          # boot.supportedFilesystems = ["cifs"];
          # fileSystems."/mnt/backups" = {
          #   device = "//nas.lan/backups";
          #   fsType = "cifs";
          #   options = [
          #     "credentials=/var/lib/restic/smb-credentials"
          #     "uid=0"
          #     "gid=0"
          #     "file_mode=0600"
          #     "dir_mode=0700"
          #     "noauto"
          #     "nofail"
          #     "_netdev"
          #     "x-systemd.automount"
          #     "x-systemd.idle-timeout=10min"
          #     "x-systemd.mount-timeout=30s"
          #   ];
          # };
          # backup.restic = {
          #   enable = true;
          #   repository = "/mnt/backups/restic/pcdesktop";
          #   schedule = "*-*-* 03:00";
          # };

          # --- Boot and kernel ---
          boot = {
            loader.systemd-boot = {
              configurationLimit = 10;
              memtest86.enable = true;
            };

            # Early KMS on NVIDIA so the stage-1 LUKS2 passphrase prompt renders at native resolution
            initrd.kernelModules = [
              "nvidia"
              "nvidia_modeset"
              "nvidia_uvm"
              "nvidia_drm"
            ];

            kernelModules = [
              "kvm-intel"
              "drivetemp" # Expose SATA drive temperatures via kernel hwmon (`sensors`)
            ];

            blacklistedKernelModules = [
              "nct6775" # ASUS Z270 ACPI (\_GPE.HWM) reserves Super I/O 0x290-0x299
              "iTCO_wdt" # Disable Intel TCO hardware watchdog to avoid shutdown hangs
              "iTCO_vendor_support"
              "kvm_amd" # Silence harmless AMD KVM probe error on Intel CPU
            ];

            kernelParams = [
              "quiet"
              "splash"
              "nvidia_drm.fbdev=1"
              "nowatchdog"
              "intel_iommu=on"
              "iommu=pt"
            ];

            # Save VRAM in RAM (/tmp tmpfs) on suspend and disable aggressive Intel AX200 Wi-Fi power saving
            extraModprobeConfig = ''
              options nvidia NVreg_TemporaryFilePath=/tmp
              options iwlwifi power_save=0 fw_restart=0
              options iwlmvm power_scheme=1
            '';
          };

          # --- Hardware ---
          hardware = {
            graphics = {
              enable = true;
              enable32Bit = true;
            };
            i2c.enable = true;
            keyboard.qmk.enable = true;
            nvidia.powerManagement.enable = true;
            logitech.wireless.enable = true;

            # Declarative network CUPS queue for Brother DCP-L2530DW (uses `brlaser` L2537DW/L2530DW family PPD)
            printers.ensurePrinters = [
              {
                name = "Brother-DCP-L2530DW";
                description = "Brother DCP-L2530DW";
                deviceUri = "lpd://192.168.0.116:515/PASSTHRU";
                model = "drv:///brlaser.drv/brl2537d.ppd";
                ppdOptions = {
                  PageSize = "A4";
                };
              }
            ];

            # Declarative network SANE scanner for Brother DCP-L2530DW (uncomment to enable)
            # sane = {
            #   enable = true;
            #   brscan4 = {
            #     enable = true;
            #     netDevices.brother = {
            #       model = "DCP-L2530DW";
            #       ip = "192.168.0.116";
            #     };
            #   };
            # };
          };

          # --- Services ---
          services = {
            printing = {
              enable = true;
              cups-pdf = {
                enable = true;
                instances.pdf.settings.Out = "\${HOME}/PDF";
              };
              drivers = [
                pkgs.brlaser # Open-source CUPS driver for monochrome Brother laser printers
              ];
            };
            pcscd.enable = true;
            smartd.enable = true;

            # LACT GPU control daemon with MSI RTX 5060 overclock (+180 MHz core, +2000 MHz VRAM)
            lact = {
              enable = true;
              settings = {
                version = 7;
                daemon = {
                  log_level = "info";
                  admin_group = "wheel";
                  disable_clocks_cleanup = false;
                };
                apply_settings_timer = 5;
                gpus."10DE:2D05-1462:5371-0000:01:00.0" = {
                  fan_control_enabled = false;
                  gpu_clock_offsets."0" = 180;
                  mem_clock_offsets."0" = 2000;
                };
                current_profile = null;
                auto_switch_profiles = false;
              };
            };
          };

          # --- Systemd (disable suspend and hibernation on desktop PC; also hides Suspend in GNOME menu) ---
          systemd.sleep.settings.Sleep = {
            AllowSuspend = "no";
            AllowHibernation = "no";
            AllowHybridSleep = "no";
            AllowSuspendThenHibernate = "no";
          };

          # --- Programs ---
          programs = {
            solaar.enable = true;
            virt-manager.enable = true;
          };

          # --- Virtualization (KVM via libvirtd; VirtualBox is also inherited from `desktop` via `kvm.enable_virt_at_load=0`) ---
          virtualisation.libvirtd.enable = true;

          # --- Users ---
          users.users.${user.username}.extraGroups = [
            "libvirtd"
            "i2c"
            "lp"
            "scanner"
            "dialout"
          ];

          # --- System packages ---
          environment.systemPackages = with pkgs; [
            android-tools # ADB and Fastboot tools for debugging Android devices
            nvme-cli # Management, health, and inspection for NVMe SSDs
            smartmontools # S.M.A.R.T. monitoring and diagnostics for HDDs and SSDs
            lm_sensors # Temperature, voltage, and fan sensor readings
            i2c-tools # Diagnostic tools for motherboard and RAM SMBus/I2C buses
            lshw # Detailed inventory of the machine's physical hardware
            libva-utils # vainfo utility to verify hardware video acceleration (VA-API)
            glmark2 # Benchmark for testing OpenGL performance and functionality
            vkmark # Benchmark for testing Vulkan performance and functionality
            memtester # Utility to test RAM stability and errors
            efibootmgr # Management of UEFI boot entries in motherboard NVRAM
            # simple-scan # GNOME Document Scanner GUI for SANE (uncomment together with `hardware.sane`)
          ];
        }
      )
    ];
  };
}
