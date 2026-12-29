"""Generate 7 exact 2:1 (26.565 deg) isometric 160x160 architectural blockout references
locked to PULSE's Warm Dusk Tokyo palette for PixelLab create_image_pro.

Usage:
    python godot/tools/make_building_blockouts.py [output_dir]
"""
import os
import sys
from PIL import Image, ImageDraw

OUT_DIR = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "build", "blockouts"
)
os.makedirs(OUT_DIR, exist_ok=True)

OUTLINE = (27, 30, 54, 255)      # #1B1E36
TILE_X = 28
TILE_Y = 14


def iso_box(d: ImageDraw.ImageDraw, tip_x: int, tip_y: int, w_u: float, d_u: float, h: int,
            c_left, c_right, c_top, outline=OUTLINE):
    lx = int(round(w_u * TILE_X))
    ly = int(round(w_u * TILE_Y))
    rx = int(round(d_u * TILE_X))
    ry = int(round(d_u * TILE_Y))
    F = (tip_x, tip_y)
    L = (tip_x - lx, tip_y - ly)
    R = (tip_x + rx, tip_y - ry)
    B = (tip_x - lx + rx, tip_y - ly - ry)
    Ft, Lt, Rt, Bt = (F[0], F[1] - h), (L[0], L[1] - h), (R[0], R[1] - h), (B[0], B[1] - h)
    # Draw faces
    d.polygon([L, F, Ft, Lt], fill=c_left, outline=outline)
    d.polygon([F, R, Rt, Ft], fill=c_right, outline=outline)
    d.polygon([Lt, Ft, Rt, Bt], fill=c_top, outline=outline)
    # Re-stroke crisp outer silhouette & front spine
    d.line([L, F, R, Rt, Bt, Lt, L], fill=outline, width=2)
    d.line([F, Ft], fill=outline, width=1)
    d.line([Lt, Ft, Rt], fill=outline, width=1)
    return {"F": F, "L": L, "R": R, "B": B, "Ft": Ft, "Lt": Lt, "Rt": Rt, "Bt": Bt}


def face_poly(base_p, u0, u1, v0, v1, dx, dy):
    """Sub-rectangle lying flat on a 2:1 wall plane starting from base_p along (dx, -dy)."""
    p0 = (base_p[0] + dx * u0, base_p[1] - dy * u0 - v0)
    p1 = (base_p[0] + dx * u1, base_p[1] - dy * u1 - v0)
    p2 = (base_p[0] + dx * u1, base_p[1] - dy * u1 - v1)
    p3 = (base_p[0] + dx * u0, base_p[1] - dy * u0 - v1)
    return [p0, p1, p2, p3]


def make_kairo_mart():
    im = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b = iso_box(d, 66, 152, 2.0, 3.0, 68, (107, 61, 56, 255), (138, 81, 71, 255), (115, 107, 125, 255))
    # SE storefront window & warm glow
    d.polygon(face_poly(b["F"], 0.14, 0.72, 10, 34, 84, 42), fill=(255, 208, 120, 255), outline=OUTLINE)
    # SE doorway on right
    d.polygon(face_poly(b["F"], 0.76, 0.94, 0, 38, 84, 42), fill=(74, 50, 41, 255), outline=OUTLINE)
    # SE slanted awning above window
    awn = [
        (b["F"][0] + 8, b["F"][1] - 4 - 44),
        (b["F"][0] + 82, b["F"][1] - 41 - 44),
        (b["F"][0] + 92, b["F"][1] - 32 - 32),
        (b["F"][0] + 18, b["F"][1] + 5 - 32),
    ]
    d.polygon(awn, fill=(217, 147, 56, 255), outline=OUTLINE)
    # Upper 2nd floor window on SW wall
    d.polygon(face_poly(b["F"], 0.28, 0.72, 42, 56, -56, 28), fill=(255, 208, 120, 255), outline=OUTLINE)
    # Rooftop AC box & dish
    iso_box(d, 74, 62, 0.7, 0.9, 14, (94, 104, 133, 255), (145, 136, 154, 255), (196, 188, 201, 255))
    d.ellipse([102, 26, 120, 44], fill=(145, 136, 154, 255), outline=OUTLINE, width=2)
    im.save(os.path.join(OUT_DIR, "blk_kairo_mart.png"))


def make_mod_forge():
    im = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b = iso_box(d, 66, 152, 2.0, 3.0, 58, (49, 55, 77, 255), (68, 76, 102, 255), (94, 104, 133, 255))
    # SW side workshop door
    d.polygon(face_poly(b["F"], 0.30, 0.70, 0, 36, -56, 28), fill=(38, 40, 54, 255), outline=OUTLINE)
    # SE open forge tool bay (warm amber interior)
    d.polygon(face_poly(b["F"], 0.12, 0.88, 10, 38, 84, 42), fill=(217, 147, 56, 255), outline=OUTLINE)
    # Awning over tool bay
    awn = [
        (b["F"][0] + 6, b["F"][1] - 3 - 44),
        (b["F"][0] + 80, b["F"][1] - 40 - 44),
        (b["F"][0] + 90, b["F"][1] - 31 - 34),
        (b["F"][0] + 16, b["F"][1] + 6 - 34),
    ]
    d.polygon(awn, fill=(68, 76, 102, 255), outline=OUTLINE)
    # Roof exhaust pipes & gear sign
    iso_box(d, 48, 76, 0.25, 0.25, 24, (138, 81, 71, 255), (168, 104, 91, 255), (217, 147, 56, 255))
    iso_box(d, 64, 68, 0.25, 0.25, 18, (138, 81, 71, 255), (168, 104, 91, 255), (217, 147, 56, 255))
    d.ellipse([96, 16, 118, 38], fill=(255, 208, 120, 255), outline=OUTLINE, width=2)
    im.save(os.path.join(OUT_DIR, "blk_mod_forge.png"))


def make_style_boutique():
    im = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b = iso_box(d, 66, 152, 2.0, 3.0, 58, (115, 107, 125, 255), (196, 188, 201, 255), (94, 87, 104, 255))
    # SE glass fashion display & door
    d.polygon(face_poly(b["F"], 0.12, 0.56, 8, 36, 84, 42), fill=(124, 224, 219, 255), outline=OUTLINE)
    d.polygon(face_poly(b["F"], 0.62, 0.88, 0, 38, 84, 42), fill=(51, 158, 166, 255), outline=OUTLINE)
    # SW side display window
    d.polygon(face_poly(b["F"], 0.22, 0.78, 16, 38, -56, 28), fill=(227, 140, 156, 255), outline=OUTLINE)
    # Scalloped pastel mint/cream awning over SE storefront
    awn = [
        (b["F"][0] + 6, b["F"][1] - 3 - 44),
        (b["F"][0] + 80, b["F"][1] - 40 - 44),
        (b["F"][0] + 90, b["F"][1] - 32 - 34),
        (b["F"][0] + 16, b["F"][1] + 5 - 34),
    ]
    d.polygon(awn, fill=(107, 140, 112, 255), outline=OUTLINE)
    # Roof planters
    d.ellipse([44, 48, 70, 74], fill=(72, 102, 83, 255), outline=OUTLINE, width=2)
    d.ellipse([96, 28, 120, 52], fill=(72, 102, 83, 255), outline=OUTLINE, width=2)
    im.save(os.path.join(OUT_DIR, "blk_style_boutique.png"))


def make_chip_arcade():
    im = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b = iso_box(d, 94, 152, 3.0, 2.0, 52, (181, 84, 105, 255), (125, 53, 73, 255), (227, 140, 156, 255))
    # SW wide arcade booth window & counter
    d.polygon(face_poly(b["F"], 0.14, 0.86, 12, 38, -84, 42), fill=(38, 40, 54, 255), outline=OUTLINE)
    d.polygon(face_poly(b["F"], 0.14, 0.86, 4, 14, -84, 42), fill=(255, 208, 120, 255), outline=OUTLINE)
    # SE side gacha vending machine panel
    d.polygon(face_poly(b["F"], 0.25, 0.78, 8, 34, 56, 28), fill=(51, 158, 166, 255), outline=OUTLINE)
    # Giant gacha capsule glass dome on roof
    d.ellipse([50, 14, 114, 72], fill=(124, 224, 219, 255), outline=OUTLINE, width=2)
    for cx, cy, col in [(68, 44, (255, 208, 120, 255)), (86, 38, (227, 140, 156, 255)), (96, 52, (51, 158, 166, 255)), (76, 54, (51, 158, 166, 255))]:
        d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=col, outline=OUTLINE, width=1)
    im.save(os.path.join(OUT_DIR, "blk_chip_arcade.png"))


def make_data_cafe():
    im = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b = iso_box(d, 80, 152, 2.0, 2.0, 50, (107, 73, 56, 255), (196, 188, 201, 255), (140, 99, 74, 255))
    # SW coffee counter window + awning
    d.polygon(face_poly(b["F"], 0.12, 0.88, 14, 38, -56, 28), fill=(38, 40, 54, 255), outline=OUTLINE)
    d.polygon(face_poly(b["F"], 0.12, 0.88, 4, 14, -56, 28), fill=(140, 99, 74, 255), outline=OUTLINE)
    awn = [
        (b["F"][0] - 6, b["F"][1] - 3 - 40),
        (b["F"][0] - 54, b["F"][1] - 27 - 40),
        (b["F"][0] - 62, b["F"][1] - 18 - 30),
        (b["F"][0] - 14, b["F"][1] + 6 - 30),
    ]
    d.polygon(awn, fill=(181, 84, 105, 255), outline=OUTLINE)
    # SE arched cottage window
    d.polygon(face_poly(b["F"], 0.25, 0.72, 16, 36, 56, 28), fill=(255, 208, 120, 255), outline=OUTLINE)
    # Pitched roof triangle + giant teacup sign
    d.ellipse([60, 22, 98, 56], fill=(51, 158, 166, 255), outline=OUTLINE, width=2)
    d.ellipse([64, 24, 94, 36], fill=(107, 73, 56, 255), outline=OUTLINE, width=1)
    im.save(os.path.join(OUT_DIR, "blk_data_cafe.png"))


def make_task_hall():
    im = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b = iso_box(d, 94, 152, 3.0, 2.0, 62, (145, 136, 154, 255), (115, 107, 125, 255), (72, 102, 83, 255))
    # SW wide guild task counter screen
    d.polygon(face_poly(b["F"], 0.16, 0.84, 10, 40, -84, 42), fill=(51, 158, 166, 255), outline=OUTLINE)
    # SE cork bounty bulletin board
    d.polygon(face_poly(b["F"], 0.20, 0.80, 16, 40, 56, 28), fill=(140, 99, 74, 255), outline=OUTLINE)
    # Roof solar panels + small antenna
    d.polygon([(36, 66), (72, 48), (94, 59), (58, 77)], fill=(49, 55, 77, 255), outline=OUTLINE)
    d.line([(76, 48), (76, 22)], fill=OUTLINE, width=3)
    d.ellipse([72, 18, 80, 26], fill=(255, 208, 120, 255), outline=OUTLINE, width=1)
    im.save(os.path.join(OUT_DIR, "blk_task_hall.png"))


def make_quarantine_gate():
    im = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Tall twin cyber pillars + arch, 2x1 SW-facing, strictly flush on ground (zero pedestal slab!)
    b = iso_box(d, 94, 152, 2.0, 1.0, 84, (38, 40, 54, 255), (27, 30, 54, 255), (83, 89, 112, 255))
    # Big glowing golden-amber archway cutout on SW front face
    d.polygon(face_poly(b["F"], 0.18, 0.82, 0, 62, -56, 28), fill=(255, 208, 120, 255), outline=OUTLINE)
    # Teal side pillar strips
    d.polygon(face_poly(b["F"], 0.06, 0.14, 14, 68, -56, 28), fill=(124, 224, 219, 255), outline=OUTLINE)
    d.polygon(face_poly(b["F"], 0.86, 0.94, 14, 68, -56, 28), fill=(124, 224, 219, 255), outline=OUTLINE)
    # Warning amber beacons on roof
    d.ellipse([58, 38, 68, 48], fill=(217, 147, 56, 255), outline=OUTLINE, width=1)
    d.ellipse([86, 52, 96, 62], fill=(217, 147, 56, 255), outline=OUTLINE, width=1)
    im.save(os.path.join(OUT_DIR, "blk_quarantine_gate.png"))


if __name__ == "__main__":
    make_kairo_mart()
    make_mod_forge()
    make_style_boutique()
    make_chip_arcade()
    make_data_cafe()
    make_task_hall()
    make_quarantine_gate()
    print("Generated 7 exact 2:1 isometric 160x160 blockouts in", OUT_DIR)
