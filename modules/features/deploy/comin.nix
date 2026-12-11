# Feature `deploy/comin`: GitOps pull-based auto-deployment of this flake with `comin`
# Polls the Git remote and deploys `nixosConfigurations.<hostName>` only when the
# last commit is SSH-signed by `meta.user.gitSigningKey`.
{
  config,
  inputs,
  ...
}: let
  user = config.meta.user;
in {
  nixos.base = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.deploy.comin;
  in {
    imports = [inputs.comin.nixosModules.comin];

    options.deploy.comin = {
      enable = lib.mkEnableOption "GitOps auto-deployment with comin";

      url = lib.mkOption {
        type = lib.types.str;
        default = "https://github.com/rubencm/nixos-config.git";
        description = "Git remote URL to poll (public repository, no token required).";
      };

      branch = lib.mkOption {
        type = lib.types.str;
        default = "master";
        description = "Branch deployed by comin.";
      };

      operation = lib.mkOption {
        type = lib.types.enum [
          "switch"
          "boot"
          "test"
        ];
        default = "switch";
        description = "`switch-to-configuration` action applied to new commits on the main branch.";
      };

      pollPeriod = lib.mkOption {
        type = lib.types.int;
        default = 3600; # 1 hour
        description = "Seconds between Git fetches.";
      };
    };

    config = lib.mkIf cfg.enable {
      services.comin = {
        enable = true;

        # Only deploy when the last commit is signed by my Git SSH signing key
        sshAllowedSignersPath = toString (pkgs.writeText "comin-allowed-signers" ''
          ${user.email} namespaces="git" ${user.gitSigningKey}
        '');

        remotes = [
          {
            name = "origin";
            url = cfg.url;
            branches.main = {
              name = cfg.branch;
              operation = cfg.operation;
            };
            poller.period = cfg.pollPeriod;
          }
        ];
      };
    };
  };
}
