# Plan: pixel-art look and custom PULSE agents

Written 2026-11-14. Plan only. Nothing is changed in the app or in any sprite file.

## What the owner decided
- The game will look pixelated.
- Later, each player can create their own PULSE agent (custom look, name, persona).
- Pixellab will be used for pixel art going forward.

## What this changes
1. **Likeness is the weak point.** Pixellab's free-tier tests kept the style but not the face of IRIS. A custom agent needs a repeatable look, so do not rely on Pixellab alone to keep a character the same across frames.
2. **Privacy and the local-only rule.** Pixellab is an online service. Every prompt and reference picture a player makes is sent to its servers. For the owner's own use that is approved. For friends or a store release, players' prompts and pictures would leave their phones, and that needs a clear note in the app and the owner's agreement.
3. **Cost.** The free tier is a few generations, which is fine for testing and nowhere near enough for many players. A paid plan or a per-player limit would be needed before a wider release.
4. **Licence.** Check Pixellab's terms for commercial use and for who owns generated art before any release.

## Options for custom agents
| Option | How it works | Privacy | Cost | Fit |
|---|---|---|---|---|
| A. Pixellab per agent | Player types a description, Pixellab draws it | Data leaves the phone | Per generation | Easy to build, weak on consistency |
| B. Local builder (recommended) | Player picks hair, face, outfit and colours from a fixed set of pixel parts, drawn once | Stays on the device | None per player | Consistent look, fits the local-only rule |
| C. Both | Local builder by default; Pixellab only if the player opts in | Opt-in only | Per opt-in | Most flexible, most work |

**Recommendation: B for the first version.** It keeps every agent consistent and keeps player data on the device. Pixellab stays useful for drawing the parts once, for the fixed game art (viruses, bosses, areas).

## Pixel size (to decide)
- Battle sprites: 64 × 64 or 128 × 128 per agent.
- Portrait on Home: 128 × 192 (the size of the test in `office\art\pixellab-test\`).
- One fixed palette for all of the game, so new art matches old art.

## Steps (later, after approval)
1. Decide the pixel size and palette.
2. Draw the base parts (face, hair styles, outfits, eyes) once, with Pixellab or Gemini.
3. Build the local picker in the app (no network).
4. Test the picker on a scratch copy, then on the phone.
5. Only then decide on the Pixellab opt-in and the paid plan.

## Decisions (owner)
1. **Custom agents: Option B, parts-based builder.** Decided.
2. **Art: the owner will hire a pixel artist, or combine effort with one.** Pixellab stays optional for drafts. The parts list in step 2 goes to the artist first.
3. Keep the current art until the overhaul starts: decided.
4. **Battle sprites: 128 × 128 pixels.** Decided.
5. **Iris Combat Weapon & Stance: Floating Cyber Tablet.** Left leg bent forward, right leg braced back. The tablet hovers mid-air as her weapon/focus. All offensive and defensive skills (beams, shields, chips) originate from and are cast by the tablet. Decided.
6. **Enemy Sleeping Sprites Rule:** Any enemy sleeping pose must strictly match the base sprite's exact colors, rim, and anatomy (no palette drift). Eyes must be fully closed, and it must include dozing 'Zzz'. Decided.

## Still open
- Nothing for now. The artist brief is the next step, when you start the overhaul.
3. Keep the current non-pixel art until the pixel version is ready? **Decided: yes. Keep the current art until the graphic overhaul starts.**
