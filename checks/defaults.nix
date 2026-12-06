{ inputs, pkgs }:
let
  inherit (pkgs) lib;
  homeWith =
    modules:
    inputs.home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      modules = [
        {
          home = {
            username = "test";
            homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/test" else "/home/test";
            stateVersion = lib.trivial.release;
          };
        }
      ]
      ++ modules;
    };
  home =
    herdr:
    homeWith [
      inputs.self.homeManagerModules.default
      { programs.herdr = herdr; }
    ];

  # Everything a module can change in a user environment besides its packages.
  effects = configuration: {
    files = builtins.attrNames configuration.config.home.file;
    activation = builtins.attrNames configuration.config.home.activation;
    sessionVariables = builtins.attrNames configuration.config.home.sessionVariables;
    systemd = builtins.attrNames configuration.config.systemd.user.services;
    launchd = builtins.attrNames configuration.config.launchd.agents;
  };
  packages = configuration: map lib.getName configuration.config.home.packages;
  added = configuration: lib.subtractLists (packages baseline) (packages configuration);

  baseline = homeWith [ ];
  imported = homeWith [ inputs.self.homeManagerModules.default ];
  cfg = imported.config.programs.herdr;
  unused = home {
    settings.theme.name = "test";
    core.enable = true;
    server.enable = true;
  };
  plain = home { enable = true; };
  server = home {
    enable = true;
    package = pkgs.hello;
    server.enable = true;
  };
  enabled = home {
    enable = true;
    package = pkgs.hello;
    settings.theme.name = "test";
    machines.example.target = "example.invalid";
  };
  legacy = home {
    enable = true;
    package = pkgs.hello;
    remotes.old = "old.invalid";
  };
  nativeUI = home { nativeUI.enable = true; };
  core = home {
    enable = true;
    package = pkgs.hello;
    core = {
      enable = true;
      package = pkgs.cowsay;
    };
  };
in
assert effects imported == effects baseline && packages imported == packages baseline;
assert effects unused == effects baseline && packages unused == packages baseline;
assert effects plain == effects baseline;
assert builtins.length (added plain) == 1;
assert effects core == effects baseline;
assert builtins.length (added core) == 2;
assert builtins.elem "HERDR_SOCKET_PATH" (effects server).sessionVariables;
assert builtins.elem "HERDR_CONFIG_PATH" (effects server).sessionVariables;
assert !(builtins.tryEval nativeUI.config.home.packages).success;
assert !cfg.enable;
assert !cfg.server.enable;
assert cfg.server.launchPrefix == [ ] && cfg.server.environment == { };
assert !cfg.collie.enable;
assert !cfg.core.enable;
assert !(builtins.elem pkgs.cowsay enabled.config.home.packages);
assert builtins.elem pkgs.cowsay core.config.home.packages;
assert !(builtins.tryEval legacy.config.programs.herdr.enable).success;
assert cfg.machines == null;
assert builtins.all (integration: !integration.enable) (builtins.attrValues cfg.integrations);
assert !enabled.config.programs.herdr.server.enable;
assert builtins.hasAttr "herdr/config.toml" enabled.config.xdg.configFile;
assert !(builtins.hasAttr "herdr/config.toml" plain.config.xdg.configFile);
assert builtins.hasAttr "${enabled.config.xdg.stateHome}/herdr/client/endpoints.json"
  enabled.config.home.file;
assert
  !(builtins.hasAttr "${enabled.config.xdg.stateHome}/herdr/client/endpoint-selection.json" enabled.config.home.file);
assert enabled.config.programs.herdr.machines.example.label == "example";
assert enabled.config.programs.herdr.machines.example.session == "default";
assert !(enabled.config.home.activation ? herdrConfigMerge);
assert
  cfg.settings == { } && cfg.agentManifests == { } && cfg.remotes == { } && cfg.defaultRemote == null;
pkgs.runCommand "herdr-defaults" { } "touch $out"
