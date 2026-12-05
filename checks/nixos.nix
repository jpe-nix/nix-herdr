{ inputs, pkgs }:
let
  inherit (pkgs) lib;
  stub = {
    options = {
      environment.systemPackages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
      };
      systemd.user.services = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = { };
      };
    };
  };
  evaluate =
    herdr:
    (lib.evalModules {
      specialArgs = { inherit pkgs; };
      modules = [
        stub
        inputs.self.nixosModules.default
        { programs.herdr = herdr; }
      ];
    }).config;
  empty = evaluate { };
  enabled = evaluate { enable = true; };
  server = evaluate {
    enable = true;
    server.enable = true;
  };
in
assert empty.environment.systemPackages == [ ] && empty.systemd.user.services == { };
assert builtins.length enabled.environment.systemPackages == 1;
assert enabled.systemd.user.services == { };
assert builtins.attrNames server.systemd.user.services == [ "herdr" ];
pkgs.runCommand "herdr-nixos" { } "touch $out"
