# Feature `chat/telegram`: Telegram Desktop messaging client
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.chat.telegram;
  in {
    options.chat.telegram.enable = lib.mkEnableOption "Telegram Desktop";

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username}.home.packages = with pkgs; [
        telegram-desktop # Official Telegram Desktop messaging client
      ];
    };
  };
}
