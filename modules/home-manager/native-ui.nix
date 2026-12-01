{ inputs }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.herdr;
  toml = pkgs.formats.toml { };
  # The same helpers the pinned upstream Herdr module uses for mutable settings.
  generators = import (inputs.home-manager-src + "/modules/lib/generators.nix") { inherit lib; };
  fontSection =
    name:
    lib.mkOption {
      type = lib.types.submodule {
        freeformType = toml.type;
        options = {
          family = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "JetBrainsMono Nerd Font";
            description = "Font family for the ${name}. It must be installed locally; null uses the platform default.";
          };
          size = lib.mkOption {
            type = lib.types.nullOr (lib.types.ints.between 8 48);
            default = null;
            example = 13;
            description = "Font size for the ${name}, in logical pixels.";
          };
        };
      };
      default = { };
      description = "Font and other settings for the ${name}.";
    };
  # Drop unset typed options and the empty tables they leave behind.
  rendered = lib.filterAttrs (_: v: v != { }) (
    lib.filterAttrsRecursive (_: v: v != null) cfg.nativeUI.settings
  );
in
{
  options.programs.herdr.nativeUI = {
    enable = lib.mkEnableOption "the Sheprd desktop client (formerly Herdr UI)";
    settings = lib.mkOption {
      type = lib.types.submodule {
        freeformType = toml.type;
        options = {
          theme = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "light:Catppuccin Latte,dark:Catppuccin Mocha";
            description = "Color scheme: a built-in or Ghostty theme name, a path, or a light/dark pair.";
          };
          layout = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "compact-rounded";
            description = ''Sidebar layout, such as "normal", "comfortable" or "compact", with an optional "-rounded" suffix.'';
          };
          terminal = fontSection "terminal";
          ui = fontSection "interface";
          sidebar = fontSection "sidebar";
          tabs = fontSection "tab strip";
        };
      };
      default = { };
      example = lib.literalExpression ''
        {
          theme = "Nord";
          layout = "compact";
          tab_layout = "pills";
          confirm_close_pane = false;
          terminal = {
            family = "JetBrainsMono Nerd Font";
            size = 14;
          };
          ui.size = 13;
          status_bar.usage = "compact";
        }
      '';
      description = ''
        Sheprd settings merged into {file}`$XDG_CONFIG_HOME/herdr/config-gpui.local.toml`
        on activation. The file stays a writable regular file, so changes made in
        Sheprd's Settings are kept, and declared values win on the next activation.
        Removing a declaration does not remove it from the file. Empty settings
        leave the file unmanaged. The option applies on every platform,
        independent of `enable`, because on macOS the app is installed at the
        nix-darwin level. Values are stored in the Nix store and must not
        contain secrets.
      '';
    };
  };
  config = lib.mkMerge [
    (lib.mkIf (cfg.enable && cfg.nativeUI.enable) {
      assertions = [
        {
          assertion = !pkgs.stdenv.hostPlatform.isDarwin;
          message = "On macOS, import nix-herdr.darwinModules.default and enable programs.herdr.nativeUI at the nix-darwin system level, outside home-manager.users.";
        }
      ];
      home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
        inputs.native-ui.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    })
    (lib.mkIf (cfg.enable && rendered != { }) {
      home.activation.herdrNativeUISettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
        generators.mkImpureConfigMerger {
          inherit pkgs;
          format = "toml";
          empty = "{}";
          jqOperation = "$dynamic * $static";
          path = "${config.xdg.configHome}/herdr/config-gpui.local.toml";
          staticSettings = toml.generate "sheprd-settings.toml" rendered;
          mode = "600";
        }
      );
    })
  ];
}
