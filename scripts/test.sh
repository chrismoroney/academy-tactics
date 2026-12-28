#!/bin/bash
# Run the automated tests (no graphics needed): the rules, then whole battles
# played through the real screen with taps.
source "$(dirname "$0")/common.sh"
stage_project test
run_godot test-import --import
JOBS=()
( run_godot test-rules --script res://tests/run_tests.gd ) & JOBS+=($!)
for screen in app safari desktop; do
	( run_godot "test-$screen" --script res://tests/play_scene.gd -- "$screen" ) & JOBS+=($!)
done
STATUS=0
for job in "${JOBS[@]}"; do wait "$job" || STATUS=1; done
for name in rules app safari desktop; do
	grep -hE ' passed,|FAIL|Screen test' "$OUT/godot-test-$name.log" || STATUS=1
done
[ $STATUS = 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit $STATUS
