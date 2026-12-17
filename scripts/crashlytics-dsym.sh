#!/bin/sh
# Xcode build phase: uploads dSYMs to Crashlytics (Firebase docs, SwiftPM layout). Runs for Release-* builds that
# carry GoogleService-Info.plist; Debug builds and builds without the plist skip it.
set -eu

case "${CONFIGURATION}" in
  Release-*) ;;
  *) exit 0 ;;
esac

plist="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"
if [ ! -f "$plist" ]; then
  echo "note: no GoogleService-Info.plist in the app, skipping Crashlytics dSYM upload"
  exit 0
fi

"${BUILD_DIR%/Build/*}/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run"
