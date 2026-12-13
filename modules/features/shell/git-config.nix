# Feature `shell/git-config`: Git user identity, defaults, and SSH commit signing
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.shell.git-config;
  in {
    options.shell.git-config.enable = lib.mkEnableOption "Git user identity and SSH commit signing";

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username} = {
        # --- Basic Git identity and SSH signing ---
        programs.git = {
          enable = true;
          signing = {
            key = "${user.homeDirectory}/.ssh/id_rsa_git_nopwd";
            signByDefault = true;
            format = "ssh";
          };
          settings = {
            user = {
              name = user.fullName;
              email = user.email;
            };
            core = {
              editor = "nano";
              fileMode = false;
            };
            color.ui = true;
            http.sslBackend = "openssl";
            push.autoSetupRemote = true;
          };
        };
      };
    };
  };
}
