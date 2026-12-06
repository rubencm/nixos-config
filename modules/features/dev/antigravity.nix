# Feature `dev/antigravity`: Google Antigravity CLI (`agy`) and Antigravity IDE
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.dev.antigravity;
  in {
    options.dev.antigravity.enable = lib.mkEnableOption "Google Antigravity CLI and Antigravity IDE";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        home.packages = with pkgs; [
          antigravity-cli # Google Antigravity agentic CLI companion (`agy`)
          antigravity-ide # Google Antigravity agent-first IDE
        ];
      };
  };
}
