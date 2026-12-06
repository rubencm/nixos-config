# Feature `tuning/tmpfs`: mount /tmp in RAM (tmpfs capped at 50% RAM)
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.tmpfs;
  in {
    options.tuning.tmpfs.enable = lib.mkEnableOption "mounting /tmp as a 50% RAM tmpfs";

    config = lib.mkIf cfg.enable {
      boot.tmp = {
        useTmpfs = lib.mkDefault true;
        tmpfsSize = lib.mkDefault "50%";
      };
    };
  };
}
