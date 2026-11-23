# Request 16: Story chip cards, chapters 4 to 6 (6 cards)
Status: waiting for art
Reference to attach in Gemini: `bn_assets.png` (the game's current battle sprite sheet, in `C:\Work\pulse`; the chip cards are the square cards along the top)
Save results into `office\art\incoming\` as: `chips-story2.png` (one picture, six cards)

## Prompt (paste into Gemini)
Use the chip cards in the attached sprite sheet as the exact reference: the same card size and shape, the same dark grey rounded frame with a thin light rim, the same dark inner window, the same coloured label strip along the bottom, the same chunky pixel-art icons with a 1-pixel dark outline. Draw SIX new cards in that exact style.

Leave every label strip completely EMPTY: a plain coloured bar, no letters, no words. The game writes the names.

Lay them out in 3 cards per row, 2 rows, in one picture (for example 1536 x 1024, six equal cells), each card centred in its cell with an empty gap around it. In order, left to right, top row first:
1. **Lullaby** (strip pale lavender blue): a small crescent moon resting on a soft cloud, with three tiny stars.
2. **Dawn** (strip warm apricot orange): a half sun rising over a flat horizon line, with short straight rays and a thin shield outline around it.
3. **Breaker** (strip cool steel grey): a small hammer striking a grey shell plate, with a jagged crack and two chips flying off.
4. **Keepsake** (strip soft rose-orange, NOT pink): a small locket on a short chain, closed, with one tiny sparkle.
5. **Streak** (strip bright mint green): three green energy bolts in a row, each followed by a tiny green plus sign.
6. **Done** (strip pale lemon yellow): a big bold check mark inside a square checkbox, with short light rays.

All six cards the same size, the same frame and the same line weight as the reference cards. Hard pixel edges, no anti-aliasing, no gradients. Do not use pink or magenta in any card. Flat magenta (#FF00FF) background, no text anywhere, no border around the picture, no grid lines, no extra shadow.

## Claude's checklist when it arrives
- Every label strip blank; frames match `chip_Cannon` etc. in `bn_assets.png`.
- Cut into `chip_Lullaby`, `chip_Dawn`, `chip_Breaker`, `chip_Keepsake`, `chip_Streak`, `chip_Done` with the same `cell_art` + scale to 96 px wide as the current chip cards.
- Until then the game draws a plain card with a short mark (`CHIP_MARK` in `battlenet.html`).
- Story data: `bn_story.js`, `newChips` in chapters 4 to 6 (colours there match the strips).
