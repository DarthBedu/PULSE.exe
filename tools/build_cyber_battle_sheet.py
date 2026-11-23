#!/usr/bin/env python3
"""Build and test high-definition cybernetic / Tron / AI battle sprite sheets (3874 x 133)
with authentic 3/4 combat anatomy, dynamic animation motion across all 26 frames,
customizable for Female/Male bodies, hairstyles, and outfits.
"""
import os, sys, math, json
from PIL import Image
import numpy as np

B_FW = 149
B_FH = 133
B_AX = 75
B_AY = 119
B_NF = 26

# Tron cybernetic palette
C_OUTLINE     = (7, 6, 8, 255)
C_CYAN_BRIGHT = (224, 255, 255, 255)
C_CYAN_NEON   = (125, 249, 255, 255)
C_CYAN_MID    = (25, 195, 177, 255)
C_CYAN_DARK   = (11, 56, 74, 255)
C_VOID_DARK   = (6, 18, 28, 255)
C_RED_GLITCH  = (255, 77, 109, 255)
C_TRANS       = (0, 0, 0, 0)

def hex_to_rgba(h, alpha=255):
    h = h.lstrip('#')
    if len(h) == 3:
        h = ''.join([c*2 for c in h])
    v = int(h, 16)
    return ((v >> 16) & 255, (v >> 8) & 255, v & 255, alpha)

class PixelCanvas:
    def __init__(self, w=B_FW, h=B_FH):
        self.w = w
        self.h = h
        self.data = np.zeros((h, w, 4), dtype=np.uint8)

    def put_pixel(self, x, y, col):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h and col[3] > 0:
            self.data[y, x] = col

    def draw_rect(self, x, y, w, h, col):
        x0 = max(0, int(x))
        y0 = max(0, int(y))
        x1 = min(self.w, int(x + w))
        y1 = min(self.h, int(y + h))
        if x0 < x1 and y0 < y1 and col[3] > 0:
            self.data[y0:y1, x0:x1] = col

    def draw_line(self, x0, y0, x1, y1, col):
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        dx = abs(x1 - x0)
        dy = -abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx + dy
        while True:
            self.put_pixel(x0, y0, col)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def blit(self, other, ox=0, oy=0):
        for y in range(other.h):
            ty = y + oy
            if 0 <= ty < self.h:
                for x in range(other.w):
                    tx = x + ox
                    if 0 <= tx < self.w:
                        col = other.data[y, x]
                        if col[3] > 0:
                            self.data[ty, tx] = col

    def to_image(self):
        return Image.fromarray(self.data, 'RGBA')

def draw_floor_hex(c, cx, cy, phase=0, intense=False):
    """Draw high-tech hexagonal Tron combat grid node under feet."""
    rx = 26 + (2 if intense else 0)
    ry = 6 + (1 if intense else 0)
    pts = [
        (cx - rx, cy),
        (cx - (rx // 2), cy - ry),
        (cx + (rx // 2), cy - ry),
        (cx + rx, cy),
        (cx + (rx // 2), cy + ry),
        (cx - (rx // 2), cy + ry),
    ]
    outer_col = C_CYAN_BRIGHT if intense else C_CYAN_MID
    inner_col = C_CYAN_NEON if intense else C_CYAN_DARK
    for i in range(6):
        p0 = pts[i]
        p1 = pts[(i + 1) % 6]
        c.draw_line(p0[0], p0[1], p1[0], p1[1], outer_col if ((i + phase) & 1) == 0 else inner_col)
        c.draw_rect(p0[0] - 1, p0[1] - 1, 3, 3, C_CYAN_BRIGHT if i == (phase % 6) else C_CYAN_NEON)

    # Floor grid ticks
    for dx in (-16, 0, 16):
        c.put_pixel(cx + dx, cy, C_CYAN_BRIGHT)

def draw_cyber_fighter(c, look, T, pose_type, frame_idx=0, params=None):
    """Draw the 3/4 combat operative with dynamic poses and custom gear."""
    if params is None:
        params = {}
        
    gender = 'male' if look.get('body') == 'male' else 'female'
    hair_type = look.get('hair', 'base')
    outfit_type = look.get('outfit', 'base')
    
    # Extract color palettes from targets T
    skin = [hex_to_rgba(x) for x in T.get('skin', ['#f5c5ad', '#d88b7c', '#a04e51'])]
    hair = [hex_to_rgba(x) for x in T.get('hair', ['#5e6173', '#3e425d', '#302d49', '#201c39', '#161023'])]
    streak = [hex_to_rgba(x) for x in T.get('streak', ['#38aaab', '#317d89'])]
    outfit = [hex_to_rgba(x) for x in T.get('outfit', ['#5e6173', '#3e425d', '#302d49', '#201c39', '#161023'])]
    accent = [hex_to_rgba(x) for x in T.get('accent', ['#38aaab', '#317d89'])]
    eyes = [hex_to_rgba(x) for x in T.get('eyes', ['#32a079'])]

    # Common anchors
    ax = B_AX
    ay = B_AY

    # Modifiers based on pose
    breath = params.get('breath', 0)
    lean_x = params.get('lean_x', 0)
    crouch_y = params.get('crouch_y', 0)
    arm_mode = params.get('arm_mode', 'guard') # guard, buster, charge, sword_up, sword_slash, recoil
    
    # Character root positions
    hx = ax + lean_x        # Hip x
    hy = ay - 38 + crouch_y + breath # Hip y
    tx = hx + (1 if lean_x >= 0 else -1) # Torso x
    ty = hy - 18            # Chest x
    neck_x = tx + 2
    neck_y = ty - 12
    head_x = neck_x + 2
    head_y = neck_y - 16

    # 1. REAR LEG (drawn first, behind body)
    r_foot_x = ax - 10 + (params.get('r_foot_dx', 0))
    r_foot_y = ay - 1 + (params.get('r_foot_dy', 0))
    r_knee_x = (hx + r_foot_x) // 2 - 2
    r_knee_y = (hy + r_foot_y) // 2
    # Thigh
    c.draw_line(hx - 2, hy + 2, r_knee_x, r_knee_y, outfit[3])
    c.draw_line(hx - 3, hy + 2, r_knee_x - 1, r_knee_y, C_OUTLINE)
    # Shin & Boot
    c.draw_line(r_knee_x, r_knee_y, r_foot_x, r_foot_y, outfit[2])
    c.draw_rect(r_foot_x - 4, r_foot_y - 2, 8, 3, outfit[4])
    c.draw_rect(r_foot_x - 3, r_foot_y - 1, 6, 2, outfit[1])
    c.draw_line(r_foot_x - 4, r_foot_y + 1, r_foot_x + 4, r_foot_y + 1, C_OUTLINE)

    # 2. FLOWING COAT / BACK HAIR (behind torso)
    if outfit_type == 'coat':
        coat_sway = params.get('coat_sway', 0)
        coat_len = 34
        cx0 = hx - 5
        cy0 = hy - 4
        cx1 = cx0 - 8 + coat_sway
        cy1 = cy0 + coat_len
        # Outer coat tail
        for cy in range(cy0, cy1):
            t = (cy - cy0) / coat_len
            w = int(6 + t * 8)
            cur_x = int(cx0 + t * (cx1 - cx0))
            c.draw_rect(cur_x - w, cy, w, 1, outfit[2])
            c.draw_rect(cur_x - w, cy, 1, 1, C_OUTLINE)
            c.draw_rect(cur_x, cy, 1, 1, outfit[1])
            # Accent trim along coat bottom edge
            if cy >= cy1 - 2:
                c.draw_rect(cur_x - w, cy, w, 1, accent[0])

    # Flowing long hair / ponytail behind
    if hair_type in ('long', 'ponytail'):
        hair_sway = params.get('hair_sway', 0)
        h_len = 28 if hair_type == 'long' else 22
        hx0 = head_x - 6
        hy0 = head_y + 6
        hx1 = hx0 - 10 + hair_sway
        hy1 = hy0 + h_len
        for hy_i in range(hy0, hy1):
            t = (hy_i - hy0) / h_len
            hw = int(4 + t * 5)
            cur_x = int(hx0 + t * (hx1 - hx0))
            c.draw_rect(cur_x - hw, hy_i, hw, 1, hair[2])
            c.draw_rect(cur_x - hw, hy_i, 1, 1, C_OUTLINE)
            if (hy_i % 4) == 0:
                c.draw_rect(cur_x - 2, hy_i, 2, 1, streak[0])

    # 3. FRONT LEG (leading leg)
    f_foot_x = ax + 8 + (params.get('f_foot_dx', 0))
    f_foot_y = ay + (params.get('f_foot_dy', 0))
    f_knee_x = (hx + f_foot_x) // 2 + 2
    f_knee_y = (hy + f_foot_y) // 2 + 1
    # Front Thigh
    c.draw_rect(hx - 1, hy, 7, 4, outfit[2])
    c.draw_line(hx + 1, hy + 2, f_knee_x, f_knee_y, outfit[1])
    c.draw_line(hx + 2, hy + 2, f_knee_x + 1, f_knee_y, C_OUTLINE)
    # Front Shin & Armored Combat Boot
    c.draw_line(f_knee_x, f_knee_y, f_foot_x, f_foot_y, outfit[0])
    c.draw_line(f_knee_x - 1, f_knee_y, f_foot_x - 1, f_foot_y, C_OUTLINE)
    c.draw_line(f_knee_x + 1, f_knee_y, f_foot_x + 1, f_foot_y, C_OUTLINE)
    # Boot plate
    c.draw_rect(f_foot_x - 3, f_foot_y - 4, 8, 5, C_OUTLINE)
    c.draw_rect(f_foot_x - 2, f_foot_y - 3, 6, 3, outfit[1])
    c.draw_rect(f_foot_x - 1, f_foot_y - 3, 4, 1, accent[0])
    c.draw_rect(f_foot_x - 2, f_foot_y, 8, 2, outfit[4]) # Sole

    # 4. TORSO & CHEST CHASSIS
    # Belt / Waist
    c.draw_rect(hx - 4, hy - 4, 11, 4, C_OUTLINE)
    c.draw_rect(hx - 3, hy - 3, 9, 2, outfit[2])
    c.draw_rect(hx, hy - 3, 3, 2, accent[0]) # Belt core emitter

    # Midriff & Chest
    c.draw_rect(tx - 5, ty, 13, 14, C_OUTLINE)
    c.draw_rect(tx - 4, ty + 1, 11, 12, outfit[1])
    # Chest armor plate styling
    if outfit_type == 'combat':
        c.draw_rect(tx - 3, ty + 2, 10, 8, outfit[0])
        c.draw_rect(tx - 2, ty + 3, 8, 2, accent[0])
    elif outfit_type == 'male_suit':
        # Lapels & tie
        c.draw_line(tx - 2, ty + 1, tx + 1, ty + 10, outfit[0])
        c.draw_line(tx + 4, ty + 1, tx + 1, ty + 10, outfit[0])
        c.draw_line(tx + 1, ty + 2, tx + 1, ty + 8, accent[0])
    elif outfit_type == 'hoodie':
        # Cowl collar & neon drawstrings
        c.draw_rect(tx - 4, ty + 1, 11, 4, outfit[0])
        c.draw_line(tx - 1, ty + 4, tx - 1, ty + 9, C_CYAN_NEON)
        c.draw_line(tx + 2, ty + 4, tx + 2, ty + 9, C_CYAN_NEON)
    else: # base
        c.draw_rect(tx - 3, ty + 2, 9, 6, outfit[0])
        c.draw_line(tx - 2, ty + 4, tx + 4, ty + 4, accent[0])

    # Glowing Cybernetic Core Conduits (Chest Reactor)
    core_phase = (frame_idx % 4)
    core_col = C_CYAN_BRIGHT if core_phase in (0, 2) else C_CYAN_NEON
    c.draw_rect(tx, ty + 4, 3, 3, C_OUTLINE)
    c.draw_rect(tx + 1, ty + 5, 1, 1, core_col)
    c.draw_line(tx - 2, ty + 5, tx, ty + 5, accent[0])
    c.draw_line(tx + 3, ty + 5, tx + 5, ty + 5, accent[0])

    # 5. HEAD & FACE (3/4 Profile facing East +x)
    # Neck
    c.draw_rect(neck_x - 2, neck_y, 5, 4, C_OUTLINE)
    c.draw_rect(neck_x - 1, neck_y + 1, 3, 2, skin[1])

    # Head shape
    c.draw_rect(head_x - 6, head_y - 6, 13, 13, C_OUTLINE)
    c.draw_rect(head_x - 5, head_y - 5, 11, 11, skin[0])
    c.draw_rect(head_x - 5, head_y - 1, 3, 5, skin[1]) # Shadow under jaw/chin

    # Jawline taper
    c.draw_rect(head_x + 5, head_y + 1, 2, 4, C_OUTLINE)
    c.draw_rect(head_x + 4, head_y + 2, 2, 3, skin[0])
    # Nose & mouth profile
    c.put_pixel(head_x + 6, head_y, C_OUTLINE)
    c.put_pixel(head_x + 6, head_y + 1, skin[0])
    c.put_pixel(head_x + 4, head_y + 3, skin[2]) # Mouth line

    # Tactical Eye / Visor (Looking right towards enemy)
    c.draw_rect(head_x + 1, head_y - 2, 4, 3, C_OUTLINE)
    c.put_pixel(head_x + 2, head_y - 1, (240, 240, 245, 255)) # Sclera
    c.draw_rect(head_x + 3, head_y - 1, 2, 2, eyes[0])        # Iris / Visor
    c.put_pixel(head_x + 4, head_y - 1, C_CYAN_BRIGHT)         # Catchlight
    c.draw_line(head_x + 1, head_y - 3, head_x + 4, head_y - 3, C_OUTLINE) # Brow

    # Ear comms-node
    c.draw_rect(head_x - 4, head_y, 2, 3, C_OUTLINE)
    c.put_pixel(head_x - 3, head_y + 1, C_CYAN_NEON)

    # 6. HAIR (3/4 Combat Cut)
    if hair_type == 'spiky':
        # Spikes angling back and top
        c.draw_rect(head_x - 7, head_y - 10, 15, 6, C_OUTLINE)
        c.draw_rect(head_x - 6, head_y - 9, 13, 5, hair[0])
        # Spikes top-right
        for spk_x, spk_y in ((head_x + 2, head_y - 13), (head_x + 6, head_y - 11), (head_x - 3, head_y - 12)):
            c.draw_rect(spk_x, spk_y, 3, 4, hair[0])
            c.put_pixel(spk_x + 1, spk_y, hair[1])
        # Streak highlight
        c.draw_line(head_x - 2, head_y - 8, head_x + 3, head_y - 8, streak[0])
    elif hair_type == 'buzz':
        # Clean tactical buzz
        c.draw_rect(head_x - 6, head_y - 8, 12, 4, C_OUTLINE)
        c.draw_rect(head_x - 5, head_y - 7, 10, 3, hair[1])
        c.draw_line(head_x - 4, head_y - 6, head_x + 2, head_y - 6, streak[0])
    elif hair_type == 'male_short':
        # Undercut side fringe
        c.draw_rect(head_x - 6, head_y - 9, 14, 5, C_OUTLINE)
        c.draw_rect(head_x - 5, head_y - 8, 12, 4, hair[0])
        c.draw_rect(head_x + 3, head_y - 5, 3, 5, hair[0]) # Swept front lock
        c.draw_line(head_x - 3, head_y - 7, head_x + 4, head_y - 7, hair[1])
    elif hair_type in ('long', 'ponytail'):
        # Crown and bangs
        c.draw_rect(head_x - 6, head_y - 9, 14, 5, C_OUTLINE)
        c.draw_rect(head_x - 5, head_y - 8, 12, 4, hair[0])
        c.draw_rect(head_x + 3, head_y - 5, 2, 6, hair[0]) # Side lock
        c.draw_line(head_x - 3, head_y - 7, head_x + 3, head_y - 7, streak[0])
    else: # base bob
        c.draw_rect(head_x - 6, head_y - 9, 14, 5, C_OUTLINE)
        c.draw_rect(head_x - 5, head_y - 8, 12, 4, hair[0])
        c.draw_rect(head_x - 6, head_y - 4, 3, 8, hair[0]) # Back bob
        c.draw_rect(head_x + 2, head_y - 4, 3, 7, hair[0]) # Front bob
        c.draw_line(head_x - 3, head_y - 7, head_x + 3, head_y - 7, streak[0])

    # 7. ARMS & WEAPONS (Modulated by arm_mode)
    sh_x = tx + 3
    sh_y = ty + 2

    if arm_mode == 'guard':
        # Left Arm: Guard across chest holding holographic telemetry emitter
        c.draw_rect(sh_x - 1, sh_y, 5, 5, C_OUTLINE)
        c.draw_rect(sh_x, sh_y + 1, 3, 3, outfit[0])
        # Forearm
        c.draw_rect(sh_x + 2, sh_y + 3, 7, 4, C_OUTLINE)
        c.draw_rect(sh_x + 3, sh_y + 4, 5, 2, outfit[1])
        # Hand / Emitter
        c.draw_rect(sh_x + 8, sh_y + 2, 4, 4, C_OUTLINE)
        c.draw_rect(sh_x + 9, sh_y + 3, 2, 2, C_CYAN_BRIGHT)
        
        # Right Arm: Lower gauntlet at side-ready
        r_sh_x = tx - 6
        r_sh_y = ty + 3
        c.draw_rect(r_sh_x - 1, r_sh_y, 5, 5, C_OUTLINE)
        c.draw_rect(r_sh_x, r_sh_y + 1, 3, 3, outfit[2])
        c.draw_rect(r_sh_x - 1, r_sh_y + 4, 4, 7, C_OUTLINE)
        c.draw_rect(r_sh_x, r_sh_y + 5, 2, 5, outfit[3])
        c.draw_rect(r_sh_x - 1, r_sh_y + 10, 4, 3, C_CYAN_NEON) # Buster holster

    elif arm_mode == 'buster':
        # Right Arm: FULL EXTENSION PLASMA BUSTER CANNON!
        # Shoulder
        c.draw_rect(sh_x - 1, sh_y - 1, 6, 6, C_OUTLINE)
        c.draw_rect(sh_x, sh_y, 4, 4, outfit[0])
        # Heavy Buster Chassis (Length 24px)
        bx0 = sh_x + 4
        by0 = sh_y - 1
        c.draw_rect(bx0, by0 - 1, 22, 8, C_OUTLINE)
        c.draw_rect(bx0 + 1, by0, 20, 6, C_VOID_DARK)
        # Power rail conduits
        c.draw_line(bx0 + 2, by0 + 1, bx0 + 18, by0 + 1, C_CYAN_NEON)
        c.draw_line(bx0 + 2, by0 + 4, bx0 + 18, by0 + 4, C_CYAN_NEON)
        c.draw_rect(bx0 + 8, by0 + 2, 4, 2, C_CYAN_BRIGHT) # Core cell
        c.draw_rect(bx0 + 19, by0 - 1, 3, 8, C_CYAN_BRIGHT) # Muzzle ring
        
        # Left Hand: Bracing the buster
        c.draw_rect(bx0 + 4, by0 + 6, 6, 5, C_OUTLINE)
        c.draw_rect(bx0 + 5, by0 + 7, 4, 3, outfit[1])
        c.draw_rect(bx0 + 6, by0 + 8, 2, 1, skin[0])

    elif arm_mode == 'charge':
        # Power gathering pose: both arms angled down-forward with glowing fist emitters
        c.draw_rect(sh_x, sh_y + 1, 5, 5, C_OUTLINE)
        c.draw_rect(sh_x + 1, sh_y + 2, 3, 3, outfit[0])
        c.draw_rect(sh_x + 3, sh_y + 5, 5, 7, C_OUTLINE)
        c.draw_rect(sh_x + 4, sh_y + 6, 3, 5, outfit[2])
        # Fist
        c.draw_rect(sh_x + 4, sh_y + 11, 4, 4, C_CYAN_BRIGHT)
        
        # Left fist
        c.draw_rect(tx - 6, ty + 8, 4, 4, C_CYAN_BRIGHT)

    elif arm_mode == 'sword_up':
        # High overhead sword raise!
        # Shoulder
        c.draw_rect(sh_x, sh_y - 2, 5, 5, C_OUTLINE)
        c.draw_rect(sh_x + 1, sh_y - 1, 3, 3, outfit[0])
        # Arm reaching up-right
        c.draw_rect(sh_x + 3, sh_y - 8, 5, 8, C_OUTLINE)
        c.draw_rect(sh_x + 4, sh_y - 7, 3, 6, outfit[1])
        # Gauntlet Hilt
        c.draw_rect(sh_x + 4, sh_y - 12, 5, 5, C_CYAN_BRIGHT)

    elif arm_mode == 'sword_slash':
        # Forward cleave follow-through: right arm swept down-forward
        c.draw_rect(sh_x + 1, sh_y + 1, 5, 5, C_OUTLINE)
        c.draw_rect(sh_x + 2, sh_y + 2, 3, 3, outfit[0])
        # Forearm slashing down
        c.draw_rect(sh_x + 5, sh_y + 4, 10, 5, C_OUTLINE)
        c.draw_rect(sh_x + 6, sh_y + 5, 8, 3, outfit[1])
        c.draw_rect(sh_x + 13, sh_y + 5, 4, 4, C_CYAN_BRIGHT)

    elif arm_mode == 'recoil':
        # Arms thrown back in defensive shock
        c.draw_rect(sh_x - 6, sh_y - 2, 6, 5, C_OUTLINE)
        c.draw_rect(sh_x - 5, sh_y - 1, 4, 3, outfit[0])
        c.draw_rect(sh_x - 10, sh_y - 4, 5, 5, C_CYAN_NEON)

def build_full_battle_sheet(look, parts_data=None):
    """Build the complete 26-frame 3874x133 battle sheet."""
    sheet = Image.new('RGBA', (B_FW * B_NF, B_FH), (0, 0, 0, 0))
    
    # Target color palettes
    if parts_data is None:
        with open('art/creator/parts.json', 'r') as f:
            parts_data = json.load(f)
            
    colours = parts_data.get('colours', {})
    T = {}
    for cat, val in [('skin', look.get('skin', 'light')), 
                     ('hair', look.get('hairColor', 'midnight')),
                     ('eyes', look.get('eyes', 'green')),
                     ('outfit', look.get('outfitColor', 'navy'))]:
        cat_list = colours.get(cat, [])
        for it in cat_list:
            if it.get('id') == val and 'ramps' in it:
                T.update(it['ramps'])
                break

    def put_frame(idx, c):
        sheet.paste(c.to_image(), (idx * B_FW, 0), mask=c.to_image().split()[3])

    # -------------------------------------------------------------
    # 1. IDLE (Frames 0..7): Combat Ready Stance with Holographic Telemetry
    # -------------------------------------------------------------
    for i in range(8):
        c = PixelCanvas()
        breath = [0, 1, 2, 1, 0, -1, 0, 0][i]
        lean_x = [0, 0, 1, 1, 0, -1, 0, 0][i]
        coat_sway = [0, 1, 2, 1, 0, -1, 0, 0][i]
        hair_sway = [0, 0, 1, 2, 1, 0, -1, 0][i]
        
        draw_floor_hex(c, B_AX, B_AY, phase=i, intense=False)
        draw_cyber_fighter(c, look, T, 'idle', frame_idx=i, params={
            'breath': breath,
            'lean_x': lean_x,
            'coat_sway': coat_sway,
            'hair_sway': hair_sway,
            'arm_mode': 'guard'
        })
        
        # Floating 3D holographic tactical telemetry ring at left hand
        hx = B_AX + 16 + lean_x
        hy = B_AY - 64 + breath
        # Hex ring
        for r in (-6, 0, 6):
            c.draw_line(hx, hy + r, hx + 10, hy + r - 3, C_CYAN_NEON if r == 0 else C_CYAN_MID)
        c.draw_line(hx, hy - 6, hx, hy + 6, C_CYAN_NEON)
        c.draw_line(hx + 10, hy - 9, hx + 10, hy + 3, C_CYAN_BRIGHT)
        # Orbiting data glyph nodes
        for n in range(3):
            ang = (i * math.pi / 4) + (n * 2 * math.pi / 3)
            nx = int(hx + 5 + math.cos(ang) * 9)
            ny = int(hy - 1 + math.sin(ang) * 7)
            c.draw_rect(nx - 1, ny - 1, 3, 3, C_OUTLINE)
            c.put_pixel(nx, ny, C_CYAN_BRIGHT if n == (i % 3) else C_CYAN_NEON)
            
        put_frame(i, c)

    # -------------------------------------------------------------
    # 2. MOVE (Frames 8..10): Cyber-Dash & Digital Phase Warp
    # -------------------------------------------------------------
    # Frame 8: Pre-Dash Crouch & Kinetic Launch
    c8 = PixelCanvas()
    draw_floor_hex(c8, B_AX, B_AY, phase=0, intense=True)
    # Digital ghost afterimage behind
    draw_cyber_fighter(c8, look, T, 'move', frame_idx=8, params={
        'lean_x': -10, 'crouch_y': 4, 'arm_mode': 'recoil'
    })
    # Apply alpha tint to ghost
    c8.data[:, :B_AX - 4, 3] = (c8.data[:, :B_AX - 4, 3] * 0.45).astype(np.uint8)
    # Main lunging body
    draw_cyber_fighter(c8, look, T, 'move', frame_idx=8, params={
        'lean_x': 6, 'crouch_y': 6, 'r_foot_dx': -8, 'f_foot_dx': 6,
        'coat_sway': -6, 'hair_sway': -8, 'arm_mode': 'guard'
    })
    # Launch shockwave particles
    for sx, sy in ((B_AX - 16, B_AY - 4), (B_AX - 22, B_AY - 10), (B_AX - 12, B_AY - 16)):
        c8.draw_rect(sx, sy, 3, 2, C_CYAN_BRIGHT)
    put_frame(8, c8)

    # Frame 9: High-Speed Tron Phase Streak
    c9 = PixelCanvas()
    # Horizontal laser speed ribbons
    for ry, thick, col in ((B_AY - 60, 2, C_CYAN_MID),
                          (B_AY - 52, 3, C_CYAN_NEON),
                          (B_AY - 44, 4, C_CYAN_BRIGHT),
                          (B_AY - 36, 3, C_CYAN_NEON),
                          (B_AY - 28, 2, C_CYAN_MID)):
        c9.draw_line(20, ry, 138, ry, col)
    # Aerodynamic streamlined cyber-spearhead
    draw_cyber_fighter(c9, look, T, 'move', frame_idx=9, params={
        'lean_x': 18, 'crouch_y': 10, 'r_foot_dx': -14, 'f_foot_dx': 14,
        'coat_sway': -16, 'hair_sway': -18, 'arm_mode': 'buster'
    })
    # Particle contrail
    for px, py in ((32, B_AY - 55), (44, B_AY - 40), (52, B_AY - 65), (60, B_AY - 35), (135, B_AY - 48)):
        c9.draw_rect(px, py, 4, 2, C_CYAN_BRIGHT)
    put_frame(9, c9)

    # Frame 10: Arrival & Kinetic Brake
    c10 = PixelCanvas()
    draw_floor_hex(c10, B_AX, B_AY, phase=3, intense=True)
    draw_cyber_fighter(c10, look, T, 'move', frame_idx=10, params={
        'lean_x': 2, 'crouch_y': 3, 'r_foot_dx': -4, 'f_foot_dx': 8,
        'coat_sway': 8, 'hair_sway': 6, 'arm_mode': 'guard'
    })
    # Vertical grid containment pillars locking in
    for px_col in (B_AX - 16, B_AX - 4, B_AX + 8, B_AX + 20):
        c10.draw_line(px_col, 20, px_col, B_AY, C_CYAN_DARK)
        c10.draw_rect(px_col - 1, B_AY - 4, 3, 4, C_CYAN_BRIGHT)
    put_frame(10, c10)

    # -------------------------------------------------------------
    # 3. SHOOT (Frames 11..13): Plasma Rail-Buster Cannon
    # -------------------------------------------------------------
    # Frame 11: Snap Target Lock
    c11 = PixelCanvas()
    draw_floor_hex(c11, B_AX, B_AY, phase=1, intense=False)
    draw_cyber_fighter(c11, look, T, 'shoot', frame_idx=11, params={
        'lean_x': 2, 'arm_mode': 'buster'
    })
    # Hex targeting reticle at muzzle tip
    mx = B_AX + 30
    my = B_AY - 62
    r_ret = 8
    pts_ret = [
        (mx - r_ret, my), (mx - r_ret//2, my - r_ret), (mx + r_ret//2, my - r_ret),
        (mx + r_ret, my), (mx + r_ret//2, my + r_ret), (mx - r_ret//2, my + r_ret)
    ]
    for k in range(6):
        c11.draw_line(pts_ret[k][0], pts_ret[k][1], pts_ret[(k+1)%6][0], pts_ret[(k+1)%6][1], C_CYAN_NEON)
    c11.draw_line(mx - r_ret - 2, my, mx + r_ret + 2, my, C_CYAN_BRIGHT)
    c11.draw_line(mx, my - r_ret - 2, mx, my + r_ret + 2, C_CYAN_BRIGHT)
    put_frame(11, c11)

    # Frame 12: Plasma Blast & Violent Recoil!
    c12 = PixelCanvas()
    draw_floor_hex(c12, B_AX, B_AY, phase=2, intense=True)
    draw_cyber_fighter(c12, look, T, 'shoot', frame_idx=12, params={
        'lean_x': -5, 'hair_sway': -12, 'coat_sway': -10, 'arm_mode': 'buster'
    })
    # Muzzle plasma burst and laser beam
    bx0 = B_AX + 25
    by = B_AY - 63
    # Diamond shockwave
    for dist in (6, 12):
        c12.draw_line(bx0 + dist, by, bx0, by - dist, C_CYAN_BRIGHT)
        c12.draw_line(bx0, by - dist, bx0 - dist, by, C_CYAN_NEON)
        c12.draw_line(bx0 - dist, by, bx0, by + dist, C_CYAN_NEON)
        c12.draw_line(bx0, by + dist, bx0 + dist, by, C_CYAN_BRIGHT)
    # Blazing horizontal laser beam cutting across screen
    c12.draw_rect(bx0, by - 4, B_FW - bx0, 9, C_CYAN_MID)
    c12.draw_rect(bx0 + 2, by - 3, B_FW - bx0 - 2, 7, C_CYAN_NEON)
    c12.draw_rect(bx0 - 2, by - 1, B_FW - bx0 + 2, 3, C_CYAN_BRIGHT)
    for fx_notch in range(bx0 + 12, B_FW - 4, 12):
        c12.draw_rect(fx_notch, by - 6, 2, 13, C_CYAN_BRIGHT)
    put_frame(12, c12)

    # Frame 13: Recoil Vent & Recovery
    c13 = PixelCanvas()
    draw_floor_hex(c13, B_AX, B_AY, phase=3, intense=False)
    draw_cyber_fighter(c13, look, T, 'shoot', frame_idx=13, params={
        'lean_x': 0, 'hair_sway': 4, 'coat_sway': 4, 'arm_mode': 'buster'
    })
    # Heat exhaust particle dissipation
    for vx, vy in ((B_AX + 26, B_AY - 72), (B_AX + 32, B_AY - 76), (B_AX + 38, B_AY - 70), (B_AX + 34, B_AY - 60)):
        c13.draw_rect(vx, vy, 2, 2, C_CYAN_BRIGHT)
        c13.put_pixel(vx + 1, vy + 1, C_CYAN_NEON)
    put_frame(13, c13)

    # -------------------------------------------------------------
    # 4. CHARGE (Frames 14..19): AI Tensor Overclock & Matrix Power
    # -------------------------------------------------------------
    for idx_c in range(6):
        cf = PixelCanvas()
        f_num = 14 + idx_c
        draw_floor_hex(cf, B_AX, B_AY, phase=idx_c, intense=True)
        
        # Ascending matrix data columns
        for col_x in (B_AX - 22, B_AX - 12, B_AX + 14, B_AX + 24):
            top_y = 20 + ((idx_c * 13 + col_x * 7) % 35)
            cf.draw_line(col_x, top_y, col_x, B_AY - 2, C_CYAN_DARK)
            for py in range(top_y, B_AY - 4, 7):
                cf.draw_rect(col_x - 1, py, 3, 2, C_CYAN_BRIGHT if ((py + idx_c) & 1) == 0 else C_CYAN_NEON)
                
        # Character in deep power pose
        draw_cyber_fighter(cf, look, T, 'charge', frame_idx=f_num, params={
            'breath': (idx_c & 1), 'crouch_y': 2, 'r_foot_dx': -4, 'f_foot_dx': 4,
            'hair_sway': -2 if (idx_c & 1) else 2, 'arm_mode': 'charge'
        })
        
        # Rotating concentric elliptical cyber auras
        rx_aura = 26 + (idx_c % 3) * 3
        ry_aura = 38 + (idx_c % 3) * 4
        acx = B_AX
        acy = B_AY - 52
        for deg in range(0, 360, 15):
            rad = deg * math.pi / 180
            ax_pt = int(acx + math.cos(rad) * rx_aura)
            ay_pt = int(acy + math.sin(rad) * ry_aura)
            if (deg + idx_c * 30) % 60 == 0:
                cf.draw_rect(ax_pt - 1, ay_pt - 1, 3, 3, C_CYAN_BRIGHT)
            elif (deg % 30) == 0:
                cf.put_pixel(ax_pt, ay_pt, C_CYAN_NEON)
                
        # Ground energy arcs
        if (idx_c & 1) == 0:
            cf.draw_line(B_AX - 12, B_AY - 2, B_AX, B_AY - 48, C_CYAN_BRIGHT)
        else:
            cf.draw_line(B_AX + 12, B_AY - 2, B_AX, B_AY - 48, C_CYAN_NEON)
            
        put_frame(f_num, cf)

    # -------------------------------------------------------------
    # 5. SWORD (Frames 20..23): Hard-Light Tron Saber / Energy Cleave
    # -------------------------------------------------------------
    # Frame 20: High Overhead Saber Coil
    c20 = PixelCanvas()
    draw_floor_hex(c20, B_AX, B_AY, phase=0, intense=True)
    draw_cyber_fighter(c20, look, T, 'sword', frame_idx=20, params={
        'lean_x': -4, 'hair_sway': -6, 'coat_sway': -4, 'arm_mode': 'sword_up'
    })
    # 48px blazing Tron saber ignition overhead
    sbx = B_AX + 9
    sby_hilt = B_AY - 76
    c20.draw_rect(sbx - 2, sby_hilt - 48, 5, 48, C_CYAN_NEON)
    c20.draw_rect(sbx - 1, sby_hilt - 46, 3, 46, C_VOID_DARK)
    c20.draw_line(sbx, sby_hilt - 48, sbx, sby_hilt, C_CYAN_BRIGHT)
    for ny in range(sby_hilt - 44, sby_hilt - 4, 6):
        c20.draw_rect(sbx - 3, ny, 7, 1, C_CYAN_BRIGHT)
    put_frame(20, c20)

    # Frame 21: Explosive Lunge & Giant Crescent Arc Slash!
    c21 = PixelCanvas()
    draw_floor_hex(c21, B_AX + 4, B_AY, phase=1, intense=True)
    draw_cyber_fighter(c21, look, T, 'sword', frame_idx=21, params={
        'lean_x': 8, 'crouch_y': 2, 'f_foot_dx': 10, 'r_foot_dx': -4,
        'hair_sway': 8, 'coat_sway': 8, 'arm_mode': 'sword_slash'
    })
    # MASSIVE 120° Crescent Arc Cleave
    scx = B_AX + 12
    scy = B_AY - 56
    for y in range(10, 126):
        for x in range(B_AX + 8, B_FW - 2):
            dx = x - scx
            dy = (y - scy) * 0.92
            dist = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            if -1.25 <= ang <= 1.20 and 26 <= dist <= 64:
                if dist >= 58:
                    c21.put_pixel(x, y, C_CYAN_BRIGHT if dist >= 61 else C_CYAN_NEON)
                elif dist <= 29:
                    c21.put_pixel(x, y, C_CYAN_NEON)
                elif (x % 6) == 0 or (y % 6) == 0:
                    c21.put_pixel(x, y, C_CYAN_BRIGHT if (x % 12 == 0 and y % 12 == 0) else C_CYAN_MID)
                elif ((x + y) & 3) == 0:
                    c21.put_pixel(x, y, C_CYAN_DARK)
    put_frame(21, c21)

    # Frame 22: Lunge Follow-Through & Ground Impact Sparks
    c22 = PixelCanvas()
    draw_floor_hex(c22, B_AX + 2, B_AY, phase=2, intense=True)
    draw_cyber_fighter(c22, look, T, 'sword', frame_idx=22, params={
        'lean_x': 4, 'crouch_y': 1, 'f_foot_dx': 6, 'arm_mode': 'sword_slash'
    })
    # Residual horizontal energy blade trail
    c22.draw_rect(B_AX + 20, B_AY - 58, 48, 5, C_CYAN_NEON)
    c22.draw_rect(B_AX + 20, B_AY - 57, 46, 3, C_VOID_DARK)
    c22.draw_rect(B_AX + 20, B_AY - 56, 50, 1, C_CYAN_BRIGHT)
    # Arc spark spray
    for deg in range(-60, 60, 12):
        rad = deg * math.pi / 180
        vx = int(scx + math.cos(rad) * 56)
        vy = int(scy + math.sin(rad) * 52)
        c22.draw_rect(vx, vy, 3, 3, C_CYAN_BRIGHT)
        c22.draw_rect(vx - 4, vy, 2, 2, C_CYAN_MID)
    put_frame(22, c22)

    # Frame 23: Flourish & Dissolve
    c23 = PixelCanvas()
    draw_floor_hex(c23, B_AX, B_AY, phase=3, intense=False)
    draw_cyber_fighter(c23, look, T, 'sword', frame_idx=23, params={
        'lean_x': 0, 'arm_mode': 'guard'
    })
    # Dissolving blade embers
    for vx, vy in ((B_AX + 24, B_AY - 68), (B_AX + 30, B_AY - 62), (B_AX + 26, B_AY - 54), (B_AX + 34, B_AY - 64)):
        c23.draw_rect(vx, vy, 2, 2, C_CYAN_NEON)
        c23.put_pixel(vx + 1, vy + 1, C_CYAN_BRIGHT)
    put_frame(23, c23)

    # -------------------------------------------------------------
    # 6. HURT (Frames 24..25): Kinetic Impact Recoil & Chromatic Glitch
    # -------------------------------------------------------------
    # Frame 24: Severe Impact Knockback & Firewall Glitch Slices
    c24 = PixelCanvas()
    draw_floor_hex(c24, B_AX - 4, B_AY, phase=1, intense=False)
    # Base knocked back fighter
    c_temp = PixelCanvas()
    draw_cyber_fighter(c_temp, look, T, 'hurt', frame_idx=24, params={
        'lean_x': -8, 'crouch_y': -2, 'coat_sway': -12, 'hair_sway': -10, 'arm_mode': 'recoil'
    })
    # Apply horizontal glitch scanline slicing with chromatic shift
    shifts = [-5, 6, -4, 5, -6, 4, -3, 5]
    for y in range(B_FH):
        sh = shifts[((y // 6)) % len(shifts)]
        for x in range(B_FW):
            col = c_temp.data[y, x]
            if col[3] > 0:
                # Red chromatic glitch shift left
                if 0 <= x + sh - 2 < B_FW:
                    c24.put_pixel(x + sh - 2, y, C_RED_GLITCH)
                # Cyan trace shift right
                if 0 <= x + sh + 2 < B_FW:
                    c24.put_pixel(x + sh + 2, y, C_CYAN_NEON)
                # Core pixel
                if 0 <= x + sh < B_FW:
                    c24.put_pixel(x + sh, y, C_CYAN_BRIGHT if (y % 6 == 0) else col)
    # Floating glitch fragments
    for fx, fy in ((B_AX + 16, B_AY - 72), (B_AX + 20, B_AY - 52), (B_AX + 14, B_AY - 32), (B_AX - 18, B_AY - 62)):
        c24.draw_rect(fx, fy, 6, 2, C_RED_GLITCH)
        c24.draw_rect(fx + 2, fy + 2, 4, 1, C_CYAN_BRIGHT)
    put_frame(24, c24)

    # Frame 25: Stagger Recovery & Solidification
    c25 = PixelCanvas()
    draw_floor_hex(c25, B_AX, B_AY, phase=2, intense=False)
    draw_cyber_fighter(c25, look, T, 'hurt', frame_idx=25, params={
        'lean_x': -3, 'crouch_y': 2, 'r_foot_dx': -6, 'arm_mode': 'guard'
    })
    # Residual dissipating glitch sparks
    for fx, fy in ((B_AX - 12, B_AY - 68), (B_AX + 14, B_AY - 48), (B_AX - 8, B_AY - 28)):
        c25.draw_rect(fx, fy, 3, 1, C_CYAN_NEON)
    put_frame(25, c25)

    return sheet

if __name__ == '__main__':
    # Test generation with two looks: Female Cyber Runner and Male Tech Operative
    test_female = {
        'body': 'base',
        'face': 'bright',
        'hair': 'base',
        'outfit': 'combat',
        'skin': 'light',
        'hairColor': 'midnight',
        'eyes': 'emerald',
        'outfitColor': 'navy',
        'accent': 'cyan'
    }
    test_male = {
        'body': 'male',
        'face': 'male_sharp',
        'hair': 'spiky',
        'outfit': 'male_suit',
        'skin': 'tan',
        'hairColor': 'blonde',
        'eyes': 'green',
        'outfitColor': 'crimson',
        'accent': 'cyan'
    }
    
    os.makedirs('office/art/incoming', exist_ok=True)
    print('Generating test female battle sheet...')
    s_fem = build_full_battle_sheet(test_female)
    s_fem.save('office/art/incoming/test_female_battle_sheet.png')
    print('Saved office/art/incoming/test_female_battle_sheet.png')

    print('Generating test male battle sheet...')
    s_male = build_full_battle_sheet(test_male)
    s_male.save('office/art/incoming/test_male_battle_sheet.png')
    print('Saved office/art/incoming/test_male_battle_sheet.png')
    
    # Save GIF animations for female: idle, move, shoot, charge, sword, hurt
    anims = [
        ('idle', [0, 1, 2, 3, 4, 5, 6, 7], 125),
        ('move', [8, 9, 10], 90),
        ('shoot', [11, 12, 13], 110),
        ('charge', [14, 15, 16, 17, 18, 19], 100),
        ('sword', [20, 21, 22, 23], 100),
        ('hurt', [24, 25], 140)
    ]
    for anim_name, frames, dur in anims:
        imgs = [s_fem.crop((f * B_FW, 0, (f + 1) * B_FW, B_FH)) for f in frames]
        gif_path = f'office/art/incoming/anim_{anim_name}.gif'
        imgs[0].save(gif_path, save_all=True, append_images=imgs[1:], duration=dur, loop=0)
        print(f'Saved {gif_path}')
    print('Prototype build and GIF generation complete!')
