# Feature `office/apostrophe`: minimalist Markdown editor for GNOME
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.office.apostrophe;
  in {
    options.office.apostrophe.enable = lib.mkEnableOption "Apostrophe (Markdown editor)";

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username}.home.packages = with pkgs; [
        apostrophe # Minimalist Markdown document editor for GNOME
      ];
    };
  };
}
