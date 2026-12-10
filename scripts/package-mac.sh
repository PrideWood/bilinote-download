#!/bin/bash
set -euo pipefail

project=$(cd "$(dirname "$0")/.." && pwd)
upstream=${1:?Pass the path to the BiliNote upstream Git checkout}
cache=${2:?Pass a dependency cache directory}
revision=25ee9baca9b2e03449b4b72bd2ab7687b6aa4563
node_version=24.24.0
ytdlp_version=2026.12.06
if [[ $(uname -s) != Darwin || $(uname -m) != arm64 ]]; then
  echo 'Run this build on an Apple silicon Mac.' >&2
  exit 1
fi
mkdir -p "$cache"
cache=$(cd "$cache" && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/bilinote-mac.XXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/source"

fetch() {
  local name=$1 source=$2 expected=$3
  if [[ ! -f "$cache/$name" ]]; then
    curl -fLsS --retry 2 "$source" -o "$cache/$name.partial"
    mv "$cache/$name.partial" "$cache/$name"
  fi
  (cd "$cache" && printf '%s  %s\n' "$expected" "$name" | shasum -a 256 -c)
}

node_archive="node-v${node_version}-darwin-arm64"
fetch "$node_archive.tar.gz" "https://nodejs.org/dist/v$node_version/$node_archive.tar.gz" a729e07b7a04780eaf657544ab0a6d6c25a64a06f835cbc4caf50d9fe4126e14
fetch yt-dlp_macos "https://github.com/yt-dlp/yt-dlp/releases/download/$ytdlp_version/yt-dlp_macos" 4cc85940e10e5d7f8705d1461dba87fda6d9f703fc3ea3de978349c4492c1417
[[ -d "$cache/$node_archive" ]] || tar -xzf "$cache/$node_archive.tar.gz" -C "$cache"
"$project/scripts/build-media.sh" "$cache"

source="$stage/source"
git -C "$upstream" archive "$revision" | tar -x -C "$source"
cp "$project/desktop/package-lock.json" "$source/package-lock.json"
python3 "$project/scripts/prepare-source.py" "$source"
export PATH="$cache/$node_archive/bin:$PATH"
export npm_config_cache="$cache/npm-cache"
(
  cd "$source"
  npm ci --ignore-scripts --no-audit --no-fund
  npm run build
  npm prune --omit=dev --ignore-scripts --no-audit --no-fund
)

app="$stage/BiliNote.app"
contents="$app/Contents"
resources="$contents/Resources"
mkdir -p "$contents/MacOS" "$resources/bin" "$resources/runtime/server" "$resources/notices" "$stage/swift"
cp "$project/desktop/Info.plist" "$contents/Info.plist"
/usr/bin/swiftc -O -target arm64-apple-macosx15.0 -module-cache-path "$stage/swift" \
  -o "$contents/MacOS/BiliNote" "$project/desktop/Launcher.swift"

sips -s format icns "$project/docs/assets/bilinote.png" --out "$resources/BiliNote.icns" >/dev/null

install -m 755 "$cache/$node_archive/bin/node" "$resources/bin/node"
install -m 755 "$cache/yt-dlp_macos" "$resources/bin/yt-dlp"
install -m 755 "$cache/ffmpeg-8.1/ffmpeg" "$cache/ffmpeg-8.1/ffprobe" "$cache/whisper-build/bin/whisper-cli" "$resources/bin/"
cp -R "$source/dist" "$source/node_modules" "$resources/runtime/"
cp -R "$source/server/dist" "$resources/runtime/server/"
cp "$source/package.json" "$project/desktop/local-server.cjs" "$resources/runtime/"
cp "$cache/$node_archive/LICENSE" "$resources/notices/Node-LICENSE"
cp "$cache/ffmpeg-8.1/COPYING.LGPLv2.1" "$resources/notices/FFmpeg-LGPL-2.1"
cp "$cache/whisper.cpp-1.9.5/LICENSE" "$resources/notices/Whisper-LICENSE"
cp "$project/desktop/Third-party.md" "$resources/notices/Third-party.md"

signature=${SIGN_IDENTITY:--}
sign_args=(--force --sign "$signature")
if [[ "$signature" != '-' ]]; then sign_args+=(--options runtime --timestamp); fi
for binary in "$resources/bin/"*; do
  codesign "${sign_args[@]}" "$binary"
done
codesign "${sign_args[@]}" "$app"
codesign --verify --deep --strict "$app"

output="$project/docs/downloads"
mkdir -p "$output"
archive="$output/BiliNote-macOS-arm64.zip"
ditto -c -k --keepParent "$app" "$stage/BiliNote-macOS-arm64.zip"
mv "$stage/BiliNote-macOS-arm64.zip" "$archive"
(cd "$output" && shasum -a 256 "$(basename "$archive")" > SHA256SUMS.txt)
printf 'Built %s\n' "$archive"
