# Builds pulse_portrait_artist.png: the hired artist's IRIS bust frames (Aseprite file) laid out in the SAME
# 4 x 4 layout as pulse_portrait.png (the Gemini design), so the pages only swap the picture file.
# Source: office/art/incoming/artist/iris-artist-v1.aseprite (one frame, one layer, 10 faces of 139 x 168 in a row).
# Pixel art is scaled with nearest-neighbour at a whole number (4x), so pixels stay square and sharp.
# Run: C:\Python314\python.exe tools\build_portrait_artist.py
import struct, zlib, os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'office', 'art', 'incoming', 'artist', 'iris-artist-v1.aseprite')
OUT = os.path.join(ROOT, 'pulse_portrait_artist.png')
FW, FH, SCALE = 139, 168, 4
SHEET_W, SHEET_H = 1960, 3344                 # same size as pulse_portrait.png
CELL_W, CELL_H = 440, 787
BG = (37, 35, 58, 255)                        # the Gemini sheet's background, so both designs sit the same
TOP = int(0.11 * CELL_H) - 4 * SCALE          # head starts just under PORTRAIT_TOP (the pages crop 0.11 to 0.95)

# Slot (as in PIC in pulse.html) -> artist frame 0-9. Frames: 0 neutral, 1 neutral talking, 2 smile talking,
# 3 surprised, 4 eyes-closed smile, 5 eyes-closed open smile, 6 laugh, 7 side look, 8 side look pout,
# 9 side look talking. No blink or angry art yet: blink uses neutral (no blinking), angry uses the pout.
SLOTS = {
    'neutral0': 0, 'neutral1': 1, 'happy0': 4, 'happy1': 5,
    'angry0': 8, 'angry1': 9, 'blink': 0, 'half': 0,
    'sad0': 8, 'sad1': 9, 'surprised': 3, 'think': 7,
    'smirk': 2, 'glance': 7, 'yawn': 3, 'shy': 4,
}
PIC_XY = {   # top-left of each cell, as fractions of the sheet (from PIC in pulse.html)
    'neutral0': (0.02041, 0.01196), 'neutral1': (0.26531, 0.01196), 'happy0': (0.5102, 0.01196), 'happy1': (0.7551, 0.01196),
    'angry0': (0.02041, 0.25897), 'angry1': (0.26531, 0.25897), 'blink': (0.5102, 0.25897), 'half': (0.7551, 0.25897),
    'sad0': (0.02041, 0.50598), 'sad1': (0.26531, 0.50598), 'surprised': (0.5102, 0.50598), 'think': (0.7551, 0.50598),
    'smirk': (0.02041, 0.75299), 'glance': (0.26531, 0.75299), 'yawn': (0.5102, 0.75299), 'shy': (0.7551, 0.75299),
}


def read_aseprite_sheet(path):
    b = open(path, 'rb').read()
    _, magic, frames, w, h, depth = struct.unpack('<IHHHHH', b[:14])
    assert magic == 0xA5E0 and depth == 32, 'expected an RGBA Aseprite file'
    off = 128
    n = struct.unpack('<I', b[off + 12:off + 16])[0] or struct.unpack('<H', b[off + 6:off + 8])[0]
    p = off + 16
    sheet = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for _ in range(n):
        size, kind = struct.unpack('<IH', b[p:p + 6])
        if kind == 0x2005:                                  # a cel (picture data)
            _, x, y, _, typ = struct.unpack('<HhhBH', b[p + 6:p + 15])
            cw, ch = struct.unpack('<HH', b[p + 22:p + 26])
            raw = b[p + 26:p + size]
            px = zlib.decompress(raw) if typ == 2 else raw
            sheet.alpha_composite(Image.frombytes('RGBA', (cw, ch), px), (x, y))
        p += size
    return sheet


def main():
    src = read_aseprite_sheet(SRC)
    out = Image.new('RGBA', (SHEET_W, SHEET_H), BG)
    for slot, fi in SLOTS.items():
        face = src.crop((fi * FW, 0, fi * FW + FW, FH)).resize((FW * SCALE, FH * SCALE), Image.NEAREST)
        cell = Image.new('RGBA', (CELL_W, CELL_H), BG)
        cell.alpha_composite(face, ((CELL_W - face.width) // 2, TOP)) if face.width <= CELL_W else \
            cell.alpha_composite(face.crop(((face.width - CELL_W) // 2, 0, (face.width + CELL_W) // 2, min(face.height, CELL_H - TOP))), (0, TOP))
        fx, fy = PIC_XY[slot]
        out.alpha_composite(cell, (round(fx * SHEET_W), round(fy * SHEET_H)))
    out.save(OUT, optimize=True)
    print('wrote', OUT, out.size)


if __name__ == '__main__':
    main()
