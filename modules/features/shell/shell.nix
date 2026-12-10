# Feature `shell/shell`: basic user shell environment (`~/.local/bin` PATH and Git configuration)
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.shell;
  in {
    options.shell.enable = lib.mkEnableOption "basic user shell PATH and Git configuration";

    config.home-manager.users.${user.username} = {lib, ...}:
      lib.mkIf cfg.enable {
        # --- Home & XDG ---
        home.sessionPath = [
          "$HOME/.local/bin"
        ];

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
}
