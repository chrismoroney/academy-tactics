#!/bin/bash
# Export the web build to ~/Library/Caches/academy-tactics/web
source "$(dirname "$0")/common.sh"
stage_project web
rm -rf "$OUT/web"; mkdir -p "$OUT/web"
run_godot web --export-release Web "$OUT/web/index.html"
echo "Web build ready: $OUT/web"
