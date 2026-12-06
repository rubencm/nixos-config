# Feature `tuning/logs`: persistent log size cap (`journald` 100M) and disabled crash dumps (`coredump`)
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.logs;
  in {
    options.tuning.logs.enable = lib.mkEnableOption "journald log size cap (100M) and disabling core dumps";

    config = lib.mkIf cfg.enable {
      services.journald.settings.Journal.SystemMaxUse = lib.mkDefault "100M";
      systemd.coredump.enable = lib.mkDefault false;
    };
  };
}
