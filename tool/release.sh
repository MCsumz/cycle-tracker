#!/bin/sh
# Tests, builds and publishes the version in pubspec.yaml:
#   sh tool/release.sh          everything
#   sh tool/release.sh notes    only shows the release notes
# Before: raise the version in pubspec.yaml (also the number after +) and in
# lib/version.dart, add an entry on top of CHANGELOG.md, commit.
set -eu
cd "$(dirname "$0")/.."
. tool/env.sh
V=$(sed -n 's/^version: \(.*\)+.*/\1/p' pubspec.yaml)
OUT=build/release
REPO=MCsumz/cycle-tracker
mkdir -p "$OUT"

# The app shows what stands between the warning and "Installs over".
grep -q "^## $V " CHANGELOG.md || { echo "CHANGELOG.md has no entry for $V."; exit 1; }
{
  echo '**This is not an effective method of contraception. It is only better than nothing.** About 13 of 100 women get pregnant in the first year of typical use of a comparable calendar method, 7 with the pill, under 1 with an IUD, about 85 without contraception. This app itself has never been studied. If you do not want to get pregnant, use a proven method.'
  echo; echo '**Changed**'
  awk -v v="## $V " 'index($0, "## ") == 1 { on = index($0, v) == 1; next } on' CHANGELOG.md
  echo 'Installs over earlier versions, your entries are kept. The IPA is unsigned and has to be installed with your own Apple ID.'
} > "$OUT/notes.md"
[ "${1:-}" = notes ] && { cat "$OUT/notes.md"; exit 0; }

[ -z "$(git status --porcelain)" ] || { echo "Please commit first."; exit 1; }
[ -f android/key.properties ] || { echo "The signing key is missing."; exit 1; }

flutter analyze
flutter test
flutter test --update-goldens tool/screens_test.dart
# The code holds the time it was made, so this one differs each time.
git checkout -q -- docs/screens/qr.png
git diff --quiet || { echo "The pictures in docs/screens changed. Look at them and commit."; exit 1; }
flutter build apk --release --target-platform android-arm,android-arm64
flutter build ios --release --no-codesign

cp build/app/outputs/flutter-apk/app-release.apk "$OUT/Cycle-Tracker-$V.apk"
rm -rf "$OUT/ipa" "$OUT/Cycle-Tracker-$V.ipa"; mkdir -p "$OUT/ipa/Payload"
cp -R build/ios/iphoneos/Runner.app "$OUT/ipa/Payload/"
(cd "$OUT/ipa" && zip -qry "../Cycle-Tracker-$V.ipa" Payload)
rm -rf "$OUT/ipa"
{
  echo; echo '### Checksums (SHA-256)'; echo '```'
  (cd "$OUT" && shasum -a 256 "Cycle-Tracker-$V.apk" "Cycle-Tracker-$V.ipa")
  echo '```'
} >> "$OUT/notes.md"

git push origin main
gh release create "v$V" -R $REPO --target main --title "Cycle Tracker $V" --notes-file "$OUT/notes.md" \
  "$OUT/Cycle-Tracker-$V.apk" "$OUT/Cycle-Tracker-$V.ipa"

# Only the newest three stay, on GitHub and here. The tags do too.
gh release list -R $REPO --limit 50 --json tagName --jq '.[3:][].tagName' |
  while read -r old; do
    gh release delete "$old" -R $REPO --yes
    rm -f "$OUT/Cycle-Tracker-${old#v}.apk" "$OUT/Cycle-Tracker-${old#v}.ipa"
  done
# From there the Mac puts it onto the iPhone within minutes, if it is set up so.
PHONE="$HOME/iPhone Apps/Cycle Tracker"
[ ! -d "$PHONE" ] || cp "$OUT/Cycle-Tracker-$V.ipa" "$PHONE/"
echo "$V is out."
