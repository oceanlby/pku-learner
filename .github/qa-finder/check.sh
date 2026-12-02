#!/usr/bin/env bash
set -euo pipefail
sw_vers
test "$(uname -m)" = "$CPU"
spctl --status
console_uid=$(stat -f '%u' /dev/console)
echo "Console user is runner: $(if [[ "$console_uid" == "$(id -u)" ]]; then echo yes; else echo no; fi)"
echo "Aqua bootstrap present: $(if launchctl print "gui/$(id -u)" >/dev/null 2>&1; then echo yes; else echo no; fi)"
echo "WindowServer running: $(if pgrep -x WindowServer >/dev/null; then echo yes; else echo no; fi)"
if [[ "$console_uid" != "$(id -u)" ]] || ! launchctl print "gui/$(id -u)" >/dev/null 2>&1 || ! pgrep -x WindowServer >/dev/null; then
  echo 'NO_ACTIVE_INTERACTIVE_SESSION'; exit 0
fi
mkdir -p "$RUNNER_TEMP/qa-screens" "$RUNNER_TEMP/qa-dmg"
export QA_SCREENSHOTS="$RUNNER_TEMP/qa-screens"
swiftc .github/qa-finder/gui.swift -o "$RUNNER_TEMP/check-gui" -framework ApplicationServices -framework AppKit
osacompile -o "$RUNNER_TEMP/qa.scpt" .github/qa-finder/controls.applescript
gui() {
  local action="$1"
  perl -e 'alarm shift; exec @ARGV' 24 "$RUNNER_TEMP/check-gui" "$action" || echo "Native GUI inspection timeout/status=$?"
  if [[ "$action" == inspect ]]; then
    perl -e 'alarm shift; exec @ARGV' 30 /usr/bin/osascript "$RUNNER_TEMP/qa.scpt" "$action" || echo "System Events permission/timeout code=$?"
  elif ! "$RUNNER_TEMP/check-gui" capabilities | grep -q 'AX trusted=true'; then
    perl -e 'alarm shift; exec @ARGV' 30 /usr/bin/osascript "$RUNNER_TEMP/qa.scpt" "$action" || echo "System Events permission/timeout code=$?"
  fi
}
export QA_STAGE=before
"$RUNNER_TEMP/check-gui" inspect
file="pku-learner-1.1.1-mac-$ARCH.dmg"
if [[ "$KIND" == original ]]; then
  public_url="https://github.com/oceanlby/pku-learner/releases/download/v1.1.1/$file"
  chrome_copy="$HOME/Downloads/$file"
  if [[ -d '/Applications/Google Chrome.app' ]] && [[ ! -e "$chrome_copy" ]]; then
    /usr/bin/open -na '/Applications/Google Chrome.app' --args --no-first-run --no-default-browser-check "$public_url" || true
    for attempt in {1..28}; do
      if [[ -s "$chrome_copy" ]] && xattr -p com.apple.quarantine "$chrome_copy" >/dev/null 2>&1; then break; fi
      sleep 2
    done
  fi
  if [[ -s "$chrome_copy" ]] && xattr -p com.apple.quarantine "$chrome_copy" >/dev/null 2>&1; then
    dmg="$chrome_copy"; echo "Downloaded via Chrome, native browser quarantine present"
  else
    dmg="$RUNNER_TEMP/$file"; curl --retry 2 -fsSL "$public_url" -o "$dmg"
    echo "Chrome download unavailable, testing explicitly applied download quarantine"
  fi
else
  dmg=$(find "$RUNNER_TEMP/candidate" -name '*.dmg' -type f -print | head -1)
  test -s "$dmg"
  echo "Candidate received from previously verified public QA archive"
  if [[ -d '/Applications/Google Chrome.app' ]]; then
    CANDIDATE_PATH="$dmg" PORT_FILE="$RUNNER_TEMP/browser-port" python3 -u - <<'PY' &
import os
from pathlib import Path
from http.server import BaseHTTPRequestHandler, HTTPServer
from shutil import copyfileobj
file=Path(os.environ['CANDIDATE_PATH'])
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path!='/'+file.name:
            self.send_error(404); return
        self.send_response(200)
        self.send_header('Content-Type','application/x-apple-diskimage')
        self.send_header('Content-Disposition','attachment; filename="'+file.name+'"')
        self.send_header('Content-Length',str(file.stat().st_size))
        self.end_headers()
        with file.open('rb') as src: copyfileobj(src,self.wfile)
    def log_message(self,*args): pass
server=HTTPServer(('127.0.0.1',0),Handler)
Path(os.environ['PORT_FILE']).write_text(str(server.server_port))
server.serve_forever()
PY
    http_pid=$!
    for attempt in {1..10}; do [[ ! -s "$RUNNER_TEMP/browser-port" ]] || break; sleep 1; done
    actual_file=$(basename "$dmg")
    /usr/bin/open -na '/Applications/Google Chrome.app' --args --no-first-run --no-default-browser-check "http://127.0.0.1:$(cat "$RUNNER_TEMP/browser-port")/$actual_file" || true
    local_copy="$HOME/Downloads/$actual_file"
    for attempt in {1..22}; do
      if [[ -s "$local_copy" ]] && xattr -p com.apple.quarantine "$local_copy" >/dev/null 2>&1; then break; fi
      sleep 2
    done
    kill "$http_pid" || true
    if [[ -s "$local_copy" ]] && xattr -p com.apple.quarantine "$local_copy" >/dev/null 2>&1; then
      dmg="$local_copy"; echo "Candidate downloaded through Chrome from loopback; native browser quarantine present"
    else
      echo "Native browser quarantine unavailable for candidate"
    fi
  fi
fi
echo "$DIGEST  $dmg" | shasum -a 256 -c -
read_q() { xattr -p com.apple.quarantine "$1" 2>/dev/null || true; }
q=$(read_q "$dmg")
if [[ -z "$q" ]]; then
  q="0083;$(printf '%x' "$(date +%s)");PKU Learner browser-download QA;$(uuidgen)"
  xattr -w com.apple.quarantine "$q" "$dmg"
  echo 'Applied fresh first-open quarantine to test download; no user approval flag'
fi
echo "DMG quarantine flags and agent: $(read_q "$dmg" | cut -d';' -f1,3)"
hdiutil attach -readonly -nobrowse -mountpoint "$RUNNER_TEMP/qa-dmg" "$dmg" >/dev/null
trap 'hdiutil detach "$RUNNER_TEMP/qa-dmg" >/dev/null' EXIT
source="$RUNNER_TEMP/qa-dmg/PKU Learner.app"
dest='/Applications/PKU Learner.app'
test -d "$source" && test ! -e "$dest"
duplicate_src="$source"
if perl -e 'alarm shift; exec @ARGV' 42 /usr/bin/osascript - "$duplicate_src" <<'APPLE'
on run argv
  with timeout of 35 seconds
    tell application "Finder" to duplicate (POSIX file (item 1 of argv) as alias) to (path to applications folder)
  end timeout
end run
APPLE
then echo "Finder copied the mounted app into Applications"
elif [[ ! -e "$dest" ]]; then
  ditto "$source" "$dest"; echo 'Native ditto copy (no Finder Apple Events access)'
fi
test -d "$dest"
if [[ -z "$(read_q "$dest")" ]]; then
  xattr -w com.apple.quarantine "$q" "$dest"
  echo "Copied original download quarantine to installed app; no approval marker added"
fi
echo "App pre-open quarantine flags and agent: $(read_q "$dest" | cut -d';' -f1,3)"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$dest/Contents/Info.plist")
id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/Contents/Info.plist")
echo "Installed version $version, ID $id"
identity() { stat -f 'App device/inode: %d:%i' "$dest"; shasum -a 256 "$dest/Contents/MacOS/PKU Learner"; }
policy() { local result=0; spctl --assess --type execute --verbose=4 "$dest" 2>&1 || result=$?; echo "spctl application assessment exit=$result"; }
identity
policy
echo 'Requester opens the Applications copy with LaunchServices, same entry point as Finder.'
/usr/bin/open "$dest" > "$RUNNER_TEMP/ls-first.txt" 2>&1 &
sleep 6
export QA_STAGE=first-open
gui inspect
if ! pgrep -x 'PKU Learner' >/dev/null; then
  export QA_STAGE=dismiss
  gui dismiss
  /usr/bin/open 'x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension'
  sleep 5
  export QA_STAGE=privacy-security
  gui inspect
  gui exception
  sleep 3
  export QA_STAGE=confirmation
  gui inspect
  gui confirm
  sleep 6
else
  echo 'Target process appeared on first attempt; no exception requested.'
fi
export QA_STAGE=final
gui inspect
echo "Same installed app after UI actions:"
identity
policy
echo "App final quarantine flags and agent: $(read_q "$dest" | cut -d';' -f1,3)"
if pgrep -x 'PKU Learner' >/dev/null; then
  echo 'PKU Learner main process is running'
else
  echo 'No PKU Learner main process'
fi
if [[ -s "$RUNNER_TEMP/ls-first.txt" ]]; then
  awk '/PKU Learner|LSOpen|LaunchServices/ {print substr($0,1,500)}' "$RUNNER_TEMP/ls-first.txt"
fi
