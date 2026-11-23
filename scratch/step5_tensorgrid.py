# -*- coding: utf-8 -*-
"""
Step 5: Wire Intermissions, true multi-character portraits, immediate chapter outros,
and clear Chapter 1: LACUNA CORE (Parts 1-6) progression UI in tensorgrid.html.
"""
import sys

def must_replace(src, old, new, label):
    if old not in src:
        print(f"ERROR: target block '{label}' not found in tensorgrid.html!")
        sys.exit(1)
    return src.replace(old, new, 1)

def main():
    with open('tensorgrid.html', 'r', encoding='utf-8') as f:
        s = f.read()

    # 1. CSS for #talkTag, #talkScrap, .lac, .op, and #storyMenuCard
    old_css = '''  #talk.sys #talkName { color: var(--c-cyan); }
  #talk.sys #talkText { font-family: ui-monospace, Consolas, "Courier New", monospace; color: color-mix(in srgb, var(--c-cyan) 30%, var(--c-text)); }
  #talkBtns { grid-column: 1 / span 2; display: flex; gap: 8px; justify-content: flex-end; }
  #talkBtns .btn { min-width: 88px; }'''

    new_css = '''  #talk.sys #talkName { color: var(--c-cyan); }
  #talk.sys #talkText { font-family: ui-monospace, Consolas, "Courier New", monospace; color: color-mix(in srgb, var(--c-cyan) 30%, var(--c-text)); }
  #talk.lac #talkBox { border-color: #b18cff; box-shadow: 0 0 24px rgba(177, 140, 255, .28); }
  #talk.lac #talkFace { border-color: #b18cff; }
  #talk.lac #talkName { color: #d2b8ff; }
  #talk.op #talkFace { border-color: var(--c-gold); }
  #talk.op #talkName { color: var(--c-gold); }
  #talkTag { grid-column: 1 / span 2; font-family: ui-monospace, Consolas, "Courier New", monospace; font-size: 12px;
             letter-spacing: 1.5px; color: var(--c-gold); font-weight: bold; }
  #talkScrap { grid-column: 1 / span 2; padding: 6px 8px; border: 1px dashed var(--c-gold); border-radius: 8px;
               background: color-mix(in srgb, var(--c-gold) 10%, var(--c-panel2)); font-size: 13px; line-height: 1.35; }
  #talkScrap b { display: block; font-family: ui-monospace, Consolas, "Courier New", monospace; font-size: 11px;
                 letter-spacing: 1px; color: var(--c-gold); margin-bottom: 2px; }
  #talkScrap i { font-style: italic; color: var(--c-text); }
  #talkTag[hidden], #talkScrap[hidden] { display: none; }
  #talkBtns { grid-column: 1 / span 2; display: flex; gap: 8px; justify-content: flex-end; }
  #talkBtns .btn { min-width: 88px; }
  #storyMenuCard { display: flex; flex-direction: column; gap: 6px; padding: 10px; border-radius: 10px;
                   background: var(--c-panel2); border: 1px solid var(--c-line); }
  #storyMenuHead { display: flex; justify-content: space-between; align-items: center; gap: 6px; font-size: 12px;
                   letter-spacing: 1.5px; color: var(--c-gold); font-family: ui-monospace, Consolas, "Courier New", monospace; font-weight: bold; }
  #storyInfo { text-align: left; margin-top: 0; }
  #storyInfo .met { color: var(--c-ok); }'''
    s = must_replace(s, old_css, new_css, 'talk & storyMenuCard CSS')

    # 2. HTML in #menu (put #storyMenuCard cleanly around #btnStory and #storyInfo above #btnContinue)
    old_menu_html = '''    <div id="waiting" hidden></div>
    <button id="btnContinue" class="btnBig btnGold">Port In</button>
    <div class="caption" id="menuInfo" aria-live="polite"></div>
    <!-- 0.9.13 the daily encounter: one fight a day, the same all day, a sure reward; hard mode for more -->
    <div id="dailyBox" hidden>
      <button id="btnDaily" class="btn btn2" type="button">Daily encounter</button>
      <button id="btnDailyHard" class="btn" type="button">Hard mode</button>
      <div class="caption" id="dailyInfo" aria-live="polite"></div>
    </div>
    <button id="btnStory" class="btn btn2" hidden>Story</button>
    <div class="caption" id="storyInfo" hidden></div>'''

    new_menu_html = '''    <div id="waiting" hidden></div>
    <div id="storyMenuCard" hidden>
      <div id="storyMenuHead"><span>STORY · CHAPTER 1: LACUNA CORE</span><span id="storyPartBadge"></span></div>
      <button id="btnStory" class="btn btn2" hidden>Story</button>
      <div class="caption" id="storyInfo" hidden></div>
    </div>
    <button id="btnContinue" class="btnBig btnGold">Port In</button>
    <div class="caption" id="menuInfo" aria-live="polite"></div>
    <!-- 0.9.13 the daily encounter: one fight a day, the same all day, a sure reward; hard mode for more -->
    <div id="dailyBox" hidden>
      <button id="btnDaily" class="btn btn2" type="button">Daily encounter</button>
      <button id="btnDailyHard" class="btn" type="button">Hard mode</button>
      <div class="caption" id="dailyInfo" aria-live="polite"></div>
    </div>'''
    s = must_replace(s, old_menu_html, new_menu_html, 'menu HTML')

    # 3. HTML in #talkBox
    old_talk_html = '''<div id="talk" hidden role="dialog" aria-label="Story">
  <div id="talkBox">
    <canvas id="talkFace" width="144" height="144" aria-hidden="true"></canvas>'''

    new_talk_html = '''<div id="talk" hidden role="dialog" aria-label="Story">
  <div id="talkBox">
    <div id="talkTag" hidden></div>
    <div id="talkScrap" hidden></div>
    <canvas id="talkFace" width="144" height="144" aria-hidden="true"></canvas>'''
    s = must_replace(s, old_talk_html, new_talk_html, 'talkBox HTML')

    # 4. showReport tip & winWave encounter scrap intermission
    old_report_tip = "  tip.textContent = 'IRIS will react to this when you are back in Talk.';"
    new_report_tip = "  tip.textContent = 'View full story logs anytime on Main > Case File.';"
    s = must_replace(s, old_report_tip, new_report_tip, 'showReport tip')

    old_enc_scrap = "      if (d && d.scrap) showScrap(d.scrap);"
    new_enc_scrap = "      if (d && d.scrap) { showScrap(d.scrap); setTimeout(() => { if (screen === 'battle' && !talk.lines) playScrapIntermission(d.scrap); }, 850); }"
    s = must_replace(s, old_enc_scrap, new_enc_scrap, 'encounter scrap intermission')

    # 5. refreshMenu story card & free play label
    old_refresh = '''  $('menuInfo').textContent = save.boss
    ? 'Campaign complete. Replay any net, or start a new game.'
    : allAreasClear() ? 'Every area is clear. The core is open: the boss waits.'
    : (cleared === 0 ? 'Start with the task sector.' : cleared + ' of ' + total + ' nets cleared. Pick an area.');
  if (STORY) {                             // the Story button: the current chapter and its teaser
    const cur = currentChapter(), next = STORY.chapters.find(ch => !chapterDone(ch));
    $('btnStory').hidden = $('storyInfo').hidden = false;
    $('btnStory').textContent = cur ? 'Story: ' + opText(cur.title)
      : next ? 'Story' : 'Story (all ' + STORY.chapters.length + ' chapters done)';
    $('storyInfo').textContent = cur ? opText(cur.teaser)
      : next ? 'Next: ' + next.title + '. ' + ((next.unlock && next.unlock.all) || []).filter(c => !condMet(c)).map(condText).join('. ') + '.'
      : 'Story complete. Free play goes on: the Undernet stays open, and LACUNA looks in now and then.';
  }'''

    new_refresh = '''  $('menuInfo').textContent = save.boss
    ? 'Free play sectors complete. Replay nets for Tokens & Battle Prompts.'
    : allAreasClear() ? 'Free play: every sector clear. The grid Core is open.'
    : 'Free play (' + cleared + ' of ' + total + ' nets): earn EXP, Tokens & Prompts for the Story.';
  if (STORY) {                             // the Story card: always visible above free play
    const cur = currentChapter(), next = STORY.chapters.find(ch => !chapterDone(ch));
    const active = cur || next;
    const lbl = active && STORY.chapterLabel ? STORY.chapterLabel(active.id) : null;
    $('storyMenuCard').hidden = $('btnStory').hidden = $('storyInfo').hidden = false;
    $('storyPartBadge').textContent = cur ? (lbl && lbl.part ? 'PART ' + lbl.part + ' OF ' + lbl.of : 'OPEN')
      : next ? (lbl && lbl.part ? 'PART ' + lbl.part + ' LOCKED' : 'LOCKED') : 'COMPLETE';
    $('btnStory').classList.toggle('btnGold', !!cur);
    if (cur) {
      const won = cur.fights.filter(f => storyState().won.includes(f.id)).length;
      $('btnStory').textContent = 'Play ' + (lbl ? lbl.shortText : cur.title);
      $('storyInfo').textContent = opText(cur.teaser) + ' (' + won + ' of ' + cur.fights.length + ' fights won)';
    } else if (next) {
      $('btnStory').textContent = 'View Chapters (' + (lbl ? lbl.shortText : next.title) + ')';
      const conds = (next.unlock && next.unlock.all) || [];
      $('storyInfo').innerHTML = '<div><b>To unlock ' + (lbl ? lbl.shortText : next.title) + ':</b></div>' +
        conds.map(c => '<div class="' + (condMet(c) ? 'met' : '') + '">' + (condMet(c) ? '✓ ' : '· ') + condText(c) + '</div>').join('');
    } else {
      $('btnStory').textContent = 'Story Complete (Replay Chapters)';
      $('storyInfo').textContent = 'Chapter 1: LACUNA CORE complete. Rogue encounters stay active in the Undernet.';
    }
  }'''
    s = must_replace(s, old_refresh, new_refresh, 'refreshMenu')

    # 6. condText using part labels
    old_cond_text = '''function condText(c) {                     // plain words plus progress: "Tick 3 to-dos: 1 of 3"
  if (c.chapter != null) return 'Finish chapter ' + c.chapter + (condMet(c) ? ': done' : ': not yet');
  if (c.restAfter != null) return 'Rest: a new day after chapter ' + c.restAfter + (condMet(c) ? ': done' : ': not yet');
  if (c.arrived != null) return 'Chapter ' + c.arrived + ' has begun' + (condMet(c) ? ': yes' : ': not yet');
  const v = storyStat(c.stat);
  if (c.stat === 'level') return 'Reach level ' + c.min + ': level ' + v + ' now';
  return (STAT_WORDS[c.stat] || c.stat + ' {n}').replace('{n}', c.min) + ': ' + Math.min(v, c.min) + ' of ' + c.min;
}'''

    new_cond_text = '''function condText(c) {                     // plain words plus progress: "Tick 3 to-dos: 1 of 3"
  const partStr = id => { const l = STORY && STORY.chapterLabel ? STORY.chapterLabel(id) : null; return l && l.part ? 'Part ' + l.part : 'Chapter ' + id; };
  if (c.chapter != null) return 'Finish ' + partStr(c.chapter) + (condMet(c) ? ': done' : ': not yet');
  if (c.restAfter != null) return 'Rest: a new day after ' + partStr(c.restAfter) + (condMet(c) ? ': done' : ': not yet');
  if (c.arrived != null) return partStr(c.arrived) + ' has begun' + (condMet(c) ? ': yes' : ': not yet');
  const v = storyStat(c.stat);
  if (c.stat === 'level') return 'Reach level ' + c.min + ': level ' + v + ' now';
  return (STAT_WORDS[c.stat] || c.stat + ' {n}').replace('{n}', c.min) + ': ' + Math.min(v, c.min) + ' of ' + c.min;
}'''
    s = must_replace(s, old_cond_text, new_cond_text, 'condText')

    # 7. playScene, playIntermission, playScrapIntermission, showLine with multi-character portraits
    old_talk_block = '''// ---- the dialogue box: one line at a time; tap anywhere or Next, Skip ends the scene ----
const talk = { lines: null, i: 0, done: null };
const talkPg = DLG4.pager($('talkText'));           // 0.9.4: the fixed 4-line box (nav.js)
function playScene(ch, id) {               // resolves when the scene is finished or skipped
  const lines = id && ch.scenes && ch.scenes[id];
  if (!lines || !lines.length) return Promise.resolve();
  if (gameOnline) gameCall({ op: 'story', log_seen: id }, false);   // 0.9.7 the Story log lists it (text only, no rewards)
  return new Promise(res => {
    talk.lines = lines; talk.i = 0; talk.done = res;
    $('talk').hidden = false;
    if (screen !== 'battle' && window.PMUSIC) PMUSIC.play('story', { fade: 1.5 });   // 0.9.9 soft music under a scene
    showLine();
  });
}
function showLine() {
  const l = talk.lines[talk.i];
  if (l && l.action && screen === 'battle' && typeof S !== 'undefined' && S) {
    if (l.action === 'spawn_lacuna') {
      if (!S.enemies.some(e => e.type === 'lacuna')) {
        S.enemies = [{
          type: 'lacuna', name: 'L.', col: 4, row: 1, hp: 1, maxHp: 1,
          boss: true, silent: true, color: '#b18cff'
        }];
        sparks(footX(4), footY(1) - 40, '#b18cff', 14);
      }
    } else if (l.action === 'agent_walk') {
      if (S.px < 2) {
        S.px = Math.min(2, S.px + 1);
        sparks(footX(S.px), footY(S.py) - 20, '#5fd0ff', 6);
      }
    } else if (l.action === 'paper_fall') {
      sparks(footX(4), footY(1) - 50, '#b18cff', 24);
      S.enemies = [];
      paperFlutter(38);
      if (window.PSOUND) PSOUND.sfx('drag', 0.15);
    }
  }
  const who = (STORY.cast && STORY.cast[l.who]) || { name: l.who || '' };
  $('talkName').textContent = opText(who.name).toUpperCase();
  const face = STORY_FACE[l.face] || 'neutral0';
  const g = $('talkFace').getContext('2d');
  g.fillStyle = '#0d3340'; g.fillRect(0, 0, 144, 144);
  $('talk').classList.toggle('sys', l.who === 'pet');
  if (l.who === 'pet') drawSysPanel(g, 144);          // the device itself: a plain system panel, not her face
  else if (!drawAgentFace(g, face, 0, 0, 144)) drawFaceBox(g, face, 0, 0, 144);   // 0.9.6 the Agent's face (the chapters' "iris" is the Agent)
  if (screen === 'battle') setFace(face, 99);         // and the HUD face matches
  talkPg.show(opText(l.text), { voice: window.PSOUND ? PSOUND.voiceFor(l.who) : undefined });   // 4 lines a page; 0.9.5 chirps
  $('talkNext').textContent = talk.i === talk.lines.length - 1 ? 'Done' : 'Next';
}
// The PET's own voice: a dark panel with "PET" in plain letters (no picture)
function drawSysPanel(g, size) {
  g.fillStyle = '#05081a'; g.fillRect(0, 0, size, size);
  g.strokeStyle = '#7df9ff55'; g.lineWidth = 2;
  for (let y = 12; y < size; y += 12) { g.beginPath(); g.moveTo(8, y); g.lineTo(size - 8, y); g.stroke(); }
  g.fillStyle = '#7df9ff'; g.font = 'bold ' + Math.round(size * 0.3) + 'px Courier New, monospace';
  g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillText('PET', size / 2, size * 0.45);
  g.font = Math.round(size * 0.11) + 'px Courier New, monospace';
  g.fillText('SYSTEM', size / 2, size * 0.72);
}
function talkNext() {
  if (!talk.lines) return;
  if (talkPg.tap()) return;                           // first tap shows the whole page, then the next page
  if (++talk.i < talk.lines.length) showLine(); else talkEnd();
}
function talkEnd() {
  talkPg.stop();
  $('talk').hidden = true;
  if (window.PMUSIC && PMUSIC.id === 'story') PMUSIC.stop(1.2);
  const done = talk.done;
  talk.lines = null; talk.done = null;
  hud.until = 0;                                      // HUD face back to normal
  if (done) done();
}'''

    new_talk_block = '''// ---- the dialogue box: one line at a time; tap anywhere or Next, Skip ends the scene ----
const talk = { lines: null, i: 0, done: null };
const talkPg = DLG4.pager($('talkText'));           // 0.9.4: the fixed 4-line box (nav.js)
function playIntermission(lines, opts) {             // resolves when the scene/intermission is finished or skipped
  if (!lines || !lines.length) return Promise.resolve();
  opts = opts || {};
  if (gameOnline && opts.logId) gameCall({ op: 'story', log_seen: opts.logId }, false);
  const tagEl = $('talkTag'), scEl = $('talkScrap');
  tagEl.textContent = opts.tag || '';
  tagEl.hidden = !opts.tag;
  if (opts.scrap && opts.scrap.text) {
    scEl.innerHTML = '';
    const b = document.createElement('b'); b.textContent = 'FRACTURED REMINDER (' + String(opts.scrap.id || '').toUpperCase() + ')';
    const q = document.createElement('i'); q.textContent = '\u201c' + opts.scrap.text + '\u201d';
    scEl.append(b, q);
    scEl.hidden = false;
  } else {
    scEl.hidden = true; scEl.textContent = '';
  }
  return new Promise(res => {
    talk.lines = lines; talk.i = 0; talk.done = res;
    $('talk').hidden = false;
    if (screen !== 'battle' && window.PMUSIC) PMUSIC.play('story', { fade: 1.5 });   // 0.9.9 soft music under a scene
    showLine();
  });
}
function playScene(ch, id, opts) {               // resolves when the scene is finished or skipped
  const lines = id && ch.scenes && ch.scenes[id];
  if (!lines || !lines.length) return Promise.resolve();
  const lbl = STORY && STORY.chapterLabel ? STORY.chapterLabel(ch.id) : null;
  const defTag = lbl && lbl.text ? lbl.text.toUpperCase() : ('CHAPTER ' + ch.id);
  return playIntermission(lines, { tag: defTag, logId: id, ...(opts || {}) });
}
function playScrapIntermission(scrapId) {
  if (!STORY || !STORY.live || !scrapId) return Promise.resolve();
  const sc = STORY.live.scrap(scrapId), lines = STORY.live.scrapIntermission(scrapId);
  if (!sc || !lines || !lines.length) return Promise.resolve();
  try { sessionStorage.setItem('pet_scrap_seen', scrapId); } catch (e) {}
  return playIntermission(lines, { tag: 'INTERMISSION · FRACTURED REMINDER', scrap: sc, logId: 'scrap_' + scrapId });
}
function paintSpeakerFace(g, whoId, face, mouthOpen) {
  g.fillStyle = '#0d3340'; g.fillRect(0, 0, 144, 144);
  if (whoId === 'pet') { drawSysPanel(g, 144); return; }
  if (whoId === 'lacuna' || whoId === 'rival') { drawLacunaPanel(g, 144, whoId === 'rival' ? 'LACUNA' : '???'); return; }
  if (whoId === 'operator') { drawOpPanel(g, 144, opNow()); return; }
  if (whoId === 'iris') { drawFaceBox(g, face, 0, 0, 144, mouthOpen); return; }
  if (!window.ALOOK || !ALOOK.ready || !ALOOK.drawPortrait(g, 0, 0, 144, { blink: face === 'blink', mouth: mouthOpen ? 1 : 0 })) {
    drawFaceBox(g, face, 0, 0, 144, mouthOpen);
  }
}
function showLine() {
  const l = talk.lines[talk.i];
  if (l && l.action && screen === 'battle' && typeof S !== 'undefined' && S) {
    if (l.action === 'spawn_lacuna') {
      if (!S.enemies.some(e => e.type === 'lacuna')) {
        S.enemies = [{
          type: 'lacuna', name: 'L.', col: 4, row: 1, hp: 1, maxHp: 1,
          boss: true, silent: true, color: '#b18cff'
        }];
        sparks(footX(4), footY(1) - 40, '#b18cff', 14);
      }
    } else if (l.action === 'agent_walk') {
      if (S.px < 2) {
        S.px = Math.min(2, S.px + 1);
        sparks(footX(S.px), footY(S.py) - 20, '#5fd0ff', 6);
      }
    } else if (l.action === 'paper_fall') {
      sparks(footX(4), footY(1) - 50, '#b18cff', 24);
      S.enemies = [];
      paperFlutter(38);
      if (window.PSOUND) PSOUND.sfx('drag', 0.15);
    }
  }
  const whoId = l.who || 'agent';
  const who = (STORY.cast && STORY.cast[whoId]) || { name: whoId };
  $('talkName').textContent = opText(who.name).toUpperCase();
  const face = STORY_FACE[l.face] || 'neutral0';
  const g = $('talkFace').getContext('2d');
  $('talk').classList.toggle('sys', whoId === 'pet');
  $('talk').classList.toggle('lac', whoId === 'lacuna' || whoId === 'rival');
  $('talk').classList.toggle('op', whoId === 'operator');
  paintSpeakerFace(g, whoId, face, false);
  if (screen === 'battle' && whoId === 'agent') setFace(face, 99);
  const canMouth = whoId === 'iris' || whoId === 'agent';
  let tick = 0;
  talkPg.show(opText(l.text), {
    voice: window.PSOUND ? PSOUND.voiceFor(whoId) : undefined,
    onTick: typing => { if (canMouth) paintSpeakerFace(g, whoId, face, typing && (++tick % 4 < 2)); }
  });
  $('talkNext').textContent = talk.i === talk.lines.length - 1 ? 'Done' : 'Next';
}
// The PET's own voice: a dark panel with "PET" in plain letters (no picture)
function drawSysPanel(g, size) {
  g.fillStyle = '#05081a'; g.fillRect(0, 0, size, size);
  g.strokeStyle = '#7df9ff55'; g.lineWidth = 2;
  for (let y = 12; y < size; y += 12) { g.beginPath(); g.moveTo(8, y); g.lineTo(size - 8, y); g.stroke(); }
  g.fillStyle = '#7df9ff'; g.font = 'bold ' + Math.round(size * 0.3) + 'px Courier New, monospace';
  g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillText('PET', size / 2, size * 0.45);
  g.font = Math.round(size * 0.11) + 'px Courier New, monospace';
  g.fillText('SYSTEM', size / 2, size * 0.72);
}
// LACUNA / ??? panel: dark violet glitch emblem
function drawLacunaPanel(g, size, label) {
  g.fillStyle = '#110820'; g.fillRect(0, 0, size, size);
  g.strokeStyle = 'rgba(177, 140, 255, 0.32)'; g.lineWidth = 2;
  for (let y = 10; y < size; y += 14) { g.beginPath(); g.moveTo(6, y); g.lineTo(size - 6, y); g.stroke(); }
  g.strokeStyle = '#b18cff'; g.strokeRect(8, 8, size - 16, size - 16);
  g.fillStyle = '#d2b8ff'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = 'bold ' + Math.round(size * (label === '???' ? 0.28 : 0.17)) + 'px Courier New, monospace';
  g.fillText(label || '???', size / 2, size * 0.46);
  g.fillStyle = 'rgba(210, 184, 255, 0.72)';
  g.font = Math.round(size * 0.095) + 'px Courier New, monospace';
  g.fillText('UNDERNET', size / 2, size * 0.72);
}
// Operator badge panel
function drawOpPanel(g, size, name) {
  g.fillStyle = '#081a24'; g.fillRect(0, 0, size, size);
  g.strokeStyle = '#ffd23f'; g.lineWidth = 2; g.strokeRect(8, 8, size - 16, size - 16);
  g.fillStyle = '#ffd23f'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = 'bold ' + Math.round(size * 0.12) + 'px Courier New, monospace';
  g.fillText('OPERATOR', size / 2, size * 0.36);
  g.fillStyle = '#e8f7ff';
  const show = String(name || 'Operator').slice(0, 12);
  g.font = 'bold ' + Math.round(size * 0.14) + 'px Courier New, monospace';
  g.fillText(show, size / 2, size * 0.62);
}
function talkNext() {
  if (!talk.lines) return;
  if (talkPg.tap()) return;                           // first tap shows the whole page, then the next page
  if (++talk.i < talk.lines.length) showLine(); else talkEnd();
}
function talkEnd() {
  talkPg.stop();
  $('talk').hidden = true;
  $('talk').classList.remove('sys', 'lac', 'op');
  $('talkTag').hidden = true; $('talkTag').textContent = '';
  $('talkScrap').hidden = true; $('talkScrap').textContent = '';
  if (window.PMUSIC && PMUSIC.id === 'story') PMUSIC.stop(1.2);
  const done = talk.done;
  talk.lines = null; talk.done = null;
  hud.until = 0;                                      // HUD face back to normal
  if (done) done();
}'''
    s = must_replace(s, old_talk_block, new_talk_block, 'talk block')

    # 8. Update drawFaceBox to accept mouthOpen
    old_dfb = '''function drawFaceBox(g, f, x, y, size) {
  return IRISPX.draw(g, x, y, size, { blink: f === 'blink' });
}'''
    new_dfb = '''function drawFaceBox(g, f, x, y, size, mouthOpen) {
  return IRISPX.draw(g, x, y, size, { blink: f === 'blink', mouth: mouthOpen ? 1 : 0 });
}'''
    s = must_replace(s, old_dfb, new_dfb, 'drawFaceBox')

    # 9. Update renderStory note for Chapter 1: LACUNA CORE
    old_rstory_note = '''  $('storyNote').textContent = (note ? note + ' ' : '') + (gameOnline
    ? (storyState().moments !== false
       ? 'Chapters now arrive by themselves on Main and Talk as you tick real to-dos, level up and clear viruses. ' +
         'This list is the record: replay any chapter, or play an open one by hand.'
       : 'Story moments are off (Talk menu), so chapters do not arrive by themselves. Play an open chapter from here.')
    : 'The PC is not answering. You can play, but no story progress or rewards are saved until it is back.');'''

    new_rstory_note = '''  $('storyNote').textContent = (note ? note + ' ' : '') + (gameOnline
    ? (storyState().moments !== false
       ? 'Chapter 1: LACUNA CORE unfolds in 6 parts as you level up, tick to-dos, and clear viruses. ' +
         'Play an open part below or replay completed scenes.'
       : 'Story moments are off (Talk menu), so parts do not arrive automatically. Play an open part from here.')
    : 'Storage is not answering. You can play, but no story progress or rewards are saved until it reconnects.');'''
    s = must_replace(s, old_rstory_note, new_rstory_note, 'renderStory note')

    # 10. storyFightWon: pass scrap card directly into f.win Intermission instead of separate #scrapNote
    old_sfw = '''  let msg = 'ENEMY DELETED!';
  if (!gameOnline) msg = 'NOT SAVED: PC OFFLINE';
  else if (!run.replay) {                  // first win of this fight: the bridge pays once and gives its chip
    const d = await gameCall({ op: 'story', won: f.id });
    if (!d) msg = 'NOT SAVED: PC OFFLINE';
    else if (d.awarded) { if (d.chip) msg = 'GOT BATTLE PROMPT: ' + d.chip.toUpperCase(); log(rewardText(d)); }
    if (d && d.scrap) showScrap(d.scrap);
  }
  S.banner = { text: msg, t: 99, color: '#ffd23f' };
  await playScene(run.ch, f.win);'''

    new_sfw = '''  let msg = 'ENEMY DELETED!', dropScrap = null;
  if (!gameOnline) msg = 'NOT SAVED: PC OFFLINE';
  else if (!run.replay) {                  // first win of this fight: the bridge pays once and gives its chip
    const d = await gameCall({ op: 'story', won: f.id });
    if (!d) msg = 'NOT SAVED: PC OFFLINE';
    else if (d.awarded) { if (d.chip) msg = 'GOT BATTLE PROMPT: ' + d.chip.toUpperCase(); log(rewardText(d)); }
    if (d && d.scrap) {
      dropScrap = STORY && STORY.live ? STORY.live.scrap(d.scrap) : null;
      try { sessionStorage.setItem('pet_scrap_seen', d.scrap); } catch (e) {}
    }
  }
  S.banner = { text: msg, t: 99, color: '#ffd23f' };
  const lbl = STORY && STORY.chapterLabel ? STORY.chapterLabel(run.ch.id) : null;
  await playScene(run.ch, f.win, { tag: (lbl ? lbl.text : 'CHAPTER ' + run.ch.id).toUpperCase() + ' · VICTORY', scrap: dropScrap });'''
    s = must_replace(s, old_sfw, new_sfw, 'storyFightWon')

    # 11. finishChapter: play outro immediately and show exact next unlock step
    old_fc = '''  // With "Story moments" on (Talk menu), the closing scene is not played here: she tells it back on Home or Talk.
  const deferOutro = !run.replay && gameOnline && !!ch.outro && storyState().moments !== false;
  let outroLater = false;
  if (!gameOnline) note = 'The PC is not answering, so this chapter is not saved. Play it again when the PC is on.';
  else if (!run.replay) {                  // the completion chips, once only
    const d = await gameCall({ op: 'story', done: ch.id, ...(deferOutro ? { defer_outro: true } : {}) });
    if (!d) note = 'The PC did not answer, so this chapter is not saved yet. Play it again to finish it.';
    else {
      if (d.awarded && d.chips && d.chips.length) note = 'Chapter saved. Got battle prompt: ' + d.chips.join(', ') + '.';
      else if (d.awarded) note = 'Chapter saved.';
      if (d.awarded && d.ending) note += ' That was the last chapter. Free play goes on.';
      outroLater = deferOutro && !!d.awarded;
      if (outroLater) note += ' ' + heroName + ' has a few words for you back on Main or Talk.';
    }
  }
  const msg = 'CHAPTER ' + ch.id + ' CLEAR!';
  if (screen === 'battle') S.banner = { text: msg, t: 99, color: '#ffd23f' };
  if (ch.outro && !outroLater) await playScene(ch, ch.outro);'''

    new_fc = '''  const deferOutro = false;                  // play chapter outro right at the climax so momentum never drops
  if (!gameOnline) note = 'Storage is not answering, so progress is not saved yet.';
  else if (!run.replay) {                  // the completion chips, once only
    const d = await gameCall({ op: 'story', done: ch.id });
    if (!d) note = 'Storage did not answer, so this part is not saved yet.';
    else {
      if (d.awarded && d.chips && d.chips.length) note = 'Part saved. Got Battle Prompt: ' + d.chips.join(', ') + '.';
      else if (d.awarded) note = 'Part saved.';
      if (d.awarded && d.ending) note += ' Chapter 1: LACUNA CORE complete! Rogue encounters unlocked in Undernet.';
    }
  }
  const lbl = STORY && STORY.chapterLabel ? STORY.chapterLabel(ch.id) : null;
  const msg = (lbl && lbl.part ? 'CHAPTER 1 · PART ' + lbl.part + ' CLEAR!' : 'CHAPTER ' + ch.id + ' CLEAR!');
  if (screen === 'battle') S.banner = { text: msg, t: 99, color: '#ffd23f' };
  if (ch.outro) await playScene(ch, ch.outro, { tag: (lbl ? lbl.text : 'CHAPTER ' + ch.id).toUpperCase() + ' · CLOSING', scrap: null });
  if (storyRun !== run) return;
  if (!run.replay && STORY) {
    const nextCh = STORY.chapters.find(c => c.id !== ch.id && !chapterDone(c));
    if (nextCh) {
      const nl = STORY.chapterLabel ? STORY.chapterLabel(nextCh.id) : { shortText: nextCh.title };
      const miss = ((nextCh.unlock && nextCh.unlock.all) || []).filter(c => !condMet(c)).map(condText);
      note += miss.length ? ' Next (' + nl.shortText + '): ' + miss.join(' · ') + '.' : ' ' + nl.shortText + ' is open now!';
    }
  }'''
    s = must_replace(s, old_fc, new_fc, 'finishChapter')

    # 12. endTutorial: trigger post-tutorial Intermission (Boot Count 2 + Scrap s01)
    old_end_tut = '''  if (tutFromIntro) {                      // 0.9.4: the intro's tutorial is over: chapter 1 is done (rewards once)
    tutFromIntro = false;
    if (gameOnline) await gameCall({ op: 'story', intro_done: true });
    location.href = 'index.html'; return;
  }'''

    new_end_tut = '''  if (tutFromIntro) {                      // 0.9.4: tutorial ends -> award Part 1, then play Boot Count 2 Intermission
    tutFromIntro = false;
    $('tutBox').hidden = true; $('tutSkip').hidden = true;
    if (gameOnline) await gameCall({ op: 'story', intro_done: true });
    if (STORY && Array.isArray(STORY.introIntermission) && STORY.introIntermission.length) {
      const lbl1 = STORY.chapterLabel ? STORY.chapterLabel(1) : null;
      const sc1 = STORY.live && STORY.live.scrap ? STORY.live.scrap('s01') : null;
      await playIntermission(STORY.introIntermission, {
        tag: (lbl1 ? lbl1.text : 'CHAPTER 1 · PART 1 OF 6').toUpperCase() + ' COMPLETE',
        scrap: sc1,
        logId: 'intro_intermission'
      });
    }
    location.href = 'index.html'; return;
  }'''
    s = must_replace(s, old_end_tut, new_end_tut, 'endTutorial')

    s_lf = s.replace('\r\n', '\n')
    with open('tensorgrid.html', 'wb') as f:
        f.write(s_lf.encode('utf-8'))
    print("SUCCESS: tensorgrid.html updated cleanly.")

if __name__ == '__main__':
    main()
