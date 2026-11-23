"""End-to-end verification & visual capture of the wired PixelLab female character
(full body + portrait + colour swaps + blink/talk + battle sheet) in the real game engine."""
import subprocess, time, json, base64
from playwright.sync_api import sync_playwright
from PIL import Image, ImageDraw

srv = subprocess.Popen(['python', '-m', 'http.server', '8892', '--bind', '127.0.0.1'],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.0)

LOOK_DEFAULT = {
    'body': 'pl_f', 'face': 'pl_calm', 'hair': 'pl_bob', 'outfit': 'pl_f_combat',
    'skin': 'light', 'hairColor': 'midnight', 'eyes': 'green', 'outfitColor': 'navy'
}
LOOK_RECOLOR = {
    'body': 'pl_f', 'face': 'pl_calm', 'hair': 'pl_bob', 'outfit': 'pl_f_combat',
    'skin': 'tan', 'hairColor': 'blonde', 'eyes': 'blue', 'outfitColor': 'crimson'
}

def save_b64(data_url, path):
    open(path, 'wb').write(base64.b64decode(data_url.split(',')[1]))

try:
    with sync_playwright() as pw:
        br = pw.chromium.launch(headless=True)
        page = br.new_context(viewport={'width': 412, 'height': 915}).new_page()
        errs = []
        page.on('pageerror', lambda e: errs.append(str(e)))

        personas = {'active': 'main', 'list': [{'id': 'main', 'name': 'NOVA', 'text': 'cyber assistant', 'look': 'iris', 'skills': {}}]}
        game = {
            'story': {'done': [1], 'won': [], 'seen': [], 'arrived': [], 'beats': [], 'scraps': []},
            'setup_done': True, 'setup_step': 'done', 'level': 1, 'exp': 0, 'zenny': 500,
            'area_nets': {'task': 4, 'body': 3, 'memory': 3}, 'areas': {},
            'collection': {'Cannon': 4, 'Spread': 3, 'Heal': 3, 'Sword': 2},
            'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3},
            'presets': [{'name': 'Preset 1', 'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3}}],
            'preset_active': 0, 'operator': 'Haz', 'look': 'iris', 'hp': 150, 'max_hp': 150
        }

        def h(route):
            req = route.request
            path = req.url.split('/bridge', 1)[1].split('?')[0]
            if path == '/personas':
                if req.method == 'POST':
                    b = json.loads(req.post_data or '{}')
                    if b.get('action') == 'save':
                        personas['list'][0] = b['persona']
                    route.fulfill(status=200, content_type='application/json',
                                  body=json.dumps({'ok': True, 'persona': personas['list'][0], 'active': 'main'}))
                else:
                    route.fulfill(status=200, content_type='application/json', body=json.dumps(personas))
            elif path == '/game':
                route.fulfill(status=200, content_type='application/json', body=json.dumps(game))
            else:
                route.fulfill(status=200, content_type='application/json',
                              body=json.dumps({'ok': True, 'items': [], 'open': [], 'done': []}))

        page.route('**/bridge/**', h)
        page.goto('http://127.0.0.1:8892/agent.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)

        # 1. Render raw engine model & portrait composites (default + recolored + blink/mouth)
        save_b64(page.evaluate("l => ALOOK.compose(l).canvas.toDataURL()", LOOK_DEFAULT),
                 'office/art/incoming/pl/engine_composite.png')
        save_b64(page.evaluate("l => ALOOK.composePortrait(l).canvas.toDataURL()", LOOK_DEFAULT),
                 'office/art/incoming/pl/engine_portrait.png')
        save_b64(page.evaluate("l => ALOOK.compose(l).canvas.toDataURL()", LOOK_RECOLOR),
                 'office/art/incoming/pl/engine_composite_recolor.png')
        save_b64(page.evaluate("l => ALOOK.composePortrait(l).canvas.toDataURL()", LOOK_RECOLOR),
                 'office/art/incoming/pl/engine_portrait_recolor.png')

        # Render portrait states via ALOOK.drawPortrait (normal, blink, talk)
        for name, st in [('normal', {'breath': 0, 'blink': False, 'mouth': 0}),
                         ('blink', {'breath': 0, 'blink': True, 'mouth': 0}),
                         ('talk', {'breath': 1, 'blink': False, 'mouth': 2})]:
            url = page.evaluate("""([l, st]) => {
                const c = document.createElement('canvas'); c.width = c.height = 256;
                ALOOK.drawPortrait(c.getContext('2d'), 0, 0, 256, st, l);
                return c.toDataURL();
            }""", [LOOK_DEFAULT, st])
            save_b64(url, f'office/art/incoming/pl/port_state_{name}.png')

        # 2. Open Character Creator and verify single-click body switch to 'pl_f' auto-pairs all PixelLab parts!
        page.click('#tab-persona'); page.wait_for_timeout(200)
        page.click('#cards button >> nth=0'); page.wait_for_timeout(200)
        page.click('#lookBtn'); page.wait_for_selector('#lookCreator'); page.wait_for_timeout(200)
        page.evaluate("ALOOK.creator.set('body', 'pl_f')")
        page.wait_for_timeout(300)
        auto_look = page.evaluate('ALOOK.creator.look')
        print('Auto-paired creator look on body=pl_f:', auto_look)
        assert auto_look['body'] == 'pl_f' and auto_look['face'] == 'pl_calm' and auto_look['hair'] == 'pl_bob' and auto_look['outfit'] == 'pl_f_combat', \
            f'Expected auto-pairing to pl_* parts, got {auto_look}'
        page.screenshot(path='office/art/incoming/pl/game_creator.png')

        # Save look and verify Persona screen portrait + fighter
        page.click('#lcFoot button.gold'); page.wait_for_timeout(450)
        page.screenshot(path='office/art/incoming/pl/game_agent.png')

        # 3. Verify Tensor Grid HUD portrait + 26-frame combat sheet
        page.goto('http://127.0.0.1:8892/tensorgrid.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000); page.wait_for_timeout(500)
        save_b64(page.evaluate("(() => activeSkin().img.toDataURL())()"),
                 'office/art/incoming/pl/battle_sheet.png')
        page.evaluate("BN.startBattle('task', 0, null, ['Sword','Cannon','Spread','Heal','Cannon'])")
        page.wait_for_timeout(700)
        page.screenshot(path='office/art/incoming/pl/game_battle.png')

        print('page errors:', errs)
        assert not errs, f'Page errors: {errs}'
        br.close()
finally:
    srv.terminate()

# Build combined showcase card (default model + portrait + recolored model + portrait + blink/talk + battle frames)
m1 = Image.open('office/art/incoming/pl/engine_composite.png').convert('RGBA')
p1 = Image.open('office/art/incoming/pl/engine_portrait.png').convert('RGBA')
m2 = Image.open('office/art/incoming/pl/engine_composite_recolor.png').convert('RGBA')
p2 = Image.open('office/art/incoming/pl/engine_portrait_recolor.png').convert('RGBA')
pb = Image.open('office/art/incoming/pl/port_state_blink.png').convert('RGBA').resize((180, 180), Image.NEAREST)
pt = Image.open('office/art/incoming/pl/port_state_talk.png').convert('RGBA').resize((180, 180), Image.NEAREST)
bs = Image.open('office/art/incoming/pl/battle_sheet.png').convert('RGBA')

card = Image.new('RGBA', (1180, 520), (24, 20, 36, 255))
d = ImageDraw.Draw(card)

# Col 1: Default Model + Portrait
d.text((20, 16), 'Default (Navy / Green / Midnight)', fill=(240, 240, 250, 255))
c_m1 = m1.crop((24, 14, 104, 122)).resize((240, 324), Image.NEAREST)
card.paste(c_m1, (20, 50), c_m1)
c_p1 = p1.resize((220, 220), Image.NEAREST)
card.paste(c_p1, (265, 50), c_p1)
d.text((265, 280), 'Portrait (128x128)', fill=(180, 220, 240, 255))

# Col 2: Live Recolor Test (Tan / Blonde / Blue / Crimson)
d.text((515, 16), 'Live Recolour (Tan / Blonde / Blue / Crimson)', fill=(255, 220, 140, 255))
c_m2 = m2.crop((24, 14, 104, 122)).resize((240, 324), Image.NEAREST)
card.paste(c_m2, (515, 50), c_m2)
c_p2 = p2.resize((220, 220), Image.NEAREST)
card.paste(c_p2, (760, 50), c_p2)
d.text((760, 280), 'Recoloured Portrait', fill=(255, 220, 140, 255))

# Bottom right: Blink + Talk portrait HUD frames & Battle frames
d.text((265, 310), 'Blink HUD', fill=(180, 200, 220, 255))
card.paste(pb, (265, 330), pb)
d.text((465, 310), 'Talk HUD', fill=(180, 200, 220, 255))
card.paste(pt, (465, 330), pt)

d.text((1000, 16), 'Battle Frames', fill=(160, 240, 200, 255))
for i, fidx in enumerate([0, 8, 14]):
    fr = bs.crop((fidx * 149, 0, fidx * 149 + 149, 133))
    card.paste(fr, (1010, 48 + i * 150), fr)

card.save('office/art/incoming/pl/pl_wired_showcase.png')
print('Saved office/art/incoming/pl/pl_wired_showcase.png')
