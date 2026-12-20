# Host `thinkpad`: Lenovo ThinkPad T460s (i7-6600U Skylake + HD 520 + 12 GB RAM + 512 GB Toshiba M.2 SATA LUKS2)
# Note: ensure BIOS (`F1` -> Startup -> UEFI/Legacy Boot) is set to `UEFI Only` before installing.
{
  config,
  inputs,
  ...
}: {
  flake.nixosConfigurations.thinkpad = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      config.nixos.desktop
      inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t460s
      inputs.nixos-hardware.nixosModules.common-pc-laptop-ssd
      "${inputs.nixos-hardware}/common/gpu/intel/skylake"
      {
        # --- Desktop theme ---
        stylix.polarity = "light";

        # --- Networking ---
        networking.hostName = "thinkpad";
        network.tailscale.enable = true;

        # --- Storage (512 GB Toshiba M.2 SATA SSD with UEFI + LUKS2) ---
        storage = {
          device = "/dev/sda";
          luks.enable = true;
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
        #   repository = "/mnt/backups/restic/thinkpad";
        # };

        # --- Tuning (12 GB RAM: /tmp + Chrome cache in RAM, TLP, thermald, Zram) ---
        tuning = {
          laptop.enable = true;
          tmpfs.enable = true;
          zram.enable = true;
        };

        # --- Boot and Skylake power/virtualization ---
        boot = {
          kernelModules = ["kvm-intel"];
          kernelParams = [
            "i915.enable_fbc=1" # Skylake framebuffer compression (~0.5W lower idle display draw)
            "mem_sleep_default=deep" # Force S3 deep sleep instead of s2idle
          ];
        };

        # --- Graphics (Intel HD Graphics 520: GuC + hybrid VP9 VA-API via skylake profile) ---
        hardware.graphics.enable = true;

        # --- Services ---
        # Note: `fprintd` is intentionally disabled (`138a:0090` Validity VFS7500 is unsupported by upstream libfprint);
        # `pcscd` is left disabled so USB autosuspend powers down the Alcor AU9540 smartcard reader (`058f:9540`).
        services = {
          smartd.enable = true;
          # Power off the unused internal Sierra Wireless EM7455 4G/LTE modem (`1199:9079`) to save ~1W battery
          tlp.settings.DEVICES_TO_DISABLE_ON_STARTUP = "wwan";
        };
      }
    ];
  };
}
