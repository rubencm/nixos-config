# Feature `dev/php`: JetBrains PhpStorm IDE and HashiCorp Vagrant
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.dev.php;
  in {
    options.dev.php.enable = lib.mkEnableOption "JetBrains PhpStorm IDE and Vagrant";

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username}.home.packages = with pkgs; [
        jetbrains.phpstorm # JetBrains PhpStorm IDE for PHP and web development
        vagrant # HashiCorp Vagrant development environment manager
      ];
    };
  };
}
