{ inputs, pkgs }:
let
  home = inputs.home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      inputs.self.homeManagerModules.default
      {
        home = {
          username = "test";
          homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/test" else "/home/test";
          stateVersion = "26.05";
        };
        programs.herdr = {
          enable = true;
          nativeUI.settings = {
            layout = "compact";
            terminal.size = 14;
            sidebar.gap = 4.0;
          };
        };
      }
    ];
  };
  activation = home.config.home.activation.herdrNativeUISettings.data;
in
pkgs.runCommand "herdr-native-ui-settings-check" { } ''
  script=${pkgs.writeText "activation" activation}
  grep -F config-gpui.local.toml "$script" > /dev/null
  # The merger embeds the generated TOML's store path; read it back.
  static=$(grep -o '/nix/store/[a-z0-9]*-sheprd-settings.toml' "$script" | head -n1)
  grep -Fx 'layout = "compact"' "$static"
  grep -Fx 'size = 14' "$static"
  ! grep -F '[ui]' "$static"
  ! grep -F '[tabs]' "$static"
  touch "$out"
''
