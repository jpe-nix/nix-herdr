{
  description = "Declarative Herdr TUI and companion services";

  inputs = {
    pins.url = "github:jpe-nix/jpe-nix-inputs-pins?ref=v0";
    nixpkgs.follows = "pins/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    home-manager.follows = "pins/home-manager-unstable";
    home-manager-src = {
      url = "github:nix-community/home-manager/095fef2f265c3c0da4fe315efba8f8a04495ab34";
      flake = false;
    };
    nix-devenv = {
      url = "github:dryvist/nix-devenv?ref=v0";
      inputs.channels.inputs.nixpkgs.follows = "nixpkgs";
      inputs.channels.inputs.nixpkgs-unstable.follows = "nixpkgs";
    };
    collie-upstream = {
      url = "github:AltanS/collie";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      flake-parts,
      nix-devenv,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];
      imports = [ nix-devenv.flakeModules.nix ];
      flake = {
        lib.integrations = import ./lib/integrations.nix { inherit (inputs.nixpkgs) lib; };
        homeManagerModules.default = import ./modules/home-manager { inherit inputs; };
        homeModules.default = self.homeManagerModules.default;
        nixosModules.default = import ./modules/nixos.nix { inherit inputs; };
        darwinModules.default = import ./modules/removed-options.nix;
        templates.home-manager = {
          path = ./templates/home-manager;
          description = "Home Manager configuration using nix-herdr";
        };
      };
      perSystem =
        {
          system,
          pkgs,
          config,
          ...
        }:
        {
          packages = {
            herdr = pkgs.symlinkJoin {
              name = "herdr-${pkgs.herdr.version}-with-integrations";
              paths = [ pkgs.herdr ];
              inherit (pkgs.herdr) version meta;
              nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
              postBuild = ''
                mkdir -p "$out/share/herdr"
                # The base package may already ship integrations, linked in read-only.
                rm -rf "$out/share/herdr/integrations"
                cp -R ${pkgs.herdr.src}/src/integration/assets "$out/share/herdr/integrations"
                chmod -R u+w "$out/share/herdr/integrations"
                for hook in "$out"/share/herdr/integrations/*/*.sh; do
                  substituteInPlace "$hook" --replace-fail python3 ${pkgs.python3}/bin/python3
                  if grep -q 'mktemp ' "$hook"; then
                    substituteInPlace "$hook" \
                      --replace-fail 'mktemp ' '${pkgs.coreutils}/bin/mktemp ' \
                      --replace-fail 'cat >' '${pkgs.coreutils}/bin/cat >' \
                      --replace-fail 'rm -f ' '${pkgs.coreutils}/bin/rm -f '
                  fi
                done
              ''
              # The Nix store optimiser hard-links identical files into
              # /nix/store/.links, except below *.app/Contents on macOS. macOS
              # identifies a program by its path and searches all of its hard
              # links at each check, so herdr lives in such a directory.
              # Contents/Helpers holds plain executables; Contents/MacOS would
              # make codesign expect a complete app bundle.
              + pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
                helpers="$out/libexec/herdr.app/Contents/Helpers"
                mkdir -p "$helpers"
                # nixpkgs may wrap herdr. The wrapped program is the one that
                # keeps running, so copy it and wrap it again inside the bundle.
                program="$out/bin/.herdr-wrapped"
                [ -e "$program" ] || program="$out/bin/herdr"
                cp -L "$program" "$helpers/herdr"
                rm -f "$out/bin/.herdr-wrapped"
                wrapProgram "$helpers/herdr" --suffix PATH : ${pkgs.python3Minimal}/bin
                ln -sf "$helpers/herdr" "$out/bin/herdr"
              '';
            };
            herdr-core = pkgs.callPackage ./packages/herdr-core.nix { };
            collie = inputs.collie-upstream.packages.${system}.collie;
            default = self.packages.${system}.herdr;
          };
          apps.default = {
            type = "app";
            program = "${self.packages.${system}.herdr}/bin/herdr";
          };
          devShells.default = pkgs.mkShell {
            inputsFrom = [ config.pre-commit.devShell ];
          };
          checks = {
            config = import ./checks/config.nix {
              inherit inputs pkgs;
              package = self.packages.${system}.herdr;
            };
            core = pkgs.runCommand "herdr-core-version" { } ''
              ${self.packages.${system}.herdr-core}/bin/hc --version | grep -F ${
                self.packages.${system}.herdr-core.version
              }
              touch "$out"
            '';
            darwin = import ./checks/darwin.nix {
              inherit inputs pkgs;
              package = self.packages.${system}.herdr;
            };
            defaults = import ./checks/defaults.nix { inherit inputs pkgs; };
            nixos = import ./checks/nixos.nix { inherit inputs pkgs; };
            services = import ./checks/services.nix { inherit inputs pkgs; };
            integrations = import ./checks/integrations.nix {
              inherit pkgs;
              inherit (pkgs) lib;
              package = self.packages.${system}.herdr;
            };
          };
        };
    };
}
