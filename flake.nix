{
  description = "NixOS config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    ide.url = "github:ross-oliveira/ide";
    ide.inputs.nixpkgs.follows = "nixpkgs";
    nvim-config = {
      url = "github:ross-oliveira/nvim-config";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, ide, nvim-config }:
  let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "google-chrome";
    };
  in {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = {
        googleChrome = pkgs.google-chrome;
        rustTools = [ pkgs.rustc pkgs.cargo pkgs.clippy pkgs.rustfmt ];
        idePackage = ide.packages.${system}.default;
        nvimConfig = nvim-config;
        nvimTools = [ pkgs.neovim pkgs.tree-sitter ];
      };
      modules = [ ./configuration.nix ];
    };
  };
}
