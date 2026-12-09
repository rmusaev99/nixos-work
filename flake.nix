{
  description = "NixOS config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";
    nixpkgs-chrome.url = "github:NixOS/nixpkgs/nixos-unstable";
    ide.url = "github:ross-oliveira/ide";
    ide.inputs.nixpkgs.follows = "nixpkgs-chrome";
    nvim-config = {
      url = "github:ross-oliveira/nvim-config";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, nixpkgs-chrome, ide, nvim-config }:
  let
    system = "x86_64-linux";
    newerPkgs = import nixpkgs-chrome {
      inherit system;
      config.allowUnfreePredicate = pkg: nixpkgs-chrome.lib.getName pkg == "google-chrome";
    };
  in {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = {
        googleChrome = newerPkgs.google-chrome;
        rustTools = [ newerPkgs.rustc newerPkgs.cargo newerPkgs.clippy newerPkgs.rustfmt ];
        idePackage = ide.packages.${system}.default;
        nvimConfig = nvim-config;
        nvimTools = [ newerPkgs.neovim newerPkgs.tree-sitter ];
      };
      modules = [ ./configuration.nix ];
    };
  };
}
