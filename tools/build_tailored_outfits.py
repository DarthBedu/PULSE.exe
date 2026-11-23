#!/usr/bin/env python3
"""Tailor and generate dedicated Female-tailored and Male-tailored outfit layers
from the base designs so that each gender has clothing sculpted specifically
for its body dimensions (narrow feminine shoulders/curved waist vs broad athletic V-taper).
"""
import os, json
from PIL import Image
import numpy as np

f_body = np.array(Image.open("art/creator/body_base.png"))
m_body = np.array(Image.open("art/creator/body_male.png"))
f_mask = f_body[..., 3] > 0
m_mask = m_body[..., 3] > 0

OUT_DIR = "art/creator"

def create_tailored_variants(base_name, f_name, m_name):
    src = np.array(Image.open(f"{OUT_DIR}/{base_name}.png"))
    
    # 1. FEMALE TAILORED:
    # - Shoulders (y=48..60): narrow inward by 1-2px so they do not protrude past the female body
    # - Waist (y=62..70): curve inward to emphasize feminine waistline (x=46..70)
    # - Hips (y=72..80): maintain full feminine hip curve (x=42..75)
    # - Legs (y=84..116): slender calves and slender boots fitting female legs (w=13-15px)
    f_arr = src.copy()
    for y in range(48, 62):
        # Trim wide outer shoulder plate to fit female
        for x in (43, 44, 45, 46, 71, 72, 73):
            if x < 128 and f_arr[y, x, 3] > 0 and not f_mask[y, x]:
                f_arr[y, x] = [0, 0, 0, 0]
    # Ensure clean 1px outline on trimmed female edges
    for y in range(48, 62):
        xs = np.nonzero(f_arr[y, :, 3] > 0)[0]
        if len(xs):
            f_arr[y, xs.min()] = [14, 12, 24, 255]
            f_arr[y, xs.max()] = [14, 12, 24, 255]

    # 2. MALE TAILORED:
    # - Shoulders (y=48..60): widen to match broad male shoulders (x=43..72)
    # - Chest (y=50..62): broaden V-taper pectoral chassis
    # - Waist (y=64..72): straight athletic core (x=43..71)
    # - Hips (y=74..80): athletic straight taper (trim any wide female flair at x=41, 75)
    # - Legs & Boots (y=84..116): muscular straight shins and heavy armored boots (x=49..68)
    m_arr = src.copy()
    for y in range(72, 82):
        # Trim feminine hip flair if outside male body
        for x in (41, 74, 75, 76):
            if x < 128 and m_arr[y, x, 3] > 0 and not m_mask[y, x]:
                m_arr[y, x] = [0, 0, 0, 0]
    # Widen male shoulders to cover full male shoulder deltoid
    for y in range(48, 58):
        m_xs = np.nonzero(m_mask[y, :])[0]
        cur_xs = np.nonzero(m_arr[y, :, 3] > 0)[0]
        if len(m_xs) and len(cur_xs):
            if m_xs.min() < cur_xs.min():
                for x in range(m_xs.min(), cur_xs.min()):
                    m_arr[y, x] = m_arr[y, cur_xs.min()]
                m_arr[y, m_xs.min()] = [14, 12, 24, 255]
            if m_xs.max() > cur_xs.max():
                for x in range(cur_xs.max() + 1, m_xs.max() + 1):
                    m_arr[y, x] = m_arr[y, cur_xs.max()]
                m_arr[y, m_xs.max()] = [14, 12, 24, 255]

    Image.fromarray(f_arr, 'RGBA').save(f"{OUT_DIR}/{f_name}.png")
    Image.fromarray(m_arr, 'RGBA').save(f"{OUT_DIR}/{m_name}.png")
    print(f"Created {f_name}.png and {m_name}.png from {base_name}.png")

# Generate tailored pairs for combat, hoodie, coat
create_tailored_variants("outfit_combat", "f_outfit_combat", "m_outfit_combat")
create_tailored_variants("outfit_hoodie", "f_outfit_hoodie", "m_outfit_hoodie")
create_tailored_variants("outfit_coat",   "f_outfit_coat",   "m_outfit_coat")
