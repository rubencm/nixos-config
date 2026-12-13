# Feature `office/libreoffice`: LibreOffice office suite
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.office.libreoffice;
  in {
    options.office.libreoffice.enable = lib.mkEnableOption "LibreOffice (office suite)";

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username}.home.packages = with pkgs; [
        libreoffice # Full office suite (Writer, Calc, Impress, Draw)
      ];
    };
  };
}
