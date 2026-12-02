#!/usr/bin/env bash
set -euo pipefail
mark() { echo "::notice::GUI QA [$KIND $ARCH] $*"; }
limit() { perl -e 'alarm shift; exec @ARGV' "$@"; }
sw_vers; test "$(uname -m)" = "$CPU"
spctl --status
uid=$(stat -f '%u' /dev/console)
echo "Console user is runner: $([[ "$uid" == "$(id -u)" ]] && echo yes || echo no)"
echo "Aqua bootstrap present: $(launchctl print "gui/$(id -u)" >/dev/null 2>&1 && echo yes || echo no)"
echo "WindowServer running: $(pgrep -x WindowServer >/dev/null && echo yes || echo no)"
if [[ "$uid" != "$(id -u)" ]] || ! launchctl print "gui/$(id -u)" >/dev/null 2>&1 || ! pgrep -x WindowServer >/dev/null; then echo NO_ACTIVE_INTERACTIVE_SESSION; exit 0; fi
mkdir -p "$RUNNER_TEMP/qa-screens" "$RUNNER_TEMP/app-mount" "$RUNNER_TEMP/browser-profile/Default" "$RUNNER_TEMP/browser-downloads"
export QA_SCREENSHOTS="$RUNNER_TEMP/qa-screens" QA_STAGE=before
mark "Compile native UI probe"
limit 210 swiftc .github/qa-finder/gui.swift -o "$RUNNER_TEMP/check-gui" -framework ApplicationServices -framework AppKit
limit 210 swiftc .github/qa-finder/authorize.swift -o "$RUNNER_TEMP/qa-authorize" -framework ApplicationServices -framework AppKit
limit 90 osacompile -o "$RUNNER_TEMP/qa.scpt" .github/qa-finder/controls.applescript
mark 'Provision a new, disposable local test administrator without modifying any existing identity'
python3 - "$RUNNER_TEMP/qa-test-identity.json" <<'PY'
import json,os,secrets,subprocess,sys
u='pkuguiqa'+secrets.token_hex(5)
p=secrets.token_urlsafe(36)
silent={'stdout':subprocess.DEVNULL,'stderr':subprocess.DEVNULL,'timeout':80}
if subprocess.run(['/usr/bin/dscl','.','-read','/Users/'+u],**silent).returncode==0:
    raise SystemExit("Unexpected disposable username collision")
r=subprocess.run(['/usr/bin/sudo','-n','/usr/sbin/sysadminctl','-addUser',u,'-fullName','PKU GUI Test Administrator','-password',p,'-admin'],**silent)
assert r.returncode == 0, "Unable to provision dedicated test identity"
m=subprocess.run(['/usr/sbin/dseditgroup','-o','checkmember','-m',u,'admin'],capture_output=True,timeout=8)
assert m.returncode==0 and m.stdout.lower().startswith(b'yes'), "Dedicated account lacks admin membership"
verify=subprocess.run(['/usr/bin/dscl','.','-authonly',u,p],**silent)
assert verify.returncode==0, "Dedicated administrator cannot authenticate through local directory services"
fd=os.open(sys.argv[1],os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
with os.fdopen(fd,'w') as f: json.dump({'username':u,'password':p},f)
PY
trap 'test ! -f "$RUNNER_TEMP/qa-test-identity.json" || /bin/rm "$RUNNER_TEMP/qa-test-identity.json"' EXIT
echo 'Dedicated local test admin membership and its generated password verified'
gui() {
  mark "Read or press visible GUI: $1 ($QA_STAGE)"
  limit 18 "$RUNNER_TEMP/check-gui" "$1" || echo "Native GUI status=$?"
  if ! "$RUNNER_TEMP/check-gui" capabilities | grep -q 'AX trusted=true'; then
    limit 18 osascript "$RUNNER_TEMP/qa.scpt" "$1" || echo "System Events permission/timeout code=$?"
  fi
}
gui inspect
qread() { xattr -p com.apple.quarantine "$1" 2>/dev/null || true; }
file="pku-learner-1.1.1-mac-$ARCH.dmg"
if [[ "$KIND" == original ]]; then
  url="https://github.com/oceanlby/pku-learner/releases/download/v1.1.1/$file"
  dmg="$RUNNER_TEMP/$file"
else
  dmg=$(find "$RUNNER_TEMP/candidate" -type f -name '*.dmg' -print | head -1)
  test -s "$dmg"; file=$(basename "$dmg")
  mark 'Starting temporary loopback HTTP server for public QA asset'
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
  for attempt in {1..40}; do [[ ! -s "$RUNNER_TEMP/browser-port" ]] || break; sleep 1; done
  if [[ -s "$RUNNER_TEMP/browser-port" ]]; then url="http://127.0.0.1:$(cat "$RUNNER_TEMP/browser-port")/$file"; else url=""; mark "Loopback HTTP startup timeout, retaining exact QA file"; fi
fi
BROWSER_PROFILE="$RUNNER_TEMP/browser-profile/Default/Preferences" BROWSER_DOWNLOADS="$RUNNER_TEMP/browser-downloads" python3 - <<'PY'
import json,os
from pathlib import Path
Path(os.environ['BROWSER_PROFILE']).write_text(json.dumps({'download':{'default_directory':os.environ['BROWSER_DOWNLOADS'],'prompt_for_download':False},'browser':{'has_seen_welcome_page':True}}))
PY
mark "Start normal Chrome in background with a disposable profile"
browser='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
if [[ -n "$url" ]] && [[ -x "$browser" ]] && [[ ! -e "$RUNNER_TEMP/browser-downloads/$file" ]]; then
  "$browser" --user-data-dir="$RUNNER_TEMP/browser-profile" --no-first-run --no-default-browser-check "$url" >/dev/null 2>&1 </dev/null &
  for attempt in {1..26}; do
    if [[ -s "$RUNNER_TEMP/browser-downloads/$file" ]] && [[ -n "$(qread "$RUNNER_TEMP/browser-downloads/$file")" ]]; then break; fi
    sleep 2
  done
fi
if [[ -s "$RUNNER_TEMP/browser-downloads/$file" ]] && [[ -n "$(qread "$RUNNER_TEMP/browser-downloads/$file")" ]]; then
  dmg="$RUNNER_TEMP/browser-downloads/$file"; echo 'DMG downloaded by Chrome: real native browser quarantine'
elif [[ "$KIND" == original ]]; then
  mark 'Browser download unavailable; bounded official release download'
  curl --connect-timeout 6 --max-time 100 --speed-time 12 --speed-limit 4096 -fsSL "$url" -o "$dmg"
else echo 'Browser download unavailable, using the original QA archive'; fi
if [[ -n "${http_pid:-}" ]]; then kill "$http_pid" || true; fi
mark 'Verify expected disk image digest'
echo "$DIGEST  $dmg" | shasum -a 256 -c -
q=$(qread "$dmg")
if [[ -z "$q" ]]; then
  q="0083;$(printf '%x' "$(date +%s)");PKU Learner download QA;$(uuidgen)"
  xattr -w com.apple.quarantine "$q" "$dmg"
  echo 'QA supplied simulated new-download quarantine; user-approval flag is absent'
fi
echo "DMG quarantine flags/agent: $(qread "$dmg" | cut -d';' -f1,3)"
mount_for_image() {
  limit 5 hdiutil info -plist > "$RUNNER_TEMP/attached.plist" || return 0
  IMAGE="$dmg" python3 - "$RUNNER_TEMP/attached.plist" <<'PY'
import os,plistlib,sys
try:
    with open(sys.argv[1],'rb') as f: records=plistlib.load(f)['images']
    for r in records:
        if os.path.realpath(r.get('image-path',''))!=os.path.realpath(os.environ['IMAGE']): continue
        for ent in r.get('system-entities',[]):
            mount=ent.get('mount-point')
            if mount and os.path.isdir(os.path.join(mount,'PKU Learner.app')):
                print(mount); raise SystemExit()
except (FileNotFoundError,plistlib.InvalidFileException,KeyError): pass
PY
}
mark 'Open downloaded DMG through Finder LaunchServices'
limit 10 /usr/bin/open "$dmg" > "$RUNNER_TEMP/open-dmg.txt" 2>&1 &
volume=''
for attempt in {1..9}; do volume=$(mount_for_image); [[ -z "$volume" ]] || break; sleep 2; done
if [[ -n "$volume" ]]; then
  echo 'GUI DMG mount succeeded through LaunchServices'
else
  export QA_STAGE=dmg-open; gui inspect
  mark 'GUI did not mount the image; explicit read-only mount for remaining diagnostics'
  volume="$RUNNER_TEMP/app-mount"
  limit 40 hdiutil attach -readonly -nobrowse -mountpoint "$volume" "$dmg" >/dev/null
fi
source="$volume/PKU Learner.app"; dest='/Applications/PKU Learner.app'
test -d "$source" && test ! -e "$dest"
mark 'Copy mounted PKU Learner into Applications via Finder'
if limit 55 osascript - "$source" <<'APPLE'
on run argv
  with timeout of 50 seconds
    tell application "Finder" to duplicate (POSIX file (item 1 of argv) as alias) to (path to applications folder)
  end timeout
end run
APPLE
then echo 'Finder copied PKU Learner into Applications'
elif [[ ! -e "$dest" ]] && [[ -w /Applications ]]; then
  export QA_STAGE=copy; gui inspect
  mark 'Finder copy unavailable; using native ditto in writable Applications'
  limit 45 ditto "$source" "$dest"
fi
test -d "$dest"
mark 'Wait for Finder complete; verify source and installed file bytes'
identical=false
for attempt in {1..8}; do
  if limit 45 /usr/bin/rsync -rclni "$source/" "$dest/" > "$RUNNER_TEMP/differences" && [[ ! -s "$RUNNER_TEMP/differences" ]]; then identical=true;break;fi
  sleep 3
done
if [[ "$identical" != true ]]; then echo "Finder copy not verified yet";exit 1;fi
echo 'Finder copy content verified against the exact mounted image'
if [[ -z "$(qread "$dest")" ]]; then
  xattr -w com.apple.quarantine "$q" "$dest"
  echo 'Installed app did not inherit quarantine; applied same quarantine as its download'
fi
echo "App pre-open quarantine flags/agent: $(qread "$dest" | cut -d';' -f1,3)"
echo "Installed version $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$dest/Contents/Info.plist")"
identity() { stat -f 'App device/inode: %d:%i' "$dest"; shasum -a 256 "$dest/Contents/MacOS/PKU Learner"; }
policy() { local rc=0; limit 15 spctl --assess --type execute --verbose=4 "$dest" 2>&1 || rc=$?; echo "spctl application assessment exit=$rc"; }
identity; mark 'Gatekeeper assessment before any exception'; policy
mark 'Launch the Applications copy via LaunchServices (Finder opening path)'
limit 12 /usr/bin/open "$dest" > "$RUNNER_TEMP/first-open.txt" 2>&1 &
wait_state() {
  local attempts="$1" delay="$2" scope="$3"
  local n
  for ((n=1;n<=attempts;n++)); do
    gui inspect | tee "$RUNNER_TEMP/ui-state.txt"
    if grep -q 'GUI_STATE ready=true' "$RUNNER_TEMP/ui-state.txt"; then break; fi
    if [[ "$scope" != authenticated ]] && grep -q 'auth=true' "$RUNNER_TEMP/ui-state.txt"; then break; fi
    if [[ "$scope" == launch ]] && grep -q 'blocker=true' "$RUNNER_TEMP/ui-state.txt"; then break;fi
    if [[ "$scope" == settings ]] && grep -q 'exception=true' "$RUNNER_TEMP/ui-state.txt"; then break;fi
    if [[ "$scope" == confirm ]] && grep -q 'confirmation=true' "$RUNNER_TEMP/ui-state.txt"; then break;fi
    sleep "$delay"
  done
}
sleep 4
export QA_STAGE=first-open
wait_state 32 7 launch
if ! grep -qE 'GUI_STATE ready=true|auth=true' "$RUNNER_TEMP/ui-state.txt"; then
  export QA_STAGE=dismiss; gui dismiss
  mark 'Open System Settings > Privacy & Security'
  limit 10 /usr/bin/open 'x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension' >/dev/null 2>&1 &
  sleep 4
  export QA_STAGE=privacy-security; wait_state 6 3 settings
  if ! grep -q 'auth=true' "$RUNNER_TEMP/ui-state.txt"; then
    gui exception | tee "$RUNNER_TEMP/exception-action.txt"
    if grep -q 'role=exception rc=0' "$RUNNER_TEMP/exception-action.txt"; then
      sleep 3
      export QA_STAGE=confirmation; wait_state 30 7 confirm
      if grep -q 'confirmation=true' "$RUNNER_TEMP/ui-state.txt" && ! grep -q 'auth=true' "$RUNNER_TEMP/ui-state.txt"; then
        gui confirm | tee "$RUNNER_TEMP/confirmed.txt"
        if grep -q 'role=confirm rc=0' "$RUNNER_TEMP/confirmed.txt"; then
          sleep 4
          export QA_STAGE=after-confirmation; wait_state 28 6 final
        fi
      fi
    fi
    sleep 5
  fi
fi
export QA_STAGE=final; gui inspect | tee "$RUNNER_TEMP/final.txt"
if grep -q 'auth=true' "$RUNNER_TEMP/final.txt" && grep -q 'role=confirm rc=0' "$RUNNER_TEMP/confirmed.txt"; then
  mark 'Inspect native credential fields without reading any account values'
  limit 10 "$RUNNER_TEMP/qa-authorize" observe
  limit 10 "$RUNNER_TEMP/qa-authorize" choose
  sleep 1
  limit 35 "$RUNNER_TEMP/qa-authorize" keyboard | tee "$RUNNER_TEMP/new-admin-auth.txt"
  if grep -q 'submitted with normal Return' "$RUNNER_TEMP/new-admin-auth.txt"; then
    export QA_STAGE=after-admin
    sleep 5; wait_state 25 5 authenticated
  fi
  gui inspect | tee "$RUNNER_TEMP/final.txt"
fi
if grep -q 'GUI_STATE ready=true' "$RUNNER_TEMP/final.txt"; then
  gui interact
  gui quit
  for attempt in {1..14}; do
    gui inspect | tee "$RUNNER_TEMP/after-quit.txt"
    if grep -q 'targetPresent=false' "$RUNNER_TEMP/after-quit.txt"; then break;fi
    sleep 2
  done
  if grep -q 'targetPresent=false' "$RUNNER_TEMP/after-quit.txt"; then
    mark 'Perform second ordinary Finder/LaunchServices launch from same Applications copy'
    export QA_STAGE=second-open
    limit 12 /usr/bin/open "$dest" > "$RUNNER_TEMP/second-open.txt" 2>&1 &
    sleep 4; wait_state 24 5 launch
    if grep -q 'GUI_STATE ready=true' "$RUNNER_TEMP/ui-state.txt"; then gui interact;echo 'Second ordinary launch has a verified foreground application window';fi
  fi
fi
identity; mark 'Gatekeeper assessment after UI'; policy
echo "App final quarantine flags/agent: $(qread "$dest" | cut -d';' -f1,3)"
if pgrep -x 'PKU Learner' >/dev/null; then echo 'PKU Learner main process is running'; else echo 'No PKU Learner main process'; fi
if [[ -s "$RUNNER_TEMP/first-open.txt" ]]; then awk '/PKU Learner|LSOpen|LaunchServices/ {print substr($0,1,450)}' "$RUNNER_TEMP/first-open.txt"; fi
mark 'End of GUI observations'
