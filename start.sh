#!/data/data/com.termux/files/usr/bin/bash
# PULSE launcher: choose model and vault, start services, run tests.

AVATAR_DIR="$HOME/avatar"
SETTINGS="$AVATAR_DIR/settings.env"
OLLAMA_URL="http://localhost:11434/api/version"
BRIDGE_URL="http://localhost:5100/status"
WEB_PORT=8080

MODEL="qwen2.5:0.5b"
VAULT="$HOME/storage/shared/Documents/PulseVault"
SERVER=""      # home server address, e.g. 100.93.198.40. Empty = everything runs on this phone.
[ -f "$SETTINGS" ] && . "$SETTINGS"

save_settings() {
  printf 'MODEL="%s"\nVAULT="%s"\nSERVER="%s"\n' "$MODEL" "$VAULT" "$SERVER" > "$SETTINGS"
}

# Models installed where chat runs: on the home server if one is set, else on this phone.
chat_models() {
  if [ -n "$SERVER" ]; then
    curl -s -m 5 "http://$SERVER:11434/api/tags" | python -c "import sys,json
try:
  [print(m['name']) for m in json.load(sys.stdin).get('models',[])]
except Exception: pass"
  else
    ollama list 2>/dev/null | awk 'NR>1 && $1!=""{print $1}'
  fi
}

set_server() {
  echo
  echo "Home server address now: ${SERVER:-none (everything on this phone)}"
  echo "Type the PC's Tailscale address (e.g. 100.93.198.40) or home Wi-Fi address,"
  read -rp "or 'off' to run everything on the phone again: " a
  if [ "$a" = "off" ]; then SERVER=""; save_settings; echo "Home server off."
  elif [ -n "$a" ]; then
    SERVER="$a"; save_settings
    if curl -s -o /dev/null -m 5 "http://$SERVER:5100/status"; then echo "Server found at $SERVER."
    else echo "Saved, but the server did not answer at $SERVER:5100 (is the PC on, Tailscale connected?)."; fi
  fi
  echo "Choose 5 (Start) to apply."
  pause
}

pause() { read -rp "Press Enter to continue..." _; }
ollama_up() { curl -s -o /dev/null -m 3 "$OLLAMA_URL"; }
bridge_up() { curl -s -o /dev/null -m 3 "$BRIDGE_URL"; }
web_up() { curl -s -o /dev/null -m 3 "http://localhost:$WEB_PORT/pulse.html"; }

ensure_ollama() {
  if ! ollama_up; then
    OLLAMA_ORIGINS="*" nohup ollama serve > "$HOME/ollama.log" 2>&1 &
    for i in $(seq 1 20); do ollama_up && break; sleep 1; done
  fi
}

choose_model() {
  [ -z "$SERVER" ] && ensure_ollama
  local models=() name
  while read -r name; do
    [ -n "$name" ] && models+=("$name")
  done < <(chat_models)

  echo
  if [ -n "$SERVER" ]; then echo "Chat models on the home server ($SERVER):"; else echo "Chat models:"; fi
  local i
  for i in "${!models[@]}"; do echo "  $((i+1))) ${models[$i]}"; done
  local new=$(( ${#models[@]} + 1 ))
  echo "  $new) Download a new model"
  echo "  0) Back"
  read -rp "Choose: " c

  if [ -z "$c" ] || [ "$c" = "0" ]; then return; fi
  if [ "$c" = "$new" ]; then
    read -rp "Model name, e.g. qwen2.5:1.5b: " name
    if [ -n "$name" ] && ollama pull "$name"; then
      MODEL="$name"; save_settings; echo "Model set to $MODEL"
    fi
  elif [[ "$c" =~ ^[0-9]+$ ]] && [ "$c" -ge 1 ] && [ "$c" -le "${#models[@]}" ]; then
    MODEL="${models[$((c-1))]}"; save_settings
    echo "Model set to $MODEL"
  else
    echo "Invalid choice."
  fi
  pause
}

choose_vault() {
  local base="$HOME/storage/shared/Documents" dirs=() d i mark
  echo
  echo "Current vault: $VAULT"
  if [ ! -d "$HOME/storage/shared" ]; then
    echo "Termux cannot see phone storage yet. Run: termux-setup-storage"
    pause; return
  fi
  if [ -d "$base" ]; then
    while IFS= read -r d; do dirs+=("$d"); done < <(find "$base" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)
  fi
  echo "Folders in Documents:"
  for i in "${!dirs[@]}"; do
    mark=""
    [ -d "${dirs[$i]}/.obsidian" ] && mark="  <- Obsidian vault"
    echo "  $((i+1))) $(basename "${dirs[$i]}")$mark"
  done
  local other=$(( ${#dirs[@]} + 1 ))
  echo "  $other) Type a folder path"
  echo "  0) Back"
  read -rp "Choose: " c
  if [ -z "$c" ] || [ "$c" = "0" ]; then return; fi
  if [ "$c" = "$other" ]; then
    read -rp "Full path to the vault folder: " d
    d="${d/#\~/$HOME}"
    if [ -d "$d" ]; then VAULT="$d"; save_settings; echo "Vault set to $VAULT"
    else echo "That folder does not exist."; fi
  elif [[ "$c" =~ ^[0-9]+$ ]] && [ "$c" -ge 1 ] && [ "$c" -le "${#dirs[@]}" ]; then
    VAULT="${dirs[$((c-1))]}"; save_settings
    echo "Vault set to $VAULT"
  else
    echo "Invalid choice."
  fi
  pause
}

# ---------- model tools ----------
# Suggested models for a Galaxy S24+ (12 GB RAM). Sizes are approximate downloads.
SUGGEST=(
  "qwen2.5:0.5b|0.4 GB|Fastest. Basic answers, weak in Malay."
  "qwen2.5:1.5b|1.0 GB|Good balance. Better Malay. Recommended for most."
  "qwen2.5:3b|2.0 GB|Smarter. Noticeably slower to start replying."
  "hf.co/bartowski/Qwen_Qwen3.5-4B-GGUF:Q4_K_M|2.7 GB|Strongest here. Slowest. May show hidden thinking."
)

installed_models() { ollama list 2>/dev/null | awk 'NR>1 && $1!=""{print $1}'; }

add_model() {
  ensure_ollama
  echo
  echo "Suggested models for this phone:"
  local i name size note
  for i in "${!SUGGEST[@]}"; do
    IFS='|' read -r name size note <<< "${SUGGEST[$i]}"
    local mark=""
    installed_models | grep -qx "$name" && mark="  [installed]"
    echo "  $((i+1))) $name ($size)$mark"
    echo "       $note"
  done
  local other=$(( ${#SUGGEST[@]} + 1 ))
  echo "  $other) Type another model name"
  echo "  0) Back"
  read -rp "Choose: " c
  if [ -z "$c" ] || [ "$c" = "0" ]; then return; fi
  if [ "$c" = "$other" ]; then
    read -rp "Model name (e.g. qwen2.5:1.5b): " name
  elif [[ "$c" =~ ^[0-9]+$ ]] && [ "$c" -ge 1 ] && [ "$c" -le "${#SUGGEST[@]}" ]; then
    IFS='|' read -r name size note <<< "${SUGGEST[$((c-1))]}"
  else
    echo "Invalid choice."; pause; return
  fi
  [ -z "$name" ] && return
  echo "Downloading $name ... (keep Termux open)"
  if ollama pull "$name"; then
    echo "Installed: $name"
    read -rp "Use it as the chat model now? (y/n): " yn
    if [ "$yn" = "y" ] || [ "$yn" = "Y" ]; then MODEL="$name"; save_settings; echo "Active model: $MODEL"; fi
  else
    echo "Download failed. Check the name and your internet."
  fi
  pause
}

remove_model() {
  ensure_ollama
  local models=() name
  while read -r name; do [ -n "$name" ] && models+=("$name"); done < <(installed_models)
  echo
  if [ ${#models[@]} -eq 0 ]; then echo "No models installed."; pause; return; fi
  echo "Installed models (the active one is marked):"
  local i mark
  for i in "${!models[@]}"; do
    mark=""; [ "${models[$i]}" = "$MODEL" ] && mark="  <- active"
    echo "  $((i+1))) ${models[$i]}$mark"
  done
  echo "  0) Back"
  read -rp "Remove which number? " c
  if [ -z "$c" ] || [ "$c" = "0" ]; then return; fi
  if ! [[ "$c" =~ ^[0-9]+$ ]] || [ "$c" -lt 1 ] || [ "$c" -gt "${#models[@]}" ]; then
    echo "Invalid choice."; pause; return
  fi
  local target="${models[$((c-1))]}"
  read -rp "Delete $target from the phone? Type YES to confirm: " yes
  if [ "$yes" != "YES" ]; then echo "Cancelled."; pause; return; fi
  if ollama rm "$target"; then
    echo "Removed $target."
    if [ "$target" = "$MODEL" ]; then
      local next; next=$(installed_models | head -n 1)
      if [ -n "$next" ]; then MODEL="$next"; else MODEL="qwen2.5:0.5b"; fi
      save_settings
      echo "That was the active model. Now using: $MODEL"
      [ -z "$next" ] && echo "No other model is installed. Use option 2 to add one."
    fi
  else
    echo "Could not remove $target."
  fi
  pause
}

stop_all() {
  # kill -9 also clears stopped (T state) processes, which pkill alone can miss
  for pat in "ollama serve" "http.server" "bridge.py"; do
    pkill -9 -f "$pat" 2>/dev/null
  done
  sleep 1
  echo "Stopped."
}

run_tests() {
  if [ -x "$AVATAR_DIR/test_all.sh" ]; then
    AVATAR_DIR="$AVATAR_DIR" bash "$AVATAR_DIR/test_all.sh" --all
  else
    echo "test_all.sh not found in $AVATAR_DIR. Copy it there to run tests."
  fi
}


# Write bridge.py from inside this script if it is not already in ~/avatar
ensure_bridge_file() {
  if [ ! -f "$AVATAR_DIR/bridge.py" ]; then
    mkdir -p "$AVATAR_DIR"
    cat > "$AVATAR_DIR/bridge.py" << 'BRIDGE_PY_EOF'
#!/usr/bin/env python3
"""PULSE bridge: long-term memory, Obsidian notes and optional web search.
Runs in Termux with the Python standard library only. Listens on localhost:5100."""
import os, re, json, html, datetime, threading, subprocess, urllib.request, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HOME = os.path.expanduser('~')
VAULT = os.path.expanduser(os.environ.get('PULSE_VAULT', '~/storage/shared/Documents/PulseVault'))
SETTINGS_FILE = os.path.join(HOME, 'avatar', 'bridge_settings.json')
FALLBACK_MEMORY = os.path.join(HOME, 'avatar', 'memory.md')
PORT = 5100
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


def memory_path():
    # Memory lives in the vault when there is one, otherwise next to the page
    return os.path.join(pulse_dir(), 'Memory.md') if vault_ok() else FALLBACK_MEMORY


def read_memory(max_lines=40):
    try:
        with open(memory_path(), encoding='utf-8') as f:
            lines = [l.strip() for l in f if l.strip().startswith('- ')]
        return '\n'.join(lines[-max_lines:])
    except FileNotFoundError:
        return ''


def add_memory(text):
    path = memory_path()
    new = not os.path.exists(path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'a', encoding='utf-8') as f:
        if new:
            f.write('# PULSE Memory\n\nThings PULSE was asked to remember.\n\n')
        f.write('- %s: %s\n' % (datetime.date.today().isoformat(), text.strip().replace('\n', ' ')))


def save_note(title, text):
    if not vault_ok():
        raise RuntimeError('Vault folder not found: ' + VAULT)
    safe = re.sub(r'[^\w \-]', '', title).strip()[:60] or 'Note'
    folder = os.path.join(pulse_dir(), 'Notes')
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, safe + '.md')
    stamp = datetime.datetime.now().strftime('%Y-%m-%d %H:%M')
    with open(path, 'a', encoding='utf-8') as f:
        f.write('\n## %s\n%s\n' % (stamp, text.strip()))
    return os.path.relpath(path, VAULT)


def search_notes(query, limit=5):
    words = [w for w in re.findall(r'\w+', query.lower()) if len(w) > 2]
    if not words or not vault_ok():
        return []
    hits, seen = [], 0
    for root, dirs, files in os.walk(VAULT):
        dirs[:] = [d for d in dirs if not d.startswith('.')]     # skip .obsidian, .trash
        for name in files:
            if not name.lower().endswith('.md'):
                continue
            seen += 1
            if seen > 3000:
                break
            path = os.path.join(root, name)
            try:
                with open(path, encoding='utf-8', errors='ignore') as f:
                    text = f.read(200000)
            except Exception:
                continue
            low = text.lower()
            score = sum(low.count(w) for w in words) + 3 * sum(1 for w in words if w in name.lower())
            if score <= 0:
                continue
            pos = min([low.find(w) for w in words if low.find(w) >= 0] or [0])
            start = max(0, pos - 80)
            snippet = re.sub(r'\s+', ' ', text[start:start + 320]).strip()
            hits.append({'title': name[:-3], 'path': os.path.relpath(path, VAULT),
                         'snippet': snippet, 'score': score})
    hits.sort(key=lambda h: -h['score'])
    return hits[:limit]


STOP = set('the and for are you your what who when where how why does did can could would should this that with from about tell me my is it in on at to of a an be do'.split())
SYN = {'pet': ['cat', 'dog', 'animal'], 'cat': ['pet'], 'dog': ['pet'], 'home': ['house', 'address'],
       'house': ['home'], 'work': ['job', 'office'], 'job': ['work'], 'birthday': ['born', 'birth']}

def recall(query, limit=5):
    """Return the memory lines and note snippets that best match the question (word match, no AI)."""
    words = [w for w in re.findall(r'[a-z0-9]+', query.lower()) if len(w) > 2 and w not in STOP]
    if not words:
        return []
    terms = set(words)
    for w in words:
        terms.update(SYN.get(w, []))
    hits = []
    # 1) memory lines (short, so every word counts)
    try:
        with open(memory_path(), encoding='utf-8') as f:
            for line in f:
                t = line.strip()
                if not t.startswith('- '):
                    continue
                low = t.lower()
                score = sum(1 for w in terms if w in low)
                if score:
                    hits.append({'source': 'memory', 'text': t[2:], 'score': score + 0.5})
    except FileNotFoundError:
        pass
    # 2) notes in the vault (matching snippet only)
    if vault_ok():
        for h in search_notes(query, limit=limit):
            if h['path'].replace('\\', '/').endswith('PULSE/Memory.md'):
                continue                      # already counted as memory above
            hits.append({'source': 'note:' + h['title'], 'text': h['snippet'], 'score': 1.0})
    hits.sort(key=lambda h: -h['score'])
    return hits[:limit]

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


# ---------- reminders (Termux:API notifications, saved so they survive a restart) ----------
REMIND_FILE = os.path.join(HOME, 'avatar', 'reminders.json')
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

    def do_OPTIONS(self):
        self._send(204, {})

    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        q = urllib.parse.parse_qs(u.query).get('q', [''])[0].strip()
        try:
            if u.path == '/status':
                self._send(200, {'vault': VAULT, 'vault_ok': vault_ok(), 'web': settings['web'],
                                 'memory_file': memory_path() if (vault_ok() or True) else ''})
            elif u.path == '/memory':
                self._send(200, {'text': read_memory()})
            elif u.path == '/calendar':
                self._send(200, {'chosen': settings.get('calendar', ''), 'apps': calendar_choices()})
            elif u.path == '/reminders':
                self._send(200, {'results': load_reminders()})
            elif u.path == '/recall':
                self._send(200, {'results': recall(q)})
            elif u.path == '/notes/search':
                if not vault_ok():
                    self._send(404, {'error': 'Vault folder not found: ' + VAULT})
                else:
                    self._send(200, {'results': search_notes(q)})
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
        b = self._body()
        try:
            if u.path == '/calendar':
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

    def log_message(self, *args):
        pass


if __name__ == '__main__':
    print('PULSE bridge on http://127.0.0.1:%d  vault=%s  vault_ok=%s  web=%s'
          % (PORT, VAULT, vault_ok(), settings['web']), flush=True)
    restore_reminders()
    ThreadingHTTPServer(('127.0.0.1', PORT), H).serve_forever()
BRIDGE_PY_EOF
    echo "Created $AVATAR_DIR/bridge.py"
  fi
}

start_all() {
  ensure_bridge_file
  save_settings
  stop_all >/dev/null
  sleep 1

  export OLLAMA_MAX_LOADED_MODELS=1
  export OLLAMA_ORIGINS="*"

  if [ -n "$SERVER" ]; then
    # Home server mode: chat, memory, notes, persona and web search run on the PC.
    echo "Using home server $SERVER for chat and memory (phone Ollama not started)."
    if curl -s -o /dev/null -m 5 "http://$SERVER:11434/api/version"; then echo "Home server Ollama: OK"
    else echo "Home server not answering at $SERVER (PC off, or Tailscale not connected?)."; fi
  else
  echo "Starting Ollama..."
  nohup ollama serve > "$HOME/ollama.log" 2>&1 &
  for i in $(seq 1 30); do ollama_up && break; sleep 1; done
  if ! ollama_up; then
    echo "Ollama did not start. See ~/ollama.log"
    return 1
  fi

  if ! ollama list 2>/dev/null | awk 'NR>1{print $1}' | grep -qx "$MODEL"; then
    echo "Downloading $MODEL (first time only)..."
    ollama pull "$MODEL" || { echo "Pull failed."; return 1; }
  fi
  fi

  # PHONE-ONLY: the phone bridge always runs, because reminders and calendar need Android.
  # In home server mode the pages use it ONLY for /reminder and /calendar.
  echo "Starting PULSE bridge (memory, notes, web switch)..."
  if [ -f "$AVATAR_DIR/bridge.py" ]; then
    PULSE_VAULT="$VAULT" nohup python "$AVATAR_DIR/bridge.py" > "$HOME/bridge.log" 2>&1 &
    for i in $(seq 1 10); do bridge_up && break; sleep 1; done
    if bridge_up; then
      if [ -d "$VAULT" ]; then echo "Bridge ready. Vault: $VAULT"
      else echo "Bridge ready, but the vault folder was not found: $VAULT"; fi
    else
      echo "Bridge did not start. See ~/bridge.log"
    fi
  else
    echo "bridge.py not found in $AVATAR_DIR, skipping."
  fi

  # Tell the pages which model to use
  # Tell the pages which model and which server to use (the ONE place the address is stored)
  if [ -n "$SERVER" ]; then
    printf 'window.AVATAR_CONFIG = { model: "%s", server: "%s" };\n' "$MODEL" "$SERVER" > "$AVATAR_DIR/config.js"
  else
    printf 'window.AVATAR_CONFIG = { model: "%s" };\n' "$MODEL" > "$AVATAR_DIR/config.js"
  fi

  echo "Starting web server..."
  cd "$AVATAR_DIR" || return 1
  nohup python -m http.server $WEB_PORT > "$AVATAR_DIR/http.log" 2>&1 &
  for i in $(seq 1 10); do web_up && break; sleep 1; done
  if ! web_up; then
    echo "Web server did not start. See $AVATAR_DIR/http.log"
  fi

  echo
  echo "Running checks..."
  run_tests
  echo
  echo "Ready. Open one of these in your browser:"
  echo "  Hub:    http://localhost:$WEB_PORT/index.html"
  echo "  Pet:    http://localhost:$WEB_PORT/pulse.html"
  echo "  Game:   http://localhost:$WEB_PORT/battlenet.html"
}

while true; do
  clear
  echo "=============================="
  echo "        PULSE LAUNCHER"
  echo "=============================="
  echo " Model : $MODEL"
  echo " Vault : $VAULT"
  echo " Server: ${SERVER:-none (all on phone)}"
  echo
  echo " 1) Choose the active model"
  echo " 2) Add a model (suggested for your phone)"
  echo " 3) Remove a model (from the phone)"
  echo " 4) Set Obsidian vault folder"
  echo " 5) Start (runs checks after)"
  echo " 6) Stop"
  echo " 7) Run checks only"
  echo " 8) Quit (servers keep running)"
  echo " 9) Home server address (PC)"
  echo
  read -rp "Select: " opt
  case "$opt" in
    1) choose_model ;;
    2) add_model ;;
    3) remove_model ;;
    4) choose_vault ;;
    5) start_all; pause ;;
    6) stop_all; pause ;;
    7) run_tests; pause ;;
    8) exit 0 ;;
    9) set_server ;;
  esac
done
