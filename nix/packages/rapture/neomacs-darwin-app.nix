{ runCommand, lib }:
{
  name,
  executable,
  icon,
  identifier,
  arguments ? [ ],
}:
runCommand "rapture-${identifier}-app" { } ''
  app="$out/Applications/${name}.app/Contents"
  mkdir -p "$app/MacOS" "$app/Resources"
  cp ${icon} "$app/Resources/neomacs.icns"
  cat > "$app/Info.plist" <<'PLIST'
  <?xml version="1.0" encoding="UTF-8"?>
  <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
  <plist version="1.0"><dict>
    <key>CFBundleExecutable</key><string>launcher</string>
    <key>CFBundleIconFile</key><string>neomacs.icns</string>
    <key>CFBundleIdentifier</key><string>org.rapture.${identifier}</string>
    <key>CFBundleName</key><string>${name}</string>
    <key>CFBundlePackageType</key><string>APPL</string>
  </dict></plist>
  PLIST
  cat > "$app/MacOS/launcher" <<'SCRIPT'
  #!/bin/sh
  exec ${lib.escapeShellArg executable} ${lib.escapeShellArgs arguments} "$@"
  SCRIPT
  chmod +x "$app/MacOS/launcher"
''
