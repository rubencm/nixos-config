# Feature `dev/intellij`: JetBrains IntelliJ IDEA Ultimate (`jetbrains.idea` in NixOS 26.11+)
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.dev.intellij;
  in {
    options.dev.intellij.enable = lib.mkEnableOption "JetBrains IntelliJ IDEA Ultimate";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        home.packages = with pkgs; [
          jetbrains.idea # JetBrains IntelliJ IDEA Ultimate (unified distribution in 2025.3+ / NixOS 26.11)
        ];
      };
  };
}
