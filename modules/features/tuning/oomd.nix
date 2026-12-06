# Feature `tuning/oomd`: proactive userspace out-of-memory protection (`systemd-oomd`)
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.oomd;
  in {
    options.tuning.oomd.enable = lib.mkEnableOption "proactive out-of-memory killer (systemd-oomd) for user and system slices";

    config = lib.mkIf cfg.enable {
      systemd.oomd = {
        enable = lib.mkDefault true;
        enableUserSlices = lib.mkDefault true;
      };
    };
  };
}
