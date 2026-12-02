{
  lib,
  emacs,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  ncurses,
  gst_all_1,
  glib,
  zlib,
  fontconfig,
  dbus,
  libGL,
  vulkan-loader,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
}:
stdenv.mkDerivation {
  pname = "neomacs";
  version = "0.0.21";
  src = fetchurl {
    url = "https://github.com/eval-exec/neomacs/releases/download/v0.0.21/neomacs-0.0.21-x86_64-unknown-linux-gnu.tar.gz";
    hash = "sha256-fHKrvWZkDc8WhqeASSBCF7yGKkOenEA6jddpseq9Ynw=";
  };
  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];
  buildInputs = [
    ncurses
    stdenv.cc.cc.lib
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    glib
    zlib
    fontconfig
    dbus
  ];
  runtimeDependencies = map lib.getLib [
    libGL
    vulkan-loader
    wayland
    libxkbcommon
    libx11
    libxcursor
    libxi
    libxrandr
  ];
  dontBuild = true;
  dontStrip = true;
  setupHook = emacs.setupHook;
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r bin share $out/
    mkdir -p $out/share/emacs/site-lisp
    touch $out/share/emacs/site-lisp/{site-start,subdirs}.el
    ln -s neomacs $out/bin/emacs
    ln -s neomacsclient $out/bin/emacsclient
    runHook postInstall
  '';
  postFixup = ''
    wrapProgram $out/bin/neomacs \
      --set NEOMACS_RUNTIME_ROOT $out/share/neomacs
  '';
  passthru = {
    gnuEmacsVersion = "31.1";
    # Use portable bytecode; the release lacks GNU native-build metadata.
    withNativeCompilation = false;
    withTreeSitter = true;
  };
  meta = {
    description = "GPU-rendered Emacs-compatible editor";
    homepage = "https://github.com/eval-exec/neomacs";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "neomacs";
  };
}
