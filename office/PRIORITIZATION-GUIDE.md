# 🎮 Beginner Game Developer Priority Guide: PULSE

As a solo developer working towards an Alpha release, your most precious resource is **time and energy**. 
Here is your roadmap on what to work on first, and why:

---

## 🏛️ The Game Development Priority Pyramid

```
                ▲
               / \
              /   \
             / Art \          ◄-- PRIORITY 5: Final Pixel Art & Music (Polish)
            / & SFX \
           /─────────\
          / Cyber-PET \       ◄-- PRIORITY 4: Local AI Partner & Daily Habits
         /  & Local AI \
        /───────────────\
       / UI & Ergonomics \    ◄-- PRIORITY 3: Mobile Touch Controls & Readability
      /───────────────────\
     / Story & Progression \  ◄-- PRIORITY 2: Chapters 1-6 Flow & Save System
    /───────────────────────\
   /    CORE GAMEPLAY LOOP   \◄-- PRIORITY 1: 3x6 Tensor Grid Combat ("Is it fun?")
  /───────────────────────────\
```

---

### 🥇 Priority 1: Core Gameplay Loop (Combat & Feel)
> **Rule**: If the battle isn't satisfying to play with simple boxes, realistic graphics won't make it fun.
- **What to focus on**:
  - Does moving on the 3x6 grid feel snappy and responsive?
  - Does shooting the Pulse Shot and releasing a Charge Shot feel punchy?
  - Do enemy attacks give fair warning (flashing red panels)?
- **Current status**: ✅ Implemented in Godot!

---

### 🥈 Priority 2: Story & Chapter Progression (Chapters 1 to 6)
> **Rule**: Give players a reason to fight the next battle.
- **What to focus on**:
  - The complete loop: **Chat/Alert -> Dialogue Cutscene -> Port In -> Battle Wave -> Victory Banner -> Token/Card Rewards -> Next Chapter Unlock**.
  - Making sure saving and loading (`SaveManager.gd`) keeps player progress safe when closing the app.
- **Current status**: ✅ Chapters 1–6 dialogue is coded. Needs continuous playtesting from start to finish.

---

### 🥉 Priority 3: Mobile Touch Controls & Ergonomics
> **Rule**: Mobile games live or die by thumb comfort.
- **What to focus on**:
  - Virtual D-Pad buttons: are they big enough for your thumbs without looking?
  - Touch-to-move: tapping a panel to step directly there.
  - Portrait orientation (480x854): comfortable to hold one-handed or two-handed.
- **Current status**: ✅ Built and verified on Galaxy S24+.

---

### 🏅 Priority 4: Cyber-PET & Local AI Partner
> **Rule**: This is what makes PULSE unique compared to any ordinary game.
- **What to focus on**:
  - Your partner (IRIS or custom avatar) feeling alive on the home screen.
  - Ticking off daily to-dos rewarding in-game Tokens and EXP.
  - Chatting with the local offline model on the phone.
- **Current status**: ✅ Offline simulation + Ollama bridge wired.

---

### 🎨 Priority 5: Custom Assets & Pixel Art Replacement (DO NOT RUSH THIS FIRST!)
> **Warning for Beginners**: Many new developers burn out by trying to draw hundreds of sprites before the game works. 
- **The Golden Rule**: Use placeholder/temporary sprites first! The game already works with stand-in graphics.
- **Your workflow with the Samsung Tab S2**:
  - Whenever you have leisure time, relax with your Tab S2 and draw one character at a time (e.g., Boss Mothball, or new chip icons).
  - Export as transparent PNG.
  - Drop it into `c:\Work\pulse\art\inbox_tablet_s2\`.
  - Replace the placeholder in Godot!
