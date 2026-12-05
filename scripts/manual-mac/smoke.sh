#!/usr/bin/env bash
set -euo pipefail
dmg=${1:?Expected release disk image}
tools=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
mount="$work/mount"
app='/Applications/PKU Learner.app'
attached=false
pid=
cleanup() {
  if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; fi
  if [[ "$attached" == true ]]; then hdiutil detach "$mount" || return 1; fi
  rm -rf "$work"
}
trap cleanup EXIT
test ! -e "$app"
mkdir "$mount"
hdiutil attach "$dmg" -readonly -nobrowse -mountpoint "$mount"
attached=true
ditto "$mount/PKU Learner.app" "$app"
hdiutil detach "$mount"
attached=false
runtime="$app/Contents/Resources/teaching-net/runtime"
PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$runtime/site-packages" "$runtime/python/bin/python3" "$tools/runtime.py"
for launch in 1 2; do
  port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')
  open -n -a "$app" --args "--user-data-dir=$work/profile" "--remote-debugging-port=$port" --remote-debugging-address=127.0.0.1
  for unused in {1..30}; do
    pid=$(pgrep -f '^/Applications/PKU Learner[.]app/Contents/MacOS/PKU Learner( |$)' | head -1 || true)
    if [[ -n "$pid" ]]; then break; fi
    sleep 1
  done
  test -n "$pid"
  node "$tools/render.cjs" "$port" "$pid"
  kill -TERM "$pid"
  for unused in {1..30}; do
    if ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep 1
  done
  if kill -0 "$pid" 2>/dev/null; then echo "App did not exit after launch $launch" >&2; exit 1; fi
  pid=
  echo "Completed LaunchServices open, visible application page and exit ($launch/2)."
done
sw_vers
