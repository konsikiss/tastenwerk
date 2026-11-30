#!/bin/bash
set -euo pipefail

project_dir="$(cd "$(dirname "$0")" && pwd)"
build_dir="${1:-$project_dir/build}"
app="$build_dir/Tastenwerk.app"
module_cache="${TASTENWERK_MODULE_CACHE:-$build_dir/modules}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$module_cache"

build_executable() {
    swiftc -swift-version 5 -O -target "$1-apple-macos13.0" \
        -module-cache-path "$module_cache" "$project_dir"/Sources/*.swift \
        -o "$2"
}

if [[ "${2:-}" == "--universal" ]]; then
    build_executable arm64 "$build_dir/Tastenwerk-arm64"
    build_executable x86_64 "$build_dir/Tastenwerk-x86_64"
    lipo -create "$build_dir/Tastenwerk-arm64" "$build_dir/Tastenwerk-x86_64" \
        -output "$app/Contents/MacOS/Tastenwerk"
else
    build_executable "$(uname -m)" "$app/Contents/MacOS/Tastenwerk"
fi
swiftc -module-cache-path "$module_cache" "$project_dir/Resources/MakeIcon.swift" \
    -o "$build_dir/make-icon"
"$build_dir/make-icon" "$app/Contents/Resources/AppIcon.icns"
cp "$project_dir/Resources/Info.plist" "$app/Contents/Info.plist"
cp -R "$project_dir"/Resources/*.lproj "$app/Contents/Resources/"
xattr -d com.apple.FinderInfo "$app" 2>/dev/null || true
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
