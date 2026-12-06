# Feature `office/apostrophe`: minimalist Markdown editor for GNOME
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.office.apostrophe;
  in {
    options.office.apostrophe.enable = lib.mkEnableOption "Apostrophe (Markdown editor)";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        home.packages = with pkgs; [
          apostrophe # Minimalist Markdown document editor for GNOME
        ];
      };
  };
}
