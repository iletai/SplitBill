#!/usr/bin/env bash
# Build, install and launch on the owner's iPhone: scripts/run-device.sh [dev|staging|prod]
# Device = first paired physical iPhone whose name starts with $DEVICE (default "Tài"). Debug config, automatic signing.
set -euo pipefail
cd "$(dirname "$0")/.."
ENV_NAME=${1:-dev}
DEVICE=${DEVICE:-Tài}
case $ENV_NAME in
  dev) SCHEME=SplitBill-Dev; CONFIG=Debug-Dev; BUNDLE=com.iletai.splitbill.dev ;;
  staging) SCHEME=SplitBill-Staging; CONFIG=Debug-Staging; BUNDLE=com.iletai.splitbill.staging ;;
  prod) SCHEME=SplitBill; CONFIG=Debug-Prod; BUNDLE=com.iletai.splitbill ;;
  *) echo "usage: $0 [dev|staging|prod]" >&2; exit 2 ;;
esac
json=$(mktemp); trap 'rm -f "$json"' EXIT
xcrun devicectl list devices --json-output "$json" >/dev/null
UDID=$(python3 - "$json" "$DEVICE" <<'PY'
import json, sys, unicodedata
norm = lambda s: unicodedata.normalize("NFC", s or "")
want = norm(sys.argv[2])
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    name = norm(d.get("deviceProperties", {}).get("name"))
    if name.startswith(want) and d.get("hardwareProperties", {}).get("reality") == "physical":
        print(d["hardwareProperties"]["udid"]); break
PY
)
[[ -n $UDID ]] || { echo "No paired device whose name starts with '$DEVICE' (set DEVICE=...)" >&2; exit 1; }
command -v xcodegen >/dev/null && xcodegen generate --quiet
DERIVED=.build/device
xcodebuild -project SplitBill.xcodeproj -scheme "$SCHEME" -configuration "$CONFIG" \
  -destination "id=$UDID" -derivedDataPath "$DERIVED" -allowProvisioningUpdates build -quiet
APP=$(ls -d "$DERIVED/Build/Products/$CONFIG-iphoneos/"*.app | head -1)
xcrun devicectl device install app --device "$UDID" "$APP" >/dev/null
xcrun devicectl device process launch --device "$UDID" "$BUNDLE" >/dev/null
echo "Launched $BUNDLE on $DEVICE ($UDID)"
