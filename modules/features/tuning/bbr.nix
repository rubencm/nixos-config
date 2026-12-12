# Feature `tuning/bbr`: TCP BBR congestion control with Fair Queue (`fq`) packet scheduler
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.tuning.bbr;
  in {
    options.tuning.bbr.enable = lib.mkEnableOption "TCP BBR congestion control and Fair Queue (fq) packet scheduler";

    config = lib.mkIf cfg.enable {
      boot = {
        kernelModules = ["tcp_bbr"];
        kernel.sysctl = {
          "net.core.default_qdisc" = lib.mkDefault "fq";
          "net.ipv4.tcp_congestion_control" = lib.mkDefault "bbr";
          "net.ipv4.tcp_mtu_probing" = lib.mkDefault 1; # Discover path MTU on VPN/Tailscale/PPPoE links
          "net.ipv4.tcp_fastopen" = lib.mkDefault 3; # Enable TCP Fast Open for both client and server
          "net.ipv4.tcp_slow_start_after_idle" = lib.mkDefault 0; # Keep congestion window warm on idle connections
        };
      };
    };
  };
}
