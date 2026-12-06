# Feature `utils/gparted`: GParted graphical disk partition editor
{...}: {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: {
    options.utils.gparted.enable = lib.mkEnableOption "GParted (graphical partition editor)";

    config = lib.mkIf config.utils.gparted.enable {
      environment.systemPackages = with pkgs; [
        gparted # Graphical disk partition editor
      ];
    };
  };
}
