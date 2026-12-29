"""Harmonizes existing Net 2.0 props into the Warm Dusk Tokyo 32-color palette
and removes stray dangling wire artifacts on shop_kairo_mart.png.
Idempotent and preserves crisp #1B1E36 1px outlines.
"""
import colorsys
import os
from collections import deque
from PIL import Image

NET_DIR = r"c:\Work\pulse\godot\assets\sprites\net"
OUTLINE = (27, 30, 54, 255)  # #1B1E36


def snap_outlines(px, w: int, h: int) -> None:
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
            elif r < 34 and g < 34 and b < 48:
                px[x, y] = OUTLINE
            else:
                px[x, y] = (r, g, b, 255)


def harmonize_vending() -> None:
    p = os.path.join(NET_DIR, "prop_vending.png")
    im = Image.open(p).convert("RGBA")
    px = im.load()
    w, h = im.size
    cnt = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128 or (r < 38 and g < 38 and b < 54):
                continue
            hh, ss, vv = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            # Bubblegum red casing -> Dusty Coral Rose (#B55469 / #7D3549 / #E38C9C)
            if (hh >= 0.90 or hh <= 0.04) and ss >= 0.42:
                if vv >= 0.78:
                    px[x, y] = (181, 84, 105, 255)   # #B55469
                elif vv >= 0.48:
                    px[x, y] = (154, 68, 88, 255)
                else:
                    px[x, y] = (125, 53, 73, 255)    # #7D3549
                cnt += 1
            # Neon cyan display glass -> Dusk Teal (#339EA6 / #7CE0DB)
            elif 0.44 <= hh <= 0.57 and ss >= 0.42 and vv >= 0.50:
                if vv >= 0.80:
                    px[x, y] = (124, 224, 219, 255)  # #7CE0DB
                else:
                    px[x, y] = (51, 158, 166, 255)   # #339EA6
                cnt += 1
            # Pure blinding white side panel -> warm cream
            elif vv >= 0.93 and ss <= 0.10:
                px[x, y] = (232, 222, 200, 255)      # #E8DEC8
                cnt += 1
    snap_outlines(px, w, h)
    im.save(p)
    print(f"harmonize_vending: adjusted {cnt} px")


def harmonize_cafe_table() -> None:
    p = os.path.join(NET_DIR, "prop_cafe_table.png")
    im = Image.open(p).convert("RGBA")
    px = im.load()
    w, h = im.size
    cnt = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128 or (r < 38 and g < 38 and b < 54):
                continue
            hh, ss, vv = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            # Harsh pastel pink umbrella stripes -> Dusty Coral / Terracotta
            if (hh >= 0.90 or hh <= 0.04) and ss >= 0.25 and y < h // 2:
                if vv >= 0.78:
                    px[x, y] = (181, 84, 105, 255)   # #B55469
                else:
                    px[x, y] = (168, 104, 91, 255)   # #A8685B
                cnt += 1
            # Pure white umbrella stripes -> Warm Ivory Cream
            elif vv >= 0.92 and ss <= 0.12 and y < h // 2:
                px[x, y] = (232, 222, 200, 255)      # #E8DEC8
                cnt += 1
    snap_outlines(px, w, h)
    im.save(p)
    print(f"harmonize_cafe_table: adjusted {cnt} px")


def harmonize_plaza_bench() -> None:
    p = os.path.join(NET_DIR, "plaza_bench.png")
    im = Image.open(p).convert("RGBA")
    px = im.load()
    w, h = im.size
    cnt = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128 or (r < 38 and g < 38 and b < 54):
                continue
            hh, ss, vv = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            # Purple metal frame -> Charcoal Slate-Indigo (#31374D / #444C66)
            if 0.68 <= hh <= 0.86 and ss >= 0.28:
                if vv >= 0.34:
                    px[x, y] = (68, 76, 102, 255)    # #444C66
                else:
                    px[x, y] = (49, 55, 77, 255)     # #31374D
                cnt += 1
            # Bright orange-tan wood slats -> Warm Walnut-Cedar (#8C634A / #6B4938)
            elif 0.04 <= hh <= 0.11 and ss >= 0.45:
                if vv >= 0.66:
                    px[x, y] = (140, 99, 74, 255)    # #8C634A
                elif vv >= 0.42:
                    px[x, y] = (107, 73, 56, 255)    # #6B4938
                else:
                    px[x, y] = (74, 50, 41, 255)     # #4A3229
                cnt += 1
    snap_outlines(px, w, h)
    im.save(p)
    print(f"harmonize_plaza_bench: adjusted {cnt} px")


def harmonize_cyber_planter() -> None:
    p = os.path.join(NET_DIR, "cyber_planter.png")
    im = Image.open(p).convert("RGBA")
    px = im.load()
    w, h = im.size
    cnt = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128 or (r < 38 and g < 38 and b < 54):
                continue
            hh, ss, vv = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            # Bright cyan LED ring -> muted Dusk Teal (#339EA6)
            if 0.44 <= hh <= 0.54 and ss >= 0.40 and vv >= 0.65:
                px[x, y] = (51, 158, 166, 255)       # #339EA6
                cnt += 1
            # High-saturation cartoon leaf greens -> Dusty Sage-Olive (#6B8C70 / #486653 / #334A3D)
            elif 0.22 <= hh <= 0.40 and ss >= 0.35:
                if vv >= 0.60:
                    px[x, y] = (107, 140, 112, 255)  # #6B8C70
                elif vv >= 0.36:
                    px[x, y] = (72, 102, 83, 255)    # #486653
                else:
                    px[x, y] = (51, 74, 61, 255)     # #334A3D
                cnt += 1
    snap_outlines(px, w, h)
    im.save(p)
    print(f"harmonize_cyber_planter: adjusted {cnt} px")


def trim_kairo_wires() -> None:
    p = os.path.join(NET_DIR, "shop_kairo_mart.png")
    im = Image.open(p).convert("RGBA")
    px = im.load()
    w, h = im.size
    # Remove tiny disconnected wire fragments on extreme left edge (x < 16)
    visited = [[False] * w for _ in range(h)]
    removed = 0
    for y in range(h):
        for x in range(min(18, w)):
            if not visited[y][x] and px[x, y][3] >= 128:
                q = deque([(x, y)])
                visited[y][x] = True
                cells = []
                max_x = x
                while q:
                    cx, cy = q.popleft()
                    cells.append((cx, cy))
                    if cx > max_x:
                        max_x = cx
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and px[nx, ny][3] >= 128:
                            visited[ny][nx] = True
                            q.append((nx, ny))
                if len(cells) < 40 and max_x < 20:
                    for cx, cy in cells:
                        px[cx, cy] = (0, 0, 0, 0)
                        removed += 1
    # Also erase lone 1px vertical wire wisps dangling past x < 16 with zero horizontal support
    to_clear = []
    for y in range(h):
        for x in range(min(16, w)):
            if px[x, y][3] >= 128:
                right_opaque = sum(1 for xx in range(x + 1, min(x + 5, w)) if px[xx, y][3] >= 128)
                if right_opaque == 0:
                    to_clear.append((x, y))
    for cx, cy in to_clear:
        px[cx, cy] = (0, 0, 0, 0)
        removed += 1
    im.save(p)
    print(f"trim_kairo_wires: cleared {removed} stray edge px")


if __name__ == "__main__":
    harmonize_vending()
    harmonize_cafe_table()
    harmonize_plaza_bench()
    harmonize_cyber_planter()
    trim_kairo_wires()
