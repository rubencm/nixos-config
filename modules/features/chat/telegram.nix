# Feature `chat/telegram`: Telegram Desktop messaging client
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.chat.telegram;
  in {
    options.chat.telegram.enable = lib.mkEnableOption "Telegram Desktop";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        home.packages = with pkgs; [
          telegram-desktop # Official Telegram Desktop messaging client
        ];
      };
  };
}
