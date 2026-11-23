# Main ideas not built yet (2026-11-19, 0.9.7; Home is called Main since 0.9.8)

Written by Claude for the boss. Main (was Home) now has: the task strip (level, EXP, HP, Tokens and one next step), IRIS's Today
panel (one-line summary from real data, + To-do, + Reminder, Log the day; the + Health number action was removed in 0.9.11), Library (the 5 newest notes and See all),
and a More box (closed) with Story log, Case file and Port In with the number of ready fights (0.9.8, see MAIN-SHOP-NOTES.md). The ideas below were left out. Ranked by
effort, smallest first. None of them needs a new save field unless it says so.

## Small (an hour or two each, pages only)
1. **Tick a to-do from the Today panel**: a check box per open to-do (POST /todo done + the game award, as Talk does).
2. **Quick note**: a fifth quick action that saves a short note (POST /note) and opens it in the Library.
3. **Timer quick action**: "+ Timer 10 / 25 min" (POST /remind with kind timer; the reminder alarm already rings).
4. **Day-log streak**: "3 days logged in a row" in IRIS's line (counts GET /log?date= for the last days).
5. **Snooze or done the next reminder from Main** (POST /remind done; snooze = cancel and add again).
6. **IRIS's morning and evening line**: a different summary before noon (plan the day) and after 18:00 (log the day).

## Medium (half a day to a day)
7. **IRIS sorts the Library from Talk**: "sort my notes by tag" in chat opens Library with that sort (a chat rule in pulse.html).
8. **(Dropped 0.9.11: PULSE never asks for or shows health information.)** ~~Health trend~~: a tiny 7-point chart of the last readings per measure (needs all readings, not only the last two: a new GET /health?all=1 route with a unit test).
9. **Week strip**: the next 7 days with reminder dots (reads /remind only).
10. **Daily quest**: one task a day from real data with a small bonus (needs a new award kind in PhoneGame and a test; new optional save field for the day's quest).
11. **Tags and links view in the Library**: a tag list with counts, and "notes with no links" as a filter.

## Large (a day or more, or native work)
12. **Morning digest notification** with IRIS's summary (Android notification at a set time; quiet hours apply).
13. **Android home-screen widget** showing the task strip (native widget, its own layout and tests).
14. **Voice quick add** (speech to text on the phone; needs a permission and a privacy note).
15. **Import from Obsidian** button on Main (the /import route exists; needs a folder pick and a progress view).
