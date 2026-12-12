{
  description = "Declarative NixOS and Home Manager configuration (dendritic architecture with flake-parts)";

  inputs = {
    # Stable Nixpkgs 26.11
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    # Official hardware profiles (ThinkPad T460s, Intel CPU, NVIDIA Blackwell, SSD)
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Modular flake framework and automatic loader for the ./modules tree
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";

    # Home Manager (26.11)
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pre-built nix-index database (`nix-locate`, Zsh `command-not-found`, and `,` comma runner)
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative disk partitioning (`disko`, paired with `nixos-anywhere`)
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # GitOps pull-based auto-deployment from this repository (`comin`)
    comin = {
      url = "github:nlewo/comin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # System-wide theming from a single base16 palette (`desktop/stylix.nix`)
    stylix = {
      url = "github:nix-community/stylix/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree ./modules);
}
