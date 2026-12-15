#!/usr/bin/env python3
"""
Pack all assets/processed/*.webp as base64 data URIs into flagger.html
between /* __ASSETS_START__ */ and /* __ASSETS_END__ */.
"""

import base64
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROC = os.path.join(ROOT, "assets", "processed")
HTML = os.path.join(ROOT, "flagger.html")

START_MARK = "/* __ASSETS_START__ */"
END_MARK = "/* __ASSETS_END__ */"


def main():
    files = sorted(f for f in os.listdir(PROC) if f.endswith(".webp"))
    if not files:
        raise RuntimeError(f"No .webp files found in {PROC}")

    assets = {}
    raw_total = 0
    for fn in files:
        key = fn[:-5]
        path = os.path.join(PROC, fn)
        data = open(path, "rb").read()
        raw_total += len(data)
        b64 = base64.b64encode(data).decode("ascii")
        assets[key] = f"data:image/webp;base64,{b64}"

    with open(HTML, "r", encoding="utf-8") as f:
        src = f.read()

    if START_MARK not in src or END_MARK not in src:
        raise RuntimeError("Missing __ASSETS_START__ / __ASSETS_END__ markers in flagger.html")

    payload = f"{START_MARK}\nconst ASSETS={json.dumps(assets, separators=(',', ':'))};\n{END_MARK}"
    pattern = re.compile(re.escape(START_MARK) + r".*?" + re.escape(END_MARK), re.DOTALL)
    new_src, count = pattern.subn(lambda _m: payload, src, count=1)
    if count != 1:
        raise RuntimeError("Failed to replace assets block cleanly")

    with open(HTML, "w", encoding="utf-8") as f:
        f.write(new_src)

    html_size = os.path.getsize(HTML)
    print(f"Packed {len(assets)} WebP assets ({raw_total/1024:.1f} KB raw WebP -> {len(payload)/1024:.1f} KB JS)")
    print(f"Total flagger.html size: {html_size/1024:.1f} KB ({html_size/(1024*1024):.2f} MB)")


if __name__ == "__main__":
    main()
