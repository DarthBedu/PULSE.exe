"""Sync sw.js SHELL precache with every active asset referenced in art/creator/parts.json."""
import json, re

m = json.load(open('art/creator/parts.json', encoding='utf-8'))
urls = set()

def collect(v):
    if isinstance(v, str):
        urls.add('/' + v.lstrip('/'))
    elif isinstance(v, dict):
        for x in v.values():
            collect(x)

for items in m['parts'].values():
    for p in items:
        collect(p.get('src'))
        collect(p.get('pSrc'))

sw = open('sw.js', encoding='utf-8').read()
# Preserve or bump CACHE version
sw = re.sub(r"const CACHE = 'pulse-v\d+';", "const CACHE = 'pulse-v91';", sw)

base_shell = [
    '/pulse.html', '/index.html', '/agent.html', '/persona.html', '/vault.html', '/tensorgrid.html', '/battlenet.html',
    '/bn_story.js', '/config.js', '/pulse_portrait.png', '/icon-192.png', '/icon-512.png', '/manifest.webmanifest',
    '/iris_battle.png', '/iris_tensorgrid.png', '/iris_tensorgrid_fx.png', '/bn_assets.png', '/bn_assets.js',
    '/bn_arena.jpg', '/pulsex_battle.png', '/nav.js',
    '/pulse_portrait_artist.png', '/style-preview.html', '/iris_px_south.png', '/iris_px_east.png', '/agent_look.js',
    '/art/creator/parts.json', '/story_log.js', '/ui_sprites.png', '/shop.html', '/prompts.js'
]
full_shell = base_shell + sorted(urls)
shell_js = 'const SHELL = [\n  ' + ',\n  '.join(repr(u) for u in full_shell) + '\n];'
sw = re.sub(r'const SHELL = \[.*?\];', shell_js, sw, flags=re.S)
open('sw.js', 'w', encoding='utf-8').write(sw)
print(f'Updated sw.js -> pulse-v91 with {len(full_shell)} cached assets ({len(urls)} creator PNGs)')
