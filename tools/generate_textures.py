#!/usr/bin/env python3
"""
Generates crisp, seamless procedural textures, Pakistani truck art,
shop signboards, emissive night window masks, and Android launcher icons
under assets/textures/ and icon.png. 100% offline, zero external assets required.
"""

import math
import os
import random
from PIL import Image, ImageDraw, ImageFont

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


def add_noise(img, amount=10, seed=1):
    rng = random.Random(seed)
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y][:3]
            n = rng.randint(-amount, amount)
            px[x, y] = (
                max(0, min(255, r + n)),
                max(0, min(255, g + n)),
                max(0, min(255, b + n)),
            )


def make_app_icons():
    # Adaptive background (deep Pakistani emerald gradient)
    bg = Image.new("RGB", (432, 432), (10, 58, 36))
    draw_bg = ImageDraw.Draw(bg)
    for y in range(432):
        t = y / 431.0
        r = int(8 + 22 * t)
        g = int(42 + 64 * (1.0 - abs(t - 0.5)))
        b = int(30 + 38 * (1.0 - t))
        draw_bg.line([(0, y), (432, y)], fill=(r, g, b))
    bg.save(os.path.join(TEX_DIR, "icon_bg.png"))

    # Main 512x512 icon
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Sunset-to-emerald sky disc
    for y in range(512):
        t = y / 511.0
        if t < 0.58:
            st = t / 0.58
            r = int(10 + 230 * (st ** 1.7))
            g = int(68 + 95 * st)
            b = int(52 + 40 * (1.0 - st))
        else:
            st = (t - 0.58) / 0.42
            r = int(16 + 18 * (1 - st))
            g = int(46 + 22 * (1 - st))
            b = int(34 + 14 * (1 - st))
        d.line([(0, y), (512, y)], fill=(r, g, b, 255))

    # Golden sun & crescent motif
    d.ellipse([176, 86, 336, 246], fill=(252, 212, 92, 255))
    d.ellipse([204, 96, 344, 236], fill=(20, 92, 62, 180))

    # Margalla hills silhouette
    d.polygon([(0, 295), (90, 225), (195, 255), (320, 210), (435, 245), (512, 220), (512, 330), (0, 330)], fill=(18, 66, 46, 255))

    # Faisal Mosque iconic white silhouette (left-center)
    d.polygon([(95, 305), (175, 230), (255, 305)], fill=(244, 248, 246, 255))
    for mx in (102, 246):
        d.rectangle([mx, 188, mx + 10, 305], fill=(242, 246, 244, 255))

    # Mazar-e-Quaid iconic dome silhouette (right-center)
    d.rectangle([300, 265, 420, 315], fill=(238, 240, 235, 255))
    d.chord([318, 222, 402, 292], 180, 360, fill=(245, 248, 245, 255))
    d.rectangle([356, 206, 364, 226], fill=(245, 212, 85, 255))

    # Perspective highway sweeping forward
    d.polygon([(228, 310), (284, 310), (435, 512), (77, 512)], fill=(38, 42, 48, 255))
    d.polygon([(250, 322), (262, 322), (274, 512), (238, 512)], fill=(246, 202, 62, 255))
    d.line([(228, 310), (77, 512)], fill=(235, 235, 235, 255), width=5)
    d.line([(284, 310), (435, 512)], fill=(235, 235, 235, 255), width=5)

    # Gold frame border & Title badge
    d.rounded_rectangle([14, 14, 498, 498], radius=64, outline=(245, 206, 86, 255), width=12)
    f_big = load_font(48)
    f_sm = load_font(28)
    d.text((256, 42), "PAKISTAN", fill=(255, 255, 255, 255), font=f_big, anchor="mt")
    d.text((256, 456), "KARACHI • ISLAMABAD", fill=(255, 234, 148, 255), font=f_sm, anchor="mb")

    img.save(os.path.join(ROOT, "icon.png"))


def make_road_asphalt():
    w, h = 512, 512
    img = Image.new("RGB", (w, h), (52, 55, 60))
    add_noise(img, amount=11, seed=101)
    d = ImageDraw.Draw(img)

    # Subtle tire wear tracks
    for cx in (135, 377):
        for off in range(-28, 29):
            alpha = 1.0 - abs(off) / 29.0
            c = int(42 + 10 * (1.0 - alpha))
            d.line([(cx + off, 0), (cx + off, h)], fill=(c, c + 2, c + 5))

    # Crisp edge solid white lines
    d.rectangle([16, 0, 26, h], fill=(228, 230, 224))
    d.rectangle([w - 26, 0, w - 16, h], fill=(228, 230, 224))

    # Dashed Pakistani amber/white center divider
    for y in range(20, h, 96):
        d.rectangle([w // 2 - 7, y, w // 2 + 7, min(h, y + 52)], fill=(242, 198, 64))

    # Subtle curb strips on extreme edges
    for y in range(0, h, 64):
        col = (225, 225, 220) if (y // 64) % 2 == 0 else (32, 34, 38)
        d.rectangle([0, y, 11, y + 64], fill=col)
        d.rectangle([w - 11, y, w, y + 64], fill=col)

    img.save(os.path.join(TEX_DIR, "road_asphalt.png"))


def make_sidewalk():
    w, h = 256, 256
    img = Image.new("RGB", (w, h), (168, 162, 152))
    d = ImageDraw.Draw(img)
    # Pakistani interlocking red/grey tuff tiles
    tile = 32
    for row in range(h // tile):
        for col in range(w // tile):
            x0 = col * tile + (16 if row % 2 else 0)
            y0 = row * tile
            tone = (176, 152, 144) if (row + col) % 3 == 0 else (164, 162, 156)
            d.rectangle([x0 % w, y0, (x0 % w) + tile - 2, y0 + tile - 2], fill=tone, outline=(122, 118, 112))
    add_noise(img, amount=8, seed=102)
    img.save(os.path.join(TEX_DIR, "sidewalk_tiles.png"))


def make_facade(name, base_col, accent_col, glass_col, cols, rows, seed, style="res"):
    w, h = 512, 512
    img = Image.new("RGB", (w, h), base_col)
    em = Image.new("RGB", (w, h), (0, 0, 0))
    add_noise(img, amount=7, seed=seed)
    d = ImageDraw.Draw(img)
    de = ImageDraw.Draw(em)
    rng = random.Random(seed)

    cell_w = w // cols
    cell_h = h // rows

    for r in range(rows):
        y0 = r * cell_h
        # Floor ledge / slab trim
        d.rectangle([0, y0, w, y0 + 7], fill=accent_col)
        for c in range(cols):
            x0 = c * cell_w
            pad_x = 12 if style != "com" else 6
            pad_y = 16 if style != "com" else 10
            wx0, wy0 = x0 + pad_x, y0 + pad_y
            wx1, wy1 = x0 + cell_w - pad_x, y0 + cell_h - 10

            # Window frame
            d.rectangle([wx0 - 3, wy0 - 3, wx1 + 3, wy1 + 3], fill=accent_col)
            # Window pane
            lit = rng.random() < (0.48 if style != "com" else 0.56)
            pane = (
                min(255, glass_col[0] + rng.randint(-12, 12)),
                min(255, glass_col[1] + rng.randint(-12, 12)),
                min(255, glass_col[2] + rng.randint(-12, 12)),
            )
            d.rectangle([wx0, wy0, wx1, wy1], fill=pane)
            # Subtle sky reflection diagonal
            d.line([(wx0 + 2, wy1 - 2), (wx1 - 2, wy0 + 2)], fill=(min(255, pane[0] + 35), min(255, pane[1] + 38), min(255, pane[2] + 40)), width=2)
            # Window mullions
            mx = (wx0 + wx1) // 2
            d.line([(mx, wy0), (mx, wy1)], fill=accent_col, width=2)

            if style == "res" and r < rows - 1:
                # Pakistani balcony railing
                d.rectangle([wx0 - 4, wy1 - 12, wx1 + 4, wy1 + 2], fill=(82, 86, 92))
            elif style == "bazaar" and r == rows - 1:
                # Ground floor striped shop awning
                d.rectangle([x0 + 2, y0 + 8, x0 + cell_w - 2, y0 + 24], fill=(186, 46, 38) if c % 2 == 0 else (22, 118, 72))

            if lit:
                glow = (255, 222, 148) if style != "com" else (206, 232, 255)
                de.rectangle([wx0 + 2, wy0 + 2, wx1 - 2, wy1 - 2], fill=glow)

    img.save(os.path.join(TEX_DIR, f"facade_{name}.png"))
    em.save(os.path.join(TEX_DIR, f"facade_{name}_emissive.png"))


def make_shop_signs():
    w, h = 1024, 256
    img = Image.new("RGB", (w, h), (22, 48, 36))
    d = ImageDraw.Draw(img)
    signs = [
        ("KARACHI BIRYANI", (172, 28, 34), (255, 230, 120)),
        ("QUETTA CHAI HOTEL", (18, 108, 62), (255, 255, 240)),
        ("BURNS RD NIHARI", (196, 86, 18), (255, 245, 210)),
        ("SUPER MARKET", (24, 72, 146), (255, 245, 160)),
        ("PSO PAK FUEL", (12, 118, 56), (252, 214, 48)),
        ("DESI KARAHI & BBQ", (134, 24, 52), (255, 224, 140)),
        ("SHALWAR KAMEEZ HOUSE", (36, 92, 108), (255, 236, 172)),
        ("AUTO & TYRE CARE", (46, 56, 72), (255, 206, 62)),
    ]
    font = load_font(22)
    cell_w, cell_h = 256, 128
    for idx, (label, bg, fg) in enumerate(signs):
        col = idx % 4
        row = idx // 4
        x0, y0 = col * cell_w, row * cell_h
        d.rectangle([x0 + 4, y0 + 4, x0 + cell_w - 4, y0 + cell_h - 4], fill=bg, outline=(248, 208, 78), width=5)
        d.rectangle([x0 + 12, y0 + 12, x0 + cell_w - 12, y0 + cell_h - 12], outline=(255, 255, 255), width=2)
        d.text((x0 + cell_w // 2, y0 + cell_h // 2), label, fill=fg, font=font, anchor="mm")
    img.save(os.path.join(TEX_DIR, "shop_signs_atlas.png"))


def make_truck_art():
    """Vibrant Pakistani Truck Art texture for buses, rickshaws, and decorative arches."""
    w, h = 512, 256
    img = Image.new("RGB", (w, h), (18, 110, 62))
    d = ImageDraw.Draw(img)

    # Festive color bands
    d.rectangle([0, 0, w, 40], fill=(214, 38, 42))
    d.rectangle([0, 40, w, 54], fill=(252, 206, 44))
    d.rectangle([0, 54, w, 198], fill=(20, 94, 152))
    d.rectangle([0, 198, w, 214], fill=(252, 206, 44))
    d.rectangle([0, 214, w, h], fill=(18, 122, 68))

    # Decorative geometric triangles & medallions
    for x in range(0, w, 32):
        d.polygon([(x, 40), (x + 16, 10), (x + 32, 40)], fill=(252, 206, 44))
        d.polygon([(x, 214), (x + 16, 248), (x + 32, 214)], fill=(230, 56, 78))

    # Central floral truck-art medallions
    for cx in (64, 192, 320, 448):
        cy = 126
        d.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=(248, 194, 42), outline=(255, 255, 255), width=4)
        d.ellipse([cx - 34, cy - 34, cx + 34, cy + 34], fill=(216, 36, 72))
        d.ellipse([cx - 20, cy - 20, cx + 20, cy + 20], fill=(22, 156, 118))
        d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill=(255, 242, 148))
        for k in range(8):
            ang = k * math.pi / 4.0
            px = int(cx + math.cos(ang) * 38)
            py = int(cy + math.sin(ang) * 38)
            d.ellipse([px - 5, py - 5, px + 5, py + 5], fill=(255, 255, 255))

    img.save(os.path.join(TEX_DIR, "truck_art.png"))


def make_terrain_textures():
    # Grass / Margalla greenery
    g = Image.new("RGB", (256, 256), (62, 118, 56))
    add_noise(g, amount=14, seed=201)
    d = ImageDraw.Draw(g)
    rng = random.Random(202)
    for _ in range(900):
        x, y = rng.randint(0, 255), rng.randint(0, 255)
        d.line([(x, y), (x + rng.randint(-2, 2), y + rng.randint(2, 6))], fill=(46 + rng.randint(0, 32), 106 + rng.randint(0, 35), 42 + rng.randint(0, 22)))
    g.save(os.path.join(TEX_DIR, "grass_park.png"))

    # Karachi Sea View golden sand
    s = Image.new("RGB", (256, 256), (214, 192, 148))
    add_noise(s, amount=10, seed=203)
    ds = ImageDraw.Draw(s)
    for y in range(0, 256, 16):
        ds.line([(0, y), (256, y + 3)], fill=(202, 178, 134), width=2)
    s.save(os.path.join(TEX_DIR, "sand_beach.png"))

    # Ground urban earth/concrete base
    u = Image.new("RGB", (256, 256), (138, 132, 120))
    add_noise(u, amount=12, seed=204)
    u.save(os.path.join(TEX_DIR, "ground_urban.png"))


if __name__ == "__main__":
    make_app_icons()
    make_road_asphalt()
    make_sidewalk()
    make_facade("residential", (218, 206, 186), (168, 152, 132), (82, 112, 132), 4, 4, 301, "res")
    make_facade("commercial", (176, 192, 204), (88, 104, 118), (64, 122, 158), 6, 6, 302, "com")
    make_facade("bazaar", (216, 184, 148), (154, 108, 76), (76, 94, 112), 4, 4, 303, "bazaar")
    make_facade("islamabad", (236, 234, 228), (186, 182, 172), (74, 114, 138), 4, 4, 304, "res")
    make_shop_signs()
    make_truck_art()
    make_terrain_textures()
    print(f"Generated {len(os.listdir(TEX_DIR))} procedural textures + icon.png successfully!")
