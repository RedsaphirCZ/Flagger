#!/usr/bin/env python3
"""
Convert raw Nano Banana sheets into crisp, binary-alpha, palette-quantized
Wielders-of-the-Essence-style pixel art saved as lossless WebP, plus generate
two nearest-neighbor QA contact sheets (pixel_world_sheet.png and pixel_monsters_sheet.png).
"""

import math
import os
import random
from collections import deque
from PIL import Image, ImageDraw, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "assets", "raw")
OUT = os.path.join(ROOT, "assets", "processed")
SCRATCH = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/97aa7fab-f433-43b5-894a-eb5f4debc09f/scratch"

os.makedirs(OUT, exist_ok=True)
os.makedirs(SCRATCH, exist_ok=True)

OUTLINE_COL = (20, 15, 24, 255)  # #140f18

BAYER4 = [
    [0 / 16, 8 / 16, 2 / 16, 10 / 16],
    [12 / 16, 4 / 16, 14 / 16, 6 / 16],
    [3 / 16, 11 / 16, 1 / 16, 9 / 16],
    [15 / 16, 7 / 16, 13 / 16, 5 / 16],
]


def save_webp_lossless(img: Image.Image, name: str) -> int:
    path = os.path.join(OUT, f"{name}.webp")
    img.save(path, format="WEBP", lossless=True, method=6)
    return os.path.getsize(path)


def extract_chroma_rgba(img: Image.Image, key: str) -> Image.Image:
    """4-pass chroma-key cutout with border BFS, interior pocket cleanup, and 2px defringe."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    raw = bytearray(rgba.tobytes())

    if key == "magenta":
        is_edge_bg = lambda r, g, b: r > 155 and b > 155 and (min(r, b) - g) > 65
        is_pure_bg = lambda r, g, b: r > 195 and b > 195 and g < 95 and (min(r, b) - g) > 120
        is_pocket_bg = lambda r, g, b: r > 165 and b > 165 and (min(r, b) - g) > 78
        chroma_score = lambda r, g, b: min(r, b) - g
    else:
        is_edge_bg = lambda r, g, b: g > 155 and (g - max(r, b)) > 65
        is_pure_bg = lambda r, g, b: g > 195 and r < 95 and b < 95 and (g - max(r, b)) > 120
        is_pocket_bg = lambda r, g, b: g > 165 and (g - max(r, b)) > 78
        chroma_score = lambda r, g, b: g - max(r, b)

    q = deque()
    seen = bytearray(w * h)

    def seed_border(x, y):
        p = y * w + x
        if seen[p]:
            return
        i = p * 4
        if is_edge_bg(raw[i], raw[i + 1], raw[i + 2]):
            seen[p] = 1
            raw[i + 3] = 0
            q.append((x, y))

    for x in range(w):
        seed_border(x, 0)
        seed_border(x, h - 1)
    for y in range(h):
        seed_border(0, y)
        seed_border(w - 1, y)

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                np = ny * w + nx
                if not seen[np]:
                    ni = np * 4
                    if is_edge_bg(raw[ni], raw[ni + 1], raw[ni + 2]):
                        seen[np] = 1
                        raw[ni + 3] = 0
                        q.append((nx, ny))

    for y in range(1, h - 1):
        row_off = y * w
        for x in range(1, w - 1):
            p = row_off + x
            if raw[p * 4 + 3] == 0:
                continue
            i = p * 4
            if is_pure_bg(raw[i], raw[i + 1], raw[i + 2]):
                raw[i + 3] = 0
                pq = deque([(x, y)])
                while pq:
                    cx, cy = pq.popleft()
                    for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                        if 0 <= nx < w and 0 <= ny < h:
                            ni = (ny * w + nx) * 4
                            if raw[ni + 3] > 0 and is_pocket_bg(raw[ni], raw[ni + 1], raw[ni + 2]):
                                raw[ni + 3] = 0
                                pq.append((nx, ny))

    for _ in range(2):
        to_kill = []
        to_despill = []
        for y in range(h):
            for x in range(w):
                i = (y * w + x) * 4
                if raw[i + 3] == 0:
                    continue
                adj = False
                for dy in (-1, 0, 1):
                    ny = y + dy
                    if 0 <= ny < h:
                        for dx in (-1, 0, 1):
                            if dx or dy:
                                nx = x + dx
                                if 0 <= nx < w and raw[(ny * w + nx) * 4 + 3] == 0:
                                    adj = True
                                    break
                    if adj:
                        break
                if not adj:
                    continue
                sc = chroma_score(raw[i], raw[i + 1], raw[i + 2])
                if sc > 58:
                    to_kill.append(i)
                elif sc > 20:
                    to_despill.append(i)
        for i in to_kill:
            raw[i + 3] = 0
        for i in to_despill:
            r, g, b = raw[i], raw[i + 1], raw[i + 2]
            if key == "magenta":
                raw[i] = min(r, max(g + 10, (r * 52 + g * 48) // 100))
                raw[i + 2] = min(b, max(g + 10, (b * 52 + g * 48) // 100))
            else:
                raw[i + 1] = min(g, max(r, b) + 4)

    return Image.frombytes("RGBA", (w, h), bytes(raw))


def find_clean_split(alpha_img: Image.Image, axis: str, x0: int, y0: int, x1: int, y1: int, target: int, search: int = 85) -> int:
    px = alpha_img.load()
    lo = max((x0 + 20 if axis == "x" else y0 + 20), target - search)
    hi = min((x1 - 20 if axis == "x" else y1 - 20), target + search)
    zeros = []
    best_c, best_cnt = target, 10**9
    for c in range(lo, hi + 1):
        cnt = sum(1 for y in range(y0, y1) if px[c, y][3] > 0) if axis == "x" else sum(1 for x in range(x0, x1) if px[x, c][3] > 0)
        if cnt == 0:
            zeros.append(c)
        if cnt < best_cnt:
            best_cnt = cnt
            best_c = c
    if zeros:
        runs = []
        s = prev = zeros[0]
        for v in zeros[1:]:
            if v == prev + 1:
                prev = v
            else:
                runs.append((prev - s + 1, (s + prev) // 2))
                s = prev = v
        runs.append((prev - s + 1, (s + prev) // 2))
        runs.sort(reverse=True)
        return runs[0][1]
    return best_c


def pixelize_sprite(crop_rgba: Image.Image, max_dim: int, colors: int = 18, add_outline: bool = True) -> Image.Image:
    """
    Downsample RGBA sprite to low-res pixel-art dimensions using BOX, binarize alpha,
    quantize opaque pixels to a tight color palette (no dither for crisp clusters),
    clean 1px specks, and stamp a 1px dark 4-connected outline.
    """
    cw, ch = crop_rgba.size
    # Boost RGB contrast/saturation/sharpness slightly before downsampling
    r, g, b, a = crop_rgba.split()
    rgb = Image.merge("RGB", (r, g, b))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.18)
    rgb = ImageEnhance.Color(rgb).enhance(1.22)
    rgb = ImageEnhance.Sharpness(rgb).enhance(1.45)

    # Target interior dimensions leaving room for 1px outline
    inner_max = max(8, max_dim - (2 if add_outline else 0))
    scale = inner_max / max(cw, ch)
    nw = max(4, int(round(cw * scale)))
    nh = max(4, int(round(ch * scale)))

    rgb_sm = rgb.resize((nw, nh), Image.Resampling.BOX)
    a_sm = a.resize((nw, nh), Image.Resampling.BOX)

    # Quantize RGB to crisp pixel palette (no dither)
    # Mask background pixels to median foreground color before quantizing so bg doesn't waste palette slots
    apx = a_sm.load()
    rpx = rgb_sm.load()
    fg_pixels = [rpx[x, y] for y in range(nh) for x in range(nw) if apx[x, y] >= 115]
    if fg_pixels:
        avg_fg = (
            sum(c[0] for c in fg_pixels) // len(fg_pixels),
            sum(c[1] for c in fg_pixels) // len(fg_pixels),
            sum(c[2] for c in fg_pixels) // len(fg_pixels),
        )
        rgb_clean = rgb_sm.copy()
        cpx = rgb_clean.load()
        for y in range(nh):
            for x in range(nw):
                if apx[x, y] < 115:
                    cpx[x, y] = avg_fg
        q_rgb = rgb_clean.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    else:
        q_rgb = rgb_sm

    # Recombine with strict binary alpha
    out = Image.new("RGBA", (nw, nh), (0, 0, 0, 0))
    qpx = q_rgb.load()
    opx = out.load()
    for y in range(nh):
        for x in range(nw):
            if apx[x, y] >= 115:
                opx[x, y] = qpx[x, y] + (255,)

    # Remove tiny disconnected alpha specks (< 3 pixels)
    seen = [[False] * nw for _ in range(nh)]
    for y in range(nh):
        for x in range(nw):
            if seen[y][x] or opx[x, y][3] == 0:
                continue
            seen[y][x] = True
            comp = [(x, y)]
            dq = deque([(x, y)])
            while dq:
                cx, cy = dq.popleft()
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        if dx == 0 and dy == 0:
                            continue
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < nw and 0 <= ny < nh and not seen[ny][nx] and opx[nx, ny][3] > 0:
                            seen[ny][nx] = True
                            comp.append((nx, ny))
                            dq.append((nx, ny))
            if len(comp) < 3:
                for px_x, px_y in comp:
                    opx[px_x, px_y] = (0, 0, 0, 0)

    if add_outline:
        padded = Image.new("RGBA", (nw + 2, nh + 2), (0, 0, 0, 0))
        padded.paste(out, (1, 1))
        ppx = padded.load()
        res = padded.copy()
        res_px = res.load()
        for y in range(nh + 2):
            for x in range(nw + 2):
                if ppx[x, y][3] > 0:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < nw + 2 and 0 <= ny < nh + 2 and ppx[nx, ny][3] > 0:
                        res_px[x, y] = OUTLINE_COL
                        break
        out = res

    bb = out.getbbox()
    if bb:
        cr = out.crop(bb)
        fin = Image.new("RGBA", (cr.width + 2, cr.height + 2), (0, 0, 0, 0))
        fin.paste(cr, (1, 1))
        return fin
    return out


def extract_grid_pixel_sprites(filename: str, key: str, cols: int, rows: int, specs: list):
    """specs: list of None or (out_name, max_dim, colors, add_outline)."""
    raw_im = Image.open(os.path.join(RAW, filename))
    rgba = extract_chroma_rgba(raw_im, key)
    w, h = rgba.size

    xs = [0]
    for c in range(1, cols):
        xs.append(find_clean_split(rgba, "x", 0, 0, w, h, (w * c) // cols))
    xs.append(w)

    extracted = {}
    for c in range(cols):
        cx0, cx1 = xs[c], xs[c + 1]
        ys = [0]
        for r in range(1, rows):
            ys.append(find_clean_split(rgba, "y", cx0, 0, cx1, h, (h * r) // rows))
        ys.append(h)
        for r in range(rows):
            idx = r * cols + c
            if idx >= len(specs) or specs[idx] is None:
                continue
            out_name, max_dim, colors, add_ol = specs[idx]
            cell = rgba.crop((cx0, ys[r], cx1, ys[r + 1]))
            bb = cell.getbbox()
            if not bb:
                raise RuntimeError(f"Empty cell {idx} ({out_name}) in {filename}")
            px_sp = pixelize_sprite(cell.crop(bb), max_dim=max_dim, colors=colors, add_outline=add_ol)
            sz = save_webp_lossless(px_sp, out_name)
            extracted[out_name] = px_sp
            print(f"  {out_name:16s} -> {px_sp.width:2d}x{px_sp.height:2d} ({sz} B)")
    return extracted


def process_pixel_portraits():
    print("Pixel-quantizing hero portraits (48x48)...")
    im = Image.open(os.path.join(RAW, "hero_portraits.jpg")).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = px[10, 10]
    diff = lambda rgb: abs(rgb[0] - bg[0]) + abs(rgb[1] - bg[1]) + abs(rgb[2] - bg[2])
    active_y = [y for y in range(h) if any(diff(px[x, y]) > 22 for x in range(0, w, 3))]
    y0, y1 = active_y[0] + 4, active_y[-1] - 3
    active_x = [x for x in range(w) if any(diff(px[x, y]) > 22 for y in range(y0 + 10, y1 - 10, 4))]
    segs = []
    s = prev = active_x[0]
    for x in active_x[1:]:
        if x - prev > 8:
            segs.append((s + 4, prev - 3))
            s = x
        prev = x
    segs.append((s + 4, prev - 3))

    out = {}
    for name, (x0, x1) in zip(["portrait_keeper", "portrait_spear", "portrait_piper"], segs):
        box = im.crop((x0, y0, x1 + 1, y1 + 1))
        side = min(box.size)
        dx, dy = (box.width - side) // 2, (box.height - side) // 2
        sq = box.crop((dx, dy, dx + side, dy + side))
        sq = ImageEnhance.Contrast(sq).enhance(1.18)
        sq = ImageEnhance.Color(sq).enhance(1.2)
        sq = ImageEnhance.Sharpness(sq).enhance(1.35)
        sm = sq.resize((48, 48), Image.Resampling.BOX)
        q = sm.quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        # 1px crisp dark pixel frame
        d = ImageDraw.Draw(q)
        d.rectangle((0, 0, 47, 47), outline=(20, 15, 24))
        sz = save_webp_lossless(q, name)
        out[name] = q
        print(f"  {name:16s} -> 48x48 ({sz} B)")
    return out


def bayer_quantize(img: Image.Image, n_colors: int = 20, spread: float = 20.0) -> Image.Image:
    """Quantize RGB image using a derived palette + clean 4x4 ordered Bayer dithering."""
    rgb = img.convert("RGB")
    w, h = rgb.size
    q_ref = rgb.quantize(colors=n_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    raw_pal = q_ref.getpalette()[: n_colors * 3]
    pal = [(raw_pal[i], raw_pal[i + 1], raw_pal[i + 2]) for i in range(0, len(raw_pal), 3)]

    out = Image.new("RGB", (w, h))
    ipx = rgb.load()
    opx = out.load()
    for y in range(h):
        brow = BAYER4[y & 3]
        for x in range(w):
            r, g, b = ipx[x, y]
            off = (brow[x & 3] - 0.5) * spread
            tr = r + off
            tg = g + off
            tb = b + off
            best = pal[0]
            best_d = 10**9
            for pr, pg, pb in pal:
                dr = tr - pr
                dg = tg - pg
                db = tb - pb
                d = dr * dr + dg * dg + db * db
                if d < best_d:
                    best_d = d
                    best = (pr, pg, pb)
            opx[x, y] = best
    return out


def make_pixel_ground_tile(filename: str, out_name: str, size: int = 192) -> Image.Image:
    im = Image.open(os.path.join(RAW, filename)).convert("RGB")
    im = ImageEnhance.Contrast(im).enhance(1.12)
    im = ImageEnhance.Color(im).enhance(1.15)
    im = im.resize((size, size), Image.Resampling.BOX)

    half = size // 2
    band = int(size * 0.14)
    ws = [0.5 * (1.0 + math.cos(math.pi * abs(i - half) / band)) if abs(i - half) < band else 0.0 for i in range(size)]

    px_o = im.load()
    out_a = Image.new("RGB", (size, size))
    px_a = out_a.load()
    for y in range(size):
        for x in range(size):
            r0, g0, b0 = px_o[(x + half) % size, y]
            w = ws[x]
            if w > 0:
                r1, g1, b1 = px_o[x, y]
                px_a[x, y] = (int(r0 * (1 - w) + r1 * w), int(g0 * (1 - w) + g1 * w), int(b0 * (1 - w) + b1 * w))
            else:
                px_a[x, y] = (r0, g0, b0)

    out_b = Image.new("RGB", (size, size))
    px_b = out_b.load()
    for y in range(size):
        wy = ws[y]
        ry = (y + half) % size
        for x in range(size):
            r0, g0, b0 = px_a[x, ry]
            if wy > 0:
                r1, g1, b1 = px_a[x, y]
                px_b[x, y] = (int(r0 * (1 - wy) + r1 * wy), int(g0 * (1 - wy) + g1 * wy), int(b0 * (1 - wy) + b1 * wy))
            else:
                px_b[x, y] = (r0, g0, b0)

    # Apply 4x4 ordered Bayer dithering into a 20-color pixel palette (seamlessly wraps since 192 % 4 == 0!)
    px_tile = bayer_quantize(out_b, n_colors=20, spread=20.0)
    sz = save_webp_lossless(px_tile, out_name)
    print(f"  {out_name:16s} -> {size}x{size} pixel tile ({sz} B)")
    return px_tile


def lerp_c(c1, c2, t: float):
    t = max(0.0, min(1.0, t))
    return (int(c1[0] + (c2[0] - c1[0]) * t), int(c1[1] + (c2[1] - c1[1]) * t), int(c1[2] + (c2[2] - c1[2]) * t))


def make_pixel_panoramas(tiles: dict, props: dict):
    print("Building crisp 384x160 pixel-art county panoramas...")
    W, H = 384, 160

    # 1. Marshmoor (county_fen)
    fen_raw = Image.open(os.path.join(RAW, "county_fen.jpg")).convert("RGB")
    fen_sm = fen_raw.resize((W, 216), Image.Resampling.BOX).crop((0, 30, W, 190))
    fen_sm = ImageEnhance.Contrast(fen_sm).enhance(1.16)
    fen_sm = ImageEnhance.Color(fen_sm).enhance(1.18)
    county_fen = bayer_quantize(fen_sm, n_colors=36, spread=18.0)
    sz = save_webp_lossless(county_fen, "county_fen")
    print(f"  {'county_fen':16s} -> 384x160 ({sz} B)")

    def tile_strip(tile_im: Image.Image, strip_h: int) -> Image.Image:
        flat = tile_im.resize((tile_im.width, int(tile_im.height * 0.52)), Image.Resampling.NEAREST)
        out = Image.new("RGB", (W, strip_h))
        for y in range(0, strip_h, flat.height):
            for x in range(0, W, flat.width):
                out.paste(flat, (x, y))
        return out

    # 2. Ashwood (county_ash)
    ash_src = fen_sm.copy()
    apx = ash_src.load()
    for y in range(H):
        ny = y / H
        for x in range(W):
            r, g, b = apx[x, y]
            lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            warmth = (r - b) / 255.0
            if ny < 0.38:
                sd = math.hypot((x - W * 0.58) / 84.0, (y - H * 0.25) / 34.0)
                glow = max(0.0, 1.0 - sd) ** 1.7
                apx[x, y] = (
                    int(min(255, 22 + lum * 95 + warmth * 90 + glow * 135)),
                    int(min(255, 14 + lum * 42 + max(0.0, warmth) * 35 + glow * 72)),
                    int(min(255, 18 + lum * 28 + glow * 15)),
                )
            else:
                apx[x, y] = (
                    int(min(255, 18 + lum * 88 + max(0.0, warmth) * 60)),
                    int(min(255, 16 + lum * 58 + max(0.0, warmth) * 18)),
                    int(min(255, 15 + lum * 45)),
                )
    ash_strip = tile_strip(tiles["ground_ash"], 68)
    ash_rgba = ash_src.convert("RGBA")
    mask = Image.new("L", (W, 68), 0)
    mpx = mask.load()
    for y in range(68):
        a = int(255 * min(1.0, (y / 18.0) ** 1.2))
        for x in range(W):
            mpx[x, y] = a
    ash_rgba.paste(ash_strip.convert("RGBA"), (0, H - 68), mask)
    ad = ImageDraw.Draw(ash_rgba)
    ad.rectangle((0, 129, W, 144), fill=(72, 62, 54, 150))
    for pname, cx, by, sc, flp in [
        ("prop_ash_0", 20, 105, 0.72, False),
        ("prop_ash_0", 54, 100, 0.58, True),
        ("prop_ash_1", 80, 106, 0.55, False),
        ("prop_ash_0", 110, 98, 0.48, False),
        ("prop_ash_0", 276, 98, 0.48, True),
        ("prop_ash_1", 302, 106, 0.52, True),
        ("prop_ash_0", 332, 102, 0.65, False),
        ("prop_ash_0", 366, 106, 0.78, True),
    ]:
        sp = props[pname].copy()
        if flp:
            sp = sp.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        sp = sp.resize((max(4, int(sp.width * sc)), max(4, int(sp.height * sc))), Image.Resampling.NEAREST)
        ash_rgba.alpha_composite(sp, (cx - sp.width // 2, by - sp.height))
    rng = random.Random(42)
    for _ in range(36):
        ex, ey = rng.randint(8, W - 8), rng.randint(8, 86)
        ad.point((ex, ey), fill=rng.choice([(255, 168, 64, 255), (255, 96, 36, 255), (255, 224, 130, 255)]))
    county_ash = bayer_quantize(ash_rgba.convert("RGB"), n_colors=36, spread=16.0)
    sz = save_webp_lossless(county_ash, "county_ash")
    print(f"  {'county_ash':16s} -> 384x160 ({sz} B)")

    # 3. Saltreach (county_dune)
    dune_rgba = Image.new("RGBA", (W, H), (28, 42, 78, 255))
    dpx = dune_rgba.load()
    fpx = fen_sm.load()
    for y in range(88):
        t = y / 88.0
        base = lerp_c((26, 44, 86), (128, 92, 108), t / 0.55) if t < 0.55 else lerp_c((128, 92, 108), (242, 178, 98), (t - 0.55) / 0.45)
        for x in range(W):
            fr, fg, fb = fpx[x, min(y, 68)]
            cloud = max(-0.2, min(0.35, ((fr + fg + fb) / 3.0 - 55.0) / 160.0))
            sd = math.hypot((x - W * 0.62) / 76.0, (y - 59) / 28.0)
            glow = max(0.0, 1.0 - sd) ** 1.9
            dpx[x, y] = (
                int(max(0, min(255, base[0] + cloud * 55 + glow * 95))),
                int(max(0, min(255, base[1] + cloud * 45 + glow * 80))),
                int(max(0, min(255, base[2] + cloud * 30 + glow * 35))),
                255,
            )
    dd = ImageDraw.Draw(dune_rgba)
    dd.ellipse((int(W * 0.62) - 10, 48, int(W * 0.62) + 10, 68), fill=(255, 236, 172, 255))
    sand_tex = tile_strip(tiles["ground_dune"], 110).convert("RGBA")
    for base_y, amp, freq, phase, tint_c in [
        (67, 9, 0.021, 0.4, (192, 132, 82, 95)),
        (78, 10, 0.016, 2.2, (176, 118, 66, 55)),
        (91, 7, 0.022, 4.1, (145, 95, 50, 20)),
    ]:
        rm = Image.new("L", (W, H), 0)
        rmd = ImageDraw.Draw(rm)
        poly = [(0, H)] + [(x, int(base_y + math.sin(x * freq + phase) * amp + math.cos(x * freq * 1.9 + phase) * amp * 0.35)) for x in range(0, W + 2, 2)] + [(W, H)]
        rmd.polygon(poly, fill=255)
        layer = Image.new("RGBA", (W, H))
        layer.paste(sand_tex.resize((W, H - 56), Image.Resampling.NEAREST), (0, 56))
        layer = Image.alpha_composite(layer, Image.new("RGBA", (W, H), tint_c))
        dune_rgba = Image.composite(layer, dune_rgba, rm)
    dd = ImageDraw.Draw(dune_rgba)
    dd.rectangle((0, 129, W, 144), fill=(234, 206, 150, 155))
    for pname, cx, by, sc, flp in [
        ("prop_dune_0", 28, 98, 0.72, False),
        ("prop_dune_1", 70, 100, 0.56, False),
        ("prop_dune_0", 114, 90, 0.44, True),
        ("prop_dune_1", 282, 93, 0.48, True),
        ("prop_dune_0", 326, 98, 0.65, False),
        ("prop_dune_1", 366, 101, 0.68, True),
    ]:
        sp = props[pname].copy()
        if flp:
            sp = sp.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        sp = sp.resize((max(4, int(sp.width * sc)), max(4, int(sp.height * sc))), Image.Resampling.NEAREST)
        dune_rgba.alpha_composite(sp, (cx - sp.width // 2, by - sp.height))
    county_dune = bayer_quantize(dune_rgba.convert("RGB"), n_colors=36, spread=16.0)
    sz = save_webp_lossless(county_dune, "county_dune")
    print(f"  {'county_dune':16s} -> 384x160 ({sz} B)")
    return {"county_fen": county_fen, "county_ash": county_ash, "county_dune": county_dune}


def make_pixel_spell_icons():
    print("Rendering 32x32 pixel-art spell icons...")
    S = 32
    cx = cy = 16
    icons = {}

    def mk_bg(c1, c2):
        im = Image.new("RGB", (S, S))
        px = im.load()
        for y in range(S):
            for x in range(S):
                d = min(1.0, math.hypot(x - cx, y - cy) / 21.0)
                px[x, y] = lerp_c(c1, c2, d)
        return im

    def finish(im, name):
        q = bayer_quantize(im, n_colors=16, spread=10.0)
        d = ImageDraw.Draw(q)
        d.rectangle((0, 0, S - 1, S - 1), outline=(20, 15, 24))
        sz = save_webp_lossless(q, name)
        print(f"  {name:16s} -> 32x32 ({sz} B)")
        icons[name] = q

    # 1. starfall
    im = mk_bg((74, 34, 92), (16, 12, 32))
    d = ImageDraw.Draw(im)
    for sx, sy in [(4, 5), (27, 25), (6, 25), (24, 6), (14, 4)]:
        d.point((sx, sy), fill=(255, 236, 175))
    for mx, my, mr in [(21, 18, 4), (10, 23, 3), (25, 25, 2)]:
        d.line([(mx + 10, my - 13), (mx, my)], fill=(255, 118, 28), width=3)
        d.line([(mx + 8, my - 11), (mx, my)], fill=(255, 218, 108), width=1)
        d.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=(255, 148, 36), outline=(28, 12, 10))
        d.ellipse((mx - mr + 1, my - mr + 1, mx + mr - 2, my + mr - 2), fill=(255, 244, 178))
    finish(im, "icon_starfall")

    # 2. flamering
    im = mk_bg((96, 24, 16), (20, 10, 16))
    d = ImageDraw.Draw(im)
    for i in range(12):
        a = i / 12 * math.tau
        tx, ty = int(cx + math.cos(a + 0.4) * 13), int(cy + math.sin(a + 0.4) * 13)
        bx, by = int(cx + math.cos(a) * 8), int(cy + math.sin(a) * 8)
        d.line([(bx, by), (tx, ty)], fill=(240, 74, 24), width=3)
    d.ellipse((7, 7, 24, 24), outline=(255, 172, 42), width=3)
    d.ellipse((9, 9, 22, 22), outline=(255, 240, 148), width=1)
    finish(im, "icon_flamering")

    # 3. nova
    im = mk_bg((26, 84, 136), (10, 18, 38))
    d = ImageDraw.Draw(im)
    d.ellipse((5, 5, 26, 26), outline=(92, 212, 255), width=2)
    for a in range(8):
        ang = a * math.pi / 4
        L = 12 if a % 2 == 0 else 8
        d.line([(cx, cy), (int(cx + math.cos(ang) * L), int(cy + math.sin(ang) * L))], fill=(140, 236, 255), width=2)
    d.ellipse((13, 13, 19, 19), fill=(235, 252, 255))
    finish(im, "icon_nova")

    # 4. icicle
    im = mk_bg((28, 66, 108), (12, 16, 32))
    d = ImageDraw.Draw(im)
    for ang, ln in [(-0.45, 19), (-0.15, 22), (0.15, 24), (0.45, 19)]:
        ca, sa = math.cos(ang - 0.6), math.sin(ang - 0.6)
        x0, y0 = int(cx - ca * 8), int(cy - sa * 8 + 3)
        x1, y1 = int(x0 + ca * ln), int(y0 + sa * ln)
        d.line([(x0, y0), (x1, y1)], fill=(102, 214, 255), width=3)
        d.line([(x0 + 1, y0), (x1, y1)], fill=(232, 252, 255), width=1)
    finish(im, "icon_icicle")

    # 5. thorns
    im = mk_bg((30, 74, 38), (10, 20, 14))
    d = ImageDraw.Draw(im)
    for i in range(10):
        a = i / 10 * math.tau
        bx, by = int(cx + math.cos(a) * 9), int(cy + math.sin(a) * 9)
        tx, ty = int(cx + math.cos(a + 0.15) * 14), int(cy + math.sin(a + 0.15) * 14)
        d.line([(bx, by), (tx, ty)], fill=(155, 234, 88), width=2)
    d.ellipse((7, 7, 24, 24), outline=(24, 58, 22), width=4)
    d.ellipse((8, 8, 23, 23), outline=(112, 196, 68), width=2)
    finish(im, "icon_thorns")

    # 6. mend
    im = mk_bg((36, 88, 48), (10, 24, 18))
    d = ImageDraw.Draw(im)
    d.polygon([(16, 26), (7, 17), (9, 10), (14, 19)], fill=(68, 148, 56))
    d.polygon([(16, 26), (25, 17), (23, 10), (18, 19)], fill=(68, 148, 56))
    d.polygon([(16, 5), (22, 14), (16, 24), (10, 14)], fill=(86, 232, 128), outline=(16, 42, 22))
    d.polygon([(16, 7), (19, 14), (16, 22), (13, 14)], fill=(208, 255, 218))
    for mx, my in [(7, 7), (25, 7), (6, 23), (26, 23)]:
        d.point((mx, my), fill=(240, 255, 172))
    finish(im, "icon_mend")

    return icons


def build_qa_sheets(world_sprites, portraits, tiles, panos, icons):
    print("Building pixel_world_sheet.png and pixel_monsters_sheet.png...")

    # Sheet 1: World Assets (2x nearest-neighbor zoom)
    W = 1480
    items = list(world_sprites.items())
    cols = 8
    cw, ch = 176, 170
    rows = (len(items) + cols - 1) // cols
    H = 80 + rows * ch + 180 + 420 + 380
    sh1 = Image.new("RGBA", (W, H), (22, 20, 30, 255))
    dr1 = ImageDraw.Draw(sh1)
    dr1.text((20, 14), "PIXEL WORLD SHEET (2x Nearest-Neighbor Zoom, Binary Alpha, Lossless WebP)", fill=(255, 224, 150, 255))

    y_off = 48
    for idx, (name, sp) in enumerate(items):
        r, c = divmod(idx, cols)
        x0 = 20 + c * (cw + 6)
        y0 = y_off + r * ch
        for yy in range(y0, y0 + 132, 10):
            for xx in range(x0, x0 + cw // 2, 10):
                col = (155, 155, 165, 255) if ((xx // 10 + yy // 10) % 2 == 0) else (105, 105, 115, 255)
                dr1.rectangle((xx, yy, min(xx + 9, x0 + cw // 2 - 1), min(yy + 9, y0 + 131)), fill=col)
        dr1.rectangle((x0 + cw // 2, y0, x0 + cw, y0 + 131), fill=(48, 66, 42, 255))
        dr1.rectangle((x0, y0, x0 + cw, y0 + 131), outline=(85, 70, 50, 255))
        vis = sp.resize((sp.width * 2, sp.height * 2), Image.Resampling.NEAREST)
        if vis.width > cw - 8 or vis.height > 124:
            sc = min((cw - 8) / sp.width, 124 / sp.height)
            vis = sp.resize((max(1, int(sp.width * sc)), max(1, int(sp.height * sc))), Image.Resampling.NEAREST)
        sh1.alpha_composite(vis, (x0 + (cw - vis.width) // 2, y0 + 128 - vis.height))
        dr1.text((x0 + 4, y0 + 136), f"{name} ({sp.width}x{sp.height})", fill=(235, 225, 205, 255))

    py = y_off + rows * ch + 16
    dr1.text((20, py), "PIXEL HERO PORTRAITS (48x48 @ 2x) & SPELL ICONS (32x32 @ 3x)", fill=(255, 224, 150, 255))
    py += 24
    xc = 20
    for name, p in portraits.items():
        vp = p.resize((96, 96), Image.Resampling.NEAREST).convert("RGBA")
        sh1.alpha_composite(vp, (xc, py))
        dr1.text((xc, py + 102), name, fill=(235, 225, 205, 255))
        xc += 118
    for name, ic in icons.items():
        vi = ic.resize((96, 96), Image.Resampling.NEAREST).convert("RGBA")
        sh1.alpha_composite(vi, (xc, py))
        dr1.text((xc, py + 102), name, fill=(235, 225, 205, 255))
        xc += 114

    ty = py + 140
    dr1.text((20, ty), "SEAMLESS PIXEL GROUND TILES (192x192, 2x2 TILED CHECK)", fill=(255, 224, 150, 255))
    ty += 24
    xc = 20
    for name, tl in tiles.items():
        sm = tl.convert("RGBA")
        g = Image.new("RGBA", (384, 384))
        for gx in (0, 192):
            for gy in (0, 192):
                g.paste(sm, (gx, gy))
        sh1.alpha_composite(g, (xc, ty))
        dr1.text((xc, ty + 388), f"{name} (2x2)", fill=(235, 225, 205, 255))
        xc += 410

    cy = ty + 420
    dr1.text((20, cy), "PIXEL-ART COUNTY PANORAMAS (384x160 @ 1.2x nearest)", fill=(255, 224, 150, 255))
    cy += 24
    xc = 20
    for name, pn in panos.items():
        vp = pn.resize((460, 192), Image.Resampling.NEAREST).convert("RGBA")
        sh1.alpha_composite(vp, (xc, cy))
        dr1.text((xc, cy + 196), name, fill=(235, 225, 205, 255))
        xc += 478

    sh1.convert("RGB").save(os.path.join(SCRATCH, "pixel_world_sheet.png"), format="PNG")

    # Sheet 2: 21 Country Flag Monsters + 18 National Flags (3x Nearest-Neighbor Zoom)
    m_keys = [
        "e_fen_runner", "e_fen_swarm", "e_fen_brute", "e_fen_shooter", "e_fen_charger", "mini_fen", "boss_fen",
        "e_ash_runner", "e_ash_swarm", "e_ash_brute", "e_ash_shooter", "e_ash_charger", "mini_ash", "boss_ash",
        "e_dune_runner", "e_dune_swarm", "e_dune_brute", "e_dune_shooter", "e_dune_charger", "mini_dune", "boss_dune",
    ]
    f_keys = sorted(f for f in os.listdir(OUT) if f.startswith("flag_") and f.endswith(".webp"))
    MW = 1520
    MH = 940
    sh2 = Image.new("RGBA", (MW, MH), (22, 20, 30, 255))
    dr2 = ImageDraw.Draw(sh2)
    dr2.text((20, 14), "21 COUNTRY FLAG MONSTERS & 18 PIXEL FLAGS (3x Nearest-Neighbor Zoom)", fill=(255, 224, 150, 255))

    mcw, mch = 204, 232
    for idx, key in enumerate(m_keys):
        r, c = divmod(idx, 7)
        x0 = 20 + c * (mcw + 8)
        y0 = 46 + r * mch
        for yy in range(y0, y0 + 196, 10):
            for xx in range(x0, x0 + mcw // 2, 10):
                col = (155, 155, 165, 255) if ((xx // 10 + yy // 10) % 2 == 0) else (105, 105, 115, 255)
                dr2.rectangle((xx, yy, min(xx + 9, x0 + mcw // 2 - 1), min(yy + 9, y0 + 195)), fill=col)
        dr2.rectangle((x0 + mcw // 2, y0, x0 + mcw, y0 + 195), fill=(48, 66, 42, 255))
        dr2.rectangle((x0, y0, x0 + mcw, y0 + 195), outline=(95, 78, 54, 255))
        sp = Image.open(os.path.join(OUT, f"{key}.webp")).convert("RGBA")
        vis = sp.resize((sp.width * 3, sp.height * 3), Image.Resampling.NEAREST)
        sh2.alpha_composite(vis, (x0 + (mcw - vis.width) // 2, y0 + 190 - vis.height))
        dr2.text((x0 + 4, y0 + 201), f"{key} ({sp.width}x{sp.height})", fill=(240, 230, 210, 255))

    fy = 46 + 3 * mch + 14
    dr2.text((20, fy), "18 NATIONAL PIXEL FLAGS (3x Zoom)", fill=(255, 224, 150, 255))
    fy += 24
    for idx, fn in enumerate(f_keys):
        x0 = 20 + (idx % 9) * 160
        y0 = fy + (idx // 9) * 70
        fl = Image.open(os.path.join(OUT, fn)).convert("RGBA")
        vfl = fl.resize((fl.width * 3, fl.height * 3), Image.Resampling.NEAREST)
        sh2.alpha_composite(vfl, (x0, y0))
        dr2.text((x0 + vfl.width + 6, y0 + 14), fn[:-5], fill=(235, 225, 205, 255))

    sh2.convert("RGB").save(os.path.join(SCRATCH, "pixel_monsters_sheet.png"), format="PNG")
    print("Saved pixel_world_sheet.png and pixel_monsters_sheet.png!")


def main():
    # Remove obsolete generic non-country monsters if present
    for old in ("e_runner.webp", "e_swarm.webp", "e_brute.webp", "e_shooter.webp", "e_charger.webp"):
        p = os.path.join(OUT, old)
        if os.path.exists(p):
            os.remove(p)

    ws = {}
    print("Pixelizing heroes...")
    ws.update(extract_grid_pixel_sprites("heroes_sheet.jpg", "green", 3, 1, [
        ("h_keeper", 36, 20, True), ("h_spear", 36, 20, True), ("h_piper", 36, 20, True),
    ]))
    print("Pixelizing troops...")
    ws.update(extract_grid_pixel_sprites("troops_sheet.jpg", "magenta", 3, 2, [
        ("t_slinger", 28, 18, True), ("t_shield", 28, 18, True), ("t_witch", 28, 18, True),
        ("t_hound", 28, 18, True), ("t_owl", 28, 18, True), ("t_moss", 28, 18, True),
    ]))
    print("Pixelizing horde banner...")
    ws.update(extract_grid_pixel_sprites("enemies_sheet.jpg", "magenta", 3, 2, [
        None, None, None, None, None, ("horde", 32, 16, True),
    ]))
    print("Pixelizing POIs...")
    ws.update(extract_grid_pixel_sprites("pois_sheet.jpg", "magenta", 3, 2, [
        ("poi_chest", 32, 18, True), ("poi_chestO", 34, 18, True), ("poi_shrine", 38, 18, True),
        ("poi_cage", 34, 18, True), ("poi_well", 36, 18, True), ("poi_campfire", 32, 18, True),
    ]))
    print("Pixelizing biome props...")
    ws.update(extract_grid_pixel_sprites("props_sheet.jpg", "magenta", 3, 2, [
        ("prop_fen_0", 58, 20, True), ("prop_fen_1", 40, 20, True), ("prop_ash_0", 58, 18, True),
        ("prop_ash_1", 42, 18, True), ("prop_dune_0", 56, 20, True), ("prop_dune_1", 58, 20, True),
    ]))
    print("Pixelizing buildings A...")
    ws.update(extract_grid_pixel_sprites("buildings_sheet_a.jpg", "magenta", 3, 2, [
        ("b_ruin", 60, 22, True), ("b_hall", 62, 22, True), ("b_forge", 60, 22, True),
        ("b_yard", 62, 22, True), ("b_barracks", 62, 22, True), ("b_muster", 60, 22, True),
    ]))
    print("Pixelizing buildings B...")
    ws.update(extract_grid_pixel_sprites("buildings_sheet_b.jpg", "magenta", 3, 2, [
        ("b_sp_ember", 64, 22, True), ("b_sp_rime", 64, 22, True), ("b_sp_bloom", 64, 22, True),
        ("b_bank", 62, 22, True), ("b_library", 64, 22, True), ("b_granary", 64, 22, True),
    ]))

    portraits = process_pixel_portraits()
    print("Pixelizing seamless ground tiles (192x192)...")
    tiles = {
        "ground_fen": make_pixel_ground_tile("ground_fen.jpg", "ground_fen", 192),
        "ground_ash": make_pixel_ground_tile("ground_ash.jpg", "ground_ash", 192),
        "ground_dune": make_pixel_ground_tile("ground_dune.jpg", "ground_dune", 192),
    }
    panos = make_pixel_panoramas(tiles, ws)
    icons = make_pixel_spell_icons()
    build_qa_sheets(ws, portraits, tiles, panos, icons)

    total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".webp"))
    print(f"\nAll done! {len(os.listdir(OUT))} lossless WebP files, {total/1024:.1f} KB total!")


if __name__ == "__main__":
    main()
