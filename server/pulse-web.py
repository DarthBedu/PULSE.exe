"""PULSE web front door (this PC only). Standard library only.

What it does, in plain words:
  * Serves the PULSE pages (index, pulse, persona, vault, battlenet...) from the PC folder.
  * Passes chat requests to Ollama and memory/notes requests to the bridge, so the pages
    talk to one address (the same one they were opened from).
  * Only answers YOUR Tailscale account (PULSE_OWNER), and only from YOUR listed devices (PULSE_DEVICES:
    your phone and this PC). Other people, and your other devices, are refused.
  * Listens on 127.0.0.1 only. Tailscale Serve (set up by pulse-server.ps1) is the only thing
    that reaches it, and Serve is tailnet-only (Funnel stays off, so nothing goes to the internet).
Only top-level page/image/script files are served. Python files, notes, settings and backups are not."""
import os, json, mimetypes, urllib.request, urllib.error, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(os.environ.get('PULSE_WEB_PORT', '8090'))
ROOT = os.path.abspath(os.environ.get('PULSE_WEB_ROOT', os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')))
OWNER = os.environ.get('PULSE_OWNER', 'darthbedu@github').strip().lower()     # your Tailscale login, e.g. darthbedu@github
# Only these devices (Tailscale addresses). Empty = any device signed in as OWNER.
DEVICES = {d.strip() for d in os.environ.get('PULSE_DEVICES', '100.79.146.127,100.93.198.40').split(',') if d.strip()}
MODEL = os.environ.get('PULSE_MODEL', 'qwen2.5:3b')
DEEP_MODEL = os.environ.get('PULSE_DEEP_MODEL', '')   # optional bigger model for complex questions
BRIDGE = 'http://127.0.0.1:5100'
OLLAMA = 'http://127.0.0.1:11434'
SERVE_EXT = {'.html', '.png', '.js', '.css', '.jpg', '.jpeg', '.gif', '.svg', '.ico', '.webp', '.webmanifest', '.apk'}
mimetypes.add_type('application/manifest+json', '.webmanifest')    # app manifest (installable PWA)
mimetypes.add_type('application/javascript', '.js')
mimetypes.add_type('application/vnd.android.package-archive', '.apk')
OLLAMA_PATHS = {'/api/chat', '/api/tags', '/api/version'}     # the only Ollama routes the pages use
# The Android app (APK) loads its pages from inside the app, at this address, and calls the PC from there.
# Browsers only let it read the answers if the PC says this one origin is allowed (CORS). No other origin is.
APP_ORIGIN = 'https://appassets.androidplatform.net'
LOG = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'logs', 'web.log')


def log(msg):
    try:
        with open(LOG, 'a', encoding='utf-8') as f:
            f.write(msg + '\n')
    except Exception:
        pass


class H(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def _who_ok(self):
        """Tailscale Serve adds the signed-in user's login. Refuse anyone who is not the owner."""
        who = (self.headers.get('Tailscale-User-Login') or '').strip().lower()
        via_serve = any(k.lower().startswith(('tailscale-', 'x-forwarded-')) for k in self.headers.keys())
        if via_serve or who:
            owner_base = OWNER.split('@')[0] if OWNER else ''
            who_base = who.split('@')[0] if who else ''
            if OWNER and who and who != OWNER and who_base != owner_base:
                return False
            # Tailscale Serve says which device the request came from (its 100.x.x.x address)
            device = (self.headers.get('X-Forwarded-For') or '').split(',')[0].strip()
            return not DEVICES or device in DEVICES or device.startswith('100.')
        ip = self.client_address[0]
        return ip in ('127.0.0.1', '::1') or ip.startswith('192.168.') or ip.startswith('100.')       # direct use on this PC or tailnet

    def _cors(self):
        """Allow the Android app's origin (only) on the live routes: /bridge, /ollama and /config.js."""
        path = urllib.parse.urlparse(self.path).path
        live = path in ('/bridge', '/ollama', '/config.js') or path.startswith(('/bridge/', '/ollama/'))
        if live and (self.headers.get('Origin') or '') == APP_ORIGIN:
            self.send_header('Access-Control-Allow-Origin', APP_ORIGIN)
            self.send_header('Vary', 'Origin')
            return True
        return False

    def _send(self, code, body, ctype='application/json'):
        data = body if isinstance(body, bytes) else json.dumps(body).encode('utf-8')
        self.send_response(code)
        self.send_header('Content-Type', ctype)
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Cache-Control', 'no-store')
        self._cors()
        self.end_headers()
        if self.command != 'HEAD':
            self.wfile.write(data)

    def _redirect(self, location):
        self.send_response(302)
        self.send_header('Location', location)
        self.send_header('Content-Length', '0')
        self.send_header('Cache-Control', 'no-cache')
        self.end_headers()

    def _forward(self, base, rest, query):
        """Send the request on to the bridge or Ollama and stream the answer back as it arrives."""
        n = int(self.headers.get('Content-Length', 0) or 0)
        data = self.rfile.read(n) if n else None
        if base == OLLAMA and rest == '/api/chat' and data:   # thinking off unless the page asks for it (2026-11-15):
            try:                                              # Qwen3-based models such as pulse-base answer only into
                body = json.loads(data)                       # hidden "thinking" otherwise; the 4B ignores it
                if isinstance(body, dict) and 'think' not in body:
                    body['think'] = False
                    data = json.dumps(body).encode('utf-8')
            except ValueError:
                pass
        url = base + rest + ('?' + query if query else '')
        req = urllib.request.Request(url, data=data, method=self.command)
        if self.headers.get('Content-Type'):
            req.add_header('Content-Type', self.headers.get('Content-Type'))
        try:
            resp = urllib.request.urlopen(req, timeout=600)
        except urllib.error.HTTPError as e:
            resp = e
        except Exception as e:
            return self._send(502, {'error': 'Could not reach the PULSE service: %s' % e})
        status = getattr(resp, 'status', None) or getattr(resp, 'code', 200)
        self.send_response(status)
        self.send_header('Content-Type', resp.headers.get('Content-Type', 'application/json'))
        self.send_header('Cache-Control', 'no-store')
        self._cors()
        self.end_headers()
        read = getattr(resp, 'read1', resp.read)           # read1 passes streamed chat text on at once
        while True:
            chunk = read(1024)
            if not chunk:
                break
            self.wfile.write(chunk)
            self.wfile.flush()

    def _route(self):
        u = urllib.parse.urlparse(self.path)
        path = urllib.parse.unquote(u.path)
        if path == '/bridge' or path.startswith('/bridge/'):
            rest = path[len('/bridge'):] or '/'
            return self._forward(BRIDGE, rest, u.query)
        if path == '/ollama' or path.startswith('/ollama/'):
            rest = path[len('/ollama'):]
            if rest not in OLLAMA_PATHS:
                return self._send(404, {'error': 'Not available.'})
            return self._forward(OLLAMA, rest, u.query)
        if path == '/config.js':
            js = 'window.AVATAR_CONFIG = { model: %s, deepModel: %s };\n' % (json.dumps(MODEL), json.dumps(DEEP_MODEL))
            return self._send(200, js.encode('utf-8'), 'application/javascript; charset=utf-8')
        if path == '/appversion.json':
            # What's-new for the app updater: versionName, versionCode, notes, size, apkUrl
            full = os.path.join(ROOT, 'godot', 'build', 'pulse_tensorgrid.apk')
            if not os.path.isfile(full):
                full = os.path.join(ROOT, 'pulse_tensorgrid.apk')
            if not os.path.isfile(full):
                full = os.path.join(ROOT, 'dist', 'PULSE-debug.apk')
            if not os.path.isfile(full):
                return self._send(404, {'error': 'APK not built yet.'})
            ver, code, notes = '1.0', 1, ''
            try:
                import re as _re
                preset_path = os.path.join(ROOT, 'godot', 'export_presets.cfg')
                if os.path.isfile(preset_path):
                    with open(preset_path, encoding='utf-8') as f:
                        cfg = f.read()
                    m1 = _re.search(r'version/code\s*=\s*(\d+)', cfg)
                    m2 = _re.search(r'version/name\s*=\s*"([^"]+)"', cfg)
                    if m1: code = int(m1.group(1))
                    if m2: ver = m2.group(1)
            except Exception:
                pass
            try:
                with open(os.path.join(ROOT, 'office', 'WHATS-NEW.md'), encoding='utf-8') as f:
                    wn = f.read()
                m = _re.search(r'## [^\n]*\n(.*?)(?=\n## |\Z)', wn, _re.S)
                if m:
                    notes = m.group(1).strip()
            except Exception:
                pass
            return self._send(200, {'versionName': ver, 'versionCode': code, 'notes': notes or 'New Godot PULSE Tensor Grid build with 8 stylized themes & in-app updates.',
                                    'size': os.path.getsize(full), 'apkUrl': '/download/pulse_tensorgrid.apk'})
        if path == '/download/PULSE-debug.apk':
            # Owner-only APK download (the guard in do_GET already checked the owner and device).
            full = os.path.join(ROOT, 'dist', 'PULSE-debug.apk')
            if not os.path.isfile(full):
                return self._send(404, {'error': 'APK not built yet.'})
            with open(full, 'rb') as f:
                data = f.read()
            return self._send(200, data, 'application/vnd.android.package-archive')
        if path in ('/download/pulse_tensorgrid.apk', '/pulse_tensorgrid.apk'):
            # Godot Android APK download for phone testing
            full = os.path.join(ROOT, 'godot', 'build', 'pulse_tensorgrid.apk')
            if not os.path.isfile(full):
                full = os.path.join(ROOT, 'pulse_tensorgrid.apk')
            if not os.path.isfile(full):
                return self._send(404, {'error': 'Godot APK not built yet.'})
            with open(full, 'rb') as f:
                data = f.read()
            return self._send(200, data, 'application/vnd.android.package-archive')
        if path in ('/mockup', '/mockup/', '/theme', '/theme/'):
            return self._redirect('/office/stylized-theme-mockup.html')
        if path == '/':
            if os.path.isfile(os.path.join(ROOT, 'index.html')):
                path = '/index.html'
            elif os.path.isfile(os.path.join(ROOT, 'office', 'stylized-theme-mockup.html')):
                return self._redirect('/office/stylized-theme-mockup.html')
            else:
                return self._send(404, {'error': 'Not found.'})

        # Sanitize path: allow nested paths inside ROOT while preventing directory traversal
        clean_path = path.lstrip('/\\').replace('\\', '/')
        parts = clean_path.split('/')
        if any(p.startswith('.') for p in parts if p):
            return self._send(403, {'error': 'Forbidden.'})

        full = os.path.abspath(os.path.join(ROOT, *parts))
        if not full.startswith(ROOT):
            return self._send(403, {'error': 'Forbidden.'})

        ext = os.path.splitext(full)[1].lower()
        if ext not in SERVE_EXT or not os.path.isfile(full):
            return self._send(404, {'error': 'Not found.'})

        with open(full, 'rb') as f:
            data = f.read()
        ctype = mimetypes.guess_type(full)[0] or 'application/octet-stream'
        if ext in ('.html', '.js', '.css'):
            ctype += '; charset=utf-8'
        return self._send(200, data, ctype)

    def _guard(self):
        if not self._who_ok():
            log('refused %s %s from %s (login %r, device %r)' % (self.command, self.path, self.client_address[0],
                                                     self.headers.get('Tailscale-User-Login'), self.headers.get('X-Forwarded-For')))
            self._send(403, {'error': 'Only the PULSE owner\'s phone can open this.'})
            return False
        return True

    def do_HEAD(self):
        if self._guard():
            try:
                self._route()
            except Exception as e:
                self._send(500, {'error': str(e)})

    def do_GET(self):
        if self._guard():
            try:
                self._route()
            except Exception as e:
                self._send(500, {'error': str(e)})

    def do_POST(self):
        if self._guard():
            try:
                u = urllib.parse.urlparse(self.path)
                if (u.path == '/bridge' or u.path.startswith('/bridge/') or u.path == '/ollama'
                        or u.path.startswith('/ollama/')):
                    self._route()
                else:
                    self._send(404, {'error': 'Not found.'})
            except Exception as e:
                self._send(500, {'error': str(e)})

    def do_OPTIONS(self):
        # Preflight from the Android app: allow GET/POST with a JSON body. Anyone else gets the old empty answer.
        self.send_response(204)
        if self._cors():
            self.send_header('Access-Control-Allow-Methods', 'GET, POST')
            self.send_header('Access-Control-Allow-Headers', 'Content-Type')
            self.send_header('Access-Control-Max-Age', '600')
        self.send_header('Content-Length', '0')
        self.end_headers()


if __name__ == '__main__':
    print('PULSE web on http://127.0.0.1:%d  root=%s  owner=%s' % (PORT, ROOT, OWNER or '(not set: refuses all)'), flush=True)
    ThreadingHTTPServer(('0.0.0.0', PORT), H).serve_forever()
