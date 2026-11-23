import subprocess, time, json
from playwright.sync_api import sync_playwright

srv = subprocess.Popen(['python', '-m', 'http.server', '8891', '--bind', '127.0.0.1'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.0)

try:
    with sync_playwright() as pw:
        br = pw.chromium.launch(headless=True)
        ctx = br.new_context(viewport={'width': 412, 'height': 915})
        page = ctx.new_page()
        errs = []
        page.on('pageerror', lambda e: errs.append(str(e)))

        personas = {'active': 'main', 'list': [{'id': 'main', 'name': 'NOVA', 'text': 'cyber assistant', 'look': 'iris', 'skills': {}}]}
        game = {'story': {'done': [1], 'won': [], 'seen': [], 'arrived': [], 'beats': [], 'scraps': []}, 'setup_done': True, 'setup_step': 'done',
                'level': 1, 'exp': 0, 'zenny': 500, 'area_nets': {'task': 4, 'body': 3, 'memory': 3}, 'areas': {},
                'collection': {'Cannon': 4, 'Spread': 3, 'Heal': 3, 'Sword': 2}, 'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3},
                'presets': [{'name': 'Preset 1', 'folder': {'Cannon': 4, 'Spread': 3, 'Heal': 3}}], 'preset_active': 0,
                'operator': 'Haz', 'look': 'iris', 'hp': 150, 'max_hp': 150}

        def handle_bridge(route):
            req = route.request
            path = req.url.split('/bridge', 1)[1].split('?')[0]
            if path == '/personas':
                if req.method == 'POST':
                    b = json.loads(req.post_data or '{}')
                    if b.get('action') == 'save':
                        personas['list'][0] = b['persona']
                    route.fulfill(status=200, content_type='application/json', body=json.dumps({'ok': True, 'persona': personas['list'][0], 'active': 'main'}))
                else:
                    route.fulfill(status=200, content_type='application/json', body=json.dumps(personas))
            elif path == '/game':
                route.fulfill(status=200, content_type='application/json', body=json.dumps(game))
            else:
                route.fulfill(status=200, content_type='application/json', body=json.dumps({'ok': True, 'items': [], 'open': [], 'done': []}))

        page.route('**/bridge/**', handle_bridge)

        # 1. Test Character Creator on agent.html
        page.goto('http://127.0.0.1:8891/agent.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)

        f_bodies = page.evaluate("ALOOK.list('body', 'all').map(x => [x.id, x.label])")
        print('Bodies:', f_bodies)
        assert [b[0] for b in f_bodies][:2] == ['base', 'male'] and ['pl_f'] == [b[0] for b in f_bodies][2:], f'Unexpected bodies: {f_bodies}'

        fem_faces = page.evaluate("ALOOK.list('face', 'base').map(x => x.id)")
        fem_hairs = page.evaluate("ALOOK.list('hair', 'base').map(x => x.id)")
        fem_outfits = page.evaluate("ALOOK.list('outfit', 'base').map(x => x.id)")
        print('Female allowed:', fem_faces, fem_hairs, fem_outfits)
        assert 'male' not in fem_faces and 'male_short' not in fem_hairs and 'male_suit' not in fem_outfits

        male_faces = page.evaluate("ALOOK.list('face', 'male').map(x => x.id)")
        male_hairs = page.evaluate("ALOOK.list('hair', 'male').map(x => x.id)")
        male_outfits = page.evaluate("ALOOK.list('outfit', 'male').map(x => x.id)")
        print('Male allowed:', male_faces, male_hairs, male_outfits)
        assert 'base' not in male_faces and 'long' not in male_hairs and 'ponytail' not in male_hairs and 'base' not in male_outfits
        assert 'spiky' in male_hairs and 'buzz' in male_hairs and 'm_combat' in male_outfits and 'm_hoodie' in male_outfits and 'm_coat' in male_outfits

        # Open Persona -> Edit look
        page.click('#tab-persona')
        page.wait_for_timeout(200)
        page.click('#cards button >> nth=0')
        page.wait_for_timeout(200)
        fighter_hash_before = page.evaluate("(() => { const c = document.getElementById('fighter'); const d = c.getContext('2d').getImageData(0,0,c.width,c.height).data; let h=0; for(let i=0;i<d.length;i+=4) h=(h*31+d[i]+d[i+1])|0; return h; })()")

        page.click('#lookBtn')
        page.wait_for_selector('#lookCreator')
        page.wait_for_timeout(150)
        page.screenshot(path='office/art/incoming/verify_creator_female.png')
        page.evaluate("ALOOK.creator.set('body', 'male'); ALOOK.creator.set('face', 'male_sharp'); ALOOK.creator.set('hair', 'spiky'); ALOOK.creator.set('outfit', 'm_combat'); ALOOK.creator.set('hairColor', 'blonde'); ALOOK.creator.set('outfitColor', 'crimson'); ALOOK.creator.set('skin', 'tan');")
        page.wait_for_timeout(150)
        cur_creator_look = page.evaluate('ALOOK.creator.look')
        print('Creator look set to:', cur_creator_look)
        page.screenshot(path='office/art/incoming/verify_creator_male.png')
        page.click('#lcFoot button.gold')
        page.wait_for_timeout(400)
        page.screenshot(path='office/art/incoming/verify_agent_persona.png')

        fighter_hash_after = page.evaluate("(() => { const c = document.getElementById('fighter'); const d = c.getContext('2d').getImageData(0,0,c.width,c.height).data; let h=0; for(let i=0;i<d.length;i+=4) h=(h*31+d[i]+d[i+1])|0; return h; })()")
        print('Agent fighter canvas hash before vs after:', fighter_hash_before, '->', fighter_hash_after)
        assert fighter_hash_before != fighter_hash_after, 'Fighter preview in agent.html should update to custom look!'

        # 2. Test Tensor Grid using Operator's created look & Cybernetic/Tron battle sheet
        page.goto('http://127.0.0.1:8891/tensorgrid.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(500)

        sk_info = page.evaluate("(() => { const sk = activeSkin(); return { name: sk.name, isCanvas: sk.img instanceof HTMLCanvasElement, w: sk.img.width, h: sk.img.height }; })()")
        print('Tensor Grid activeSkin():', sk_info)
        assert sk_info['isCanvas'] and sk_info['w'] == 3874 and sk_info['h'] == 133, f'Expected 3874x133 custom battle canvas, got {sk_info}'
        page.screenshot(path='office/art/incoming/verify_tensorgrid_menu.png')

        # Start battle and screenshot
        page.evaluate("BN.startBattle('task', 0, null, ['Sword','Cannon','Spread','Heal','Cannon'])")
        page.wait_for_timeout(600)
        page.screenshot(path='office/art/incoming/verify_tensorgrid_custom.png')
        print('ALL INTEGRATION CHECKS PASSED!')
        assert not errs, f'Page errors: {errs}'
        br.close()
finally:
    srv.terminate()
