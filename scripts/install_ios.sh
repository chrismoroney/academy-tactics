#!/bin/bash
# Export, compile, sign and install the app on the iPhone plugged into this Mac.
# Also run this when free signing expires (every 7 days).
source "$(dirname "$0")/common.sh"
"$ROOT/scripts/build_ios.sh"
echo "Compiling and signing..."
if ! xcodebuild -project "$OUT/ios/AcademyTactics.xcodeproj" -scheme AcademyTactics \
	-configuration Debug -destination 'generic/platform=iOS' \
	-derivedDataPath "$OUT/xcode" -allowProvisioningUpdates build >"$OUT/xcodebuild.log" 2>&1; then
	grep -E 'error:' "$OUT/xcodebuild.log" | sort -u >&2
	echo "Xcode build failed (log: $OUT/xcodebuild.log)" >&2; exit 1
fi
xcrun devicectl list devices --json-output "$OUT/devices.json" >/dev/null
DEVICE="$(python3 - "$OUT/devices.json" <<'P'
import json, sys
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    h = d.get("hardwareProperties", {})
    if h.get("reality") == "physical" and "iPhone" in h.get("marketingName", ""):
        print(d["identifier"]); break
P
)"
[ -n "$DEVICE" ] || { echo "No iPhone found. Plug it in, unlock it and tap Trust." >&2; exit 1; }
xcrun devicectl device install app --device "$DEVICE" \
	"$OUT/xcode/Build/Products/Debug-iphoneos/AcademyTactics.app" >"$OUT/install.log" 2>&1 \
	|| { cat "$OUT/install.log" >&2; exit 1; }
echo "Installed. Open Academy Tactics on the iPhone."
