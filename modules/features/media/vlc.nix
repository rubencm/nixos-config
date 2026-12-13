# Feature `media/vlc`: VLC multimedia player
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.media.vlc;
  in {
    options.media.vlc.enable = lib.mkEnableOption "VLC (multimedia player)";

    config = lib.mkIf cfg.enable {
      # Note: Nixpkgs `pkgs.vlc` already compiles in all standard plugins (`ffmpeg`, `dav1d` AV1,
      # `libva` VA-API, `libbluray-full` + `libaacs`, `libdvdnav`, `chromecast`, `wayland`, `samba`, `srt`).
      home-manager.users.${user.username}.home.packages = with pkgs; [
        vlc # Universal video and audio multimedia player
      ];
    };
  };
}
