# nix-herdr

Nix packages and modules for the
[Herdr](https://github.com/herdrdev/herdr) terminal workspace manager. The
Herdr TUI is the default. Importing a module has no effect. Setting
`programs.herdr.enable` installs the Herdr package and applies the settings
declared by the user; service options start their services only when enabled.
The desktop client has its own flake at
[jpe-nix/nix-sheprd](https://github.com/jpe-nix/nix-sheprd).

Run the TUI without importing a Nix module:

```sh
nix run github:jpe-nix/nix-herdr
```

## Home Manager

Import the module into your Home Manager configuration with `inputs.nix-herdr`
available to the module. Pin the flake input to `v0`:

```nix
nix-herdr.url = "github:jpe-nix/nix-herdr?ref=v0";
```

The module uses its pinned upstream Home Manager Herdr implementation,
including with Home Manager 26.05. This example adds a saved SSH machine and
enables the Pi integration; replace the example SSH alias with an entry from
your own OpenSSH configuration.

```nix
{ inputs, ... }:
{
  imports = [ inputs.nix-herdr.homeManagerModules.default ];

  programs.herdr = {
    enable = true;
    machines.example = {
      label = "Example machine";
      target = "herdr-example";
    };
    integrations.pi.enable = true;
  };
}
```

`programs.herdr.enable` defaults to `false`. Enabling it installs the TUI
package and applies only declared settings. `programs.herdr.settings` defaults
to `{}`; an empty value leaves the configuration file unmanaged.
`programs.herdr.machines` defaults to `null`, which leaves Herdr's saved-machine
catalog unmanaged. Setting it to an attribute set writes the declarative SSH
catalog under the XDG state directory. Each entry needs a `target` (an OpenSSH
alias or SSH target). The label defaults to the attribute name, the stable ID
is derived from that name, the session defaults to `default`, and `enabled`
defaults to `true`. Client selection state remains user-owned. Do not put SSH
credentials or private keys in Nix settings.

The complete Home Manager consumer flake is in
[`templates/home-manager`](templates/home-manager/).

## Optional components

- `programs.herdr.server.enable` defaults to `false`. In Home Manager it
  starts a per-user service on Linux or macOS and sets the
  `HERDR_CONFIG_PATH` and `HERDR_SOCKET_PATH` session variables. The NixOS
  module separately exposes `programs.herdr.enable`, `package`, and
  `server.enable` for a per-user systemd service.
- `programs.herdr.collie.enable` defaults to `false`. It adds the
  [Collie](https://github.com/AltanS/collie) bridge and a user service for
  Collie's upstream phone/PWA client. Shared nonsecret settings are written to
  `~/.collie/config.toml`; the service-only `environment` option is not passed
  to ordinary CLI commands. Collie's instance configuration and `.env` can
  override shared settings and should be reconciled with them. Values in Nix
  must not contain secrets.
- `programs.herdr.core.enable` defaults to `false`. It installs
  [herdr-core](https://github.com/herdrdev/herdr-core) (`hc`, packaged as
  `packages.herdr-core` from its signed release builds). Herdr clients that
  add this machine over SSH, including the mobile app, run `herdr-core` from the
  login's `PATH`. `hc update` leaves a Nix-installed core to Nix.
- Every `programs.herdr.integrations.<name>.enable` option defaults to `false`.

## Options

The `enable`, `package`, `mutableSettings`, and `settings` options are defined
by the pinned [Home Manager Herdr module](https://github.com/nix-community/home-manager/blob/095fef2f265c3c0da4fe315efba8f8a04495ab34/modules/programs/herdr.nix).
Its `package` default is `pkgs.herdr`; this flake sets its own Herdr package as
the effective default. Other Home Manager defaults are defined by this flake.

### Home Manager (`programs.herdr`)

Option paths in these tables are relative to `programs.herdr`. The upstream
`package` default is `pkgs.herdr`; the effective default here is `flake Herdr`.
`flake Herdr` is `nix-herdr.packages.${system}.herdr`, and `flake herdr-core`
is `nix-herdr.packages.${system}.herdr-core`. `Collie output` is
`inputs.collie-upstream.packages.${system}.collie`.

#### Main options

| Option            | Default       | Effect                                   |
| ----------------- | ------------- | ---------------------------------------- |
| `enable`          | `false`       | Installs Herdr; applies declared values. |
| `package`         | `flake Herdr` | Selects TUI and service package.         |
| `mutableSettings` | `false`       | Uses writable config when `true`.        |
| `settings`        | `{}`          | Empty leaves config unmanaged.           |
| `agentManifests`  | `{}`          | Writes named TOML in XDG config.         |
| `machines`        | `null`        | Null: unmanaged; set writes it.          |

#### Server options

| Option                | Default | Effect                                  |
| --------------------- | ------- | --------------------------------------- |
| `server.enable`       | `false` | Runs service; sets both path variables. |
| `server.launchPrefix` | `[]`    | Prefixes the server command.            |
| `server.environment`  | `{}`    | Adds nonsecret service values.          |

#### Core options

| Option         | Default            | Effect                              |
| -------------- | ------------------ | ----------------------------------- |
| `core.enable`  | `false`            | Installs `herdr-core` when enabled. |
| `core.package` | `flake herdr-core` | Selects the core package.           |

#### Collie enable

| Option          | Default | Effect                             |
| --------------- | ------- | ---------------------------------- |
| `collie.enable` | `false` | Installs, configures, runs Collie. |

#### Collie package and settings

| Option               | Default         | Effect                          |
| -------------------- | --------------- | ------------------------------- |
| `collie.package`     | `Collie output` | Selects the Collie package.     |
| `collie.settings`    | `{}`            | Supplies shared nonsecret TOML. |
| `collie.environment` | `{}`            | Adds nonsecret service values.  |

#### Integration options

| Option                       | Default | Effect                        |
| ---------------------------- | ------- | ----------------------------- |
| `integrations.<name>.enable` | `false` | Configures the named adapter. |

### NixOS (`programs.herdr`)

Option paths are relative to `programs.herdr`.

| Option          | Default       | Effect                         |
| --------------- | ------------- | ------------------------------ |
| `enable`        | `false`       | Installs Herdr.                |
| `package`       | `flake Herdr` | Selects the installed package. |
| `server.enable` | `false`       | Runs the systemd user service. |

## Agent integrations

Ten integrations have built-in adapters: `pi`, `omp`, `claude`, `codex`,
`copilot`, `opencode`, `kilo`, `antigravity-cli`, `grok`, and `qwen`. The `pi`,
`omp`, `kilo`, and `grok` adapters install their bundled integration files.
The other six merge Herdr hooks through the application's native Home Manager
renderer; import and enable that application's module where required.

Seven additional integrations need an app-owned renderer: `devin`, `droid`,
`kimi`, `hermes`, `qodercli`, `cursor`, and `mastracode`. Import
`lib.integrations.mkRendererModule` alongside the module that owns the target
application's settings option. For example, when an app module provides
`programs.kimi.settings`:

```nix
{ inputs, ... }:
{
  imports = [
    (inputs.nix-herdr.lib.integrations.mkRendererModule {
      agent = "kimi";
      settingsPath = [ "programs" "kimi" "settings" ];
    })
  ];

  programs.herdr.integrations.kimi.enable = true;
}
```

The `settingsPath` must name an existing app-owned JSON, TOML, or YAML settings
option that merges list values. The factory adds Herdr's configuration
fragment to that option; the app module remains responsible for rendering its
own configuration file. These adapters use upstream default HOME directories
and do not follow runtime configuration-directory overrides. See the
[default paths](docs/examples/README.md#external-renderer-paths). Enabling one
of these seven integrations without its renderer fails module evaluation. No
integration runs an imperative installer or replaces a shared app
configuration file.

The Claude adapter also requires the app-owned renderer to declare
`programs.claude.hooks.events` as event-keyed lists of hook records. The owner
renderer combines these with the legacy `programs.claude.settings.hooks`.

## Flake outputs and systems

The flake exports `homeManagerModules.default` (also `homeModules.default`),
`nixosModules.default`, `darwinModules.default`, and `lib.integrations`.
Packages are `packages.herdr`, `packages.herdr-core`, `packages.collie`, and
`packages.default`;
`apps.default` runs the Herdr TUI.

Supported systems are `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux`.

## Validation

```sh
nix fmt
nix flake check
```

The flake checks cover generated Herdr configuration, default option values,
service definitions, and integration rendering/evaluation. The configuration
check runs the packaged `herdr config check` command against generated TOML.
These checks do not connect to an SSH machine or exercise a live TUI, desktop
client, or Collie network session. CI runs the flake checks on each supported
architecture.

## Upstream projects

- Herdr TUI: [herdrdev/herdr](https://github.com/herdrdev/herdr)
- Herdr package: [Nixpkgs](https://github.com/NixOS/nixpkgs)
- Desktop client: [jpe-nix/nix-sheprd](https://github.com/jpe-nix/nix-sheprd)
- Collie bridge: [AltanS/collie](https://github.com/AltanS/collie)

## License

MIT. See [LICENSE](LICENSE).
