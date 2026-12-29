#!/bin/sh
# Bilder für das README nach docs/readme: sh tool/readme_screens.sh
# Baut in einer Kopie ein Mac-Programm, das Projekt selbst bleibt unverändert.
set -e
cd "$(dirname "$0")/.."
. tool/env.sh
root=$PWD
# Mit SCREENS_WORK=Ordner bleibt die Kopie liegen, dann geht es beim nächsten
# Mal schneller.
if [ -n "$SCREENS_WORK" ]; then
  work=$SCREENS_WORK
else
  work=$(mktemp -d "${TMPDIR:-/tmp}/readme-screens.XXXXXX")
  trap 'rm -rf "$work"' EXIT
fi
app=$work/cycle_tracker
mkdir -p "$app"
cp -R lib assets shaders tool pubspec.yaml pubspec.lock l10n.yaml CHANGELOG.md analysis_options.yaml "$app/"
cd "$app"
flutter create --platforms=macos --project-name cycle_tracker . > /dev/null
sed -i '' 's/MACOSX_DEPLOYMENT_TARGET = 10\.[0-9]*;/MACOSX_DEPLOYMENT_TARGET = 13.0;/' macos/Runner.xcodeproj/project.pbxproj
flutter pub get > /dev/null
[ -f macos/Podfile ] || cp "$(dirname "$(dirname "$(which flutter)")")/packages/flutter_tools/templates/cocoapods/Podfile-macos" macos/Podfile
sed -i '' -e "s/platform :osx, '[0-9.]*'/platform :osx, '13.0'/" \
  -e "/MACOSX_DEPLOYMENT_TARGET/d" -e "s/^\( *\)flutter_additional_macos_build_settings(target)/&\\
\1target.build_configurations.each { |c| c.build_settings['MACOSX_DEPLOYMENT_TARGET'] = '13.0' }/" macos/Podfile
/usr/libexec/PlistBuddy -c 'Add :FLTEnableImpeller bool true' macos/Runner/Info.plist 2> /dev/null || true
/usr/libexec/PlistBuddy -c 'Set :com.apple.security.app-sandbox false' macos/Runner/DebugProfile.entitlements
# Fenster so groß wie ein Handy, auch wenn der Bildschirm niedriger ist.
cat > macos/Runner/MainFlutterWindow.swift <<'S'
import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let controller = FlutterViewController()
    contentViewController = controller
    styleMask = [.borderless]
    setContentSize(NSSize(width: 390, height: 844))
    RegisterGeneratedPlugins(registry: controller)
    super.awakeFromNib()
  }

  override func constrainFrameRect(_ frame: NSRect, to screen: NSScreen?) -> NSRect { frame }
}
S
# Die Bilder haben 2 Bildpunkte je Punkt, egal welcher Bildschirm dranhängt.
sed -i '' 's/View\.of(context)\.devicePixelRatio/MediaQuery.devicePixelRatioOf(context)/' lib/widgets/liquid_glass.dart
flutter build macos --debug -t tool/readme_screens.dart > "$work/build.log" 2>&1 || { grep -iE 'error' "$work/build.log" | head -20; exit 1; }
mkdir -p "$root/docs/readme"
SCREENS_FLUTTER=$(dirname "$(dirname "$(which flutter)")") SCREENS_OUT=$root/docs/readme build/macos/Build/Products/Debug/cycle_tracker.app/Contents/MacOS/cycle_tracker 2>&1 | grep -E 'BILD|FEHLER|Exception|rror'
