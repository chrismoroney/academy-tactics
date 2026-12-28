# Shared by the build scripts; not run directly.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-/nowhere}")/.." && pwd)"
# Never copy anything but this project, e.g. if loaded from another shell.
if [ -z "${BASH_VERSION:-}" ] || [ ! -f "$ROOT/project.godot" ]; then
	echo "Run the scripts in scripts/ directly; do not load common.sh yourself." >&2
	exit 1
fi
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
OUT="$HOME/Library/Caches/academy-tactics"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

# Export from a private copy, so builds can run side by side and generated
# settings never touch the repo. Usage: stage_project web
stage_project() {
	STAGE="$OUT/stage-$1"
	mkdir -p "$STAGE"
	rm -rf "$STAGE/.godot" # start clean: an old cache can hold outdated file IDs
	rsync -a --delete --exclude .git --exclude .godot --exclude local.env "$ROOT/" "$STAGE/"
}

# Godot can print errors yet exit 0, so check the log as well.
run_godot() {
	local log="$OUT/godot-$1.log"; shift
	# Every export uses the same temporary file, so exports must take turns.
	local lock=()
	[[ "$1" == --export* ]] && lock=(lockf -k "$OUT/export.lock")
	if ! "${lock[@]+"${lock[@]}"}" "$GODOT" --headless --path "$STAGE" "$@" >"$log" 2>&1 || grep -qE '^(SCRIPT )?ERROR:' "$log"; then
		cat "$log"; echo "Godot reported a problem (log: $log)" >&2; exit 1
	fi
}
