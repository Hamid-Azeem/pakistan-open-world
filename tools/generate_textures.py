#!/usr/bin/env python3
"""
Next-Gen PBR Texture Generator for Pakistan Open World v2.0.
Generates high-detail seamless Albedo, Tangent-Space Normal Maps (_normal.png),
Roughness Maps (_rough.png), and Emissive Night Window Masks (_emissive.png)
for roads, sidewalks, 6 distinct Pakistani architectural facade styles, interiors,
crosswalks, Pakistani shop signboards, truck art, terrain, and launcher icons.
"""

import math
import os
import random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(ROOT, "assets", "textures")
os.makedirs(TEX_DIR, exist_ok=True)

FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "DejaVuSans-Bold.ttf")
if not os.path.exists(FONT_BOLD):
    FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def load_font(size):
    try:
        return ImageFont.truetype(FONT_BOLD, size)
    except Exception:
        return ImageFont.load_default()


def height_to_normal(height_img: Image.Image, strength: float = 2.4) -> Image.Image:
    """Converts a grayscale heightmap into a crisp OpenGL/Godot tangent-space normal map."""
    w, h = height_img.size
    hp = height_img.load()
    nimg = Image.new("RGB", (w, h), (128, 128, 255))
    np = nimg.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (hp[xp, y] - hp[xm, y]) * (strength / 255.0)
            dy = (hp[x, yp] - hp[x, ym]) * (strength / 255.0)
            nx = -dx
            ny = -dy
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            np[x, y] = (
                int((nx * inv * 0.5 + 0.5) * 255.0),
                int((ny * inv * 0.5 + 0.5) * 255.0),
                int((nz * inv * 0.5 + 0.5) * 255.0),
            )
    return nimg


def add_grain(img: Image.Image, amount: int = 10, seed: int = 1):
    rng = random.Random(seed)
    px = img.load()
    w, h = img.size
    is_l = (img.mode == "L")
    for y in range(h):
        for x in range(w):
            n = rng.randint(-amount, amount)
            if is_l:
                px[x, y] = max(0, min(255, px[x, y] + n))
            else:
                r, g, b = px[x, y][:3]
                px[x, y] = (
                    max(0, min(255, r + n)),
                    max(0, min(255, g + n)),
                    max(0, min(255, b + n)),
                )


def make_road_pbr():
    """Realistic weathered Pakistani asphalt with aggregate grain, tar cracks,
    tire-track roughness polish, painted curbs, and amber dashed dividers."""
    w, h = 512, 512
    alb = Image.new("RGB", (w, h), (54, 57, 62))
    hgt = Image.new("L", (w, h), 128)
    rgh = Image.new("L", (w, h), 215)  # Matte asphalt default

    add_grain(alb, 13, 501)
    add_grain(hgt, 26, 502)
    add_grain(rgh, 12, 503)

    da = ImageDraw.Draw(alb)
    dh = ImageDraw.Draw(hgt)
    dr = ImageDraw.Draw(rgh)
    rng = random.Random(504)

    # Worn slightly smoother tire polish tracks
    for cx in (142, 370):
        for off in range(-38, 39):
            a = 1.0 - abs(off) / 39.0
            c = int(45 + 10 * (1.0 - a))
            da.line([(cx + off, 0), (cx + off, h)], fill=(c, c + 2, c + 4))
            dr.line([(cx + off, 0), (cx + off, h)], fill=int(212 - 48 * a))

    # Realistic asphalt wear patches & hairline tar repair cracks
    for _ in range(7):
        px, py = rng.randint(40, w - 90), rng.randint(20, h - 80)
        pw, ph = rng.randint(28, 74), rng.randint(24, 66)
        da.rectangle([px, py, px + pw, py + ph], fill=(44, 46, 50))
        dh.rectangle([px, py, px + pw, py + ph], outline=96, width=2)
    for _ in range(10):
        x = rng.randint(36, w - 36)
        y = rng.randint(0, h - 40)
        pts = [(x, y)]
        for _s in range(6):
            x += rng.randint(-12, 12)
            y += rng.randint(8, 22)
            pts.append((x, y))
        da.line(pts, fill=(32, 34, 36), width=2)
        dh.line(pts, fill=70, width=2)

    # Crisp edge white stripes
    da.rectangle([18, 0, 28, h], fill=(224, 224, 218))
    da.rectangle([w - 28, 0, w - 18, h], fill=(224, 224, 218))
    dr.rectangle([18, 0, 28, h], fill=165)
    dr.rectangle([w - 28, 0, w - 18, h], fill=165)

    # Dashed Pakistani amber/gold center divider
    for y in range(16, h, 96):
        da.rectangle([w // 2 - 7, y, w // 2 + 7, min(h, y + 54)], fill=(238, 192, 58))
        dr.rectangle([w // 2 - 7, y, w // 2 + 7, min(h, y + 54)], fill=155)

    # Raised painted black & white concrete curbs along edges
    for y in range(0, h, 64):
        col = (222, 220, 212) if (y // 64) % 2 == 0 else (34, 36, 40)
        da.rectangle([0, y, 13, y + 64], fill=col)
        da.rectangle([w - 13, y, w, y + 64], fill=col)
        dh.rectangle([0, y, 13, y + 62], fill=195)
        dh.rectangle([w - 13, y, w, y + 62], fill=195)

    alb.save(os.path.join(TEX_DIR, "road_asphalt.png"))
    height_to_normal(hgt.filter(ImageFilter.GaussianBlur(0.6)), 3.0).save(os.path.join(TEX_DIR, "road_asphalt_normal.png"))
    rgh.save(os.path.join(TEX_DIR, "road_asphalt_rough.png"))


def make_sidewalk_pbr():
    """Realistic interlocking Pakistani red/grey concrete tuff tiles with bevel normals."""
    w, h = 512, 512
    alb = Image.new("RGB", (w, h), (156, 150, 140))
    hgt = Image.new("L", (w, h), 85)
    da = ImageDraw.Draw(alb)
    dh = ImageDraw.Draw(hgt)
    rng = random.Random(510)
    tile = 32
    for row in range(h // tile):
        for col in range(w // tile):
            x0 = (col * tile + (16 if row % 2 else 0)) % w
            y0 = row * tile
            v = rng.randint(-9, 9)
            if (row + col) % 3 == 0:
                tone = (168 + v, 136 + v, 126 + v)
            else:
                tone = (158 + v, 154 + v, 146 + v)
            da.rectangle([x0 + 2, y0 + 2, x0 + tile - 3, y0 + tile - 3], fill=tone)
            dh.rectangle([x0 + 2, y0 + 2, x0 + tile - 3, y0 + tile - 3], fill=190)
            dh.rectangle([x0 + 4, y0 + 4, x0 + tile - 5, y0 + tile - 5], fill=215)
    add_grain(alb, 9, 511)
    alb.save(os.path.join(TEX_DIR, "sidewalk_tiles.png"))
    height_to_normal(hgt.filter(ImageFilter.GaussianBlur(0.8)), 3.2).save(os.path.join(TEX_DIR, "sidewalk_tiles_normal.png"))


def make_facade_pbr(name, base_col, accent_col, trim_col, glass_col, cols, rows, seed, style="res"):
    """Generates rich 512x512 Albedo + Normal + Roughness + Night Emissive facade maps."""
    w, h = 512, 512
    alb = Image.new("RGB", (w, h), base_col)
    hgt = Image.new("L", (w, h), 145)
    rgh = Image.new("L", (w, h), 220)  # Matte plaster/concrete walls
    em = Image.new("RGB", (w, h), (0, 0, 0))

    add_grain(alb, 8, seed)
    add_grain(hgt, 8, seed + 1)

    da = ImageDraw.Draw(alb)
    dh = ImageDraw.Draw(hgt)
    dr = ImageDraw.Draw(rgh)
    de = ImageDraw.Draw(em)
    rng = random.Random(seed + 2)

    cw = w // cols
    ch = h // rows

    # Subtle vertical weathering streaks
    for _ in range(18):
        sx = rng.randint(0, w - 1)
        da.line([(sx, 0), (sx, h)], fill=(max(0, base_col[0] - 14), max(0, base_col[1] - 14), max(0, base_col[2] - 12)), width=rng.randint(1, 3))

    for r in range(rows):
        y0 = r * ch
        # Projecting architectural floor slab cornice + cast shadow strip underneath!
        da.rectangle([0, y0, w, y0 + 8], fill=accent_col)
        da.rectangle([0, y0 + 8, w, y0 + 13], fill=(max(0, base_col[0] - 32), max(0, base_col[1] - 32), max(0, base_col[2] - 30)))
        dh.rectangle([0, y0, w, y0 + 8], fill=230)

        for c in range(cols):
            x0 = c * cw
            # Vertical architectural pilasters between bays
            da.rectangle([x0, y0, x0 + 5, y0 + ch], fill=trim_col)
            dh.rectangle([x0, y0, x0 + 5, y0 + ch], fill=195)

            px = 14 if style not in ("com", "ind") else 7
            py = 18 if style != "com" else 11
            wx0, wy0 = x0 + px, y0 + py
            wx1, wy1 = x0 + cw - px, y0 + ch - 12

            # Deep recessed window surround + shadow under lintel
            da.rectangle([wx0 - 4, wy0 - 4, wx1 + 4, wy1 + 4], fill=accent_col)
            dh.rectangle([wx0 - 4, wy0 - 4, wx1 + 4, wy1 + 4], fill=185)
            dh.rectangle([wx0, wy0, wx1, wy1], fill=65)  # Recessed glass depth!

            # Realistic glossy tinted window glass with sky gradient & reflection
            lit = rng.random() < (0.46 if style != "com" else 0.58)
            pane = (
                max(0, min(255, glass_col[0] + rng.randint(-14, 14))),
                max(0, min(255, glass_col[1] + rng.randint(-14, 14))),
                max(0, min(255, glass_col[2] + rng.randint(-14, 14))),
            )
            da.rectangle([wx0, wy0, wx1, wy1], fill=pane)
            # Upper window lintel shadow
            da.rectangle([wx0, wy0, wx1, wy0 + 7], fill=(max(0, pane[0] - 28), max(0, pane[1] - 28), max(0, pane[2] - 25)))
            # Crisp glossy roughness on glass!
            dr.rectangle([wx0, wy0, wx1, wy1], fill=34 if style == "com" else 56)

            # Diagonal sky reflection sheen
            da.line([(wx0 + 3, wy1 - 3), (wx1 - 3, wy0 + 3)], fill=(min(255, pane[0] + 46), min(255, pane[1] + 50), min(255, pane[2] + 54)), width=3)
            # Window frame mullions
            mx = (wx0 + wx1) // 2
            my = (wy0 + wy1) // 2
            da.line([(mx, wy0), (mx, wy1)], fill=accent_col, width=3)
            da.line([(wx0, my), (wx1, my)], fill=accent_col, width=2)
            dh.line([(mx, wy0), (mx, wy1)], fill=165, width=3)

            if style == "colonial":
                # Saddar arched sandstone crown & wooden louvered shutters
                da.chord([wx0 - 3, wy0 - 10, wx1 + 3, wy0 + 18], 180, 360, fill=trim_col)
                da.rectangle([wx0 - 8, wy0, wx0 - 2, wy1], fill=(104, 68, 42))
                da.rectangle([wx1 + 2, wy0, wx1 + 8, wy1], fill=(104, 68, 42))
            elif style in ("res", "isb") and r < rows - 1:
                # Projecting Pakistani balcony railing + occasional AC outdoor compressor unit!
                da.rectangle([wx0 - 6, wy1 - 15, wx1 + 6, wy1 + 3], fill=(74, 78, 84))
                dh.rectangle([wx0 - 6, wy1 - 15, wx1 + 6, wy1 + 3], fill=240)
                for bx in range(wx0 - 4, wx1 + 4, 8):
                    da.line([(bx, wy1 - 14), (bx, wy1 + 2)], fill=(48, 52, 58), width=2)
                if rng.random() < 0.32:
                    # Iconic Pakistani split-AC outdoor condenser box!
                    da.rectangle([wx1 + 2, wy0 + 16, min(x0 + cw - 2, wx1 + 14), wy0 + 32], fill=(226, 224, 218), outline=(120, 120, 118))
                    dh.rectangle([wx1 + 2, wy0 + 16, min(x0 + cw - 2, wx1 + 14), wy0 + 32], fill=245)
            elif style == "bazaar" and r == rows - 1:
                # Ground floor colorful shop awnings & rolling shutters
                da.rectangle([x0 + 4, y0 + 10, x0 + cw - 4, y0 + 28], fill=(182, 42, 34) if c % 2 == 0 else (20, 114, 68))
                dh.rectangle([x0 + 4, y0 + 10, x0 + cw - 4, y0 + 28], fill=245)
            elif style == "ind":
                # Corrugated metal siding grooves
                for gx in range(x0, x0 + cw, 8):
                    dh.line([(gx, y0), (gx, y0 + ch)], fill=175, width=2)

            if lit:
                glow = (255, 216, 138) if style != "com" else (202, 234, 255)
                de.rectangle([wx0 + 2, wy0 + 2, wx1 - 2, wy1 - 2], fill=glow)

    alb.save(os.path.join(TEX_DIR, f"facade_{name}.png"))
    height_to_normal(hgt.filter(ImageFilter.GaussianBlur(0.5)), 2.8).save(os.path.join(TEX_DIR, f"facade_{name}_normal.png"))
    rgh.save(os.path.join(TEX_DIR, f"facade_{name}_rough.png"))
    em.save(os.path.join(TEX_DIR, f"facade_{name}_emissive.png"))


def make_terrain_and_interior_pbr():
    # Rich multi-tone Pakistani park grass + normal
    g = Image.new("RGB", (512, 512), (56, 110, 48))
    gh = Image.new("L", (512, 512), 128)
    add_grain(g, 16, 601)
    add_grain(gh, 24, 602)
    dg = ImageDraw.Draw(g)
    rng = random.Random(603)
    for _ in range(3200):
        x, y = rng.randint(0, 511), rng.randint(0, 511)
        dg.line([(x, y), (x + rng.randint(-3, 3), y + rng.randint(3, 8))], fill=(40 + rng.randint(0, 38), 96 + rng.randint(0, 44), 34 + rng.randint(0, 26)))
    g.save(os.path.join(TEX_DIR, "grass_park.png"))
    height_to_normal(gh.filter(ImageFilter.GaussianBlur(0.7)), 2.2).save(os.path.join(TEX_DIR, "grass_park_normal.png"))

    # Detailed urban ground concrete/earth + normal (no flat blurry slab!)
    u = Image.new("RGB", (512, 512), (126, 120, 108))
    uh = Image.new("L", (512, 512), 128)
    add_grain(u, 15, 604)
    add_grain(uh, 22, 605)
    du = ImageDraw.Draw(u)
    duh = ImageDraw.Draw(uh)
    for step in range(0, 512, 64):
        du.line([(step, 0), (step, 512)], fill=(104, 100, 92), width=2)
        du.line([(0, step), (512, step)], fill=(104, 100, 92), width=2)
        duh.line([(step, 0), (step, 512)], fill=90, width=2)
        duh.line([(0, step), (512, step)], fill=90, width=2)
    u.save(os.path.join(TEX_DIR, "ground_urban.png"))
    height_to_normal(uh.filter(ImageFilter.GaussianBlur(0.6)), 2.4).save(os.path.join(TEX_DIR, "ground_urban_normal.png"))

    # Karachi Sea View golden rippled beach sand
    s = Image.new("RGB", (512, 512), (212, 188, 142))
    sh = Image.new("L", (512, 512), 128)
    add_grain(s, 12, 606)
    ds = ImageDraw.Draw(s)
    dsh = ImageDraw.Draw(sh)
    for y in range(0, 512, 14):
        ds.line([(0, y), (512, y + 4)], fill=(196, 172, 126), width=3)
        dsh.line([(0, y), (512, y + 4)], fill=165, width=4)
    s.save(os.path.join(TEX_DIR, "sand_beach.png"))
    height_to_normal(sh.filter(ImageFilter.GaussianBlur(1.2)), 2.0).save(os.path.join(TEX_DIR, "sand_beach_normal.png"))

    # Warm polished Pakistani interior marble terrazzo tiles (for walk-in Dhabas/Boutiques/Showrooms!)
    it = Image.new("RGB", (512, 512), (222, 212, 194))
    ith = Image.new("L", (512, 512), 200)
    dit = ImageDraw.Draw(it)
    dith = ImageDraw.Draw(ith)
    for y in range(0, 512, 64):
        for x in range(0, 512, 64):
            c = (228, 218, 200) if ((x // 64) + (y // 64)) % 2 == 0 else (208, 196, 178)
            dit.rectangle([x + 2, y + 2, x + 62, y + 62], fill=c)
            dith.rectangle([x, y, x + 64, y + 64], outline=95, width=2)
    add_grain(it, 6, 610)
    it.save(os.path.join(TEX_DIR, "interior_tiles.png"))
    height_to_normal(ith, 2.2).save(os.path.join(TEX_DIR, "interior_tiles_normal.png"))


def make_shop_signs_and_truck_art():
    # Crisp high-res 1024x256 Pakistani shop signboard atlas
    w, h = 1024, 256
    img = Image.new("RGB", (w, h), (18, 44, 34))
    d = ImageDraw.Draw(img)
    signs = [
        ("KARACHI BIRYANI", (166, 26, 30), (255, 232, 122)),
        ("QUETTA CHAI HOTEL", (16, 102, 58), (255, 255, 242)),
        ("BURNS RD NIHARI", (192, 82, 18), (255, 244, 208)),
        ("SUPER MARKET F-6", (22, 68, 142), (255, 244, 158)),
        ("PSO PAK FUEL", (12, 114, 52), (252, 214, 46)),
        ("DESI KARAHI & BBQ", (130, 22, 48), (255, 224, 138)),
        ("SHALWAR KAMEEZ", (34, 88, 104), (255, 236, 170)),
        ("AUTO & TYRE CARE", (42, 52, 68), (255, 206, 60)),
    ]
    font = load_font(22)
    cw, ch = 256, 128
    for idx, (label, bg, fg) in enumerate(signs):
        col, row = idx % 4, idx // 4
        x0, y0 = col * cw, row * ch
        d.rectangle([x0 + 4, y0 + 4, x0 + cw - 4, y0 + ch - 4], fill=bg, outline=(248, 208, 78), width=5)
        d.rectangle([x0 + 12, y0 + 12, x0 + cw - 12, y0 + ch - 12], outline=(255, 255, 255), width=2)
        d.text((x0 + cw // 2, y0 + ch // 2), label, fill=fg, font=font, anchor="mm")
    img.save(os.path.join(TEX_DIR, "shop_signs_atlas.png"))

    # Vibrant Pakistani Truck Art texture (for W-11 Bus, Bedford Truck, Rickshaw, Qingqi, Arches!)
    tw, th = 512, 256
    timg = Image.new("RGB", (tw, th), (18, 110, 62))
    td = ImageDraw.Draw(timg)
    td.rectangle([0, 0, tw, 40], fill=(214, 38, 42))
    td.rectangle([0, 40, tw, 54], fill=(252, 206, 44))
    td.rectangle([0, 54, tw, 198], fill=(20, 94, 152))
    td.rectangle([0, 198, tw, 214], fill=(252, 206, 44))
    td.rectangle([0, 214, tw, th], fill=(18, 122, 68))
    for x in range(0, tw, 32):
        td.polygon([(x, 40), (x + 16, 10), (x + 32, 40)], fill=(252, 206, 44))
        td.polygon([(x, 214), (x + 16, 248), (x + 32, 214)], fill=(230, 56, 78))
    for cx in (64, 192, 320, 448):
        cy = 126
        td.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=(248, 194, 42), outline=(255, 255, 255), width=4)
        td.ellipse([cx - 34, cy - 34, cx + 34, cy + 34], fill=(216, 36, 72))
        td.ellipse([cx - 20, cy - 20, cx + 20, cy + 20], fill=(22, 156, 118))
        td.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill=(255, 242, 148))
        for k in range(8):
            ang = k * math.pi / 4.0
            px, py = int(cx + math.cos(ang) * 38), int(cy + math.sin(ang) * 38)
            td.ellipse([px - 5, py - 5, px + 5, py + 5], fill=(255, 255, 255))
    timg.save(os.path.join(TEX_DIR, "truck_art.png"))


if __name__ == "__main__":
    make_road_pbr()
    make_sidewalk_pbr()
    make_facade_pbr("residential", (214, 198, 174), (160, 142, 120), (186, 170, 148), (64, 94, 116), 4, 4, 301, "res")
    make_facade_pbr("commercial", (158, 178, 196), (72, 88, 104), (112, 128, 142), (48, 108, 148), 6, 6, 302, "com")
    make_facade_pbr("bazaar", (208, 172, 134), (144, 98, 66), (168, 126, 92), (62, 78, 94), 4, 4, 303, "bazaar")
    make_facade_pbr("islamabad", (236, 232, 224), (180, 174, 162), (210, 204, 194), (58, 102, 128), 4, 4, 304, "isb")
    make_facade_pbr("colonial", (198, 166, 126), (138, 106, 72), (168, 136, 98), (52, 68, 82), 4, 4, 305, "colonial")
    make_facade_pbr("industrial", (142, 146, 152), (96, 102, 108), (116, 122, 128), (66, 84, 96), 4, 3, 306, "ind")
    make_terrain_and_interior_pbr()
    make_shop_signs_and_truck_art()
    print(f"Generated {len([f for f in os.listdir(TEX_DIR) if f.endswith('.png')])} PBR texture maps!")
