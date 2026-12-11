# Feature `backup/restic`: encrypted, deduplicated, incremental backups with restic on a systemd timer.
# Destination, password, and cloud credentials are per host and live OUTSIDE this repository.
# Creates the `restic-main` wrapper (run as root) with repository and password preloaded.
{config, ...}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.backup.restic;
  in {
    options.backup.restic = {
      enable = lib.mkEnableOption "scheduled restic backups";

      repository = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "sftp:backup@nas.lan:/backups/pcdesktop";
        description = ''
          restic repository: local path (`/run/media/${user.username}/<disk>/restic`),
          `sftp:user@host:/path`, `rest:https://…`, `s3:…`, `b2:bucket:/path`, or `rclone:remote:path`.
        '';
      };

      passwordFile = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/restic/password";
        description = "File holding the repository encryption password (root-only, never in this repository).";
      };

      environmentFile = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "/var/lib/restic/env";
        description = "Optional `KEY=value` file with backend credentials (e.g. `B2_ACCOUNT_ID`, `AWS_ACCESS_KEY_ID`).";
      };

      paths = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          user.homeDirectory # Personal files, app state, and ~/Dotfiles (SSH keys, zsh history)
          "/var/lib/tailscale" # Tailscale node identity
          "/var/lib/bluetooth" # Bluetooth pairings
          "/etc/NetworkManager/system-connections" # Saved Wi-Fi / VPN profiles
        ];
        description = "Paths to back up. Paths that do not exist on a host are skipped instead of failing the run.";
      };

      exclude = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          # Caches and trash
          "${user.homeDirectory}/.cache"
          "${user.homeDirectory}/.local/share/Trash"
          "${user.homeDirectory}/.npm"
          "${user.homeDirectory}/.cargo/registry"
          "${user.homeDirectory}/go/pkg/mod"
          "${user.homeDirectory}/.gradle/caches"
          "${user.homeDirectory}/.m2/repository"
          # Large re-downloadable data
          "${user.homeDirectory}/.local/share/Steam"
          "${user.homeDirectory}/VirtualBox VMs"
          "${user.homeDirectory}/.vagrant.d/boxes"
          "${user.homeDirectory}/Downloads"
          # Rebuildable project artifacts
          "node_modules"
          ".venv"
          "__pycache__"
        ];
        description = "restic exclude patterns.";
      };

      schedule = lib.mkOption {
        type = lib.types.str;
        default = "daily";
        description = "systemd `OnCalendar` expression (missed runs are caught up after boot).";
      };

      pruneOpts = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          "--keep-daily 7"
          "--keep-weekly 4"
          "--keep-monthly 12"
          "--keep-yearly 2"
        ];
        description = "Retention policy applied (`forget --prune`) after each backup.";
      };
    };

    config = lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = cfg.repository != null;
          message = "backup.restic.enable requires backup.restic.repository to be set on this host.";
        }
      ];

      services.restic.backups.main = {
        repository = cfg.repository;
        passwordFile = cfg.passwordFile;
        environmentFile = cfg.environmentFile;
        # Initialize once by hand (`sudo restic-main init`): auto-init could silently create a new repository
        # on the internal disk when an external backup disk is not mounted.
        initialize = false;

        # Only pass the paths that exist on this host (missing paths would make restic exit non-zero)
        dynamicFilesFrom = ''
          for p in ${lib.escapeShellArgs cfg.paths}; do
            [ -e "$p" ] && echo "$p"
          done
        '';
        exclude = cfg.exclude;
        extraBackupArgs = [
          "--exclude-caches" # Skip directories tagged with CACHEDIR.TAG
          "--exclude-if-present=.nobackup" # Drop a `.nobackup` file in any folder to skip it
        ];

        pruneOpts = cfg.pruneOpts;
        inhibitsSleep = true; # Do not suspend in the middle of a backup

        timerConfig = {
          OnCalendar = cfg.schedule;
          Persistent = true;
          RandomizedDelaySec = "1h";
        };
      };

      environment.systemPackages = [pkgs.restic];
    };
  };
}
