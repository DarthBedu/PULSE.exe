#!/usr/bin/env python3
import os
from PIL import Image
import numpy as np

F_SRC = "C:/Users/haika/.gemini/antigravity/brain/38174ddc-e0e7-48cf-ac9e-77398c9e155d/.system_generated/steps/2672/media_0.png"
M_SRC = "C:/Users/haika/.gemini/antigravity/brain/38174ddc-e0e7-48cf-ac9e-77398c9e155d/.system_generated/steps/2674/media_0.png"

# Target canvas: 128x128
# Feet anchor row = 116
# Center X = 58

def process_mannequin(src_path, target_head_top, target_feet_bottom=116, center_x=58):
    im = Image.open(src_path).convert('RGBA')
    arr = np.array(im)
    ys, xs = np.nonzero(arr[..., 3] > 0)
    crop = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    
    target_h = target_feet_bottom - target_head_top + 1
    scale = target_h / crop.height
    target_w = max(1, int(round(crop.width * scale)))
    
    # Resize with clean pixel sampling
    resized = crop.resize((target_w, target_h), Image.LANCZOS)
    ra = np.array(resized)
    # Binary alpha threshold for crisp pixel art
    ra[..., 3] = np.where(ra[..., 3] >= 110, 255, 0)
    
    # Map warm wood tones to the skin color ramp of pulse
    # Skin ramp: #f5c5ad (light), #d88b7c (mid), #a04e51 (dark)
    # Dark outline: #0e0c18
    out = np.zeros((128, 128, 4), dtype=np.uint8)
    ox = center_x - target_w // 2
    oy = target_head_top
    out[oy:oy + target_h, ox:ox + target_w] = ra
    return Image.fromarray(out, 'RGBA')

fem_mannequin = process_mannequin(F_SRC, target_head_top=24, target_feet_bottom=116, center_x=58)
male_mannequin = process_mannequin(M_SRC, target_head_top=20, target_feet_bottom=116, center_x=57)

os.makedirs('office/art/incoming/pixellab_bases', exist_ok=True)
fem_mannequin.save('office/art/incoming/pixellab_bases/female_base_pixellab.png')
male_mannequin.save('office/art/incoming/pixellab_bases/male_base_pixellab.png')

# Create comparison contact sheet: [Original Female, PixelLab Female, Original Male, PixelLab Male]
sheet = Image.new('RGBA', (128 * 4, 128), (20, 24, 38, 255))
orig_f = Image.open('art/creator/body_base.png')
orig_m = Image.open('art/creator/body_male.png')

sheet.paste(orig_f, (0, 0), orig_f)
sheet.paste(fem_mannequin, (128, 0), fem_mannequin)
sheet.paste(orig_m, (256, 0), orig_m)
sheet.paste(male_mannequin, (384, 0), male_mannequin)

sheet.save('office/art/incoming/pixellab_bases/mannequin_comparison.png')
print("Successfully processed PixelLab mannequins and created comparison sheet!")
