#!/usr/bin/env python3
"""PULSE bridge: long-term memory, Obsidian notes and optional web search.
Runs in Termux with the Python standard library only. Listens on localhost:5100.

Two roles, chosen with the PULSE_ROLE setting (environment variable):
  phone  (default) - everything, exactly as before. Used by start.sh in Termux.
  server           - the home-server part (memory, notes, recall, persona, vault, web search).
                     The PHONE-ONLY routes (/reminder, /reminders, /calendar) are switched off,
                     because they need Android (termux-notification, am, pm).
Other settings (all optional, the phone needs none of them):
  PULSE_BIND   address to listen on. Default 127.0.0.1 (this device only).
               The home server uses 0.0.0.0 together with PULSE_ALLOW and the firewall.
  PULSE_ALLOW  comma-separated list of networks allowed to connect, for example
               "127.0.0.1/32,192.168.100.0/24,100.79.146.127/32". Others get 403.
               Empty = no check (the phone, where only localhost can reach it anyway).
  PULSE_BRIDGE_PORT  port to listen on. Default 5100 (tests use a port above 8800).
  PULSE_AVATAR       folder for the settings outside the vault (default ~/avatar).
  PULSE_DB           the database file. Default <vault>/PULSE/pulse.db (~/avatar/pulse.db without a vault).

Storage (2026-11-15): everything the bridge keeps is in one SQLite file, pulse.db (see store.py, which must sit
next to this file). On the first start without pulse.db, the old vault files (Memory.md, Profile.md, To-do.md,
Reminders.md, Daily/, Ideas.md, Health.md, Documents/, Feedback/, Game.json, every other note) and the persona
files are copied in once. The files themselves are only read, never changed or deleted.

New routes for the Agent page (all JSON; the old routes keep their paths and answers):
  GET  /notes?kind=&tag=&limit=50&offset=0&trash=0  notes, newest first: {items: [{id, title, kind, tags, path,
                                                    created, updated, deleted, preview, size}], total, limit, offset}
  GET  /notes/get?id=N  or  ?title=T             one note: {note: {id, title, kind, tags, path, created, updated,
                                                    deleted, body, links: [title], backlinks: [{id, title}]}}
  POST /notes/save {id?, title, body, tags?, kind?}   create (no id) or update; [[links]] parsed: {ok, note}
  POST /notes/delete {id, restore?}               to the trash (restore: true takes it out again): {ok}
  GET  /notes/find?q=&limit=20&kind=             full-text search: {results: [{id, title, kind, tags, path,
                                                    created, updated, deleted, snippet, rank}], fts: true|false}
                                                    (snippet marks the hits with [ and ])
  GET  /memory/list                               {items: [{id, day, text, note_id, note_title, created, updated}]}
  POST /memory/add {text, day?, note_id?}         {ok, item}
  POST /memory/edit {id, text?, day?, note_id?}   {ok, item}   (note_id null unlinks the source note)
  POST /memory/delete {id}                        {ok}   (kept in the database as deleted, not shown again)
  POST /export {}                                 every note as .md with front matter (title, kind, tags, created,
                                                    updated, path) into <vault>/Export-YYYY-MM-DD-HHMM/: {ok, folder, notes}
  POST /import {folder}                           read .md files from that folder (same format, or plain Obsidian
                                                    notes) into notes: {ok, created, updated, unchanged, skipped, files}
  GET  /db/status                                 {db, schema, fts, journal, counts, imports: [last import_log rows]}"""
import os, re, sys, json, html, datetime, threading, subprocess, urllib.request, urllib.parse, ipaddress, random, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import store as pulse_store

HOME = os.path.expanduser('~')
VAULT = os.path.expanduser(os.environ.get('PULSE_VAULT', '~/storage/shared/Documents/PulseVault'))
AVATAR = os.path.expanduser(os.environ.get('PULSE_AVATAR', '') or os.path.join(HOME, 'avatar'))
SETTINGS_FILE = os.path.join(AVATAR, 'bridge_settings.json')
FALLBACK_MEMORY = os.path.join(AVATAR, 'memory.md')
PORT = int(os.environ.get('PULSE_BRIDGE_PORT', '') or 5100)
ROLE = os.environ.get('PULSE_ROLE', 'phone').strip().lower()
BIND = os.environ.get('PULSE_BIND', '127.0.0.1').strip()
ALLOW = [ipaddress.ip_network(n.strip(), strict=False)
         for n in os.environ.get('PULSE_ALLOW', '').split(',') if n.strip()]
PHONE_ONLY = ('/reminder', '/reminders', '/calendar')   # need Android, never run on the server


def client_allowed(addr):
    """True if the caller's address is in PULSE_ALLOW (or no list is set)."""
    if not ALLOW:
        return True
    try:
        ip = ipaddress.ip_address(addr)
        if ip.version == 6 and ip.ipv4_mapped:
            ip = ip.ipv4_mapped
        return any(ip in n for n in ALLOW)
    except ValueError:
        return False
UA = 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36'


def load_settings():
    try:
        with open(SETTINGS_FILE, encoding='utf-8') as f:
            s = json.load(f)
            return {'web': bool(s.get('web', False)), 'calendar': s.get('calendar', '')}
    except Exception:
        return {'web': False, 'calendar': ''}   # web search is OFF until you turn it on


def save_settings():
    try:
        os.makedirs(os.path.dirname(SETTINGS_FILE), exist_ok=True)
        with open(SETTINGS_FILE, 'w', encoding='utf-8') as f:
            json.dump(settings, f)
    except Exception:
        pass


settings = load_settings()


def vault_ok():
    return os.path.isdir(VAULT)


def pulse_dir():
    d = os.path.join(VAULT, 'PULSE')
    os.makedirs(d, exist_ok=True)
    return d


# ---------- the database (store.py): opened on first use; the first start copies the old files in ----------
_STORE, _STORE_LOCK = None, threading.Lock()


def db_path():
    p = os.environ.get('PULSE_DB', '').strip()
    if p:
        return os.path.expanduser(p)
    return os.path.join(pulse_dir(), 'pulse.db') if vault_ok() else os.path.join(AVATAR, 'pulse.db')


def db():
    global _STORE
    if _STORE is None:
        with _STORE_LOCK:
            if _STORE is None:
                st = pulse_store.Store(db_path())
                if not st.initial_done():           # once: copy the old vault files in (they are only read)
                    pulse_store.import_initial(st, VAULT, vault_ok(), FALLBACK_MEMORY,
                                               {'personas': PERSONAS_FILE, 'persona': PERSONA_FILE})
                _STORE = st
    return _STORE


def memory_path():
    # Memory lives in the database now (pulse.db); this is only shown as "where it is kept"
    return db_path()


def fact_line(f):
    return '- %s: %s' % (f['day'], f['text']) if f['day'] else '- ' + f['text']


def read_memory(max_lines=40):
    return '\n'.join(fact_line(f) for f in db().facts()[-max_lines:])


def profile_note():
    r = db().q1("SELECT body FROM notes WHERE kind = 'profile' AND deleted = 0 ORDER BY id LIMIT 1")
    return r[0] if r else None


def profile_for(q, max_topics=2):
    """Your profile (the 'profile' note, imported from PULSE/Profile.md): the Core section always, plus the sections
    whose Keywords match the question. Returns {'core': text, 'topics': [{'title', 'text'}]}. Empty if there is none."""
    body = profile_note()
    if body is None:
        return {'core': '', 'topics': []}
    parts = re.split(r'(?m)^## +', body)[1:]          # each part: "Title\nlines..."
    ql = (q or '').lower()
    core, hits = '', []
    for part in parts:
        title, _, body = part.partition('\n')
        keys, lines = [], []
        for l in body.splitlines():
            if l.lower().startswith('keywords:'):
                keys = [k.strip().lower() for k in l.split(':', 1)[1].split(',') if k.strip()]
            elif l.strip().startswith('- '):
                lines.append(l.strip())
        text = '\n'.join(lines)
        if title.strip().lower() == 'core':
            core = text[:900]
            continue
        # a keyword counts when a word in the question starts with it ("cook" matches "cooking")
        n = sum(1 for k in keys if re.search(r'\b' + re.escape(k), ql))
        if n and text:
            hits.append((n, title.strip(), text[:1100]))
    hits.sort(key=lambda h: -h[0])
    return {'core': core, 'topics': [{'title': t, 'text': x} for _, t, x in hits[:max_topics]]}


def memory_texts():
    """Every memory fact without its date, oldest first: [(fact id, text)]."""
    return [(f['id'], f['text']) for f in db().facts()]


def forget_memory(text, dry=False):
    """Remove one memory fact: 'last' = the newest one, otherwise the one sharing the most words with text.
    Returns the removed text, or None. dry=True only finds it (so the page can ask you first)."""
    items = memory_texts()
    if not items:
        return None
    if text == 'last':
        i, gone = items[-1]
    else:
        want = {w for w in re.findall(r'\w+', text.lower()) if len(w) > 2 and w not in ('the', 'user', 'that', 'about', 'and')}
        best, score = None, 0
        for i2, t in items:
            s = len(want & set(re.findall(r'\w+', t.lower())))
            if s > score:
                best, score = (i2, t), s
        if not best:
            return None
        i, gone = best
    if dry:
        return gone
    db().fact_delete(i)
    return gone


def add_memory(text, note_id=None):
    # the same fact again (for example "I live in KL" said twice): keep just one copy
    clean = text.strip().replace('\n', ' ')
    if any(t == clean for _, t in memory_texts()):
        return None
    return db().fact_add(clean, note_id=note_id)


def note_rel(n):
    """Where a note is shown as living (its old vault path, or a made-up one in PULSE/Notes)."""
    return n['path'] or 'PULSE/Notes/%s.md' % n['title']


def save_note(title, text):
    if not vault_ok():
        raise RuntimeError('Vault folder not found: ' + VAULT)
    safe = re.sub(r'[^\w \-]', '', title).strip()[:60] or 'Note'
    rel = 'PULSE/Notes/%s.md' % safe
    stamp = datetime.datetime.now().strftime('%Y-%m-%d %H:%M')
    st = db()
    with st.tx():
        row = st.note_row(path=rel)
        add = '\n## %s\n%s\n' % (stamp, text.strip())
        if row:
            st.note_save(id=row['id'], body=row['body'] + add)
        else:
            st.note_save(title=safe, body=add, kind='note', path=rel, unique=True)
    return os.path.join('PULSE', 'Notes', safe + '.md')


# ---------- to-do list (table todos; was vault/PULSE/To-do.md) ----------
STOP_WORDS = {'the', 'and', 'for', 'with', 'my', 'from', 'off', 'list', 'todo', 'to-do'}


def todo_rows():
    return db().q('SELECT * FROM todos ORDER BY id')


def todo_text(r):
    return '%s (done %s)' % (r['text'], r['done_day']) if r['done'] and r['done_day'] else r['text']


def todo_items():
    """Open items first, then the 5 most recently finished ones."""
    open_, done = [], []
    for r in todo_rows():
        (done if r['done'] else open_).append(todo_text(r))
    return {'open': open_, 'done': done[-5:]}


def todo_find(rows, text):
    """The open row that best matches the words in text (or its number in the list), else None."""
    open_rows = [r for r in rows if not r['done']]
    t = text.strip().lower()
    if t.isdigit() and 1 <= int(t) <= len(open_rows):
        return open_rows[int(t) - 1]
    want = {w for w in re.findall(r'\w+', t) if len(w) > 2 and w not in STOP_WORDS}
    best, best_score = None, 0
    for r in open_rows:
        item = r['text'].lower()
        score = (10 if t and t in item else 0) + len(want & set(re.findall(r'\w+', item)))
        if score > best_score:
            best, best_score = r, score
    return best


def todo_change(action, text):
    text = text.strip().replace('\n', ' ')
    st = db()
    with st.tx() as c:
        if action == 'add':
            c.execute('INSERT INTO todos (text, created) VALUES (?, ?)', (text, pulse_store.now_iso()))
            return {'ok': True, 'item': text}
        r = todo_find(todo_rows(), text)
        if r is None:
            return {'ok': False, 'error': 'No matching item on the list.'}
        if action == 'done':
            c.execute('UPDATE todos SET done = 1, done_day = ? WHERE id = ?', (datetime.date.today().isoformat(), r['id']))
        else:                                   # remove
            c.execute('DELETE FROM todos WHERE id = ?', (r['id'],))
        return {'ok': True, 'item': r['text']}


# ---------- reminders and timers (table reminders; was vault/PULSE/Reminders.md, works on the PC server) ----------
# 'at' is the exact time in milliseconds (from the phone's clock).
def rem_items():
    return [{'id': r['id'], 'at': r['at'], 'text': r['text'], 'done': bool(r['done']), 'kind': r['kind']}
            for r in db().q('SELECT * FROM reminders ORDER BY rowid')]


def rem_change(action, b):
    st = db()
    with st.tx() as c:
        if action == 'add':
            at = int(b.get('at', 0))
            text = str(b.get('text', '')).strip().replace('\n', ' ')[:200] or 'Reminder'
            kind = 'timer' if b.get('kind') == 'timer' else 'reminder'
            rid = format(int(datetime.datetime.now().timestamp() * 1000) % 36 ** 6, 'x')
            while c.execute('SELECT 1 FROM reminders WHERE id = ?', (rid,)).fetchone():
                rid = format(random.randrange(36 ** 6), 'x')
            c.execute('INSERT INTO reminders (id, at, text, kind, created) VALUES (?,?,?,?,?)',
                      (rid, at, text, kind, pulse_store.now_iso()))
            return {'ok': True, 'id': rid}
        rid = str(b.get('id', ''))
        # done or cancelled: ticked, kept for your record
        if c.execute('UPDATE reminders SET done = 1 WHERE id = ?', (rid,)).rowcount:
            return {'ok': True}
    return {'ok': False, 'error': 'No such reminder.'}


# ---------- documents (originals in vault/PULSE/Documents/files, the text as a 'doc' note) ----------
# You upload a PDF or a photo of a document. The original is kept in PULSE/Documents/files, the words are read
# on this PC with Windows' own PDF reader + text recognition (server/docread.ps1), and saved as a note of kind
# 'doc' (shown as PULSE/Documents/<title>.md), so notes search can find it later. Nothing is sent anywhere.
DOC_MAX = 25 * 1024 * 1024            # 25 MB
DOC_TYPES = {'.pdf', '.png', '.jpg', '.jpeg', '.webp', '.bmp', '.gif', '.tif', '.tiff', '.txt', '.md'}
DOCREAD = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'server', 'docread.ps1')


def doc_save(name, data):
    base, ext = os.path.splitext(os.path.basename(name or 'document'))
    ext = ext.lower()
    if ext not in DOC_TYPES:
        raise ValueError('Send a PDF, a photo (JPG/PNG) or a text file.')
    title = re.sub(r'[^\w \-]', ' ', base).strip()[:60] or 'Document'
    title = re.sub(r'\s+', ' ', title)
    folder = os.path.join(pulse_dir(), 'Documents')
    files = os.path.join(folder, 'files')
    os.makedirs(files, exist_ok=True)
    stamp = datetime.date.today().isoformat()
    fname = '%s %s%s' % (stamp, title, ext)
    path = os.path.join(files, fname)
    with open(path, 'wb') as f:
        f.write(data)
    # read the words
    if ext in ('.txt', '.md'):
        pages, err = [data.decode('utf-8', 'replace')], ''
    else:
        r = subprocess.run(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', DOCREAD, '-Path', path],
                           capture_output=True, timeout=300, creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        try:
            res = json.loads(r.stdout.decode('utf-8', 'replace').strip() or '{}')
        except Exception:
            res = {'pages': [], 'error': (r.stderr or b'').decode('utf-8', 'replace')[:300] or 'Could not read the file.'}
        pages = res.get('pages') or []
        if isinstance(pages, str):
            pages = [pages]
        err = res.get('error') or ''
    text = '\n\n'.join(('--- page %d ---\n' % (i + 1) if len(pages) > 1 else '') + p.strip() for i, p in enumerate(pages)).strip()
    note_title = '%s %s' % (stamp, title)
    rel = 'PULSE/Documents/%s.md' % note_title
    body = ('# %s\n\nAdded %s from your phone. Original: [[files/%s]]\n\n## Summary\n\n(IRIS adds a summary here.)\n\n## Text\n\n%s\n'
            % (title, stamp, fname, text or '(no readable text found)'))
    st = db()
    with st.tx() as c:
        row = st.note_row(path=rel)               # the same file sent again on the same day: replaced, as before
        n = st.note_save(id=row['id'], body=body) if row else st.note_save(title=note_title, body=body, kind='doc',
                                                                             path=rel, unique=True)
        c.execute('DELETE FROM docs WHERE note_id = ?', (n['id'],))
        c.execute('INSERT INTO docs (note_id, title, file, pages, summary, created) VALUES (?,?,?,?,?,?)',
                  (n['id'], n['title'], 'PULSE/Documents/files/' + fname, len(pages), '', pulse_store.now_iso()))
    return {'ok': bool(text), 'title': title, 'note': rel,
            'file': os.path.relpath(path, VAULT).replace(os.sep, '/'), 'pages': len(pages), 'text': text[:40000],
            'error': err if not text else ''}


def doc_summary(note_rel_path, summary):
    """Put IRIS's summary into the document's note (replaces the placeholder)."""
    rel = os.path.normpath(note_rel_path or '.').replace(os.sep, '/')
    st = db()
    row = st.note_row(path=rel) if rel.startswith('PULSE/Documents/') else None
    if not row or row['kind'] != 'doc' or row['deleted']:
        raise ValueError('No such document.')
    s = re.sub(r'(## Summary\n\n)(.*?)(\n\n## Text)', lambda m: m.group(1) + summary.strip() + m.group(3), row['body'],
               count=1, flags=re.S)
    with st.tx() as c:
        st.note_save(id=row['id'], body=s)
        c.execute('UPDATE docs SET summary = ? WHERE note_id = ?', (summary.strip(), row['id']))
    return {'ok': True}


# ---------- feedback: your ratings teach her (table feedback; was vault/PULSE/Feedback/feedback.jsonl) ----------
# Not retraining the model (this PC can't): your ratings become lessons, corrections and liked examples
# that are put in front of her before she answers. One row per rating, plain JSON, kept on this PC.
FB_REASONS = {
    'too_long': 'Keep answers shorter and to the point.',
    'too_short': 'When the user asks something real, give a bit more detail.',
    'wrong': 'Double-check facts and numbers before answering; if unsure, say so.',
    'made_up': 'Never invent facts, numbers, dates or actions. If you do not know, say you do not know.',
    'off_topic': 'Answer exactly what was asked. Do not bring in unrelated topics or documents.',
    'tone': 'Be plain and kind: less teasing, fewer pet names like "boss".',
}
FB_STOP = {'what', 'when', 'where', 'which', 'with', 'that', 'this', 'have', 'from', 'about', 'your', 'should', 'would',
           'could', 'there', 'they', 'them', 'then', 'than', 'will', 'just', 'like', 'know', 'tell', 'does', 'into', 'iris'}


def fb_rows():
    return [(r['id'], json.loads(r['data'])) for r in db().q('SELECT id, data FROM feedback ORDER BY id')]


def fb_all():
    return [d for _, d in fb_rows()]


def fb_add(b):
    item = {'t': datetime.datetime.now().isoformat(timespec='seconds'),
            'q': str(b.get('q', ''))[:600], 'a': str(b.get('a', ''))[:1500],
            'rating': 1 if int(b.get('rating', 0) or 0) > 0 else -1,
            'reasons': [r for r in (b.get('reasons') or []) if r in FB_REASONS],
            'fix': str(b.get('fix', ''))[:800], 'persona': str(b.get('persona', ''))[:20]}
    st = db()
    with st.tx() as c:
        if b.get('update'):                         # add reasons / a correction to the latest rating of the same answer
            for fid, it in reversed(fb_rows()):
                if it.get('q') == item['q'] and str(it.get('a', ''))[:200] == item['a'][:200]:
                    it['reasons'] = sorted(set(it.get('reasons', [])) | set(item['reasons']))
                    if item['fix']:
                        it['fix'] = item['fix']
                    c.execute('UPDATE feedback SET data = ? WHERE id = ?', (json.dumps(it, ensure_ascii=False), fid))
                    return {'ok': True, 'updated': True}
        c.execute('INSERT INTO feedback (data) VALUES (?)', (json.dumps(item, ensure_ascii=False),))
    return {'ok': True}


def fb_words(s):
    return {w for w in re.findall(r'[a-z0-9]+', s.lower()) if len(w) > 3 and w not in FB_STOP}


def fb_for(q, persona=''):
    """What she should know before answering q: lessons, corrections and liked answers."""
    items = [i for i in fb_all() if not persona or not i.get('persona') or i['persona'] == persona]
    recent_bad = [i for i in items if i['rating'] < 0][-60:]
    counts = {}
    for i in recent_bad:
        for r in i.get('reasons', []):
            counts[r] = counts.get(r, 0) + 1
    # a complaint counts once it happened twice ("made it up" and "wrong" count at once)
    lessons = [FB_REASONS[r] for r, n in sorted(counts.items(), key=lambda x: -x[1]) if (n >= 2 or r in ('made_up', 'wrong')) and r in FB_REASONS][:4]
    want = fb_words(q)
    def score(i):
        return len(want & fb_words(i['q']))
    fixes = sorted([i for i in items if i.get('fix') and score(i) >= 2], key=lambda i: (-score(i), i['t']))[:2]
    liked = sorted([i for i in items if i['rating'] > 0 and score(i) >= 2], key=lambda i: (-score(i), i['t']))[:2]
    return {'lessons': lessons,
            'fixes': [{'q': i['q'][:200], 'fix': i['fix'][:400]} for i in fixes],
            'liked': [{'q': i['q'][:200], 'a': i['a'][:350]} for i in liked],
            'total': len(items), 'good': sum(1 for i in items if i['rating'] > 0)}


# ---------- day log (table day_logs; was vault/PULSE/Daily/YYYY-MM-DD.md) ----------
def log_add(text):
    now = datetime.datetime.now()
    with db().tx() as c:
        c.execute('INSERT INTO day_logs (day, time, text) VALUES (?,?,?)',
                  (now.date().isoformat(), now.strftime('%H:%M'), text.strip().replace('\n', ' ')))
    return os.path.join('PULSE', 'Daily', now.date().isoformat() + '.md')


def log_read(day):
    return [('%s %s' % (r['time'], r['text'])) if r['time'] else r['text']
            for r in db().q('SELECT time, text FROM day_logs WHERE day = ? ORDER BY id', (day.isoformat(),))]


# ---------- ideas (table ideas); was PULSE/Ideas.md ----------
# 2026-11-20: the /health routes (GET and POST) and their storage code (HEALTH_UNITS, health_latest, health_add) are
# removed: this server no longer accepts or reads back health readings. Rows saved before stay in the health table,
# untouched. 0.9.15 (Phase 3A): they are no longer read at all (no Health.md in /vault or the notes search).


def ideas_add(topic, text):
    with db().tx() as c:
        c.execute('INSERT INTO ideas (day, topic, text) VALUES (?,?,?)',
                  (datetime.date.today().isoformat(), topic.strip().replace('\n', ' ')[:120], text.strip()))
    return os.path.join('PULSE', 'Ideas.md')


def ideas_text():
    """The ideas as the old Ideas.md looked ('' when there are none)."""
    rows = db().q('SELECT * FROM ideas ORDER BY id')
    if not rows:
        return ''
    return ('# Ideas\n\nIdeas you chose to keep. IRIS adds to this; edit freely.\n\n' +
            ''.join('## %s · %s\n%s\n\n' % (r['day'], r['topic'], r['text']) for r in rows))


def recent_notes(hours=48, limit=5):
    """Notes you changed lately (not PULSE's own files)."""
    cutoff = datetime.datetime.fromtimestamp(datetime.datetime.now().timestamp() - hours * 3600).isoformat(timespec='seconds')
    out = []
    for r in db().q("SELECT title, path, updated FROM notes WHERE deleted = 0 AND kind != 'profile' AND updated >= ? "
                    "ORDER BY updated DESC, id DESC", (cutoff,)):
        if re.match(r'^PULSE/[^/]+$', r['path'] or ''):  # PULSE's own top-level files did not count before either
            continue
        out.append({'title': r['title'], 'changed': datetime.datetime.fromisoformat(r['updated']).strftime('%a %H:%M')})
        if len(out) >= limit:
            break
    return out


def search_notes(query, limit=5):
    """Notes (full-text index), ideas and day logs that match the words, best first:
    [{title, path, snippet, score}] like the old vault search."""
    words = [w for w in re.findall(r'\w+', query.lower()) if len(w) > 2]
    if not words or not vault_ok():
        return []
    st = db()
    cands = [(r['title'], note_rel(r), r['body']) for r in st.note_candidates(words, limit=60)]
    like = ' OR '.join(['text LIKE ?'] * len(words))
    args = ['%' + w + '%' for w in words]
    if st.q1('SELECT 1 FROM ideas WHERE ' + like.replace('text', 'topic || text') + ' LIMIT 1', args):
        cands.append(('Ideas', 'PULSE/Ideas.md', ideas_text()))
    for title, rel, make in (('To-do', 'PULSE/To-do.md', todo_file_text), ('Reminders', 'PULSE/Reminders.md', rem_file_text)):
        text = make()
        if text and any(w in text.lower() for w in words):
            cands.append((title, rel, text))
    for (day,) in st.q('SELECT DISTINCT day FROM day_logs WHERE ' + like + ' ORDER BY day DESC LIMIT 20', args):
        lines = log_read(datetime.date.fromisoformat(day))
        cands.append((day, 'PULSE/Daily/%s.md' % day, '# %s\n\n' % day + ''.join('- %s\n' % l for l in lines)))
    hits = []
    for title, path, text in cands:
        low = text.lower()
        score = sum(low.count(w) for w in words) + 3 * sum(1 for w in words if w in title.lower())
        if score <= 0:
            continue
        pos = min([low.find(w) for w in words if low.find(w) >= 0] or [0])
        start = max(0, pos - 80)
        snippet = re.sub(r'\s+', ' ', text[start:start + 320]).strip()
        hits.append({'title': title, 'path': path.replace('/', os.sep), 'snippet': snippet, 'score': score})
    hits.sort(key=lambda h: -h['score'])
    return hits[:limit]


def todo_file_text():
    rows = todo_rows()
    return ('# To-do\n\n' + ''.join('- [%s] %s\n' % ('x' if r['done'] else ' ', todo_text(r)) for r in rows)) if rows else ''


def rem_file_text():
    items = rem_items()
    return ('# Reminders\n\n' + ''.join('- [%s] %s %s\n' % ('x' if r['done'] else ' ', datetime.datetime.fromtimestamp(
        r['at'] / 1000).strftime('%Y-%m-%d %H:%M'), r['text']) for r in items)) if items else ''


# 0.9.15 (Phase 3A): health_file_text is gone: old health rows stay in the database, untouched and never read.


def vault_files():
    """What /vault lists: every note's path plus the PULSE lists that used to be files."""
    st = db()
    files = [note_rel(n) for n in st.q('SELECT title, path FROM notes WHERE deleted = 0')]
    for rel, table in (('PULSE/Memory.md', 'facts WHERE deleted = 0'), ('PULSE/To-do.md', 'todos'),
                       ('PULSE/Reminders.md', 'reminders'), ('PULSE/Ideas.md', 'ideas')):
        if st.q1('SELECT 1 FROM ' + table + ' LIMIT 1'):
            files.append(rel)
    files += ['PULSE/Daily/%s.md' % r[0] for r in st.q('SELECT DISTINCT day FROM day_logs ORDER BY day')]
    files.sort(key=lambda x: (not x.startswith('PULSE/'), x.lower()))
    return files[:500]


STOP = set('the and for are you your what who when where how why does did can could would should this that with from about tell me my is it in on at to of a an be do'.split())
SYN = {'pet': ['cat', 'dog', 'animal'], 'cat': ['pet'], 'dog': ['pet'], 'home': ['house', 'address'],
       'house': ['home'], 'work': ['job', 'office'], 'job': ['work'], 'birthday': ['born', 'birth']}

def recall(query, limit=5):
    """Return the memory facts and note snippets that best match the question (word match, no AI)."""
    words = [w for w in re.findall(r'[a-z0-9]+', query.lower()) if len(w) > 2 and w not in STOP]
    if not words:
        return []
    terms = set(words)
    for w in words:
        terms.update(SYN.get(w, []))
    hits = []
    # 1) memory facts (short, so every word counts)
    for f in db().facts():
        t = fact_line(f)
        low = t.lower()
        if '[profile]' in low:      # who you are: always sent
            hits.append({'source': 'profile', 'text': t[2:].replace('[profile]', '').strip(), 'score': 99})
            continue
        score = sum(1 for w in terms if w in low)
        if score:
            hits.append({'source': 'memory', 'text': t[2:], 'score': score + 0.5})
    # 2) notes (matching snippet only)
    if vault_ok():
        for h in search_notes(query, limit=limit):
            hits.append({'source': 'note:' + h['title'], 'text': h['snippet'], 'score': 1.0})
    hits.sort(key=lambda h: -h['score'])
    return hits[:limit + 3]        # profile lines always fit


# ---------- export and import (Markdown with front matter, readable by Obsidian) ----------
OWN_FILES = re.compile(r'^PULSE/(Memory|To-do|Reminders|Ideas|Health)\.md$|^PULSE/Daily/|^PULSE/Feedback/', re.I)


def export_notes():
    if not vault_ok():
        raise RuntimeError('Vault folder not found: ' + VAULT)
    base = os.path.join(VAULT, 'Export-' + datetime.datetime.now().strftime('%Y-%m-%d-%H%M'))
    folder, i = base, 2
    while os.path.exists(folder):
        folder, i = '%s-%d' % (base, i), i + 1
    n = db().export_markdown(folder)
    return {'ok': True, 'folder': folder, 'notes': n}


def import_notes(folder):
    folder = os.path.abspath(os.path.expanduser(str(folder or '').strip().strip('"')))
    if not folder or not os.path.isdir(folder):
        raise ValueError('No such folder: ' + folder)
    # the bridge's own lists (memory, to-do, ...) are not notes; earlier exports inside a vault are skipped too
    skip = lambda rel: bool(OWN_FILES.match(rel)) or rel.split('/')[0].startswith('Export-') and '/' in rel
    r = db().import_markdown(folder, skip=skip)
    return dict(ok=True, **r)


def strip_tags(s):
    return html.unescape(re.sub(r'<[^>]+>', '', s)).strip()


def ddg_search(q, n):
    req = urllib.request.Request('https://html.duckduckgo.com/html/?q=' + urllib.parse.quote(q),
                                 headers={'User-Agent': UA})
    page = urllib.request.urlopen(req, timeout=12).read().decode('utf-8', 'ignore')
    out = []
    for block in page.split('class="result__a"')[1:]:
        h = re.search(r'href="([^"]+)"', block)
        t = re.search(r'>(.*?)</a>', block, re.S)
        s = re.search(r'class="result__snippet"[^>]*>(.*?)</a>', block, re.S)
        if not h or not t:
            continue
        url = html.unescape(h.group(1))
        m = re.search(r'uddg=([^&]+)', url)
        if m:
            url = urllib.parse.unquote(m.group(1))
        if url.startswith('//'):
            url = 'https:' + url
        out.append({'title': strip_tags(t.group(1)), 'url': url,
                    'snippet': strip_tags(s.group(1)) if s else ''})
        if len(out) >= n:
            break
    return out


def wiki_search(q, n):
    url = ('https://en.wikipedia.org/w/api.php?action=query&list=search&format=json&srlimit=%d&srsearch=%s'
           % (n, urllib.parse.quote(q)))
    req = urllib.request.Request(url, headers={'User-Agent': 'PulseBridge/1.0'})
    data = json.loads(urllib.request.urlopen(req, timeout=12).read())
    return [{'title': r['title'],
             'url': 'https://en.wikipedia.org/wiki/' + urllib.parse.quote(r['title'].replace(' ', '_')),
             'snippet': strip_tags(r.get('snippet', ''))}
            for r in data.get('query', {}).get('search', [])]


def web_search(q, n=5):
    try:
        results = ddg_search(q, n)
    except Exception:
        results = []
    if not results:                       # fall back to Wikipedia if the first source fails
        try:
            results = wiki_search(q, n)
        except Exception:
            results = []
    return results


# ---------- PET game: IRIS's stats and the Battle Net save (vault/PULSE/Game.json) ----------
# Only the bridge writes this file. A page asks for ONE named change (an "op", see game_op) and the bridge
# applies it to the file as it is now, so two open pages can never overwrite each other with an old copy.

# ---- reward numbers: change them here ----
GAME_REWARDS = {                            # what each real thing gives IRIS (each item pays once)
    'todo':      {'zenny': 20, 'exp': 5},   # a to-do ticked off
    'remind':    {'zenny': 15, 'exp': 4},   # a reminder finished with Done (timers do not count)
    'log':       {'zenny': 5,  'exp': 2},   # a day-log entry
    'battle':    {'zenny': 30, 'exp': 10},  # a Battle Net net (wave) won
    # Random encounters come up to 8 times a day now, so each pays less than before (was 50z, 20 EXP, 3 a day):
    # a full day of them (about 160z) still pays less than a full day of to-dos (200z). Real to-dos pay best.
    'encounter': {'zenny': 20, 'exp': 5},   # clearing a random encounter (plus maybe a chip, see ENC_CHIP_CHANCE)
    'encounter_strong': {'zenny': 40, 'exp': 12},   # clearing a rare "strong virus" encounter (always a chip)
    'replay':    {'zenny': 5,  'exp': 2},   # a net you already cleared, played again (so real tasks pay best)
    'story':     {'zenny': 30, 'exp': 10},  # a story fight won the first time (plus its chip), like a net
}
GAME_DAILY_CAP = {'todo': 10, 'remind': 8, 'log': 3, 'battle': 10, 'encounter': 8}   # paid items per day
GAME_REPEAT_DAYS = 7              # the same item (same to-do text) pays again only after this many days
GAME_REMIND_CHIP_CHANCE = 0.35    # a reminder done on time and never snoozed: chance of a chip drop
GAME_CHIPS = ('Cannon', 'Spread', 'Heal', 'Jump', 'Barrier', 'Bomb', 'Sword',     # must match battlenet.html
              'QuickShot', 'Snooze', 'Tick', 'Clearout', 'Priority', 'Recall', 'Restore', 'Lantern',   # story chips
              'Lullaby', 'Dawn', 'Breaker', 'Keepsake', 'Streak', 'Done')                          # chapters 4 to 6
GAME_DROP_POOL = ('Cannon', 'Cannon', 'Spread', 'Heal', 'Heal', 'Jump', 'Barrier', 'Bomb', 'Sword',   # commons drop more
                  'QuickShot', 'QuickShot', 'Tick', 'Tick', 'Snooze', 'Clearout', 'Recall', 'Restore', 'Priority',
                  'Streak', 'Streak', 'Lullaby', 'Breaker', 'Dawn', 'Keepsake')
# ---- the story (bn_story.js): fights and chapters, and the chips they give. Must match bn_story.js ----
GAME_STORY_FIGHTS = {             # fight id: (chapter, reward chip). Each pays once, like a net won the first time
    'c1_f1': (1, 'QuickShot'),
    'c2_f1': (2, 'Tick'), 'c2_f2': (2, 'Clearout'),
    'c3_f1': (3, 'Recall'), 'c3_f2': (3, 'Lantern'),
    'c4_f1': (4, 'Lullaby'), 'c4_f2': (4, 'Dawn'),
    'c5_f1': (5, 'Breaker'), 'c5_f2': (5, 'Keepsake'),
    'c6_f1': (6, 'Streak'), 'c6_f2': (6, 'Done'),
}
GAME_STORY_DONE_CHIPS = {1: ['Snooze'], 2: ['Priority'], 3: ['Restore'],      # given once when a chapter is finished
                         4: ['Lullaby'], 5: ['Breaker'], 6: ['Done']}         # (4 to 6: a second copy of one of its chips)
GAME_STORY_LAST = 6               # the last chapter: finishing it is the ending (its closing scene plays once), then free play
# A story chip is first earned in the story. Only after that can the shop sell it or a virus drop it.
# Chips listed here never come from the shop or drops at all (the story data says "MOTHBALL drop").
GAME_STORY_ONLY = ('Lantern', 'Done')
# Story scraps (bn_story.js "scraps"): (id, chapter, the story fight that always drops it, or None).
# Must match bn_story.js. A scrap with no fight drops from a cleared virus, in this order, once its chapter is reached.
GAME_SCRAPS = (
    ('s01', 1, 'c1_f1'), ('s02', 1, None), ('s03', 1, None), ('s04', 1, None),
    ('s05', 2, 'c2_f1'), ('s06', 2, None), ('s07', 2, None), ('s08', 2, None), ('s09', 2, 'c2_f2'),
    ('s10', 3, 'c3_f1'), ('s11', 3, None), ('s12', 3, None), ('s13', 3, None), ('s14', 3, 'c3_f2'), ('s15', 3, None),
    ('s16', 4, 'c4_f1'), ('s17', 4, None), ('s18', 4, 'c4_f2'),
    ('s19', 5, 'c5_f1'), ('s20', 5, None), ('s21', 5, 'c5_f2'),
    ('s22', 6, None), ('s23', 6, 'c6_f1'), ('s24', 6, 'c6_f2'),
)
# ---- the story while you use the app (Home and Talk show it; the bridge only remembers what was shown) ----
GAME_BEAT_GAP_M = 20              # at least this many minutes between two small story moments ("beats")
GAME_REACT_HOURS = 6              # a fight result older than this gets no "welcome back" line
GAME_BASE_HP, GAME_HP_PER_LEVEL = 150, 10    # her max HP in battle: 150 at level 1, +10 per level
GAME_EXP_STEP = 50                # EXP from level L to L+1 is 50 x L (50, 100, 150, ...)
# ---- random encounters: WHEN one may show up and WHAT it is. Every number for them is here. ----
# The pages only say "something happened" (a trigger, below) and never ask while you type, while she is answering,
# while an alarm rings or with a menu open. The bridge then rolls the dice and keeps the limits, so two open
# pages can never double up. Chosen by these rules and random numbers only, never by the AI.
ENC_MAX_PER_DAY = 8               # at most this many offered a day ("Later" counts too)
ENC_GAP_MIN_M, ENC_GAP_MAX_M = 6, 45   # after one is offered, the next can come after a random wait in this range
                                  # (minutes), drawn fresh each time and weighted to the short end (about 16 on average)
ENC_QUIET_FROM, ENC_QUIET_TO = 23, 7   # never from 23:00 to 07:00 (quiet hours), but only while the
                                  # "Quiet hours" switch on Talk is on (save field quiet_on, off by default)
ENC_TRIGGERS = {                  # what you did, and the chance it brings a virus (only once the wait above is over)
    'home':   0.45,               # opened PET Home
    'talk':   0.35,               # opened Talk
    'back':   0.40,               # came back to the app after ENC_BACK_AFTER_M minutes or more away
    'todo':   0.30,               # ticked a to-do
    'remind': 0.30,               # finished a reminder
    'reply':  0.15,               # a chat reply has just finished
    'idle':   0.25,               # sat on Home or Talk for a while (checked after a random ENC_IDLE wait)
}
ENC_IDLE_MIN_M, ENC_IDLE_MAX_M = 3, 12   # an open page checks "idle" after a random wait in this range (minutes)
ENC_BACK_AFTER_M = 2              # away from the app at least this long counts as "came back"
ENC_WILD_CHANCE = 0.9             # nothing real to fight: chance of a wild virus instead (so they come on clear days too)
ENC_AMBUSH_CHANCE = 0.08          # rare: an ambush (less warning, still your choice)
ENC_STRONG_CHANCE = 0.07          # rare: a strong virus, tougher, pays GAME_REWARDS 'encounter_strong'
ENC_CHIP_CHANCE = 0.4             # a wild virus cleared: chance of a chip (real ones and strong ones always give one)
ENC_SCRAP_CHANCE = 0.5            # a virus cleared: chance it drops a story scrap (a strong one always does)
ENC_WILD_STAYS_H = 24             # an ignored wild virus wanders off after this many hours (real ones wait a week)
ENC_AREAS = ('task', 'body', 'memory')   # where a wild virus can turn up
# ---- what a random encounter can come from (real things first, then a wild virus) ----
ENC_TODO_OLD_DAYS = 3             # an open to-do first seen this many days ago counts as old
ENC_SNOOZE_MIN = 3                # a reminder snoozed this many times
ENC_LOG_GAP_DAYS = 2              # no day-log entry for this many days
ENC_SAME_SOURCE_DAYS = 2          # the same item is not offered again for this many days
# (An older page that sends its own max_per_day and gap_hours still gets those limits, as before.)

# ---- the Net: areas and how many nets (fights) each has. Must match AREAS in battlenet.html ----
GAME_AREA_NETS = {'task': 4, 'body': 3, 'memory': 3}     # the boss (the core) opens when all of these are cleared
# Areas the story opens: area: (the chapter that opens it, how many nets). Hard optional fights, played like the others.
# They do not count for the core above. Must match EXTRA_AREAS in battlenet.html.
GAME_STORY_AREAS = {'undernet': (4, 3)}
GAME_ALL_AREAS = tuple(GAME_AREA_NETS) + tuple(GAME_STORY_AREAS)
GAME_OP_NAME_MAX = 20             # your name in the story ({op}); empty = found from your profile or memory, else "Operator"
# ---- first-open setup (Home shows it while the save's setup_done is false; see op 'setup') ----
# The screens, in order. setup_step in the save is the screen to show next, so a closed app resumes there.
SETUP_STEPS = ('welcome', 'name', 'look', 'persona', 'pulse_name', 'meet', 'work', 'sleep', 'help', 'done')
SETUP_LOOKS = ('iris', 'iris_battle', 'pulsex', 'pulse_armor')   # look ids; must match SETUP_LOOKS in index.html
SETUP_AGENT_DEFAULT = 'IRIS'       # "Use defaults" on the naming screen
SETUP_AGENT_MAX = 20               # the PULSE's name (same limit as the Personas page)
SETUP_INTRO_MAX = 200             # each introduction answer (work, sleep, help)

# ---- SHOP: every price is here. The page reads this list from the bridge (GET /game, "shop"), so they always agree ----
GAME_CHIP_RARITY = {'Cannon': 'common', 'Spread': 'common', 'Heal': 'common', 'Jump': 'common',
                    'Barrier': 'uncommon', 'Bomb': 'uncommon', 'Sword': 'rare',
                    'QuickShot': 'common', 'Snooze': 'uncommon', 'Tick': 'common', 'Clearout': 'uncommon',
                    'Priority': 'rare', 'Recall': 'uncommon', 'Restore': 'uncommon', 'Lantern': 'rare',
                    'Lullaby': 'uncommon', 'Dawn': 'rare', 'Breaker': 'uncommon', 'Keepsake': 'rare',
                    'Streak': 'common', 'Done': 'rare'}
GAME_RARITY_PRICE = {'common': 100, 'uncommon': 250, 'rare': 500}    # Zenny for one copy of a chip
GAME_CHIP_MAX_OWNED = 10          # the shop stops selling a chip once you own this many copies
GAME_UPGRADES = {                 # permanent upgrades: prices[0] buys level 1, prices[1] buys level 2, ...
    'hp':     {'name': 'HP Memory',    'desc': '+20 max HP in battle per level', 'prices': (300, 500, 800, 1200, 1800)},
    'buster': {'name': 'Buster Power', 'desc': 'Buster +5 damage, charged shot +10, per level', 'prices': (400, 900, 1500)},
    'custom': {'name': 'Custom Speed', 'desc': 'Chip gauge fills 0.5 s faster per level', 'prices': (600, 1200)},
}
GAME_HP_PER_UPGRADE = 20          # max HP added by each HP Memory level

GAME_LOCK = threading.Lock()
GAME_START_COLLECTION = {'Cannon': 4, 'Spread': 3, 'Heal': 3, 'Jump': 2}   # same as battlenet.html's new game
GAME_START_FOLDER = {'Cannon': 4, 'Spread': 3, 'Heal': 3}


GAME_PRESETS_MAX, GAME_PRESET_NAME_MAX = 3, 16    # chip folder presets kept in the save


def game_fresh():
    return {'version': 1, 'zenny': 0, 'exp': 0, 'level': 1, 'max_hp': GAME_BASE_HP,
            'wave': 0,             # old single-list campaign progress (0-4); kept for old pages, see game_areas_from_wave
            'areas': {a: 0 for a in GAME_ALL_AREAS},   # nets cleared in each area, in order: {"task": 2, ...}
            'boss_beaten': False,  # the boss at the core was beaten
            'chip_paid': [],       # nets whose reward chip was already given ("task:0"); New Game keeps this
            'upgrades': {},        # shop upgrades bought: {"hp": 2, "buster": 1}
            'collection': dict(GAME_START_COLLECTION), 'folder': dict(GAME_START_FOLDER),
            # up to GAME_PRESETS_MAX saved folders [{name, folder}]; 'folder' is always the active one's folder
            'presets': [{'name': 'Preset 1', 'folder': dict(GAME_START_FOLDER)}], 'preset_active': 0,
            'migrated': False,    # true once a browser save was copied in (done only once)
            'rewarded': [],        # [item id, day] of real things that already paid
            'days': {},            # per-day counters: {"2026-11-13": {"todo": 2, "zenny": 40, ...}}
            'encounters': [],      # the encounter log
            'enc_last': 0,         # when the last encounter was offered (ms)
            'enc_next': 0,         # the next one can come from this time on (ms; a random wait, see ENC_GAP_*)
            'rem_flags': {},       # reminders snoozed or missed: {text: {text, snoozes, missed, at}}
            'todo_seen': {},       # open to-dos and the day they were first seen: {text: {text, day}}
            'operator': '',        # your name in the story ({op}), set on Home (Case file). Empty = not set
            'quiet_on': False,     # "Quiet hours" switch on Talk: on = no encounters from ENC_QUIET_FROM to ENC_QUIET_TO
            'setup_done': False,   # first-open setup finished (old saves with progress: true, see game_load)
            'setup_step': 'welcome',   # the setup screen to show next (one of SETUP_STEPS)
            'look': '',            # the look picked in setup (one of SETUP_LOOKS); empty = not picked
            'intro': game_fresh_intro(),   # her introduction questions: your answers, kept only here
            'totals': game_fresh_totals(),   # all-time counters (counted from the story update on)
            'story': game_fresh_story()}     # story progress; New Game keeps it


def game_fresh_intro():
    """Your answers to her introduction questions in setup. Plain text, SETUP_INTRO_MAX letters each.
    Kept only in the game save for now (not in Profile.md, and not sent to the chat model)."""
    return {'work': '', 'sleep': '', 'help': ''}


def game_had_progress(g):
    """An old save (from before setup) that was already played: then setup is counted as done."""
    st = g.get('story') if isinstance(g.get('story'), dict) else {}
    tot = g.get('totals') if isinstance(g.get('totals'), dict) else {}
    try:
        played = int(g.get('level', 1) or 1) > 1 or int(g.get('exp', 0) or 0) > 0 or int(g.get('zenny', 0) or 0) > 0
    except (TypeError, ValueError):
        played = True                                  # odd numbers: count it as played, never show setup by mistake
    return bool(st.get('done') or g.get('operator') or played
                or any(isinstance(v, (int, float)) and v > 0 for v in tot.values()))


def game_fresh_totals():
    """All-time counts: real things that paid a reward (todo, remind, health, log), nets and story fights
    that paid (battle, story), and random encounters cleared (encounter, counted even past the daily cap)."""
    return {'todo': 0, 'remind': 0, 'health': 0, 'log': 0, 'battle': 0, 'story': 0, 'encounter': 0}


def game_fresh_story():
    """done: chapter ids finished. won: story fight ids won. seen: scene ids already shown.
    The rest is the story told while you use the app (Home and Talk): see game_story."""
    return {'done': [], 'won': [], 'seen': [],
            'done_on': {},         # the day each chapter was finished: {"3": "2026-11-14"} (chapter 4 waits for a new day)
            'arrived': [],         # chapters that arrived by themselves on Home or Talk
            'beats': [],           # small story moments already shown (bn_story.js "beats"), in order
            'beat_at': 0,          # when the last one was shown (ms)
            'scraps': [],          # scraps found (bn_story.js "scraps"), in the order found
            'outro_due': None,     # a finished chapter whose closing scene waits for Home or Talk
            'nag_day': '',         # the day she last mentioned a story fight that is waiting
            'last_fight': None,    # the last fight's result, waiting for her "welcome back" line
            'open_days': 0,        # days the app was opened (counted from the live-story update on)
            'last_open': '',       # the last of those days
            'moments': True}       # "Story moments" switch on Talk: off = no beats and no chapters arriving


def game_load():
    """The saved state (the database row kv 'game', imported once from PULSE/Game.json), or a fresh one.
    A damaged save is set aside as kv 'game.broken-<time>' (never deleted) and a fresh one starts."""
    raw = db().kv_get('game')
    if raw is None:
        g = game_fresh()
        game_presets_fix(g)
        return g
    try:
        g = json.loads(raw)
    except ValueError:                                 # damaged (hand-edited)
        g = None
    if not isinstance(g, dict):                        # keep the damaged copy and start again
        db().kv_set('game.broken-%s' % time.strftime('%Y%m%d-%H%M%S'), raw)
        db().kv_delete('game')
        g = game_fresh()
        game_presets_fix(g)
        return g
    if 'areas' not in g:                               # a save from before the areas: carry its progress over
        g['areas'], g['boss_beaten'], g['chip_paid'] = game_areas_from_wave(g.get('wave', 0))
    if 'setup_done' not in g:                          # a save from before setup: already played = setup counts as done
        g['setup_done'] = game_had_progress(g)
    if 'presets' not in g:                             # a save from before presets: its folder becomes Preset 1
        g['presets'] = [{'name': 'Preset 1', 'folder': g.get('folder') if isinstance(g.get('folder'), dict) else {}}]
        g['preset_active'] = 0
    for k, v in game_fresh().items():
        g.setdefault(k, v)
    game_presets_fix(g)
    g['quiet_on'] = g['quiet_on'] is True               # only a real true turns quiet hours on (old saves: off)
    g['setup_done'] = g['setup_done'] is True           # only a real true; anything else shows setup
    if g['setup_step'] not in SETUP_STEPS:
        g['setup_step'] = 'welcome'
    if g['look'] not in SETUP_LOOKS:
        g['look'] = ''
    if not isinstance(g['intro'], dict):
        g['intro'] = game_fresh_intro()
    for k, v in game_fresh_intro().items():
        g['intro'][k] = str(g['intro'].get(k, v) or '')[:SETUP_INTRO_MAX]
    for a in GAME_ALL_AREAS:                            # an area the story opened later starts at 0
        g['areas'].setdefault(a, 0)
    for k, v in game_fresh_totals().items():           # a save from before the story: counters start at 0
        g['totals'].setdefault(k, v)
    for k, v in game_fresh_story().items():
        g['story'].setdefault(k, v)
    st = g['story']
    for sid, _, fid in GAME_SCRAPS:                     # a story fight won before scraps existed: its scrap counts as found
        if fid and fid in st['won'] and sid not in st['scraps']:
            st['scraps'].append(sid)
    g['max_hp'] = game_max_hp(g)
    return g


def game_areas_from_wave(wave):
    """Old progress (wave 0-4 of NET 1, 2, 3, BOSS) in the new layout. NET 1-3 are now Task Net 1-3.
    wave 4 meant the whole campaign was beaten, so every area and the boss count as cleared."""
    wave = max(0, min(int(wave or 0), 4))
    areas = {a: 0 for a in GAME_AREA_NETS}
    if wave >= 4:
        areas = dict(GAME_AREA_NETS)
    else:
        areas['task'] = wave
    paid = ['task:%d' % i for i in range(min(wave, 3))]      # NET 1-3 already gave their chips
    return areas, wave >= 4, paid


def game_max_hp(g):
    """Her max HP in battle: from her level, plus the HP Memory upgrades bought in the shop."""
    return (GAME_BASE_HP + GAME_HP_PER_LEVEL * (g['level'] - 1)
            + GAME_HP_PER_UPGRADE * int(g.get('upgrades', {}).get('hp', 0)))


def game_save(g):
    today = datetime.date.today()
    keep = (today - datetime.timedelta(days=GAME_REPEAT_DAYS)).isoformat()
    g['rewarded'] = [r for r in g['rewarded'] if r[1] >= keep][-2000:]
    g['days'] = {d: g['days'][d] for d in sorted(g['days'])[-14:]}
    g['encounters'] = g['encounters'][-60:]
    old = time.time() * 1000 - 7 * 864e5               # snooze/missed marks older than a week are dropped
    g['rem_flags'] = {k: v for k, v in g['rem_flags'].items() if v.get('at', 0) >= old}
    game_presets_fix(g)
    db().kv_set('game', json.dumps(g, ensure_ascii=False, indent=1))   # one transaction: never half-written


def game_preset_name(s, i):
    return game_clean_text(s, GAME_PRESET_NAME_MAX) or 'Preset %d' % (i + 1)


def game_presets_fix(g):
    """Make the presets safe to use: a list of 1 to 3 {name, folder}, preset_active in range, and the active
    preset's folder the same as g['folder'] (the folder the battle uses)."""
    ps = g.get('presets') if isinstance(g.get('presets'), list) else []
    out = []
    for i, p in enumerate(x for x in ps if isinstance(x, dict)):
        if len(out) >= GAME_PRESETS_MAX:
            break
        f = p.get('folder') if isinstance(p.get('folder'), dict) else {}
        out.append({'name': game_preset_name(p.get('name'), len(out)), 'folder': dict(f)})
    if not out:
        out = [{'name': 'Preset 1', 'folder': dict(g.get('folder') or {})}]
    try:
        act = int(g.get('preset_active', 0) or 0)
    except (TypeError, ValueError):
        act = 0
    act = max(0, min(act, len(out) - 1))
    if isinstance(g.get('folder'), dict):
        out[act]['folder'] = dict(g['folder'])
    g['presets'], g['preset_active'] = out, act


def game_today(g):
    return g['days'].setdefault(datetime.date.today().isoformat(), {})


def game_level_of(exp):
    """Level for a total EXP: reaching level L takes 25 x L x (L-1) EXP in total."""
    level = 1
    while exp >= GAME_EXP_STEP // 2 * (level + 1) * level:
        level += 1
    return level


def game_view(g):
    """The state as the pages get it, plus the EXP bar numbers."""
    v = {k: g[k] for k in ('zenny', 'exp', 'level', 'max_hp', 'wave', 'collection', 'folder', 'migrated',
                           'areas', 'boss_beaten', 'chip_paid', 'upgrades', 'presets', 'preset_active')}
    start = GAME_EXP_STEP // 2 * g['level'] * (g['level'] - 1)
    v.update({'hp': g['max_hp'], 'exp_into': g['exp'] - start, 'exp_need': GAME_EXP_STEP * g['level'],
              'today': game_today(g), 'caps': GAME_DAILY_CAP,
              'encounters': g['encounters'][-20:], 'area_nets': GAME_AREA_NETS, 'shop': game_shop(g),
              'totals': g['totals'], 'story': g['story'], 'operator': g.get('operator', ''),
              # first-open setup: Home shows it while setup_done is false, starting at setup_step
              'setup_done': g.get('setup_done') is True, 'setup_step': g.get('setup_step', 'welcome'),
              'look': g.get('look', ''), 'intro': g.get('intro', game_fresh_intro()),
              'story_areas': {a: {'chapter': c, 'nets': n} for a, (c, n) in GAME_STORY_AREAS.items()},
              # encounter rules for the pages, so they only ask the bridge when an encounter is possible at all
              'enc': {'next_at': g.get('enc_next', 0), 'left_today': max(0, ENC_MAX_PER_DAY - game_today(g).get('enc_offered', 0)),
                      # quiet hours [from, to] only while the switch is on; null = no quiet window at all
                      'quiet_on': g.get('quiet_on') is True,
                      'quiet': [ENC_QUIET_FROM, ENC_QUIET_TO] if g.get('quiet_on') is True else None,
                      'idle_min': ENC_IDLE_MIN_M, 'idle_max': ENC_IDLE_MAX_M,
                      'back_after': ENC_BACK_AFTER_M, 'wild_stays_h': ENC_WILD_STAYS_H}})
    return v


def game_chip_open(g, chip):
    """Can the shop sell this chip, or a virus drop it? Old chips always; story chips once the story gave one."""
    if chip in GAME_STORY_ONLY:
        return False
    # every place in the story that gives this chip; it opens as soon as ONE of them has given it
    fights = [fid for fid, (_, c) in GAME_STORY_FIGHTS.items() if c == chip]
    chapters = [ch for ch, chips in GAME_STORY_DONE_CHIPS.items() if chip in chips]
    if not fights and not chapters:
        return True                                    # an old chip, not from the story
    return (any(f in g['story']['won'] for f in fights)
            or any(ch in g['story']['done'] for ch in chapters))


def game_drop(g):
    """One random chip from the drop pool (story chips only once they are open)."""
    return random.choice([c for c in GAME_DROP_POOL if game_chip_open(g, c)])


def game_shop(g):
    """The price list as the shop page shows it: every chip, and the next level of each upgrade."""
    chips = [{'name': c, 'rarity': GAME_CHIP_RARITY[c], 'price': GAME_RARITY_PRICE[GAME_CHIP_RARITY[c]],
              'owned': g['collection'].get(c, 0), 'max_owned': GAME_CHIP_MAX_OWNED} for c in GAME_CHIPS
             if game_chip_open(g, c)]
    ups = []
    for uid, u in GAME_UPGRADES.items():
        lv = int(g['upgrades'].get(uid, 0))
        ups.append({'id': uid, 'name': u['name'], 'desc': u['desc'], 'level': lv, 'max': len(u['prices']),
                    'price': u['prices'][lv] if lv < len(u['prices']) else None})
    return {'chips': chips, 'upgrades': ups}


def game_buy(g, b):
    """The shop: {kind: 'chip' or 'upgrade', name}. The bridge checks the price and the balance, then takes the Zenny."""
    kind, name = str(b.get('kind', '')), str(b.get('name', ''))
    if kind == 'chip' and name in GAME_CHIPS and game_chip_open(g, name):
        price = GAME_RARITY_PRICE[GAME_CHIP_RARITY[name]]
        if g['collection'].get(name, 0) >= GAME_CHIP_MAX_OWNED:
            return {'bought': False, 'reason': 'max',
                    'message': 'You already own %d %s chips. That is the most the shop will sell.' % (GAME_CHIP_MAX_OWNED, name)}
        label = name + ' chip'
    elif kind == 'upgrade' and name in GAME_UPGRADES:
        u, lv = GAME_UPGRADES[name], int(g['upgrades'].get(name, 0))
        if lv >= len(u['prices']):
            return {'bought': False, 'reason': 'max', 'message': u['name'] + ' is already at its top level.'}
        price = u['prices'][lv]
        label = '%s level %d' % (u['name'], lv + 1)
    else:
        raise ValueError('Unknown shop item.')
    if g['zenny'] < price:
        return {'bought': False, 'reason': 'zenny', 'price': price,
                'message': 'Not enough Zenny yet: %s costs %dz and you have %dz. Finish a to-do or win a net to earn more.'
                           % (label, price, g['zenny'])}
    g['zenny'] -= price
    if kind == 'chip':
        g['collection'][name] = g['collection'].get(name, 0) + 1
    else:
        g['upgrades'][name] = int(g['upgrades'].get(name, 0)) + 1
        g['max_hp'] = game_max_hp(g)
    return {'bought': True, 'price': price, 'item': label, 'message': 'Bought %s for %dz.' % (label, price)}


def game_pay(g, kind, chip=None):
    """Pay one reward: Zenny, EXP, maybe a chip. Levels and max HP follow the EXP."""
    r = GAME_REWARDS[kind]
    day = game_today(g)
    g['zenny'] += r['zenny']
    g['exp'] += r['exp']
    day['zenny'] = day.get('zenny', 0) + r['zenny']
    day['exp'] = day.get('exp', 0) + r['exp']
    if kind not in ('encounter', 'encounter_strong'):  # all-time count (encounters are counted when cleared)
        g['totals'][kind] = g['totals'].get(kind, 0) + 1
    before = g['level']
    g['level'] = game_level_of(g['exp'])
    g['max_hp'] = game_max_hp(g)
    if chip:
        g['collection'][chip] = g['collection'].get(chip, 0) + 1
    return {'awarded': True, 'zenny': r['zenny'], 'exp': r['exp'], 'chip': chip,
            'level_up': g['level'] if g['level'] > before else None}


def game_norm(s):
    """Item text as a key: lower case, no '(done 2026-11-13)' tail, single spaces."""
    s = re.sub(r'\s*\(done \d{4}-\d\d-\d\d\)', '', str(s or ''))
    return re.sub(r'\s+', ' ', s).strip().lower()[:160]


def game_award(g, b):
    """A real thing was done in PULSE. Pays once per item, and only up to the daily cap."""
    kind = str(b.get('kind', ''))
    ref = str(b.get('ref', '')).strip()
    if kind not in ('todo', 'remind', 'log') or not ref:       # 0.9.15: no health kind (PULSE never asks for health info)
        raise ValueError('Give kind (todo, remind or log) and ref.')
    today = datetime.date.today().isoformat()
    key = {'todo': 'todo:' + game_norm(ref),
           'remind': 'remind:' + ref[:20],
           'log': 'log:' + today + ':' + game_norm(ref)[:80]}[kind]
    flag = None
    if kind == 'remind':                               # done now: no longer snoozed/missed (even if it pays nothing)
        flag = g['rem_flags'].pop(game_norm(b.get('text', '')), None)
    if any(r[0] == key for r in g['rewarded']):
        return {'awarded': False, 'reason': 'already'}
    day = game_today(g)
    if day.get(kind, 0) >= GAME_DAILY_CAP[kind]:
        return {'awarded': False, 'reason': 'cap'}
    g['rewarded'].append([key, today])
    day[kind] = day.get(kind, 0) + 1
    chip = None
    if kind == 'remind':
        if not flag and not b.get('late') and random.random() < GAME_REMIND_CHIP_CHANCE:
            chip = game_drop(g)
    return game_pay(g, kind, chip)


def game_clean_folder(folder, collection):
    """A chip folder as battlenet.html allows it: known chips, max 4 each, no more than owned, 10 in all."""
    out = {}
    for name, n in (folder or {}).items():
        n = int(n or 0)
        if name in GAME_CHIPS and n > 0:
            out[name] = min(n, 4, int(collection.get(name, 0)))
    if sum(out.values()) > 10:
        raise ValueError('A folder holds at most 10 cards.')
    return {k: v for k, v in out.items() if v > 0}


def game_scrap_fixed(g, fid):
    """The scrap a story fight always drops (once). Returns its id, or None."""
    for sid, _, f in GAME_SCRAPS:
        if f == fid and sid not in g['story']['scraps']:
            g['story']['scraps'].append(sid)
            return sid
    return None


def game_scrap_drop(g, chance):
    """A cleared virus may drop the next scrap of the chapter you are in (or an earlier one). Returns its id, or None."""
    st = g['story']
    reached = max(st['done'], default=0) + 1           # the chapter you are in now
    left = [sid for sid, ch, f in GAME_SCRAPS if not f and ch <= reached and sid not in st['scraps']]
    if not left or random.random() >= chance:
        return None
    st['scraps'].append(left[0])
    return left[0]


def game_fight_result(g, result, kind, r=None):
    """Remember how the last fight went, so Home or Talk can say one line about it (see game_story 'react').
    A level-up or scrap from a fight just before (for example a net won, then the next one left) is kept."""
    now = int(time.time() * 1000)
    old = g['story'].get('last_fight') or {}
    keep = old if now - old.get('at', 0) < 3600e3 else {}
    g['story']['last_fight'] = {'result': result, 'kind': kind, 'at': now,
                                'level_up': (r or {}).get('level_up') or keep.get('level_up'),
                                'scrap': (r or {}).get('scrap') or keep.get('scrap')}


def game_battle(g, b):
    """Battle Net reports a win. Losing or leaving pays and takes nothing (no punishment); it is only remembered
    so she can say a word about it when you are back on Home or Talk."""
    if b.get('result') != 'win':
        if b.get('result') in ('lose', 'leave'):
            game_fight_result(g, b['result'], 'encounter' if b.get('encounter') else 'net')
        return {'awarded': False}
    eid = str(b.get('encounter', '') or '')
    day = game_today(g)
    if eid:                                            # a random encounter: mark it cleared, pay the bonus
        e = next((x for x in g['encounters'] if x['id'] == eid), None)
        if not e or e['status'] == 'cleared':
            return {'awarded': False, 'reason': 'gone'}
        e['status'] = 'cleared'
        e['cleared_at'] = int(time.time() * 1000)
        if e['kind'] == 'remind':
            g['rem_flags'].pop(e['ref'], None)
        g['totals']['encounter'] = g['totals'].get('encounter', 0) + 1     # all-time, even past the daily cap
        cleared_today = day.get('encounter', 0)
        day['encounter'] = cleared_today + 1
        strong = (e.get('detail') or {}).get('variant') == 'strong'
        scrap = game_scrap_drop(g, 1.0 if strong else ENC_SCRAP_CHANCE)
        if cleared_today >= GAME_DAILY_CAP['encounter']:          # past the daily cap: cleared, but no pay
            r = {'awarded': False, 'reason': 'cap'}
        else:
            chip = game_drop(g) if (strong or e['kind'] != 'wild' or random.random() < ENC_CHIP_CHANCE) else None
            r = game_pay(g, 'encounter_strong' if strong else 'encounter', chip)
        r['scrap'] = scrap
        game_fight_result(g, 'win', 'encounter', r)
        return r
    chip = b.get('chip') if b.get('chip') in GAME_CHIPS else None     # the net's own reward chip
    area = str(b.get('area', '') or '')
    if area:                                           # the areas: {area: 'task'|'body'|'memory'|'undernet'|'boss', net}
        if area == 'boss':
            if not all(g['areas'][a] >= n for a, n in GAME_AREA_NETS.items()):
                raise ValueError('The core opens when every area is cleared.')
            first = not g['boss_beaten']
            g['boss_beaten'] = True
            key = 'boss:0'
        elif area in GAME_AREA_NETS or area in GAME_STORY_AREAS:
            if area in GAME_STORY_AREAS:               # an area the story opens (the Undernet after chapter 4)
                opens, nets = GAME_STORY_AREAS[area]
                if opens not in g['story']['done']:
                    raise ValueError('The story has not opened this area yet.')
            else:
                nets = GAME_AREA_NETS[area]
            net = max(0, min(int(b.get('net', 0) or 0), nets - 1))
            if net > g['areas'][area]:
                raise ValueError('Clear the nets before this one first.')
            first = net >= g['areas'][area]
            g['areas'][area] = max(g['areas'][area], net + 1)
            key = '%s:%d' % (area, net)
        else:
            raise ValueError('Unknown area.')
        if chip and key in g['chip_paid']:             # each net gives its chip once (New Game does not repeat it)
            chip = None
        elif chip:
            g['chip_paid'].append(key)
    else:                                              # an old page: wave 0-3 of the old single list
        wave = max(0, min(int(b.get('wave', 0)), 20))
        first = wave >= g['wave']
        g['wave'] = max(g['wave'], wave + 1)
        areas, boss, _ = game_areas_from_wave(g['wave'])
        for a in areas:
            g['areas'][a] = max(g['areas'][a], areas[a])
        g['boss_beaten'] = g['boss_beaten'] or boss
    if chip:
        g['collection'][chip] = g['collection'].get(chip, 0) + 1
    if day.get('battle', 0) >= GAME_DAILY_CAP['battle']:
        game_fight_result(g, 'win', 'net')
        return {'awarded': False, 'reason': 'cap', 'chip': chip}
    day['battle'] = day.get('battle', 0) + 1
    r = game_pay(g, 'battle' if first else 'replay')
    r['chip'] = chip
    r['scrap'] = game_scrap_drop(g, 0.5 if first else 0.25)
    game_fight_result(g, 'win', 'net', r)
    return r


def game_story_id(v, what):
    """A scene or beat id as the story data writes them (letters, digits, _), else an error."""
    v = str(v)
    if not re.match(r'^[a-z0-9_]{1,40}$', v):
        raise ValueError('Bad %s id.' % what)
    return v


def game_story(g, b):
    """Story progress. From Battle Net: {seen: scene id}, {won: fight id}, {done: chapter id, defer_outro?}.
    A fight won pays once (Zenny, EXP and its chip); a chapter done gives its chips once. Losing sends nothing.
    From Home and Talk (the story told while you use the app; each moment is "claimed" here first, so two open
    pages never show the same one twice, and a skipped moment still counts as shown):
      {arrive: chapter, intro: scene}  a chapter arrived by itself (its intro counts as seen)
      {beat: beat id}                  a small story moment was shown (at most one every GAME_BEAT_GAP_M minutes)
      {outro: chapter, scene?}         the closing scene of a finished chapter was shown
      {nag: true}                      she mentioned a story fight that is waiting (at most once a day)
      {react: true}                    she said her line about the last fight (returns that fight)
      {opened: true}                   the app was opened (returns new_day and the gap in days)
      {moments: true/false}            the "Story moments" switch
    The story text itself is in bn_story.js; the bridge only keeps ids."""
    st = g['story']
    now = int(time.time() * 1000)
    today = datetime.date.today()
    if b.get('seen'):                                  # a scene was shown (so the intro is not shown again)
        sid = game_story_id(b['seen'], 'scene')
        if sid not in st['seen']:
            st['seen'].append(sid)
        return {}
    if b.get('won'):
        fid = str(b['won'])
        if fid not in GAME_STORY_FIGHTS:
            raise ValueError('Unknown story fight.')
        ch, chip = GAME_STORY_FIGHTS[fid]
        if ch > 1 and (ch - 1) not in st['done']:
            raise ValueError('Finish the chapter before this one first.')
        if fid in st['won']:                           # replayed: no second reward
            return {'awarded': False, 'reason': 'already'}
        st['won'].append(fid)
        if ch not in st['arrived']:                    # played by hand: it has arrived too
            st['arrived'].append(ch)
        r = game_pay(g, 'story', chip)
        r['scrap'] = game_scrap_fixed(g, fid)
        game_fight_result(g, 'win', 'story', r)
        return r
    if b.get('done') is not None:
        ch = int(b['done'])
        if ch not in GAME_STORY_DONE_CHIPS:
            raise ValueError('Unknown chapter.')
        if not all(fid in st['won'] for fid, (c, _) in GAME_STORY_FIGHTS.items() if c == ch):
            raise ValueError('Win every fight of the chapter first.')
        if ch in st['done']:
            return {'awarded': False, 'reason': 'already'}
        st['done'].append(ch)
        st.setdefault('done_on', {})[str(ch)] = today.isoformat()   # for "rest first" (chapter 4)
        if b.get('defer_outro'):                       # the closing scene plays back on Home or Talk
            st['outro_due'] = ch
        chips = GAME_STORY_DONE_CHIPS[ch]
        for c in chips:
            g['collection'][c] = g['collection'].get(c, 0) + 1
        return {'awarded': True, 'chips': chips, 'ending': ch == GAME_STORY_LAST}
    if b.get('arrive') is not None:
        ch = int(b['arrive'])
        if ch not in GAME_STORY_DONE_CHIPS:
            raise ValueError('Unknown chapter.')
        intro = game_story_id(b.get('intro') or 'c%d_intro' % ch, 'scene')
        if ch in st['arrived'] or ch in st['done'] or intro in st['seen']:
            return {'claimed': False, 'reason': 'already'}
        st['arrived'].append(ch)
        st['seen'].append(intro)
        st['nag_day'] = today.isoformat()              # she just told you: no reminder about it today
        return {'claimed': True}
    if b.get('beat'):
        bid = game_story_id(b['beat'], 'beat')
        if bid in st['beats']:
            return {'claimed': False, 'reason': 'already', '_nosave': True}
        if now - st.get('beat_at', 0) < GAME_BEAT_GAP_M * 60e3:
            return {'claimed': False, 'reason': 'gap', '_nosave': True}
        st['beats'].append(bid)
        st['beat_at'] = now
        return {'claimed': True}
    if b.get('outro') is not None:
        ch = int(b['outro'])
        if st.get('outro_due') != ch:
            return {'claimed': False, '_nosave': True}
        st['outro_due'] = None
        if b.get('scene'):
            sid = game_story_id(b['scene'], 'scene')
            if sid not in st['seen']:
                st['seen'].append(sid)
        return {'claimed': True}
    if b.get('nag'):
        if st.get('nag_day') == today.isoformat():
            return {'claimed': False, '_nosave': True}
        st['nag_day'] = today.isoformat()
        return {'claimed': True}
    if b.get('react'):
        f = st.get('last_fight')
        if not f:
            return {'claimed': False, '_nosave': True}
        st['last_fight'] = None
        if now - f.get('at', 0) > GAME_REACT_HOURS * 3600e3:
            return {'claimed': False}
        return {'claimed': True, 'fight': f}
    if b.get('opened'):
        last = st.get('last_open') or ''
        if last == today.isoformat():
            return {'new_day': False, 'gap': 0, '_nosave': True}
        try:
            gap = (today - datetime.date.fromisoformat(last)).days if last else 0
        except ValueError:
            gap = 0
        st['last_open'] = today.isoformat()
        st['open_days'] = int(st.get('open_days', 0)) + 1
        return {'new_day': True, 'gap': gap}
    if 'moments' in b:
        st['moments'] = bool(b['moments'])
        return {'moments': st['moments']}
    raise ValueError('Give seen, won or done.')


def game_todo_seen(g):
    """Note the day each open to-do was first seen (the to-do file has no dates), forget finished ones."""
    if not vault_ok():
        return False
    today = datetime.date.today().isoformat()
    open_ = {game_norm(t): t for t in todo_items()['open']}
    seen = g['todo_seen']
    changed = False
    for k, t in open_.items():
        if k and k not in seen:
            seen[k] = {'text': t, 'day': today}
            changed = True
    if not open_:                                      # file missing or empty for a moment: keep the ages
        return changed
    for k in [k for k in seen if k not in open_]:
        del seen[k]
        changed = True
    return changed


def game_last_log_gap():
    """Days since the newest day-log entry (None if there is none)."""
    r = db().q1('SELECT MAX(day) FROM day_logs')
    if not r or not r[0]:
        return None
    return (datetime.date.today() - datetime.date.fromisoformat(r[0])).days


def game_enc_wait_m():
    """Minutes until the next encounter can come: random each time, weighted to the short end
    (two random numbers multiplied: most waits are short, a few are long, there is no fixed rhythm)."""
    return ENC_GAP_MIN_M + (ENC_GAP_MAX_M - ENC_GAP_MIN_M) * random.random() * random.random()


def game_enc_quiet(hour=None, g=None):
    """True during quiet hours (ENC_QUIET_FROM to ENC_QUIET_TO). Given the save g, always False while its
    "Quiet hours" switch (quiet_on) is off. Without g it only checks the hours, as it always did."""
    if g is not None and not g.get('quiet_on'):
        return False
    h = datetime.datetime.now().hour if hour is None else hour
    if ENC_QUIET_FROM > ENC_QUIET_TO:
        return h >= ENC_QUIET_FROM or h < ENC_QUIET_TO
    return ENC_QUIET_FROM <= h < ENC_QUIET_TO


def game_offer(g, b):
    """The page asks: is there a virus to fight now? {trigger: what you just did (see ENC_TRIGGERS)}.
    Chosen by these rules and random numbers only, never by the AI. "No" answers change nothing in the file."""
    now = int(time.time() * 1000)
    day = game_today(g)
    no = lambda why: {'encounter': None, 'reason': why, '_nosave': True}
    old_page = 'max_per_day' in b or 'gap_hours' in b      # an older page sends its own limits: keep them
    if old_page:
        max_n = max(0, min(int(b.get('max_per_day', ENC_MAX_PER_DAY)), 20))
        if now - g.get('enc_last', 0) < max(0.0, min(float(b.get('gap_hours', 0)), 24.0)) * 3600e3:
            return no('gap')
    else:
        max_n = ENC_MAX_PER_DAY
    if game_enc_quiet(g=g):
        return no('quiet')
    if day.get('enc_offered', 0) >= max_n:
        return no('limit')
    if now < g.get('enc_next', 0):
        return no('gap')
    trigger = str(b.get('trigger', '') or '')
    if trigger and random.random() >= ENC_TRIGGERS.get(trigger, 0):
        return no('chance')
    recent = {(e['kind'], e['ref']) for e in g['encounters'] if now - e['at'] < ENC_SAME_SOURCE_DAYS * 864e5}
    found = []                                          # (kind, ref, label, detail), most important first
    for k, f in g['rem_flags'].items():
        if f.get('snoozes', 0) >= ENC_SNOOZE_MIN:
            found.append(('remind', k, f['text'], {'snoozes': f['snoozes']}))
        elif f.get('missed'):
            found.append(('remind', k, f['text'], {'missed': True}))
    game_todo_seen(g)
    today = datetime.date.today()
    olds = sorted((v['day'], k, v['text']) for k, v in g['todo_seen'].items()
                  if (today - datetime.date.fromisoformat(v['day'])).days >= ENC_TODO_OLD_DAYS)
    for d, k, t in olds:
        found.append(('todo', k, t, {'days': (today - datetime.date.fromisoformat(d)).days}))
    gap_days = game_last_log_gap()
    if gap_days is None or gap_days >= ENC_LOG_GAP_DAYS:
        found.append(('log', 'daylog', 'Day log', {'days': gap_days}))
    found = [f for f in found if (f[0], f[1]) not in recent]
    if found:
        kind, ref, label, detail = found[0]
    elif random.random() < ENC_WILD_CHANCE:            # a wild one: a random area (Battle Net picks the viruses by "seed")
        kind, ref, label = 'wild', 'wild-%d' % now, 'Wild virus'
        detail = {'area': random.choice(ENC_AREAS)}
    else:
        return {'encounter': None, 'reason': 'none'}
    detail['seed'] = random.randint(0, 9999)           # which viruses and which of her lines (same on a retry)
    roll = random.random()                             # rare surprises
    if roll < ENC_AMBUSH_CHANCE:
        detail['variant'] = 'ambush'
    elif roll < ENC_AMBUSH_CHANCE + ENC_STRONG_CHANCE:
        detail['variant'] = 'strong'
    e = {'id': 'e' + format(now % 36 ** 7, 'x'), 'kind': kind, 'ref': ref, 'label': label[:200], 'detail': detail,
         'day': today.isoformat(), 'at': now, 'status': 'offered'}
    g['encounters'].append(e)
    g['enc_last'] = now
    g['enc_next'] = now + int(game_enc_wait_m() * 60e3)
    day['enc_offered'] = day.get('enc_offered', 0) + 1
    return {'encounter': e}


def game_clean_name(s, most):
    """A name as the story shows it: letters, digits, space ' . - only, single spaces, at most `most` letters."""
    name = re.sub(r"[^\w '.-]", '', str(s or ''))
    return re.sub(r'\s+', ' ', name).strip()[:most]


def game_clean_text(s, most):
    """One introduction answer: plain text on one line, at most `most` letters."""
    return re.sub(r'\s+', ' ', re.sub(r'[\x00-\x1f\x7f]', ' ', str(s or ''))).strip()[:most]


def game_setup(g, b):
    """First-open setup, one screen at a time. Each screen saves its answer and moves setup_step on, so a closed
    app opens at the same screen again. {replay: true} starts it again (the test button in the Case file).
    Setup only ever changes: operator, look, intro, the active persona (which one, and its name), setup_done
    and setup_step. Zenny, level, chapters, scraps, encounters, the shop, areas and quiet_on are never touched."""
    if b.get('replay') is True:
        g['setup_done'] = False
        g['setup_step'] = 'welcome'
        return {'setup_step': 'welcome'}
    if g.get('setup_done') is True:
        raise ValueError('Setup is already done.')
    step = str(b.get('step', ''))
    if step not in SETUP_STEPS:
        raise ValueError('Unknown setup step.')
    out = {}
    if step in ('name', 'meet'):            # your name (same field and rule as the Case file), required
        name = game_clean_name(b.get('name'), GAME_OP_NAME_MAX)
        if not name:
            raise ValueError('Give your name.')
        g['operator'] = out['operator'] = name
    elif step == 'look':
        if b.get('look') not in SETUP_LOOKS:
            raise ValueError('Pick one of the looks.')
        g['look'] = out['look'] = b['look']
    elif step == 'persona':                 # the persona list's own switch (personas.json), nothing new
        r = personas_change({'action': 'activate', 'id': str(b.get('id', ''))})
        if not r.get('ok'):
            raise ValueError(r.get('error') or 'No such persona.')
        out['active'] = r['active']
    elif step == 'pulse_name':              # the active persona's name; "Use defaults" = IRIS
        name = SETUP_AGENT_DEFAULT if b.get('defaults') is True else game_clean_name(b.get('name'), SETUP_AGENT_MAX)
        if not name:
            raise ValueError('Give the PULSE a name.')
        d = load_personas()
        act = next((p for p in d['list'] if p['id'] == d['active']), d['list'][0])
        r = personas_change({'action': 'save', 'persona': {**act, 'name': name}, 'activate': True})
        out['name'] = r['persona']['name']
    elif step in ('work', 'sleep', 'help'):  # her three questions about you; text only, kept in the save
        text = game_clean_text(b.get('text'), SETUP_INTRO_MAX)
        if not text:
            raise ValueError('Give an answer.')
        g['intro'][step] = out[step] = text
    if step == 'done':
        g['setup_done'] = True
        g['setup_step'] = 'done'
    else:
        g['setup_step'] = SETUP_STEPS[SETUP_STEPS.index(step) + 1]
    out['setup_step'] = g['setup_step']
    return out


def game_op(g, b):
    """Apply one named change to the game state. Returns what happened."""
    op = str(b.get('op', ''))
    if op == 'award':                       # a real thing done in PULSE: {kind, ref, text?, late?}
        return game_award(g, b)
    if op == 'battle':                      # Battle Net: {result: 'win', area, net, chip?} or {result, encounter}
        return game_battle(g, b)
    if op == 'buy':                         # the shop: {kind: 'chip'|'upgrade', name}
        return game_buy(g, b)
    if op == 'story':                       # story progress: {seen}, {won}, {done}, and the live story (see game_story)
        return game_story(g, b)
    if op == 'folder':                      # the chip folder was edited: {folder} (also the active preset's folder)
        if b.get('folder') is not None and not isinstance(b.get('folder'), dict):
            raise ValueError('folder must be {chip: count}.')
        g['folder'] = game_clean_folder(b.get('folder'), g['collection'])
        game_presets_fix(g)
        return {}
    if op == 'presets':                     # chip folder presets: {presets: [{name, folder}] (1 to 3), active: 0-2}
        ps = b.get('presets')
        if not isinstance(ps, list) or not ps or not all(isinstance(p, dict) for p in ps):
            raise ValueError('presets must be a list of 1 to %d {name, folder}.' % GAME_PRESETS_MAX)
        clean = []
        for i, p in enumerate(ps[:GAME_PRESETS_MAX]):
            if p.get('folder') is not None and not isinstance(p.get('folder'), dict):
                raise ValueError('Each preset folder must be {chip: count}.')
            clean.append({'name': game_preset_name(p.get('name'), i),
                          'folder': game_clean_folder(p.get('folder'), g['collection'])})
        try:
            act = int(b.get('active', g.get('preset_active', 0)) or 0)
        except (TypeError, ValueError):
            act = 0
        act = max(0, min(act, len(clean) - 1))
        g['presets'], g['preset_active'] = clean, act
        g['folder'] = dict(clean[act]['folder'])
        return {}
    if op == 'new_game':                    # Battle Net "New game": cleared nets and the boss reset.
        g['wave'] = 0                       # Zenny, EXP, level, upgrades, chips owned and the folder all stay
        g['areas'] = {a: 0 for a in GAME_ALL_AREAS}     # (chips can be bought now, so they are not taken away)
        g['boss_beaten'] = False
        return {}
    if op == 'migrate':                     # once: copy the browser save {wave, collection, folder} in
        if g['migrated']:
            return {'migrated': False}
        s = b.get('save') or {}
        if not (isinstance(s, dict) and isinstance(s.get('collection'), dict)):
            return {'migrated': False}                 # this browser has no save: leave the chance for one that has
        # merge, never replace: chips earned on the pet page before Battle Net was opened are kept
        wave = max(0, min(int(s.get('wave', 0) or 0), 20))
        theirs = {k: max(0, min(int(v or 0), 99)) for k, v in s['collection'].items() if k in GAME_CHIPS}
        progress = wave > 0 or any(theirs.get(k, 0) > GAME_START_COLLECTION.get(k, 0) for k in theirs)
        g['wave'] = max(g['wave'], wave)
        for k, v in theirs.items():
            g['collection'][k] = max(g['collection'].get(k, 0), v)
        areas, boss, paid = game_areas_from_wave(wave)
        for a, n in (s.get('areas') if isinstance(s.get('areas'), dict) else {}).items():   # a newer browser save
            if a in GAME_AREA_NETS:
                areas[a] = max(areas[a], max(0, min(int(n or 0), GAME_AREA_NETS[a])))
        for a in areas:
            progress = progress or areas[a] > 0
            g['areas'][a] = max(g['areas'][a], areas[a])
        g['boss_beaten'] = g['boss_beaten'] or boss
        g['chip_paid'] += [p for p in paid if p not in g['chip_paid']]
        try:
            g['folder'] = game_clean_folder(s.get('folder') or g['folder'], g['collection'])
        except ValueError:
            pass                                       # an over-full browser folder: keep the vault's folder
        if progress:                                   # a save with nothing in it does not use up the one chance
            g['migrated'] = True
        return {'migrated': progress}
    if op == 'rem_event':                   # a reminder was snoozed or rang late: {event: snooze|late, text}
        key = game_norm(b.get('text', ''))
        if not key:
            raise ValueError('Give the reminder text.')
        f = g['rem_flags'].setdefault(key, {'text': str(b.get('text', ''))[:200], 'snoozes': 0, 'missed': False})
        if b.get('event') == 'snooze':
            if time.time() * 1000 - f.get('snooze_at', 0) > 5000:      # two open tabs report the same tap: count once
                f['snoozes'] = f.get('snoozes', 0) + 1
            f['snooze_at'] = int(time.time() * 1000)
        elif b.get('event') == 'late':
            f['missed'] = True
        else:
            raise ValueError('event must be snooze or late.')
        f['at'] = int(time.time() * 1000)
        return {}
    if op == 'offer':                       # should a virus show up now? {trigger} (older pages: {max_per_day, gap_hours})
        return game_offer(g, b)
    if op == 'operator':                    # your name in the story ({op}): {name}. Empty clears it ("Operator" again)
        name = game_clean_name(b.get('name'), GAME_OP_NAME_MAX)
        g['operator'] = name
        return {'operator': name}
    if op == 'setup':                       # first-open setup on Home: {step, ...} or {replay: true}
        return game_setup(g, b)
    if op == 'quiet':                       # the "Quiet hours" switch on Talk: {on: true or false}
        if not isinstance(b.get('on'), bool):
            raise ValueError('on must be true or false.')
        g['quiet_on'] = b['on']
        return {'quiet_on': g['quiet_on']}
    if op == 'later':                       # "Later" on the encounter card: {id}
        for e in g['encounters']:
            if e['id'] == str(b.get('id', '')) and e['status'] == 'offered':
                e['status'] = 'later'
        return {}
    raise ValueError('Unknown op.')


# ---------- reminders (Termux:API notifications, saved so they survive a restart) ----------
REMIND_FILE = os.path.join(AVATAR, 'reminders.json')
PERSONA_FILE = os.path.join(AVATAR, 'persona.json')      # read once by the first-start import; now kv 'persona'
PERSONA_DEFAULT = {'name': 'PULSE-X',
    'text': 'a brave, cheerful net agent hero. Speak with courage and warmth, like a teammate: short, upbeat lines, the occasional "Let\'s go!" or "Power up!".'}
PERSONA_MAX = 400

# ---------- persona list: each character = personality + art + skills ----------
# Stored in the database (kv 'personas', imported once from personas.json). The ACTIVE one is also kept as
# kv 'persona', so /persona keeps working as before.
PERSONAS_FILE = os.path.join(AVATAR, 'personas.json')
SKILL_KEYS = ('web', 'notes', 'memory', 'docs', 'todo', 'remind', 'log', 'brief', 'deep', 'maths', 'mood', 'battle',
              'brainstorm', 'game')      # 0.9.15: no 'health' skill
LOOKS = ('iris',)                       # pet portrait art packs on this server


def clean_persona(p, pid=None):
    name = str(p.get('name', '')).strip()[:20]
    text = str(p.get('text', '')).strip()[:PERSONA_MAX]
    if not name or not text:
        raise ValueError('Give a name and a personality.')
    sk = p.get('skills') or {}
    return {'id': pid or str(p.get('id') or '') or re.sub(r'\W+', '', name.lower())[:12] + format(int(datetime.datetime.now().timestamp()) % 36 ** 4, 'x'),
            'name': name, 'text': text,
            'role': str(p.get('role', '')).strip()[:40],
            'greeting': str(p.get('greeting', '')).strip()[:120],
            'look': p.get('look') if p.get('look') in LOOKS else 'iris',
            'skills': {k: bool(sk.get(k, True)) for k in SKILL_KEYS}}


def load_personas():
    try:
        d = json.loads(db().kv_get('personas') or '{}')
        if d.get('list'):
            return d
    except Exception:
        pass
    # first time: start from the current persona, plus the classic PULSE-X
    cur = load_persona()
    first = clean_persona({**cur, 'role': 'Personal assistant' if cur['name'] == 'IRIS' else 'Companion',
                           'greeting': 'Hey. What do you need?'}, pid='iris' if cur['name'] == 'IRIS' else 'main')
    pulse = clean_persona({**PERSONA_DEFAULT, 'role': 'Battle agent', 'greeting': 'PULSE-X online. Let\'s go!',
}, pid='pulsex')
    lst = [first] + ([pulse] if first['name'] != 'PULSE-X' else [])
    return {'active': first['id'], 'list': lst}


def save_personas(d):
    act = next((p for p in d['list'] if p['id'] == d['active']), d['list'][0])
    with db().tx():
        db().kv_set('personas', json.dumps(d, ensure_ascii=False, indent=1))
        db().kv_set('persona', json.dumps({'name': act['name'], 'text': act['text']}, ensure_ascii=False))   # /persona


def personas_change(b):
    d = load_personas()
    action = str(b.get('action', ''))
    if action == 'save':
        p = b.get('persona') or {}
        old = next((x for x in d['list'] if x['id'] == p.get('id')), None)
        new = clean_persona(p, pid=old['id'] if old else None)
        if old:
            d['list'][d['list'].index(old)] = new
        else:
            d['list'].append(new)
        if b.get('activate'):
            d['active'] = new['id']
        save_personas(d)
        return {'ok': True, 'persona': new, 'active': d['active']}
    pid = str(b.get('id', ''))
    found = next((x for x in d['list'] if x['id'] == pid), None)
    if not found:
        return {'ok': False, 'error': 'No such persona.'}
    if action == 'activate':
        d['active'] = pid
    elif action == 'delete':
        if pid == d['active']:
            return {'ok': False, 'error': 'That one is in use. Switch to another persona first.'}
        d['list'].remove(found)
    else:
        return {'ok': False, 'error': 'Unknown action.'}
    save_personas(d)
    return {'ok': True, 'active': d['active']}


def load_persona():
    try:
        d = json.loads(db().kv_get('persona') or 'null')
        return {'name': str(d.get('name', PERSONA_DEFAULT['name']))[:20], 'text': str(d.get('text', PERSONA_DEFAULT['text']))[:PERSONA_MAX]}
    except Exception:
        return dict(PERSONA_DEFAULT)
_timers = {}

def load_reminders():
    try:
        with open(REMIND_FILE, encoding='utf-8') as f:
            return json.load(f)
    except Exception:
        return []

def save_reminders(items):
    os.makedirs(os.path.dirname(REMIND_FILE), exist_ok=True)
    with open(REMIND_FILE, 'w', encoding='utf-8') as f:
        json.dump(items, f, indent=1)

def parse_when(when):
    """'15:30', '9am', '9:05 pm', or 'in 20 minutes' / 'in 2 hours' -> datetime (local)."""
    now = datetime.datetime.now()
    w = (when or '').strip().lower()
    m = re.match(r'in\s+(\d+)\s*(minute|min|hour|hr)s?$', w)
    if m:
        n = int(m.group(1))
        return now + datetime.timedelta(minutes=n if m.group(2).startswith('min') else n * 60)
    m = re.match(r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)?$', w)
    if not m:
        raise ValueError('Time not understood: ' + when)
    h, mi = int(m.group(1)), int(m.group(2) or 0)
    if m.group(3) == 'pm' and h < 12: h += 12
    if m.group(3) == 'am' and h == 12: h = 0
    if h > 23 or mi > 59:
        raise ValueError('Time not understood: ' + when)
    t = now.replace(hour=h, minute=mi, second=0, microsecond=0)
    if t <= now:
        t += datetime.timedelta(days=1)          # next occurrence of that time
    return t

def fire_reminder(item):
    try:
        subprocess.run(['termux-notification', '--title', 'PULSE reminder',
                        '--content', item['text'], '--id', str(item['id'])], timeout=10)
    except Exception:
        pass                                     # Termux:API missing: the reminder stays listed
    items = [r for r in load_reminders() if r['id'] != item['id']]
    save_reminders(items)

def schedule(item):
    delay = max(0.0, datetime.datetime.fromisoformat(item['at']).timestamp() - datetime.datetime.now().timestamp())
    t = threading.Timer(delay, fire_reminder, [item])
    t.daemon = True
    t.start()
    _timers[item['id']] = t

def restore_reminders():
    for r in load_reminders():
        schedule(r)

# Calendar apps we know. The key is what you say in chat; the value is the Android package name.
CAL_APPS = {
    'microsoft': 'com.microsoft.office.outlook',
    'outlook': 'com.microsoft.office.outlook',
    'samsung': 'com.samsung.android.calendar',
    'google': 'com.google.android.calendar',
}

def installed_packages():
    try:
        out = subprocess.run(['pm', 'list', 'packages'], capture_output=True, text=True, timeout=15).stdout
        return set(l.split(':', 1)[1].strip() for l in out.splitlines() if ':' in l)
    except Exception:
        return set()

def calendar_choices():
    have = installed_packages()
    return [{'key': k, 'package': v, 'installed': v in have, 'chosen': v == settings.get('calendar')}
            for k, v in CAL_APPS.items() if k != 'outlook']

def open_calendar_event(item):
    """Open the phone's calendar 'new event' screen, filled in for the reminder time.
    You tap Save in the calendar app; the calendar then reminds you on its own."""
    start = datetime.datetime.fromisoformat(item['at'])
    end = start + datetime.timedelta(minutes=15)
    ms = lambda d: str(int(d.timestamp() * 1000))
    cmd = ['am', 'start', '-a', 'android.intent.action.INSERT',
           '-t', 'vnd.android.cursor.item/event',
           '--es', 'title', 'PULSE: ' + item['text'],
           '--es', 'description', 'Reminder set by PULSE',
           '--el', 'beginTime', ms(start), '--el', 'endTime', ms(end)]
    pkg = settings.get('calendar', '')
    try:
        if pkg:
            # use the chosen app; if it is not installed, fall back to Android's app chooser
            r = subprocess.run(cmd + ['-p', pkg], timeout=10, capture_output=True)
            if r.returncode == 0:
                return True
        subprocess.run(cmd, timeout=10, capture_output=True)
        return True
    except Exception:
        return False

def add_reminder(text, when, calendar=True):
    t = parse_when(when)
    items = load_reminders()
    item = {'id': int(datetime.datetime.now().timestamp() * 1000) % 2147483647,
            'text': text.strip()[:200], 'at': t.isoformat(timespec='minutes')}
    items.append(item)
    save_reminders(items)
    schedule(item)
    item['calendar_opened'] = open_calendar_event(item) if calendar else False
    return item


class H(BaseHTTPRequestHandler):
    def _send(self, code, obj):
        data = json.dumps(obj).encode('utf-8')
        self.send_response(code)
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _body(self):
        n = int(self.headers.get('Content-Length', 0) or 0)
        try:
            return json.loads(self.rfile.read(n).decode('utf-8') or '{}')
        except Exception:
            return {}

    def _blocked(self, path):
        """Refuse callers outside PULSE_ALLOW, and phone-only routes on the server."""
        if not client_allowed(self.client_address[0]):
            self._send(403, {'error': 'Not allowed from this address.'})
            return True
        if ROLE == 'server' and path in PHONE_ONLY:
            self._send(404, {'error': 'Phone-only feature: use the bridge on the phone.'})
            return True
        return False

    def do_OPTIONS(self):
        if not client_allowed(self.client_address[0]):
            self._send(403, {'error': 'Not allowed from this address.'})
            return
        self._send(204, {})

    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        q = urllib.parse.parse_qs(u.query).get('q', [''])[0].strip()
        if self._blocked(u.path):
            return
        try:
            if u.path == '/status':
                self._send(200, {'vault': VAULT, 'vault_ok': vault_ok(), 'web': settings['web'],
                                 'memory_file': memory_path() if (vault_ok() or True) else ''})
            elif u.path == '/memory':
                self._send(200, {'text': read_memory()})
            elif u.path == '/calendar':
                self._send(200, {'chosen': settings.get('calendar', ''), 'apps': calendar_choices()})
            elif u.path == '/vault':
                files = vault_files() if vault_ok() else []
                self._send(200, {'vault': os.path.basename(VAULT.rstrip('/')), 'vault_ok': vault_ok(),
                                 'files': files[:500]})
            elif u.path in ('/notes', '/notes/get', '/notes/find', '/memory/list', '/db/status'):
                self._agent_get(u.path, urllib.parse.parse_qs(u.query))
            elif u.path == '/persona':
                self._send(200, load_persona())
            elif u.path == '/personas':
                d = load_personas()
                self._send(200, {'active': d['active'], 'list': d['list'], 'skills': list(SKILL_KEYS),
                                 'looks': list(LOOKS)})
            elif u.path == '/reminders':
                self._send(200, {'results': load_reminders()})
            elif u.path == '/recall':
                self._send(200, {'results': recall(q)})
            elif u.path == '/profile':                # your background: core + the topics that match the question
                self._send(200, profile_for(q))
            elif u.path == '/ideas':
                if not vault_ok():
                    self._send(404, {'error': 'Vault folder not found: ' + VAULT})
                else:
                    self._send(200, {'text': ideas_text()})
            elif u.path == '/notes/search':
                if not vault_ok():
                    self._send(404, {'error': 'Vault folder not found: ' + VAULT})
                else:
                    self._send(200, {'results': search_notes(q)})
            elif u.path == '/game':                   # PET game state (PULSE/Game.json)
                if not vault_ok():
                    self._send(404, {'error': 'Vault folder not found: ' + VAULT})
                else:
                    with GAME_LOCK:
                        g = game_load()
                        if game_todo_seen(g) or db().kv_get('game') is None:
                            game_save(g)
                        self._send(200, game_view(g))
            elif u.path in ('/todo', '/log', '/brief', '/remind', '/feedback') and not vault_ok():
                self._send(404, {'error': 'Vault folder not found: ' + VAULT})
            elif u.path == '/feedback':
                self._send(200, fb_for(q, urllib.parse.parse_qs(u.query).get('persona', [''])[0]))
            elif u.path == '/todo':
                self._send(200, todo_items())
            elif u.path == '/remind':
                self._send(200, {'items': [r for r in rem_items() if not r['done']]})
            elif u.path == '/log':
                d = urllib.parse.parse_qs(u.query).get('date', [''])[0]
                day = datetime.date.fromisoformat(d) if d else datetime.date.today()
                self._send(200, {'date': day.isoformat(), 'lines': log_read(day)})
            elif u.path == '/brief':
                today = datetime.date.today()
                rem = [r for r in rem_items() if not r['done'] and r['kind'] == 'reminder'
                       and datetime.datetime.fromtimestamp(r['at'] / 1000).date() == today]
                self._send(200, {'todo': todo_items()['open'], 'log': log_read(today),
                                 'recent': recent_notes(),
                                 'reminders': [datetime.datetime.fromtimestamp(r['at'] / 1000).strftime('%H:%M') + ' ' + r['text'] for r in rem]})
            elif u.path == '/snapshot':
                todos = todo_items().get('open', []) if vault_ok() else []
                rem = [r for r in rem_items() if not r.get('done') and r.get('kind') == 'reminder']
                rem.sort(key=lambda x: x.get('at', 0))
                self._send(200, {
                    'todo': todos,
                    'todo_count': len(todos),
                    'next_reminder': rem[0] if rem else None,
                    'reminders': rem[:5]
                })
            elif u.path == '/search':
                if not settings['web']:
                    self._send(403, {'error': 'Web search is switched off.'})
                elif not q:
                    self._send(400, {'error': 'Empty query.'})
                else:
                    self._send(200, {'results': web_search(q)})
            else:
                self._send(404, {'error': 'Unknown path.'})
        except Exception as e:
            self._send(500, {'error': str(e)})

    def do_POST(self):
        u = urllib.parse.urlparse(self.path)
        if self._blocked(u.path):
            return
        if u.path == '/doc':                          # a document upload: the body is the file itself
            try:
                if not vault_ok():
                    return self._send(404, {'error': 'Vault folder not found: ' + VAULT})
                n = int(self.headers.get('Content-Length', 0) or 0)
                if n <= 0 or n > DOC_MAX:
                    return self._send(400, {'error': 'The file is empty or bigger than 25 MB.'})
                data = self.rfile.read(n)
                name = urllib.parse.parse_qs(u.query).get('name', ['document'])[0]
                r = doc_save(name, data)
                return self._send(200, r)
            except ValueError as e:
                return self._send(400, {'error': str(e)})
            except Exception as e:
                return self._send(500, {'error': 'Could not read the document: %s' % e})
        b = self._body()
        try:
            if u.path in ('/notes/save', '/notes/delete', '/memory/add', '/memory/edit', '/memory/delete',
                          '/export', '/import'):
                return self._agent_post(u.path, b)
            if u.path == '/doc/summary':
                self._send(200, doc_summary(str(b.get('note', '')), str(b.get('summary', ''))))
                return
            if u.path == '/persona':
                name = str(b.get('name', '')).strip()[:20]
                text = str(b.get('text', '')).strip()
                if not name or not text:
                    self._send(400, {'error': 'Give a name and a personality.'})
                elif len(text) > PERSONA_MAX:
                    self._send(400, {'error': 'Personality is too long (max %d characters). Shorter is faster.' % PERSONA_MAX})
                else:
                    db().kv_set('persona', json.dumps({'name': name, 'text': text}, ensure_ascii=False))
                    try:                        # keep the persona list in step: update the active card
                        d = load_personas()
                        for p in d['list']:
                            if p['id'] == d['active']:
                                p['name'], p['text'] = name, text
                        save_personas(d)
                    except Exception:
                        pass
                    self._send(200, {'ok': True, 'persona': {'name': name, 'text': text}})
            elif u.path == '/personas':
                try:
                    r = personas_change(b)
                    self._send(200 if r['ok'] else 400, r)
                except ValueError as e:
                    self._send(400, {'ok': False, 'error': str(e)})
            elif u.path == '/calendar':
                key = str(b.get('app', '')).strip().lower()
                if key == 'off' or key == '':
                    settings['calendar'] = ''
                elif key in CAL_APPS:
                    settings['calendar'] = CAL_APPS[key]
                else:
                    self._send(400, {'error': 'Unknown calendar app. Use: microsoft, samsung, google, or off.'})
                    return
                save_settings()
                self._send(200, {'chosen': settings.get('calendar', ''), 'apps': calendar_choices()})
            elif u.path == '/reminder':
                text = str(b.get('text', '')).strip()
                when = str(b.get('when', '')).strip()
                if not text or not when:
                    self._send(400, {'error': 'Need text and time.'})
                else:
                    try:
                        self._send(200, {'ok': True, 'reminder': add_reminder(text, when)})
                    except ValueError as e:
                        self._send(400, {'error': str(e)})
            elif u.path == '/web':
                settings['web'] = bool(b.get('enabled', False))
                save_settings()
                self._send(200, {'web': settings['web']})
            elif u.path == '/memory':
                text = str(b.get('text', '')).strip()
                if not text:
                    self._send(400, {'error': 'Nothing to remember.'})
                else:
                    add_memory(text)
                    self._send(200, {'ok': True, 'file': memory_path()})
            elif u.path == '/game':                   # one named change to the PET game (see game_op)
                if not vault_ok():
                    self._send(404, {'error': 'Vault folder not found: ' + VAULT})
                else:
                    try:
                        with GAME_LOCK:
                            g = game_load()
                            r = game_op(g, b)
                            if not r.pop('_nosave', False):    # a plain "no" changes nothing: the file is left alone
                                game_save(g)
                        self._send(200, {'ok': True, **r, 'game': game_view(g)})
                    except (ValueError, TypeError) as e:
                        self._send(400, {'ok': False, 'error': str(e)})
            elif u.path in ('/todo', '/log', '/remind', '/feedback') and not vault_ok():
                self._send(404, {'error': 'Vault folder not found: ' + VAULT})
            elif u.path == '/todo':
                action = str(b.get('action', 'add'))
                text = str(b.get('text', '')).strip()
                if action not in ('add', 'done', 'remove') or not text:
                    self._send(400, {'error': 'Give action (add, done or remove) and text.'})
                else:
                    r = todo_change(action, text)
                    r.update(todo_items())
                    self._send(200 if r['ok'] else 404, r)
            elif u.path == '/remind':
                action = str(b.get('action', ''))
                if action not in ('add', 'done', 'cancel'):
                    self._send(400, {'error': 'Give action: add, done or cancel.'})
                else:
                    r = rem_change(action, b)
                    self._send(200 if r['ok'] else 404, r)
            elif u.path == '/memory/forget':
                gone = forget_memory(str(b.get('text', 'last')).strip() or 'last', dry=bool(b.get('dry')))
                self._send(200 if gone else 404, {'ok': bool(gone), 'forgot': gone} if gone else {'ok': False, 'error': 'Nothing like that in memory.'})
            elif u.path == '/feedback':
                self._send(200, fb_add(b))
            elif u.path == '/log':
                text = str(b.get('text', '')).strip()
                if not text:
                    self._send(400, {'error': 'Nothing to log.'})
                else:
                    self._send(200, {'ok': True, 'path': log_add(text)})
            elif u.path == '/ideas':
                text = str(b.get('text', '')).strip()
                if not vault_ok():
                    self._send(404, {'error': 'Vault folder not found: ' + VAULT})
                elif not text:
                    self._send(400, {'error': 'Nothing to save.'})
                else:
                    self._send(200, {'ok': True, 'path': ideas_add(str(b.get('topic', 'Ideas'))[:120], text[:4000])})
            elif u.path == '/note':
                text = str(b.get('text', '')).strip()
                if not text:
                    self._send(400, {'error': 'Empty note.'})
                else:
                    rel = save_note(str(b.get('title', 'Note')), text)
                    self._send(200, {'ok': True, 'path': rel})
            else:
                self._send(404, {'error': 'Unknown path.'})
        except Exception as e:
            self._send(500, {'error': str(e)})

    # ---------- the Agent page: notes, memory facts, export and import (listed at the top of this file) ----------
    def _agent_get(self, path, qs):
        arg = lambda k, d='': qs.get(k, [d])[0].strip()
        def num(k, d, lo, hi):
            try:
                return max(lo, min(int(arg(k) or d), hi))
            except ValueError:
                return d
        st = db()
        if path == '/notes':
            self._send(200, st.note_list(kind=arg('kind'), tag=arg('tag'), limit=num('limit', 50, 1, 500),
                                         offset=num('offset', 0, 0, 10 ** 7), trash=arg('trash') in ('1', 'true')))
        elif path == '/notes/get':
            n = None
            if arg('id'):
                try:
                    n = st.note_get(id=int(arg('id')), with_trash=True)
                except ValueError:
                    n = None
            elif arg('title'):
                n = st.note_get(title=arg('title'), with_trash=True)
            if n:
                self._send(200, {'note': n})
            else:
                self._send(404, {'error': 'No such note.'})
        elif path == '/notes/find':
            res, fts = st.note_search(arg('q'), limit=num('limit', 20, 1, 200), kind=arg('kind'))
            self._send(200, {'results': res, 'fts': fts})
        elif path == '/memory/list':
            self._send(200, {'items': st.facts()})
        elif path == '/db/status':
            self._send(200, {'db': st.path, 'schema': st.schema_version(), 'fts': st.fts, 'journal': st.journal,
                             'counts': st.counts(), 'imports': st.import_log(10)})

    def _agent_post(self, path, b):
        st = db()
        def note_id(v):
            if v in (None, ''):
                return None
            if not st.note_row(id=int(v)):
                raise ValueError('No such note.')
            return int(v)
        try:
            if path == '/notes/save':
                tags = b.get('tags')
                if tags is not None and not isinstance(tags, (list, str)):
                    raise ValueError('tags must be a list or a string.')
                body = b.get('body')
                if body is not None and len(str(body)) > 2000000:
                    raise ValueError('The note is too long.')
                n = st.note_save(title=str(b['title']) if b.get('title') is not None else None,
                                 body=None if body is None else str(body), tags=tags,
                                 kind=str(b['kind']) if b.get('kind') else None,
                                 id=int(b['id']) if b.get('id') not in (None, '') else None)
                self._send(200, {'ok': True, 'note': st.note_get(id=n['id'])})
            elif path == '/notes/delete':
                ok = st.note_delete(int(b.get('id')), restore=b.get('restore') is True)
                self._send(200 if ok else 404, {'ok': ok} if ok else {'ok': False, 'error': 'No such note.'})
            elif path == '/memory/add':
                text = str(b.get('text', '')).strip().replace('\n', ' ')
                if not text:
                    raise ValueError('Nothing to remember.')
                item = st.fact_add(text[:1000], day=str(b['day'])[:10] if b.get('day') else None,
                                   note_id=note_id(b.get('note_id')))
                self._send(200, {'ok': True, 'item': item})
            elif path == '/memory/edit':
                text = b.get('text')
                if text is not None:
                    text = str(text).strip().replace('\n', ' ')[:1000]
                    if not text:
                        raise ValueError('The fact cannot be empty (delete it instead).')
                item = st.fact_edit(int(b.get('id')), text=text,
                                    day=str(b['day'])[:10] if b.get('day') is not None else None,
                                    note_id=note_id(b.get('note_id')) if 'note_id' in b else False)
                self._send(200 if item else 404, {'ok': True, 'item': item} if item else {'ok': False, 'error': 'No such fact.'})
            elif path == '/memory/delete':
                ok = st.fact_delete(int(b.get('id')))
                self._send(200 if ok else 404, {'ok': ok} if ok else {'ok': False, 'error': 'No such fact.'})
            elif path == '/export':
                self._send(200, export_notes())
            elif path == '/import':
                self._send(200, import_notes(b.get('folder')))
        except KeyError as e:
            self._send(404, {'ok': False, 'error': str(e.args[0]) if e.args else 'Not found.'})
        except (ValueError, TypeError) as e:
            self._send(400, {'ok': False, 'error': str(e)})

    def log_message(self, *args):
        pass


if __name__ == '__main__':
    st = db()                          # opens pulse.db; the first start copies the old vault files in (read only)
    print('PULSE bridge (%s) on http://%s:%d  vault=%s  vault_ok=%s  web=%s  allow=%s  db=%s  fts=%s'
          % (ROLE, BIND, PORT, VAULT, vault_ok(), settings['web'],
             ','.join(str(n) for n in ALLOW) or 'any', st.path, st.fts), flush=True)
    if ROLE != 'server':
        restore_reminders()            # PHONE-ONLY: reminders use Termux notifications
    ThreadingHTTPServer((BIND, PORT), H).serve_forever()
