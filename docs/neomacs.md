# Neoemacs alongside GNU Emacs

Rapture can run a separate Neoemacs instance through the same Home Manager
module as GNU Emacs:

```nix
imports = [ inputs.rapture.homeManagerModules.rapture ];
nixpkgs.overlays = [ inputs.rapture.overlays.default ];

programs.rapture = {
  enable = true;
  plugins = myPlugins;
  neomacs.enable = true;
};
```

Neoemacs inherits `plugins` and `fontPackages` from `programs.rapture`. Its
`package`, `plugins`, and `fontPackages` options can be set independently.
`programs.rapture.neomacs.finalPackage` exposes the configured package. See
the [package definition](../nix/packages/neomacs/default.nix) for its version
and supported platforms.

Home Manager installs two applications:

- **Neoemacs** starts a standalone editor.
- **Neoemacs Client** opens a frame on the named `neomacs` daemon.

The `neomacs` service starts with the graphical session, through systemd on
Linux or a launchd agent on macOS. macOS installs both application bundles
through Home Manager. The commands are `neomacs FILE` and
`neomacsclient -c FILE`. The client fails if the daemon is unavailable.
On Linux, start it with `systemctl --user start neomacs`; on macOS, start
the Home Manager launchd agent or run `neomacs --fg-daemon=neomacs`.
The primary Emacs service, commands, and default editor remain unchanged.

Neoemacs stores editor state under
`${XDG_CONFIG_HOME:-$HOME/.config}/neomacs`. Its launcher excludes user init
files and loads the generated Rapture configuration through the base
package's site-start file. Loading on `before-init-hook` lets the shared
configuration register its startup hooks before they run.

## Package API

The overlay exposes `pkgs.neomacs` and
`pkgs.rapture.buildNeomacs { package, plugins, fontPackages }`. All arguments
are optional. The configured result exposes only `neomacs` and
`neomacsclient` commands. The underlying package retains the Emacs-compatible
commands required by the Nix package builders.

```sh
nix build .#checks.x86_64-linux.rapture-neomacs --no-link
nix build .#checks.aarch64-darwin.rapture-neomacs --no-link
nix flake check
```
