# Feature `shell/zsh`: Zsh login shell and Home Manager configuration with Oh My Zsh (`agnoster`)
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.shell.zsh;
  in {
    options.shell.zsh.enable = lib.mkEnableOption "Zsh login shell with Oh My Zsh";

    config = lib.mkMerge [
      (lib.mkIf cfg.enable {
        programs.zsh.enable = true;
        users.users.${user.username}.shell = pkgs.zsh;
      })

      {
        home-manager.users.${user.username} = {lib, ...}:
          lib.mkIf cfg.enable {
            programs.zsh = {
              enable = true;
              enableCompletion = true;
              autosuggestion.enable = true;
              syntaxHighlighting.enable = true;
              historySubstringSearch.enable = true;
              defaultKeymap = "emacs";
              history = {
                ignoreAllDups = true;
                size = 50000;
                save = 50000;
              };
              oh-my-zsh = {
                enable = true;
                theme = "agnoster";
                plugins = [
                  "git"
                  "sudo"
                ];
                # Hide `user@host` in local terminals while still showing it over SSH
                extraConfig = ''
                  DEFAULT_USER="${user.username}"
                '';
              };
              initContent = ''
                WORDCHARS=''${WORDCHARS//[\/]}
              '';
            };
          };
      }
    ];
  };
}
