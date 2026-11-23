import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';

const storyCode = fs.readFileSync('bn_story.js', 'utf8');
const logCode = fs.readFileSync('story_log.js', 'utf8');

const sandbox = {
  window: {},
  location: { origin: 'http://127.0.0.1' },
  document: { head: { appendChild() {} }, createElement: () => ({}), body: { appendChild() {} }, addEventListener() {} },
  localStorage: { getItem: () => null, setItem: () => {} },
  fetch: async () => ({ ok: false, json: async () => ({}) }),
  console
};
sandbox.window = sandbox;
vm.createContext(sandbox);
vm.runInContext(storyCode + '\nwindow.BN_STORY = BN_STORY;', sandbox);
vm.runInContext(logCode, sandbox);

const S = sandbox.BN_STORY;
const STORYLOG = sandbox.STORYLOG;

assert(S && Array.isArray(S.chapters) && S.chapters.length === 6, 'Expected 6 parts in chapters');
const validFaces = new Set(S.faces);
const validWho = new Set(Object.keys(S.cast));
assert(validWho.has('iris') && validWho.has('agent') && validWho.has('operator') && validWho.has('pet') && validWho.has('lacuna') && validWho.has('rival'), 'Missing cast keys');

function checkLines(list, label) {
  assert(Array.isArray(list) && list.length > 0, `Empty line list: ${label}`);
  list.forEach((l, i) => {
    assert(validWho.has(l.who), `Invalid who "${l.who}" in ${label}[${i}]`);
    assert(validFaces.has(l.face), `Invalid face "${l.face}" in ${label}[${i}]`);
    assert(typeof l.text === 'string' && l.text.length > 0 && l.text.length <= 110,
      `Line length out of range (${(l.text || '').length}) in ${label}[${i}]: ${l.text}`);
    assert(!/\b(jack in|netnavi|zenny|buster|battle net)\b/i.test(l.text),
      `Banned term found in ${label}[${i}]: ${l.text}`);
  });
}

// 1. Check introIntermission
checkLines(S.introIntermission, 'introIntermission');

// 2. Check all 6 chapters' scenes & chapterLabel(1..6)
for (const ch of S.chapters) {
  const lbl = S.chapterLabel(ch.id);
  assert.equal(lbl.num, 1, `Part ${ch.id} should map to Chapter 1`);
  assert.equal(lbl.part, ch.id, `Part ${ch.id} part index`);
  assert.equal(lbl.of, 6, 'Book 1 should have 6 parts');
  assert(lbl.text.includes('Chapter 1: LACUNA CORE'), `Unexpected label: ${lbl.text}`);
  assert(lbl.shortText.startsWith(`Part ${ch.id} of 6:`), `Unexpected shortText: ${lbl.shortText}`);
  for (const [k, lines] of Object.entries(ch.scenes || {})) {
    checkLines(lines, `ch${ch.id}.${k}`);
  }
}

// 3. Check Chapter 5 stage cues & s21 fight mapping
const c5win1 = S.chapters[4].scenes.c5_win1;
assert.equal(c5win1[0].action, 'spawn_lacuna', 'c5_win1[0] needs spawn_lacuna');
assert.equal(c5win1[4].action, 'agent_walk', 'c5_win1[4] needs agent_walk');
assert.equal(c5win1[7].action, 'paper_fall', 'c5_win1[7] needs paper_fall');
const s21 = S.scraps.find(x => x.id === 's21');
assert.equal(s21.fight, 'c5_f1', 's21 must bind to c5_f1');

// 4. Check all 13 random-drop scraps have scrapIntermissions
const randomScraps = S.scraps.filter(x => !x.fight).map(x => x.id);
assert.equal(randomScraps.length, 13, 'Expected 13 random scraps');
for (const id of randomScraps) {
  assert(S.scrapIntermissions[id], `Missing scrapIntermission for ${id}`);
  checkLines(S.scrapIntermissions[id], `scrapIntermissions.${id}`);
  assert(S.live.scrapIntermission(id) === S.scrapIntermissions[id], `live.scrapIntermission mismatch for ${id}`);
}
checkLines(S.scrapFallback, 'scrapFallback');

// 5. Check all beats b01..b30
assert(S.beats.length >= 30, 'Expected at least 30 beats including b30');
for (const b of S.beats) {
  checkLines(b.lines, `beat.${b.id}`);
}
const b30 = S.beats.find(b => b.id === 'b30');
assert(b30 && b30.show === 'scene', 'b30 Rogue Signal should be a scene Intermission');

// 6. Verify due() triggers b01 as a scene right after Part 1
const gAfterPart1 = {
  level: 1,
  setup_done: true,
  operator: 'Tester',
  totals: { todo: 0, remind: 0, encounter: 0, log: 0 },
  story: { done: [1], won: ['c1_f1'], seen: [], arrived: [1], scraps: ['s01'], beats: [], open_days: 1 }
};
const dueAfterPart1 = S.live.due(gAfterPart1, { page: 'home', event: null, gap: 0, overlayOk: true });
assert(dueAfterPart1 && dueAfterPart1.kind === 'beat' && dueAfterPart1.beat.id === 'b01' && dueAfterPart1.beat.show === 'scene',
  'Expected b01 scene due right after Part 1');

// 7. Verify story_log.js speaker separation & entries (when loaded via STORYLOG if exposed, else check scenes text)
assert(storyCode.includes('introIntermission'), 'bn_story has introIntermission');
assert(logCode.includes("if (who === 'iris') return 'IRIS';"), 'story_log maps iris -> IRIS');
assert(logCode.includes("if (who === 'agent') return v.agent.toUpperCase();"), 'story_log maps agent -> {agent}');
assert(logCode.includes("group: 'Decoded scraps'"), 'story_log includes Decoded scraps group');

console.log('ALL ASSERTIONS PASSED:', {
  chapters: S.chapters.length,
  scrapsTotal: S.scraps.length,
  scrapIntermissions: randomScraps.length,
  beats: S.beats.length
});
