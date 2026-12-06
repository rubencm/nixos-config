# Vertical feature `shell-git`: system and user Zsh configuration, and Git (with SSH signing)
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {pkgs, ...}: {
    programs.zsh.enable = true;
    users.users.${user.username}.shell = pkgs.zsh;
  };

  home.base = {
    # --- Home & XDG ---
    home.sessionPath = [
      "$HOME/.local/bin"
    ];

    # --- Programs ---
    programs = {
      btop.enable = true;
      fd.enable = true;
      jq.enable = true;
      ripgrep.enable = true;

      fzf = {
        enable = true;
        enableZshIntegration = true;
      };

      zoxide = {
        enable = true;
        enableZshIntegration = true;
      };

      git = {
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

      zsh = {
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
  };
}
