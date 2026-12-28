#!/bin/bash
# Export an Xcode project to ~/Library/Caches/academy-tactics/ios
# Needs local.env in the repo folder containing: APPLE_TEAM_ID=XXXXXXXXXX
source "$(dirname "$0")/common.sh"
[ -f "$ROOT/local.env" ] && source "$ROOT/local.env"
if [[ ! "${APPLE_TEAM_ID:-}" =~ ^[A-Z0-9]{10}$ ]]; then
	echo "Put your 10-character Team ID in $ROOT/local.env as APPLE_TEAM_ID=XXXXXXXXXX" >&2; exit 1
fi
stage_project ios
sed -i '' "s/TEAM_ID_SET_BY_BUILD_SCRIPT/$APPLE_TEAM_ID/" "$STAGE/export_presets.cfg"
rm -rf "$OUT/ios"; mkdir -p "$OUT/ios"
run_godot ios --export-debug iOS "$OUT/ios/AcademyTactics.xcodeproj"
echo "Xcode project ready: $OUT/ios/AcademyTactics.xcodeproj"
