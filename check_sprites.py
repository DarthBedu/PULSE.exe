#!/usr/bin/env python3
"""Check a sprite sheet before it goes into PULSE or the battle game.
usage: python3 check_sprites.py sheet.png --cols 4 --rows 5
Exit code 0 = passed, 1 = failed."""
import sys, argparse
import numpy as np
from PIL import Image

def pinky(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return np.minimum(r, b) - g

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('sheet'); ap.add_argument('--cols', type=int, default=4); ap.add_argument('--rows', type=int, default=5)
    args = ap.parse_args()
    fails, warns = [], []

    im = Image.open(args.sheet)
    fmt = im.format
    if fmt != 'PNG':
        fails.append('Rule 1: file is %s, must be PNG' % fmt)
    im = im.convert('RGBA')
    rgba = np.array(im)
    rgb, alpha = rgba[..., :3], rgba[..., 3]
    H, W = alpha.shape

    # Rule 2/8: real alpha channel
    if (alpha < 255).sum() == 0:
        fails.append('Rule 2/8: no transparency; background is baked in')

    # Rule 11: grid divides evenly (checked below)
    if W % args.cols or H % args.rows:
        fails.append('Rule 11: %dx%d does not divide into %dx%d cells' % (W, H, args.cols, args.rows))
    cw, ch = W // args.cols, H // args.rows

    # Rule 9: every cell has transparent corners
    for r in range(args.rows):
        for c in range(args.cols):
            cell = alpha[r*ch:(r+1)*ch, c*cw:(c+1)*cw]
            corners = [cell[0, 0], cell[0, -1], cell[-1, 0], cell[-1, -1]]
            if all(v > 128 for v in corners):
                fails.append('Rule 9: cell r%d c%d has opaque corners (background not removed)' % (r, c))

    # Rule 10: pink tint on visible pixels
    visible = alpha > 0
    pk = pinky(rgb)
    pinkish = visible & (pk >= 12)
    n = int(pinkish.sum())
    if n:
        fails.append('Rule 10: %d visible pixels carry pink tint (fringe)' % n)

    # Rule 13 / 7a / 7b: full body with margin inside every cell
    MARGIN = 2
    for r in range(args.rows):
        for c in range(args.cols):
            cell = alpha[r*ch:(r+1)*ch, c*cw:(c+1)*cw] > 0
            if not cell.any():
                continue                      # empty cell (allowed for shorter animation rows)
            ys = np.where(cell.any(1))[0]; xs = np.where(cell.any(0))[0]
            top, bottom, left, right = ys[0], ys[-1], xs[0], xs[-1]
            if top < MARGIN or left < MARGIN or bottom > ch - 1 - MARGIN or right > cw - 1 - MARGIN:
                fails.append('Rule 7a/7b/13: cell r%d c%d touches the edge (cropped or no margin)' % (r, c))
    # Full body check: a cell should not have a head-only or legs-only silhouette.
    # The top band and the bottom band of each non-empty cell must both contain pixels
    # that belong to a single connected figure, which we approximate by requiring the
    # figure height to be at least 60% of the cell height.
    for r in range(args.rows):
        for c in range(args.cols):
            cell = alpha[r*ch:(r+1)*ch, c*cw:(c+1)*cw] > 0
            if not cell.any():
                continue
            ys = np.where(cell.any(1))[0]
            height = ys[-1] - ys[0] + 1
            if height < 0.6 * ch:
                warns.append('Rule 7a: cell r%d c%d figure is only %d%% of cell height; check it is full body' % (r, c, int(100 * height / ch)))

    # Rule 12: sprite pixels touching transparency need a dark outline
    edge = np.zeros_like(visible)
    for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
        shifted = np.roll(np.roll(visible, dy, 0), dx, 1)
        edge |= visible & ~shifted
    lum = rgb.astype(int).mean(2)
    bright_edge = edge & (lum > 90)
    if bright_edge.sum() > 0.02 * edge.sum():
        warns.append('Rule 4/12: %d of %d edge pixels are light, outline may be missing' % (bright_edge.sum(), edge.sum()))

    print('FAIL' if fails else 'PASS', args.sheet)
    for f in fails: print('  x', f)
    for w in warns: print('  !', w)
    sys.exit(1 if fails else 0)

if __name__ == '__main__':
    main()
