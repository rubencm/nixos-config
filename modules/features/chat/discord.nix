# Feature `chat/discord`: Discord messaging and voice client
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.chat.discord;
  in {
    options.chat.discord.enable = lib.mkEnableOption "Discord";

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username}.home.packages = with pkgs; [
        discord # Discord messaging, voice chat, and communities app
      ];
    };
  };
}
