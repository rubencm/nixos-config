# Feature `games/steam`: Steam gaming platform, Protontricks, GE-Proton, and Feral GameMode
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.games.steam;
  in {
    options.games.steam.enable = lib.mkEnableOption "Steam gaming platform";

    config = lib.mkIf cfg.enable {
      # --- Steam & GameMode (Steam automatically enables 32-bit graphics/PipeWire and controller udev rules) ---
      programs = {
        steam = {
          enable = true;
          protontricks.enable = true;
          extraCompatPackages = with pkgs; [
            proton-ge-bin # Community GE-Proton compatibility layer for Windows games
          ];
        };

        gamemode.enable = true;
      };

      # --- Users ---
      users.users.${user.username}.extraGroups = [
        "gamemode"
      ];
    };
  };
}
