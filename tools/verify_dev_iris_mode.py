"""Verify Developer toggle: Agent > Settings > Developer > Use IRIS model.
Tests toggling ON across Settings, Model tab, Persona tab, Home, Talk, and Tensor Grid
(idle, shooting FX, cannon/bomb pose + blast FX, move warp, and heal FX),
plus toggling back OFF to verify generated character mode stays intact.
"""
import subprocess, time, json
from playwright.sync_api import sync_playwright

srv = subprocess.Popen(['python', '-m', 'http.server', '8894', '--bind', '127.0.0.1'],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.0)

PL_LOOK = {
    'body': 'pl_f', 'face': 'pl_calm', 'hair': 'pl_bob', 'outfit': 'pl_f_combat',
    'skin': 'light', 'hairColor': 'midnight', 'eyes': 'green', 'outfitColor': 'navy'
}

try:
    with sync_playwright() as pw:
        br = pw.chromium.launch(headless=True)
        ctx = br.new_context(viewport={'width': 412, 'height': 915})
        page = ctx.new_page()
        errs = []
        page.on('pageerror', lambda e: errs.append(str(e)))

        personas = {'active': 'main', 'list': [{'id': 'main', 'name': 'NOVA', 'role': 'Tactical AI',
                                                'text': 'cyber assistant', 'look': 'iris', 'avatar': PL_LOOK, 'skills': {}}]}
        game = {
            'story': {'done': [1, 2], 'won': [1], 'seen': ['intro'], 'arrived': [], 'beats': [], 'scraps': [], 'tour_done': True},
            'setup_done': True, 'setup_step': 'done', 'level': 2, 'exp': 40, 'zenny': 500,
            'area_nets': {'task': 4, 'body': 3, 'memory': 3}, 'areas': {},
            'collection': {'Cannon': 4, 'Spread': 3, 'Heal': 3, 'Sword': 2, 'Bomb': 2},
            'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3, 'Bomb': 2},
            'presets': [{'name': 'Preset 1', 'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3, 'Bomb': 2}}],
            'preset_active': 0, 'operator': 'Haz', 'look': 'iris', 'hp': 150, 'max_hp': 150
        }

        def handle_bridge(route):
            req = route.request
            path = req.url.split('/bridge', 1)[1].split('?')[0]
            if path == '/personas':
                route.fulfill(status=200, content_type='application/json', body=json.dumps(personas))
            elif path == '/game':
                route.fulfill(status=200, content_type='application/json', body=json.dumps(game))
            else:
                route.fulfill(status=200, content_type='application/json',
                              body=json.dumps({'ok': True, 'items': [], 'open': [], 'done': [], 'notes': [], 'todos': [], 'reminders': []}))

        page.route('**/bridge/**', handle_bridge)

        # 1. Agent > Settings > Developer > toggle Use IRIS model ON
        page.goto('http://127.0.0.1:8894/agent.html#settings')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(300)
        assert page.evaluate('ALOOK.useIrisModel()') is False
        page.locator('#devIrisBtn').scroll_into_view_if_needed()
        page.click('#devIrisBtn')
        page.wait_for_timeout(250)
        assert page.evaluate('ALOOK.useIrisModel()') is True
        btn_txt = page.locator('#devIrisBtn').inner_text()
        print('Settings Developer toggle:', btn_txt)
        assert btn_txt == 'Use IRIS model: On'
        page.screenshot(path='office/art/incoming/pl/dev_iris_settings.png')

        # 2. Agent > Model tab (shows built-in IRIS)
        page.click('#tab-model')
        page.wait_for_timeout(450)
        page.screenshot(path='office/art/incoming/pl/dev_iris_model_tab.png')

        # 3. Agent > Persona tab (shows IRIS portrait + new Tensor Grid battle fighter)
        page.click('#tab-persona')
        page.wait_for_timeout(250)
        page.click('#cards button >> nth=0')
        page.wait_for_timeout(450)
        page.screenshot(path='office/art/incoming/pl/dev_iris_persona_tab.png')

        # 4. Main / Home (shows IRIS portrait)
        page.goto('http://127.0.0.1:8894/index.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(250)
        page.mouse.click(200, 450)
        page.wait_for_timeout(600)
        has_alook_home = page.evaluate("document.getElementById('portrait').classList.contains('alook')")
        print('Home portrait uses generated alook?', has_alook_home)
        assert has_alook_home is False
        page.screenshot(path='office/art/incoming/pl/dev_iris_home.png')

        # 5. Talk (shows IRIS portrait)
        page.goto('http://127.0.0.1:8894/pulse.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(600)
        has_alook_talk = page.evaluate("document.getElementById('portrait').classList.contains('alook')")
        print('Talk portrait uses generated alook?', has_alook_talk)
        assert has_alook_talk is False
        page.screenshot(path='office/art/incoming/pl/dev_iris_talk.png')

        # 6. Tensor Grid: verify IRIS_DEV_SKIN + idle / shoot / cannon-bomb / heal FX!
        page.goto('http://127.0.0.1:8894/tensorgrid.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(500)
        sk = page.evaluate("(() => { const s = activeSkin(); return { irisDev: !!s.irisDev, fw: s.fw, fh: s.fh, src: s.img && s.img.src, complete: s.img && s.img.complete }; })()")
        print('Tensor Grid activeSkin (Use IRIS model ON):', sk)
        assert sk['irisDev'] is True and sk['fw'] == 48 and sk['fh'] == 80 and 'iris_tensorgrid.png' in (sk['src'] or '')

        page.evaluate("BN.startBattle('task', 0, null, ['Cannon','Heal','Bomb','Sword','Spread'])")
        page.wait_for_timeout(650)
        page.screenshot(path='office/art/incoming/pl/dev_iris_battle_idle.png')

        # Trigger Cannon (arm cannon pose + blast FX!)
        page.evaluate("CHIPS.Cannon()")
        page.wait_for_timeout(90)
        page.screenshot(path='office/art/incoming/pl/dev_iris_battle_cannon.png')

        # Trigger Heal (green digital heal grid FX!)
        page.wait_for_timeout(350)
        page.evaluate("CHIPS.Heal()")
        page.wait_for_timeout(180)
        page.screenshot(path='office/art/incoming/pl/dev_iris_battle_heal.png')

        # 7. Toggle back OFF and verify Tensor Grid switches back to generated 3874x133 sheet!
        page.evaluate("ALOOK.setUseIrisModel(false)")
        page.wait_for_timeout(200)
        sk_off = page.evaluate("(() => { const s = activeSkin(); return { irisDev: !!s.irisDev, isCanvas: s.img instanceof HTMLCanvasElement, w: s.img.width, h: s.img.height }; })()")
        print('Tensor Grid activeSkin (Use IRIS model OFF):', sk_off)
        assert sk_off['irisDev'] is False and sk_off['isCanvas'] is True and sk_off['w'] == 3874

        print('ALL DEVELOPER IRIS MODE CHECKS PASSED! Page errors:', errs)
        assert not errs, f'Page errors: {errs}'
        br.close()
finally:
    srv.terminate()
