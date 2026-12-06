# Feature `chat/discord`: Discord messaging and voice client
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.chat.discord;
  in {
    options.chat.discord.enable = lib.mkEnableOption "Discord";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        home.packages = with pkgs; [
          discord # Discord messaging, voice chat, and communities app
        ];
      };
  };
}
