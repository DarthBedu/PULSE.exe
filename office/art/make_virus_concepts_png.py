# Early concept sketches for the virus list, drawn as creatures (humanoid, mob, monster, animal).
# Rough placeholders for the artist to redraw. Drawn at 2x and smoothed down. No network.
import math
from PIL import Image, ImageDraw, ImageFont

OUT = r"C:\Work\pulse\office\art\virus-concepts-early.png"
FONT = r"C:\Windows\Fonts\arial.ttf"
FONT_B = r"C:\Windows\Fonts\arialbd.ttf"
S = 2  # supersampling factor
W, MARGIN, GAP, COLS = 1400, 40, 20, 4
CARD_W = (W - 2 * MARGIN - (COLS - 1) * GAP) // COLS
CARD_H = 380
ART = 170

INK = (40, 40, 40)
PAPER = (250, 250, 247)
WHITE = (255, 255, 255)
SKIN = (245, 215, 185)
GOBLIN = (120, 190, 120)
RED = (200, 50, 45)
ORANGE = (240, 150, 40)
GREEN = (60, 150, 80)
PURPLE = (130, 80, 190)
LIGHT_PURPLE = (220, 205, 240)
PINK = (235, 140, 130)
DIRT = (160, 120, 90)
SLATE = (70, 80, 95)
YELLOW = (255, 210, 60)
BLUE = (60, 120, 200)


def font(path, size):
    return ImageFont.truetype(path, size * S)


F_NAME = font(FONT_B, 22)
F_BODY = font(FONT, 16)
F_SMALL = font(FONT, 14)
F_TITLE = font(FONT_B, 34)
F_SUB = font(FONT, 16)


class Cv:
    """Draws in card-art coordinates (0..170). Set ox, oy to the art box origin first."""

    def __init__(self, d):
        self.d = d
        self.ox = 0
        self.oy = 0

    def p(self, x, y):
        return ((self.ox + x) * S, (self.oy + y) * S)

    def box(self, x0, y0, x1, y1):
        a = self.p(x0, y0)
        b = self.p(x1, y1)
        return [a[0], a[1], b[0], b[1]]

    def ell(self, x0, y0, x1, y1, fill=None, w=3):
        self.d.ellipse(self.box(x0, y0, x1, y1), fill=fill,
                       outline=INK if w else None, width=max(w, 1) * S)

    def circ(self, cx, cy, r, fill=None, w=3):
        self.ell(cx - r, cy - r, cx + r, cy + r, fill=fill, w=w)

    def rect(self, x0, y0, x1, y1, fill=None, w=3, radius=0):
        b = self.box(x0, y0, x1, y1)
        if radius:
            self.d.rounded_rectangle(b, radius=radius * S, fill=fill,
                                     outline=INK if w else None, width=max(w, 1) * S)
        else:
            self.d.rectangle(b, fill=fill, outline=INK if w else None, width=max(w, 1) * S)

    def poly(self, pts, fill=None, w=3):
        flat = []
        for x, y in pts:
            flat.extend(self.p(x, y))
        self.d.polygon(flat, fill=fill, outline=INK if w else None)
        if w:
            self.d.line(flat + flat[:2], fill=INK, width=w * S, joint="curve")

    def line(self, pts, w=3, fill=INK):
        flat = []
        for x, y in pts:
            flat.extend(self.p(x, y))
        self.d.line(flat, fill=fill, width=w * S, joint="curve")

    def arc(self, x0, y0, x1, y1, a0, a1, w=3, fill=INK):
        self.d.arc(self.box(x0, y0, x1, y1), a0, a1, fill=fill, width=w * S)

    def text(self, x, y, s, fnt, fill=INK):
        self.d.text(self.p(x, y), s, font=fnt, fill=fill)


def eye(c, cx, cy, r, look=(0, 0)):
    c.circ(cx, cy, r, fill=WHITE, w=2)
    c.circ(cx + look[0] * r * 0.35, cy + look[1] * r * 0.35, r * 0.45, fill=INK, w=0)


def smile(c, cx, cy, r, w=2):
    c.arc(cx - r, cy - r, cx + r, cy + r, 20, 160, w=w)


def wrap(text, fnt, width):
    out, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if fnt.getlength(t) <= width:
            cur = t
        else:
            out.append(cur)
            cur = word
    if cur:
        out.append(cur)
    return out


# ---------- creatures (local art coordinates 0..170, ground near y=160) ----------

def worm(c):
    segs = [(22, 126, 17), (46, 122, 19), (72, 120, 20), (98, 122, 19), (122, 126, 17)]
    for i, (x, y, r) in enumerate(segs):
        for dx in (-6, 6):
            c.line([(x + dx, y + r - 2), (x + dx * 1.4, y + r + 10)], w=2)
        c.circ(x, y, r, fill=GREEN if i % 2 == 0 else (90, 180, 110), w=3)
    c.circ(146, 106, 22, fill=GREEN, w=3)
    c.line([(140, 88), (134, 68)], w=2)
    c.circ(134, 66, 4, fill=ORANGE, w=2)
    c.line([(152, 88), (158, 68)], w=2)
    c.circ(158, 66, 4, fill=ORANGE, w=2)
    eye(c, 139, 102, 6, (1, 0))
    eye(c, 153, 102, 6, (1, 0))
    smile(c, 146, 110, 8)


def trojan(c):
    c.rect(40, 80, 122, 108, fill=GREEN, radius=10)
    c.poly([(104, 84), (124, 44), (146, 46), (128, 90)], fill=GREEN)
    c.poly([(126, 46), (162, 58), (156, 74), (128, 68)], fill=GREEN)
    c.poly([(128, 46), (132, 30), (142, 48)], fill=GREEN)
    c.poly([(112, 50), (122, 36), (118, 60)], fill=INK, w=0)
    c.circ(142, 56, 3, fill=INK, w=0)
    for x0 in (48, 62, 96, 110):
        c.rect(x0, 104, x0 + 10, 150, fill=GREEN, radius=3)
    c.poly([(40, 84), (20, 72), (24, 98)], fill=GREEN)
    c.text(72, 86, "?", F_SMALL, fill=WHITE)


def adware(c):
    c.ell(42, 58, 128, 144, fill=GREEN)
    eye(c, 68, 88, 10)
    eye(c, 100, 88, 10)
    c.ell(74, 106, 96, 126, fill=INK, w=0)
    c.line([(46, 110), (26, 118)], w=5)
    c.rect(4, 62, 46, 84, fill=WHITE, radius=3)
    c.line([(12, 70), (38, 70)], w=2)
    c.line([(12, 78), (32, 78)], w=2)
    c.line([(126, 112), (142, 114)], w=5)
    c.poly([(142, 102), (168, 92), (168, 134), (142, 124)], fill=YELLOW)
    c.rect(62, 136, 76, 156, fill=GREEN, radius=4)
    c.rect(94, 136, 108, 156, fill=GREEN, radius=4)


def spyware(c):
    c.poly([(62, 88), (108, 88), (116, 150), (54, 150)], fill=SLATE)
    c.circ(85, 64, 22, fill=SKIN, w=2)
    c.rect(60, 40, 110, 48, fill=INK, w=0, radius=2)
    c.rect(72, 22, 98, 44, fill=INK, w=0, radius=4)
    c.circ(76, 64, 3, fill=INK, w=0)
    c.circ(94, 64, 8, fill=WHITE, w=2)
    c.circ(95, 64, 4, fill=GREEN, w=0)
    smile(c, 85, 70, 6, w=2)
    c.line([(62, 96), (44, 122)], w=6, fill=SLATE)
    c.line([(108, 96), (126, 116)], w=6, fill=SLATE)
    c.circ(44, 126, 5, fill=SKIN, w=2)
    c.circ(126, 120, 5, fill=SKIN, w=2)
    c.rect(64, 146, 80, 160, fill=INK, w=0, radius=2)
    c.rect(90, 146, 106, 160, fill=INK, w=0, radius=2)


def ransomware(c):
    c.arc(72, 6, 100, 30, 180, 360, w=6)
    c.rect(62, 28, 110, 52, fill=YELLOW, radius=4)
    c.circ(86, 74, 22, fill=SKIN, w=2)
    c.rect(70, 76, 102, 88, fill=INK, w=0, radius=3)
    eye(c, 76, 66, 4, (0, 0))
    eye(c, 96, 66, 4, (0, 0))
    c.line([(68, 58), (82, 62)], w=3)
    c.line([(104, 58), (90, 62)], w=3)
    c.rect(60, 96, 112, 150, fill=ORANGE, radius=8)
    c.line([(64, 104), (46, 84), (58, 50)], w=7, fill=ORANGE)
    c.line([(108, 104), (124, 84), (114, 50)], w=7, fill=ORANGE)
    c.circ(58, 48, 5, fill=SKIN, w=2)
    c.circ(114, 48, 5, fill=SKIN, w=2)
    c.rect(68, 150, 82, 164, fill=SLATE, w=0, radius=3)
    c.rect(90, 150, 104, 164, fill=SLATE, w=0, radius=3)


def keylogger(c):
    c.rect(52, 88, 118, 130, fill=ORANGE, radius=8)
    for r in range(2):
        for k in range(5):
            c.rect(58 + k * 12, 94 + r * 14, 66 + k * 12, 102 + r * 14, fill=WHITE, w=1, radius=1)
    c.poly([(68, 50), (58, 36), (74, 46)], fill=ORANGE)
    c.poly([(102, 50), (112, 36), (96, 46)], fill=ORANGE)
    c.circ(85, 62, 20, fill=ORANGE, w=3)
    eye(c, 77, 58, 6, (1, -1))
    eye(c, 93, 58, 6, (1, -1))
    smile(c, 85, 64, 9, w=3)
    c.line([(54, 100), (36, 112), (30, 130)], w=6, fill=ORANGE)
    c.line([(116, 100), (134, 112), (140, 130)], w=6, fill=ORANGE)
    c.rect(62, 130, 74, 152, fill=ORANGE, radius=3)
    c.rect(96, 130, 108, 152, fill=ORANGE, radius=3)
    c.line([(118, 118), (146, 124), (152, 144), (138, 156), (124, 150)], w=2)


def phishing(c):
    c.ell(16, 100, 66, 138, fill=ORANGE)
    c.ell(16, 116, 32, 138, fill=WHITE, w=2)
    c.rect(68, 100, 104, 146, fill=ORANGE, radius=8)
    c.poly([(60, 60), (62, 28), (82, 52)], fill=ORANGE)
    c.poly([(108, 60), (106, 26), (90, 50)], fill=ORANGE)
    c.ell(56, 52, 114, 104, fill=ORANGE)
    c.poly([(100, 70), (150, 86), (100, 98)], fill=ORANGE)
    c.circ(147, 86, 3, fill=INK, w=0)
    c.circ(76, 74, 3, fill=INK, w=0)
    c.circ(96, 72, 3, fill=INK, w=0)
    c.line([(68, 66), (84, 70)], w=2)
    c.line([(98, 64), (110, 68)], w=2)
    c.line([(100, 118), (128, 108)], w=6, fill=ORANGE)
    c.line([(128, 108), (150, 40)], w=1)
    c.arc(138, 34, 158, 54, 0, 270, w=3)
    c.rect(74, 144, 86, 158, fill=ORANGE, radius=3)
    c.rect(92, 144, 104, 158, fill=ORANGE, radius=3)


def scareware(c):
    c.rect(56, 96, 116, 150, fill=ORANGE, radius=8)
    c.ell(54, 52, 116, 108, fill=ORANGE)
    c.rect(72, 32, 98, 46, fill=RED, radius=4)
    c.line([(64, 34), (54, 22)], w=3)
    c.line([(106, 34), (116, 22)], w=3)
    c.line([(85, 28), (85, 14)], w=3)
    eye(c, 70, 70, 9)
    eye(c, 100, 70, 9)
    c.ell(72, 84, 98, 106, fill=INK, w=0)
    c.poly([(76, 84), (80, 92), (84, 84)], fill=WHITE, w=0)
    c.poly([(88, 84), (92, 92), (96, 84)], fill=WHITE, w=0)
    c.line([(56, 112), (30, 96), (22, 70)], w=7, fill=ORANGE)
    c.line([(116, 112), (142, 96), (150, 70)], w=7, fill=ORANGE)
    c.rect(66, 150, 80, 162, fill=ORANGE, radius=3)
    c.rect(92, 150, 106, 162, fill=ORANGE, radius=3)


def logicbomb(c):
    c.line([(80, 68), (92, 52), (110, 46)], w=3)
    c.circ(112, 44, 6, fill=YELLOW, w=2)
    c.circ(85, 104, 36, fill=ORANGE, w=3)
    c.circ(72, 100, 10, fill=WHITE, w=2)
    c.circ(98, 100, 10, fill=WHITE, w=2)
    c.line([(72, 100), (72, 92)], w=2)
    c.line([(72, 100), (78, 104)], w=2)
    c.line([(98, 100), (98, 92)], w=2)
    c.line([(98, 100), (104, 104)], w=2)
    c.line([(74, 124), (84, 120), (96, 124)], w=2)
    c.line([(52, 112), (30, 124), (24, 138)], w=6)
    c.line([(118, 112), (140, 124), (146, 138)], w=6)
    c.rect(68, 136, 80, 156, fill=INK, w=0, radius=3)
    c.rect(90, 136, 102, 156, fill=INK, w=0, radius=3)


def rootkit(c):
    c.ell(40, 78, 130, 134, fill=PINK)
    c.ell(118, 96, 142, 114, fill=PINK)
    c.circ(139, 104, 3, fill=INK, w=0)
    c.circ(104, 92, 4, fill=INK, w=0)
    c.ell(44, 116, 66, 134, fill=PINK)
    c.ell(102, 116, 124, 134, fill=PINK)
    for x in (50, 58, 106, 114):
        c.line([(x, 132), (x - 4, 142)], w=2)
    c.ell(18, 118, 152, 170, fill=DIRT)
    c.line([(28, 126), (40, 120)], w=2)
    c.line([(130, 122), (144, 128)], w=2)


def botnet(c):
    cx, cy = 85, 108
    for deg in (200, 160, 220, 140, 320, 20, 340, 40):
        a = math.radians(deg)
        body = (cx + 22 * math.cos(a), cy + 16 * math.sin(a))
        knee = (cx + 46 * math.cos(a), cy + 34 * math.sin(a))
        foot = (cx + 66 * math.cos(a), cy + 60 * math.sin(a) + (8 if math.sin(a) > 0 else 0))
        c.line([body, knee, foot], w=3)
    c.ell(64, 96, 106, 140, fill=RED)
    c.circ(85, 122, 6, fill=WHITE, w=0)
    c.circ(85, 80, 15, fill=RED, w=3)
    c.circ(78, 76, 3, fill=WHITE, w=0)
    c.circ(92, 76, 3, fill=WHITE, w=0)
    c.circ(81, 66, 2, fill=WHITE, w=0)
    c.circ(89, 66, 2, fill=WHITE, w=0)


def polymorphic(c):
    c.ell(40, 96, 72, 120, fill=ORANGE)
    c.ell(60, 94, 96, 122, fill=RED)
    c.ell(84, 92, 116, 124, fill=PURPLE)
    c.ell(104, 94, 132, 122, fill=BLUE)
    c.rect(52, 118, 60, 138, fill=GREEN, w=2, radius=2)
    c.rect(84, 120, 92, 140, fill=GREEN, w=2, radius=2)
    c.rect(108, 120, 116, 140, fill=GREEN, w=2, radius=2)
    c.line([(132, 112), (160, 106), (166, 126), (148, 140), (136, 128)], w=5, fill=GREEN)
    c.circ(30, 84, 20, fill=GREEN, w=3)
    c.circ(24, 74, 8, fill=WHITE, w=2)
    c.circ(38, 72, 8, fill=WHITE, w=2)
    c.circ(22, 75, 3, fill=INK, w=0)
    c.circ(40, 73, 3, fill=INK, w=0)
    c.line([(16, 98), (32, 100)], w=2)


def cryptojacker(c):
    c.line([(62, 28), (66, 22), (70, 28), (74, 22)], w=2, fill=ORANGE)
    c.line([(84, 26), (88, 20), (92, 26), (96, 20)], w=2, fill=ORANGE)
    c.line([(104, 28), (108, 22), (112, 28), (116, 22)], w=2, fill=ORANGE)
    c.line([(74, 138), (72, 152)], w=8, fill=GOBLIN)
    c.line([(96, 138), (98, 152)], w=8, fill=GOBLIN)
    c.rect(62, 94, 108, 140, fill=RED, radius=10)
    c.line([(62, 108), (48, 124), (56, 138)], w=6, fill=RED)
    c.line([(108, 108), (122, 124), (114, 138)], w=6, fill=RED)
    c.poly([(64, 62), (46, 54), (64, 72)], fill=GOBLIN)
    c.poly([(106, 62), (124, 54), (106, 72)], fill=GOBLIN)
    c.circ(85, 66, 22, fill=GOBLIN, w=2)
    c.circ(76, 64, 5, fill=WHITE, w=2)
    c.circ(94, 64, 5, fill=WHITE, w=2)
    c.circ(78, 64, 2, fill=INK, w=0)
    c.circ(92, 64, 2, fill=INK, w=0)
    c.line([(70, 56), (82, 60)], w=2)
    c.line([(100, 60), (90, 56)], w=2)
    c.arc(74, 70, 96, 86, 20, 160, w=3)
    c.circ(60, 146, 12, fill=YELLOW, w=2)
    c.circ(84, 146, 12, fill=YELLOW, w=2)
    c.circ(108, 146, 12, fill=YELLOW, w=2)
    c.circ(72, 132, 12, fill=YELLOW, w=2)
    c.circ(96, 132, 12, fill=YELLOW, w=2)


def backdoor(c):
    c.rect(40, 26, 130, 160, fill=LIGHT_PURPLE, w=2, radius=40)
    c.rect(62, 92, 108, 150, fill=PURPLE, radius=6)
    c.rect(66, 48, 104, 96, fill=PURPLE, radius=10)
    c.poly([(70, 52), (60, 26), (82, 48)], fill=INK, w=0)
    c.poly([(100, 52), (110, 26), (88, 48)], fill=INK, w=0)
    c.circ(78, 72, 6, fill=YELLOW, w=2)
    c.circ(92, 72, 6, fill=YELLOW, w=2)
    c.circ(78, 72, 2, fill=INK, w=0)
    c.circ(92, 72, 2, fill=INK, w=0)
    c.rect(78, 84, 94, 88, fill=INK, w=0)
    c.rect(52, 98, 62, 128, fill=PURPLE, radius=4)
    c.line([(108, 108), (124, 104)], w=6, fill=PURPLE)
    c.circ(130, 104, 8, fill=YELLOW, w=2)
    c.line([(138, 104), (156, 104)], w=4, fill=YELLOW)
    c.rect(68, 150, 82, 162, fill=PURPLE, radius=3)
    c.rect(90, 150, 104, 162, fill=PURPLE, radius=3)


def boot(c):
    c.line([(85, 62), (85, 44)], w=3)
    c.circ(85, 40, 5, fill=YELLOW, w=2)
    for y in (84, 100, 116):
        c.rect(40, y, 50, y + 8, fill=INK, w=0)
        c.rect(120, y, 130, y + 8, fill=INK, w=0)
    c.rect(50, 62, 120, 132, fill=PURPLE, radius=6)
    c.rect(60, 74, 110, 110, fill=WHITE, w=2)
    c.rect(70, 84, 80, 94, fill=INK, w=0)
    c.rect(90, 84, 100, 94, fill=INK, w=0)
    c.rect(74, 100, 96, 104, fill=INK, w=0)
    c.rect(60, 132, 72, 150, fill=PURPLE, radius=2)
    c.rect(98, 132, 110, 150, fill=PURPLE, radius=2)


CARDS = [
    ("Worm", GREEN, worm, "Fast swarm", "Copies itself across nets. Spreads to nearby nets."),
    ("Trojan", GREEN, trojan, "Disguised", "Looks like a friendly file. Cracks open to hit you."),
    ("Adware", GREEN, adware, "Pop-up flood", "Spawns extra junk windows during a fight."),
    ("Spyware", GREEN, spyware, "Peek", "Steals Zenny or peeks at your chip hand."),
    ("Ransomware", ORANGE, ransomware, "Lock", "Locks your chips or to-do list until you win."),
    ("Keylogger", ORANGE, keylogger, "Copy input", "Copies your next chip input and repeats it."),
    ("Phishing", ORANGE, phishing, "Fake message", "Asks for a password with a friendly message."),
    ("Scareware", ORANGE, scareware, "Fake alert", "Shows a fake alert you must dismiss."),
    ("Logic bomb", ORANGE, logicbomb, "Timed strike", "Waits a set number of turns, then strikes."),
    ("Rootkit", RED, rootkit, "Hide", "Hides in the background, appears late in a fight."),
    ("Botnet", RED, botnet, "Call backup", "Calls in backup viruses from the swarm."),
    ("Polymorphic", RED, polymorphic, "Shapeshift", "Changes form or type between turns."),
    ("Cryptojacker", RED, cryptojacker, "Drain", "Drains your HP slowly each turn."),
    ("Backdoor", PURPLE, backdoor, "Return", "A boss uses it to come back after a defeat."),
    ("Boot sector virus", PURPLE, boot, "Opening enemy", "The first enemy at the start of a chapter."),
]

rows = math.ceil(len(CARDS) / COLS)
H = MARGIN + 100 + rows * (CARD_H + GAP) + MARGIN
big = Image.new("RGB", (W * S, H * S), WHITE)
d = ImageDraw.Draw(big)
cv = Cv(d)


def T(x, y, s, fnt, fill=INK):
    d.text((x * S, y * S), s, font=fnt, fill=fill)


T(MARGIN, MARGIN, "PULSE: early virus concepts", F_TITLE)
T(MARGIN, MARGIN + 44, "Rough creature sketches for the artist. Label, what it does, and the one-line ability.",
  F_SUB, fill=(100, 100, 100))

for i, (name, col, fn, tag, ability) in enumerate(CARDS):
    r, c_ = divmod(i, COLS)
    x0 = MARGIN + c_ * (CARD_W + GAP)
    y0 = MARGIN + 100 + r * (CARD_H + GAP)
    d.rounded_rectangle([x0 * S, y0 * S, (x0 + CARD_W) * S, (y0 + CARD_H) * S], radius=12 * S,
                        fill=PAPER, outline=(200, 200, 196), width=S)
    d.rounded_rectangle([(x0 + 12) * S, (y0 + 12) * S, (x0 + CARD_W - 12) * S, (y0 + 12 + ART) * S],
                        radius=8 * S, fill=WHITE, outline=(225, 225, 220), width=S)
    cv.ox = x0 + (CARD_W - 170) // 2
    cv.oy = y0 + 12
    fn(cv)
    ty = y0 + ART + 26
    T(x0 + 16, ty, name, F_NAME)
    ty += 30
    tag_w = F_SMALL.getlength(tag) / S + 16
    d.rounded_rectangle([(x0 + 16) * S, ty * S, (x0 + 16 + tag_w) * S, (ty + 22) * S], radius=6 * S, fill=col)
    T(x0 + 24, ty + 3, tag, F_SMALL, fill=WHITE)
    ty += 32
    for ln in wrap(ability, F_BODY, (CARD_W - 32) * S):
        T(x0 + 16, ty, ln, F_BODY, fill=(60, 60, 60))
        ty += 22

img = big.resize((W, H), Image.LANCZOS)
img.save(OUT)
print("saved", OUT, img.size)
