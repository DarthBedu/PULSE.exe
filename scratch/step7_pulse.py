# -*- coding: utf-8 -*-
"""
Step 7: Wire Portrait Intermissions (#sovTag, #sovScrap, .lac, .op),
true multi-character portraits (IRISPX, ALOOK, PET, LACUNA, Operator),
and fixed fightReaction / storyTick / sovChoice / storyBubble in pulse.html.
"""
import sys

def must_replace(src, old, new, label):
    if old not in src:
        print(f"ERROR: target block '{label}' not found in pulse.html!")
        sys.exit(1)
    return src.replace(old, new, 1)

def main():
    with open('pulse.html', 'r', encoding='utf-8') as f:
        s = f.read()

    # 1. CSS for #sovTag, #sovScrap, .lac, .op
    old_css = '''  /* a line in the PET's own system voice: cool colours, typewriter letters, plain panel instead of her face */
  #storyOv.sys #sovName { color: var(--c-cyan); }
  #storyOv.sys #sovText { font-family: var(--mono); color: color-mix(in srgb, var(--c-cyan) 30%, var(--c-text)); }'''

    new_css = '''  /* a line in the PET's own system voice: cool colours, typewriter letters, plain panel instead of her face */
  #storyOv.sys #sovName { color: var(--c-cyan); }
  #storyOv.sys #sovText { font-family: var(--mono); color: color-mix(in srgb, var(--c-cyan) 30%, var(--c-text)); }
  #storyOv.lac #sovBox { border-color: #b18cff; box-shadow: 0 0 24px rgba(177, 140, 255, .28); }
  #storyOv.lac #sovFace { border-color: #b18cff; }
  #storyOv.lac #sovName { color: #d2b8ff; }
  #storyOv.op #sovFace { border-color: var(--gold); }
  #sovTag { grid-column: 1 / span 2; font-family: var(--mono); font-size: 12px; letter-spacing: 1.5px; color: var(--gold); font-weight: 700; }
  #sovScrap { grid-column: 1 / span 2; padding: 6px 8px; border: 1px dashed var(--gold); border-radius: 8px;
              background: color-mix(in srgb, var(--c-gold) 10%, var(--panel2)); font-size: 13px; line-height: 1.35; }
  #sovScrap b { display: block; font-family: var(--mono); font-size: 11px; letter-spacing: 1px; color: var(--gold); margin-bottom: 2px; }
  #sovScrap i { font-style: italic; color: var(--text); }
  #sovTag[hidden], #sovScrap[hidden] { display: none; }'''
    s = must_replace(s, old_css, new_css, 'sov CSS')

    # 2. HTML for #sovTag and #sovScrap
    old_html = '''  <div id="storyOv" hidden role="dialog" aria-label="Story">
    <div id="sovBox">
      <canvas id="sovFace" width="160" height="160"></canvas>'''

    new_html = '''  <div id="storyOv" hidden role="dialog" aria-label="Story">
    <div id="sovBox">
      <div id="sovTag" hidden></div>
      <div id="sovScrap" hidden></div>
      <canvas id="sovFace" width="160" height="160"></canvas>'''
    s = must_replace(s, old_html, new_html, 'sovBox HTML')

    # 3. JS: storyBubble + IRISPX / LACUNA / OP portraits + sovPlay / sovLine / sovEnd / sovChoice / storyTick / fightReaction
    old_js = '''// a story line in the chat (styled as STORY, so it is never taken for a reminder or one of her AI replies)
function storyBubble(lines, tag, extra) {
  const b = document.createElement('div');
  b.className = 'msg story';
  const t = document.createElement('b');
  t.className = 'stTag'; t.textContent = (tag || 'STORY') + ' · ' + PERSONA_NAME.toUpperCase();
  b.appendChild(t);
  for (const l of lines) {
    const row = document.createElement('div');
    row.className = 'stLine';
    if (l.who && l.who !== 'iris') { const w = document.createElement('span'); w.className = 'stWho'; w.textContent = castName(l.who) + ': '; row.appendChild(w); }
    row.appendChild(document.createTextNode(storyText(l.text)));
    b.appendChild(row);
  }
  if (extra) { const x = document.createElement('div'); x.className = 'stScrap'; x.textContent = extra; b.appendChild(x); }
  chatLog.appendChild(b); trimChat(); scrollChat(true);
  if (lines[0] && PORTRAIT_BOXES[lines[0].face]) setEmotion(lines[0].face, 4000);
  blip(520, 0.05);
}
// the dialogue box: one line at a time, tap or Next; Skip ends it (and it still counts as shown)
const sov = { lines: null, i: 0, done: null, choice: false };
const sovPg = DLG4.pager($('sovText'));       // 0.9.4: the fixed 4-line box (nav.js)
function sovFace(face, open) {
  const c = $('sovFace'), x = c.getContext('2d');
  x.clearRect(0, 0, c.width, c.height);
  // 0.9.6: the chapters' "iris" speaker is the active Agent: its own pixel portrait (the PET keeps its panel)
  c.classList.toggle('alook', face !== 'pet' && !!(window.ALOOK && ALOOK.ready));
  if (face !== 'pet' && window.ALOOK && ALOOK.ready && ALOOK.drawPortrait(x, 0, 0, c.width, { mouth: open ? 1 : 0 })) return;
  if (face === 'pet') {                       // the PET's own voice: a plain panel with "PET" in letters, no face
    const n = c.width;
    x.fillStyle = '#05081a'; x.fillRect(0, 0, n, n);
    x.strokeStyle = '#7df9ff40'; x.lineWidth = 2;
    for (let y = n / 12; y < n; y += n / 12) { x.beginPath(); x.moveTo(n * 0.06, y); x.lineTo(n * 0.94, y); x.stroke(); }
    x.fillStyle = '#7df9ff'; x.textAlign = 'center'; x.textBaseline = 'middle';
    x.font = 'bold ' + Math.round(n * 0.26) + 'px ui-monospace, Consolas, monospace'; x.fillText('PET', n / 2, n * 0.45);
    x.font = Math.round(n * 0.09) + 'px ui-monospace, Consolas, monospace'; x.fillText('SYSTEM', n / 2, n * 0.7);
    return;
  }
  const f = frameCache.ready && (frameCache[face] || frameCache.neutral);
  if (f) x.drawImage(f[open ? 1 : 0], 0, 0, c.width, c.height);
}
function sovPlay(lines) {
  return new Promise(res => {
    sov.lines = lines; sov.i = 0; sov.done = res; sov.choice = false;
    $('sovSkip').textContent = 'Skip';
    $('storyOv').hidden = false;
    if (window.PMUSIC) PMUSIC.play('story', { fade: 1.5 });   // 0.9.9 soft music under a story scene
    sovLine();
  });
}
function sovLine() {
  const l = sov.lines[sov.i];
  const face = PORTRAIT_BOXES[l.face] ? l.face : 'neutral';
  const sys = l.who === 'pet';                // the PET's own voice: plain panel in the box (her big portrait still reacts)
  $('storyOv').classList.toggle('sys', sys);
  $('sovName').textContent = castName(l.who);
  setEmotion(face, 60e3);                     // her big portrait shows the face too
  let tick = 0;                               // letters appear quickly, like the classic games; 4 lines a page
  sovPg.show(storyText(l.text), { voice: window.PSOUND ? PSOUND.voiceFor(l.who) : undefined,   // 0.9.5 chirps
                                   onTick: typing => sovFace(sys ? 'pet' : face, l.who === 'iris' && typing && (++tick % 4 < 2)) });
  sovFace(sys ? 'pet' : face, false);
  $('sovNext').textContent = sov.i === sov.lines.length - 1 ? 'Done' : 'Next';
}
function sovNext() {
  if (!sov.lines) return;
  if (sovPg.tap()) return;                    // first tap shows the whole page, then the next page of a long line
  if (++sov.i < sov.lines.length) sovLine(); else sovEnd();
}
function sovEnd() {
  sovPg.stop();
  if (window.PMUSIC) PMUSIC.stop(1.2);
  $('storyOv').classList.remove('sys');
  const done = sov.done;
  sov.lines = null; sov.done = null;
  setEmotion('neutral', 10);
  if (done) done();
}
$('sovBox').addEventListener('click', e => {
  if (sov.choice) return;                     // the choice buttons have their own handlers
  if (e.target.id === 'sovSkip') sovEnd(); else sovNext();
});
// after a chapter's intro: its fight, CNX or Later (Later: it waits on Home and in Battle Net)
function sovChoice(ch) {
  return new Promise(res => {
    sov.choice = true;
    const f = (ch.fights || []).find(x => !(((game || {}).story || {}).won || []).includes(x.id)) || (ch.fights || [])[0];
    $('sovName').textContent = 'CHAPTER ' + ch.id + ': ' + String(ch.title || '').toUpperCase();
    sovPg.show('The fight is in the ' + (f ? LIVE.areaName(f.area) : 'Tensor Grid') +
               '. Port In now, or Later: it waits on Main and in Tensor Grid.', { instant: true });
    sovFace('neutral', false);
    $('sovSkip').textContent = 'Later'; $('sovNext').textContent = 'Port In';
    $('sovSkip').onclick = () => { $('sovSkip').onclick = $('sovNext').onclick = null; sov.choice = false; res(); };
    $('sovNext').onclick = () => { location.href = 'tensorgrid.html?story=1'; };
  });
}
// the PET lights up for a moment before a chapter or a big moment
function incoming() {
  qv.classList.add('incoming');
  gameToast('INCOMING TRANSMISSION');
  setEmotion('surprised', 1600); blip(740, 0.06); setTimeout(() => blip(990, 0.06), 160);
  return new Promise(res => setTimeout(() => { qv.classList.remove('incoming'); res(); }, 1600));
}
async function overlay(lines) {               // play a scene in the box, then close it
  await sovPlay(lines);
  $('storyOv').hidden = true;
}
// Is a story moment due? events: what just happened (bn_story.js beats), gap: days away before this open.
// bigOnly: only a chapter arriving, a closing scene or a big beat. Returns true when something was shown.
async function storyTick(events, gap, bigOnly) {
  if (!LIVE || !gameOk() || !game || talkBlocked()) return false;
  let m = null;
  for (const ev of (events && events.length ? events : [null])) {
    m = LIVE.due(game, { page: 'talk', event: ev, gap, overlayOk: !overlayUsed() });
    if (m) break;
  }
  if (!m || (bigOnly && !(m.kind === 'arrive' || m.kind === 'outro' || (m.kind === 'beat' && m.beat.show === 'scene')))) return false;
  storyBusy = true;
  try {
    if (m.kind === 'outro') {                 // the closing scene of the chapter you just finished in Battle Net
      const d = await gameCall({ op: 'story', outro: m.ch.id, scene: m.ch.outro });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      useOverlay(); await incoming(); await overlay(m.ch.scenes[m.ch.outro]);
    } else if (m.kind === 'arrive') {         // a chapter arrives by itself: intro, then its fight (CNX / Later)
      const d = await gameCall({ op: 'story', arrive: m.ch.id, intro: m.ch.intro });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      useOverlay(); await incoming(); await sovPlay(m.ch.scenes[m.ch.intro]);
      await sovChoice(m.ch);
      $('storyOv').hidden = true;
    } else if (m.kind === 'beat') {
      const d = await gameCall({ op: 'story', beat: m.beat.id });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      if (m.beat.show === 'scene') { useOverlay(); await incoming(); await overlay(m.beat.lines); }
      else storyBubble(m.beat.lines);
    } else if (m.kind === 'nag') {            // a story fight left for Later: mentioned again, once a day at most
      const d = await gameCall({ op: 'story', nag: true });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      const l = LIVE.pick(BN_STORY.nags, 'nag');
      if (l) storyBubble([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { area: LIVE.areaName(m.fight.area), ch: m.ch.id }) }]);
    }
    return true;
  } finally { storyBusy = false; }
}
// Back from a fight: one fixed line about how it went (a story beat for that moment comes first, if one is due)
async function fightReaction() {
  const f = LIVE && game && game.story && game.story.last_fight;
  if (!f || talkBlocked()) return false;
  storyBusy = true;
  try {
    const d = await gameCall({ op: 'story', react: true });
    if (!d || !d.claimed || !d.fight || !(await untilFree())) return false;
    const r = d.fight, sc = r.scrap ? LIVE.scrap(r.scrap) : null;
    const extra = sc ? 'Scrap: \'' + sc.text + '\' (in the Case file on Main)' : '';
    for (const ev of [sc ? 'scrap' : null, r.level_up ? 'levelup' : null, r.result === 'win' ? 'win' : null]) {
      if (!ev) continue;
      const b = LIVE.nextBeat(game, { page: 'talk', event: ev, overlayOk: false });
      if (b && b.show !== 'scene') {
        const c = await gameCall({ op: 'story', beat: b.id });
        if (c && c.claimed) { storyBubble(b.lines, 'STORY', extra); return true; }
      }
    }
    const kind = sc ? 'scrap' : r.level_up ? 'levelup' : r.result;
    const l = LIVE.pick((BN_STORY.reactions || {})[kind], 'react_' + kind);
    if (!l) return false;
    storyBubble([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { level: r.level_up }) }], 'TENSOR GRID', extra);
    return true;
  } finally { storyBusy = false; }
}'''

    new_js = '''// a story line in the chat (styled as STORY, so it is never taken for a reminder or one of her AI replies)
function storyBubble(lines, tag, extra) {
  const b = document.createElement('div');
  b.className = 'msg story';
  const t = document.createElement('b');
  t.className = 'stTag'; t.textContent = (tag || 'STORY') + ' · ' + PERSONA_NAME.toUpperCase();
  b.appendChild(t);
  for (const l of lines) {
    const row = document.createElement('div');
    row.className = 'stLine';
    if (l.who) { const w = document.createElement('span'); w.className = 'stWho'; w.textContent = castName(l.who) + ': '; row.appendChild(w); }
    row.appendChild(document.createTextNode(storyText(l.text)));
    b.appendChild(row);
  }
  if (extra) { const x = document.createElement('div'); x.className = 'stScrap'; x.textContent = extra; b.appendChild(x); }
  chatLog.appendChild(b); trimChat(); scrollChat(true);
  if (lines[0] && PORTRAIT_BOXES[lines[0].face]) setEmotion(lines[0].face, 4000);
  blip(520, 0.05);
}
// Compact IRIS pixel portrait helper + LACUNA/Operator panels for Story Intermissions
const IRISPX = (() => {
  const img = new Image(); img.src = 'iris_px_south.png';
  const w = document.createElement('canvas'); w.width = w.height = 128;
  const wx = w.getContext('2d');
  const MOUTHS = [[58, 43, 3, 1, '#633e48'], [59, 44, 1, 1, '#a04e51']];
  return {
    draw(x, size, open) {
      if (!img.complete || !img.naturalWidth) return false;
      wx.clearRect(0, 0, 128, 128); wx.drawImage(img, 0, 0);
      if (open) for (const [mx, my, mw, mh, c] of MOUTHS) { wx.fillStyle = c; wx.fillRect(mx, my, mw, mh); }
      x.save();
      x.fillStyle = '#0d3340'; x.fillRect(0, 0, size, size);
      x.imageSmoothingEnabled = false;
      const k = Math.max(1, Math.floor(size / 64)), d = 64 * k;
      x.drawImage(w, 32, 12, 64, 64, Math.floor((size - d) / 2), size - d, d, d);
      x.restore();
      return true;
    }
  };
})();
function drawLacunaPanel(x, n, label) {
  x.fillStyle = '#110820'; x.fillRect(0, 0, n, n);
  x.strokeStyle = 'rgba(177, 140, 255, 0.32)'; x.lineWidth = 2;
  for (let y = n / 12; y < n; y += n / 12) { x.beginPath(); x.moveTo(n * 0.05, y); x.lineTo(n * 0.95, y); x.stroke(); }
  x.strokeStyle = '#b18cff'; x.strokeRect(8, 8, n - 16, n - 16);
  x.fillStyle = '#d2b8ff'; x.textAlign = 'center'; x.textBaseline = 'middle';
  x.font = 'bold ' + Math.round(n * (label === '???' ? 0.28 : 0.17)) + 'px ui-monospace, Consolas, monospace';
  x.fillText(label || '???', n / 2, n * 0.45);
  x.fillStyle = 'rgba(210, 184, 255, 0.72)';
  x.font = Math.round(n * 0.095) + 'px ui-monospace, Consolas, monospace';
  x.fillText('UNDERNET', n / 2, n * 0.72);
}
function drawOpPanel(x, n, name) {
  x.fillStyle = '#081a24'; x.fillRect(0, 0, n, n);
  x.strokeStyle = '#ffd23f'; x.lineWidth = 2; x.strokeRect(8, 8, n - 16, n - 16);
  x.fillStyle = '#ffd23f'; x.textAlign = 'center'; x.textBaseline = 'middle';
  x.font = 'bold ' + Math.round(n * 0.12) + 'px ui-monospace, Consolas, monospace';
  x.fillText('OPERATOR', n / 2, n * 0.36);
  x.fillStyle = '#e8f7ff';
  x.font = 'bold ' + Math.round(n * 0.14) + 'px ui-monospace, Consolas, monospace';
  x.fillText(String(name || 'Operator').slice(0, 12), n / 2, n * 0.62);
}
// the dialogue box: one line at a time, tap or Next; Skip ends it (and it still counts as shown)
const sov = { lines: null, i: 0, done: null, choice: false };
const sovPg = DLG4.pager($('sovText'));       // 0.9.4: the fixed 4-line box (nav.js)
function sovFace(whoId, face, open) {
  const c = $('sovFace'), x = c.getContext('2d'), n = c.width;
  x.clearRect(0, 0, n, n);
  const isPixel = whoId === 'iris' || whoId === 'agent';
  c.classList.toggle('alook', isPixel);
  if (whoId === 'pet') {                       // the PET's own voice: a plain panel with "PET" in letters, no face
    x.fillStyle = '#05081a'; x.fillRect(0, 0, n, n);
    x.strokeStyle = '#7df9ff40'; x.lineWidth = 2;
    for (let y = n / 12; y < n; y += n / 12) { x.beginPath(); x.moveTo(n * 0.06, y); x.lineTo(n * 0.94, y); x.stroke(); }
    x.fillStyle = '#7df9ff'; x.textAlign = 'center'; x.textBaseline = 'middle';
    x.font = 'bold ' + Math.round(n * 0.26) + 'px ui-monospace, Consolas, monospace'; x.fillText('PET', n / 2, n * 0.45);
    x.font = Math.round(n * 0.09) + 'px ui-monospace, Consolas, monospace'; x.fillText('SYSTEM', n / 2, n * 0.7);
    return;
  }
  if (whoId === 'lacuna' || whoId === 'rival') { drawLacunaPanel(x, n, whoId === 'rival' ? 'LACUNA' : '???'); return; }
  if (whoId === 'operator') { drawOpPanel(x, n, opName()); return; }
  if (whoId === 'iris') {
    if (IRISPX.draw(x, n, open)) return;
  } else if (window.ALOOK && ALOOK.ready && ALOOK.drawPortrait(x, 0, 0, n, { mouth: open ? 1 : 0 })) {
    return;
  } else if (IRISPX.draw(x, n, open)) {
    return;
  }
  const f = frameCache.ready && (frameCache[face] || frameCache.neutral);
  if (f) x.drawImage(f[open ? 1 : 0], 0, 0, n, n);
}
function sovPlay(lines, opts) {
  opts = opts || {};
  const tagEl = $('sovTag'), scEl = $('sovScrap');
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
    sov.lines = lines; sov.i = 0; sov.done = res; sov.choice = false;
    $('sovSkip').textContent = 'Skip';
    $('storyOv').hidden = false;
    if (window.PMUSIC) PMUSIC.play('story', { fade: 1.5 });   // 0.9.9 soft music under a story scene
    sovLine();
  });
}
function sovLine() {
  const l = sov.lines[sov.i], whoId = l.who || 'agent';
  const face = PORTRAIT_BOXES[l.face] ? l.face : 'neutral';
  const canMouth = whoId === 'iris' || whoId === 'agent';
  $('storyOv').classList.toggle('sys', whoId === 'pet');
  $('storyOv').classList.toggle('lac', whoId === 'lacuna' || whoId === 'rival');
  $('storyOv').classList.toggle('op', whoId === 'operator');
  $('sovName').textContent = castName(whoId);
  setEmotion(face, 60e3);                     // her big portrait shows the face too
  let tick = 0;                               // letters appear quickly, like the classic games; 4 lines a page
  sovFace(whoId, face, false);
  sovPg.show(storyText(l.text), { voice: window.PSOUND ? PSOUND.voiceFor(whoId) : undefined,   // 0.9.5 chirps
                                   onTick: typing => { if (canMouth) sovFace(whoId, face, typing && (++tick % 4 < 2)); } });
  $('sovNext').textContent = sov.i === sov.lines.length - 1 ? 'Done' : 'Next';
}
function sovNext() {
  if (!sov.lines) return;
  if (sovPg.tap()) return;                    // first tap shows the whole page, then the next page of a long line
  if (++sov.i < sov.lines.length) sovLine(); else sovEnd();
}
function sovEnd() {
  sovPg.stop();
  if (window.PMUSIC) PMUSIC.stop(1.2);
  $('storyOv').classList.remove('sys', 'lac', 'op');
  $('sovTag').hidden = true; $('sovTag').textContent = '';
  $('sovScrap').hidden = true; $('sovScrap').textContent = '';
  const done = sov.done;
  sov.lines = null; sov.done = null;
  setEmotion('neutral', 10);
  if (done) done();
}
$('sovBox').addEventListener('click', e => {
  if (sov.choice) return;                     // the choice buttons have their own handlers
  if (e.target.id === 'sovSkip') sovEnd(); else sovNext();
});
// after a chapter's intro: its fight, Port In or Later (Later: it waits on Main and in Tensor Grid)
function sovChoice(ch) {
  return new Promise(res => {
    sov.choice = true;
    const f = (ch.fights || []).find(x => !(((game || {}).story || {}).won || []).includes(x.id)) || (ch.fights || [])[0];
    const lbl = window.BN_STORY && BN_STORY.chapterLabel ? BN_STORY.chapterLabel(ch.id) : null;
    $('sovTag').textContent = lbl && lbl.text ? lbl.text.toUpperCase() : 'STORY FIGHT';
    $('sovTag').hidden = false;
    $('sovScrap').hidden = true;
    $('sovName').textContent = (lbl ? lbl.shortText : 'CHAPTER ' + ch.id + ': ' + ch.title).toUpperCase();
    sovPg.show('The fight is in the ' + (f ? LIVE.areaName(f.area) : 'Tensor Grid') +
               '. Port In now, or Later: it waits on Main and in Tensor Grid.', { instant: true });
    sovFace('agent', 'neutral', false);
    $('sovSkip').textContent = 'Later'; $('sovNext').textContent = 'Port In';
    $('sovSkip').onclick = () => { $('sovSkip').onclick = $('sovNext').onclick = null; $('sovTag').hidden = true; sov.choice = false; res(); };
    $('sovNext').onclick = () => { location.href = 'tensorgrid.html?story=1'; };
  });
}
// the PET lights up for a moment before a chapter or a big moment
function incoming() {
  qv.classList.add('incoming');
  gameToast('INCOMING TRANSMISSION');
  setEmotion('surprised', 1600); blip(740, 0.06); setTimeout(() => blip(990, 0.06), 160);
  return new Promise(res => setTimeout(() => { qv.classList.remove('incoming'); res(); }, 1600));
}
async function overlay(lines, opts) {         // play a scene in the box, then close it
  await sovPlay(lines, opts);
  $('storyOv').hidden = true;
}
// Is a story moment due? events: what just happened (bn_story.js beats), gap: days away before this open.
// bigOnly: only a chapter arriving, a closing scene or a big beat. Returns true when something was shown.
async function storyTick(events, gap, bigOnly) {
  if (!LIVE || !gameOk() || !game || talkBlocked()) return false;
  let m = null;
  for (const ev of (events && events.length ? events : [null])) {
    m = LIVE.due(game, { page: 'talk', event: ev, gap, overlayOk: !overlayUsed() });
    if (m) break;
  }
  if (!m || (bigOnly && !(m.kind === 'arrive' || m.kind === 'outro' || (m.kind === 'beat' && m.beat.show === 'scene')))) return false;
  storyBusy = true;
  try {
    const lblOf = ch => (window.BN_STORY && BN_STORY.chapterLabel ? BN_STORY.chapterLabel(ch.id) : null);
    if (m.kind === 'outro') {                 // the closing scene of the chapter you just finished in Battle Net
      const d = await gameCall({ op: 'story', outro: m.ch.id, scene: m.ch.outro });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      const l = lblOf(m.ch);
      useOverlay(); await incoming(); await overlay(m.ch.scenes[m.ch.outro], { tag: (l ? l.text : 'CHAPTER ' + m.ch.id).toUpperCase() + ' · CLOSING' });
    } else if (m.kind === 'arrive') {         // a chapter arrives by itself: intro, then its fight (Port In / Later)
      const d = await gameCall({ op: 'story', arrive: m.ch.id, intro: m.ch.intro });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      const l = lblOf(m.ch);
      useOverlay(); await incoming(); await sovPlay(m.ch.scenes[m.ch.intro], { tag: (l ? l.text : 'CHAPTER ' + m.ch.id).toUpperCase() });
      await sovChoice(m.ch);
      $('storyOv').hidden = true;
    } else if (m.kind === 'beat') {
      const d = await gameCall({ op: 'story', beat: m.beat.id });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      if (m.beat.show === 'scene') { useOverlay(); await incoming(); await overlay(m.beat.lines, { tag: m.beat.title || 'INTERMISSION · STORY' }); }
      else storyBubble(m.beat.lines);
    } else if (m.kind === 'nag') {            // a story fight left for Later: mentioned again, once a day at most
      const d = await gameCall({ op: 'story', nag: true });
      if (!d || !d.claimed || !(await untilFree())) return !!(d && d.claimed);
      const l = LIVE.pick(BN_STORY.nags, 'nag'), pl = lblOf(m.ch);
      if (l) storyBubble([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { area: LIVE.areaName(m.fight.area), ch: m.ch.id, part: pl ? pl.shortText : 'Part ' + m.ch.id }) }]);
    }
    return true;
  } finally { storyBusy = false; }
}
// Back from a fight: play a Portrait Intermission when a milestone beat or new Scrap dropped!
async function fightReaction() {
  const f = LIVE && game && game.story && game.story.last_fight;
  if (!f || talkBlocked()) return false;
  storyBusy = true;
  try {
    const d = await gameCall({ op: 'story', react: true });
    if (!d || !d.claimed || !d.fight || !(await untilFree())) return false;
    const r = d.fight, sc = r.scrap ? LIVE.scrap(r.scrap) : null;
    const extra = sc ? 'Scrap: \\'' + sc.text + '\\' (in the Case file on Main)' : '';
    let alreadyScrap = false;
    try { alreadyScrap = !!sc && sessionStorage.getItem('pet_scrap_seen') === sc.id; } catch (e) {}
    if (sc) { try { sessionStorage.setItem('pet_scrap_seen', sc.id); } catch (e) {} }
    for (const ev of [sc ? 'scrap' : null, r.level_up ? 'levelup' : null, r.result === 'win' ? 'win' : null]) {
      if (!ev) continue;
      const b = LIVE.nextBeat(game, { page: 'talk', event: ev, overlayOk: !overlayUsed() });
      if (b) {
        const c = await gameCall({ op: 'story', beat: b.id });
        if (c && c.claimed) {
          if (b.show === 'scene') {
            useOverlay(); await incoming();
            await overlay(b.lines, { tag: b.title || 'INTERMISSION · STORY', scrap: sc });
          } else {
            storyBubble(b.lines, 'STORY', extra);
          }
          return true;
        }
      }
    }
    if (sc && !alreadyScrap && LIVE.scrapIntermission) {
      const sl = LIVE.scrapIntermission(sc.id);
      if (sl && sl.length && !overlayUsed()) {
        useOverlay(); await incoming();
        await overlay(sl, { tag: 'INTERMISSION · FRACTURED REMINDER', scrap: sc });
        return true;
      }
    }
    const kind = sc ? 'scrap' : r.level_up ? 'levelup' : r.result;
    const l = LIVE.pick((BN_STORY.reactions || {})[kind], 'react_' + kind);
    if (!l) return false;
    storyBubble([{ who: 'iris', face: l.face, text: LIVE.fill(l.text, { level: r.level_up }) }], 'TENSOR GRID', extra);
    return true;
  } finally { storyBusy = false; }
}'''

    # Fix exact backslash in old_js line 3395
    old_js = old_js.replace("'Scrap: \\'' + sc.text + '\\' (in the Case file on Main)'", "'Scrap: \\'' + sc.text + '\\' (in the Case file on Main)'")
    # Wait: in python regular string literal above, \' became ', so let's replace with \\' in old_js explicitly:
    old_js = old_js.replace("const extra = sc ? 'Scrap: '' + sc.text + '' (in the Case file on Main)' : '';",
                            "const extra = sc ? 'Scrap: \\'' + sc.text + '\\' (in the Case file on Main)' : '';")

    s = must_replace(s, old_js, new_js, 'pulse.html story JS')

    s_lf = s.replace('\r\n', '\n')
    with open('pulse.html', 'wb') as f:
        f.write(s_lf.encode('utf-8'))
    print("SUCCESS: pulse.html updated cleanly.")

if __name__ == '__main__':
    main()
