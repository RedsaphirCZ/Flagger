#!/usr/bin/env python3
"""
Process Nano Banana generated sheets into clean WebP sprites, tiles, portraits,
synthesized Ashwood/Saltreach county panoramas, jewel-toned spell icons, and a
QA contact sheet.
"""

import math
import os
import random
from collections import deque
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "assets", "raw")
OUT = os.path.join(ROOT, "assets", "processed")
SCRATCH = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/97aa7fab-f433-43b5-894a-eb5f4debc09f/scratch"

os.makedirs(OUT, exist_ok=True)
os.makedirs(SCRATCH, exist_ok=True)


def save_webp(img: Image.Image, name: str, quality: int = 90) -> int:
    path = os.path.join(OUT, f"{name}.webp")
    img.save(path, format="WEBP", quality=quality, method=6)
    return os.path.getsize(path)


def extract_chroma_rgba(img: Image.Image, key: str) -> Image.Image:
    """4-pass chroma-key cutout with border BFS, interior pocket cleanup, 2px defringe/despill, and speck removal."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    raw = bytearray(rgba.tobytes())  # 4 bytes per pixel

    def idx(x: int, y: int) -> int:
        return (y * w + x) * 4

    if key == "magenta":
        def is_edge_bg(r: int, g: int, b: int) -> bool:
            return r > 155 and b > 155 and (min(r, b) - g) > 65

        def is_pure_bg(r: int, g: int, b: int) -> bool:
            return r > 195 and b > 195 and g < 95 and (min(r, b) - g) > 120

        def is_pocket_bg(r: int, g: int, b: int) -> bool:
            return r > 165 and b > 165 and (min(r, b) - g) > 78

        def chroma_score(r: int, g: int, b: int) -> int:
            return min(r, b) - g
    else:  # green
        def is_edge_bg(r: int, g: int, b: int) -> bool:
            return g > 155 and (g - max(r, b)) > 65

        def is_pure_bg(r: int, g: int, b: int) -> bool:
            return g > 195 and r < 95 and b < 95 and (g - max(r, b)) > 120

        def is_pocket_bg(r: int, g: int, b: int) -> bool:
            return g > 165 and (g - max(r, b)) > 78

        def chroma_score(r: int, g: int, b: int) -> int:
            return g - max(r, b)

    # Pass 1: Border BFS flood-fill
    q = deque()
    seen = bytearray(w * h)

    def try_seed_border(x: int, y: int) -> None:
        p = y * w + x
        if seen[p]:
            return
        i = p * 4
        if is_edge_bg(raw[i], raw[i + 1], raw[i + 2]):
            seen[p] = 1
            raw[i + 3] = 0
            q.append((x, y))

    for x in range(w):
        try_seed_border(x, 0)
        try_seed_border(x, h - 1)
    for y in range(h):
        try_seed_border(0, y)
        try_seed_border(w - 1, y)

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

    # Pass 2: Interior pocket seed + local BFS (strict so muted purple/olive isn't eaten)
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

    # Pass 3: 2-pixel edge defringe & chroma despill
    for _ in range(2):
        # Collect boundary opaque pixels adjacent (8-neighbor) to alpha==0
        to_kill = []
        to_despill = []
        for y in range(h):
            for x in range(w):
                i = (y * w + x) * 4
                if raw[i + 3] == 0:
                    continue
                adj_trans = False
                for dy in (-1, 0, 1):
                    ny = y + dy
                    if ny < 0 or ny >= h:
                        continue
                    for dx in (-1, 0, 1):
                        if dx == 0 and dy == 0:
                            continue
                        nx = x + dx
                        if 0 <= nx < w and raw[(ny * w + nx) * 4 + 3] == 0:
                            adj_trans = True
                            break
                    if adj_trans:
                        break
                if not adj_trans:
                    continue
                r, g, b, a = raw[i], raw[i + 1], raw[i + 2], raw[i + 3]
                sc = chroma_score(r, g, b)
                if sc > 58:
                    to_kill.append(i)
                elif sc > 20:
                    to_despill.append((i, sc))

        for i in to_kill:
            raw[i + 3] = 0
        for i, sc in to_despill:
            r, g, b, a = raw[i], raw[i + 1], raw[i + 2], raw[i + 3]
            if key == "magenta":
                raw[i] = min(r, max(g + 10, (r * 52 + g * 48) // 100))
                raw[i + 2] = min(b, max(g + 10, (b * 52 + g * 48) // 100))
            else:
                raw[i + 1] = min(g, max(r, b) + 4)
            if sc > 36:
                raw[i + 3] = max(96, int(a * 0.7))

    # Remove tiny isolated specks (< 12 pixels in area)
    comp_seen = bytearray(w * h)
    for y in range(h):
        for x in range(w):
            p0 = y * w + x
            if comp_seen[p0] or raw[p0 * 4 + 3] == 0:
                continue
            comp_seen[p0] = 1
            comp = [p0]
            cq = deque([(x, y)])
            while cq:
                cx, cy = cq.popleft()
                for dy in (-1, 0, 1):
                    ny = cy + dy
                    if ny < 0 or ny >= h:
                        continue
                    for dx in (-1, 0, 1):
                        if dx == 0 and dy == 0:
                            continue
                        nx = cx + dx
                        if 0 <= nx < w:
                            np = ny * w + nx
                            if not comp_seen[np] and raw[np * 4 + 3] > 0:
                                comp_seen[np] = 1
                                comp.append(np)
                                cq.append((nx, ny))
            if len(comp) < 12:
                for p in comp:
                    raw[p * 4 + 3] = 0

    return Image.frombytes("RGBA", (w, h), bytes(raw))


def find_clean_split(alpha_img: Image.Image, axis: str, x0: int, y0: int, x1: int, y1: int, target: int, search: int = 85) -> int:
    """Find cleanest empty gutter split coordinate near target inside [x0, x1) x [y0, y1)."""
    px = alpha_img.load()
    lo = max((x0 + 20 if axis == "x" else y0 + 20), target - search)
    hi = min((x1 - 20 if axis == "x" else y1 - 20), target + search)
    zeros = []
    best_coord = target
    best_count = 10**9
    for c in range(lo, hi + 1):
        if axis == "x":
            cnt = sum(1 for y in range(y0, y1) if px[c, y][3] > 0)
        else:
            cnt = sum(1 for x in range(x0, x1) if px[x, c][3] > 0)
        if cnt == 0:
            zeros.append(c)
        if cnt < best_count:
            best_count = cnt
            best_coord = c
    if zeros:
        # Pick midpoint of the widest contiguous zero run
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
    return best_coord


def extract_grid_sprites(filename: str, key: str, cols: int, rows: int, specs: list):
    """
    specs: list of (out_name, max_dim) in row-major order (col + row*cols).
    """
    raw_im = Image.open(os.path.join(RAW, filename))
    rgba = extract_chroma_rgba(raw_im, key)
    w, h = rgba.size

    # Column boundaries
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
            if idx >= len(specs):
                continue
            out_name, max_dim = specs[idx]
            cell = rgba.crop((cx0, ys[r], cx1, ys[r + 1]))
            bbox = cell.getbbox()
            if not bbox:
                raise RuntimeError(f"Empty cell {idx} ({out_name}) in {filename}")
            crop = cell.crop(bbox)
            cw, ch = crop.size
            # Pad 2px around tight bbox before resampling
            padded = Image.new("RGBA", (cw + 4, ch + 4), (0, 0, 0, 0))
            padded.paste(crop, (2, 2))
            pw, ph = padded.size
            scale = max_dim / max(pw, ph)
            nw, nh = max(1, int(round(pw * scale))), max(1, int(round(ph * scale)))
            resized = padded.resize((nw, nh), Image.Resampling.LANCZOS)
            sz = save_webp(resized, out_name, quality=90)
            extracted[out_name] = resized
            print(f"  {out_name:16s} -> {nw:3d}x{nh:3d} ({sz/1024:.1f} KB)")
    return extracted


def process_portraits():
    print("Processing hero portraits...")
    im = Image.open(os.path.join(RAW, "hero_portraits.jpg")).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = px[10, 10]

    def diff(rgb):
        return abs(rgb[0] - bg[0]) + abs(rgb[1] - bg[1]) + abs(rgb[2] - bg[2])

    # Detect y band
    active_y = [y for y in range(h) if any(diff(px[x, y]) > 22 for x in range(0, w, 3))]
    y0, y1 = active_y[0] + 4, active_y[-1] - 3

    # Detect 3 x bands
    active_x = [x for x in range(w) if any(diff(px[x, y]) > 22 for y in range(y0 + 10, y1 - 10, 4))]
    segs = []
    s = prev = active_x[0]
    for x in active_x[1:]:
        if x - prev > 8:
            segs.append((s + 4, prev - 3))
            s = x
        prev = x
    segs.append((s + 4, prev - 3))
    assert len(segs) == 3, f"Expected 3 portrait blocks, got {segs}"

    names = ["portrait_keeper", "portrait_spear", "portrait_piper"]
    out = {}
    for name, (x0, x1) in zip(names, segs):
        box = im.crop((x0, y0, x1 + 1, y1 + 1))
        bw, bh = box.size
        side = min(bw, bh)
        dx = (bw - side) // 2
        dy = (bh - side) // 2
        sq = box.crop((dx, dy, dx + side, dy + side)).resize((144, 144), Image.Resampling.LANCZOS)
        sz = save_webp(sq, name, quality=88)
        out[name] = sq
        print(f"  {name:16s} -> 144x144 ({sz/1024:.1f} KB)")
    return out


def make_seamless_tile(filename: str, out_name: str, size: int = 384) -> Image.Image:
    im = Image.open(os.path.join(RAW, filename)).convert("RGB").resize((size, size), Image.Resampling.LANCZOS)
    half = size // 2
    band = int(size * 0.12)  # ~46px half-width around center seam

    def cos_weights():
        ws = [0.0] * size
        for i in range(size):
            d = abs(i - half)
            if d < band:
                ws[i] = 0.5 * (1.0 + math.cos(math.pi * d / band))
        return ws

    ws = cos_weights()

    # Pass A: Wrap X by half, blend vertical center band against original
    px_orig = im.load()
    out_a = Image.new("RGB", (size, size))
    px_a = out_a.load()
    for y in range(size):
        for x in range(size):
            rx = (x + half) % size
            r0, g0, b0 = px_orig[rx, y]
            w = ws[x]
            if w > 0.0:
                r1, g1, b1 = px_orig[x, y]
                px_a[x, y] = (
                    int(r0 * (1.0 - w) + r1 * w),
                    int(g0 * (1.0 - w) + g1 * w),
                    int(b0 * (1.0 - w) + b1 * w),
                )
            else:
                px_a[x, y] = (r0, g0, b0)

    # Pass B: Wrap Y by half on Pass A, blend horizontal center band against Pass A
    out_b = Image.new("RGB", (size, size))
    px_b = out_b.load()
    for y in range(size):
        wy = ws[y]
        ry = (y + half) % size
        for x in range(size):
            r0, g0, b0 = px_a[x, ry]
            if wy > 0.0:
                r1, g1, b1 = px_a[x, y]
                px_b[x, y] = (
                    int(r0 * (1.0 - wy) + r1 * wy),
                    int(g0 * (1.0 - wy) + g1 * wy),
                    int(b0 * (1.0 - wy) + b1 * wy),
                )
            else:
                px_b[x, y] = (r0, g0, b0)

    sz = save_webp(out_b, out_name, quality=82)
    print(f"  {out_name:16s} -> {size}x{size} seamless ({sz/1024:.1f} KB)")
    return out_b


def lerp_c(c1, c2, t: float):
    t = max(0.0, min(1.0, t))
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
    )


def process_panoramas(tiles: dict, props: dict):
    print("Processing & synthesizing county panoramas (960x400)...")
    W, H = 960, 400

    # 1. Marshmoor (county_fen): crop-fill 1344x756 -> 960x400 keeping sunset + marsh + bottom clearing
    fen_raw = Image.open(os.path.join(RAW, "county_fen.jpg")).convert("RGB")
    fen_scaled = fen_raw.resize((960, 540), Image.Resampling.LANCZOS)
    # Keep y=75..475 (preserves sky/sun, marsh river, and broad dirt road clearing along bottom)
    county_fen = fen_scaled.crop((0, 75, 960, 475))
    sz = save_webp(county_fen, "county_fen", quality=82)
    print(f"  {'county_fen':16s} -> 960x400 ({sz/1024:.1f} KB)")

    # Helper: tile a texture into a 960xN band with foreshortened height
    def make_ground_strip(tile_img: Image.Image, strip_h: int) -> Image.Image:
        tw, th = tile_img.size
        # Foreshorten vertically by 0.52x for 3/4 depth perspective
        flat = tile_img.resize((tw, int(th * 0.52)), Image.Resampling.LANCZOS)
        fw, fh = flat.size
        out = Image.new("RGB", (W, strip_h))
        for y in range(0, strip_h, fh):
            for x in range(0, W, fw):
                out.paste(flat, (x, y))
        return out

    # 2. Ashwood (county_ash): Volcanic smoky twilight + charred pine & basalt props + ground_ash clearing
    ash_bg = county_fen.copy()
    apx = ash_bg.load()
    for y in range(H):
        ny = y / H
        for x in range(W):
            r, g, b = apx[x, y]
            lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            warmth = (r - b) / 255.0
            if ny < 0.38:
                # Moody charcoal-violet sky shifting to molten orange-crimson near sun
                sun_d = math.hypot((x - W * 0.58) / 210.0, (y - H * 0.25) / 85.0)
                glow = max(0.0, 1.0 - sun_d) ** 1.7
                nr = int(min(255, 22 + lum * 95 + warmth * 90 + glow * 135))
                ng = int(min(255, 14 + lum * 42 + max(0.0, warmth) * 35 + glow * 72))
                nb = int(min(255, 18 + lum * 28 + glow * 15))
                apx[x, y] = (nr, ng, nb)
            else:
                # Scorched charcoal terrain & dull ember mist
                nr = int(min(255, 18 + lum * 88 + max(0.0, warmth) * 60))
                ng = int(min(255, 16 + lum * 58 + max(0.0, warmth) * 18))
                nb = int(min(255, 15 + lum * 45))
                apx[x, y] = (nr, ng, nb)

    # Blend ground_ash across the lower clearing (y = 245..400)
    ash_strip = make_ground_strip(tiles["ground_ash"], 170)
    ash_rgba = ash_bg.convert("RGBA")
    strip_rgba = ash_strip.convert("RGBA")
    # Darken slightly toward top of clearing + smooth fade mask
    mask = Image.new("L", (W, 170), 0)
    mpx = mask.load()
    for y in range(170):
        a = int(255 * min(1.0, (y / 48.0) ** 1.2))
        for x in range(W):
            mpx[x, y] = a
    ash_rgba.paste(strip_rgba, (0, H - 170), mask)

    # Add worn dark ash road band across y=322..362
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    for dy in range(44):
        t = 1.0 - abs(dy - 22) / 22.0
        od.line([(0, 322 + dy), (W, 322 + dy)], fill=(78, 66, 56, int(115 * (t ** 0.7))))
    # Subtle horizon ember smoke glow
    for r_rad, col in [(180, (255, 95, 35, 38)), (110, (255, 140, 55, 45))]:
        od.ellipse((int(W * 0.58 - r_rad * 1.4), int(H * 0.25 - r_rad * 0.6), int(W * 0.58 + r_rad * 1.4), int(H * 0.25 + r_rad * 0.6)), fill=col)
    ash_rgba = Image.alpha_composite(ash_rgba, ov.filter(ImageFilter.GaussianBlur(10)))

    # Composite charred pines & basalt rocks along midground banks (y=190..275)
    rng = random.Random(42)
    placements = [
        ("prop_ash_0", 42, 260, 0.72, False),
        ("prop_ash_0", 125, 250, 0.58, True),
        ("prop_ash_1", 195, 262, 0.45, False),
        ("prop_ash_0", 265, 244, 0.46, False),
        ("prop_ash_0", 690, 245, 0.48, True),
        ("prop_ash_1", 755, 260, 0.42, True),
        ("prop_ash_0", 830, 254, 0.64, False),
        ("prop_ash_0", 915, 264, 0.78, True),
    ]
    for pname, px_c, py_b, sc, flp in placements:
        sp = props[pname].copy()
        if flp:
            sp = sp.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        sw, sh = max(8, int(sp.width * sc)), max(8, int(sp.height * sc))
        sp = sp.resize((sw, sh), Image.Resampling.LANCZOS)
        # Subtle warm dark atmospheric tint so midground props blend into dusk
        tint = Image.new("RGBA", sp.size, (45, 24, 22, 75))
        r_ch, g_ch, b_ch, a_ch = sp.split()
        blended = Image.alpha_composite(sp, tint)
        blended.putalpha(a_ch)
        ash_rgba.alpha_composite(blended, (px_c - sw // 2, py_b - sh))

    # Drifting ember sparks in upper sky
    em_ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ed = ImageDraw.Draw(em_ov)
    for _ in range(55):
        ex = rng.randint(20, W - 20)
        ey = rng.randint(18, 220)
        er = rng.choice([1, 1, 2])
        ed.ellipse((ex - er, ey - er, ex + er, ey + er), fill=rng.choice([(255, 160, 60, 170), (255, 95, 35, 150), (255, 210, 120, 160)]))
    ash_rgba = Image.alpha_composite(ash_rgba, em_ov)

    county_ash = ash_rgba.convert("RGB")
    sz = save_webp(county_ash, "county_ash", quality=82)
    print(f"  {'county_ash':16s} -> 960x400 synthesized ({sz/1024:.1f} KB)")

    # 3. Saltreach (county_dune): Cobalt-to-amber sunset sky + undulating sand dunes + sandstone spires & palms
    dune_rgba = Image.new("RGBA", (W, H), (28, 42, 78, 255))
    dpx = dune_rgba.load()
    fpx = county_fen.load()
    # Build desert twilight sky with subtle clouds from county_fen upper sky
    for y in range(215):
        t = y / 215.0
        if t < 0.55:
            base = lerp_c((26, 44, 86), (128, 92, 108), t / 0.55)
        else:
            base = lerp_c((128, 92, 108), (242, 178, 98), (t - 0.55) / 0.45)
        for x in range(W):
            fr, fg, fb = fpx[x, min(y, 170)]
            cloud = ((fr + fg + fb) / 3.0 - 55.0) / 160.0
            cloud = max(-0.2, min(0.35, cloud))
            sun_d = math.hypot((x - W * 0.62) / 190.0, (y - 148) / 70.0)
            glow = max(0.0, 1.0 - sun_d) ** 1.9
            cr = int(max(0, min(255, base[0] + cloud * 55 + glow * 95)))
            cg = int(max(0, min(255, base[1] + cloud * 45 + glow * 80)))
            cb = int(max(0, min(255, base[2] + cloud * 30 + glow * 35)))
            dpx[x, y] = (cr, cg, cb, 255)

    # Setting desert sun orb
    sun_ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sun_ov)
    sx_c, sy_c = int(W * 0.62), 146
    sd.ellipse((sx_c - 64, sy_c - 64, sx_c + 64, sy_c + 64), fill=(255, 210, 120, 75))
    sun_ov = sun_ov.filter(ImageFilter.GaussianBlur(14))
    sd2 = ImageDraw.Draw(sun_ov)
    sd2.ellipse((sx_c - 24, sy_c - 24, sx_c + 24, sy_c + 24), fill=(255, 236, 172, 230))
    dune_rgba = Image.alpha_composite(dune_rgba, sun_ov)

    # 3 layered desert dune ridges + foreground clearing using ground_dune
    sand_tex = make_ground_strip(tiles["ground_dune"], 250).convert("RGBA")
    ridges = [
        (168, 22, 0.0085, 0.4, (192, 132, 82, 115)),
        (196, 26, 0.0065, 2.2, (176, 118, 66, 65)),
        (228, 18, 0.009, 4.1, (145, 95, 50, 25)),
    ]
    for base_y, amp, freq, phase, haze_col in ridges:
        ridge_mask = Image.new("L", (W, H), 0)
        rm = ImageDraw.Draw(ridge_mask)
        poly = [(0, H)]
        for x in range(0, W + 4, 4):
            yy = base_y + math.sin(x * freq + phase) * amp + math.cos(x * freq * 1.9 + phase) * (amp * 0.35)
            poly.append((x, int(yy)))
        poly.append((W, H))
        rm.polygon(poly, fill=255)

        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        layer.paste(sand_tex, (0, H - 250))
        # Extend top of sand_tex upward cleanly
        layer.paste(sand_tex.resize((W, H - 140), Image.Resampling.BILINEAR), (0, 140))
        tint_l = Image.new("RGBA", (W, H), haze_col)
        layer = Image.alpha_composite(layer, tint_l)
        # Warm rim highlight on ridge crest
        rd = ImageDraw.Draw(layer)
        crest = [(x, int(base_y + math.sin(x * freq + phase) * amp + math.cos(x * freq * 1.9 + phase) * (amp * 0.35))) for x in range(0, W + 4, 4)]
        rd.line(crest, fill=(246, 206, 132, 140), width=2)
        dune_rgba = Image.composite(layer, dune_rgba, ridge_mask)

    # Foreground packed-sand trade road across y=322..365
    road_ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rod = ImageDraw.Draw(road_ov)
    for dy in range(44):
        t = 1.0 - abs(dy - 22) / 22.0
        rod.line([(0, 322 + dy), (W, 322 + dy)], fill=(234, 206, 150, int(115 * (t ** 0.75))))
    dune_rgba = Image.alpha_composite(dune_rgba, road_ov.filter(ImageFilter.GaussianBlur(5)))

    # Composite sandstone spires & oasis palms/cacti along midground dunes
    dune_props = [
        ("prop_dune_0", 72, 242, 0.74, False),
        ("prop_dune_1", 175, 248, 0.56, False),
        ("prop_dune_0", 285, 224, 0.42, True),
        ("prop_dune_1", 705, 232, 0.48, True),
        ("prop_dune_0", 815, 244, 0.65, False),
        ("prop_dune_1", 915, 252, 0.68, True),
    ]
    for pname, px_c, py_b, sc, flp in dune_props:
        sp = props[pname].copy()
        if flp:
            sp = sp.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        sw, sh = max(8, int(sp.width * sc)), max(8, int(sp.height * sc))
        sp = sp.resize((sw, sh), Image.Resampling.LANCZOS)
        tint = Image.new("RGBA", sp.size, (220, 165, 105, 48))
        _, _, _, a_ch = sp.split()
        blended = Image.alpha_composite(sp, tint)
        blended.putalpha(a_ch)
        dune_rgba.alpha_composite(blended, (px_c - sw // 2, py_b - sh))

    county_dune = dune_rgba.convert("RGB")
    sz = save_webp(county_dune, "county_dune", quality=82)
    print(f"  {'county_dune':16s} -> 960x400 synthesized ({sz/1024:.1f} KB)")
    return {"county_fen": county_fen, "county_ash": county_ash, "county_dune": county_dune}


def make_spell_icons(sprites: dict):
    print("Rendering jewel-toned spell icons (112x112)...")
    S = 224
    cx = cy = S // 2

    def make_bg(c_center, c_edge):
        bg = Image.new("RGBA", (S, S), c_edge + (255,))
        px = bg.load()
        for y in range(S):
            for x in range(S):
                d = min(1.0, math.hypot(x - cx, y - cy) / (S * 0.65))
                c = lerp_c(c_center, c_edge, d ** 1.15)
                px[x, y] = c + (255,)
        return bg

    def finish(im: Image.Image, name: str):
        # Subtle dark inner frame shadow so icon pops inside HUD/cards
        fr = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        fd = ImageDraw.Draw(fr)
        fd.rectangle((0, 0, S - 1, S - 1), outline=(14, 11, 20, 220), width=6)
        fd.rectangle((5, 5, S - 6, S - 6), outline=(255, 224, 150, 55), width=2)
        im = Image.alpha_composite(im, fr).resize((112, 112), Image.Resampling.LANCZOS)
        sz = save_webp(im, name, quality=88)
        print(f"  {name:16s} -> 112x112 ({sz/1024:.1f} KB)")
        return im

    icons = {}

    # 1. icon_starfall: Blazing meteors streaking diagonally through indigo-night sky
    im = make_bg((58, 28, 72), (14, 11, 28))
    rng = random.Random(7)
    sd = ImageDraw.Draw(im)
    for _ in range(28):
        sx, sy = rng.randint(10, S - 10), rng.randint(10, S - 10)
        sd.ellipse((sx - 1, sy - 1, sx + 1, sy + 1), fill=(255, 232, 175, 170))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    meteors = [(146, 128, 24), (72, 162, 17), (168, 174, 14)]
    for mx, my, mr in meteors:
        gd.polygon([(mx + 70, my - 95), (mx + mr * 0.7, my - mr * 0.7), (mx - mr * 0.7, my + mr * 0.7)], fill=(255, 110, 25, 220))
        gd.ellipse((mx - mr * 1.4, my - mr * 1.4, mx + mr * 1.4, my + mr * 1.4), fill=(255, 145, 40, 210))
    im = Image.alpha_composite(im, glow.filter(ImageFilter.GaussianBlur(10)))
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    for mx, my, mr in meteors:
        fd.polygon([(mx + 64, my - 88), (mx + mr * 0.55, my - mr * 0.55), (mx - mr * 0.55, my + mr * 0.55)], fill=(255, 165, 52, 230))
        fd.polygon([(mx + 44, my - 60), (mx + mr * 0.3, my - mr * 0.3), (mx - mr * 0.3, my + mr * 0.3)], fill=(255, 228, 145, 240))
        fd.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=(255, 140, 35, 255), outline=(45, 15, 10, 255), width=3)
        fd.ellipse((mx - mr * 0.55, my - mr * 0.55, mx + mr * 0.45, my + mr * 0.45), fill=(255, 244, 188, 255))
    icons["icon_starfall"] = finish(Image.alpha_composite(im, fg), "icon_starfall")

    # 2. icon_flamering: Vortex of roaring flames using cropped campfire flame accents
    im = make_bg((86, 22, 14), (18, 10, 16))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((28, 28, S - 28, S - 28), outline=(255, 95, 20, 230), width=26)
    im = Image.alpha_composite(im, glow.filter(ImageFilter.GaussianBlur(12)))
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    # Overlapping flame tongues around ring
    for i in range(16):
        a = i / 16.0 * math.tau
        tx, ty = cx + math.cos(a) * 66, cy + math.sin(a) * 66
        a2 = a + 0.52
        tip_x, tip_y = cx + math.cos(a2) * 86, cy + math.sin(a2) * 86
        p1x, p1y = cx + math.cos(a - 0.28) * 52, cy + math.sin(a - 0.28) * 52
        p2x, p2y = cx + math.cos(a + 0.28) * 52, cy + math.sin(a + 0.28) * 52
        fd.polygon([(p1x, p1y), (tip_x, tip_y), (p2x, p2y)], fill=(235, 72, 22, 245), outline=(40, 12, 8, 230))
        mid_x, mid_y = cx + math.cos(a + 0.32) * 70, cy + math.sin(a + 0.32) * 70
        fd.polygon([(tx, ty), (mid_x, mid_y), (p2x, p2y)], fill=(255, 198, 72, 240))
    fd.ellipse((54, 54, S - 54, S - 54), outline=(255, 234, 140, 235), width=7)
    fd.ellipse((74, 74, S - 74, S - 74), fill=(36, 12, 14, 210))
    icons["icon_flamering"] = finish(Image.alpha_composite(im, fg), "icon_flamering")

    # 3. icon_nova: Radiant icy-cyan snowflake starburst shockwave
    im = make_bg((22, 72, 118), (10, 18, 38))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((34, 34, S - 34, S - 34), outline=(90, 215, 255, 220), width=18)
    gd.ellipse((76, 76, S - 76, S - 76), fill=(150, 240, 255, 230))
    im = Image.alpha_composite(im, glow.filter(ImageFilter.GaussianBlur(12)))
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    fd.ellipse((34, 34, S - 34, S - 34), outline=(115, 225, 255, 180), width=4)
    for i in range(8):
        a = i / 8.0 * math.tau
        L = 86 if i % 2 == 0 else 64
        x1, y1 = cx + math.cos(a) * L, cy + math.sin(a) * L
        px, py = -math.sin(a) * 11, math.cos(a) * 11
        fd.polygon([(cx + px, cy + py), (x1, y1), (cx - px, cy - py)], fill=(120, 228, 255, 245), outline=(14, 34, 62, 255))
        if i % 2 == 0:
            bx, by = cx + math.cos(a) * 52, cy + math.sin(a) * 52
            for sgn in (-1, 1):
                ba = a + sgn * 0.65
                fd.line([(bx, by), (bx + math.cos(ba) * 24, by + math.sin(ba) * 24)], fill=(225, 250, 255, 245), width=5)
    fd.ellipse((cx - 18, cy - 18, cx + 18, cy + 18), fill=(230, 252, 255, 255), outline=(20, 58, 92, 255), width=3)
    icons["icon_nova"] = finish(Image.alpha_composite(im, fg), "icon_nova")

    # 4. icon_icicle: Fan of gleaming razor-sharp ice spears (incorporating Rime Spire crystal!)
    im = make_bg((26, 60, 96), (12, 16, 32))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((44, 44, S - 44, S - 44), fill=(95, 210, 255, 140))
    im = Image.alpha_composite(im, glow.filter(ImageFilter.GaussianBlur(14)))
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    for ang, ln, wd in [(-0.46, 130, 14), (-0.22, 150, 17), (0.02, 166, 20), (0.26, 148, 17), (0.48, 128, 14)]:
        ca, sa = math.cos(ang - 0.55), math.sin(ang - 0.55)
        ox, oy = cx - ca * 56, cy - sa * 56 + 22
        tx, ty = ox + ca * ln, oy + sa * ln
        nx, ny = -sa * wd, ca * wd
        fd.polygon([(ox, oy), (ox + ca * 28 + nx, oy + sa * 28 + ny), (tx, ty), (ox + ca * 28 - nx, oy + sa * 28 - ny)],
                   fill=(102, 212, 255, 245), outline=(14, 30, 54, 255))
        fd.polygon([(ox + ca * 14, oy + sa * 14), (ox + ca * 30 - nx * 0.7, oy + sa * 30 - ny * 0.7), (tx, ty)],
                   fill=(228, 250, 255, 245))
    icons["icon_icicle"] = finish(Image.alpha_composite(im, fg), "icon_icicle")

    # 5. icon_thorns: Circular emerald-gold briar vine wreath with razor thorns
    im = make_bg((26, 66, 34), (10, 20, 14))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((38, 38, S - 38, S - 38), outline=(120, 235, 85, 190), width=20)
    im = Image.alpha_composite(im, glow.filter(ImageFilter.GaussianBlur(10)))
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    # Draw thorn spikes sticking out from coiled briar ring
    for i in range(14):
        a = i / 14.0 * math.tau
        bx, by = cx + math.cos(a) * 62, cy + math.sin(a) * 62
        tx, ty = cx + math.cos(a + 0.14) * 94, cy + math.sin(a + 0.14) * 94
        p1x, p1y = cx + math.cos(a - 0.16) * 58, cy + math.sin(a - 0.16) * 58
        p2x, p2y = cx + math.cos(a + 0.16) * 58, cy + math.sin(a + 0.16) * 58
        fd.polygon([(p1x, p1y), (tx, ty), (p2x, p2y)], fill=(155, 230, 88, 255), outline=(18, 38, 16, 255))
    fd.ellipse((46, 46, S - 46, S - 46), outline=(24, 54, 22, 255), width=22)
    fd.ellipse((48, 48, S - 48, S - 48), outline=(92, 168, 62, 255), width=14)
    fd.ellipse((52, 52, S - 52, S - 52), outline=(182, 245, 118, 220), width=5)
    icons["icon_thorns"] = finish(Image.alpha_composite(im, fg), "icon_thorns")

    # 6. icon_mend: Luminous emerald healing crystal/leaf aura (using Bloom Spire emerald crystal!)
    im = make_bg((32, 78, 42), (10, 24, 18))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((38, 38, S - 38, S - 38), fill=(115, 245, 120, 175))
    im = Image.alpha_composite(im, glow.filter(ImageFilter.GaussianBlur(16)))
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    # Leaf / chalice cradle + bright emerald healing gem + floating light motes
    for sgn in (-1, 1):
        fd.polygon([(cx, cy + 72), (cx + sgn * 64, cy + 16), (cx + sgn * 54, cy - 36), (cx + sgn * 18, cy + 28)],
                   fill=(72, 152, 58, 250), outline=(16, 36, 18, 255))
        fd.line([(cx + sgn * 12, cy + 48), (cx + sgn * 48, cy - 12)], fill=(175, 242, 115, 230), width=4)
    # Central luminous emerald crystal
    fd.polygon([(cx, cy - 66), (cx + 38, cy - 8), (cx, cy + 56), (cx - 38, cy - 8)],
               fill=(88, 228, 126, 255), outline=(16, 44, 24, 255))
    fd.polygon([(cx, cy - 60), (cx + 18, cy - 8), (cx, cy + 48), (cx - 12, cy - 10)],
               fill=(178, 255, 192, 245))
    fd.polygon([(cx, cy - 50), (cx - 26, cy - 8), (cx - 6, cy - 8)],
               fill=(235, 255, 240, 235))
    # Plus rising golden healing motes
    for mx, my, mr in [(54, 62, 5), (170, 56, 5), (64, 150, 4), (166, 146, 4), (112, 30, 5)]:
        fd.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=(235, 255, 165, 240))
    icons["icon_mend"] = finish(Image.alpha_composite(im, fg), "icon_mend")

    return icons


def build_contact_sheet(all_sprites: dict, portraits: dict, tiles: dict, panos: dict, icons: dict):
    print("Building QA contact sheet...")
    W = 1520
    # Compute rows
    items = list(all_sprites.items())
    cols = 8
    cell_w, cell_h = 180, 175
    sprite_rows = (len(items) + cols - 1) // cols
    H = 90 + sprite_rows * cell_h + 220 + 280 + 260
    sheet = Image.new("RGBA", (W, H), (22, 20, 30, 255))
    draw = ImageDraw.Draw(sheet)

    # Top title
    draw.text((24, 18), "FLAGGER ASSET QA CONTACT SHEET (Checkered + Dark Olive Backgrounds)", fill=(255, 224, 150, 255))

    y_off = 55
    for idx, (name, sp) in enumerate(items):
        r, c = divmod(idx, cols)
        x0 = 24 + c * (cell_w + 6)
        y0 = y_off + r * cell_h
        # Draw split background: left half checkerboard (exposes dark/light halos!), right half dark olive
        for yy in range(y0, y0 + 136, 12):
            for xx in range(x0, x0 + cell_w // 2, 12):
                col = (155, 155, 165, 255) if ((xx // 12 + yy // 12) % 2 == 0) else (105, 105, 115, 255)
                draw.rectangle((xx, yy, min(xx + 11, x0 + cell_w // 2 - 1), min(yy + 11, y0 + 135)), fill=col)
        draw.rectangle((x0 + cell_w // 2, y0, x0 + cell_w, y0 + 135), fill=(48, 66, 42, 255))
        draw.rectangle((x0, y0, x0 + cell_w, y0 + 135), outline=(85, 70, 50, 255))
        # Fit sprite inside 170x126
        sw, sh = sp.size
        sc = min(168 / sw, 124 / sh, 1.0)
        dw, dh = max(1, int(sw * sc)), max(1, int(sh * sc))
        vis = sp.resize((dw, dh), Image.Resampling.LANCZOS)
        sheet.alpha_composite(vis, (x0 + (cell_w - dw) // 2, y0 + 130 - dh))
        draw.text((x0 + 4, y0 + 140), f"{name} ({sw}x{sh})", fill=(235, 225, 205, 255))

    # Row: Portraits + Spell Icons
    py = y_off + sprite_rows * cell_h + 18
    draw.text((24, py), "HERO PORTRAITS (144x144) & SPELL ICONS (112x112)", fill=(255, 224, 150, 255))
    py += 24
    x_cur = 24
    for name, p in portraits.items():
        sheet.alpha_composite(p.convert("RGBA"), (x_cur, py))
        draw.text((x_cur, py + 148), name, fill=(235, 225, 205, 255))
        x_cur += 160
    for name, ic in icons.items():
        sheet.alpha_composite(ic, (x_cur, py + 16))
        draw.text((x_cur, py + 134), name, fill=(235, 225, 205, 255))
        x_cur += 126

    # Row: 2x2 tiled previews of seamless ground tiles
    ty = py + 185
    draw.text((24, ty), "SEAMLESS GROUND TILES (2x2 TILED CHECK)", fill=(255, 224, 150, 255))
    ty += 24
    x_cur = 24
    for name, tl in tiles.items():
        sm = tl.resize((120, 120), Image.Resampling.LANCZOS)
        grid = Image.new("RGBA", (240, 240))
        for gx in (0, 120):
            for gy in (0, 120):
                grid.paste(sm.convert("RGBA"), (gx, gy))
        sheet.alpha_composite(grid, (x_cur, ty))
        draw.text((x_cur, ty + 244), f"{name} (2x2)", fill=(235, 225, 205, 255))
        x_cur += 270

    # Row: County Panoramas
    cy = ty + 275
    draw.text((24, cy), "COUNTY PANORAMAS (county_fen, county_ash, county_dune)", fill=(255, 224, 150, 255))
    cy += 24
    x_cur = 24
    for name, pn in panos.items():
        sm = pn.resize((480, 200), Image.Resampling.LANCZOS).convert("RGBA")
        sheet.alpha_composite(sm, (x_cur, cy))
        draw.text((x_cur, cy + 206), name, fill=(235, 225, 205, 255))
        x_cur += 495

    out_path = os.path.join(SCRATCH, "contact_sheet.png")
    sheet.convert("RGB").save(out_path, format="PNG")
    print(f"Saved contact sheet: {out_path} ({sheet.size})")


def main():
    all_sprites = {}

    print("Extracting heroes...")
    all_sprites.update(extract_grid_sprites("heroes_sheet.jpg", "green", 3, 1, [
        ("h_keeper", 128), ("h_spear", 128), ("h_piper", 128),
    ]))

    print("Extracting troops...")
    all_sprites.update(extract_grid_sprites("troops_sheet.jpg", "magenta", 3, 2, [
        ("t_slinger", 112), ("t_shield", 112), ("t_witch", 112),
        ("t_hound", 112), ("t_owl", 112), ("t_moss", 112),
    ]))

    print("Extracting enemies + horde banner...")
    all_sprites.update(extract_grid_sprites("enemies_sheet.jpg", "magenta", 3, 2, [
        ("e_runner", 112), ("e_swarm", 112), ("e_brute", 112),
        ("e_shooter", 112), ("e_charger", 112), ("horde", 112),
    ]))

    print("Extracting bosses...")
    all_sprites.update(extract_grid_sprites("bosses_sheet.jpg", "magenta", 3, 2, [
        ("mini_fen", 160), ("mini_ash", 160), ("mini_dune", 160),
        ("boss_fen", 224), ("boss_ash", 224), ("boss_dune", 224),
    ]))

    print("Extracting POIs...")
    all_sprites.update(extract_grid_sprites("pois_sheet.jpg", "magenta", 3, 2, [
        ("poi_chest", 128), ("poi_chestO", 128), ("poi_shrine", 128),
        ("poi_cage", 128), ("poi_well", 128), ("poi_campfire", 128),
    ]))

    print("Extracting biome props...")
    all_sprites.update(extract_grid_sprites("props_sheet.jpg", "magenta", 3, 2, [
        ("prop_fen_0", 176), ("prop_fen_1", 176), ("prop_ash_0", 176),
        ("prop_ash_1", 176), ("prop_dune_0", 176), ("prop_dune_1", 176),
    ]))

    print("Extracting buildings A...")
    all_sprites.update(extract_grid_sprites("buildings_sheet_a.jpg", "magenta", 3, 2, [
        ("b_ruin", 168), ("b_hall", 168), ("b_forge", 168),
        ("b_yard", 168), ("b_barracks", 168), ("b_muster", 168),
    ]))

    print("Extracting buildings B...")
    all_sprites.update(extract_grid_sprites("buildings_sheet_b.jpg", "magenta", 3, 2, [
        ("b_sp_ember", 168), ("b_sp_rime", 168), ("b_sp_bloom", 168),
        ("b_bank", 168), ("b_library", 168), ("b_granary", 168),
    ]))

    portraits = process_portraits()

    print("Processing seamless ground tiles...")
    tiles = {
        "ground_fen": make_seamless_tile("ground_fen.jpg", "ground_fen", 384),
        "ground_ash": make_seamless_tile("ground_ash.jpg", "ground_ash", 384),
        "ground_dune": make_seamless_tile("ground_dune.jpg", "ground_dune", 384),
    }

    panos = process_panoramas(tiles, all_sprites)
    icons = make_spell_icons(all_sprites)

    build_contact_sheet(all_sprites, portraits, tiles, panos, icons)

    total_bytes = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".webp"))
    print(f"\nDone! Total processed WebP assets: {len(os.listdir(OUT))} files, {total_bytes / 1024:.1f} KB raw WebP")


if __name__ == "__main__":
    main()
