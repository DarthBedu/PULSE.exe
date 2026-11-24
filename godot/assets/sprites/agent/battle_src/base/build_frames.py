"""
Build 26 battle sprite frames for Tensor Grid Base (PULSE game).
Downloads animation frames from PixelLab, composites each onto a 149x133
transparent canvas with feet anchored at (75, 119), saves 00.png..25.png
and base_strip.png.
"""
import os
import io
import urllib.request
from PIL import Image

OUT_DIR = os.path.dirname(os.path.abspath(__file__))
FRAME_W, FRAME_H = 149, 133
ANCHOR_X, ANCHOR_Y = 75, 119  # feet position in output canvas

def download_frame(url, timeout=60):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return Image.open(io.BytesIO(r.read())).convert("RGBA")

def place_on_canvas(src_img):
    """Place src_img on 149x133 transparent canvas, bottom-centre at ANCHOR."""
    bbox = src_img.getbbox()
    if bbox is None:
        return Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))

    x0, y0, x1, y1 = bbox
    foot_x_in_src = (x0 + x1) // 2
    foot_y_in_src = y1 - 1

    offset_x = ANCHOR_X - foot_x_in_src
    offset_y = ANCHOR_Y - foot_y_in_src

    canvas = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    # Clamp paste position so we never try to draw outside canvas
    px, py = offset_x, offset_y
    canvas.paste(src_img, (px, py), src_img)
    return canvas

BASE = (
    "https://backblaze.pixellab.ai/file/pixellab-characters"
    "/aba97d54-1215-4dd0-ba85-a4ea91702eb6"
    "/b02bec3b-58fb-4695-b35e-374867c3c2b2/animations"
)

URLS = {
    "idle":   BASE + "/d0276845-06eb-43b8-8b10-2afa8ff6fe25/east/{i}.png?t=1795504533922",
    "move":   BASE + "/7f45530b-002d-4648-b634-16aee102b5bd/east/{i}.png?t=1795504566736",
    "shoot":  BASE + "/f07b6c22-12db-425a-9ab6-2c8971fd9ac6/east/{i}.png?t=1795504542178",
    "charge": BASE + "/588138b4-d7c1-491d-83d7-a1491c88c056/east/{i}.png?t=1795504537506",
    "hurt":   BASE + "/6381bec3-8fd6-44e0-b47f-f0169486ac34/east/{i}.png?t=1795504539282",
    "sword":  BASE + "/ae0e23b1-8424-407a-aa63-5e3aff2b4e9c/east/{i}.png?t=1795504530072",
}
COUNTS = {"idle": 4, "move": 6, "shoot": 6, "charge": 6, "hurt": 6, "sword": 4}

anim_frames = {}
for name, count in COUNTS.items():
    print(f"Downloading {name} ({count} frames)...")
    anim_frames[name] = [download_frame(URLS[name].format(i=i)) for i in range(count)]

# Build the 26-frame sequence
idle = anim_frames["idle"]
sequence = (
    [idle[i % 4] for i in range(8)] +   # 00-07 idle loop
    anim_frames["move"][:3] +            # 08-10 move
    anim_frames["shoot"][:3] +           # 11-13 shoot
    anim_frames["charge"][:6] +          # 14-19 charge
    anim_frames["sword"][:4] +           # 20-23 sword
    anim_frames["hurt"][:2]              # 24-25 hurt
)
assert len(sequence) == 26

print("Compositing 26 frames...")
output_frames = []
for idx, src in enumerate(sequence):
    canvas = place_on_canvas(src)
    path = os.path.join(OUT_DIR, f"{idx:02d}.png")
    canvas.save(path, "PNG")
    output_frames.append(canvas)
    print(f"  {idx:02d}.png  (src bbox: {src.getbbox()})")

print("Creating base_strip.png...")
strip = Image.new("RGBA", (FRAME_W * 26, FRAME_H), (0, 0, 0, 0))
for i, frame in enumerate(output_frames):
    strip.paste(frame, (i * FRAME_W, 0))
strip.save(os.path.join(OUT_DIR, "base_strip.png"), "PNG")

print("All done.")
