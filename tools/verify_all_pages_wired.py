"""End-to-end verification across all 5 active PULSE web pages with the wired PixelLab look:
  1. agent.html (Model tab + Persona tab + Character Creator + 20x Randomise set-safety check)
  2. index.html (Main / Home portrait + Today panel portrait)
  3. pulse.html (Talk portrait)
  4. tensorgrid.html (Battle HUD portrait + 26-frame combat sheet)
  5. shop.html (ALOOK ready for nav.js VALERT portraits)
"""
import subprocess, time, json
from playwright.sync_api import sync_playwright

srv = subprocess.Popen(['python', '-m', 'http.server', '8893', '--bind', '127.0.0.1'],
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
            'collection': {'Cannon': 4, 'Spread': 3, 'Heal': 3, 'Sword': 2},
            'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3},
            'presets': [{'name': 'Preset 1', 'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3}}],
            'preset_active': 0, 'operator': 'Haz', 'look': 'iris', 'hp': 150, 'max_hp': 150
        }

        def handle_bridge(route):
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
                              body=json.dumps({'ok': True, 'items': [], 'open': [], 'done': [], 'notes': [], 'todos': [], 'reminders': []}))

        page.route('**/bridge/**', handle_bridge)

        # 1. agent.html: verify set isolation, Model tab, Persona tab
        page.goto('http://127.0.0.1:8893/agent.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)

        pl_lists = page.evaluate("""() => ({
            face: ALOOK.list('face', 'pl_f').map(x => x.id),
            hair: ALOOK.list('hair', 'pl_f').map(x => x.id),
            outfit: ALOOK.list('outfit', 'pl_f').map(x => x.id)
        })""")
        print('pl_f allowed lists:', pl_lists)
        assert pl_lists == {'face': ['pl_calm'], 'hair': ['pl_bob'], 'outfit': ['pl_f_combat']}, f'Bad pl_f lists: {pl_lists}'

        # Verify 30 random looks never mix sets or genders
        bad_rand = page.evaluate("""() => {
            const bList = ALOOK.list('body', 'all');
            for (let i = 0; i < 30; i++) {
                const b = bList[Math.floor(Math.random() * bList.length)].id;
                const r = { body: b };
                for (const f of ALOOK.FIELDS) if (f !== 'body') { const l = ALOOK.list(f, b); r[f] = l[Math.floor(Math.random()*l.length)].id; }
                const n = ALOOK.normalize(r);
                const isPl = n.body === 'pl_f';
                for (const k of ['face', 'hair', 'outfit']) {
                    if (isPl !== n[k].startsWith('pl_')) return n;
                }
            }
            return null;
        }""")
        assert bad_rand is None, f'Mixed set in Randomise: {bad_rand}'

        # Verify Model tab
        page.click('#tab-model')
        page.wait_for_timeout(450)
        page.screenshot(path='office/art/incoming/pl/wired_agent_model_tab.png')

        # Verify Persona tab
        page.click('#tab-persona')
        page.wait_for_timeout(250)
        page.click('#cards button >> nth=0')
        page.wait_for_timeout(400)
        page.screenshot(path='office/art/incoming/pl/wired_agent_persona_tab.png')

        # 2. index.html (Main / Home — skip PET boot splash + dismiss IRIS tour prompt)
        page.goto('http://127.0.0.1:8893/index.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(300)
        page.mouse.click(200, 450)
        page.wait_for_timeout(700)
        later = page.locator('button:has-text("Later")')
        if later.count() > 0 and later.first.is_visible():
            later.first.click()
            page.wait_for_timeout(500)
        page.screenshot(path='office/art/incoming/pl/wired_home.png')

        # 3. pulse.html (Talk)
        page.goto('http://127.0.0.1:8893/pulse.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(600)
        page.screenshot(path='office/art/incoming/pl/wired_talk.png')

        # 4. tensorgrid.html (Battle)
        page.goto('http://127.0.0.1:8893/tensorgrid.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(500)
        sk = page.evaluate("(() => { const s = activeSkin(); return { isCanvas: s.img instanceof HTMLCanvasElement, w: s.img.width, h: s.img.height }; })()")
        print('Tensor Grid skin:', sk)
        assert sk['isCanvas'] and sk['w'] == 3874 and sk['h'] == 133
        page.evaluate("BN.startBattle('task', 0, null, ['Sword','Cannon','Spread','Heal','Cannon'])")
        page.wait_for_timeout(700)
        page.screenshot(path='office/art/incoming/pl/wired_battle.png')

        # 5. shop.html
        page.goto('http://127.0.0.1:8893/shop.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        shop_look = page.evaluate('ALOOK.current()')
        print('Shop ALOOK.current():', shop_look)
        assert shop_look['body'] == 'pl_f'

        print('ALL 5 PAGES WIRED & VERIFIED! Page errors:', errs)
        assert not errs, f'Page errors: {errs}'
        br.close()
finally:
    srv.terminate()
