# Feature `dev/meld`: Meld visual diff/merge tool and declarative dconf settings
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.dev.meld;
  in {
    options.dev.meld.enable = lib.mkEnableOption "Meld (visual diff/merge tool)";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        home.packages = with pkgs; [
          meld # Visual diff and merge tool for files, directories, and Git branches
        ];

        dconf.settings."org/gnome/meld" = {
          enable-space-drawer = true;
          folder-shallow-comparison = true;
          highlight-current-line = true;
          highlight-syntax = true;
          show-line-numbers = true;
        };
      };
  };
}
