#!/bin/zsh
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
APP="${1:-$SRC/dist/Crosshair Pr+.app}"
SDK="$(xcrun --sdk macosx --show-sdk-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O -swift-version 5 -target arm64-apple-macos13.0 -sdk "$SDK" \
  "$SRC/Sources/Brand.swift" \
  "$SRC/Sources/Models.swift" \
  "$SRC/Sources/Presets.swift" \
  "$SRC/Sources/CrosshairView.swift" \
  "$SRC/Sources/Overlay.swift" \
  "$SRC/Sources/FortniteApp.swift" \
  "$SRC/Sources/System.swift" \
  "$SRC/Sources/Tuning.swift" \
  "$SRC/Sources/AutoLaunch.swift" \
  "$SRC/Sources/Sniper.swift" \
  "$SRC/Sources/GameState.swift" \
  "$SRC/Sources/ContainerLocator.swift" \
  "$SRC/Sources/Hotkeys.swift" \
  "$SRC/Sources/Builder.swift" \
  "$SRC/Sources/App.swift" \
  "$SRC/Sources/main.swift" \
  -o "$APP/Contents/MacOS/CrosshairPrPlus" \
  -framework AppKit -framework QuartzCore -framework CoreGraphics \
  -framework ApplicationServices -framework Carbon

cp "$SRC/Info.plist" "$APP/Contents/Info.plist"
if [ -f "$SRC/Resources/AppIcon.icns" ]; then
  cp "$SRC/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
echo "Built $APP"
