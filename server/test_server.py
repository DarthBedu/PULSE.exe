"""PULSE home-server checks (this PC). Standard library only. Read-only by default.
Run:  python C:\\Work\\pulse\\server\\test_server.py            (tests via localhost)
      python test_server.py --host 100.93.198.40               (tests via another address)
It never writes memory or notes."""
import json, sys, time, urllib.request, urllib.error, os, importlib.util

HOST = sys.argv[sys.argv.index('--host') + 1] if '--host' in sys.argv else '127.0.0.1'
BRIDGE, OLLAMA = 'http://%s:5100' % HOST, 'http://%s:11434' % HOST
MODEL = 'qwen2.5:3b'
for line in open(os.path.join(os.path.dirname(__file__), 'settings.ps1'), encoding='utf-8'):
    if line.startswith('$PULSE_MODEL'):
        MODEL = line.split("'")[1]
MODEL = os.environ.get('PULSE_TEST_MODEL', MODEL)     # try another model without changing settings
passed = failed = 0


def check(name, ok, detail=''):
    global passed, failed
    passed += ok; failed += not ok
    print('  %s  %-38s %s' % ('PASS' if ok else 'FAIL', name, detail))


def get(url, timeout=8):
    try:
        with urllib.request.urlopen(url, timeout=timeout) as r:
            return r.status, json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b'{}')
    except Exception as e:
        return 0, {'error': str(e)}


def post(url, body, timeout=120):
    req = urllib.request.Request(url, json.dumps(body).encode(), {'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b'{}')
    except Exception as e:
        return 0, {'error': str(e)}


print('Bridge endpoints (%s)' % BRIDGE)
c, d = get(BRIDGE + '/status')
check('/status', c == 200 and {'vault', 'vault_ok', 'web', 'memory_file'} <= set(d), 'vault_ok=%s web=%s' % (d.get('vault_ok'), d.get('web')))
check('web search OFF by default', d.get('web') is False)
c, d = get(BRIDGE + '/memory'); check('/memory', c == 200 and 'text' in d, '%d lines' % len(d.get('text', '').splitlines()))
c, d = get(BRIDGE + '/recall?q=what+is+my+name'); check('/recall', c == 200 and isinstance(d.get('results'), list), '%d hits' % len(d.get('results', [])))
c, d = get(BRIDGE + '/persona'); persona = d
check('/persona', c == 200 and 'name' in d and 'text' in d, d.get('name', ''))
c, d = get(BRIDGE + '/vault'); check('/vault', c == 200 and {'vault', 'vault_ok', 'files'} <= set(d), '%d files' % len(d.get('files', [])))
c, d = get(BRIDGE + '/notes/search?q=test'); check('/notes/search', c == 200 and 'results' in d)
c, d = get(BRIDGE + '/search?q=test'); check('/search blocked while web OFF', c == 403, 'code %d' % c)
c, d = get(BRIDGE + '/reminders'); check('phone-only /reminders off here', c == 404, d.get('error', ''))
c, d = post(BRIDGE + '/reminder', {'text': 'x', 'when': '9am'}); check('phone-only /reminder off here', c == 404)
c, d = get(BRIDGE + '/calendar'); check('phone-only /calendar off here', c == 404)

print('\nOllama (%s)' % OLLAMA)
c, d = get(OLLAMA + '/api/version'); check('/api/version', c == 200, d.get('version', ''))
system = ('You are ' + persona.get('name', 'PULSE-X') + ', ' + persona.get('text', '') +
          ' The person you chat with is the user (your operator), never you. Reply in English, one or two short sentences.'
          ' Begin every reply with one tag: [happy], [sad], [angry], [surprised] or [neutral].')
# same reminder line pulse.html adds to every message
remind = '\n(Reply as %s, in character: one or two short sentences, start with an emotion tag.)' % persona.get('name', 'PULSE-X')
tagged, slowest, tps = 0, 0.0, 0.0
QUESTIONS = ['Who are you?', 'I had a rough day at work.', 'What should we do this weekend?', 'Tell me a fun fact.', 'Good morning!']
for qn in QUESTIONS:
    t = time.time()
    c, d = post(OLLAMA + '/api/chat', {'model': MODEL, 'stream': False, 'keep_alive': '30m',
                'options': {'num_predict': 60, 'num_ctx': 2048, 'num_thread': 4},
                'messages': [{'role': 'system', 'content': system}, {'role': 'user', 'content': qn + remind}]})
    slowest = max(slowest, time.time() - t)
    reply = d.get('message', {}).get('content', '')
    tagged += reply.lstrip().startswith('[')
    tps = d.get('eval_count', 0) / (d.get('eval_duration', 1) / 1e9)
    print('        %-32s -> %s' % (qn, reply[:80].replace('\n', ' ')))
check('chat replies within 15 s', c == 200 and slowest < 15, 'slowest %.1f s' % slowest)
check('speed', tps > 10, '%.0f tokens/s' % tps)
check('replies start with emotion tag', tagged >= 4, '%d of %d' % (tagged, len(QUESTIONS)))

print('\nAddress check (bridge refuses addresses outside PULSE_ALLOW)')
spec = importlib.util.spec_from_file_location('bridge', os.path.join(os.path.dirname(__file__), '..', 'bridge.py'))
os.environ['PULSE_ALLOW'] = '127.0.0.1/32,192.168.100.0/24,100.79.146.127/32'
b = importlib.util.module_from_spec(spec); spec.loader.exec_module(b)
for ip, want in [('127.0.0.1', True), ('192.168.100.42', True), ('100.79.146.127', True),
                 ('100.101.61.5', False), ('8.8.8.8', False), ('192.168.1.5', False)]:
    check('allow %-15s -> %s' % (ip, want), b.client_allowed(ip) == want)

print('\npass %d   fail %d' % (passed, failed))
sys.exit(1 if failed else 0)
