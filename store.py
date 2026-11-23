#!/usr/bin/env python3
"""PULSE store: the bridge's data in one SQLite file (<vault>/PULSE/pulse.db). Standard library only.

Decided 2026-11-15 (office/PLAN-NATIVE-ANDROID.md): PULSE keeps its data in SQLite with notes that work like
Obsidian (Markdown bodies, [[wiki links]] with backlinks, tags, full-text search), instead of loose files.

Tables (schema version in `schema_version`):
  kv            key -> JSON text (game save 'game', persona list 'personas', active persona 'persona', ...)
  notes         title (unique, any case), Markdown body, tags, kind (note, doc, profile), path, created, updated,
                deleted (1 = in the trash)
  links         [[wiki links]] found in each note body (parsed on every save); backlinks come from here
  notes_fts     FTS5 index over notes(title, body), kept in step by triggers. Without FTS5: LIKE search.
  facts         long-term memory, one fact per row; note_id can point at the note it came from
  todos, reminders, day_logs, ideas, health, feedback, docs
  import_log    one row per import or export (the first-start import is kind 'initial')
  import_files  a copy of every text file read by the first-start import (the originals are never changed)

All writes go through Store.tx() (one transaction, BEGIN IMMEDIATE). WAL mode where the file system allows it."""
import os, re, json, sqlite3, threading, datetime, hashlib, contextlib

SCHEMA_VERSION = 1
LINK_RE = re.compile(r'\[\[([^\]\|#\n]+)(?:#[^\]\|\n]*)?(?:\|[^\]\n]*)?\]\]')
TAG_RE = re.compile(r'(?:^|\s)#([A-Za-z][\w/\-]{0,40})')
REM_RE = re.compile(r'^- \[( |x)\] \S+ \S+ (.*?) <!-- at=(\d+) id=(\w+)(?: kind=(\w+))? -->$')
HEALTH_RE = re.compile(r'^- (\d{4}-\d\d-\d\d): (.+?) ([\d.]+(?:/[\d.]+)?) ?(\S*)$')
FM_KEYS = {'title', 'kind', 'tags', 'created', 'updated', 'path'}


def now_iso():
    return datetime.datetime.now().isoformat(timespec='seconds')


def clean_tags(tags):
    """A list of tags: no '#', no spaces, no duplicates, in the order given."""
    if isinstance(tags, str):
        tags = re.split(r'[,\s]+', tags)
    out = []
    for t in tags or []:
        t = re.sub(r'\s+', '-', str(t).strip().lstrip('#'))[:40]
        if t and t not in out:
            out.append(t)
    return out[:30]


def parse_links(body):
    out = []
    for m in LINK_RE.finditer(body or ''):
        t = m.group(1).strip()
        if t.lower().endswith('.md'):
            t = t[:-3]
        if t and t not in out:
            out.append(t[:200])
    return out


def split_front_matter(text):
    """(front matter dict, body). Only a block at the very top between '---' lines counts."""
    if not text.startswith('---'):
        return {}, text
    m = re.match(r'^---[ \t]*\r?\n(.*?)\r?\n---[ \t]*(?:\r?\n|$)', text, re.S)
    if not m:
        return {}, text
    fm, key = {}, None
    for line in m.group(1).splitlines():
        li = re.match(r'^\s+-\s*(.*)$', line)
        if li and key:                                   # "tags:" followed by "  - a" lines
            fm.setdefault(key, [])
            if isinstance(fm[key], list):
                fm[key].append(_fm_value(li.group(1)))
            continue
        kv = re.match(r'^([A-Za-z_][\w\-]*)\s*:\s*(.*)$', line)
        if not kv:
            continue
        key, val = kv.group(1).lower(), kv.group(2).strip()
        if val.startswith('[') and val.endswith(']'):
            fm[key] = [_fm_value(x) for x in val[1:-1].split(',') if x.strip()]
        elif val == '':
            fm[key] = []
        else:
            fm[key] = _fm_value(val)
    return fm, text[m.end():]


def _fm_value(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == '"' and v[-1] == '"':
        try:
            return json.loads(v)
        except ValueError:
            return v[1:-1]
    if len(v) >= 2 and v[0] == "'" and v[-1] == "'":
        return v[1:-1].replace("''", "'")
    return v


def front_matter(note):
    tags = ', '.join(json.dumps(t, ensure_ascii=False) if re.search(r'[,\[\]"\']', t) else t for t in note['tags'])
    return ('---\ntitle: %s\nkind: %s\ntags: [%s]\ncreated: %s\nupdated: %s\npath: %s\n---\n'
            % (json.dumps(note['title'], ensure_ascii=False), note['kind'], tags, note['created'], note['updated'],
               json.dumps(note['path'], ensure_ascii=False)))


def safe_file_name(title):
    s = re.sub(r'[\\/:*?"<>|\x00-\x1f]', '-', title).strip(' .')[:120]
    return s or 'Note'


class Store:
    def __init__(self, path):
        self.path = path
        self.lock = threading.RLock()
        self._depth = 0
        d = os.path.dirname(os.path.abspath(path))
        os.makedirs(d, exist_ok=True)
        self.db = sqlite3.connect(path, check_same_thread=False, isolation_level=None, timeout=10)
        self.db.row_factory = sqlite3.Row
        self.db.execute('PRAGMA busy_timeout=5000')
        try:                                             # some phone file systems cannot do WAL: fall back
            mode = self.db.execute('PRAGMA journal_mode=WAL').fetchone()[0]
        except sqlite3.DatabaseError:
            mode = ''
        if str(mode).lower() != 'wal':
            self.db.execute('PRAGMA journal_mode=DELETE')
        self.journal = str(mode).lower() or 'delete'
        self.db.execute('PRAGMA foreign_keys=ON')
        self.db.execute('PRAGMA synchronous=NORMAL')
        self.fts = self._fts5_available()
        self._migrate()

    # ---------- plumbing ----------
    @contextlib.contextmanager
    def tx(self):
        """One transaction. Nested calls join the outer one."""
        with self.lock:
            if self._depth:
                self._depth += 1
                try:
                    yield self.db
                finally:
                    self._depth -= 1
                return
            self.db.execute('BEGIN IMMEDIATE')
            self._depth = 1
            try:
                yield self.db
            except BaseException:
                self._depth = 0
                self.db.execute('ROLLBACK')
                raise
            self._depth = 0
            self.db.execute('COMMIT')

    def q(self, sql, args=()):
        with self.lock:
            return self.db.execute(sql, args).fetchall()

    def q1(self, sql, args=()):
        with self.lock:
            return self.db.execute(sql, args).fetchone()

    def _fts5_available(self):
        try:
            c = sqlite3.connect(':memory:')
            c.execute('CREATE VIRTUAL TABLE t USING fts5(a)')
            c.close()
            return True
        except sqlite3.DatabaseError:
            return False

    @staticmethod
    def _script(db, sql):
        """Run several statements inside the open transaction (executescript would commit it first)."""
        buf = ''
        for line in sql.splitlines(True):
            buf += line
            if sqlite3.complete_statement(buf):
                db.execute(buf)
                buf = ''
        if buf.strip():
            db.execute(buf)

    def _migrate(self):
        with self.tx() as db:
            db.execute('CREATE TABLE IF NOT EXISTS schema_version (version INTEGER NOT NULL)')
            row = db.execute('SELECT MAX(version) FROM schema_version').fetchone()
            ver = row[0] or 0
            if ver < 1:
                self._script(db, '''
CREATE TABLE IF NOT EXISTS kv (key TEXT PRIMARY KEY, value TEXT NOT NULL, updated TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS notes (
  id INTEGER PRIMARY KEY, title TEXT NOT NULL UNIQUE COLLATE NOCASE, body TEXT NOT NULL DEFAULT '',
  tags TEXT NOT NULL DEFAULT ' ', kind TEXT NOT NULL DEFAULT 'note', path TEXT NOT NULL DEFAULT '',
  created TEXT NOT NULL, updated TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0);
CREATE INDEX IF NOT EXISTS notes_list ON notes (deleted, kind, updated);
CREATE INDEX IF NOT EXISTS notes_path ON notes (path);
CREATE TABLE IF NOT EXISTS links (src INTEGER NOT NULL REFERENCES notes(id) ON DELETE CASCADE,
  dst TEXT NOT NULL COLLATE NOCASE, PRIMARY KEY (src, dst));
CREATE INDEX IF NOT EXISTS links_dst ON links (dst);
CREATE TABLE IF NOT EXISTS facts (id INTEGER PRIMARY KEY, day TEXT NOT NULL DEFAULT '', text TEXT NOT NULL,
  note_id INTEGER REFERENCES notes(id) ON DELETE SET NULL, created TEXT NOT NULL, updated TEXT NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0);
CREATE TABLE IF NOT EXISTS todos (id INTEGER PRIMARY KEY, text TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0,
  done_day TEXT NOT NULL DEFAULT '', created TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS reminders (id TEXT PRIMARY KEY, at INTEGER NOT NULL, text TEXT NOT NULL,
  done INTEGER NOT NULL DEFAULT 0, kind TEXT NOT NULL DEFAULT 'reminder', created TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS day_logs (id INTEGER PRIMARY KEY, day TEXT NOT NULL, time TEXT NOT NULL DEFAULT '',
  text TEXT NOT NULL);
CREATE INDEX IF NOT EXISTS day_logs_day ON day_logs (day);
CREATE TABLE IF NOT EXISTS ideas (id INTEGER PRIMARY KEY, day TEXT NOT NULL, topic TEXT NOT NULL, text TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS health (id INTEGER PRIMARY KEY, day TEXT NOT NULL, metric TEXT, value TEXT, unit TEXT,
  raw TEXT NOT NULL DEFAULT '');
CREATE TABLE IF NOT EXISTS feedback (id INTEGER PRIMARY KEY, data TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS docs (id INTEGER PRIMARY KEY, note_id INTEGER REFERENCES notes(id) ON DELETE SET NULL,
  title TEXT NOT NULL, file TEXT NOT NULL DEFAULT '', pages INTEGER NOT NULL DEFAULT 0, summary TEXT NOT NULL DEFAULT '',
  created TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS import_log (id INTEGER PRIMARY KEY, at TEXT NOT NULL, kind TEXT NOT NULL,
  source TEXT NOT NULL, detail TEXT NOT NULL DEFAULT '{}');
CREATE TABLE IF NOT EXISTS import_files (path TEXT PRIMARY KEY, size INTEGER, mtime TEXT, sha1 TEXT, content TEXT);
''')
                db.execute('INSERT INTO schema_version (version) VALUES (1)')
            # full-text search: (re)made here so a file copied between devices with and without FTS5 still works
            have = db.execute("SELECT name FROM sqlite_master WHERE type='trigger' AND name='notes_fts_ai'").fetchone()
            if self.fts:
                if not have:
                    self._script(db, '''
CREATE VIRTUAL TABLE IF NOT EXISTS notes_fts USING fts5(title, body, content='notes', content_rowid='id',
  tokenize='unicode61 remove_diacritics 2');
CREATE TRIGGER notes_fts_ai AFTER INSERT ON notes BEGIN
  INSERT INTO notes_fts (rowid, title, body) VALUES (new.id, new.title, new.body); END;
CREATE TRIGGER notes_fts_ad AFTER DELETE ON notes BEGIN
  INSERT INTO notes_fts (notes_fts, rowid, title, body) VALUES ('delete', old.id, old.title, old.body); END;
CREATE TRIGGER notes_fts_au AFTER UPDATE OF title, body ON notes BEGIN
  INSERT INTO notes_fts (notes_fts, rowid, title, body) VALUES ('delete', old.id, old.title, old.body);
  INSERT INTO notes_fts (rowid, title, body) VALUES (new.id, new.title, new.body); END;
''')
                    db.execute("INSERT INTO notes_fts (notes_fts) VALUES ('rebuild')")
            elif have:
                for t in ('notes_fts_ai', 'notes_fts_ad', 'notes_fts_au'):
                    db.execute('DROP TRIGGER IF EXISTS ' + t)

    def schema_version(self):
        return self.q1('SELECT MAX(version) FROM schema_version')[0] or 0

    # ---------- key-value (JSON text) ----------
    def kv_get(self, key):
        r = self.q1('SELECT value FROM kv WHERE key = ?', (key,))
        return r[0] if r else None

    def kv_set(self, key, value):
        with self.tx() as db:
            db.execute('INSERT INTO kv (key, value, updated) VALUES (?, ?, ?) '
                       'ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated = excluded.updated',
                       (key, value, now_iso()))

    def kv_delete(self, key):
        with self.tx() as db:
            db.execute('DELETE FROM kv WHERE key = ?', (key,))

    # ---------- notes ----------
    @staticmethod
    def _note(r, body=True):
        n = {'id': r['id'], 'title': r['title'], 'kind': r['kind'], 'tags': r['tags'].split(),
             'path': r['path'], 'created': r['created'], 'updated': r['updated'], 'deleted': bool(r['deleted'])}
        if body:
            n['body'] = r['body']
        return n

    def unique_title(self, base, own_id=None):
        base = (base or 'Note').strip()[:200] or 'Note'
        title, i = base, 2
        while True:
            r = self.q1('SELECT id FROM notes WHERE title = ?', (title,))
            if not r or r['id'] == own_id:
                return title
            title = '%s (%d)' % (base, i)
            i += 1

    def note_row(self, id=None, title=None, path=None):
        if id is not None:
            return self.q1('SELECT * FROM notes WHERE id = ?', (int(id),))
        if title is not None:
            return self.q1('SELECT * FROM notes WHERE title = ?', (title,))
        if path is not None:
            return self.q1('SELECT * FROM notes WHERE path = ? ORDER BY deleted, id LIMIT 1', (path,))
        return None

    def note_save(self, title=None, body=None, tags=None, kind=None, path=None, id=None,
                  created=None, updated=None, unique=False):
        """Create or update one note (by id, else by title). Links are parsed from the body.
        unique=True: a title already used by another note gets ' (2)' etc. instead of updating that note.
        A note in the trash that is saved again comes back out of it."""
        with self.tx() as db:
            row = None
            if id is not None:
                row = db.execute('SELECT * FROM notes WHERE id = ?', (int(id),)).fetchone()
                if not row:
                    raise KeyError('No such note.')
            title = (title if title is not None else (row['title'] if row else '')).strip()[:200]
            if not title:
                raise ValueError('Give the note a title.')
            if row is None and not unique:
                row = db.execute('SELECT * FROM notes WHERE title = ?', (title,)).fetchone()
            if unique:
                title = self.unique_title(title, row['id'] if row else None)
            elif id is not None:
                other = db.execute('SELECT id FROM notes WHERE title = ? AND id != ?', (title, row['id'])).fetchone()
                if other:
                    raise ValueError('Another note already has that title.')
            stamp = now_iso()
            body = body if body is not None else (row['body'] if row else '')
            body = str(body).replace('\r\n', '\n')
            tg = ' %s ' % ' '.join(clean_tags(tags)) if tags is not None else (row['tags'] if row else ' ')
            if tg.strip() == '':
                tg = ' '
            kind = re.sub(r'[^\w\-]', '', str(kind))[:20] if kind else (row['kind'] if row else 'note')
            path = str(path).replace('\\', '/')[:400] if path is not None else (row['path'] if row else '')
            if row:
                db.execute('UPDATE notes SET title=?, body=?, tags=?, kind=?, path=?, updated=?, deleted=0 WHERE id=?',
                           (title, body, tg, kind or 'note', path, updated or stamp, row['id']))
                nid = row['id']
                if created:
                    db.execute('UPDATE notes SET created=? WHERE id=?', (created, nid))
            else:
                cur = db.execute('INSERT INTO notes (title, body, tags, kind, path, created, updated) VALUES (?,?,?,?,?,?,?)',
                                 (title, body, tg, kind or 'note', path, created or updated or stamp, updated or stamp))
                nid = cur.lastrowid
            db.execute('DELETE FROM links WHERE src = ?', (nid,))
            db.executemany('INSERT OR IGNORE INTO links (src, dst) VALUES (?, ?)', [(nid, t) for t in parse_links(body)])
            return self._note(db.execute('SELECT * FROM notes WHERE id = ?', (nid,)).fetchone())

    def note_get(self, id=None, title=None, with_trash=False):
        r = self.note_row(id=id, title=title)
        if not r or (r['deleted'] and not with_trash):
            return None
        n = self._note(r)
        n['links'] = [x[0] for x in self.q('SELECT dst FROM links WHERE src = ? ORDER BY rowid', (r['id'],))]
        t = r['title']
        n['backlinks'] = [{'id': x['id'], 'title': x['title']} for x in self.q(
            'SELECT DISTINCT n.id, n.title FROM links l JOIN notes n ON n.id = l.src '
            'WHERE n.deleted = 0 AND n.id != ? AND (l.dst = ? OR l.dst LIKE ? ESCAPE \'\\\') ORDER BY n.title',
            (r['id'], t, '%/' + t.replace('\\', '\\\\').replace('%', '\\%').replace('_', '\\_')))]
        return n

    def note_list(self, kind='', tag='', limit=50, offset=0, trash=False):
        where, args = ['deleted = ?'], [1 if trash else 0]
        if kind:
            where.append('kind = ?')
            args.append(kind)
        if tag:
            where.append('tags LIKE ?')
            args.append('%% %s %%' % clean_tags([tag])[0] if clean_tags([tag]) else '%')
        w = ' AND '.join(where)
        total = self.q1('SELECT COUNT(*) FROM notes WHERE ' + w, args)[0]
        rows = self.q('SELECT *, substr(body, 1, 200) AS preview, length(body) AS size FROM notes WHERE ' + w +
                      ' ORDER BY updated DESC, id DESC LIMIT ? OFFSET ?', args + [limit, offset])
        items = []
        for r in rows:
            n = self._note(r, body=False)
            n['preview'] = re.sub(r'\s+', ' ', r['preview']).strip()
            n['size'] = r['size']
            items.append(n)
        return {'items': items, 'total': total, 'limit': limit, 'offset': offset}

    def note_delete(self, id, restore=False):
        with self.tx() as db:
            cur = db.execute('UPDATE notes SET deleted = ?, updated = ? WHERE id = ?', (0 if restore else 1, now_iso(), int(id)))
            return cur.rowcount > 0

    def all_notes(self):
        return [self._note(r) for r in self.q('SELECT * FROM notes WHERE deleted = 0 ORDER BY id')]

    def note_search(self, query, limit=10, kind='', snippets=True):
        """Full-text search (FTS5, best first) with highlighted snippets; LIKE search when FTS5 is missing.
        Returns (results, used_fts)."""
        words = [w for w in re.findall(r'\w+', (query or '').lower()) if len(w) > 1][:12]
        if not words:
            return [], self.fts
        kw = ' AND n.kind = ?' if kind else ''
        ka = [kind] if kind else []
        if self.fts:
            match = ' OR '.join('"%s"*' % w.replace('"', '') for w in words)
            try:
                rows = self.q('SELECT n.*, bm25(notes_fts, 5.0, 1.0) AS rank, '
                              "snippet(notes_fts, 1, '[', ']', ' ... ', 16) AS snip FROM notes_fts "
                              'JOIN notes n ON n.id = notes_fts.rowid WHERE notes_fts MATCH ? AND n.deleted = 0' + kw +
                              ' ORDER BY rank LIMIT ?', [match] + ka + [limit])
                return [dict(self._note(r, body=False), snippet=re.sub(r'\s+', ' ', r['snip'] or '').strip(),
                             rank=round(-r['rank'], 3)) for r in rows], True
            except sqlite3.DatabaseError:
                pass                                     # odd query: fall through to LIKE
        conds = ' OR '.join(['n.title LIKE ? OR n.body LIKE ?'] * len(words))
        args = []
        for w in words:
            args += ['%' + w + '%', '%' + w + '%']
        rows = self.q('SELECT n.* FROM notes n WHERE n.deleted = 0' + kw + ' AND (' + conds + ')', ka + args)
        out = []
        for r in rows:
            low, tl = r['body'].lower(), r['title'].lower()
            score = sum(low.count(w) for w in words) + 3 * sum(1 for w in words if w in tl)
            pos = min([low.find(w) for w in words if low.find(w) >= 0] or [0])
            snip = re.sub(r'\s+', ' ', r['body'][max(0, pos - 60):pos + 160]).strip()
            out.append(dict(self._note(r, body=False), snippet=snip, rank=score))
        out.sort(key=lambda x: -x['rank'])
        return out[:limit], False

    def note_candidates(self, words, limit=50):
        """Notes that contain any of the words (for the old /notes/search and recall), FTS first."""
        if self.fts and words:
            match = ' OR '.join('"%s"*' % w.replace('"', '') for w in words)
            try:
                return self.q('SELECT n.* FROM notes_fts JOIN notes n ON n.id = notes_fts.rowid '
                              'WHERE notes_fts MATCH ? AND n.deleted = 0 ORDER BY bm25(notes_fts, 5.0, 1.0) LIMIT ?',
                              (match, limit))
            except sqlite3.DatabaseError:
                pass
        if not words:
            return []
        conds = ' OR '.join(['title LIKE ? OR body LIKE ?'] * len(words))
        args = []
        for w in words:
            args += ['%' + w + '%', '%' + w + '%']
        return self.q('SELECT * FROM notes WHERE deleted = 0 AND (' + conds + ') LIMIT ?', args + [limit])

    # ---------- memory facts ----------
    @staticmethod
    def _fact(r):
        return {'id': r['id'], 'day': r['day'], 'text': r['text'], 'note_id': r['note_id'],
                'note_title': r['note_title'] if 'note_title' in r.keys() else None,
                'created': r['created'], 'updated': r['updated']}

    def facts(self):
        return [self._fact(r) for r in self.q(
            'SELECT f.*, n.title AS note_title FROM facts f LEFT JOIN notes n ON n.id = f.note_id '
            'WHERE f.deleted = 0 ORDER BY f.id')]

    def fact_add(self, text, day=None, note_id=None):
        with self.tx() as db:
            stamp = now_iso()
            cur = db.execute('INSERT INTO facts (day, text, note_id, created, updated) VALUES (?,?,?,?,?)',
                             (datetime.date.today().isoformat() if day is None else day, text, note_id, stamp, stamp))
            return self.fact_get(cur.lastrowid)

    def fact_get(self, fid):
        r = self.q1('SELECT f.*, n.title AS note_title FROM facts f LEFT JOIN notes n ON n.id = f.note_id '
                    'WHERE f.id = ? AND f.deleted = 0', (int(fid),))
        return self._fact(r) if r else None

    def fact_edit(self, fid, text=None, day=None, note_id=False):
        with self.tx() as db:
            r = db.execute('SELECT * FROM facts WHERE id = ? AND deleted = 0', (int(fid),)).fetchone()
            if not r:
                return None
            db.execute('UPDATE facts SET text = ?, day = ?, note_id = ?, updated = ? WHERE id = ?',
                       (r['text'] if text is None else text, r['day'] if day is None else day,
                        r['note_id'] if note_id is False else note_id, now_iso(), r['id']))
            return self.fact_get(r['id'])

    def fact_delete(self, fid):
        with self.tx() as db:
            return db.execute('UPDATE facts SET deleted = 1, updated = ? WHERE id = ? AND deleted = 0',
                              (now_iso(), int(fid))).rowcount > 0

    # ---------- import log ----------
    def log_import(self, kind, source, detail):
        with self.tx() as db:
            db.execute('INSERT INTO import_log (at, kind, source, detail) VALUES (?,?,?,?)',
                       (now_iso(), kind, source, json.dumps(detail, ensure_ascii=False)))

    def import_log(self, limit=20):
        return [{'id': r['id'], 'at': r['at'], 'kind': r['kind'], 'source': r['source'],
                 'detail': json.loads(r['detail'] or '{}')}
                for r in self.q('SELECT * FROM import_log ORDER BY id DESC LIMIT ?', (limit,))]

    def initial_done(self):
        return self.q1("SELECT 1 FROM import_log WHERE kind = 'initial'") is not None

    def counts(self):
        out = {}
        for t in ('notes', 'facts', 'todos', 'reminders', 'day_logs', 'ideas', 'health', 'feedback', 'docs', 'kv'):
            extra = ' WHERE deleted = 0' if t in ('notes', 'facts') else ''
            out[t] = self.q1('SELECT COUNT(*) FROM %s%s' % (t, extra))[0]
        out['trash'] = self.q1('SELECT COUNT(*) FROM notes WHERE deleted = 1')[0]
        return out

    # ---------- export / import as Markdown ----------
    def export_markdown(self, folder):
        """Every note (not the trash) as a .md file with front matter, in the note's own folder."""
        os.makedirs(folder, exist_ok=True)
        used, n = set(), 0
        for note in self.all_notes():
            sub = os.path.dirname(note['path']) if note['path'] else {'doc': 'PULSE/Documents', 'profile': 'PULSE'}.get(
                note['kind'], 'Notes')
            sub = '/'.join(p for p in sub.replace('\\', '/').split('/') if p not in ('', '.', '..'))
            name = safe_file_name(note['title'])
            rel = (sub + '/' if sub else '') + name
            i = 2
            while rel.lower() in used:
                rel = (sub + '/' if sub else '') + '%s (%d)' % (name, i)
                i += 1
            used.add(rel.lower())
            p = os.path.join(folder, *rel.split('/')) + '.md'
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, 'w', encoding='utf-8', newline='\n') as f:
                f.write(front_matter(note) + note['body'])
            n += 1
        self.log_import('export', folder, {'notes': n})
        return n

    def import_markdown(self, folder, skip=None, max_files=5000):
        """Read .md files from a folder (the export format, or any Obsidian folder) into notes.
        Title: front matter 'title', else the file name. An existing title is updated, nothing is deleted."""
        res = {'created': 0, 'updated': 0, 'unchanged': 0, 'skipped': 0, 'files': 0}
        files = []
        for root, dirs, names in os.walk(folder):
            dirs[:] = sorted(d for d in dirs if not d.startswith('.'))
            for nm in sorted(names):
                if nm.lower().endswith('.md'):
                    files.append(os.path.join(root, nm))
        with self.tx():
            for p in files[:max_files]:
                rel = os.path.relpath(p, folder).replace(os.sep, '/')
                if skip and skip(rel):
                    res['skipped'] += 1
                    continue
                res['files'] += 1
                try:
                    if os.path.getsize(p) > 4 * 1024 * 1024:
                        raise ValueError('too big')
                    with open(p, encoding='utf-8', errors='replace') as f:
                        text = f.read().replace('\r\n', '\n')
                except (OSError, ValueError):
                    res['skipped'] += 1
                    continue
                fm, body = split_front_matter(text)
                if set(fm) - FM_KEYS:                      # someone else's front matter: keep it in the body
                    body = text
                title = str(fm.get('title') or os.path.splitext(os.path.basename(p))[0]).strip()[:200] or 'Note'
                tags = fm.get('tags')
                tags = clean_tags(tags if isinstance(tags, list) else str(tags or '')) or clean_tags(TAG_RE.findall(body))
                old = self.note_row(title=title)
                if old and not old['deleted'] and old['body'] == body and old['tags'].split() == tags:
                    res['unchanged'] += 1
                    continue
                mt = datetime.datetime.fromtimestamp(os.path.getmtime(p)).isoformat(timespec='seconds')
                self.note_save(title=title, body=body, tags=tags, kind=str(fm.get('kind') or '') or None,
                               path=(str(fm['path']) if 'path' in fm else rel) if not old else None,
                               created=str(fm['created']) if fm.get('created') else (None if old else mt),
                               updated=str(fm.get('updated') or mt))
                res['updated' if old else 'created'] += 1
            self.log_import('import', folder, res)
        return res


# ---------- the first-start import of the old vault files ----------
def _read_text(p):
    with open(p, encoding='utf-8', errors='replace') as f:
        return f.read()


def _mtime(p):
    return datetime.datetime.fromtimestamp(os.path.getmtime(p)).isoformat(timespec='seconds')


def import_initial(st, vault, vault_ok, memory_fallback, persona_files):
    """Copy every file the old bridge used into the database, in one transaction. The files are only read.
    persona_files: {'personas': path, 'persona': path}. Returns the counts (also written to import_log)."""
    c = {'files': [], 'notes': 0, 'docs': 0, 'facts': 0, 'todos': 0, 'reminders': 0, 'day_logs': 0,
         'ideas': 0, 'health': 0, 'health_unparsed': 0, 'feedback': 0, 'feedback_bad': 0, 'game': 0, 'personas': 0,
         'skipped': []}

    def keep(path, rel, text):
        b = text.encode('utf-8')
        st.db.execute('INSERT OR REPLACE INTO import_files (path, size, mtime, sha1, content) VALUES (?,?,?,?,?)',
                      (rel, os.path.getsize(path), _mtime(path), hashlib.sha1(b).hexdigest(), text))
        c['files'].append(rel)

    def memory_file(path, rel):
        text = _read_text(path)
        keep(path, rel, text)
        stamp = _mtime(path)
        for line in text.splitlines():
            t = line.strip()
            if not t.startswith('- '):
                continue
            m = re.match(r'^- (\d{4}-\d\d-\d\d): (.*)$', t)
            day, body = (m.group(1), m.group(2).strip()) if m else ('', t[2:].strip())
            st.db.execute('INSERT INTO facts (day, text, created, updated) VALUES (?,?,?,?)', (day, body, stamp, stamp))
            c['facts'] += 1

    with st.tx():
        if vault_ok:
            found = []
            for root, dirs, names in os.walk(vault):
                dirs[:] = sorted(d for d in dirs if not d.startswith('.'))
                rel_root = os.path.relpath(root, vault).replace(os.sep, '/')
                if rel_root.split('/')[0].startswith('Export-'):     # an earlier export of this database
                    dirs[:] = []
                    continue
                for nm in sorted(names):
                    if nm.lower().endswith('.md'):
                        found.append((os.path.join(root, nm), (rel_root + '/' + nm) if rel_root != '.' else nm))
            for path, rel in found:
                low = rel.lower()
                try:
                    if low == 'pulse/memory.md':
                        memory_file(path, rel)
                    elif low == 'pulse/to-do.md':
                        text = _read_text(path)
                        keep(path, rel, text)
                        for l in text.splitlines():
                            m = re.match(r'^\s*- \[( |x|X)\] (.+)$', l)
                            if not m:
                                continue
                            item, done_day = m.group(2).strip(), ''
                            d = re.match(r'^(.*) \(done (\d{4}-\d\d-\d\d)\)$', item)
                            if d and m.group(1) != ' ':
                                item, done_day = d.group(1).strip(), d.group(2)
                            st.db.execute('INSERT INTO todos (text, done, done_day, created) VALUES (?,?,?,?)',
                                          (item, 0 if m.group(1) == ' ' else 1, done_day, _mtime(path)))
                            c['todos'] += 1
                    elif low == 'pulse/reminders.md':
                        text = _read_text(path)
                        keep(path, rel, text)
                        for l in text.splitlines():
                            m = REM_RE.match(l.strip())
                            if m:
                                st.db.execute('INSERT OR IGNORE INTO reminders (id, at, text, done, kind, created) '
                                              'VALUES (?,?,?,?,?,?)', (m.group(4), int(m.group(3)), m.group(2),
                                                                       1 if m.group(1) == 'x' else 0,
                                                                       m.group(5) or 'reminder', _mtime(path)))
                                c['reminders'] += 1
                    elif low == 'pulse/ideas.md':
                        text = _read_text(path)
                        keep(path, rel, text)
                        for part in re.split(r'(?m)^## +', text)[1:]:
                            head, _, body = part.partition('\n')
                            m = re.match(r'^(\d{4}-\d\d-\d\d)\s*·\s*(.*)$', head.strip())
                            day, topic = (m.group(1), m.group(2)) if m else ('', head.strip())
                            st.db.execute('INSERT INTO ideas (day, topic, text) VALUES (?,?,?)',
                                          (day, topic, body.strip()))
                            c['ideas'] += 1
                    elif low == 'pulse/health.md':
                        text = _read_text(path)
                        keep(path, rel, text)
                        for l in text.splitlines():
                            t = l.strip()
                            if not t.startswith('- '):
                                continue
                            m = HEALTH_RE.match(t)
                            if m:
                                st.db.execute('INSERT INTO health (day, metric, value, unit, raw) VALUES (?,?,?,?,?)',
                                              (m.group(1), m.group(2), m.group(3), m.group(4), t))
                                c['health'] += 1
                            else:                       # kept word for word, but not read as a number
                                d = re.match(r'^- (\d{4}-\d\d-\d\d):', t)
                                st.db.execute('INSERT INTO health (day, metric, value, unit, raw) VALUES (?,?,?,?,?)',
                                              (d.group(1) if d else '', None, None, None, t))
                                c['health_unparsed'] += 1
                    elif re.match(r'^pulse/daily/\d{4}-\d\d-\d\d\.md$', low):
                        text = _read_text(path)
                        keep(path, rel, text)
                        day = rel[-13:-3]
                        for l in text.splitlines():
                            if l.startswith('- '):
                                t = l[2:].strip()
                                m = re.match(r'^(\d\d:\d\d) (.*)$', t)
                                st.db.execute('INSERT INTO day_logs (day, time, text) VALUES (?,?,?)',
                                              (day, m.group(1), m.group(2)) if m else (day, '', t))
                                c['day_logs'] += 1
                    else:
                        text = _read_text(path).replace('\r\n', '\n')
                        keep(path, rel, text)
                        title = os.path.splitext(os.path.basename(rel))[0]
                        is_doc = re.match(r'^pulse/documents/[^/]+\.md$', low) is not None
                        kind = 'profile' if low == 'pulse/profile.md' else 'doc' if is_doc else 'note'
                        fm, body = split_front_matter(text)
                        if set(fm) - FM_KEYS:
                            body = text
                        tags = fm.get('tags')
                        tags = clean_tags(tags if isinstance(tags, list) else str(tags or '')) or clean_tags(TAG_RE.findall(body))
                        mt = _mtime(path)
                        n = st.note_save(title=str(fm.get('title') or title), body=body, tags=tags, kind=kind, path=rel,
                                         created=mt, updated=mt, unique=True)
                        c['notes'] += 1
                        if is_doc:
                            f = re.search(r'Original: \[\[(files/[^\]]+)\]\]', body)
                            s = re.search(r'## Summary\n\n(.*?)\n\n## Text', body, re.S)
                            summary = s.group(1).strip() if s else ''
                            if summary == '(IRIS adds a summary here.)':
                                summary = ''
                            st.db.execute('INSERT INTO docs (note_id, title, file, pages, summary, created) VALUES (?,?,?,?,?,?)',
                                          (n['id'], n['title'], ('PULSE/Documents/' + f.group(1)) if f else '',
                                           max(1, body.count('--- page ')), summary, mt))
                            c['docs'] += 1
                except (OSError, UnicodeError) as e:
                    c['skipped'].append('%s (%s)' % (rel, e.__class__.__name__))
            fb = os.path.join(vault, 'PULSE', 'Feedback', 'feedback.jsonl')
            if os.path.isfile(fb):
                text = _read_text(fb)
                keep(fb, 'PULSE/Feedback/feedback.jsonl', text)
                for l in text.splitlines():
                    if not l.strip():
                        continue
                    try:
                        item = json.loads(l)
                        if not isinstance(item, dict):
                            raise ValueError
                    except ValueError:
                        c['feedback_bad'] += 1
                        continue
                    st.db.execute('INSERT INTO feedback (data) VALUES (?)', (json.dumps(item, ensure_ascii=False),))
                    c['feedback'] += 1
            gp = os.path.join(vault, 'PULSE', 'Game.json')
            if os.path.isfile(gp):
                text = _read_text(gp)
                keep(gp, 'PULSE/Game.json', text)
                try:
                    ok = isinstance(json.loads(text), dict)
                except ValueError:
                    ok = False
                st.kv_set('game' if ok else 'game.broken-import', text)
                c['game'] = 1 if ok else 0
        elif memory_fallback and os.path.isfile(memory_fallback):
            memory_file(memory_fallback, memory_fallback)
        for key, p in persona_files.items():
            if p and os.path.isfile(p):
                try:
                    text = _read_text(p)
                    d = json.loads(text)
                    if isinstance(d, dict):
                        keep(p, p, text)
                        st.kv_set(key, json.dumps(d, ensure_ascii=False))
                        if key == 'personas':
                            c['personas'] = len(d.get('list') or [])
                except (OSError, ValueError):
                    c['skipped'].append(p)
        st.log_import('initial', vault if vault_ok else (memory_fallback or ''), c)
    return c
