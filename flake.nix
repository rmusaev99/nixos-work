{
  description = "NixOS config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";
    nixpkgs-chrome.url = "github:NixOS/nixpkgs/nixos-unstable";
    ide.url = "github:ross-oliveira/ide";
    ide.inputs.nixpkgs.follows = "nixpkgs-chrome";
  };

  outputs = { self, nixpkgs, nixpkgs-chrome, ide }:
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
      };
      modules = [ ./configuration.nix ];
    };
  };
}
