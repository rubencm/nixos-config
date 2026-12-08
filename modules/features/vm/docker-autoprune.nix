# Feature `vm/docker-autoprune`: scheduled daily cleanup of unused Docker images, containers, and volumes
{...}: {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.vm.docker.autoPrune;
  in {
    options.vm.docker.autoPrune.enable = lib.mkEnableOption "scheduled daily pruning of unused Docker images, containers, and volumes";

    config = lib.mkIf (config.vm.docker.enable && cfg.enable) {
      # Automatically prune unused Docker images, containers, and volumes daily at 04:15
      # so automated image updates (e.g. Watchtower) do not fill up disk space.
      virtualisation.docker.autoPrune = {
        enable = true;
        dates = lib.mkDefault "04:15";
        flags = lib.mkDefault [
          "--all"
          "--volumes"
        ];
        allVolumes.enable = lib.mkDefault true;
      };
    };
  };
}
