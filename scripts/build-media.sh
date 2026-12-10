#!/bin/bash
set -euo pipefail

cache=${1:?Pass a dependency cache directory}
mkdir -p "$cache"
cache=$(cd "$cache" && pwd)
cd "$cache"

fetch() {
  local name=$1 source=$2 expected=$3
  if [[ ! -f "$name" ]]; then
    curl -fLsS --retry 2 "$source" -o "$name.partial"
    mv "$name.partial" "$name"
  fi
  printf '%s  %s\n' "$expected" "$name" | shasum -a 256 -c
}

fetch ffmpeg-8.1.tar.xz https://ffmpeg.org/releases/ffmpeg-8.1.tar.xz b072aed6871998cce9b36e7774033105ca29e33632be5b6347f3206898e0756a
fetch whisper.cpp-1.9.5.tar.gz https://github.com/ggml-org/whisper.cpp/archive/refs/tags/v1.9.5.tar.gz ff1a9053feb509ff9d7729703355541ae9690073a6b1c40eb692c962e0dc1720

export MACOSX_DEPLOYMENT_TARGET=15.0
jobs=${BUILD_JOBS:-8}

if [[ ! -x ffmpeg-8.1/ffmpeg || ! -x ffmpeg-8.1/ffprobe ]]; then
  [[ -d ffmpeg-8.1 ]] || tar -xf ffmpeg-8.1.tar.xz
  (
    cd ffmpeg-8.1
    ./configure --disable-autodetect --enable-securetransport --disable-doc --disable-ffplay --disable-debug
    make -j "$jobs" ffmpeg ffprobe
  )
fi

cmake_bin=${CMAKE_BIN:-cmake}
if [[ ! -x whisper-build/bin/whisper-cli ]]; then
  [[ -d whisper.cpp-1.9.5 ]] || tar -xzf whisper.cpp-1.9.5.tar.gz
  "$cmake_bin" -S whisper.cpp-1.9.5 -B whisper-build \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
    -DCMAKE_OSX_ARCHITECTURES=arm64 -DBUILD_SHARED_LIBS=OFF \
    -DGGML_NATIVE=OFF -DGGML_METAL_EMBED_LIBRARY=ON \
    -DWHISPER_BUILD_TESTS=OFF -DWHISPER_BUILD_SERVER=OFF
  "$cmake_bin" --build whisper-build --target whisper-cli --parallel "$jobs"
fi
