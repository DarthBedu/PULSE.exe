# Draws the virus list as a PNG for the art designer. Text only, no network.
from PIL import Image, ImageDraw, ImageFont
import textwrap

OUT = r"C:\Work\pulse\office\art\virus-list-for-artist.png"
FONT = r"C:\Windows\Fonts\arial.ttf"
FONT_B = r"C:\Windows\Fonts\arialbd.ttf"

W = 1400
MARGIN = 40
GAP = 20
COLS = 4
CARD_W = (W - 2 * MARGIN - (COLS - 1) * GAP) // COLS
PAD = 16

def f(path, size):
    return ImageFont.truetype(path, size)

F_TITLE = f(FONT_B, 34)
F_HEAD = f(FONT_B, 24)
F_NAME = f(FONT_B, 22)
F_BODY = f(FONT, 18)
F_SMALL = f(FONT, 16)

tiers = [
    ("Basic: chapters 1 to 2", (46, 125, 50), [
        ("Worm", "Copies itself across a network without help.",
         "Fast swarm that spreads to nearby nets.", "Many small identical bugs that multiply."),
        ("Trojan", "Looks harmless, then does damage.",
         "Disguised as a friendly icon or file.", "Cute shell that cracks open."),
        ("Adware", "Floods you with pop-ups and ads.",
         "Spawns extra junk windows during a fight.", "Bright noisy blob covered in banners."),
        ("Spyware", "Watches what you do and reports it.",
         "Steals your Zenny or peeks at your hand.", "Eye-shaped virus with a wire."),
    ]),
    ("Mid: chapters 3 to 4", (230, 140, 20), [
        ("Ransomware", "Locks your files and demands payment.",
         "Locks your chips or to-do list until you win.", "Padlock creature with a countdown."),
        ("Keylogger", "Records every key you press.",
         "Copies your next chip input and repeats it.", "Keyboard-shaped beast with a long tail."),
        ("Phishing", "Tricks you into giving up your details.",
         "Fake friendly message that asks for a password.", "Mask or envelope creature."),
        ("Scareware", "Fakes a warning to frighten you.",
         "Shows a fake alert you must dismiss.", "Siren creature, red and loud."),
        ("Logic bomb", "Stays quiet until a set trigger.",
         "Waits, then strikes after a set number of turns.", "Ticking bomb or clock creature."),
    ]),
    ("Advanced: chapters 5 to 6", (200, 50, 40), [
        ("Rootkit", "Hides deep in the system, hard to find.",
         "Hides in the background, appears late in a fight.", "Ghostly half-transparent figure."),
        ("Botnet", "Controls many infected machines at once.",
         "Calls in backup viruses.", "Hive or swarm with a central core."),
        ("Polymorphic", "Changes its shape to dodge detection.",
         "Changes form or type between turns.", "Shapeshifting blob that morphs."),
        ("Cryptojacker", "Uses your PC's power to mine money for someone else.",
         "Drains your HP slowly each turn.", "Overheating machine creature."),
    ]),
    ("Boss", (120, 60, 180), [
        ("Backdoor", "Leaves a secret entrance open.",
         "Used by a boss to return after a defeat.", "Door-shaped boss with a glowing key."),
        ("Boot sector virus", "Infects the start-up part of a system.",
         "The first enemy at the start of a chapter.", "Small low-level sprite, the oldest look."),
    ]),
]

def wrap(text, font, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if font.getlength(t) <= width:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines

def card_height(item):
    _, real, game, look = item
    inner = CARD_W - 2 * PAD
    h = PAD + 30
    h += len(wrap(real, F_BODY, inner)) * 24 + 8
    h += len(wrap("In game: " + game, F_BODY, inner)) * 24 + 8
    h += len(wrap("Look: " + look, F_SMALL, inner)) * 21 + PAD
    return h

# compute total height
y = MARGIN + 60
rows_layout = []
for title, color, items in tiers:
    y += 46
    row_heights = []
    for i in range(0, len(items), COLS):
        row = items[i:i + COLS]
        rh = max(card_height(it) for it in row)
        row_heights.append((row, rh))
        y += rh + GAP
    rows_layout.append((title, color, row_heights))
    y += 14
H = y + MARGIN

img = Image.new("RGB", (W, H), (255, 255, 255))
d = ImageDraw.Draw(img)
d.text((MARGIN, MARGIN), "PULSE: virus types for the art brief", font=F_TITLE, fill=(30, 30, 30))
d.text((MARGIN, MARGIN + 44), "Real virus behaviour, the in-game idea, and the look to draw. Basic to boss.", font=F_SMALL, fill=(100, 100, 100))

y = MARGIN + 60
for title, color, row_heights in rows_layout:
    d.rounded_rectangle([MARGIN, y, MARGIN + 14, y + 22], radius=4, fill=color)
    d.text((MARGIN + 24, y - 2), title, font=F_HEAD, fill=(30, 30, 30))
    y += 46
    for row, rh in row_heights:
        for c, item in enumerate(row):
            name, real, game, look = item
            x0 = MARGIN + c * (CARD_W + GAP)
            d.rounded_rectangle([x0, y, x0 + CARD_W, y + rh], radius=12, fill=(248, 248, 246), outline=(200, 200, 196), width=1)
            d.rounded_rectangle([x0, y, x0 + 6, y + rh], radius=3, fill=color)
            ty = y + PAD
            d.text((x0 + PAD + 4, ty), name, font=F_NAME, fill=(30, 30, 30))
            ty += 30
            for ln in wrap(real, F_BODY, CARD_W - 2 * PAD):
                d.text((x0 + PAD + 4, ty), ln, font=F_BODY, fill=(60, 60, 60)); ty += 24
            ty += 8
            for ln in wrap("In game: " + game, F_BODY, CARD_W - 2 * PAD):
                d.text((x0 + PAD + 4, ty), ln, font=F_BODY, fill=(30, 30, 30)); ty += 24
            ty += 8
            for ln in wrap("Look: " + look, F_SMALL, CARD_W - 2 * PAD):
                d.text((x0 + PAD + 4, ty), ln, font=F_SMALL, fill=(110, 110, 110)); ty += 21
        y += rh + GAP
    y += 14

img.save(OUT)
print("saved", OUT, img.size)
