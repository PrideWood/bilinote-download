# BiliNote AI 下载站与 macOS 打包

这个项目独立于 BiliNote AI 的公开代码仓库。下载站只做展示和分发，应用双击启动后会在默认浏览器打开 `http://127.0.0.1:43128/`。

## 使用 Mac 预览版

1. [下载 Mac ZIP](https://github.com/PrideWood/bilinote-download/releases/download/v0.1.0-mac-preview/BiliNote-macOS-arm64.zip)，解压后双击 `BiliNote.app`。预览包支持 Apple 芯片和 macOS 15 或更新版本。当前采用临时签名，下载后若被系统拦截，可在「系统设置 → 隐私与安全性」中批准打开。
2. 在本机网页右上角的设置里配置模型服务及自己的 API Key。只需要字幕或转写时，可跳过模型服务 Key。首次转写前，在「语音转文字模型」中下载一个 Whisper 模型。若模型下载受网络影响，也可以将已有的 `ggml-*.bin` 模型放入 `~/Library/Application Support/BiliNote/models/`，再重新打开网页。
3. 退出 Dock 中的 BiliNote 会关闭本机服务。本地文件与模型存放于 `~/Library/Application Support/BiliNote/`。设置页的 API Key 保存在当前浏览器的本机网页存储，云端总结会由本机后端把转录文本发送给所选模型服务。

## 构建下载包

构建机需要 Apple 芯片、Xcode Command Line Tools、Python 3、CMake 和网络。用户端无需安装这些构建工具，也无需安装 Node.js 或 Homebrew。

```sh
./scripts/package-mac.sh /path/to/bilinote-ai /path/to/build-cache
```

脚本使用 `git archive` 导出固定的公开提交 `25ee9ba`，在临时副本里适配本机 HTTP 服务和修复构建所用的 npm 锁文件。它将网页、Node.js、FFmpeg、FFprobe、yt-dlp 和 Whisper CLI 打进应用。ZIP 和 SHA-256 校验文件输出到 `docs/downloads/`。

正式分发前可用 `SIGN_IDENTITY` 设置 Developer ID 签名身份。签名后还需要提交 Apple 公证，并把公证票据装订到 `.app` 再重新打 ZIP。公开上传 FFmpeg 二进制时，同时提供其对应源码和构建配置，参见 `desktop/Third-party.md`。

## GitHub Pages

[公开展示站](https://pridewood.github.io/bilinote-download/) 从 `main` 分支的 `/docs` 发布。安装包与校验文件放在 [GitHub Release](https://github.com/PrideWood/bilinote-download/releases/tag/v0.1.0-mac-preview)。更新安装包时，先发布新版 Release，再更新 `docs/index.html` 和本页的下载链接。

日后接入 `clip.dacnote.com` 时，在此仓库的 Pages 设置绑定该子域名，并在 DNS 添加 `clip` 的 `CNAME`，目标填 `pridewood.github.io`。等 Pages 通过 DNS 检查并签发证书后，再启用 HTTPS 强制跳转。
