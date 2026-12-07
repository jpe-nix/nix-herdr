{
  description = "Home Manager configuration using nix-herdr";

  inputs = {
    pins.url = "github:jpe-nix/jpe-nix-inputs-pins?ref=v0";
    nixpkgs.follows = "pins/nixpkgs-unstable";

    home-manager.follows = "pins/home-manager-unstable";

    nix-herdr = {
      url = "github:jpe-nix/nix-herdr?ref=v0";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    {
      home-manager,
      nix-herdr,
      nixpkgs,
      ...
    }:
    {
      homeConfigurations.example = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
        modules = [
          nix-herdr.homeManagerModules.default
          ./home.nix
        ];
      };
    };
}
