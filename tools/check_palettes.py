#!/usr/bin/env python3
"""0.9.11 (2026-11-19) PULSE colour schemes: contrast check (WCAG 2 relative luminance).

Reads every palette in nav.js (PTHEME PALETTES) and checks:
  main text   >= 4.5 : text, muted, gold, cyan on every background (bg, deep, panel, panel2, panel3); onGold on gold
  accents     >= 3.0 : line, ok, bad on every background (borders, status words); alert, dim, player, enemy, warm on bg
                       (alert bars, locked items, battle sides)
  player and enemy are different colours.
Usage: python tools/check_palettes.py [path/to/nav.js] [--json out.json]. Exit code 1 if any check fails.
"""
import json, re, sys, os

def lum(hexc):
    h = hexc.lstrip('#')
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)

def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)

TEXT = ['text', 'muted', 'gold', 'cyan']
ACC_ALL = ['line', 'ok', 'bad']
BACKS = ['bg', 'deep', 'panel', 'panel2', 'panel3']
ACCENTS = ['alert', 'dim', 'player', 'enemy', 'warm']

def palettes(nav_text):
    out = {}
    for m in re.finditer(r"^\s*(\w+): \{ name: '([^']+)', (.*?) \}", nav_text, re.M):
        pid, name, body = m.group(1), m.group(2), m.group(3)
        cols = dict(re.findall(r"(\w+): '(#[0-9a-fA-F]{6})'", body))
        if 'bg' in cols and 'text' in cols:
            out[pid] = {'name': name, **cols}
    return out

def check(p):
    rows, fails = [], []
    for t in TEXT:
        worst = min((ratio(p[t], p[b]), b) for b in BACKS)
        rows.append((t + ' on panels (worst: ' + worst[1] + ')', round(worst[0], 2), 4.5))
    rows.append(('onGold on gold', round(ratio(p['onGold'], p['gold']), 2), 4.5))
    for a in ACC_ALL:
        worst = min((ratio(p[a], p[b]), b) for b in BACKS)
        rows.append((a + ' on panels (worst: ' + worst[1] + ')', round(worst[0], 2), 3.0))
    for a in ACCENTS:
        rows.append((a + ' on bg', round(ratio(p[a], p['bg']), 2), 3.0))
    for name, val, need in rows:
        if val < need: fails.append(name + ' = ' + str(val) + ' (needs ' + str(need) + ')')
    if p['player'].lower() == p['enemy'].lower(): fails.append('player and enemy are the same colour')
    return rows, fails

def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    nav = args[0] if args else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'nav.js')
    pals = palettes(open(nav, encoding='utf-8').read())
    report, bad = {}, 0
    for pid, p in pals.items():
        rows, fails = check(p)
        main_text = min(v for n, v, need in rows if need == 4.5)
        accents = min(v for n, v, need in rows if need == 3.0)
        report[pid] = {'name': p['name'], 'text_on_bg': round(ratio(p['text'], p['bg']), 2), 'min_text': main_text,
                       'min_accent': accents, 'fails': fails, 'rows': rows}
        print('%-8s %-16s text/bg %5.2f  worst text %5.2f  worst accent %5.2f  %s' % (pid, p['name'], ratio(p['text'], p['bg']),
              main_text, accents, 'OK' if not fails else 'FAIL: ' + '; '.join(fails)))
        bad += bool(fails)
    print('%d schemes, %d fail' % (len(pals), bad))
    if '--json' in sys.argv:
        json.dump(report, open(sys.argv[sys.argv.index('--json') + 1], 'w'), indent=1)
    return 1 if bad else 0

if __name__ == '__main__':
    sys.exit(main())
