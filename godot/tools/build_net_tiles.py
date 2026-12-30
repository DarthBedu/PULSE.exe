"""Deterministic crisp 48x48 weathered pixel-art floor tile generator
locked to PULSE's Warm Dusk Tokyo Palette (zero smooth gradients / zero blur)."""
import os
from PIL import Image

OUT_DIR = r"c:\Work\pulse\godot\assets\sprites\net\tiles"
os.makedirs(OUT_DIR, exist_ok=True)
S = 48


def hex_rgb(h: str):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


PAL = {
    "outline": hex_rgb("#1B1E36"),
    "shadow_mid": hex_rgb("#2B2A42"),
    "shadow_lt": hex_rgb("#3D3B56"),
    # Warm Dusk Stone (Central Plaza — weathered slate-taupe pavers)
    "stone_deep": hex_rgb("#3B3645"),
    "stone_dk": hex_rgb("#484252"),
    "stone_mid": hex_rgb("#5A5364"),
    "stone_lt": hex_rgb("#686073"),
    "stone_hi": hex_rgb("#787084"),
    # Muted Dusk Terracotta (Market Street — calm Warm Dusk saturation <= 25%)
    "terra_deep": hex_rgb("#4A3939"),
    "terra_dk": hex_rgb("#5A4645"),
    "terra_mid": hex_rgb("#6D5553"),
    "terra_lt": hex_rgb("#7D6360"),
    "terra_hi": hex_rgb("#8C716D"),
    # Warm Walnut-Cedar (2F Terrace — calm Warm Dusk saturation <= 25%)
    "cedar_deep": hex_rgb("#3F3431"),
    "cedar_dk": hex_rgb("#4E403C"),
    "cedar_mid": hex_rgb("#615049"),
    "cedar_lt": hex_rgb("#725E56"),
    "cedar_hi": hex_rgb("#826C62"),
    # Twilight Slate-Indigo (Transit Lanes — calm saturation <= 25%)
    "transit_deep": hex_rgb("#2E3240"),
    "transit_dk": hex_rgb("#3A4052"),
    "transit_mid": hex_rgb("#495066"),
    "transit_lt": hex_rgb("#5A627A"),
    "transit_hi": hex_rgb("#6A738D"),
    # Dusk Teal & Warm Amber micro-accents
    "teal_dk": hex_rgb("#2B545E"),
    "teal_mid": hex_rgb("#3E7B85"),
    "teal_hi": hex_rgb("#5FA0A8"),
    "gold_dk": hex_rgb("#7D5F3D"),
    "gold_mid": hex_rgb("#A68153"),
    "gold_lt": hex_rgb("#C49F6E"),
    # Dusty Sage-Olive (Park Grass — calm saturation <= 25%)
    "green_deep": hex_rgb("#33403A"),
    "green_dk": hex_rgb("#3E4F46"),
    "green_mid": hex_rgb("#4E6156"),
    "green_lt": hex_rgb("#5F7366"),
    "green_hi": hex_rgb("#6F8576"),
    # Charcoal Slate (B1 Undercroft — value ~34-44%, saturation <= 22% so dark sprites pop)
    "slate_deep": hex_rgb("#343745"),
    "slate_dk": hex_rgb("#414557"),
    "slate_mid": hex_rgb("#51566B"),
    "slate_lt": hex_rgb("#61677E"),
    "slate_hi": hex_rgb("#727991"),
    # Quarantine Sunset Rust (calm value ~35-44%, saturation <= 24% — zero monochrome wash)
    "qrust_deep": hex_rgb("#3E3033"),
    "qrust_dk": hex_rgb("#4D3C40"),
    "qrust_mid": hex_rgb("#5E4A4E"),
    "qrust_lt": hex_rgb("#70595D"),
    "qrust_hi": hex_rgb("#80686C"),
    "qamber_dk": hex_rgb("#8F6446"),
    "qamber_mid": hex_rgb("#B58059"),
    # Old Net Archive Twilight Violet (calm value ~36-45%, saturation <= 24%)
    "arch_deep": hex_rgb("#353045"),
    "arch_dk": hex_rgb("#423C57"),
    "arch_mid": hex_rgb("#524B6B"),
    "arch_lt": hex_rgb("#635B80"),
    "arch_hi": hex_rgb("#766D96"),
}


def set_px(px, x: int, y: int, c):
    px[x % S, y % S] = c


def make_plaza_ivory():
    """Weathered 48x48 Warm Dusk stone pavers with 3-tone variation, hairline cracks, pebbles & brass pins."""
    img = Image.new("RGBA", (S, S), PAL["stone_mid"])
    px = img.load()
    q = 24
    for qy in (0, q):
        for qx in (0, q):
            alt = (qx == q) ^ (qy == q)
            if qx == 0 and qy == 0:
                base, hi, sh = PAL["stone_lt"], PAL["stone_hi"], PAL["stone_mid"]
            elif alt:
                base, hi, sh = PAL["stone_mid"], PAL["stone_lt"], PAL["stone_dk"]
            else:
                base, hi, sh = PAL["stone_dk"], PAL["stone_mid"], PAL["stone_deep"]
            for y in range(q):
                for x in range(q):
                    c = base
                    if x == 0 or y == 0:
                        c = PAL["stone_deep"]
                    elif x == 1 or y == 1:
                        c = hi if (x + y) % 5 != 0 else base
                    elif x == q - 1 or y == q - 1:
                        c = sh
                    elif (x == 2 and y % 4 == 0) or (y == 2 and x % 5 == 0):
                        c = hi
                    px[qx + x, qy + y] = c
            # Chipped corner weathering + surface pebbles
            px[qx + 1, qy + 1] = PAL["stone_deep"]
            px[qx + 5, qy + 6] = sh
            px[qx + 6, qy + 6] = hi
            px[qx + 15, qy + 18] = sh
            px[qx + 18, qy + 8] = hi
            px[qx + 11, qy + 13] = sh
    # Hairline diagonal crack in bottom-left paver
    for dx, dy in [(6, 30), (7, 31), (8, 31), (9, 32), (10, 33), (11, 34), (10, 34)]:
        set_px(px, dx, dy, PAL["stone_deep"])
    # Subtle micro-crack in top-right paver
    for dx, dy in [(36, 9), (37, 10), (38, 10), (39, 11)]:
        set_px(px, dx, dy, PAL["stone_dk"])
    # Tiny pebble cluster in bottom-right mortar corner
    for dx, dy, col in [(26, 26, PAL["stone_hi"]), (27, 26, PAL["stone_deep"]), (44, 43, PAL["stone_lt"]), (4, 22, PAL["stone_hi"])]:
        set_px(px, dx, dy, col)
    # Recessed brass intersection medallion
    for dx, dy in [(23, 23), (24, 23), (23, 24), (24, 24)]:
        set_px(px, dx, dy, PAL["stone_deep"])
    set_px(px, 24, 24, PAL["gold_dk"])
    set_px(px, 23, 23, PAL["gold_mid"])
    img.save(os.path.join(OUT_DIR, "tile_plaza_ivory.png"))


def make_market_terracotta():
    """Weathered 48x48 staggered terracotta street bricks with 3-tone variation, mortar chips & grit."""
    img = Image.new("RGBA", (S, S), PAL["terra_mid"])
    px = img.load()
    rows = 4
    rh = S // rows  # 12px tall bricks
    bw = 24
    for row in range(rows):
        y0 = row * rh
        offset = (row % 2) * 12
        for col in range(2):
            x0 = (col * bw + offset) % S
            tone = (row * 3 + col * 2) % 3
            if tone == 0:
                body, hi, sh = PAL["terra_lt"], PAL["terra_hi"], PAL["terra_mid"]
            elif tone == 1:
                body, hi, sh = PAL["terra_mid"], PAL["terra_lt"], PAL["terra_dk"]
            else:
                body, hi, sh = PAL["terra_dk"], PAL["terra_mid"], PAL["terra_deep"]
            for y in range(rh):
                for x in range(bw):
                    gx = (x0 + x) % S
                    gy = y0 + y
                    if y == 0 or x == 0:
                        c = PAL["terra_deep"]
                    elif y == 1 or (x == 1 and y < rh - 1):
                        c = hi if (x + row) % 6 != 0 else body
                    elif y == rh - 1 or x == bw - 1:
                        c = sh
                    else:
                        c = body
                    px[gx, gy] = c
            # Grit, worn spots & corner chips
            set_px(px, x0 + 5, y0 + 5, sh)
            set_px(px, x0 + 6, y0 + 5, hi)
            set_px(px, x0 + 16, y0 + 7, sh)
            set_px(px, x0 + 11, y0 + 3, hi)
            set_px(px, x0 + 19, y0 + 9, PAL["terra_deep"])
            if (row + col) % 2 == 0:
                set_px(px, x0 + 8, y0 + 8, PAL["terra_deep"])
                set_px(px, x0 + 9, y0 + 9, PAL["terra_deep"])
            # Mortar moss/dust speck
            set_px(px, x0, y0 + 4, PAL["cedar_dk"])
    # Occasional warm dusk grit speck across joints
    for gx, gy in [(12, 12), (36, 24), (24, 36), (11, 47)]:
        set_px(px, gx, gy, PAL["gold_dk"])
    img.save(os.path.join(OUT_DIR, "tile_market_terracotta.png"))


def make_transit_cobalt():
    """Weathered 48x48 twilight slate-indigo transit slabs with beveled seams, dusk-teal dashes & rivets."""
    img = Image.new("RGBA", (S, S), PAL["transit_mid"])
    px = img.load()
    for y in range(S):
        for x in range(S):
            c = PAL["transit_mid"]
            if x == 0 or y == 0 or x == 47 or y == 47:
                c = PAL["transit_deep"]
            elif x == 1 or y == 1:
                c = PAL["transit_lt"]
            elif x == 46 or y == 46:
                c = PAL["transit_dk"]
            elif x == 23 or x == 24:
                c = PAL["transit_dk"] if (y % 12 >= 6) else PAL["teal_dk"]
                if (y % 12 in (1, 2, 3, 4)):
                    c = PAL["teal_mid"] if x == 23 else PAL["teal_hi"]
            elif y == 23 or y == 24:
                c = PAL["transit_dk"]
                if x % 12 < 5:
                    c = PAL["transit_lt"] if y == 23 else PAL["transit_dk"]
            elif 4 <= x <= 43 and 4 <= y <= 43 and (x == 4 or x == 43 or y == 4 or y == 43):
                c = PAL["transit_dk"]
            # Subtle brushed asphalt grain
            elif ((x * 7 + y * 13) % 29 == 0):
                c = PAL["transit_dk"]
            elif ((x * 11 + y * 5) % 37 == 0):
                c = PAL["transit_lt"]
            px[x, y] = c
    # Recessed brass corner bolts
    for bx, by in [(6, 6), (40, 6), (6, 40), (40, 40)]:
        set_px(px, bx, by, PAL["transit_deep"])
        set_px(px, bx + 1, by, PAL["gold_dk"])
        set_px(px, bx, by + 1, PAL["gold_dk"])
        set_px(px, bx + 1, by + 1, PAL["transit_lt"])
    # Tire scuff marks along transit lanes
    for sx in range(11, 18):
        set_px(px, sx, 14, PAL["transit_dk"])
        set_px(px, sx + 18, 34, PAL["transit_dk"])
    img.save(os.path.join(OUT_DIR, "tile_transit_cobalt.png"))


def make_park_grass():
    """Weathered 48x48 dusty sage-olive twilight turf with layered tufts, clover & small cream blossoms."""
    img = Image.new("RGBA", (S, S), PAL["green_mid"])
    px = img.load()
    for y in range(S):
        for x in range(S):
            h = (x * 17 + y * 31) % 23
            if h < 4:
                px[x, y] = PAL["green_dk"]
            elif h == 21:
                px[x, y] = PAL["green_lt"]
            else:
                px[x, y] = PAL["green_mid"]
    # Layered grass tufts
    tufts = [
        (5, 7), (16, 13), (31, 8), (41, 18), (9, 27), (24, 32),
        (38, 36), (14, 43), (29, 21), (4, 38), (42, 6), (22, 4)
    ]
    for tx, ty in tufts:
        set_px(px, tx, ty, PAL["green_deep"])
        set_px(px, tx + 1, ty, PAL["green_dk"])
        set_px(px, tx + 2, ty, PAL["green_deep"])
        set_px(px, tx, ty - 1, PAL["green_lt"])
        set_px(px, tx + 1, ty - 2, PAL["green_hi"])
        set_px(px, tx + 2, ty - 1, PAL["green_lt"])
    # Clover patches
    for cx, cy in [(12, 19), (34, 27), (20, 39)]:
        set_px(px, cx, cy, PAL["green_dk"])
        set_px(px, cx + 1, cy, PAL["green_hi"])
        set_px(px, cx, cy + 1, PAL["green_lt"])
        set_px(px, cx - 1, cy, PAL["green_lt"])
    # Warm dusk tiny flowers
    for fx, fy in [(13, 25), (36, 15), (7, 41)]:
        set_px(px, fx, fy, PAL["gold_lt"])
        set_px(px, fx + 1, fy, PAL["gold_mid"])
        set_px(px, fx, fy + 1, PAL["green_deep"])
    img.save(os.path.join(OUT_DIR, "tile_park_grass.png"))


def make_terrace_cedar():
    """Weathered 48x48 warm walnut-cedar deck planks with wood grain, knots & nail heads."""
    img = Image.new("RGBA", (S, S), PAL["cedar_mid"])
    px = img.load()
    planks = 6
    ph = S // planks  # 8px planks
    for plank in range(planks):
        y0 = plank * ph
        joint_x = (plank * 17 + 7) % S
        tone = plank % 3
        body = PAL["cedar_lt"] if tone == 0 else (PAL["cedar_mid"] if tone == 1 else PAL["cedar_dk"])
        hi = PAL["cedar_hi"] if tone == 0 else (PAL["cedar_lt"] if tone == 1 else PAL["cedar_mid"])
        sh = PAL["cedar_mid"] if tone == 0 else (PAL["cedar_dk"] if tone == 1 else PAL["cedar_deep"])
        for y in range(ph):
            for x in range(S):
                if y == 0:
                    c = PAL["cedar_deep"]
                elif y == 1:
                    c = hi if (x + plank * 3) % 7 != 0 else body
                elif y == ph - 1:
                    c = sh
                elif x == joint_x:
                    c = PAL["cedar_deep"]
                else:
                    c = body
                px[x, y0 + y] = c
        # Wood grain streaks
        for gx in range(10):
            set_px(px, joint_x + 8 + gx, y0 + 3, sh)
            if gx % 2 == 0:
                set_px(px, joint_x + 22 + gx, y0 + 5, hi)
        # Subtle wood knot
        if plank in (1, 4):
            kx = (joint_x + 19) % S
            set_px(px, kx, y0 + 4, PAL["cedar_deep"])
            set_px(px, kx + 1, y0 + 4, sh)
            set_px(px, kx, y0 + 3, sh)
        # Nail heads flanking butt joint
        for nx in (joint_x - 2, joint_x + 2):
            set_px(px, nx, y0 + 2, PAL["cedar_deep"])
            set_px(px, nx, y0 + 5, PAL["cedar_deep"])
            set_px(px, nx + 1, y0 + 2, hi)
    img.save(os.path.join(OUT_DIR, "tile_terrace_cedar.png"))


def make_undercroft_slate():
    """Weathered 48x48 B1 concrete & recessed diamond-plate steel grate with rivets & wear."""
    img = Image.new("RGBA", (S, S), PAL["slate_mid"])
    px = img.load()
    for y in range(S):
        for x in range(S):
            c = PAL["slate_mid"]
            if x == 0 or y == 0 or x == 47 or y == 47:
                c = PAL["outline"]
            elif x == 1 or y == 1:
                c = PAL["slate_lt"]
            elif x == 46 or y == 46:
                c = PAL["slate_dk"]
            elif 8 <= x <= 39 and 8 <= y <= 39:
                # Recessed industrial grating vent
                if x in (8, 39) or y in (8, 39):
                    c = PAL["slate_deep"]
                elif x == 9 or y == 9:
                    c = PAL["slate_lt"]
                elif ((x + y) % 6 == 0) and ((x - y) % 6 == 0):
                    # Diamond plate lug
                    c = PAL["slate_lt"]
                elif (x % 4 == 0) or (y % 4 == 0):
                    c = PAL["slate_dk"]
                else:
                    c = PAL["shadow_mid"]
            elif (x + y * 3) % 23 == 0:
                c = PAL["slate_dk"]
            elif (x * 5 + y) % 31 == 0:
                c = PAL["slate_lt"]
            px[x, y] = c
    # Corner rivets & scuff marks
    for rx, ry in [(4, 4), (42, 4), (4, 42), (42, 42)]:
        set_px(px, rx, ry, PAL["slate_deep"])
        set_px(px, rx + 1, ry + 1, PAL["gold_dk"])
    for cx, cy in [(3, 21), (4, 22), (5, 22), (43, 14), (44, 15)]:
        set_px(px, cx, cy, PAL["slate_deep"])
    # Subtle warm rust speck near grate edge
    set_px(px, 8, 28, PAL["terra_dk"])
    set_px(px, 9, 29, PAL["terra_dk"])
    img.save(os.path.join(OUT_DIR, "tile_undercroft_slate.png"))


def make_quarantine_rust():
    """Weathered 48x48 industrial sunset-rust steel deck plate with hazard rivets & vents."""
    img = Image.new("RGBA", (S, S), PAL["qrust_mid"])
    px = img.load()
    for y in range(S):
        for x in range(S):
            c = PAL["qrust_mid"]
            if x == 0 or y == 0 or x == 47 or y == 47:
                c = PAL["outline"]
            elif x == 1 or y == 1:
                c = PAL["qrust_hi"]
            elif x == 46 or y == 46:
                c = PAL["qrust_deep"]
            elif 10 <= x <= 37 and 10 <= y <= 37:
                if x in (10, 37) or y in (10, 37):
                    c = PAL["qrust_deep"]
                elif x == 11 or y == 11:
                    c = PAL["qrust_lt"]
                elif (x + y) % 8 == 0:
                    c = PAL["qrust_lt"]
                elif (x % 6 == 0) and (y % 6 == 0):
                    c = PAL["qrust_dk"]
            elif (x * 9 + y * 15) % 27 == 0:
                c = PAL["qrust_dk"]
            elif (x * 5 + y * 11) % 33 == 0:
                c = PAL["qrust_lt"]
            px[x, y] = c
    # Industrial corner hazard bolts
    for bx, by in [(4, 4), (42, 4), (4, 42), (42, 42)]:
        set_px(px, bx, by, PAL["qrust_deep"])
        set_px(px, bx + 1, by, PAL["qamber_mid"])
        set_px(px, bx, by + 1, PAL["qamber_dk"])
        set_px(px, bx + 1, by + 1, PAL["qrust_deep"])
    # Scorch / scratch streak
    for i in range(6):
        set_px(px, 16 + i, 5 + (i % 2), PAL["qrust_deep"])
    img.save(os.path.join(OUT_DIR, "tile_quarantine_rust.png"))


def make_archive_violet():
    """Weathered 48x48 twilight-violet data-stone pavers with etched rune inlay & corner wear."""
    img = Image.new("RGBA", (S, S), PAL["arch_mid"])
    px = img.load()
    q = 24
    for qy in (0, q):
        for qx in (0, q):
            alt = (qx == q) ^ (qy == q)
            base = PAL["arch_lt"] if not alt else PAL["arch_mid"]
            hi = PAL["arch_hi"] if not alt else PAL["arch_lt"]
            sh = PAL["arch_mid"] if not alt else PAL["arch_dk"]
            for y in range(q):
                for x in range(q):
                    c = base
                    if x == 0 or y == 0:
                        c = PAL["arch_deep"]
                    elif x == 1 or y == 1:
                        c = hi
                    elif x == q - 1 or y == q - 1:
                        c = sh
                    elif (x in (5, 18) and 5 <= y <= 18) or (y in (5, 18) and 5 <= x <= 18):
                        c = PAL["arch_dk"] if ((x + y) % 4 != 0) else base
                    px[qx + x, qy + y] = c
            # Subtle wear & speck
            set_px(px, qx + 8, qy + 9, sh)
            set_px(px, qx + 14, qy + 15, hi)
            set_px(px, qx + 11, qy + 3, PAL["arch_deep"])
    # Hairline crack across top-left rune slab
    for dx, dy in [(9, 12), (10, 13), (11, 13), (12, 14)]:
        set_px(px, dx, dy, PAL["arch_deep"])
    # Etched twilight-teal data rune intersection pin
    for dx, dy in [(23, 23), (24, 23), (23, 24), (24, 24)]:
        set_px(px, dx, dy, PAL["arch_deep"])
    set_px(px, 24, 24, PAL["teal_mid"])
    set_px(px, 23, 23, PAL["teal_hi"])
    img.save(os.path.join(OUT_DIR, "tile_archive_violet.png"))


if __name__ == "__main__":
    make_plaza_ivory()
    make_market_terracotta()
    make_transit_cobalt()
    make_park_grass()
    make_terrace_cedar()
    make_undercroft_slate()
    make_quarantine_rust()
    make_archive_violet()
    print(f"Generated 8 Warm Dusk Tokyo {S}x{S} Net floor tiles in {OUT_DIR}")
