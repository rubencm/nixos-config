# Feature `tuning/zswap`: compressed RAM cache in front of backing disk swap (Zswap with zstd + LRU eviction)
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.zswap;
  in {
    options.tuning.zswap.enable = lib.mkEnableOption "compressed RAM cache in front of disk swap (Zswap with zstd + LRU shrinker)";

    config = lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = config.swapDevices != [];
          message = "`tuning.zswap.enable` requires at least one backing disk swap entry in `swapDevices` (e.g. `/swapfile`).";
        }
      ];

      zramSwap.enable = false;

      boot = {
        kernelParams = [
          "zswap.enabled=1"
          "zswap.compressor=zstd"
          "zswap.zpool=zsmalloc"
          "zswap.max_pool_percent=50"
          "zswap.shrinker_enabled=1"
        ];
        kernel.sysctl = {
          "vm.swappiness" = lib.mkDefault 100;
          "vm.page-cluster" = lib.mkDefault 0;
        };
      };
    };
  };
}
