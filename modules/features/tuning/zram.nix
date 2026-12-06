# Feature `tuning/zram`: compressed in-RAM block swap (Zram with zstd) for hosts without disk swap
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.zram;
  in {
    options.tuning.zram.enable = lib.mkEnableOption "compressed in-RAM swap device (Zram with zstd) for hosts without disk swap";

    config = lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = !(config.tuning.zram.enable && config.tuning.zswap.enable);
          message = "`tuning.zram.enable` and `tuning.zswap.enable` are mutually exclusive: use `zram` without disk swap, or `zswap` with a backing swapfile/partition.";
        }
      ];

      # Disable zswap so it does not intercept pages before reaching zram
      boot = {
        kernelParams = ["zswap.enabled=0"];
        kernel.sysctl = {
          "vm.swappiness" = lib.mkDefault 180;
          "vm.watermark_boost_factor" = lib.mkDefault 0;
          "vm.watermark_scale_factor" = lib.mkDefault 125;
          "vm.page-cluster" = lib.mkDefault 0;
        };
      };

      zramSwap = {
        enable = true;
        algorithm = lib.mkDefault "zstd";
        memoryPercent = lib.mkDefault 50;
        priority = lib.mkDefault 100;
      };
    };
  };
}
