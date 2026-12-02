{
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  emacs,
  lib,
}:
stdenvNoCC.mkDerivation {
  pname = "neomacs";
  version = "0.0.21";
  src = fetchurl {
    url = "https://github.com/eval-exec/neomacs/releases/download/v0.0.21/neomacs-0.0.21-aarch64-apple-darwin.tar.gz";
    sha256 = "2f7cdee79f5c058f0d22d8892ba1258b7df1bbabca70c654c6ecde90caf234d7";
  };
  nativeBuildInputs = [ makeWrapper ];
  dontBuild = true;
  dontStrip = true;
  dontPatchShebangs = true;
  __impureHostDeps = [ "/usr/bin/codesign" ];
  setupHook = emacs.setupHook;
  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications $out/bin $out/share/emacs/site-lisp
    cp -R neomacs.app $out/Applications/
    app="$out/Applications/neomacs.app"
    # NAR does not preserve extended-attribute signatures on data files.
    # Seal the dump as a resource instead of nested executable code.
    find "$app" -name '._*' -delete
    mv "$app/Contents/MacOS/libexec/neomacs.pdump" "$app/Contents/Resources/neomacs.pdump"
    ln -s ../../Resources/neomacs.pdump "$app/Contents/MacOS/libexec/neomacs.pdump"
    /usr/bin/codesign --force --sign - --preserve-metadata=entitlements "$app"
    /usr/bin/codesign --verify --deep --strict "$app"
    ln -s "$app/Contents/Resources/neomacs" $out/share/neomacs
    makeWrapper "$app/Contents/MacOS/neomacs" $out/bin/neomacs \
      --set NEOMACS_RUNTIME_ROOT $out/share/neomacs
    ln -s neomacs $out/bin/emacs
    ln -s "$app/Contents/MacOS/neomacsclient" $out/bin/neomacsclient
    ln -s neomacsclient $out/bin/emacsclient
    touch $out/share/emacs/site-lisp/{site-start,subdirs}.el
    runHook postInstall
  '';
  passthru = {
    gnuEmacsVersion = "31.1";
    withNativeCompilation = false;
    withTreeSitter = true;
  };
  meta = {
    description = "GPU-rendered Emacs-compatible editor";
    homepage = "https://github.com/eval-exec/neomacs";
    license = lib.licenses.gpl3Plus;
    platforms = [ "aarch64-darwin" ];
    mainProgram = "neomacs";
  };
}
