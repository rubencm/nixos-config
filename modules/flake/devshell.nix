# Per-architecture outputs (`perSystem`): formatter and development shell
{inputs, ...}: {
  perSystem = {
    pkgs,
    system,
    ...
  }: {
    # Official formatter (`nix fmt`)
    formatter = pkgs.alejandra;

    # Development shell for editing and deploying the repository (`nix develop`)
    devShells.default = pkgs.mkShell {
      packages = [
        pkgs.git # Git version control
        pkgs.alejandra # Automatic Nix file formatter
        pkgs.deadnix # Scanner for unused Nix bindings and arguments
        pkgs.statix # Linter for Nix antipatterns and idiomatic style
        pkgs.nix-tree # Interactive terminal viewer for Nix store dependency graphs
        pkgs.nil # LSP server for Nix completion and diagnostics
        pkgs.nixos-anywhere # Unattended remote NixOS + disko installer over SSH
        inputs.disko.packages.${system}.disko # Declarative disk partitioning CLI
      ];
    };
  };
}
