#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# K-WASUB in a browser: the firmware compiled to WebAssembly (clang, wasm32, no libc), put into the page.
#   web/make_emulator.sh            -> build/web/ksub.wasm, ../emulator/index.html (one file, works offline) and ../index.html (the same page, the home page)
# Needs clang with the wasm32 target and wasm-ld (lld); nothing else.
set -e
cd "$(dirname "$0")/.."
mkdir -p build/web ../emulator
clang --target=wasm32 -O2 -nostdlib -ffreestanding -fno-builtin -Wall -Wextra -Wno-unused-parameter -Wno-unused-function \
    -Wno-sign-compare -DKAWA_WASM -DAPP_VER="\"${APP_VER:-0.2}\"" -Ifirmware/src -Ifirmware/gen \
    -Wl,--no-entry -Wl,--export-dynamic -Wl,--initial-memory=4194304 -Wl,-z,stack-size=262144 \
    -o build/web/ksub.wasm firmware/src/ksub.c
KSUB_VER="${APP_VER:-0.2}" python3 - <<'PY'
import base64, os, re
from pathlib import Path
b64 = base64.b64encode(Path(f"build/web/ksub.wasm").read_bytes()).decode()
body = Path("web/emulator.html").read_text().replace("__KSUB_WASM__", b64).replace("__KSUB_VER__", os.environ["KSUB_VER"])
home = Path("../index.html").read_text(); a = home.index('<section class="sec" id="news">')
news = re.sub(r'(href|src)="(?!https?:|#|\.\./|mailto:)', r'\1="../', home[a:home.index("</section>", a) + 10])   # the news, as on the home page (links from the emulator folder)
body = body.replace("__KSUB_NEWS__", news)
Path(f"build/web/ksub-emulator.html").write_text(body)          # the page's content alone (to embed or publish)
head, rest = body.split("</style>", 1)
page = ('<!doctype html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">\n'
        + head + "</style>\n</head>\n<body>" + rest + "</body>\n</html>\n")
Path("../emulator/index.html").write_text(page)
home = page.replace('"../#', '"#').replace('"../', '"').replace('<div class="wrap" id="try">', '<div class="wrap">', 1).replace(':host{display:block;margin-top:24px;', ':host{display:block;margin-top:0;', 1)   # the home page: the site, from the top, an image of the emulator in place of it
a = home.index("  <header>"); home = home[:a] + home[home.index("\n</div>\n\n\n<template", a) + 1:]
a = home.index("<script>"); home = home[:a] + home[home.index("</script>", a) + 10:]
Path("../index.html").write_text(home.replace("<title>K-WASUB Emulator</title>", "<title>K-WASUB - FM1 modern Bass firmware</title>", 1))
print("wasm", Path(f"build/web/ksub.wasm").stat().st_size, "B; page", len(page), "B")
PY
