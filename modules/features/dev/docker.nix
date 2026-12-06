# Feature `dev/docker`: Docker daemon with log rotation, `docker` group, and `docker-compose`
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.dev.docker;
  in {
    options.dev.docker.enable = lib.mkEnableOption "Docker and docker-compose";

    config = lib.mkIf cfg.enable {
      # --- Virtualization ---
      # Docker with log rotation (socket-activated on demand unless overridden)
      virtualisation.docker = {
        enable = true;
        enableOnBoot = lib.mkDefault false;
        daemon.settings = {
          "log-driver" = "local";
          "log-opts" = {
            "max-size" = "10m";
            "max-file" = "3";
          };
        };
      };

      # --- Users ---
      users.users.${user.username}.extraGroups = ["docker"];

      # --- System packages ---
      environment.systemPackages = with pkgs; [
        docker-compose # Multi-container application orchestrator for Docker
      ];
    };
  };
}
