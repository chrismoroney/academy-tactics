#!/bin/bash
# Run the automated tests (no graphics needed).
source "$(dirname "$0")/common.sh"
stage_project test
run_godot test-import --import
run_godot test --script res://tests/run_tests.gd
grep -E 'passed|FAIL' "$OUT/godot-test.log"
