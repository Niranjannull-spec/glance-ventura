#!/bin/sh
# Build Glance for macOS 13 (Intel) with the Command Line Tools.
# Usage: ./build-ventura.sh path/to/Glance.dmg   (official Glance 1.3 release)
set -eu
[ $# -eq 1 ] && [ -f "$1" ] || { echo "usage: $0 path/to/Glance.dmg" >&2; exit 1; }
dmg=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
cd "$(dirname "$0")"

app=build/Glance.app
rm -rf build
mkdir -p "$app/Contents/MacOS" build/mnt

echo "Compiling (several minutes on older Macs)..."
find glance -name '*.swift' -print0 | xargs -0 swiftc -O -target x86_64-apple-macos13.0 \
    -module-name glance -parse-as-library -o "$app/Contents/MacOS/glance" > build/compile.log 2>&1 \
    || { grep 'error:' build/compile.log >&2; exit 1; }

# The asset catalog and compiled model need Xcode to build, so take them from the official release.
hdiutil attach "$dmg" -nobrowse -readonly -mountpoint build/mnt >/dev/null
trap 'hdiutil detach build/mnt >/dev/null 2>&1 || true' EXIT
cp -R build/mnt/Glance.app/Contents/Resources "$app/Contents/Resources"
cp build/mnt/Glance.app/Contents/Info.plist build/mnt/Glance.app/Contents/PkgInfo "$app/Contents/"

python3 -I ventura/convert_model.py "$app/Contents/Resources/ArcFace.mlmodelc"

plist="$app/Contents/Info.plist"
plutil -replace LSMinimumSystemVersion -string 13.0 "$plist"
for key in SUFeedURL SUPublicEDKey SUAutomaticallyUpdate SUEnableInstallerLauncherService; do
    plutil -remove "$key" "$plist" 2>/dev/null || true
done

codesign --force --options runtime --entitlements ventura/entitlements.plist -s - "$app"
codesign --verify --strict "$app"
echo "Built $app"
