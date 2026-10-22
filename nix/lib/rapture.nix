{
  lib,
  stdenv,
  concatTextFile,
  replaceVars,
  ...
}:

let
  assertPluginType =
    plugin:
    if (lib.typeOf plugin != "set") || !(plugin ? rapturePluginInputs) then
      throw "using invalid type for rapture plugin"
    else
      plugin;

  parsePlugins = builtins.concatMap (
    p:
    if p ? rapturePluginInputs then
      [ p ]
    else
      builtins.warn "Skipping plugin ${p.name}. It must be built using rapture.mkPlugin" [ ]
  );

  getPluginName = plugin: (assertPluginType plugin).name;

  getPluginDependencies = plugin: map getPluginName plugin.rapturePluginInputs or [ ];

  getPluginsFromScope =
    pluginsScope:
    lib.removeAttrs pluginsScope [
      "callPackage"
      "newScope"
      "overrideScope"
      "packages"
    ];

  concatPluginContents =
    plugins:
    concatTextFile {
      name = "config.org";
      files = map toString plugins;
    };

  # concatPluginEmacsInputs combines the emacsInputs setting for each plugin.
  concatPluginEmacsInputs =
    plugins: epkgs: builtins.concatLists (map (plugin: plugin.emacsInputs epkgs) plugins);

  # concatPluginOverride combines the overrides of each plugin.
  concatPluginOverride =
    plugins: self: super:
    builtins.foldl' lib.mergeAttrs { } (map (plugin: plugin.pluginOverride self super) plugins);

  concatPluginBuildInputs = plugins: builtins.concatLists (map (plugin: plugin.buildInputs) plugins);

  concatPluginRuntimeInputs =
    plugins: builtins.concatLists (map (plugin: plugin.runtimeInputs) plugins);

  concatPluginFontPackages =
    plugins: builtins.concatLists (map (plugin: plugin.fontPackages) plugins);

  mkPlugin =
    {
      name,
      version ? "develop",
      depends ? (_plugins: [ ]),
      buildInputs ? [ ],
      # Executables Emacs subprocesses need after startup. These are added to
      # the final Emacs wrapper PATH, unlike buildInputs-only resources.
      runtimeInputs ? [ ],
      # Font packages needed by the plugin. Home Manager can install these into
      # the platform font registry while buildEmacs keeps them in the closure.
      fontPackages ? [ ],
      emacsInputs ? (_epkgs: [ ]),
      override ? (_self: _super: { }),
      vars ? { },
      # Shell commands that validate the plugin, with ordinary stdenv check
      # phase semantics: they run before the install phase and must call
      # runHook preCheck/postCheck themselves. $src is the config with `vars`
      # already substituted, so a suite reads the file the plugin ships.
      checkPhase ? null,
      nativeCheckInputs ? [ ],
      src,
      # Generated sources can supply their text to avoid reading a build output
      # during package discovery. writeText/writeTextFile already expose it.
      configText ? src.text or (builtins.readFile src),
    }:
    let
      resolvedSrc = if vars == { } then src else replaceVars src vars;
      # Rename depends so that we have a more domain specific key in the derivation.
      rapturePluginInputs = depends;
      checkArgs = lib.optionalAttrs (checkPhase != null) {
        doCheck = true;
        inherit checkPhase nativeCheckInputs;
      };
    in
    stdenv.mkDerivation (
      {
        # Standard mkDerivation arguments
        inherit name version buildInputs;
        src = resolvedSrc;
        dontUnpack = true;
        dontBuild = true;
        dontConfigure = true;
        installPhase = ''
          cp "$src" "$out"
        '';
        # Keys that rapturePlugin derivations will have, these will later be
        # used by the buildEmacs function to do the topological sorting. They
        # live in passthru so that a plugin adding a check phase through
        # overrideAttrs keeps them.
        passthru = {
          configText = lib.foldlAttrs (
            text: name: value:
            builtins.replaceStrings [ "@${name}@" ] [
              (if value == null then "@${name}@" else toString value)
            ] text
          ) configText vars;
          inherit
            emacsInputs
            rapturePluginInputs
            runtimeInputs
            fontPackages
            ;
          pluginOverride = override;
        };
      }
      // checkArgs
    );

  topoSort = import ./toposort.nix { inherit lib; } getPluginName getPluginDependencies;

  # buildConfig creates the final config.org file with the given rapture plugins.
  buildConfig =
    plugins:
    let
      parsedPlugins = parsePlugins plugins;

      # Dark magic, build the plugins entry in the depends attribute
      # for mkPlugin calls.
      pluginScope = lib.makeScope lib.callPackageWith (
        self:
        builtins.listToAttrs (
          map (plugin: {
            name = getPluginName plugin;
            value = plugin // {
              rapturePluginInputs =
                if builtins.isFunction plugin.rapturePluginInputs then
                  plugin.rapturePluginInputs self
                else
                  plugin.rapturePluginInputs;
            };
          }) parsedPlugins
        )
      );

      resolvedPlugins = lib.attrValues (getPluginsFromScope pluginScope);

      sortedPlugins = topoSort resolvedPlugins;

      config = concatPluginContents sortedPlugins;
      configText = lib.concatMapStrings (plugin: plugin.configText) sortedPlugins;
      extraEmacsPackages = concatPluginEmacsInputs sortedPlugins;
      buildInputs = concatPluginBuildInputs sortedPlugins;
      runtimeInputs = concatPluginRuntimeInputs sortedPlugins;
      fontPackages = concatPluginFontPackages sortedPlugins;
      override = concatPluginOverride sortedPlugins;
    in
    {
      inherit
        pluginScope
        parsedPlugins
        resolvedPlugins
        sortedPlugins
        config
        configText
        extraEmacsPackages
        buildInputs
        runtimeInputs
        fontPackages
        override
        ;
    };
in
{
  inherit
    getPluginName
    getPluginDependencies
    parsePlugins
    buildConfig
    mkPlugin
    ;
  concatSortedPluginContents = concatPluginContents;
}
