#!/usr/bin/env python3
"""Adapt the archived source for the desktop package without editing its checkout."""

import sys
from pathlib import Path


def replace_once(contents, original, replacement):
    if contents.count(original) != 1:
        raise SystemExit(f"Unexpected upstream source for: {original!r}")
    return contents.replace(original, replacement, 1)


def adapt(file, replacements):
    contents = file.read_text()
    for original, replacement in replacements:
        contents = replace_once(contents, original, replacement)
    file.write_text(contents)


source = Path(sys.argv[1])
adapt(source / "server/server.ts", [
    ('import cors from "cors";\n', ''),
    ('import dotenv from "dotenv";\n', ''),
    ('dotenv.config();', '''const require = createRequire(import.meta.url);
const { address, enforceLocalAccess, serveClient } = require("../../local-server.cjs");'''),
    ('import { createHash } from "node:crypto";',
     'import { createHash } from "node:crypto";\nimport { createRequire } from "node:module";'),
    ('app.use(cors());', 'app.use(enforceLocalAccess);'),
    ('app.listen(port, () => {', 'serveClient(app, express);\n\napp.listen(port, address, () => {'),
    ('http://localhost:${port}', 'http://${address}:${port}'),
    ('label: path.basename(modelPath),\n      installed: await fileExists(modelPath),\n      required: true,',
     'label: path.basename(modelPath),\n      installed: await fileExists(modelPath),\n      required: false,'),
    ('const hasBrew = await commandExists("brew");', 'const hasBrew = false;'),
])
adapt(source / "src/App.tsx", [
    ('当前系统不支持一键安装，请参考 README 手动安装。', 'Mac 下载版已自带音视频工具。可在设置里的语音转文字模型处按需下载模型。'),
    ('One-click install is not available on this system. Please install dependencies manually from the README.',
     'The macOS app bundles its media tools. Download a speech model in Settings when needed.'),
    ('留空则使用后端 .env', '在此输入你自己的 API Key'),
    ('Blank uses backend .env', 'Enter your own API key'),
])
