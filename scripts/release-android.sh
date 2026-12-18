#!/usr/bin/env bash
# Build the production APK, publish it as a GitHub release, and point the
# website's in-app update feed (public/app/android.json) at it.
#
# Usage: scripts/release-android.sh "What changed, one or two sentences."
# Version comes from pubspec.yaml (bump it first). The website download button
# uses releases/latest, so it serves the new APK as soon as the release exists.
set -euo pipefail

NOTES="${1:?Pass release notes as the first argument}"
APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SITE_DIR="${SITE_DIR:-$APP_DIR/../dnbhomeswebsite}"
REPO="DouglasBagambe/dnbhomesfrontend"
API_URL="${HOMES_API_URL:-https://dnbhomesbackend-r8jx.onrender.com/api/v1}"
SITE_URL="${HOMES_WEBSITE_URL:-https://homes.nilebitlabs.com}"

cd "$APP_DIR"
VERSION_LINE="$(grep -E '^version:' pubspec.yaml | awk '{print $2}')"
NAME="${VERSION_LINE%%+*}"
CODE="${VERSION_LINE##*+}"
TAG="v$NAME"

if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
  echo "Release $TAG already exists. Bump the version in pubspec.yaml first." >&2
  exit 1
fi
[ -z "$(git status --porcelain)" ] || { echo "Commit your app changes first." >&2; exit 1; }
[ -z "$(git -C "$SITE_DIR" status --porcelain)" ] || { echo "Website repo has uncommitted changes." >&2; exit 1; }

flutter build apk --release --flavor production --target lib/main.dart \
  --target-platform android-arm,android-arm64 --obfuscate \
  --split-debug-info="build/symbols/$NAME" \
  --dart-define=HOMES_ENV=production \
  --dart-define=HOMES_API_URL="$API_URL" \
  --dart-define=HOMES_WEBSITE_URL="$SITE_URL"

APK="build/app/outputs/flutter-apk/app-production-release.apk"
OUT="build/homes.apk"
cp "$APK" "$OUT"

git push origin HEAD
gh release create "$TAG" "$OUT" --repo "$REPO" --title "Homes $NAME" --notes "$NOTES" --latest

URL="https://github.com/$REPO/releases/download/$TAG/homes.apk"
python3 - "$SITE_DIR/public/app/android.json" "$CODE" "$NAME" "$URL" "$NOTES" <<'PY'
import json, sys
path, code, name, url, notes = sys.argv[1:]
data = json.load(open(path))
data.update(versionCode=int(code), versionName=name, url=url, notes=notes)
open(path, "w").write(json.dumps(data, indent=2) + "\n")
PY

git -C "$SITE_DIR" add public/app/android.json
git -C "$SITE_DIR" commit -m "Point app updates at Homes $NAME"
git -C "$SITE_DIR" push origin HEAD
echo "Released $TAG and updated the website feed."
