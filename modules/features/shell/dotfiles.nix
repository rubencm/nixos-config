# Feature `shell/dotfiles`: live symlinks from $HOME into a PRIVATE dotfiles directory kept outside this
# public repository (SSH keys, tokens...). Files stay editable in place without rebuilding
# (`config.lib.file.mkOutOfStoreSymlink`) and the whole directory can be backed up in one go.
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    ...
  }: let
    cfg = config.shell.dotfiles;
  in {
    options.shell.dotfiles = {
      enable = lib.mkEnableOption "symlinks from $HOME into the private dotfiles directory";

      dir = lib.mkOption {
        type = lib.types.str;
        default = user.dirs.dotfiles;
        description = "Private dotfiles directory (never inside this public repository).";
      };

      links = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = {
          # SSH client config and keys (ssh checks the permissions of the target file: keep keys at 0600)
          ".ssh/config" = "ssh/config";
          ".ssh/id_rsa" = "ssh/id_rsa";
          ".ssh/id_rsa.pub" = "ssh/id_rsa.pub";
          ".ssh/id_rsa_main" = "ssh/id_rsa_main";
          ".ssh/id_rsa_main.pub" = "ssh/id_rsa_main.pub";
          ".ssh/id_rsa_git_nopwd" = "ssh/id_rsa_git_nopwd";
          ".ssh/id_rsa_git_nopwd.pub" = "ssh/id_rsa_git_nopwd.pub";
        };
        description = ''
          Map of `$HOME`-relative link paths to paths relative to `shell.dotfiles.dir`.
          Missing targets just produce dangling links until the file is restored.
        '';
      };
    };

    config = lib.mkIf cfg.enable {
      home-manager.users.${user.username} = {
        config,
        lib,
        pkgs,
        ...
      }: {
        home.file =
          lib.mapAttrs (_: source: {
            source = config.lib.file.mkOutOfStoreSymlink "${cfg.dir}/${source}";
          })
          cfg.links;

        # Make sure the private directory exists (0700) so zsh can write its history right after install
        home.activation.privateDotfilesDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
          run ${pkgs.coreutils}/bin/install -d -m700 "${cfg.dir}"
        '';

        # Zsh history lives in the private directory (no symlink: zsh saves it by writing a new file and renaming it)
        programs.zsh.history.path = "${cfg.dir}/zsh_history";
      };
    };
  };
}
