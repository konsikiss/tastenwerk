#!/bin/bash
set -euo pipefail

project_dir="$(cd "$(dirname "$0")" && pwd)"
build_dir="${1:-$project_dir/build}"
app="$build_dir/Tastenwerk.app"
module_cache="${TASTENWERK_MODULE_CACHE:-$build_dir/modules}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$module_cache"

swiftc -swift-version 5 -O -target "$(uname -m)-apple-macos13.0" \
    -module-cache-path "$module_cache" "$project_dir"/Sources/*.swift \
    -o "$app/Contents/MacOS/Tastenwerk"
swiftc -module-cache-path "$module_cache" "$project_dir/Resources/MakeIcon.swift" \
    -o "$build_dir/make-icon"
"$build_dir/make-icon" "$app/Contents/Resources/AppIcon.icns"
cp "$project_dir/Resources/Info.plist" "$app/Contents/Info.plist"
xattr -d com.apple.FinderInfo "$app" 2>/dev/null || true
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
