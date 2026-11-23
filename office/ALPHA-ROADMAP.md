# 🗺️ PULSE Alpha Release Roadmap (Target: End of February 2027)

> **Goal**: Ship a playable Alpha build of **PULSE** on Android APK, featuring **Chapters 1 through 6**, Tensor Grid 3x6 tactile combat, and the local AI Cyber-PET partner.

---

## 📊 High-Level Timeline & Milestones

```
[Now: Late Nov] ───► [Dec 15: Milestone 1] ───► [Jan 10: Milestone 2] ───► [Feb 5: Milestone 3] ───► [Feb 20: Milestone 4] ───► [End Feb: ALPHA SHIP!]
  Clean Folders        Combat & Chapter 1-2        Chapters 3-4 Bosses         Chapters 5-6 Finale       Polish & Local AI           Final APK Release
  & Environment         Vertical Slice Test          & Sector Map              & Case File Lore          Performance Freeze          to Friends & S24+
```

---

## 🎯 Milestone Breakdown

### Phase 1: Foundation Lockdown & Chapter 1-2 Playtest
**Window: Nov 24 – Dec 15 (3 Weeks)**
- [x] Clean and organize root workspace (isolate legacy Kotlin to `archive/`).
- [x] Configure Linux Mint on Surface Pro 4 & Tab S2 art drop pipeline.
- [ ] Playtest Chapter 1 ("The Emergence" vs Trojan) on Android phone.
- [ ] Playtest Chapter 2 ("First Infection" vs Boss Mothball) on Android phone.
- [ ] Confirm Touch D-Pad and Panel Tapping feel great on mobile screen.

### Phase 2: Mid-Game Battles & Sector Progression
**Window: Dec 16 – Jan 10 (3.5 Weeks)**
- [ ] Chapter 3 ("The Void Singularity" vs Boss Lacuna encounter at 50% HP).
- [ ] Chapter 4 ("Night Shift" vs Boss Nightjar with cloaking stealth).
- [ ] Test Battle Prompt deck builder (Folder 30 cards) & Shop upgrades.
- [ ] Balance virus HP, damage, and token drop rates.

### Phase 3: Climax, Final Boss & Narrative Closure
**Window: Jan 11 – Feb 5 (3.5 Weeks)**
- [ ] Chapter 5 ("The Undernet Descent" exploring memory leaks).
- [ ] Chapter 6 ("The Deep Core Finale" vs Final Boss Undone - 400 HP).
- [ ] Case File Scraps (all 24 memory lore scraps readable and decryptable).
- [ ] Ending scene & victory wrap-up.

### Phase 4: Local AI Partner & Quality-of-Life Polish
**Window: Feb 6 – Feb 20 (2 Weeks)**
- [ ] Verify local AI model connection (direct Ollama / local GGUF / offline fallback).
- [ ] To-Do & Reminder integration (completing tasks gives PET Zenny/Tokens & EXP).
- [ ] Sound & Music pass (volume sliders, battle BGM loop, retro SFX).
- [ ] 60 FPS battery test on Samsung Galaxy S24+ / target mobile phones.

### Phase 5: Alpha Freeze & Release
**Window: Feb 21 – Feb 28 (1 Week)**
- [ ] Feature Freeze (no new mechanics, bug fixes only).
- [ ] Sign and export final `PULSE-alpha-v1.0.apk`.
- [ ] Distribute to alpha testers / friends.
