#!/usr/bin/env bash
set -euo pipefail
arch=${1:?Expected native runner architecture}
dest=${2:?Expected output directory}
[[ "$arch" == arm64 || "$arch" == x64 ]]
test "$(node -p process.arch)" = "$arch"
tools=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
work=$(mktemp -d)
mount="$work/mount"
attached=false
cleanup() {
  if [[ "$attached" == true ]]; then hdiutil detach "$mount" || return 1; fi
  rm -rf "$work"
}
trap cleanup EXIT
cd "$work"
mkdir mount payload expanded
base='https://github.com/oceanlby/pku-learner/releases/download/v1.1.1'
name="pku-learner-1.1.1-mac-$arch"
for file in SHA256SUMS.txt "$name.dmg"; do
  curl --fail --location --retry 3 --silent --show-error "$base/$file" -o "$file"
done
awk -v name="$name.dmg" '$2 == name {print; matches++} END {if (matches != 1) exit 1}' SHA256SUMS.txt > input.sha256
shasum -a 256 -c input.sha256
hdiutil verify "$name.dmg"
hdiutil attach "$name.dmg" -readonly -nobrowse -mountpoint "$mount"
attached=true
app="$work/payload/PKU Learner.app"
ditto "$mount/PKU Learner.app" "$app"
for file in .background .DS_Store .VolumeIcon.icns; do
  if [[ -e "$mount/$file" ]]; then ditto "$mount/$file" "payload/$file"; fi
done
ln -s /Applications payload/Applications
hdiutil detach "$mount"
attached=false
app_hash=652c26e047e84a408afe6faba32660696c0352537238e5ad572c5bc73eec7f3a
check_app_content() {
  printf '%s  %s\n' "$app_hash" "$1/Contents/Resources/app.asar" | shasum -a 256 -c -
}
check_app_content "$app"
node "$tools/sign.cjs" "$app"
hdiutil create -quiet -srcfolder "$work/payload" -volname 'PKU Learner 1.1.1' -fs HFS+ -format UDZO "$dest/$name.dmg"
ditto -c -k --sequesterRsrc --keepParent "$app" "$dest/$name.zip"
hdiutil verify "$dest/$name.dmg"
hdiutil attach "$dest/$name.dmg" -readonly -nobrowse -mountpoint "$mount"
attached=true
ditto -x -k "$dest/$name.zip" "$work/expanded"
for bundle in "$mount/PKU Learner.app" "$work/expanded/PKU Learner.app"; do
  codesign --verify --deep --strict --all-architectures "$bundle"
  check_app_content "$bundle"
  python3 "$tools/verify-native.py" "$bundle"
done
hdiutil detach "$mount"
attached=false
cd "$dest"
shasum -a 256 "$name.dmg" "$name.zip" > checksums.txt
cat checksums.txt
sw_vers
