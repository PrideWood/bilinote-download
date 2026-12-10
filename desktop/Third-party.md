# Packaged sources

- BiliNote AI is built from [PrideWood/bilinote](https://github.com/PrideWood/bilinote/tree/25ee9baca9b2e03449b4b72bd2ab7687b6aa4563).
- [Node.js 24.24.0](https://nodejs.org/dist/v24.24.0/) is included with its license file.
- [FFmpeg 8.1 source](https://ffmpeg.org/releases/ffmpeg-8.1.tar.xz) is built under LGPL 2.1 or later, with optional external libraries disabled. See `scripts/build-media.sh` for its build configuration.
- [Whisper.cpp 1.9.5](https://github.com/ggml-org/whisper.cpp/tree/v1.9.5) is included under the MIT license. Models are downloaded separately in the app.
- [yt-dlp 2026.12.06](https://github.com/yt-dlp/yt-dlp/releases/tag/2026.12.06) uses the project's standalone macOS distribution. Its [release-file notices](https://github.com/yt-dlp/yt-dlp/blob/2026.12.06/README.md#release-files) cover the licenses of embedded components.
- JavaScript runtime dependencies retain their notices under `runtime/node_modules`.
