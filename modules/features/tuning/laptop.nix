# Feature `tuning/laptop`: laptop power management (TLP + charge thresholds), thermald, and GNOME battery/lock settings
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.laptop;
    gnomeEnabled = config.desktop.gnome.enable;
  in {
    options.tuning.laptop.enable = lib.mkEnableOption "laptop power management, battery charge thresholds, and screen lock tuning";

    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        # --- Power management and thermals ---
        # Use TLP with 75-80% battery charge thresholds instead of power-profiles-daemon
        services = {
          thermald.enable = true;
          power-profiles-daemon.enable = false;
          tlp = {
            enable = true;
            settings = {
              CPU_SCALING_GOVERNOR_ON_AC = "performance";
              CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
              CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
              CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
              START_CHARGE_THRESH_BAT0 = 75;
              STOP_CHARGE_THRESH_BAT0 = 80;
              START_CHARGE_THRESH_BAT1 = 75;
              STOP_CHARGE_THRESH_BAT1 = 80;
            };
          };
        };
      })

      {
        # --- Laptop GNOME overrides (battery percentage, screen lock, 5-min idle timeout) ---
        home-manager.users.${user.username} = {lib, ...}: let
          gvariant = lib.hm.gvariant;
        in
          lib.mkIf (cfg.enable && gnomeEnabled) {
            dconf.settings = {
              "org/gnome/desktop/interface".show-battery-percentage = true;
              "org/gnome/desktop/screensaver".lock-enabled = true;
              "org/gnome/desktop/session".idle-delay = gvariant.mkUint32 300;
            };
          };
      }
    ];
  };
}
