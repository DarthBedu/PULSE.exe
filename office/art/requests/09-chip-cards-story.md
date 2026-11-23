# Request 09: Story chip cards (8 cards)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`; the chip cards are the square cards along the top)
Save results into `office\art\incoming\` as: `chips-story.png` (one picture, eight cards)

## Prompt (paste into Gemini)
Use the chip cards in the attached sprite sheet as the exact reference: the same card size and shape, the same dark grey rounded frame with a thin light rim, the same dark inner window, the same coloured label strip along the bottom, the same chunky pixel-art icons with a 1-pixel dark outline. Draw EIGHT new cards in that exact style.

Leave every label strip completely EMPTY: a plain coloured bar, no letters, no words. The game writes the names.

Lay them out like the reference: 4 cards per row, 2 rows, in one picture (for example 1024 x 512, eight equal cells), each card centred in its cell with an empty gap around it. In order, left to right, top row first:
1. **QuickShot** (strip butter yellow): three small yellow energy bolts in a row, flying to the right.
2. **Snooze** (strip soft lavender blue): a pale crescent moon above a small round alarm clock with its eyes closed.
3. **Tick** (strip bright mint green): a bold green check mark slicing through two small dark squares.
4. **Clearout** (strip pale peach): a short broom sweeping a spray of small white sparkles to the right.
5. **Priority** (strip coral red): a red arrow striking the top of the tallest of three bars.
6. **Recall** (strip light sky blue): a circular arrow looping around a tiny chip card.
7. **Restore** (strip aqua green): a small spray bottle with a few white sparkles and a small plus sign.
8. **Lantern** (strip warm pale gold): a hanging lantern glowing warm yellow with short light rays.

All eight cards the same size, the same frame and the same line weight as the reference cards. Hard pixel edges, no anti-aliasing, no gradients. Do not use pink or magenta in any card. Flat magenta (#FF00FF) background, no text anywhere, no border around the picture, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Every label strip blank; frames match `chip_Cannon` etc. in `bn_assets.png`.
- Cut into `chip_QuickShot`, `chip_Snooze`, `chip_Tick`, `chip_Clearout`, `chip_Priority`, `chip_Recall`, `chip_Restore`, `chip_Lantern` with the same `cell_art` + scale to 96 px wide as the current chip cards.
- Story data: `bn_story.js`, `newChips` in chapters 1 to 3 (colours there match the strips).
