#!/bin/bash
# Simulate battles without graphics and print a balance report.
# Usage: scripts/simulate.sh [battles per player style] [first seed]
source "$(dirname "$0")/common.sh"
stage_project simulate
run_godot simulate-import --import
run_godot simulate --script res://tools/simulate.gd -- "${1:-300}" "${2:-1}"
grep -E '^(==|   |PROBLEM|SIMULATION)' "$OUT/godot-simulate.log"
