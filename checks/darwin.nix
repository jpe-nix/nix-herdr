{
  inputs,
  pkgs,
  package,
}:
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
pkgs.runCommand "herdr-darwin" { } (
  # The program itself, not only a wrapper, stays below *.app/Contents,
  # where the store optimiser never hard-links it.
  lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
    program=${package}/libexec/herdr.app/Contents/Helpers/.herdr-wrapped
    test "$(stat -c %s "$program")" -gt 1000000
    ${package}/bin/herdr --version
  ''
  + "touch $out"
)
