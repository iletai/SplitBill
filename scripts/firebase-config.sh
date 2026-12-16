#!/bin/sh
# Xcode build phase: copies the owner-provided Firebase config for this environment into the app bundle.
# Config/Firebase/GoogleService-Info-<dev|staging|prod>.plist is gitignored; without it the app builds and
# AnalyticsService stays a no-op (docs/product/GATES.md G11).
set -eu

src="${SRCROOT}/Config/Firebase/GoogleService-Info-${APP_ENV}.plist"
dest="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"

if [ -f "$src" ]; then
  cp "$src" "$dest"
else
  rm -f "$dest"
  echo "note: $src not found, Firebase disabled for this build"
fi
