{ inputs, pkgs }:
let
  inherit (pkgs) lib;
  stub = {
    options.assertions = lib.mkOption {
      type = lib.types.listOf lib.types.anything;
      default = [ ];
    };
  };
  failures =
    extra:
    builtins.filter (a: !a.assertion)
      (lib.evalModules {
        modules = [
          stub
          inputs.self.darwinModules.default
          extra
        ];
      }).config.assertions;
  removed = failures { programs.herdr.nativeUI.enable = true; };
in
assert failures { } == [ ];
assert builtins.length removed == 1;
assert lib.hasInfix "nix-sheprd" (builtins.head removed).message;
pkgs.runCommand "herdr-darwin" { } "touch $out"
