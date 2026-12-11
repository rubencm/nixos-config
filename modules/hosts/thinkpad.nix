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
        # --- Networking ---
        networking.hostName = "thinkpad";
        network.tailscale.enable = true;

        # --- Storage (512 GB Toshiba M.2 SATA SSD with UEFI + LUKS2) ---
        storage = {
          device = "/dev/sda";
          luks.enable = true;
        };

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
        hardware.graphics = {
          enable = true;
          enable32Bit = true;
        };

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
