#!/bin/bash
# Upload the last web build to its unlisted Vercel address.
# Needs local.env to contain: VERCEL_PROJECT=<name>, VERCEL_ORG_ID=team_...
# and VERCEL_PROJECT_ID=prj_... (the IDs avoid an interactive "link" step)
# The address is kept out of this public repo on purpose.
source "$(dirname "$0")/common.sh"
[ -f "$ROOT/local.env" ] && source "$ROOT/local.env"
: "${VERCEL_PROJECT:?Set VERCEL_PROJECT in local.env}" "${VERCEL_ORG_ID:?Set in local.env}" "${VERCEL_PROJECT_ID:?Set in local.env}"
export VERCEL_ORG_ID VERCEL_PROJECT_ID
[ -f "$OUT/web/index.html" ] || { echo "Run scripts/build_web.sh first" >&2; exit 1; }
mkdir -p "$OUT/deploy"
rsync -a --delete --exclude .vercel "$OUT/web/" "$OUT/deploy/"
# Keep it out of search engines, and always check for a newer build.
cat > "$OUT/deploy/vercel.json" <<'J'
{"headers": [{"source": "/(.*)", "headers": [
  {"key": "X-Robots-Tag", "value": "noindex, nofollow"},
  {"key": "Cache-Control", "value": "public, max-age=0, must-revalidate"}]}]}
J
cd "$OUT/deploy"
vercel deploy --prod --yes
echo "Live at https://$VERCEL_PROJECT.vercel.app"
