# PULSE ART RULES (save this whole file as a source in the Gemini notebook)

Purpose: every picture for the PULSE game world follows these rules, so characters, monsters, places and
interface pieces made weeks apart still look like one game. When the notebook is asked to write an image
prompt, it must apply the MAIN RULES first, then the section for that kind of picture, then fill in the
template for that picture. If a request breaks a rule, say which rule and offer a fix instead of drawing it.

Nothing in this notebook is private: it only describes a fictional game. Never add real names, real
workplaces, real places, health details, photos of real people or any personal information.

---------------------------------------------------------------------
## PART 1. THE MAIN RULES (apply to every single picture)
---------------------------------------------------------------------

M0. NAMES. The living program inside the PET is called a PULSE (this world's word for what other games call
    an agent). Wherever these rules say "agent", read "PULSE". A PULSE can wear different PERSONAS: IRIS is the
    first persona and the only one for now. More personas will come later, so every persona gets its own id,
    its own accent colour and its own full portrait and battle set, built with the Character Template.

M1. ONE WORLD. Everything lives inside "the Net", a glowing cyber world seen through a small handheld
    device called the PET. Mood: calm, clever, slightly lonely, quietly warm. Not grim, not childish,
    not gory. Think a tidy night-time control room made of light.

M2. TWO ART STYLES ONLY. Pick the right one for the picture type and never mix them in one picture.
    - STYLE P (portrait): polished anime illustration, clean line art, soft cel shading, a little glow.
      Used for people and agents shown in conversation (face and shoulders).
    - STYLE B (battle pixel art): chunky pixel art, hard pixel edges, flat colours with simple shading,
      one dark navy outline. Used for everything that moves or sits in the battle field.
    Backgrounds and places use STYLE B pixel art unless the section says otherwise.

M3. THE HOUSE PALETTE. Dark navy base, teal and cyan light, warm gold accents, plus ONE strong accent colour
    per character or monster (see M4). Core colours:
    - Deep navy  #04121A, panel navy #0B2B36, outline navy #0C1022
    - Teal/cyan light #19C3B1 and #7DF9FF
    - Gold #FFD23F (rewards, highlights, key items)
    - Alert red-coral #FF4D6D (danger, enemies, damage)
    - Soft white #E6FBFF (text-like glints, eyes, sparkles)
    Player side of the battle field is BLUE, enemy side is RED. Keep that everywhere.

M4. ONE ACCENT COLOUR PER CHARACTER. Each character or monster gets one signature accent colour that
    is not used by the others (IRIS: teal; Snoozle: butter yellow; Backlog: orange; Blotch: ink green;
    Mothball: moth grey with a pale yellow glow; LACUNA: pale violet-grey light, see Part 3).
    Write the accent colour into every prompt for that character.

M5. BACKGROUND IS FLAT MAGENTA. Every character, monster, chip icon and object is drawn on a perfectly flat,
    single-colour #FF00FF background with nothing else on it (no shadow, no floor line, no gradient, no
    frame). The game removes this colour. Therefore the character itself must NEVER contain pink,
    magenta, violet or purple. Use red, orange, yellow, green, cyan, blue, white, grey or brown instead.
    Exception: full-scene backgrounds (battle arenas, area backdrops) have no magenta key, they fill the canvas.

M6. NO TEXT, EVER. No letters, numbers, labels, logos, watermarks, signatures, speech bubbles, "Z" sleep
    marks or UI words inside any picture. The game draws all text itself. Dial faces and gauges use plain
    tick marks only.

M7. DARK OUTLINE ON EVERYTHING (style B). One pixel thick, colour #0C1022 (deep navy), closed all the way
    around the sprite, no gaps. The outline is what hides edge problems, so a sprite without one fails.

M8. HARD EDGES, FEW COLOURS (style B). No anti-aliasing, no blur, no gradients, no soft shadows, no glow
    halos baked in. At most 24 colours per character or monster. Shading is two or three flat steps.

M9. FULL BODY, ALWAYS (style B). Head to feet or whole creature visible in every frame, never cropped at
    the edge. Leave at least 2 px of empty space between the sprite and each edge of its cell.
    Effects (beams, sparks) may extend outward, but the body must stay complete.

M10. SAME SIZE, SAME FEET LINE. Every frame of one character uses the same canvas size, the same scale and
     the same feet (anchor) position, so animation does not jump. Frames sit in one row (or a grid)
     with at least 2 px of gap between cells and no visible grid lines or borders.

M11. CONSISTENCY BEATS CREATIVITY. When a reference picture is attached, copy its proportions, face shape,
     colours, outline weight, lighting direction and canvas size exactly and change ONLY what the prompt
     says. Never "improve" or redesign an existing character unless asked. Lighting always comes from the
     upper left.

M12. FACING. In the battle field the player side is on the LEFT and faces RIGHT. Enemies are on the RIGHT and
     face LEFT. Draw side view (a very slight three-quarter angle is allowed), never front view or top view.

M13. SIZE LADDER (battle scale). Keep creatures in proportion on the same field:
     small virus 55-70 px wide (like a drone or slime), medium virus 80-100 px (like a tank),
     large virus 110-130 px, boss about 170 x 128 px (like the existing core boss).
     The player agent frame is 149 x 133 px with the feet anchor at x=75, y=119.

M14. READABLE AT PHONE SIZE. The game is played on a phone, so shapes must read at about 70 px tall:
     one clear silhouette, big eyes or one clear focal detail, no tiny decorations that vanish.

M15. NEVER PRODUCE: gore, weapons pointed at the viewer, real brands or logos, copyrighted characters,
     names or designs from other games (including Mega Man / Battle Network), real people, photos,
     sexual content, or anything with text. Original designs only.

M16. DELIVERY. One picture per request unless the template asks for a set. PNG. Name files with the
     naming scheme in Part 5. If the generator cannot give an exact size, give the nearest larger size with
     the same proportions; never crop the character to fit.

M17. ENEMY SLEEPING SPRITES. When an enemy has a sleeping pose (_sleep), its body, rim, outline, palette
     and proportions must stay 100% identical to its normal idle sprite. Eyes must be completely closed in
     peaceful downward curved arcs (never open or staring), and it must include drifting pixel-art 'Zzz'
     in soft lavender/cyan (#B8A6FF) floating above its head.

---------------------------------------------------------------------
## PART 2. THE WORLD (what exists, so new things fit)
---------------------------------------------------------------------

THE PET: a handheld device with a screen. The player is the "operator". The personal assistant lives
inside it as an agent (a living program).

AREAS OF THE NET (each is a place, with its own tint and its own viruses):
| Area id | Name | Built from | Look and mood |
|---|---|---|---|
| home | PET Home | the assistant itself | safe hub: calm teal, soft light, tidy shelves of data, shop counter glow |
| task | Task Net | to-dos and reminders | the original look: neon cyan grid floor, floating cubes, tidy lists of light |
| body | Body Net | health and exercise | warm orange tint: pulse lines, slow tough creatures, heal pads |
| memory | Memory Net | notes and day logs | cool violet-blue tint: trapped floors, fast drones, drifting pages and photos |
| work | Work Net | the shift roster | late-night control-room look: signal boards, schedule rails, a clock that never stops (locked for now) |
| under | Undernet | story only | dark, broken, flickering: torn data, dim red warning lights (locked for now) |
| core | The Core | final area | huge machine heart, red-gold light, big symmetrical architecture |

The game applies the area tint itself by colour-blending over the picture, so when art for several areas is
made from one base picture, paint it in the neutral cyan palette and let the game tint it. Only make a
separate full-colour picture for an area when it has its own special structure.

BATTLE FIELD: a 3-row by 6-column grid of panels seen from slightly above and in front. The left 3 columns
are blue panels (player), the right 3 are red panels (enemies). Panel states: normal, cracked, trap
(red spikes), heal pad (green cross), marked (pulsing outline).

CAST (fictional, add new ones to this table with the Character Template in Part 4):
| Id | Role | Style | Accent | One-line look |
|---|---|---|---|---|
| iris | first persona of the player's PULSE, the assistant | P + B | teal | calm young woman, short dark-navy hair with cyan tips, dark high-collar jacket, small beauty mark under left eye, cool expression |
| operator | the player | never drawn | - | only ever a name tag in dialogue, never a picture |
| pet | the device's system voice | none | - | no body: a simple glowing screen glyph if needed |
| lacuna | rival agent, a lost assistant | P + B | pale violet-grey light | tall, thin, faded look like an old screen, soft static at the edges, tired but polite |
| snoozle | virus, chapter 1 | B | butter yellow | round alarm-clock creature, two bells, sleepy half-closed eyes, short stubby legs |
| backlog | virus, chapter 2 | B | orange | stack of paper-like tabs that keeps growing taller |
| blotch | virus, chapter 3 | B | ink green | a blot of smeared ink that fades in and out |
| mothball | boss, chapter 3 | B | moth grey with pale yellow glow | huge dusty moth made of folded paper, hovering, dull heavy wings |
| overlord | core boss | B | red-magenta armour (existing art) | large horned armoured robot (keep as is) |

---------------------------------------------------------------------
## PART 3. RULES BY PICTURE TYPE
---------------------------------------------------------------------

### 3A. PORTRAITS (people and agents in conversation) - STYLE P
- Framing: head and shoulders (bust), looking slightly toward the viewer, head angle identical in every
  frame of one character. Flat #FF00FF background.
- Frame size: tall cells about 440 x 786 px; a sheet is a 4 x 4 grid of cells with 40 px gaps (1960 x 3344).
  Prompts must say "tall portrait canvas, about 9:16".
- One master picture first ("neutral"). Every other expression is the same picture with ONLY the eyes,
  eyebrows and mouth changed. Hair, face shape, skin tone, clothes, lighting, outline weight and position
  must not move by even a pixel.
- Standard expression set (every speaking character needs these 7): neutral, happy, sad, angry, surprised,
  shy (flattered or embarrassed), smug (teasing or proud).
- Extra sets when needed: blink (eyes fully closed), speaking mouth closed / half / open, laugh (2 frames),
  thinking (3 frames), wave (2 frames).
- Skin tone, eye colour and hair colour are written into the character's template and copied exactly.
- No text, no frame, no shadow, no jewellery that changes between frames.

### 3B. PLAYER-SIDE BATTLE SPRITES (an agent in the battle field) - STYLE B
- One row of frames, each 149 x 133 px, feet anchor at x=75, y=119, standing on the same line in every frame.
- Faces right. Full body. Same outfit and colours as the portrait, simplified into pixel art.
- Standard animation set: idle (4 frames, slow breathing), move (4), shoot (3), charge (3), sword (3), hurt (2).
- Keep the face readable: eyes and hair colour must match the portrait.

### 3C. VIRUSES AND MONSTERS - STYLE B
- Faces left. Side view. Standing on a flat floor line.
- Standard frames: normal, attack (anticipation pose with a visible warning, e.g. eyes wide, charge glow),
  hurt (optional), and any special pose the monster needs (asleep, faded, growing).
- Design recipe: ONE simple silhouette idea + ONE signature detail + ONE accent colour (M4). Examples:
  clock + bells, paper stack, ink blot.
- Personality shows in the eyes and posture: lazy, angry, shy, hungry. Cute-but-annoying beats scary.
- Size follows the size ladder (M13). A virus should be readable as "what it is" in one second.
- Give every monster a one-line "behaviour" in its template (how it moves and attacks) so the art matches
  how it plays.

### 3D. BOSSES - STYLE B
- Same rules as viruses but larger (about 170 x 128 px), more symmetrical, with a clear weak point or
  glowing core that the player can aim at. At least two frames: normal and attack. A third "enraged"
  frame (brighter glow, cracks) is wanted for phase 2.
- Boss palette uses the monster's accent colour plus gold highlights on the weak point.

### 3E. NPCs (other agents, shopkeepers, guides)
- Every NPC who speaks gets a PORTRAIT set (3A, at least the 7 standard expressions).
- Only NPCs who appear in the battle field also get a battle sprite (3B/3C).
- Each NPC needs: a silhouette different from IRIS and every other NPC, one accent colour, one
  recognisable prop or accessory, and a hint of their story in the outfit (worn out, tidy, patched).
- Humans are never drawn. The world only has programs, agents and viruses; "people" appear as name tags.

### 3F. BATTLE ENVIRONMENT (arena backdrop) - STYLE B, full canvas, no magenta
- Canvas 600 x 400 px (3:2), full colour, JPG or PNG.
- Composition: top 45% is the scene (sky of data, horizon, distant objects), a bright glowing horizon line
  about 25% from the top, a perspective neon grid receding to the horizon, and the bottom half calm and
  dark and low-detail because the panels are drawn on top of it.
- Do NOT paint the battle panels, characters, UI or text into the arena.
- Keep detail low and contrast soft in the middle band (where the fight happens) so sprites stay readable.
- Distant decoration (floating cubes, stars, scrolling code shapes) only near the top and edges.
- The same base is reused for several areas, tinted by the game (see Part 2), so keep colours neutral cyan
  on navy.

### 3G. PLACES, LOCATIONS AND AREA SCENES (new areas, hubs, shops, story scenes) - STYLE B
- Canvas 600 x 400 for in-battle backdrops; 360 x 640 (9:16) for full-screen phone scenes such as the PET Home
  or a shop; always state which.
- Each location gets: a one-line identity ("a train-control room made of light"), a landmark that appears in
  every picture of that place, a colour mood from the house palette, and the time-of-day feeling.
- Layered depth: far (dark, small), middle (main shapes), near (a few dark framing shapes at the edges).
- Interactive spots (shop counter, door, terminal) must be large, clear and gold-highlighted so a thumb can
  find them.
- No characters inside the backdrop unless the template says so; NPCs are added as separate sprites.

### 3H. BATTLE CHIPS (card icons) - STYLE B
- Card is 96 x 94 px: dark rounded frame, a window with the icon, a coloured name strip along the bottom
  (the strip is left BLANK, the game writes the name).
- Strip colour = rarity: common warm orange/pink-free tones (orange, light blue, green), uncommon silver-blue
  or amber, rare gold or cyan-white. Keep the existing chip sheet as the reference.
- The icon inside is one bold symbol on a dark background, readable at 40 px. Chips named for an effect
  should look like that effect (a clock for "freeze", a recycle loop for "repeat").
- Chip sets are delivered as a grid of equal cards, 4 per row, magenta gap between cards.

### 3I. EFFECTS (shots, explosions, beams, sparks) - STYLE B
- Brightest colours in the world, 2 to 4 frames, centred on the effect, magenta background, no outline
  needed on glows but hard pixel edges still apply.
- Player effects are cyan or white-gold; enemy effects are red-coral or yellow.
- Never use pink or purple for effects.

### 3J. UI PIECES AND ICONS (buttons, bars, badges, app icons)
- Rounded dark-navy shapes with a 1 px teal edge and gold accent for important actions.
- App icon: 512 x 512, one bold symbol, high contrast, no text, must read at 48 px.
- UI pictures are flat vector-like pixel art with no gradients; the game draws every word.

---------------------------------------------------------------------
## PART 4. TEMPLATES (the notebook fills one in before writing any prompt)
---------------------------------------------------------------------

### Character template
- id (lowercase, one word):
- role in the story (one line):
- style set needed: portrait set? battle sprite? both?
- body or silhouette idea (one simple shape):
- signature detail (one):
- accent colour (hex) and one supporting colour:
- skin / material and eye colour:
- hair or head shape (for portraits):
- outfit and prop:
- personality shown through (eyes, posture, expression):
- size (pixels) and size-ladder class:
- animation or expression list needed:
- reference picture to attach:
- what must never change (list):

### Monster template
- id, chapter, area:
- behaviour (how it moves and attacks, in plain words):
- silhouette idea + signature detail:
- accent colour (hex):
- size class and pixel size:
- frames needed (normal, attack, hurt, special):
- weakness shown visually (if any):
- reference picture to attach:

### Location template
- id and area it belongs to:
- identity in one line:
- landmark that always appears:
- colour mood (house palette) and time-of-day feeling:
- layers: far / middle / near:
- interactive spots:
- canvas size and orientation:
- tint plan: neutral base tinted by the game, or its own full colour:

### Item / chip template
- id, effect in plain words:
- one bold symbol:
- rarity (colour strip):
- size (card 96 x 94 or icon size):

---------------------------------------------------------------------
## PART 5. FILE NAMES AND DELIVERY
---------------------------------------------------------------------
Lowercase, dashes, no spaces. Pattern: kind-id-detail.png
- portraits: p-<id>-<expression>.png   (p-iris-happy.png)
- player battle strip: bt-<id>-<animation>.png
- virus or boss: v-<id>.png (one picture, several cells), boss: v-<id>-boss.png
- chips: chip-<id>.png, chip sets: chips-<set>.png
- arena or location: bg-<id>.png (bg-task.png, bg-pethome.png)
- effects: fx-<id>.png
- ui and icons: ui-<id>.png
Each request names its file(s) exactly. The files are saved in the project's "incoming" art folder and a
programmer checks them before use. A file that fails the checks is regenerated, never patched by hand.

THE CHECKS (a picture fails if any of these is true):
1. Not PNG with a flat #FF00FF background (characters, items, effects) or not exactly the requested size.
2. Pink, magenta or violet pixels inside the character.
3. No continuous dark navy outline (style B).
4. Anti-aliased or blurry edges, gradients, or more than 24 colours.
5. Any cropped body part, or less than 2 px of clear space at any edge.
6. Frames of one character differ in size, scale or feet line.
7. Any text, letters, numbers, logos or watermark.
8. Face, hair, outfit or colours differ from the reference (portraits: anything except eyes, brows, mouth).
9. Lighting not from the upper left, or the wrong facing direction (M12).
10. Contains anything in rule M15.

---------------------------------------------------------------------
## PART 6. THE PROMPT SKELETON (the notebook writes every prompt in this order)
---------------------------------------------------------------------
1. Reference line: "Use the attached picture as the exact style and design reference. Keep <list what must
   not change>. Change ONLY <what this request changes>."
2. What to draw (from the filled template), the accent colour hex, and the style (P or B).
3. Frames: how many, in what order, each in its own equal cell side by side, with a gap between cells.
4. Technical lines, always included word for word:
   "Flat solid magenta #FF00FF background, nothing else on it. One-pixel dark navy outline #0C1022 around the
   whole figure. Hard pixel edges, no anti-aliasing, no gradients, at most 24 colours. Full body in every
   frame with at least 2 pixels of clear space on all four sides. Same size and same feet line in every
   frame. Light from the upper left. No text, letters, numbers or watermark. Do not use pink, magenta or
   violet anywhere in the figure."
   (For portraits replace the pixel-art sentences with: "Clean anime line art, soft cel shading, identical
   head angle, framing, canvas size and lighting to the reference.")
5. Exact canvas size and how many pictures to return.

SHORT REMINDER TO PASTE AT THE START OF A NEW CHAT WITH THE NOTEBOOK:
"Follow the PULSE ART RULES. First list which rules apply to this picture type, then fill the matching
template, then write the prompt using the prompt skeleton. If anything in my request breaks a rule, tell
me which rule and propose a fix before writing the prompt."
