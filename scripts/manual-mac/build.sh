#!/usr/bin/env bash
set -euo pipefail
arch=${1:?Expected arm64 or x64}
dest=${2:?Missing candidate directory}
case "$arch" in
  arm64) input_dmg=c45759a2731d4232f2dfe38fd0867245477c60c761eeef14bcc13d286f5abaf1; input_zip=8781a66b2f45b9ff52e5041f13d5435341f5dd01da2ea1e91433f6b65c27fb29 ;;
  x64) input_dmg=cd16fb024e5663502c0bb232c766251119ad90f6e574b2f8d3e5762f3be9d092; input_zip=7e31541d31d914c32360bde80bc98cbf93920fab677987f3df203baba2309d65 ;;
  *) echo "Unexpected architecture: $arch" >&2; exit 1 ;;
esac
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
mkdir "$mount" payload
original="pku-learner-1.1.1-mac-$arch"
candidate="pku-learner-1.1.1-manual-r1-mac-$arch"
base='https://github.com/oceanlby/pku-learner/releases/download/v1.1.1'
for name in SHA256SUMS.txt "$original.dmg" "$original.zip"; do
  curl --fail --retry 3 --silent --show-error --location "$base/$name" --output "$name"
done
printf '%s  %s\n' "$input_dmg" "$original.dmg" "$input_zip" "$original.zip" > inputs.txt
while IFS= read -r line; do grep -Fx "$line" SHA256SUMS.txt; done < inputs.txt
shasum -a 256 -c inputs.txt
hdiutil verify "$original.dmg"
hdiutil attach "$original.dmg" -readonly -nobrowse -mountpoint "$mount"
attached=true
app="$work/payload/PKU Learner.app"
ditto "$mount/PKU Learner.app" "$app"
for resource in .background .DS_Store .VolumeIcon.icns; do
  if [[ -e "$mount/$resource" ]]; then ditto "$mount/$resource" "$work/payload/$resource"; fi
done
ln -s /Applications "$work/payload/Applications"
before=$(shasum -a 256 "$app/Contents/Resources/app.asar" | cut -d' ' -f1)
hdiutil detach "$mount"
attached=false
node "$tools/sign.cjs" "$app"
codesign --verify --deep --strict --all-architectures "$app"
codesign -dv --verbose=3 "$app" 2> signature.txt
grep -F 'Signature=adhoc' signature.txt
hdiutil create -quiet -srcfolder "$work/payload" -volname "PKU Learner 1.1.1" -fs HFS+ -format UDZO "$dest/$candidate.dmg"
hdiutil verify "$dest/$candidate.dmg"
hdiutil attach "$dest/$candidate.dmg" -readonly -nobrowse -mountpoint "$mount"
attached=true
tested="$mount/PKU Learner.app"
codesign --verify --strict --deep --all-architectures "$tested"
test "$(shasum -a 256 "$tested/Contents/Resources/app.asar" | cut -d' ' -f1)" = "$before"
python3 "$tools/verify-native.py" "$tested" > "$dest/nested-code.txt"
cat "$dest/nested-code.txt"
hdiutil detach "$mount"
attached=false
cp inputs.txt "$dest/source-sha256.txt"
cd "$dest"
shasum -a 256 "$candidate.dmg" | tee SHA256SUMS.txt
printf 'Source release: %s\nSource architecture: %s\nPackaged app.asar SHA-256: %s\nContent signing: ad hoc\nApple notarization: none\n' "$base" "$arch" "$before" > provenance.txt
