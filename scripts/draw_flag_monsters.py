#!/usr/bin/env python3
"""
Hand-craft 21 pixel-art Country Flag Monsters + 18 crisp pixel-art National Flags
in the chunky dark-outline style of Wielders of the Essence.
Every output sprite has strict binary alpha (0/255), crisp 1px #140f18 4-connected
outlines, and is saved as lossless WebP in assets/processed/.
"""

import math
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "processed")
os.makedirs(OUT, exist_ok=True)

OUTLINE = (20, 15, 24, 255)  # #140f18


def hx(s: str):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), 255)


class Pix:
    """Tiny integer pixel-art canvas with crisp raster primitives & 1px outline pass."""

    def __init__(self, w: int, h: int):
        self.w = w
        self.h = h
        self.grid = [[None] * w for _ in range(h)]

    def set(self, x: int, y: int, col):
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h:
            self.grid[iy][ix] = hx(col) if isinstance(col, str) else col

    def get(self, x: int, y: int):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.grid[y][x]
        return None

    def rect(self, x: int, y: int, w: int, h: int, col):
        c = hx(col) if isinstance(col, str) else col
        x0, y0 = int(round(x)), int(round(y))
        for yy in range(y0, y0 + int(round(h))):
            for xx in range(x0, x0 + int(round(w))):
                if 0 <= xx < self.w and 0 <= yy < self.h:
                    self.grid[yy][xx] = c

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, col, hi=None, lo=None):
        c = hx(col) if isinstance(col, str) else col
        ch = hx(hi) if isinstance(hi, str) else hi
        cl = hx(lo) if isinstance(lo, str) else lo
        x0, x1 = int(math.floor(cx - rx - 1)), int(math.ceil(cx + rx + 1))
        y0, y1 = int(math.floor(cy - ry - 1)), int(math.ceil(cy + ry + 1))
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if not (0 <= x < self.w and 0 <= y < self.h):
                    continue
                dx = (x - cx) / max(0.5, rx)
                dy = (y - cy) / max(0.5, ry)
                if dx * dx + dy * dy <= 1.0:
                    if ch and dx + dy < -0.45:
                        self.grid[y][x] = ch
                    elif cl and dx + dy > 0.55:
                        self.grid[y][x] = cl
                    else:
                        self.grid[y][x] = c

    def circle(self, cx: float, cy: float, r: float, col, hi=None, lo=None):
        self.ellipse(cx, cy, r, r, col, hi, lo)

    def line(self, x0: float, y0: float, x1: float, y1: float, col, thick: int = 1):
        c = hx(col) if isinstance(col, str) else col
        steps = max(1, int(math.ceil(max(abs(x1 - x0), abs(y1 - y0)) * 2)))
        for i in range(steps + 1):
            t = i / steps
            px = int(round(x0 + (x1 - x0) * t))
            py = int(round(y0 + (y1 - y0) * t))
            if thick <= 1:
                self.set(px, py, c)
            else:
                r = thick // 2
                for oy in range(-r, r + 1):
                    for ox in range(-r, r + 1):
                        if ox * ox + oy * oy <= r * r + 0.5:
                            self.set(px + ox, py + oy, c)

    def tri(self, x0, y0, x1, y1, x2, y2, col):
        c = hx(col) if isinstance(col, str) else col
        minx = max(0, int(math.floor(min(x0, x1, x2))))
        maxx = min(self.w - 1, int(math.ceil(max(x0, x1, x2))))
        miny = max(0, int(math.floor(min(y0, y1, y2))))
        maxy = min(self.h - 1, int(math.ceil(max(y0, y1, y2))))
        def sign(px, py, ax, ay, bx, by):
            return (px - bx) * (ay - by) - (ax - bx) * (py - by)
        for y in range(miny, maxy + 1):
            for x in range(minx, maxx + 1):
                d1 = sign(x, y, x0, y0, x1, y1)
                d2 = sign(x, y, x1, y1, x2, y2)
                d3 = sign(x, y, x2, y2, x0, y0)
                has_neg = (d1 < 0) or (d2 < 0) or (d3 < 0)
                has_pos = (d1 > 0) or (d2 > 0) or (d3 > 0)
                if not (has_neg and has_pos):
                    self.grid[y][x] = c

    def draw_eye(self, x: int, y: int, col="#ffe066", glint="#ffffff"):
        self.set(x, y, col)
        self.set(x + 1, y, glint)

    def add_outline(self, col=OUTLINE):
        # Expand canvas by 1px on all sides if any opaque pixel touches border
        pad = 1
        nw, nh = self.w + 2, self.h + 2
        ng = [[None] * nw for _ in range(nh)]
        for y in range(self.h):
            for x in range(self.w):
                if self.grid[y][x] is not None:
                    ng[y + pad][x + pad] = self.grid[y][x]
        # Stamp 4-connected outline
        out = [row[:] for row in ng]
        for y in range(nh):
            for x in range(nw):
                if ng[y][x] is not None:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < nw and 0 <= ny < nh and ng[ny][nx] is not None:
                        out[y][x] = col
                        break
        self.w, self.h, self.grid = nw, nh, out

    def to_image(self, trim: bool = True) -> Image.Image:
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        px = im.load()
        for y in range(self.h):
            for x in range(self.w):
                v = self.grid[y][x]
                if v is not None:
                    px[x, y] = v
        if trim:
            bb = im.getbbox()
            if bb:
                crop = im.crop(bb)
                res = Image.new("RGBA", (crop.width + 2, crop.height + 2), (0, 0, 0, 0))
                res.paste(crop, (1, 1))
                return res
        return im


def save_sprite(p: Pix, name: str, outline: bool = True) -> Image.Image:
    if outline:
        p.add_outline(OUTLINE)
    im = p.to_image(trim=True)
    path = os.path.join(OUT, f"{name}.webp")
    im.save(path, format="WEBP", lossless=True, method=6)
    print(f"  {name:16s} -> {im.width:2d}x{im.height:2d} ({os.path.getsize(path)} B)")
    return im


# =========================================================================
# 18 NATIONAL PIXEL FLAGS (18x12 + 1px dark border -> 20x14)
# =========================================================================
def draw_flags():
    print("Drawing 18 crisp pixel-art national flags...")
    out = {}

    def mk(cc, draw_fn):
        p = Pix(18, 12)
        draw_fn(p)
        # Add 1px shaded border highlight inside flag edge before outline
        for x in range(18):
            if p.grid[0][x]:
                r, g, b, _ = p.grid[0][x]
                p.grid[0][x] = (min(255, r + 22), min(255, g + 22), min(255, b + 22), 255)
            if p.grid[11][x]:
                r, g, b, _ = p.grid[11][x]
                p.grid[11][x] = (max(0, r - 28), max(0, g - 28), max(0, b - 28), 255)
        out[f"flag_{cc}"] = save_sprite(p, f"flag_{cc}", outline=True)

    # 1. France
    def fr(p):
        p.rect(0, 0, 6, 12, "#1f47b8")
        p.rect(6, 0, 6, 12, "#f4f2eb")
        p.rect(12, 0, 6, 12, "#d82832")
    mk("fr", fr)

    # 2. Switzerland
    def ch(p):
        p.rect(0, 0, 18, 12, "#d8222a")
        p.rect(7, 2, 3, 8, "#f7f7f2")
        p.rect(5, 4, 7, 3, "#f7f7f2")
    mk("ch", ch)

    # 3. Czechia
    def cz(p):
        p.rect(0, 0, 18, 6, "#f4f2eb")
        p.rect(0, 6, 18, 6, "#d4222c")
        p.tri(0, 0, 9, 6, 0, 11, "#184696")
    mk("cz", cz)

    # 4. Italy
    def it(p):
        p.rect(0, 0, 6, 12, "#1a8c44")
        p.rect(6, 0, 6, 12, "#f4f2eb")
        p.rect(12, 0, 6, 12, "#d82832")
    mk("it", it)

    # 5. Norway
    def no(p):
        p.rect(0, 0, 18, 12, "#c81e2c")
        p.rect(5, 0, 4, 12, "#f4f2eb")
        p.rect(0, 4, 18, 4, "#f4f2eb")
        p.rect(6, 0, 2, 12, "#162e6e")
        p.rect(0, 5, 18, 2, "#162e6e")
    mk("no", no)

    # 6. Germany
    def de(p):
        p.rect(0, 0, 18, 4, "#1e1c22")
        p.rect(0, 4, 18, 4, "#d22228")
        p.rect(0, 8, 18, 4, "#f0c224")
    mk("de", de)

    # 7. United Kingdom
    def gb(p):
        p.rect(0, 0, 18, 12, "#152b6e")
        p.line(0, 0, 17, 11, "#f4f2eb", 2)
        p.line(17, 0, 0, 11, "#f4f2eb", 2)
        p.line(0, 0, 17, 11, "#d0222c", 1)
        p.line(17, 0, 0, 11, "#d0222c", 1)
        p.rect(7, 0, 4, 12, "#f4f2eb")
        p.rect(0, 4, 18, 4, "#f4f2eb")
        p.rect(8, 0, 2, 12, "#d0222c")
        p.rect(0, 5, 18, 2, "#d0222c")
    mk("gb", gb)

    # 8. Japan
    def jp(p):
        p.rect(0, 0, 18, 12, "#f4f2eb")
        p.circle(8.5, 5.5, 3.3, "#cc1e34")
    mk("jp", jp)

    # 9. China
    def cn(p):
        p.rect(0, 0, 18, 12, "#d22226")
        p.rect(3, 2, 3, 3, "#ffd438")
        p.set(4, 1, "#ffd438"); p.set(4, 5, "#ffd438"); p.set(2, 3, "#ffd438"); p.set(6, 3, "#ffd438")
        for sx, sy in [(8, 1), (9, 3), (9, 5), (8, 6)]:
            p.set(sx, sy, "#ffd438")
    mk("cn", cn)

    # 10. South Korea
    def kr(p):
        p.rect(0, 0, 18, 12, "#f4f2eb")
        p.circle(8.5, 5.5, 3.0, "#1c4eb8")
        for y in range(2, 6):
            for x in range(5, 13):
                if (x - 8.5)**2 + (y - 5.5)**2 <= 9.0:
                    p.set(x, y, "#d2222e")
        # corner trigrams
        for bx, by in [(2, 2), (14, 2), (2, 8), (14, 8)]:
            p.rect(bx, by, 2, 2, "#221e28")
    mk("kr", kr)

    # 11. India
    def ind(p):
        p.rect(0, 0, 18, 4, "#f08624")
        p.rect(0, 4, 18, 4, "#f4f2eb")
        p.rect(0, 8, 18, 4, "#1e823c")
        p.circle(8.5, 5.5, 1.5, "#1b3688")
        p.set(8, 5, "#f4f2eb")
    mk("in", ind)

    # 12. Mongolia
    def mn(p):
        p.rect(0, 0, 6, 12, "#c8222c")
        p.rect(6, 0, 6, 12, "#1c62a8")
        p.rect(12, 0, 6, 12, "#c8222c")
        p.rect(2, 3, 2, 6, "#f2c428")
        p.set(2, 2, "#f2c428")
    mk("mn", mn)

    # 13. Egypt
    def eg(p):
        p.rect(0, 0, 18, 4, "#cc1e28")
        p.rect(0, 4, 18, 4, "#f4f2eb")
        p.rect(0, 8, 18, 4, "#1e1c22")
        p.rect(8, 5, 2, 2, "#d8a424")
        p.set(7, 5, "#d8a424"); p.set(10, 5, "#d8a424")
    mk("eg", eg)

    # 14. Brazil
    def br(p):
        p.rect(0, 0, 18, 12, "#1e8c3e")
        # diamond
        for dy in range(-4, 5):
            w = 7 - abs(dy) * 1.6
            p.rect(9 - w, 6 + dy, w * 2, 1, "#f2ce26")
        p.circle(8.5, 5.5, 2.5, "#1a3688")
        p.line(7, 5, 10, 6, "#f4f2eb")
    mk("br", br)

    # 15. Greece
    def gr(p):
        for y in range(12):
            col = "#1c5cb8" if (y * 9 // 12) % 2 == 0 else "#f4f2eb"
            p.rect(0, y, 18, 1, col)
        p.rect(0, 0, 7, 7, "#1c5cb8")
        p.rect(3, 0, 1, 7, "#f4f2eb")
        p.rect(0, 3, 7, 1, "#f4f2eb")
    mk("gr", gr)

    # 16. Mexico
    def mx(p):
        p.rect(0, 0, 6, 12, "#1c7c44")
        p.rect(6, 0, 6, 12, "#f4f2eb")
        p.rect(12, 0, 6, 12, "#cc222a")
        p.rect(8, 5, 2, 2, "#7e5428")
        p.set(8, 4, "#a67638")
    mk("mx", mx)

    # 17. Australia
    def au(p):
        p.rect(0, 0, 18, 12, "#142668")
        # Union Jack canton
        p.rect(0, 0, 8, 6, "#1a3488")
        p.rect(3, 0, 2, 6, "#f4f2eb")
        p.rect(0, 2, 8, 2, "#f4f2eb")
        p.rect(3, 0, 1, 6, "#d4242a")
        p.rect(0, 2, 8, 1, "#d4242a")
        # Commonwealth & Southern Cross stars
        for sx, sy in [(4, 9), (13, 2), (11, 5), (15, 5), (13, 8), (14, 10)]:
            p.set(sx, sy, "#f4f2eb")
    mk("au", au)

    # 18. Türkiye
    def tr(p):
        p.rect(0, 0, 18, 12, "#d81e28")
        p.circle(7, 5.5, 3.2, "#f4f2eb")
        p.circle(8.2, 5.5, 2.5, "#d81e28")
        p.rect(11, 5, 2, 2, "#f4f2eb")
        p.set(12, 4, "#f4f2eb"); p.set(12, 7, "#f4f2eb"); p.set(13, 6, "#f4f2eb")
    mk("tr", tr)

    return out


# =========================================================================
# 21 COUNTRY FLAG MONSTERS
# =========================================================================
def draw_monsters():
    print("Drawing 21 pixel-art Country Flag Monsters...")
    out = {}

    # ----- MARSHMOOR (OLD EUROPE) -----

    # 1. France: Baguette Duelist (runner, 26x26)
    def m_fen_runner():
        p = Pix(26, 26)
        # Fluttering Tricolore cape behind
        p.rect(2, 11, 3, 10, "#1f47b8"); p.rect(5, 11, 3, 10, "#f4f2eb"); p.rect(8, 11, 2, 10, "#d82832")
        p.line(1, 13, 3, 19, "#163594")
        # Legs & boots
        p.rect(9, 20, 2, 4, "#2c221c"); p.rect(13, 20, 3, 4, "#2c221c")
        # Striped Breton shirt & body
        p.ellipse(12, 16, 4.2, 4.2, "#f4f2eb", "#ffffff", "#c8c2b4")
        for sy in (14, 16, 18):
            p.rect(9, sy, 6, 1, "#223468")
        p.rect(9, 17, 6, 1, "#8c242c")  # sash
        # Face & fierce grin
        p.ellipse(12, 9, 3.5, 3.2, "#f2c69c", "#ffe0be", "#c9966b")
        p.draw_eye(11, 8, "#18141c", "#ffffff")
        p.draw_eye(14, 8, "#18141c", "#ffffff")
        p.rect(12, 10, 2, 1, "#3a2218")  # thin curling mustache
        # Black French beret + red feather
        p.ellipse(11, 5, 5.2, 2.2, "#24222c", "#3e3c4c", "#141218")
        p.line(7, 4, 4, 2, "#e83440")
        # Extended arm + golden crusty BAGUETTE rapier!
        p.rect(15, 14, 3, 2, "#f2c69c")
        p.line(16, 15, 24, 11, "#d98c2b", 2)
        p.line(17, 14, 24, 10, "#f7c966", 1)
        for sx, sy in [(18, 14), (20, 13), (22, 12)]:
            p.set(sx, sy, "#8c4b14")  # baguette crust slashes
        return save_sprite(p, "e_fen_runner")
    out["e_fen_runner"] = m_fen_runner()

    # 2. Switzerland: Clockwork Wasps (swarm, 28x24)
    def m_fen_swarm():
        p = Pix(28, 24)
        def wasp(cx, cy, sc=1):
            # brass gear wings
            p.ellipse(cx - 2, cy - 3, 2.2 * sc, 1.8 * sc, "#e6b842", "#ffe588", "#9e721a")
            p.ellipse(cx + 1, cy - 3, 1.8 * sc, 1.5 * sc, "#e6b842", "#ffe588", "#9e721a")
            # red Swiss abdomen + white cross!
            p.ellipse(cx - 2, cy + 1, 3.2 * sc, 2.4 * sc, "#d8222a", "#ff5258", "#8e1018")
            p.rect(cx - 3, cy + 1, 3, 1, "#ffffff")
            p.rect(cx - 2, cy, 1, 3, "#ffffff")
            # thorax & head
            p.circle(cx + 2, cy, 2.0 * sc, "#2e2a34", "#544e60")
            p.set(cx + 3, cy - 1, "#ffe066")
            p.line(cx - 5, cy + 2, cx - 7, cy + 3, "#ffd452")  # brass stinger
        wasp(7, 7, 0.9)
        wasp(20, 7, 0.9)
        wasp(14, 16, 1.1)
        return save_sprite(p, "e_fen_swarm")
    out["e_fen_swarm"] = m_fen_swarm()

    # 3. Czechia: Hussite Wagon-Golem (brute, 34x34)
    def m_fen_brute():
        p = Pix(34, 34)
        # Heavy wooden wheel boots & legs
        p.circle(11, 29, 3.2, "#6c4828", "#9a6c3c", "#422a14")
        p.circle(22, 29, 3.2, "#6c4828", "#9a6c3c", "#422a14")
        p.set(11, 29, "#a8b4c4"); p.set(22, 29, "#a8b4c4")
        # Hulking iron-bound oak torso
        p.ellipse(16, 19, 8.5, 8.5, "#785230", "#9e7044", "#482e18")
        p.rect(8, 15, 16, 2, "#586272")
        p.rect(8, 22, 16, 2, "#586272")
        # Steel kettle helm head & glowing eyes
        p.ellipse(16, 8, 5.5, 4.5, "#6c7686", "#a8b6c8", "#3e4652")
        p.ellipse(16, 6, 7.5, 1.8, "#808c9e", "#c0cee0")  # kettle brim
        p.rect(12, 9, 8, 2, "#1c1820")
        p.draw_eye(13, 9, "#ff9638"); p.draw_eye(17, 9, "#ff9638")
        # Left hand raising spiked Hussite morning-star flail
        p.line(7, 18, 4, 9, "#6a4828", 2)
        p.line(4, 9, 7, 4, "#96a2b4", 1)
        p.circle(7, 4, 2.5, "#566070", "#98a6b8", "#2c323e")
        p.set(7, 1, "#d8e4f4"); p.set(10, 4, "#d8e4f4"); p.set(5, 6, "#d8e4f4")
        # Giant Czech Flag Pavise Shield on right!
        p.rect(20, 12, 12, 17, "#c89b3c")  # gold lion border
        p.rect(21, 13, 10, 7, "#f4f2eb")   # white top
        p.rect(21, 20, 10, 8, "#d4222c")   # red bottom
        p.tri(21, 13, 26, 20, 21, 27, "#184696")  # blue Czech wedge
        p.set(22, 19, "#ffd95e"); p.set(23, 20, "#ffd95e")
        return save_sprite(p, "e_fen_brute")
    out["e_fen_brute"] = m_fen_brute()

    # 4. Italy: Aquila Signifer (shooter, 28x30)
    def m_fen_shooter():
        p = Pix(28, 30)
        # Italian tricolor mantle behind
        p.rect(5, 12, 3, 14, "#1a8c44"); p.rect(8, 12, 3, 14, "#f4f2eb"); p.rect(11, 12, 2, 14, "#d82832")
        # Sandals & tunic
        p.rect(10, 24, 2, 4, "#7a4e28"); p.rect(15, 24, 2, 4, "#7a4e28")
        p.rect(9, 13, 9, 11, "#b8242c")
        p.rect(10, 13, 7, 7, "#c89b44")  # bronze lorica cuirass
        p.rect(11, 15, 5, 3, "#e8c064")
        # Roman helmet + tall crimson crest
        p.ellipse(13, 4, 4.5, 2.5, "#d8222c", "#ff585c", "#8c1018")
        p.circle(13, 9, 3.6, "#c2923c", "#f2ca6e", "#7c5a1c")
        p.rect(11, 9, 5, 2, "#f0c298")
        p.draw_eye(12, 9, "#18141c")
        p.draw_eye(14, 9, "#18141c")
        # Tall Golden Roman Aquila Eagle Standard on right!
        p.line(21, 27, 21, 7, "#825424", 2)
        p.rect(18, 8, 7, 2, "#ffd95e")
        p.tri(18, 5, 21, 8, 24, 5, "#f4be36")  # eagle wings
        p.circle(21, 5, 1.8, "#ffe985")
        p.set(22, 4, "#ffffff")  # glowing orb glint
        return save_sprite(p, "e_fen_shooter")
    out["e_fen_shooter"] = m_fen_shooter()

    # 5. Norway: Viking Boar Raider (charger, 32x26)
    def m_fen_charger():
        p = Pix(32, 26)
        # Running hooves
        p.rect(6, 21, 3, 4, "#2e2420"); p.rect(12, 21, 3, 4, "#2e2420")
        p.rect(20, 21, 3, 4, "#2e2420"); p.rect(25, 20, 3, 4, "#2e2420")
        # Bristly dark-brown boar body
        p.ellipse(14, 15, 9.5, 6.2, "#5c4230", "#826048", "#38261a")
        p.line(7, 9, 17, 10, "#3a281c", 2)  # bristled spine
        # Boar head + gleaming tusks
        p.ellipse(23, 15, 5.2, 4.5, "#6b4d38", "#8f6a50", "#422c1e")
        p.rect(27, 15, 3, 3, "#d68a84")  # snout
        p.line(26, 18, 30, 15, "#f8f4e8", 2)  # ivory tusk!
        p.draw_eye(23, 13, "#ff6832")
        # Horned steel Viking helm!
        p.ellipse(22, 10, 4.2, 2.8, "#7e8a9c", "#b8c6d8", "#485260")
        p.line(18, 9, 16, 4, "#f4eee0", 2); p.line(24, 9, 26, 4, "#f4eee0", 2)
        # Strapped Norwegian Nordic-Cross round shield on flank!
        p.circle(13, 16, 5.6, "#c81e2c", "#e83440", "#8c101a")
        p.rect(11, 11, 3, 10, "#f4f2eb"); p.rect(8, 14, 10, 3, "#f4f2eb")
        p.rect(12, 11, 1, 10, "#162e6e"); p.rect(8, 15, 10, 1, "#162e6e")
        p.circle(12.5, 15.5, 1.3, "#c8b26a")
        return save_sprite(p, "e_fen_charger")
    out["e_fen_charger"] = m_fen_charger()

    # 6. Germany: Teutonic Pretzel-Knight (Champion mini_fen, 46x48)
    def m_fen_mini():
        p = Pix(46, 48)
        # Black-red-gold pennant fluttering behind
        p.line(10, 36, 10, 3, "#5a3c20", 2)
        p.rect(1, 4, 9, 3, "#201e24"); p.rect(1, 7, 9, 3, "#d22228"); p.rect(1, 10, 9, 3, "#f0c224")
        # Heavy greaves
        p.rect(15, 36, 5, 9, "#464e5c"); p.rect(24, 36, 5, 9, "#464e5c")
        p.rect(14, 43, 7, 3, "#2c323c"); p.rect(24, 43, 7, 3, "#2c323c")
        # Hulking armored chest + German Imperial tabard
        p.ellipse(22, 26, 10.5, 11, "#3a4250", "#6c788e", "#1e222a")
        p.rect(18, 19, 8, 18, "#f0c224")
        p.rect(19, 21, 6, 4, "#1e1c22"); p.rect(19, 25, 6, 4, "#d22228"); p.rect(19, 29, 6, 4, "#f0c224")
        p.ellipse(13, 20, 4.5, 4, "#4e586a", "#8896ac")
        p.ellipse(31, 20, 4.5, 4, "#4e586a", "#8896ac")
        # Horned Teutonic great-helm + glowing ember slit
        p.rect(17, 9, 10, 10, "#464e5e")
        p.rect(19, 9, 6, 3, "#8a98b0")
        p.rect(18, 13, 8, 2, "#141018")
        p.draw_eye(19, 13, "#ff8828"); p.draw_eye(23, 13, "#ff8828")
        p.line(17, 11, 12, 4, "#e6dcc8", 2); p.line(27, 11, 32, 4, "#e6dcc8", 2)
        p.set(12, 4, "#ffd458"); p.set(32, 4, "#ffd458")
        # Giant Golden PRETZEL-hilted Greatsword on right!
        p.line(35, 32, 41, 9, "#98a8c0", 3)
        p.line(36, 31, 41, 10, "#eef6ff", 1)
        # Pretzel crossguard!
        p.circle(32, 31, 3.4, "#d88a24", "#f8be4c", "#8c5210")
        p.circle(37, 33, 3.4, "#d88a24", "#f8be4c", "#8c5210")
        p.set(32, 31, "#1e1c22"); p.set(37, 33, "#1e1c22")
        p.rect(31, 28, 6, 2, "#ffe28a")
        return save_sprite(p, "mini_fen")
    out["mini_fen"] = m_fen_mini()

    # 7. United Kingdom: Britannia Dreadnought (Warlord boss_fen, 62x64)
    def m_fen_boss():
        p = Pix(62, 64)
        # Brass teapot smokestacks steaming on shoulders
        p.rect(13, 8, 5, 11, "#c89632"); p.rect(44, 8, 5, 11, "#c89632")
        p.rect(12, 7, 7, 2, "#f4cf6a"); p.rect(43, 7, 7, 2, "#f4cf6a")
        p.circle(14, 4, 2.5, "#cfd6e0"); p.circle(47, 4, 2.5, "#cfd6e0")
        # Heavy dreadnought legs
        p.rect(18, 48, 9, 13, "#22345e"); p.rect(35, 48, 9, 13, "#22345e")
        p.rect(16, 56, 12, 5, "#1a243e"); p.rect(34, 56, 12, 5, "#1a243e")
        # Redcoat armored pauldrons & cannon gauntlets
        p.ellipse(12, 26, 8, 8, "#c6222c", "#ef4a54", "#7e1218")
        p.ellipse(50, 26, 8, 8, "#c6222c", "#ef4a54", "#7e1218")
        p.rect(6, 33, 8, 12, "#464e5e"); p.rect(48, 33, 8, 12, "#464e5e")
        p.rect(4, 42, 10, 5, "#282e38"); p.rect(48, 42, 10, 5, "#282e38")  # cannon muzzles
        p.rect(7, 46, 3, 2, "#ff8a3d"); p.rect(52, 46, 3, 2, "#ff8a3d")
        # Towering UNION JACK torso armor!
        p.rect(18, 22, 26, 26, "#152b6e")
        p.line(18, 22, 43, 47, "#f4f2eb", 3); p.line(43, 22, 18, 47, "#f4f2eb", 3)
        p.line(18, 22, 43, 47, "#d0222c", 1); p.line(43, 22, 18, 47, "#d0222c", 1)
        p.rect(28, 22, 6, 26, "#f4f2eb"); p.rect(18, 32, 26, 6, "#f4f2eb")
        p.rect(29, 22, 4, 26, "#d0222c"); p.rect(18, 33, 26, 4, "#d0222c")
        # Gold trim & Royal Crowned Iron Head!
        p.rect(17, 21, 28, 2, "#e8b942"); p.rect(17, 47, 28, 2, "#e8b942")
        p.ellipse(31, 15, 7, 6, "#566276", "#8ea0b8", "#323a46")
        p.rect(26, 14, 10, 3, "#141018")
        p.draw_eye(27, 15, "#66e2ff"); p.draw_eye(33, 15, "#66e2ff")
        # St. Edward's Crown
        p.rect(24, 7, 14, 4, "#f4c842")
        p.rect(24, 4, 2, 4, "#ffd966"); p.rect(30, 3, 2, 5, "#ffd966"); p.rect(36, 4, 2, 4, "#ffd966")
        p.set(27, 8, "#d8222c"); p.set(31, 8, "#2278e8"); p.set(35, 8, "#d8222c")
        return save_sprite(p, "boss_fen")
    out["boss_fen"] = m_fen_boss()

    # ----- ASHWOOD (EMPIRES OF ASIA) -----

    # 8. Japan: Origami Blade-Crane (runner, 26x26)
    def m_ash_runner():
        p = Pix(26, 26)
        # Sharp folded white paper wings
        p.tri(2, 6, 13, 12, 8, 17, "#e2e4ea")
        p.tri(2, 6, 11, 11, 7, 12, "#ffffff")
        p.tri(14, 11, 24, 5, 19, 16, "#d4d8e2")
        p.tri(15, 11, 23, 6, 19, 11, "#ffffff")
        # Folded body & crimson Hinomaru sun disc!
        p.tri(6, 15, 19, 15, 13, 23, "#eceef4")
        p.tri(13, 15, 19, 15, 13, 23, "#c4c9d6")
        p.circle(12.5, 15.5, 3.0, "#cc1e34", "#f0364c", "#8e1020")
        # Neck & razor beak facing right
        p.tri(14, 13, 18, 6, 20, 12, "#ffffff")
        p.tri(17, 6, 25, 8, 18, 9, "#e6323e")
        p.draw_eye(18, 7, "#18141c")
        return save_sprite(p, "e_ash_runner")
    out["e_ash_runner"] = m_ash_runner()

    # 9. China: Star-Lantern Spirits (swarm, 28x24)
    def m_ash_swarm():
        p = Pix(28, 24)
        def lant(cx, cy):
            p.rect(cx - 2, cy - 5, 4, 1, "#ffd438")
            p.ellipse(cx, cy, 4.2, 4.5, "#d22226", "#ff4e46", "#8c1014")
            # golden star & mischievous eyes
            p.set(cx - 2, cy - 2, "#ffd438"); p.set(cx + 2, cy - 2, "#ffd438")
            p.draw_eye(cx - 2, cy, "#ffe678"); p.draw_eye(cx + 1, cy, "#ffe678")
            p.rect(cx - 2, cy + 4, 4, 1, "#ffd438")
            p.line(cx - 1, cy + 5, cx - 1, cy + 7, "#ffaa24"); p.line(cx + 1, cy + 5, cx + 1, cy + 7, "#ffaa24")
        lant(7, 8)
        lant(20, 7)
        lant(14, 15)
        return save_sprite(p, "e_ash_swarm")
    out["e_ash_swarm"] = m_ash_swarm()

    # 10. South Korea: Turtle-Ship Hulk (brute, 34x32)
    def m_ash_brute():
        p = Pix(34, 32)
        # Sturdy dark timber & bronze legs
        p.rect(9, 25, 4, 5, "#4c3622"); p.rect(20, 25, 4, 5, "#4c3622")
        # Spiked hexagonal Geobukseon turtle shell!
        p.ellipse(15, 16, 11, 9.5, "#6b5034", "#916e48", "#3e2b18")
        # Iron spikes along top shell ridge
        for sx in (8, 12, 16, 20):
            p.tri(sx - 1, 8, sx, 4, sx + 1, 8, "#aeb8c6")
        # Crisp white crest plate with Taegeuk red/blue emblem + 4 black trigrams!
        p.rect(9, 11, 12, 10, "#f4f2eb")
        p.circle(15, 16, 3.2, "#1c4eb8")
        p.ellipse(15, 14.8, 3.1, 1.8, "#d2222e")
        for tx, ty in [(10, 12), (19, 12), (10, 19), (19, 19)]:
            p.rect(tx, ty, 2, 1, "#1c1824")
        # Dragon-prow head projecting right with glowing breath!
        p.ellipse(27, 15, 4.5, 3.8, "#d8a428", "#ffda66", "#8c5e14")
        p.rect(28, 16, 4, 2, "#ff6832")
        p.draw_eye(27, 13, "#ffe87a")
        p.line(25, 11, 23, 8, "#ffd458")
        return save_sprite(p, "e_ash_brute")
    out["e_ash_brute"] = m_ash_brute()

    # 11. India: Chakra Mystic (shooter, 28x30)
    def m_ash_shooter():
        p = Pix(28, 30)
        # Saffron, white & green floating Mystic robes
        p.tri(6, 27, 13, 13, 20, 27, "#1e823c")
        p.rect(9, 17, 8, 5, "#f4f2eb")
        p.ellipse(13, 15, 5.2, 3.8, "#f08624", "#ffaa4c", "#b05610")
        # Face & beard
        p.circle(13, 10, 3.2, "#b87a52", "#d69870", "#7c4e30")
        p.rect(11, 11, 4, 3, "#e8e4dc")  # beard
        p.draw_eye(12, 9, "#ffe878")
        p.draw_eye(14, 9, "#ffe878")
        # Ornate saffron & gold turban with blue jewel
        p.ellipse(13, 6, 4.8, 3.0, "#f08624", "#ffd268", "#b25812")
        p.set(13, 5, "#36a2ff")
        # Floating glowing royal-blue Ashoka Chakra wheel on right!
        p.circle(22, 14, 4.8, "#1b44b8", "#58a4ff", "#0e2264")
        p.circle(22, 14, 3.0, "#14101c")
        p.circle(22, 14, 1.4, "#86d8ff")
        for a in range(8):
            ang = a * math.pi / 4
            p.line(22, 14, 22 + math.cos(ang) * 4, 14 + math.sin(ang) * 4, "#7cc8ff")
        return save_sprite(p, "e_ash_shooter")
    out["e_ash_shooter"] = m_ash_shooter()

    # 12. Mongolia: Steppe Charger (charger, 32x28)
    def m_ash_charger():
        p = Pix(32, 28)
        # Fluttering Mongolian red-blue-red Soyombo banner behind!
        p.line(10, 15, 8, 3, "#5a3c20", 2)
        p.rect(1, 3, 2, 8, "#c8222c"); p.rect(3, 3, 3, 8, "#1c62a8"); p.rect(6, 3, 2, 8, "#c8222c")
        p.set(2, 6, "#ffd438"); p.set(2, 5, "#ffd438")
        # Galloping legs
        p.rect(7, 22, 3, 4, "#3a261c"); p.rect(12, 22, 3, 4, "#3a261c")
        p.rect(20, 22, 3, 4, "#3a261c"); p.rect(25, 21, 3, 4, "#3a261c")
        # Armored chestnut steppe steed/ram
        p.ellipse(15, 17, 9.2, 5.4, "#8a4e2c", "#b87042", "#522b16")
        p.rect(11, 13, 8, 5, "#1c62a8")  # blue Mongol saddle cloth
        p.rect(12, 14, 6, 3, "#f2c428")
        # Head, iron brow plate & curved golden ram horns
        p.ellipse(24, 14, 4.5, 4.0, "#7c4626", "#a8663e", "#4c2614")
        p.line(22, 11, 18, 6, "#f2c428", 2); p.line(26, 11, 29, 7, "#f2c428", 2)
        p.draw_eye(25, 13, "#ffe066")
        return save_sprite(p, "e_ash_charger")
    out["e_ash_charger"] = m_ash_charger()

    # 13. Feudal Japan: Shogun Oni Warden (Champion mini_ash, 46x48)
    def m_ash_mini():
        p = Pix(46, 48)
        # Sashimono back banner with crimson Hinomaru sun!
        p.line(11, 26, 11, 3, "#4a2e1a", 2)
        p.rect(2, 4, 9, 13, "#f4f2eb")
        p.circle(6, 10, 2.8, "#cc1e34")
        # Samurai hakama & greaves
        p.rect(14, 34, 6, 11, "#242230"); p.rect(24, 34, 6, 11, "#242230")
        p.rect(14, 42, 7, 4, "#b8242c"); p.rect(24, 42, 7, 4, "#b8242c")
        # Black-lacquered & crimson samurai do armor
        p.ellipse(22, 25, 10, 10, "#24202c", "#443e52", "#121016")
        for sy in (21, 24, 27, 30):
            p.rect(16, sy, 12, 1, "#cc1e34")
        p.rect(14, 18, 5, 6, "#cc1e34"); p.rect(25, 18, 5, 6, "#cc1e34")
        # Crimson Oni face + golden fangs
        p.circle(22, 13, 4.5, "#cc242c", "#ee464e", "#821016")
        p.draw_eye(20, 13, "#ffe866"); p.draw_eye(24, 13, "#ffe866")
        p.set(20, 16, "#ffffff"); p.set(24, 16, "#ffffff")
        # Black Kabuto helmet + giant gold crescent kuwagata horns!
        p.ellipse(22, 9, 6.5, 3.2, "#24222c", "#484458")
        p.line(22, 8, 14, 2, "#ffd442", 2); p.line(22, 8, 30, 2, "#ffd442", 2)
        p.circle(22, 7, 1.5, "#ff343e")
        # Twin glowing katanas!
        p.line(13, 28, 3, 14, "#e8f4ff", 2); p.line(30, 27, 42, 12, "#ff9248", 2)
        p.rect(11, 27, 3, 2, "#ffd442"); p.rect(29, 26, 3, 2, "#ffd442")
        return save_sprite(p, "mini_ash")
    out["mini_ash"] = m_ash_mini()

    # 14. Imperial China: Imperial Jade Dragon (Warlord boss_ash, 64x62)
    def m_ash_boss():
        p = Pix(64, 62)
        # Crimson-and-gold star silk banners floating beside coils
        p.rect(4, 12, 7, 14, "#d22226"); p.set(7, 16, "#ffd438"); p.set(6, 19, "#ffd438")
        p.rect(52, 16, 7, 14, "#d22226"); p.set(55, 20, "#ffd438"); p.set(54, 23, "#ffd438")
        # S-curved serpentine Jade Dragon body coils!
        coils = [
            (18, 46, 7.5), (27, 50, 7.5), (38, 48, 7.5), (46, 40, 7.0),
            (40, 31, 7.0), (28, 28, 7.5), (18, 23, 7.0), (22, 14, 6.8),
        ]
        for cx, cy, r in coils:
            p.circle(cx, cy, r, "#1f8c4c", "#44c272", "#0f4e28")
            p.circle(cx, cy + 2, r * 0.55, "#c82628", "#eb4e44")  # crimson-gold belly scales
        # Golden dorsal spine ridge & fiery tail tip
        for cx, cy, r in coils:
            p.set(cx, cy - int(r), "#ffd442"); p.set(cx - 1, cy - int(r) + 1, "#ffd442")
        p.tri(10, 44, 16, 48, 8, 54, "#ff9432")
        # Five-clawed golden dragon talons clutching glowing orb
        p.circle(44, 22, 3.8, "#ffba38", "#fff098", "#cc6418")  # flaming pearl!
        p.line(30, 32, 38, 25, "#1f8c4c", 3); p.line(38, 25, 41, 23, "#ffd442", 2)
        p.line(22, 48, 17, 57, "#1f8c4c", 3); p.line(37, 50, 42, 57, "#1f8c4c", 3)
        p.rect(14, 57, 6, 2, "#ffd442"); p.rect(40, 57, 6, 2, "#ffd442")
        # Majestic Dragon Head facing right!
        p.ellipse(34, 12, 8.5, 6.2, "#1f8c4c", "#52d482", "#0f4e28")
        p.rect(38, 12, 8, 4, "#249c54")  # snout
        p.rect(39, 15, 6, 2, "#fff2c8")  # fangs
        p.draw_eye(34, 10, "#ffd438")
        # Golden stag antlers & flowing crimson-gold mane + long whiskers
        p.line(28, 8, 21, 2, "#ffd442", 2); p.line(32, 7, 29, 1, "#ffd442", 2)
        p.ellipse(27, 13, 4, 5, "#d22226", "#ff5244")
        p.line(45, 12, 54, 8, "#ffd442"); p.line(45, 14, 55, 15, "#ffd442")
        return save_sprite(p, "boss_ash")
    out["boss_ash"] = m_ash_boss()

    # ----- SALTREACH (SUNLANDS & AMERICAS) -----

    # 15. Egypt: Scarab Mummy (runner, 26x26)
    def m_dune_runner():
        p = Pix(26, 26)
        # Trailing Egypt tricolor sash
        p.rect(3, 14, 6, 2, "#cc1e28"); p.rect(3, 16, 6, 2, "#f4f2eb"); p.rect(3, 18, 6, 2, "#1e1c22")
        p.set(5, 16, "#d8a424")
        # Linen-wrapped mummy body & leaping arms
        p.rect(10, 20, 2, 4, "#d8ceb4"); p.rect(14, 20, 2, 4, "#d8ceb4")
        p.ellipse(13, 16, 4.5, 4.8, "#e6dec6", "#fff8e8", "#a89d80")
        for wy in (13, 15, 17, 19):
            p.line(9, wy, 17, wy - 1, "#9a8e72")
        p.line(16, 14, 22, 12, "#e6dec6", 2)  # reaching mummy claws
        p.line(16, 17, 21, 17, "#d8ceb4", 2)
        # Mummy head + glowing turquoise eyes + Golden Scarab crown!
        p.circle(13, 9, 3.6, "#e6dec6", "#fff8e8", "#a89d80")
        p.rect(11, 8, 5, 2, "#241e28")
        p.draw_eye(12, 8, "#58f2ff"); p.draw_eye(15, 8, "#58f2ff")
        p.ellipse(13, 4, 3.8, 2.0, "#ffd442", "#fff29a", "#b27c18")
        p.circle(13, 4, 1.4, "#24c6b8")
        return save_sprite(p, "e_dune_runner")
    out["e_dune_runner"] = m_dune_runner()

    # 16. Brazil: Carnival Toucans (swarm, 28x24)
    def m_dune_swarm():
        p = Pix(28, 24)
        def toucan(cx, cy):
            p.ellipse(cx - 2, cy + 1, 3.2, 2.5, "#1e8c3e", "#38c25c", "#0f5222")  # green wings
            p.circle(cx + 1, cy - 1, 2.2, "#1c388e")  # starry blue crest
            p.set(cx + 1, cy - 2, "#ffffff")
            p.ellipse(cx + 1, cy + 1, 2.0, 1.5, "#f2ce26")  # golden chest
            p.line(cx + 2, cy - 1, cx + 6, cy, "#ff8820", 2)  # bright orange beak
            p.set(cx + 6, cy, "#d2222a")
            p.set(cx + 2, cy - 1, "#ffe866")
        toucan(6, 7)
        toucan(19, 6)
        toucan(13, 16)
        return save_sprite(p, "e_dune_swarm")
    out["e_dune_swarm"] = m_dune_swarm()

    # 17. Greece: Spartan Hoplite (brute, 34x34)
    def m_dune_brute():
        p = Pix(34, 34)
        # Bronze greaves & red tunic
        p.rect(10, 26, 4, 6, "#c28634"); p.rect(18, 26, 4, 6, "#c28634")
        p.rect(9, 14, 12, 13, "#b82428")
        p.ellipse(15, 18, 6, 5.5, "#d89c42", "#ffd678", "#8e5c1a")  # bronze muscle cuirass
        # Corinthian helm + sweeping crimson horsehair plume!
        p.ellipse(13, 4, 6, 3.0, "#cc1e28", "#ff4e56", "#821018")
        p.circle(15, 9, 4.0, "#d89c42", "#ffd678", "#8e5c1a")
        p.rect(14, 8, 5, 3, "#1a141c")
        p.draw_eye(16, 9, "#ffe878")
        # Bronze Dory Spear thrusting right
        p.line(6, 21, 31, 14, "#7a4e26", 2)
        p.tri(28, 12, 33, 14, 28, 16, "#f0c858")
        # Huge round GREEK FLAG Hoplon Shield!
        p.circle(20, 21, 7.2, "#1c5cb8")
        for sy in range(15, 28, 2):
            for sx in range(13, 28):
                if (sx - 20)**2 + (sy - 21)**2 <= 42:
                    p.set(sx, sy, "#f4f2eb")
        p.rect(15, 16, 5, 5, "#1c5cb8")
        p.rect(17, 16, 1, 5, "#f4f2eb"); p.rect(15, 18, 5, 1, "#f4f2eb")
        return save_sprite(p, "e_dune_brute")
    out["e_dune_brute"] = m_dune_brute()

    # 18. Mexico: Aztec Sun Priest (shooter, 28x32)
    def m_dune_shooter():
        p = Pix(28, 32)
        # Mexico tricolor ceremonial cloak
        p.rect(7, 15, 3, 13, "#1c7c44"); p.rect(10, 15, 4, 13, "#f4f2eb"); p.rect(14, 15, 3, 13, "#cc222a")
        p.rect(9, 27, 3, 3, "#7a4e28"); p.rect(13, 27, 3, 3, "#7a4e28")
        # Golden pectoral & jade face mask
        p.rect(9, 15, 6, 4, "#f0be36")
        p.circle(12, 11, 3.2, "#24a678", "#58e0ae", "#146848")
        p.draw_eye(11, 10, "#ffd442"); p.draw_eye(13, 10, "#ffd442")
        # Exuberant Quetzalcoatl emerald & gold plumed headdress!
        for ang in (-0.9, -0.5, -0.1, 0.3, 0.7):
            p.line(12, 8, 12 + math.sin(ang) * 9, 8 - math.cos(ang) * 7, "#24b858", 2)
        p.ellipse(12, 7, 4.5, 2.2, "#ffd442", "#fff098", "#a87018")
        # Blazing Aztec Sun Stone Staff on right!
        p.line(21, 29, 21, 12, "#7e5024", 2)
        p.circle(21, 10, 4.2, "#e8a828", "#ffe478", "#9e5c10")
        p.circle(21, 10, 2.0, "#ff5828")
        p.set(21, 5, "#ffe478"); p.set(21, 15, "#ffe478"); p.set(16, 10, "#ffe478"); p.set(26, 10, "#ffe478")
        return save_sprite(p, "e_dune_shooter")
    out["e_dune_shooter"] = m_dune_shooter()

    # 19. Australia: Great Emu Sprinter (charger, 32x30)
    def m_dune_charger():
        p = Pix(32, 30)
        # Long fast desert emu legs
        p.line(12, 19, 8, 28, "#b88a4c", 2); p.line(17, 19, 21, 28, "#b88a4c", 2)
        p.rect(6, 27, 4, 2, "#8c6430"); p.rect(19, 27, 4, 2, "#8c6430")
        # Shaggy brown-grey emu plumage
        p.ellipse(14, 15, 8.5, 6.2, "#6c5a4a", "#947e6a", "#42342a")
        p.line(6, 14, 3, 12, "#544438", 2)  # tail feathers
        # Navy saddle cloth with white Southern Cross stars!
        p.ellipse(15, 14, 6.0, 4.2, "#142668", "#2444a4")
        for sx, sy in [(12, 13), (15, 12), (17, 14), (15, 16)]:
            p.set(sx, sy, "#ffffff")
        # Long neck, fierce bronze helm & sharp beak facing right
        p.line(20, 14, 24, 6, "#7c6856", 3)
        p.circle(24, 6, 3.0, "#5e4e40", "#867260")
        p.ellipse(24, 4, 3.2, 1.8, "#c89638", "#f4ca68")
        p.tri(26, 5, 31, 6, 26, 8, "#d8a842")
        p.draw_eye(25, 5, "#ff7832")
        return save_sprite(p, "e_dune_charger")
    out["e_dune_charger"] = m_dune_charger()

    # 20. Türkiye: Crescent Janissary (Champion mini_dune, 46x48)
    def m_dune_mini():
        p = Pix(46, 48)
        # Tall white & gold Janissary börk headdress with sweeping plume!
        p.rect(18, 2, 7, 11, "#f4f0e4")
        p.rect(17, 10, 9, 3, "#e8b434")
        p.line(18, 5, 11, 2, "#ff4852", 2)
        # Armored boots & crimson kaftan coat
        p.rect(15, 36, 5, 9, "#7a3022"); p.rect(24, 36, 5, 9, "#7a3022")
        p.tri(11, 38, 22, 18, 33, 38, "#cc222a")
        p.ellipse(22, 24, 8.5, 8, "#d89c36", "#ffe078", "#8e5814")  # gold scale armor
        p.circle(22, 15, 4.2, "#c88a60", "#e6ab80", "#8e5838")
        p.rect(19, 17, 6, 2, "#241a18")  # thick mustache
        p.draw_eye(20, 14, "#18141c"); p.draw_eye(24, 14, "#18141c")
        # Curved Kilij Scimitar raised on left!
        p.line(12, 26, 5, 12, "#dbe8f8", 3)
        p.line(5, 12, 8, 7, "#ffffff", 2)
        p.rect(10, 25, 4, 2, "#ffd442")
        # Huge Crimson Shield with crisp White Crescent & Star on right!
        p.circle(33, 28, 9.2, "#d81e28", "#ff4a52", "#8e1018")
        p.circle(33, 28, 7.6, None)
        p.circle(32, 28, 4.8, "#ffffff")
        p.circle(34, 28, 3.8, "#d81e28")
        p.rect(36, 27, 2, 2, "#ffffff")
        p.set(37, 26, "#ffffff"); p.set(37, 29, "#ffffff")
        return save_sprite(p, "mini_dune")
    out["mini_dune"] = m_dune_mini()

    # 21. Ancient Egypt: Pharaoh Sphinx Colossus (Warlord boss_dune, 64x62)
    def m_dune_boss():
        p = Pix(64, 62)
        # Egypt royal tricolor banner behind Sphinx
        p.line(14, 34, 14, 4, "#c89632", 2)
        p.rect(3, 5, 11, 4, "#cc1e28"); p.rect(3, 9, 11, 4, "#f4f2eb"); p.rect(3, 13, 11, 4, "#1e1c22")
        p.rect(7, 10, 3, 2, "#d8a424")
        # Monumental golden-sandstone Sphinx body & outstretched lapis wings!
        p.tri(14, 24, 34, 26, 6, 12, "#1c4eb8")
        p.tri(16, 24, 30, 26, 11, 14, "#f2c848")
        p.tri(36, 26, 56, 22, 58, 12, "#1c4eb8")
        p.tri(38, 26, 54, 22, 53, 14, "#f2c848")
        # Lion body & massive outstretched golden paws!
        p.ellipse(26, 44, 16, 10, "#d8a244", "#f8d474", "#8e5c1a")
        p.rect(34, 50, 20, 6, "#e6b44e")
        p.rect(50, 48, 6, 8, "#ffd96a")
        p.rect(12, 50, 12, 6, "#c48c32")
        # Lapis & gold Usekh collar chestplate
        p.ellipse(34, 32, 11, 7, "#1c4eb8", "#4a8cff", "#0f2868")
        p.ellipse(34, 30, 9, 5, "#f4c842")
        # Pharaoh Head + blue-and-gold striped Nemes headdress + Uraeus cobra!
        p.ellipse(34, 18, 12, 10, "#1c4eb8", "#3a78e8", "#0e245c")
        for hy in (11, 15, 19, 23):
            p.rect(24, hy, 20, 2, "#f4c842")
        p.ellipse(34, 18, 6, 6.5, "#e6b24c", "#ffe07c", "#9e6a1e")
        p.draw_eye(31, 17, "#4cf2ff"); p.draw_eye(37, 17, "#4cf2ff")
        p.rect(33, 24, 2, 7, "#1c4eb8")  # Pharaoh ceremonial beard!
        p.rect(33, 6, 3, 5, "#ffd442"); p.set(35, 6, "#ff3c3c")  # Uraeus cobra crest
        # Golden Crook & Flail floating at sides
        p.line(22, 38, 17, 26, "#ffe066", 2); p.circle(17, 25, 2.0, "#ffe066")
        p.line(48, 38, 53, 26, "#ffe066", 2)
        return save_sprite(p, "boss_dune")
    out["boss_dune"] = m_dune_boss()

    return out


if __name__ == "__main__":
    flags = draw_flags()
    monsters = draw_monsters()
    print(f"Created {len(flags)} flags and {len(monsters)} Country Flag Monsters.")
