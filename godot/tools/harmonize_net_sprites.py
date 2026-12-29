"""Deterministic Warm Dusk Tokyo pixel-art harmonizer, pedestal stripper, and unique NPC palette builder.
Preserves crisp 1px nearest-neighbor outlines (#1B1E36) and zero blur.
"""
import colorsys
import os
from PIL import Image

NET_DIR = r"c:\Work\pulse\godot\assets\sprites\net"


def harmonize_warm_dusk(img: Image.Image, white_warm: float = 0.86, sat_scale: float = 0.82) -> Image.Image:
    """Pulls harsh pure-white/primary daylight pixels into PULSE's Warm Dusk Tokyo twilight curve."""
    out = img.copy().convert("RGBA")
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            # Preserve deep dark outlines cleanly
            if r < 45 and g < 45 and b < 62:
                px[x, y] = (27, 30, 54, a)
                continue
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            hh, ss, vv = colorsys.rgb_to_hsv(rf, gf, bf)
            # Soften blinding high-value whites & oversaturated primaries toward twilight warmth
            if vv > 0.78 and ss < 0.22:
                vv = 0.78 + (vv - 0.78) * 0.45
                rf, gf, bf = colorsys.hsv_to_rgb(hh, ss, vv)
                # Warm dusk peach-lavender tint on bright walls
                rf = min(1.0, rf * (white_warm + 0.08))
                gf = min(1.0, gf * white_warm)
                bf = min(1.0, bf * (white_warm + 0.04))
            else:
                ss = min(1.0, ss * sat_scale)
                vv = min(0.92, vv * 0.94)
                rf, gf, bf = colorsys.hsv_to_rgb(hh, ss, vv)
                # Subtle dusk warmth
                rf = min(1.0, rf * 1.03)
                gf = min(1.0, gf * 0.97)
                bf = min(1.0, bf * 0.99)
            px[x, y] = (int(rf * 255), int(gf * 255), int(bf * 255), a)
    return out


def strip_dark_pedestal(img: Image.Image, trim_bottom_px: int) -> Image.Image:
    """Trims thick baked floating dark-navy isometric pedestal slabs from legacy gate/kiosk sprites
    and seals the clean bottom outline so the structure sits flush on floor tiles."""
    src = img.convert("RGBA")
    w, h = src.size
    # Find bottom-most opaque pixel
    max_y = h - 1
    px = src.load()
    for y in range(h - 1, -1, -1):
        if any(px[x, y][3] > 16 for x in range(w)):
            max_y = y
            break
    cut_y = max(0, max_y - trim_bottom_px)
    # Shift upper portion down so bottom sits neatly near bottom of canvas
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    crop = src.crop((0, 0, w, cut_y + 1))
    paste_y = h - 4 - crop.size[1]
    out.paste(crop, (0, max(0, paste_y)))
    # Add 1px #1B1E36 ground-contact outline along the newly cut bottom edge
    opx = out.load()
    ny = min(h - 1, max(0, paste_y) + crop.size[1] - 1)
    for x in range(w):
        if opx[x, ny][3] > 16:
            opx[x, ny] = (27, 30, 54, 255)
    return out


def recolor_npc(src_path: str, dst_path: str, accent_from_hue: tuple[float, float], accent_to_hue: float,
                hair_tint: tuple[float, float, float], coat_tint: tuple[float, float, float]) -> None:
    """Generates a distinct, readable pixel-art NPC variant by remapping outfit accent, hair, and coat tones."""
    img = Image.open(src_path).convert("RGBA")
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            if r < 34 and g < 34 and b < 46:
                continue
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            hh, ss, vv = colorsys.rgb_to_hsv(rf, gf, bf)
            # Protect skin tones (warm peach hue 0.01..0.11, medium-high value, low-mid sat)
            is_skin = (0.0 <= hh <= 0.11 or hh >= 0.95) and (0.14 <= ss <= 0.55) and (vv >= 0.52)
            if is_skin:
                continue
            # Accent recolor (goggles, hoodie trim, scarf, visor)
            in_accent = False
            if accent_from_hue[0] <= accent_from_hue[1]:
                in_accent = (accent_from_hue[0] <= hh <= accent_from_hue[1]) and ss >= 0.30
            else:
                in_accent = (hh >= accent_from_hue[0] or hh <= accent_from_hue[1]) and ss >= 0.30
            if in_accent:
                nr, ng, nb = colorsys.hsv_to_rgb(accent_to_hue, min(0.88, ss * 1.05), min(0.95, vv * 1.04))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif y < int(h * 0.30) and vv < 0.55:
                # Hair region
                nr = min(1.0, rf * hair_tint[0] + 0.06 * hair_tint[0])
                ng = min(1.0, gf * hair_tint[1] + 0.05 * hair_tint[1])
                nb = min(1.0, bf * hair_tint[2] + 0.06 * hair_tint[2])
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif y >= int(h * 0.28):
                # Coat / jacket / uniform tint
                nr = min(1.0, rf * coat_tint[0])
                ng = min(1.0, gf * coat_tint[1])
                nb = min(1.0, bf * coat_tint[2])
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    img.save(dst_path)
    print(f"Created unique NPC sprite: {os.path.basename(dst_path)}")


def main() -> None:
    # 1. Harmonize harsh bright/white buildings to Warm Dusk Tokyo twilight palette
    buildings = [
        ("shop_mod_forge.png", 0.84, 0.78),
        ("shop_style_boutique.png", 0.84, 0.76),
        ("shop_task_hall.png", 0.84, 0.78),
        ("shop_chip_arcade.png", 0.88, 0.82),
        ("shop_data_cafe_v2.png", 0.86, 0.84),
        ("core_fountain_v2.png", 0.86, 0.84),
    ]
    for fname, ww, sat in buildings:
        p = os.path.join(NET_DIR, fname)
        if os.path.exists(p):
            img = Image.open(p)
            harmonize_warm_dusk(img, ww, sat).save(p)
            print(f"Harmonized {fname}")

    # 2. Strip baked floating dark stone pedestals from Quarantine Gate & Newsboard
    for fname, trim_px in [("quarantine_gate.png", 12), ("newsboard_kiosk.png", 10)]:
        p = os.path.join(NET_DIR, fname)
        if os.path.exists(p):
            img = Image.open(p)
            strip_dark_pedestal(img, trim_px).save(p)
            print(f"Stripped pedestal from {fname} (-{trim_px}px)")

    # 3. Generate 6 distinct named NPC sprites so shopkeepers & story NPCs aren't clones!
    # Hex (Mod Forge Mechanic): cobalt-blue trim + steel-teal hair + slate-blue jacket
    recolor_npc(
        os.path.join(NET_DIR, "npc_kairo.png"),
        os.path.join(NET_DIR, "npc_hex.png"),
        (0.04, 0.16), 0.57, (0.75, 1.05, 1.35), (0.88, 0.96, 1.22)
    )
    # Prisma (Style Boutique): mint-emerald scarf/accent + warm rose-violet hair + cream-plum coat
    recolor_npc(
        os.path.join(NET_DIR, "npc_citizen_b.png"),
        os.path.join(NET_DIR, "npc_prisma.png"),
        (0.80, 0.98), 0.44, (1.35, 0.90, 1.25), (1.28, 1.16, 1.26)
    )
    # Pop (PixelPop Arcade Host): coral-gold jacket accent + warm auburn hair + berry-red hoodie
    recolor_npc(
        os.path.join(NET_DIR, "npc_citizen_a.png"),
        os.path.join(NET_DIR, "npc_pop.png"),
        (0.45, 0.62), 0.95, (1.45, 0.95, 0.72), (1.30, 0.85, 0.96)
    )
    # Barista (Byte & Brew 2F Cafe): warm amber-cream apron/scarf + chestnut hair + cedar-brown coat
    recolor_npc(
        os.path.join(NET_DIR, "npc_citizen_b.png"),
        os.path.join(NET_DIR, "npc_barista.png"),
        (0.80, 0.98), 0.10, (1.42, 1.02, 0.75), (1.35, 1.08, 0.88)
    )
    # Sentinel (Quarantine Firewall Guard): sunset-amber visor/stripes + charcoal-rust tactical suit
    recolor_npc(
        os.path.join(NET_DIR, "npc_handler.png"),
        os.path.join(NET_DIR, "npc_sentinel.png"),
        (0.25, 0.45), 0.07, (0.95, 0.88, 0.85), (1.18, 0.92, 0.88)
    )
    # Archivist (Old Net Archive 01): twilight-violet trim + silver-lavender hair + deep indigo coat
    recolor_npc(
        os.path.join(NET_DIR, "npc_citizen_a.png"),
        os.path.join(NET_DIR, "npc_archivist.png"),
        (0.45, 0.62), 0.77, (1.38, 1.25, 1.55), (1.02, 0.88, 1.32)
    )


if __name__ == "__main__":
    main()
