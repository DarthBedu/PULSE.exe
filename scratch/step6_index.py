# -*- coding: utf-8 -*-
"""
Step 6: Wire always-visible #storyCard, true multi-character portraits,
Portrait Intermissions (fightReaction + storyTick), and Chapter 1 Part 1-6 labels in index.html.
"""
import sys

def must_replace(src, old, new, label):
    if old not in src:
        print(f"ERROR: target block '{label}' not found in index.html!")
        sys.exit(1)
    return src.replace(old, new, 1)

def main():
    with open('index.html', 'r', encoding='utf-8') as f:
        s = f.read()

    # 1. CSS for #storyCard, #scene.lac, #scene.op, #sceneTag, #sceneScrap
    old_scene_css = '''  /* a line in the PET's own system voice: cool colours, typewriter letters (the portrait shows a plain PET panel) */
  #scene.sys #talkName { color: var(--c-cyan); }
  #scene.sys #talkText { font-family: var(--mono); color: color-mix(in srgb, var(--c-cyan) 30%, var(--c-text)); }'''

    new_scene_css = '''  /* a line in the PET's own system voice: cool colours, typewriter letters (the portrait shows a plain PET panel) */
  #scene.sys #talkName { color: var(--c-cyan); }
  #scene.sys #talkText { font-family: var(--mono); color: color-mix(in srgb, var(--c-cyan) 30%, var(--c-text)); }
  #scene.lac #talkBox { border-color: #b18cff; box-shadow: 0 0 24px rgba(177, 140, 255, .28); }
  #scene.lac #talkName { color: #d2b8ff; }
  #scene.op #talkName { color: var(--gold); }
  #sceneTag { font-family: var(--mono); font-size: 12px; letter-spacing: 1.5px; color: var(--gold); font-weight: 700; }
  #sceneScrap { padding: 6px 8px; border: 1px dashed var(--gold); border-radius: 8px;
                background: color-mix(in srgb, var(--c-gold) 10%, var(--c-panel2)); font-size: 13px; line-height: 1.35; }
  #sceneScrap b { display: block; font-family: var(--mono); font-size: 11px; letter-spacing: 1px; color: var(--gold); margin-bottom: 2px; }
  #sceneScrap i { font-style: italic; color: var(--text); }
  #sceneTag[hidden], #sceneScrap[hidden] { display: none; }
  /* ---- always-visible Story progress card on Main ---- */
  #storyCard { background: var(--panel); border: 2px solid var(--line); padding: 10px 12px; display: flex; flex-direction: column; gap: 6px; }
  #storyCard.open { border-color: var(--gold); }
  #storyCard[hidden] { display: none; }
  #scHead { display: flex; align-items: center; justify-content: space-between; gap: 8px; font-family: var(--mono); font-size: 12px; letter-spacing: 1px; color: var(--gold); font-weight: 700; }
  #scBadge { padding: 2px 6px; background: color-mix(in srgb, var(--c-gold) 16%, var(--c-deep)); border: 1px solid var(--gold); border-radius: 4px; flex: none; }
  #scTitle { font-size: 15px; font-weight: 700; color: var(--text); line-height: 1.3; overflow-wrap: anywhere; }
  #scHook { font-size: 13px; color: var(--muted); line-height: 1.35; overflow-wrap: anywhere; }
  #scProg { font-size: 13px; color: var(--text); line-height: 1.4; }
  #scProg .met { color: var(--ok); }
  #scActs { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 2px; }
  #scActs .btn { flex: 1 1 130px; min-height: 44px; font-weight: 700; text-align: center; }'''
    s = must_replace(s, old_scene_css, new_scene_css, 'scene & storyCard CSS')

    # 2. HTML: #storyCard right under #p2Box and above #todayPanel
    old_p2_html = '''  <!-- 0.9.13 Phase 2: welcome back, while you were away, waiting for you (one tap claims it), the day bar, Rest mode -->
  <div id="p2Box" class="hin" style="--i:1" hidden aria-live="polite"></div>
  <!-- a small story moment (fixed text from bn_story.js; tap to put it away) -->
  <div id="storyLine" hidden role="status" title="Tap to put away"><b id="slTag">STORY</b><div id="slText"></div></div>'''

    new_p2_html = '''  <!-- 0.9.13 Phase 2: welcome back, while you were away, waiting for you (one tap claims it), the day bar, Rest mode -->
  <div id="p2Box" class="hin" style="--i:1" hidden aria-live="polite"></div>
  <!-- always-visible Story progress card: shows Chapter 1 part, unlock progress, and Case File -->
  <section id="storyCard" class="hin" style="--i:1" hidden aria-label="Story progress">
    <div id="scHead"><span>STORY · CHAPTER 1: LACUNA CORE</span><span id="scBadge"></span></div>
    <div id="scTitle"></div>
    <div id="scHook"></div>
    <div id="scProg"></div>
    <div id="scActs">
      <button class="btn" id="scPlayBtn" type="button">Chapters</button>
      <button class="btn" id="scCaseBtn" type="button">Case File</button>
    </div>
  </section>
  <!-- a small story moment (fixed text from bn_story.js; tap to put it away) -->
  <div id="storyLine" hidden role="status" title="Tap to put away"><b id="slTag">STORY</b><div id="slText"></div></div>'''
    s = must_replace(s, old_p2_html, new_p2_html, 'storyCard HTML')

    # 3. HTML: #sceneTag and #sceneScrap inside #talkBox
    old_scene_html = '''<div id="scene" hidden>
  <canvas id="scenePort" width="480" height="480"></canvas>
  <div id="talkBox">
    <div id="talkName"></div>
    <div id="talkText"></div>'''

    new_scene_html = '''<div id="scene" hidden>
  <canvas id="scenePort" width="480" height="480"></canvas>
  <div id="talkBox">
    <div id="sceneTag" hidden></div>
    <div id="sceneScrap" hidden></div>
    <div id="talkName"></div>
    <div id="talkText"></div>'''
    s = must_replace(s, old_scene_html, new_scene_html, 'scene HTML')

    # 4. needWords + todayLine + nextThing + LINES/NEXT wording for Chapter 1 Part N
    old_need = '''function needWords(g, c) {               // one missing condition in plain words: "3 more to-dos"
  if (c.chapter != null) return 'finishing chapter ' + c.chapter;
  if (c.fight != null) return 'winning fight ' + c.fight;
  if (c.restAfter != null) return 'a night\\'s rest after chapter ' + c.restAfter;
  if (c.arrived != null) return 'chapter ' + c.arrived + ' beginning';'''

    new_need = '''const partNameOf = id => { const l = STORY && STORY.chapterLabel ? STORY.chapterLabel(id) : null; return l && l.part ? 'Part ' + l.part : 'Chapter ' + id; };
function needWords(g, c) {               // one missing condition in plain words: "3 more to-dos"
  if (c.chapter != null) return 'finishing ' + partNameOf(c.chapter);
  if (c.fight != null) return 'winning fight ' + c.fight;
  if (c.restAfter != null) return 'a night\\'s rest after ' + partNameOf(c.restAfter);
  if (c.arrived != null) return partNameOf(c.arrived) + ' beginning';'''
    s = must_replace(s, old_need, new_need, 'needWords')

    old_lines_story = '''  storyOpen:   "Chapter {ch} is open whenever you are.",
  storyNeed:   "{need} until chapter {ch}.",
  storyAll:    "The story is complete. The Undernet stays open for free play.",'''

    new_lines_story = '''  storyOpen:   "{part} is open whenever you are.",
  storyNeed:   "{need} until {part}.",
  storyAll:    "Chapter 1: LACUNA CORE is complete. The Undernet stays open for free play.",'''
    s = must_replace(s, old_lines_story, new_lines_story, 'LINES story')

    old_next_story = '''  storyTag:   "STORY",
  story:      "Chapter {ch}: {title} is open.",
  storyWon:   " {won} of {fights} fights won.",
  fightTag:   "STORY FIGHT WAITING",
  fight:      "Chapter {ch}: {title}. The fight in the {area} is waiting for you.",'''

    new_next_story = '''  storyTag:   "STORY",
  story:      "{part} is open.",
  storyWon:   " {won} of {fights} fights won.",
  fightTag:   "STORY FIGHT WAITING",
  fight:      "{part}. The fight in the {area} is waiting for you.",'''
    s = must_replace(s, old_next_story, new_next_story, 'NEXT story')

    old_today_s = '''  const s = storyStatus(d.game);
  if (s) parts.push(LIVE && LIVE.pendingFight(d.game) ? LINES.storyFight
                    : s.kind === 'all' ? LINES.storyAll : s.kind === 'open' ? fill(LINES.storyOpen, { ch: s.ch.id })
                    : fill(LINES.storyNeed, { need: s.need, ch: s.ch.id }));'''

    new_today_s = '''  const s = storyStatus(d.game);
  if (s) {
    const pLbl = s.ch && STORY && STORY.chapterLabel ? STORY.chapterLabel(s.ch.id).shortText : (s.ch ? 'Part ' + s.ch.id : '');
    parts.push(LIVE && LIVE.pendingFight(d.game) ? LINES.storyFight
               : s.kind === 'all' ? LINES.storyAll : s.kind === 'open' ? fill(LINES.storyOpen, { part: pLbl })
               : fill(LINES.storyNeed, { need: s.need, part: pLbl }));
  }'''
    s = must_replace(s, old_today_s, new_today_s, 'todayLine story')

    old_next_pf = '''  if (pf && !vs.some(e => e.kind !== 'wild'))
    return { tag: NEXT.fightTag, color: 'var(--gold)', btn: 'Port In', href: 'tensorgrid.html?story=1',
             text: fill(NEXT.fight, { ch: pf.ch.id, title: pf.ch.title, area: LIVE.areaName(pf.fight.area) }) };'''

    new_next_pf = '''  if (pf && !vs.some(e => e.kind !== 'wild')) {
    const pLbl = STORY && STORY.chapterLabel ? STORY.chapterLabel(pf.ch.id).shortText : ('Part ' + pf.ch.id + ': ' + pf.ch.title);
    return { tag: NEXT.fightTag, color: 'var(--gold)', btn: 'Port In', href: 'tensorgrid.html?story=1',
             text: fill(NEXT.fight, { part: pLbl, area: LIVE.areaName(pf.fight.area) }) };
  }'''
    s = must_replace(s, old_next_pf, new_next_pf, 'nextThing pf')

    old_next_open = '''  if (s && s.kind === 'open') {
    const won = s.ch.fights.filter(f => ((d.game.story || {}).won || []).includes(f.id)).length;
    return { tag: NEXT.storyTag, color: 'var(--gold)', btn: 'Play', href: 'tensorgrid.html?story=1',
             text: fill(NEXT.story, { ch: s.ch.id, title: s.ch.title }) + (won ? fill(NEXT.storyWon, { won, fights: s.ch.fights.length }) : '') };
  }'''

    new_next_open = '''  if (s && s.kind === 'open') {
    const won = s.ch.fights.filter(f => ((d.game.story || {}).won || []).includes(f.id)).length;
    const pLbl = STORY && STORY.chapterLabel ? STORY.chapterLabel(s.ch.id).shortText : ('Part ' + s.ch.id + ': ' + s.ch.title);
    return { tag: NEXT.storyTag, color: 'var(--gold)', btn: 'Play', href: 'tensorgrid.html?story=1',
             text: fill(NEXT.story, { part: pLbl }) + (won ? fill(NEXT.storyWon, { won, fights: s.ch.fights.length }) : '') };
  }'''
    s = must_replace(s, old_next_open, new_next_open, 'nextThing open')

    # 5. render() storySub + renderStoryCard
    old_render_sub = '''  const s = storyStatus(g);
  const nScraps = g && g.story && g.story.scraps ? g.story.scraps.length : 0;
  $('storySub').textContent = (nScraps ? plural(nScraps, 'scrap', 'scraps') + ', ' : '') +
    (s && s.kind === 'open' ? 'chapter ' + s.ch.id + ' open' : s && s.kind === 'locked' ? 'chapter ' + s.ch.id + ' locked'
     : s && s.kind === 'all' ? 'all chapters done' : 'scraps and chapters');
  renderHub(now);                          // 0.9.7 the daily hub'''

    new_render_sub = '''  const s = storyStatus(g);
  const nScraps = g && g.story && g.story.scraps ? g.story.scraps.length : 0;
  const sLbl = s && s.ch && STORY && STORY.chapterLabel ? STORY.chapterLabel(s.ch.id) : null;
  $('storySub').textContent = (nScraps ? plural(nScraps, 'scrap', 'scraps') + ', ' : '') +
    (s && s.kind === 'open' ? (sLbl ? sLbl.shortText : 'Part ' + s.ch.id) + ' open'
     : s && s.kind === 'locked' ? (sLbl ? sLbl.shortText : 'Part ' + s.ch.id) + ' locked'
     : s && s.kind === 'all' ? 'Chapter 1 complete' : 'scraps and chapters');
  renderStoryCard(g, s);
  renderHub(now);                          // 0.9.7 the daily hub'''
    s = must_replace(s, old_render_sub, new_render_sub, 'render storySub')

    # 6. Preload irisImg immediately & add renderStoryCard + IRIS/LACUNA/OP portrait helpers
    old_iris_img = "const irisImg = new Image();"
    new_iris_img = "const irisImg = new Image(); irisImg.src = IRIS_PX.src;"
    s = must_replace(s, old_iris_img, new_iris_img, 'preload irisImg')

    old_play_scene = '''const talk = { lines: null, i: 0, done: null, choice: false };
const talkPg = DLG4.pager($('talkText'));   // 0.9.4: the fixed 4-line box (nav.js)
function playScene(lines) {               // resolves when the scene is finished or skipped
  return new Promise(res => {
    talk.lines = lines; talk.i = 0; talk.done = res; talk.choice = false;
    $('scene').hidden = false;
    PMUSIC.play('story', { fade: 1.5 });   // 0.9.9 soft music under a story scene; it fades out at the scene's end
    showLine();
  });
}
function showLine() {
  const l = talk.lines[talk.i];
  const who = (STORY.cast && STORY.cast[l.who]) || { name: l.who || '' };
  $('talkName').textContent = agentText(who.name).toUpperCase();
  const face = FACES[l.face] ? l.face : 'neutral';
  const mouth = l.who === 'iris';         // her mouth moves only while she is the one talking
  const sys = l.who === 'pet';            // the PET's own voice: a plain panel instead of her face
  $('scene').classList.toggle('sys', sys);
  let tick = 0;                           // letters appear quickly, like the classic games; 4 lines a page
  talkPg.show(agentText(l.text), { voice: window.PSOUND ? PSOUND.voiceFor(l.who) : undefined,
                                   onTick: typing => { if (!sys) drawFace($('scenePort'), face, mouth && typing && (++tick % 4 < 2)); } });
  if (sys) drawSysPanel($('scenePort')); else drawFace($('scenePort'), face, false);
  $('talkSkip').hidden = false;
  $('talkNext').textContent = talk.i === talk.lines.length - 1 ? 'Done' : 'Next';
}
// The PET's own voice: a dark panel with "PET" in plain letters (no picture)
function drawSysPanel(canvas) {
  const g = canvas.getContext('2d'), n = canvas.width;
  g.fillStyle = '#05081a'; g.fillRect(0, 0, n, n);
  g.strokeStyle = '#7df9ff40'; g.lineWidth = Math.max(1, n / 120);
  for (let y = n / 12; y < n; y += n / 12) { g.beginPath(); g.moveTo(n * 0.06, y); g.lineTo(n * 0.94, y); g.stroke(); }
  g.fillStyle = '#7df9ff'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = 'bold ' + Math.round(n * 0.26) + 'px ui-monospace, Consolas, monospace'; g.fillText('PET', n / 2, n * 0.45);
  g.font = Math.round(n * 0.09) + 'px ui-monospace, Consolas, monospace'; g.fillText('SYSTEM', n / 2, n * 0.7);
}
function talkNext() {
  if (!talk.lines) return;
  if (talkPg.tap()) return;               // first tap shows the whole page, then the next page of a long line
  if (++talk.i < talk.lines.length) showLine(); else talkEnd();
}
function talkEnd() {
  talkPg.stop();
  PMUSIC.stop(1.2);
  $('scene').classList.remove('sys');
  const done = talk.done;
  talk.lines = null; talk.done = null;
  if (done) done();
}
$('talkBox').addEventListener('click', e => {
  if (talk.choice) return;                // the choice buttons have their own handlers
  if (e.target.id === 'talkSkip') talkEnd(); else talkNext();
});

// After a chapter's intro: say where its fight is, and offer CNX / Later (Later: it waits in "what's next")
function showChoice(ch) {
  talk.choice = true;
  const f = (ch.fights || []).find(x => !(((D.game || {}).story || {}).won || []).includes(x.id)) || (ch.fights || [])[0];
  const area = f && LIVE ? LIVE.areaName(f.area) : 'Tensor Grid';
  $('talkName').textContent = 'CHAPTER ' + ch.id + ': ' + String(ch.title || '').toUpperCase();
  talkPg.show('The fight is in the ' + area + '. Port In now, or Later: it waits here on Main.', { instant: true });
  drawFace($('scenePort'), 'neutral', false);
  $('talkSkip').hidden = false;
  $('talkSkip').textContent = 'Later';
  $('talkNext').textContent = 'Port In';
  $('talkSkip').onclick = () => { $('scene').hidden = true; PMUSIC.stop(1); $('talkSkip').onclick = null; $('talkNext').onclick = null;
                                  $('talkSkip').textContent = 'Skip'; talk.choice = false; refresh(); };
  $('talkNext').onclick = () => { location.href = 'tensorgrid.html?story=1'; };
}'''

    new_play_scene = '''const talk = { lines: null, i: 0, done: null, choice: false };
const talkPg = DLG4.pager($('talkText'));   // 0.9.4: the fixed 4-line box (nav.js)
const irisWork = document.createElement('canvas'); irisWork.width = irisWork.height = 128;
function drawIrisPortrait(canvas, mouthOpen) {
  if (!irisImg.complete || !irisImg.naturalWidth) return false;
  const w = irisWork.getContext('2d'), g = canvas.getContext('2d'), n = canvas.width;
  w.clearRect(0, 0, 128, 128); w.drawImage(irisImg, 0, 0);
  if (mouthOpen) for (const [x, y, mw, mh, c] of IRIS_PX.mouths[0]) { w.fillStyle = c; w.fillRect(x, y, mw, mh); }
  g.save();
  g.fillStyle = '#0d3340'; g.fillRect(0, 0, n, n);
  g.imageSmoothingEnabled = false;
  const CROP = [32, 12, 64, 64], k = Math.max(1, Math.floor(n / CROP[2])), d = CROP[2] * k;
  g.drawImage(irisWork, CROP[0], CROP[1], CROP[2], CROP[3], Math.floor((n - d) / 2), n - d, d, d);
  g.restore();
  return true;
}
function drawLacunaPanel(canvas, label) {
  const g = canvas.getContext('2d'), n = canvas.width;
  g.fillStyle = '#110820'; g.fillRect(0, 0, n, n);
  g.strokeStyle = 'rgba(177, 140, 255, 0.32)'; g.lineWidth = Math.max(1, n / 120);
  for (let y = n / 12; y < n; y += n / 12) { g.beginPath(); g.moveTo(n * 0.05, y); g.lineTo(n * 0.95, y); g.stroke(); }
  g.strokeStyle = '#b18cff'; g.strokeRect(n * 0.06, n * 0.06, n * 0.88, n * 0.88);
  g.fillStyle = '#d2b8ff'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = 'bold ' + Math.round(n * (label === '???' ? 0.28 : 0.17)) + 'px ui-monospace, Consolas, monospace';
  g.fillText(label || '???', n / 2, n * 0.45);
  g.fillStyle = 'rgba(210, 184, 255, 0.72)';
  g.font = Math.round(n * 0.09) + 'px ui-monospace, Consolas, monospace';
  g.fillText('UNDERNET', n / 2, n * 0.7);
}
function drawOpPanel(canvas, name) {
  const g = canvas.getContext('2d'), n = canvas.width;
  g.fillStyle = '#081a24'; g.fillRect(0, 0, n, n);
  g.strokeStyle = '#ffd23f'; g.lineWidth = Math.max(2, n / 90);
  g.strokeRect(n * 0.06, n * 0.06, n * 0.88, n * 0.88);
  g.fillStyle = '#ffd23f'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = 'bold ' + Math.round(n * 0.12) + 'px ui-monospace, Consolas, monospace';
  g.fillText('OPERATOR', n / 2, n * 0.36);
  g.fillStyle = '#e8f7ff';
  g.font = 'bold ' + Math.round(n * 0.14) + 'px ui-monospace, Consolas, monospace';
  g.fillText(String(name || 'Operator').slice(0, 12), n / 2, n * 0.62);
}
function paintScenePortrait(canvas, whoId, face, mouthOpen) {
  if (whoId === 'pet') { drawSysPanel(canvas); return; }
  if (whoId === 'lacuna' || whoId === 'rival') { drawLacunaPanel(canvas, whoId === 'rival' ? 'LACUNA' : '???'); return; }
  if (whoId === 'operator') { drawOpPanel(canvas, opNow()); return; }
  if (whoId === 'iris') { if (!drawIrisPortrait(canvas, mouthOpen) && portraitOk) drawFace(canvas, face, mouthOpen); return; }
  drawFace(canvas, face, mouthOpen);
}
function playScene(lines, opts) {               // resolves when the scene is finished or skipped
  if (!lines || !lines.length) return Promise.resolve();
  opts = opts || {};
  const tagEl = $('sceneTag'), scEl = $('sceneScrap');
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
    talk.lines = lines; talk.i = 0; talk.done = res; talk.choice = false;
    $('scene').hidden = false;
    PMUSIC.play('story', { fade: 1.5 });   // 0.9.9 soft music under a story scene; it fades out at the scene's end
    showLine();
  });
}
function showLine() {
  const l = talk.lines[talk.i], whoId = l.who || 'agent';
  const who = (STORY.cast && STORY.cast[whoId]) || { name: whoId };
  $('talkName').textContent = agentText(who.name).toUpperCase();
  const face = FACES[l.face] ? l.face : 'neutral';
  const canMouth = whoId === 'iris' || whoId === 'agent';
  $('scene').classList.toggle('sys', whoId === 'pet');
  $('scene').classList.toggle('lac', whoId === 'lacuna' || whoId === 'rival');
  $('scene').classList.toggle('op', whoId === 'operator');
  let tick = 0;                           // letters appear quickly, like the classic games; 4 lines a page
  paintScenePortrait($('scenePort'), whoId, face, false);
  talkPg.show(agentText(l.text), { voice: window.PSOUND ? PSOUND.voiceFor(whoId) : undefined,
                                   onTick: typing => { if (canMouth) paintScenePortrait($('scenePort'), whoId, face, typing && (++tick % 4 < 2)); } });
  $('talkSkip').hidden = false;
  $('talkNext').textContent = talk.i === talk.lines.length - 1 ? 'Done' : 'Next';
}
// The PET's own voice: a dark panel with "PET" in plain letters (no picture)
function drawSysPanel(canvas) {
  const g = canvas.getContext('2d'), n = canvas.width;
  g.fillStyle = '#05081a'; g.fillRect(0, 0, n, n);
  g.strokeStyle = '#7df9ff40'; g.lineWidth = Math.max(1, n / 120);
  for (let y = n / 12; y < n; y += n / 12) { g.beginPath(); g.moveTo(n * 0.06, y); g.lineTo(n * 0.94, y); g.stroke(); }
  g.fillStyle = '#7df9ff'; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = 'bold ' + Math.round(n * 0.26) + 'px ui-monospace, Consolas, monospace'; g.fillText('PET', n / 2, n * 0.45);
  g.font = Math.round(n * 0.09) + 'px ui-monospace, Consolas, monospace'; g.fillText('SYSTEM', n / 2, n * 0.7);
}
function talkNext() {
  if (!talk.lines) return;
  if (talkPg.tap()) return;               // first tap shows the whole page, then the next page of a long line
  if (++talk.i < talk.lines.length) showLine(); else talkEnd();
}
function talkEnd() {
  talkPg.stop();
  PMUSIC.stop(1.2);
  $('scene').classList.remove('sys', 'lac', 'op');
  $('sceneTag').hidden = true; $('sceneTag').textContent = '';
  $('sceneScrap').hidden = true; $('sceneScrap').textContent = '';
  const done = talk.done;
  talk.lines = null; talk.done = null;
  if (done) done();
}
$('talkBox').addEventListener('click', e => {
  if (talk.choice) return;                // the choice buttons have their own handlers
  if (e.target.id === 'talkSkip') talkEnd(); else talkNext();
});

// After a chapter's intro: say where its fight is, and offer Port In / Later (Later: it waits here on Main)
function showChoice(ch) {
  talk.choice = true;
  const f = (ch.fights || []).find(x => !(((D.game || {}).story || {}).won || []).includes(x.id)) || (ch.fights || [])[0];
  const area = f && LIVE ? LIVE.areaName(f.area) : 'Tensor Grid';
  const lbl = STORY && STORY.chapterLabel ? STORY.chapterLabel(ch.id) : null;
  $('sceneTag').textContent = lbl && lbl.text ? lbl.text.toUpperCase() : 'STORY FIGHT';
  $('sceneTag').hidden = false;
  $('sceneScrap').hidden = true;
  $('talkName').textContent = (lbl ? lbl.shortText : 'Chapter ' + ch.id + ': ' + ch.title).toUpperCase();
  talkPg.show('The fight is in the ' + area + '. Port In now, or Later: it waits here on Main.', { instant: true });
  paintScenePortrait($('scenePort'), 'agent', 'neutral', false);
  $('talkSkip').hidden = false;
  $('talkSkip').textContent = 'Later';
  $('talkNext').textContent = 'Port In';
  $('talkSkip').onclick = () => { $('scene').hidden = true; $('sceneTag').hidden = true; PMUSIC.stop(1); $('talkSkip').onclick = null; $('talkNext').onclick = null;
                                  $('talkSkip').textContent = 'Skip'; talk.choice = false; refresh(); };
  $('talkNext').onclick = () => { location.href = 'tensorgrid.html?story=1'; };
}'''
    s = must_replace(s, old_play_scene, new_play_scene, 'playScene + portrait helpers')

    # 7. storyLine, storyTick, fightReaction, openCase, plus renderStoryCard
    old_story_ticks = '''function storyLine(lines, tag, extra) {
  const box = $('slText');
  box.textContent = '';
  for (const l of lines) {
    const row = document.createElement('div');
    if (l.who && l.who !== 'iris') {
      const w = document.createElement('span'); w.className = 'who';
      w.textContent = agentText(((STORY.cast || {})[l.who] || { name: l.who }).name).toUpperCase() + ': ';
      row.appendChild(w);
    }
    row.appendChild(document.createTextNode(agentText(l.text)));
    box.appendChild(row);
  }
  if (extra) { const r = document.createElement('div'); r.className = 'scrap'; r.textContent = extra; box.appendChild(r); }
  $('slTag').textContent = (tag || 'STORY') + ' · ' + personaName().toUpperCase();
  $('storyLine').hidden = false;
  const face = (lines[0] && FACES[lines[0].face]) ? lines[0].face : 'neutral';
  drawFace($('portrait'), face, false);
  clearTimeout(slTimer); slTimer = setTimeout(() => drawFace($('portrait'), 'neutral', false), 5000);
}
$('storyLine').addEventListener('click', () => { $('storyLine').hidden = true; });
// Is a story moment due? Plays it if so. event: what just happened (see bn_story.js beats), gap: days away.
// Returns true when something was shown.
async function storyTick(event, gap, bigOnly) {
  if (!LIVE || !D.online || !D.game || storyBlocked()) return false;
  const m = LIVE.due(D.game, { page: 'home', event, gap, overlayOk: !overlayUsed() });
  if (!m || (bigOnly && !(m.kind === 'arrive' || m.kind === 'outro' || (m.kind === 'beat' && m.beat.show === 'scene')))) return false;
  storyBusy = true;
  try {
    if (m.kind === 'outro') {               // the closing scene of the chapter you just finished in Battle Net
      const d = await gamePost({ op: 'story', outro: m.ch.id, scene: m.ch.outro });
      if (!d || !d.claimed) return false;
      useOverlay(); await incoming(); await playScene(m.ch.scenes[m.ch.outro]); $('scene').hidden = true;
    } else if (m.kind === 'arrive') {       // a chapter arrives by itself: intro, then its fight (CNX / Later)
      const d = await gamePost({ op: 'story', arrive: m.ch.id, intro: m.ch.intro });
      if (!d || !d.claimed) return false;
      useOverlay(); await incoming(); await playScene(m.ch.scenes[m.ch.intro]);
      showChoice(m.ch);
    } else if (m.kind === 'beat') {
      const d = await gamePost({ op: 'story', beat: m.beat.id });
      if (!d || !d.claimed) return false;
      if (m.beat.show === 'scene') { useOverlay(); await incoming(); await playScene(m.beat.lines); $('scene').hidden = true; }
      else storyLine(m.beat.lines);
    } else if (m.kind === 'nag') {          // a story fight left for Later: mentioned again, once a day at most
      const d = await gamePost({ op: 'story', nag: true });
      if (!d || !d.claimed) return false;
      const l = LIVE.pick(STORY.nags, 'nag');
      if (l) storyLine([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { area: LIVE.areaName(m.fight.area), ch: m.ch.id }) }]);
    }
    return true;
  } finally { storyBusy = false; }
}
// Back from a fight: one fixed line about how it went (a story beat for that moment comes first, if one is due)
async function fightReaction() {
  const f = LIVE && D.game && D.game.story && D.game.story.last_fight;
  if (!f || storyBlocked()) return false;
  const d = await gamePost({ op: 'story', react: true });
  if (!d || !d.claimed || !d.fight) return false;
  const r = d.fight, sc = r.scrap ? LIVE.scrap(r.scrap) : null;
  const extra = sc ? 'Scrap: \\'' + sc.text + '\\' (in the Case file)' : '';
  for (const ev of [sc ? 'scrap' : null, r.level_up ? 'levelup' : null, r.result === 'win' ? 'win' : null]) {
    if (!ev) continue;
    const b = LIVE.nextBeat(D.game, { page: 'home', event: ev, overlayOk: false });
    if (b && b.show !== 'scene') {
      const c = await gamePost({ op: 'story', beat: b.id });
      if (c && c.claimed) { storyLine(b.lines, 'STORY', extra); return true; }
    }
  }
  const kind = sc ? 'scrap' : r.level_up ? 'levelup' : r.result;
  const l = LIVE.pick((STORY.reactions || {})[kind], 'react_' + kind);
  if (!l) return false;
  storyLine([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { level: r.level_up }) }], 'TENSOR GRID', extra);
  return true;
}'''

    new_story_ticks = '''function storyLine(lines, tag, extra) {
  const box = $('slText');
  box.textContent = '';
  for (const l of lines) {
    const row = document.createElement('div');
    if (l.who) {
      const w = document.createElement('span'); w.className = 'who';
      w.textContent = agentText(((STORY.cast || {})[l.who] || { name: l.who }).name).toUpperCase() + ': ';
      row.appendChild(w);
    }
    row.appendChild(document.createTextNode(agentText(l.text)));
    box.appendChild(row);
  }
  if (extra) { const r = document.createElement('div'); r.className = 'scrap'; r.textContent = extra; box.appendChild(r); }
  $('slTag').textContent = (tag || 'STORY') + ' · ' + personaName().toUpperCase();
  $('storyLine').hidden = false;
  const face = (lines[0] && FACES[lines[0].face]) ? lines[0].face : 'neutral';
  drawFace($('portrait'), face, false);
  clearTimeout(slTimer); slTimer = setTimeout(() => drawFace($('portrait'), 'neutral', false), 5000);
}
$('storyLine').addEventListener('click', () => { $('storyLine').hidden = true; });
// Always-visible Story card on Main (so players never wonder what the story is or how to unlock the next part)
function renderStoryCard(g, s) {
  const card = $('storyCard');
  if (!card) return;
  if (!STORY || !g || g.setup_done !== true) { card.hidden = true; return; }
  card.hidden = false;
  const pf = LIVE ? LIVE.pendingFight(g) : null;
  const cf = LIVE ? LIVE.caseFile(g) : { scraps: [], total: 24 };
  $('scCaseBtn').textContent = 'Case File (' + cf.scraps.length + '/' + cf.total + ')';
  $('scCaseBtn').onclick = openCase;
  if (!s || s.kind === 'all') {
    card.classList.remove('open');
    $('scBadge').textContent = 'COMPLETE';
    $('scTitle').textContent = 'Chapter 1: LACUNA CORE Complete';
    $('scHook').textContent = 'Rogue echoes remain active in the Undernet. Keep ticking tasks and checking in.';
    $('scProg').textContent = 'All 6 parts finished · ' + cf.scraps.length + ' of ' + cf.total + ' scraps recovered.';
    $('scPlayBtn').textContent = 'Replay Chapters';
    $('scPlayBtn').classList.remove('gold');
    $('scPlayBtn').onclick = () => { location.href = 'tensorgrid.html?story=list'; };
    return;
  }
  const ch = s.ch, lbl = STORY.chapterLabel ? STORY.chapterLabel(ch.id) : null;
  const partStr = lbl && lbl.part ? 'PART ' + lbl.part + ' OF ' + lbl.of : 'PART ' + ch.id;
  const isOpen = s.kind === 'open' || !!pf;
  card.classList.toggle('open', isOpen);
  $('scBadge').textContent = isOpen ? partStr + ' · READY' : partStr + ' · LOCKED';
  $('scTitle').textContent = (lbl ? lbl.shortText : ch.title);
  $('scHook').textContent = agentText(ch.teaser || '');
  if (isOpen) {
    const won = (ch.fights || []).filter(f => ((g.story || {}).won || []).includes(f.id)).length;
    const where = pf && LIVE ? 'Waiting in ' + LIVE.areaName(pf.fight.area) : 'Ready to begin';
    $('scProg').textContent = where + ' (' + won + ' of ' + (ch.fights || []).length + ' fights cleared).';
    $('scPlayBtn').textContent = 'Port In (Story)';
    $('scPlayBtn').classList.add('gold');
    $('scPlayBtn').onclick = () => { location.href = 'tensorgrid.html?story=1'; };
  } else {
    const conds = (ch.unlock && ch.unlock.all) || [];
    const items = conds.map(c => '<span class="' + (condMet(g, c) ? 'met' : '') + '">' + (condMet(g, c) ? '✓ ' : '· ') + condTextSimple(g, c) + '</span>');
    $('scProg').innerHTML = '<b>To unlock:</b> ' + items.join(' &nbsp; ');
    $('scPlayBtn').textContent = 'Chapters';
    $('scPlayBtn').classList.remove('gold');
    $('scPlayBtn').onclick = () => { location.href = 'tensorgrid.html?story=list'; };
  }
}
function condTextSimple(g, c) {
  if (c.chapter != null) return partNameOf(c.chapter);
  if (c.restAfter != null) return 'New day after ' + partNameOf(c.restAfter);
  if (c.arrived != null) return partNameOf(c.arrived) + ' begun';
  const v = storyStat(g, c.stat);
  if (c.stat === 'level') return 'Lv ' + Math.min(v, c.min) + '/' + c.min;
  if (c.stat === 'todosTicked') return 'To-dos ' + Math.min(v, c.min) + '/' + c.min;
  if (c.stat === 'encountersCleared') return 'Viruses ' + Math.min(v, c.min) + '/' + c.min;
  if (c.stat === 'remindersDone') return 'Reminders ' + Math.min(v, c.min) + '/' + c.min;
  if (c.stat === 'daysOpened') return 'Days ' + Math.min(v, c.min) + '/' + c.min;
  return c.stat + ' ' + Math.min(v, c.min) + '/' + c.min;
}
// Is a story moment due? Plays it if so. event: what just happened (see bn_story.js beats), gap: days away.
// Returns true when something was shown.
async function storyTick(event, gap, bigOnly) {
  if (!LIVE || !D.online || !D.game || storyBlocked()) return false;
  const m = LIVE.due(D.game, { page: 'home', event, gap, overlayOk: !overlayUsed() });
  if (!m || (bigOnly && !(m.kind === 'arrive' || m.kind === 'outro' || (m.kind === 'beat' && m.beat.show === 'scene')))) return false;
  storyBusy = true;
  try {
    const lblOf = ch => (STORY.chapterLabel ? STORY.chapterLabel(ch.id) : null);
    if (m.kind === 'outro') {               // the closing scene of the chapter you just finished in Battle Net
      const d = await gamePost({ op: 'story', outro: m.ch.id, scene: m.ch.outro });
      if (!d || !d.claimed) return false;
      const l = lblOf(m.ch);
      useOverlay(); await incoming(); await playScene(m.ch.scenes[m.ch.outro], { tag: (l ? l.text : 'CHAPTER ' + m.ch.id).toUpperCase() + ' · CLOSING' }); $('scene').hidden = true;
    } else if (m.kind === 'arrive') {       // a chapter arrives by itself: intro, then its fight (Port In / Later)
      const d = await gamePost({ op: 'story', arrive: m.ch.id, intro: m.ch.intro });
      if (!d || !d.claimed) return false;
      const l = lblOf(m.ch);
      useOverlay(); await incoming(); await playScene(m.ch.scenes[m.ch.intro], { tag: (l ? l.text : 'CHAPTER ' + m.ch.id).toUpperCase() });
      showChoice(m.ch);
    } else if (m.kind === 'beat') {
      const d = await gamePost({ op: 'story', beat: m.beat.id });
      if (!d || !d.claimed) return false;
      if (m.beat.show === 'scene') { useOverlay(); await incoming(); await playScene(m.beat.lines, { tag: m.beat.title || 'INTERMISSION · STORY' }); $('scene').hidden = true; }
      else storyLine(m.beat.lines);
    } else if (m.kind === 'nag') {          // a story fight left for Later: mentioned again, once a day at most
      const d = await gamePost({ op: 'story', nag: true });
      if (!d || !d.claimed) return false;
      const l = LIVE.pick(STORY.nags, 'nag'), pl = lblOf(m.ch);
      if (l) storyLine([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { area: LIVE.areaName(m.fight.area), ch: m.ch.id, part: pl ? pl.shortText : 'Part ' + m.ch.id }) }]);
    }
    return true;
  } finally { storyBusy = false; }
}
// Back from a fight: play a Portrait Intermission when a milestone beat or new Scrap dropped!
async function fightReaction() {
  const f = LIVE && D.game && D.game.story && D.game.story.last_fight;
  if (!f || storyBlocked()) return false;
  const d = await gamePost({ op: 'story', react: true });
  if (!d || !d.claimed || !d.fight) return false;
  const r = d.fight, sc = r.scrap ? LIVE.scrap(r.scrap) : null;
  const extra = sc ? 'Scrap: \\'' + sc.text + '\\' (in the Case file)' : '';
  let alreadyScrap = false;
  try { alreadyScrap = !!sc && sessionStorage.getItem('pet_scrap_seen') === sc.id; } catch (e) {}
  if (sc) { try { sessionStorage.setItem('pet_scrap_seen', sc.id); } catch (e) {} }
  for (const ev of [sc ? 'scrap' : null, r.level_up ? 'levelup' : null, r.result === 'win' ? 'win' : null]) {
    if (!ev) continue;
    const b = LIVE.nextBeat(D.game, { page: 'home', event: ev, overlayOk: !overlayUsed() });
    if (b) {
      const c = await gamePost({ op: 'story', beat: b.id });
      if (c && c.claimed) {
        if (b.show === 'scene') {
          useOverlay(); await incoming();
          await playScene(b.lines, { tag: b.title || 'INTERMISSION · STORY', scrap: sc });
          $('scene').hidden = true;
        } else {
          storyLine(b.lines, 'STORY', extra);
        }
        return true;
      }
    }
  }
  if (sc && !alreadyScrap && LIVE.scrapIntermission) {
    const sl = LIVE.scrapIntermission(sc.id);
    if (sl && sl.length && !overlayUsed()) {
      useOverlay(); await incoming();
      await playScene(sl, { tag: 'INTERMISSION · FRACTURED REMINDER', scrap: sc });
      $('scene').hidden = true;
      return true;
    }
  }
  const kind = sc ? 'scrap' : r.level_up ? 'levelup' : r.result;
  const l = LIVE.pick((STORY.reactions || {})[kind], 'react_' + kind);
  if (!l) return false;
  storyLine([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { level: r.level_up }) }], 'TENSOR GRID', extra);
  return true;
}'''
    s = must_replace(s, old_story_ticks, new_story_ticks, 'storyLine + renderStoryCard + storyTick + fightReaction')

    # 8. openCase chapter/part wording
    old_open_case = '''    const lblOf = ch => { const l = STORY.chapterLabel && STORY.chapterLabel(ch.id);
                          return l && l.part ? l.text : 'Chapter ' + ch.id + ': ' + ch.title; };
    const title = ((g.story || {}).book_done || []).includes(1) ? 'You hold the title: OPERATOR. ' : '';
    const t = title
            + (s.kind === 'all' ? 'The story is complete: all ' + STORY.chapters.length + ' chapters done. Free play goes on in Tensor Grid.'
            : pf ? lblOf(pf.ch) + '. The fight in the ' + LIVE.areaName(pf.fight.area) + ' is waiting.'
            : s.kind === 'open' ? lblOf(s.ch) + ' is open.'
            : 'Next: ' + lblOf(s.ch) + '. It opens with: ' + s.need + '.');
    where.textContent = t + ' Chapters done: ' + done + ' of ' + STORY.chapters.length + '.';
    const cf = LIVE.caseFile(g);
    $('caseCount').textContent = '(' + cf.scraps.length + ' of ' + cf.total + ')';
    if (!cf.scraps.length) us.appendChild(emptyLi('None yet. Cleared viruses sometimes leave one behind.'));
    cf.scraps.forEach((sc, i) => us.appendChild(li('\\'' + sc.text + '\\'', '#' + (i + 1) + ' · chapter ' + sc.ch)));'''

    new_open_case = '''    const lblOf = ch => { const l = STORY.chapterLabel && STORY.chapterLabel(ch.id);
                          return l && l.part ? l.text : 'Chapter ' + ch.id + ': ' + ch.title; };
    const title = ((g.story || {}).book_done || []).includes(1) ? 'You hold the title: OPERATOR. ' : '';
    const t = title
            + (s.kind === 'all' ? 'Chapter 1: LACUNA CORE complete (all ' + STORY.chapters.length + ' parts done). Free play continues.'
            : pf ? lblOf(pf.ch) + '. The fight in the ' + LIVE.areaName(pf.fight.area) + ' is waiting.'
            : s.kind === 'open' ? lblOf(s.ch) + ' is open.'
            : 'Next: ' + lblOf(s.ch) + '. It opens with: ' + s.need + '.');
    where.textContent = t + ' Parts done: ' + done + ' of ' + STORY.chapters.length + '.';
    const cf = LIVE.caseFile(g);
    $('caseCount').textContent = '(' + cf.scraps.length + ' of ' + cf.total + ')';
    if (!cf.scraps.length) us.appendChild(emptyLi('None yet. Cleared viruses sometimes leave one behind.'));
    cf.scraps.forEach((sc, i) => us.appendChild(li('\\'' + sc.text + '\\'', '#' + (i + 1) + ' · part ' + sc.ch)));'''
    s = must_replace(s, old_open_case, new_open_case, 'openCase')

    # 9. Update hubTask chapter label
    old_hub_task_fight = '''  if (pf) return { text: fill(HUB.task.fight, { ch: pf.ch.id }), btn: 'Port In', go: () => { location.href = 'tensorgrid.html?story=1'; } };'''
    new_hub_task_fight = '''  if (pf) {
    const l = STORY && STORY.chapterLabel ? STORY.chapterLabel(pf.ch.id) : null;
    return { text: 'A story fight is waiting: ' + (l ? l.shortText : 'Part ' + pf.ch.id) + '.', btn: 'Port In', go: () => { location.href = 'tensorgrid.html?story=1'; } };
  }'''
    s = must_replace(s, old_hub_task_fight, new_hub_task_fight, 'hubTask fight')

    old_hub_task_need = '''  if (s && s.kind === 'locked') return { text: fill(HUB.task.need, { need: s.need, ch: s.ch.id }) };'''
    new_hub_task_need = '''  if (s && s.kind === 'locked') {
    const l = STORY && STORY.chapterLabel ? STORY.chapterLabel(s.ch.id) : null;
    return { text: s.need + ' until ' + (l ? l.shortText : 'Part ' + s.ch.id) + '.' };
  }'''
    s = must_replace(s, old_hub_task_need, new_hub_task_need, 'hubTask need')

    # 10. Expose renderStoryCard on HOME
    s = must_replace(
        s,
        'window.HOME = { renderP2,',
        'window.HOME = { renderStoryCard, renderP2,',
        'HOME export'
    )

    s_lf = s.replace('\r\n', '\n')
    with open('index.html', 'wb') as f:
        f.write(s_lf.encode('utf-8'))
    print("SUCCESS: index.html updated cleanly.")

if __name__ == '__main__':
    main()
