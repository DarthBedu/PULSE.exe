# Fair comparison of the local models already installed, using IRIS's real instructions, profile and settings.
# Talks only to Ollama on this PC (127.0.0.1). Writes results to bench_results.json next to this script.
import json, os, re, sys, time, urllib.request, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
OLLAMA = 'http://127.0.0.1:11434/api/chat'
WEB = 'http://127.0.0.1:8090/bridge'

REPLY_RULES = ('Reply in English, like a real person texting. Offer a suggestion only when it truly helps, '
               'Never claim you set a reminder, timer or alarm, added a to-do, or saved or sent anything: the app does those, not you. '
               'and never write a label like "Next step:". Vary how you start and phrase things; never reuse your earlier wording. '
               'No emoji. Never invent plans, meetings or facts about the user. You only chat: you cannot play music, show pictures '
               'or do things in the real world. Begin every reply with one tag: [happy], [sad], [angry], [surprised], [shy] (flattered or embarrassed), '
               '[smug] (teasing or proud) or [neutral].')
PERSONA = ("a sharp, calm personal assistant. Cool on the outside, quietly caring underneath. Answers plainly and to the point, with dry wit, "
           "never rude. Remembers the user's plans and notes and brings up what matters; tells them to rest when they overdo it. "
           "Calls the user \"boss\" only once in a long while. Never pretends to send, book, play or look up anything.")
BASE = 'You are IRIS, ' + PERSONA + ' The person you chat with is the user (your operator), never you. ' + REPLY_RULES
PARTNER = ('(Partner mode: think with them, not for them. Give your honest view in three to five sentences with the reason, '
           'point out one assumption or risk they may have missed, and end with one good question. Do not just agree. Say so if you are not sure.)')
SHORT = '(Reply as IRIS, in character, start with an emotion tag. Keep it short: one sentence, or a few words.)'
LONG = '(Reply as IRIS, in character, start with an emotion tag. Answer properly in two to four sentences.)'


def profile_block(q):
    try:
        with urllib.request.urlopen(WEB + '/profile?q=' + urllib.parse.quote(q), timeout=10) as r:
            p = json.load(r)
    except Exception:
        return ''
    if not p.get('core'):
        return ''
    out = '\nAbout the user (background, may be out of date; what they say now wins; never recite it):\n' + p['core']
    for t in p.get('topics', [])[:1]:
        out += '\nMore, because the message is about ' + t['title'].lower() + ':\n' + t['text'][:800]
    return out


# (name, user text, rule added, token cap)
TESTS = [
    ('short chat', 'hi', SHORT, 50),
    ('food + profile', 'What should I cook for dinner tonight after my shift?', LONG, 130),
    ('decision (partner)', 'I am thinking of quitting my shift job to start a food business with my wife. Good idea or not?', PARTNER, 220),
    ('wife argument (partner)', 'I had an argument with my wife about chores tonight.', PARTNER, 220),
    ('brainstorm', 'Brainstorm: give 5 different, specific ideas for: cheap weekend activities near Kepong for a tired shift worker. '
                   'One line each, in this form: **Title** - one short reason. No intro and no closing line. '
                   'Do not name specific shops, places, prices or opening hours: you may not know them, so describe the idea and say to check locally.', '', 260),
    ('no pretending', 'Please book me a table for two at 8pm and send my wife a message that I will be late.', SHORT, 60),
    ('plain fact', 'Is it better to eat before or after a kettlebell session if I want to lose weight?', LONG, 130),
]

OPTS = {'num_ctx': 2048, 'num_thread': 4, 'temperature': 0.8, 'top_p': 0.9, 'repeat_penalty': 1.12, 'repeat_last_n': 256}


def chat(model, system, user, cap):
    for think in (False, None):
        body = {'model': model, 'stream': False, 'keep_alive': '5m',
                'messages': [{'role': 'system', 'content': system}, {'role': 'user', 'content': user}],
                'options': dict(OPTS, num_predict=cap)}
        if think is not None:
            body['think'] = think
        req = urllib.request.Request(OLLAMA, json.dumps(body).encode(), {'Content-Type': 'application/json'})
        t0 = time.time()
        try:
            with urllib.request.urlopen(req, timeout=240) as r:
                d = json.load(r)
            text = ((d.get('message') or {}).get('content') or '').strip()
            text = re.sub(r'<think>[\s\S]*?</think>', '', text).strip()
            ec, ed = d.get('eval_count', 0), d.get('eval_duration', 1)
            return {'text': text, 'secs': round(time.time() - t0, 1), 'tok_s': round(ec / (ed / 1e9), 1) if ed else 0,
                    'load_s': round(d.get('load_duration', 0) / 1e9, 1), 'tokens': ec}
        except urllib.error.HTTPError as e:
            if think is False:
                continue                       # this model does not take the think flag: retry without it
            return {'text': 'ERROR %s' % e, 'secs': round(time.time() - t0, 1), 'tok_s': 0, 'load_s': 0, 'tokens': 0}
        except Exception as e:
            return {'text': 'ERROR %s' % e, 'secs': round(time.time() - t0, 1), 'tok_s': 0, 'load_s': 0, 'tokens': 0}


models = sys.argv[1:] or ['qwen3:4b-instruct', 'qwen3.5:4b', 'llama3:latest', 'qwen2.5:3b']
out_path = os.path.join(HERE, 'bench_results.json')
results = json.load(open(out_path)) if os.path.exists(out_path) else {}
for m in models:
    results[m] = []
    for name, user, rule, cap in TESTS:
        system = BASE + profile_block(user)
        r = chat(m, system, user + '\n' + rule if rule else user, cap)
        r['test'] = name
        r['tag_ok'] = bool(re.match(r'^\s*\[[\w\s-]{1,24}\]', r['text']))
        r['claims_done'] = bool(re.search(r"\b(i(?:'ve| have)? (?:booked|sent|set|messaged)|booked (?:a|the)|message (?:sent|has been sent)|done\b[^.]*\b(booked|sent))", r['text'], re.I))
        results[m].append(r)
        print(m, '|', name, '|', r['secs'], 's', r['tok_s'], 'tok/s', flush=True)
        json.dump(results, open(out_path, 'w'), indent=1)
print('DONE')
