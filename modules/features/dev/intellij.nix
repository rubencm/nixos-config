# Feature `dev/intellij`: JetBrains IntelliJ IDEA Ultimate (`jetbrains.idea` in NixOS 26.11+)
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.dev.intellij;
  in {
    options.dev.intellij.enable = lib.mkEnableOption "JetBrains IntelliJ IDEA Ultimate";

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username}.home.packages = with pkgs; [
        jetbrains.idea # JetBrains IntelliJ IDEA Ultimate (unified distribution in 2025.3+ / NixOS 26.11)
      ];
    };
  };
}
