# Feature `dev/php`: JetBrains PhpStorm IDE and HashiCorp Vagrant
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.dev.php;
  in {
    options.dev.php.enable = lib.mkEnableOption "JetBrains PhpStorm IDE and Vagrant";

    config.home-manager.users.${user.username} = {
      lib,
      pkgs,
      ...
    }:
      lib.mkIf cfg.enable {
        home.packages = with pkgs; [
          jetbrains.phpstorm # JetBrains PhpStorm IDE for PHP and web development
          vagrant # HashiCorp Vagrant development environment manager
        ];
      };
  };
}
