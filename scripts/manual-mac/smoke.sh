#!/usr/bin/env bash
set -euo pipefail
dmg=${1:?Missing completed disk image}
tools=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
mount="$work/mount"
attached=false
pid=
cleanup() {
  if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; fi
  if [[ "$attached" == true ]]; then hdiutil detach "$mount" || return 1; fi
  rm -rf "$work"
}
trap cleanup EXIT
mkdir "$mount"
hdiutil attach "$dmg" -readonly -nobrowse -mountpoint "$mount"
attached=true
app="$work/PKU Learner.app"
ditto "$mount/PKU Learner.app" "$app"
hdiutil detach "$mount"
attached=false
codesign --verify --strict --deep --all-architectures "$app"
runtime="$app/Contents/Resources/teaching-net/runtime"
PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$runtime/site-packages" "$runtime/python/bin/python3" "$tools/runtime.py"
port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')
main=$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "$app/Contents/Info.plist")
"$app/Contents/MacOS/$main" --user-data-dir="$work/profile" --remote-debugging-port="$port" --remote-debugging-address=127.0.0.1 > "$work/launch.log" 2>&1 &
pid=$!
if ! node "$tools/render.cjs" "$port" "$pid"; then tail -c 6000 "$work/launch.log"; exit 1; fi
