#!/bin/bash
# The one-line download on a macOS runner, as a person runs it in a terminal: get-window.sh ARCHIVE
# ARCHIVE is a macOS release archive with reims-ctl-gui, served here as GitHub serves a nightly's.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd -P)
W=$RUNNER_TEMP/get OUT=$RUNNER_TEMP/pictures BAD=0
mkdir -p "$W/releases/download" "$OUT"
ok() { echo "ok $*"; }
bad() { echo "FAIL $*"; BAD=1; }
judge() { local what=$1; shift; if "$@"; then ok "$what"; else bad "$what"; fi; }
within() { local until=$((SECONDS + $1)); shift; until "$@"; do [ $SECONDS -lt $until ] || return 1; sleep 0.5; done; }
gui() { pgrep -f '[b]in/reims-ctl-gui$' | head -1; }
window() { [ -n "$(gui)" ] && "$W/input" window "$(gui)" > /dev/null; }
gone() { [ -z "$(gui)" ]; }
shot() { local id; read -r id _ < <("$W/input" window "$(gui)") && screencapture -x -o -l "$id" "$OUT/$1.png"; }

name=$(basename "$1" .tar.gz)
version=${name#reims-vgpu-}
version=${version%-macos-arm64}
tag=nightly-$version
echo "the archive is $name"
mkdir "$W/releases/download/$tag"
cp "$1" "$W/releases/download/$tag/"
(cd "$W/releases/download/$tag" && shasum -a 256 "$name.tar.gz" > SHA256SUMS)
echo "<link href=\"https://github.com/steelbrain/reims-vgpu/releases/tag/$tag\"/>" > "$W/releases.atom"
cp scripts/get.sh "$W/"
python3 -m http.server --bind 127.0.0.1 --directory "$W" 8123 > "$W/server.log" 2>&1 &
server=$!
swiftc -O -o "$W/input" "$here/input.swift" || exit 1
within 20 curl -fsS -o /dev/null http://127.0.0.1:8123/get.sh || exit 1

# ---- the line, and what it leaves
curl -fsSL http://127.0.0.1:8123/get.sh |
  REIMS_CTL_RELEASES=http://127.0.0.1:8123/releases sh -s -- --channel nightly
judge "the line ends well" test "${PIPESTATUS[1]}" = 0
judge "its window opens" within 60 window
sleep 6
judge "a picture of it" shot opened-by-the-line
screencapture -x "$OUT/screen.png"
if xattr -r "$HOME/reims-ctl" "$HOME/Applications/reims-ctl.app" 2> /dev/null | grep quarantine; then bad "a file is marked as downloaded"; else ok "no file is marked as downloaded"; fi
judge "reims-ctl runs" "$HOME/reims-ctl/bin/reims-ctl" --version
judge "the app is in Applications" test -d "$HOME/Applications/reims-ctl.app"

# ---- closed, and opened by the app as from the Dock
kill "$(gui)"
judge "it closes" within 20 gone
judge "macOS opens the app" open "$HOME/Applications/reims-ctl.app"
judge "its window opens by the app" within 60 window
sleep 6
judge "a picture of it" shot opened-by-the-app
kill "$(gui)" "$server"
exit $BAD
