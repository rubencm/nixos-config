# Feature `shell/nix`: Nix CLI tooling
# - nh (`nh os switch`, `nh search`, `nh clean all`) with automatic `nom` build output + `nvd` diffs,
#   and periodic garbage collection through `nh clean`
# - Pre-built nix-index database: `nix-locate`, Zsh/Bash `command-not-found`, and `,` (comma) ephemeral runner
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
    ...
  }: let
    cfg = config.shell.nix;
  in {
    imports = [inputs.nix-index-database.nixosModules.default];

    options.shell.nix.enable = lib.mkEnableOption "Nix CLI tooling (nh with scheduled cleanup, nix-locate, comma)";

    config = lib.mkMerge [
      # The imported module defaults to enabled; tie it to this switch so hosts without it stay untouched
      {programs.nix-index-database.enable = cfg.enable;}

      (lib.mkIf cfg.enable {
        # Delegate periodic garbage collection to `programs.nh.clean` instead of `nix.gc`
        nix.gc.automatic = false;

        programs = {
          nh = {
            enable = true;
            flake = lib.mkDefault "${user.homeDirectory}/Desktop/repos/nixos-config";
            clean = {
              enable = true;
              dates = "weekly";
              extraArgs = "--keep 5 --keep-since 14d";
            };
          };

          nix-index-database.comma.enable = true;
        };
      })
    ];
  };
}
