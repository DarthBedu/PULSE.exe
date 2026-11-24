# PULSE UI audit (2026-11-25)

How it was done: new tool `godot/tools/ui_audit.tscn` opens 21 screens at 480x854, saves a screenshot of each and measures every button and label. Screenshots and the raw numbers are in `office/ui_audit/` (report.txt + one PNG per screen).

Scale used: the phone (S24+) is about 411 dp wide, so 1 screen unit is about 0.86 dp. Android advises 48 dp touch targets = about 56 units. Body text should be 12 sp or more = about 14 units. I used 52 units and 13 units as the "fail" lines, so the numbers below are the lenient version.

Limits: screens were rendered on their own (not inside the running app), so the 8 style shapes are not applied, and the battle screen was not mid-fight. Some "off screen" items are just scrolled content.

## Score card

| Area | Grade | Short reason |
|---|---|---|
| Battle HUD buttons | B+ | Big thumb buttons at the bottom. Small text inside them. |
| Touch targets everywhere else | D | Most buttons are 30-48 units tall. About 100 controls under 52 (some repeat across screens). |
| Text size | D | All 21 screens have text under 13 units (9-11 is common). |
| Layout and spacing | B | Clean cards, good grid on the shop. A few overlaps and wasted space. |
| Consistency | C | Two theme pickers, three different close buttons, mixed button heights. |
| One-hand reach | C | Agent and Shop sub-tabs are all at the very top. |
| Safe area (notch, gesture bar) | OK | Handled in main_controller. |

## Fix first (high impact)

1. **Raise the text floor.** Small text is the biggest problem. Examples: top bar status 9, mood tag 9, HP/Synapse labels 10, task tag 9, theme drawer descriptions 9, shop item names and prices 11, hub chip cards 10, battle holo tag 10. Rule: nothing under 13, body text 14, button text 14+. This alone clears most of the roughly 300 small-text findings (some repeat across screens).
2. **Make every tappable thing at least 52 tall, 52 wide.** Worst cases:
   - Top bar: SETTINGS gear 34x30, style dial 95x30.
   - Task done check 34x34, to-do checkboxes 32x44 (also overlap the PET dock button when the list scrolls).
   - Shop chip filters 40 tall (UPGRADES is cut off at the right edge, so it needs a scroll hint or two rows).
   - Character creation tabs 71x32, close X 38x38.
   - Battle PAUSE 88x38, hub MANAGE 84x36, talk quick-reply chips 38 tall.
   - Pet action buttons (POKE, TALK, SNACK, SCAN) 44 tall, main screen bottom buttons 38-40 tall.
3. **Cast button text overlap in battle (bug, fixed in code).** The scene's placeholder text "CAST / EXECUTE CHIP" was drawn under the real order card, so the two texts overlapped. Cleared in `battle_hud.gd`. Needs a look on the phone.
4. **Intro text bug (mine, fixed in code).** "BATTLEFIELD" and "TAP TO SKIP" were wrapping one letter per line. Fixed in `arena_25d.gd`. The READY/START fix from earlier is already live in 1.7.

## Fix next (medium)

5. **Reach.** Agent tab: all 5 sub-tabs (Persona, Look, Loadouts, Case File, Settings) are at the top, 7 of 8 buttons in the top quarter. Shop: all 9 buttons at the top. Move sub-tabs next to the bottom dock, or make them a swipe row near the thumb. Pause in battle at top-left is fine (rare use) but make it bigger.
6. **Duplicate theme pickers.** Settings has 8 theme buttons AND the Theme Workbench exists. Keep one (the workbench). In Settings, replace the 8 buttons with one row "Theme: VOID ARCHIVE >" that opens the workbench. This also removes about 200 units of scrolling.
7. **Settings is a small dialog with its own scrollbar inside.** The screen is 854 tall but the dialog uses about 540. Make it a full sheet (full height, one scroll). The update section is far down (y 920-1140), so "Check for updates" is hard to find. Move it up, near the top.
8. **Empty space.** Hub: whole bottom half is empty (only 3 mode buttons). Agent tab (Persona): bottom 70% empty. Talk tab: fine, input is at the bottom (good). Use the space for bigger mode cards and the last battle result.
9. **Modal heights.** Ready-to-port-in, victory, order drawer, encounter alert sit in the middle with 250+ units of dead space above and below. For one-hand use put the main button lower (bottom sheet). Victory: the two buttons (PROCEED / EXIT) are the same weight, make PROCEED primary and EXIT a quiet text button.
10. **Ready modal.** The EDIT button on the folder row touches the card border and the label text starts at the border. Add 10-12 units padding.
11. **Character creation.** The preview shows a cut-off head in my standalone render. This may be only because it was rendered outside the app (cache not loaded), but check it in the app. Controls panel: 5 tabs 32 tall are too small and about 150 units under the Save button are empty.

## Polish (low)

12. Close buttons: three styles (CLOSE ✕ text, ✕ only 44x44, ✖ 38x40). Use one 52x52 style at the same corner.
13. Button heights are mixed (30, 34, 36, 38, 40, 42, 44, 46, 48). Pick three sizes: 56 (primary), 52 (normal), 44 (only inside dense lists, with extra tap area).
14. Emoji in labels (🪙 ⚙ 🎯) render in a different font and make labels wider. Use icons from the sprite set, or keep emoji only in titles.
15. Active tab in the dock looks only slightly different (yellow outline). Add a filled background or a bar so it reads at a glance.
16. Dim/disabled state: grey text on dark (completed to-do) is below readable contrast; keep at least 4.5:1.
17. Battle HUD: HP names "IRIS:" and ":TROJAN" are 11 units; raise to 13. The center holo card is 104 wide; the order name is clipped for long names (clip_text = true). Allow two lines.
18. Standard spacing: use 8 / 12 / 16 only. Screens now mix 4, 6, 10, 14, 20.

## Suggested plan

- Round 1 (about half a day): text floor 13/14, all buttons to 52 minimum, close button style. Biggest visible change.
- Round 2: move Agent/Shop sub-tabs to the thumb zone, theme row in Settings, full-height Settings, bottom-sheet modals.
- Round 3: spacing scale, dock active state, hub and Persona empty space.

## Where the numbers are

`office/ui_audit/report.txt` lists each control by screen. Re-run any time: `godot --rendering-driver opengl3 --path godot res://tools/ui_audit.tscn` (take the PNGs and report from `office/ui_audit/`).
