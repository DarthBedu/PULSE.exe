# Rebuilds iris_battle.png from PixelLab-generated combat animations
# Layout: 26 frames x 149w x 133h = 3874 x 133 px
# Anchor: (75, 119)
# Run: python tools/build_iris_battle_pixellab.py

import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FW, FH = 149, 133
ANCHOR_X, ANCHOR_Y = 75, 119

anim_definitions = {
    'idle': [
        (os.path.join(ROOT, 'office', 'art', 'incoming', 'new_battle_anims', 'stance'), f'frame_{i:02d}.png', 118, 62) for i in range(8)
    ],
    'move': [
        (os.path.join(ROOT, 'office', 'art', 'incoming', 'new_battle_anims', 'dash4f'), f'frame_{i:02d}.png', 115, 62) for i in [0, 1, 2]
    ],
    'shoot': [
        (os.path.join(ROOT, 'office', 'art', 'incoming', 'iris-pixel-complete', 'Idle', 'animations', 'tablet-shoot', 'east'), f'frame_{i:03d}.png', 126, 74) for i in [3, 7, 8]
    ],
    'charge': [
        (os.path.join(ROOT, 'office', 'art', 'incoming', 'cyber_charge_v3'), f'frame_{i:02d}.png', 127, 74) for i in range(3, 9)
    ],
    'sword': [
        (os.path.join(ROOT, 'office', 'art', 'incoming', 'iris-pixel-complete', 'Idle', 'animations', 'hologram-blade', 'east'), f'frame_{i:03d}.png', 126, 74) for i in [5, 6, 7, 8]
    ],
    'hurt': [
        (os.path.join(ROOT, 'office', 'art', 'incoming', 'iris-pixel-complete', 'Idle', 'animations', 'hurt-recoil', 'east'), f'frame_{i:03d}.png', 126, 74) for i in [2, 4]
    ]
}

total_frames = sum(len(frames) for frames in anim_definitions.values())
sheet = Image.new('RGBA', (total_frames * FW, FH), (0, 0, 0, 0))

current_idx = 0
for anim_name, frames in anim_definitions.items():
    for folder, fname, feet_y, center_x in frames:
        im = Image.open(os.path.join(folder, fname)).convert('RGBA')
        cell_x = current_idx * FW
        dest_x = cell_x + (ANCHOR_X - center_x)
        dest_y = ANCHOR_Y - feet_y
        sheet.paste(im, (dest_x, dest_y), im)
        current_idx += 1

out_path = os.path.join(ROOT, 'iris_battle.png')
sheet.save(out_path)
print(f'Successfully built {out_path} ({sheet.size[0]}x{sheet.size[1]}, {total_frames} frames)')
