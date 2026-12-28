#!/bin/bash
# Test the web build on this computer at http://localhost:8060
source "$(dirname "$0")/common.sh"
exec python3 -m http.server 8060 --bind 127.0.0.1 --directory "$OUT/web"
