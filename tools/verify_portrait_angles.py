import subprocess, time, json, os
from playwright.sync_api import sync_playwright

srv = subprocess.Popen(['python', '-m', 'http.server', '8895', '--bind', '127.0.0.1'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.0)

try:
    with sync_playwright() as pw:
        br = pw.chromium.launch(headless=True)
        ctx = br.new_context(viewport={'width': 920, 'height': 1120})
        page = ctx.new_page()
        errs = []
        failed_reqs = []
        page.on('pageerror', lambda e: errs.append(str(e)))
        page.on('response', lambda res: failed_reqs.append(f'{res.status} {res.url}') if res.status >= 400 and not any(k in res.url for k in ('/bridge/', '11434', '/ollama/', '/config.js')) else None)

        def handle_bridge(route):
            route.fulfill(status=200, content_type='application/json',
                          body=json.dumps({'ok': True, 'active': 'main', 'list': [], 'items': [], 'open': [], 'done': []}))

        page.route('**/bridge/**', handle_bridge)
        page.route('**:11434/**', lambda route: route.fulfill(status=200, content_type='application/json', body='{"version":"0.5"}'))

        page.goto('http://127.0.0.1:8895/pulse.html')
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=10000)
        print('ALOOK is ready on pulse.html!')

        # 1. Verify live talking mouth animation on pulse.html (Talk tab)
        page.evaluate("""() => {
            ALOOK.setCurrent({ body: 'base', face: 'sharp', hair: 'ponytail', outfit: 'f_combat', skin: 'tan', hairColor: 'silver', eyes: 'violet', outfitColor: 'navy' });
            say("Partner mode on. Tell me what you are weighing up, and I will give you my honest view.");
        }""")
        page.wait_for_timeout(1100)
        talk_stats = page.evaluate('window.TALK_PX')
        print('Live Talk tab portrait stats:', talk_stats)
        assert talk_stats['mouths'] > 0, f"Expected mouths > 0 on Talk tab, got {talk_stats}"

        # 2. Render full Character Design vs Portrait & Lip-Sync showcase
        showcase_looks = [
            {'title': 'Fixed Case 1 (Screenshot 1): Female Sharp + Silver Ponytail + Tan + Valkyrie',
             'look': {'body': 'base', 'face': 'sharp', 'hair': 'ponytail', 'outfit': 'f_combat', 'skin': 'tan', 'hairColor': 'silver', 'eyes': 'violet', 'outfitColor': 'navy'}},
            {'title': 'Fixed Case 2 (Screenshot 2): Male Sharp + Red Short Hair + Tan + Cuirass',
             'look': {'body': 'male', 'face': 'male_sharp', 'hair': 'male_short', 'outfit': 'm_combat', 'skin': 'tan', 'hairColor': 'red', 'eyes': 'amber', 'outfitColor': 'navy'}},
            {'title': 'Fixed Case 3 (Screenshot 3): Female Sharp + Pink Buzz + Brown + Office Suit',
             'look': {'body': 'base', 'face': 'sharp', 'hair': 'buzz', 'outfit': 'base', 'skin': 'brown', 'hairColor': 'pink', 'eyes': 'emerald', 'outfitColor': 'navy'}},
            {'title': 'Female Calm (3/4): Midnight Ponytail + Light + Cyber Hoodie',
             'look': {'body': 'base', 'face': 'base', 'hair': 'ponytail', 'outfit': 'f_hoodie', 'skin': 'light', 'hairColor': 'midnight', 'eyes': 'emerald', 'outfitColor': 'navy'}},
            {'title': 'Male Bright (High-Angle): Blonde Short + Beige + Tech Hoodie',
             'look': {'body': 'male', 'face': 'male_bright', 'hair': 'male_short', 'outfit': 'm_hoodie', 'skin': 'beige', 'hairColor': 'blonde', 'eyes': 'cyan', 'outfitColor': 'navy'}},
            {'title': 'Female Bright (High-Angle): Long Hair + Olive + Net Trench',
             'look': {'body': 'base', 'face': 'bright', 'hair': 'long', 'outfit': 'f_coat', 'skin': 'olive', 'hairColor': 'midnight', 'eyes': 'cyan', 'outfitColor': 'navy'}},
            {'title': 'Male Calm (3/4): Spiky Hair + Light + Net Duster',
             'look': {'body': 'male', 'face': 'male', 'hair': 'spiky', 'outfit': 'm_coat', 'skin': 'light', 'hairColor': 'midnight', 'eyes': 'emerald', 'outfitColor': 'navy'}},
        ]

        page.evaluate("""(items) => {
            if (typeof loopTimer !== 'undefined' && loopTimer) clearTimeout(loopTimer);
            if (typeof typeTimer !== 'undefined' && typeTimer) clearInterval(typeTimer);
            document.body.style.overflow = 'auto';
            const wrap = document.createElement('div');
            wrap.style.cssText = 'position:fixed;inset:0;z-index:9999;overflow:auto;background:#120b05;color:#ffe4b5;font-family:monospace;padding:16px;';
            const h2 = document.createElement('h2');
            h2.style.cssText = 'color:#ffb000;margin:0 0 12px;font-size:16px;';
            h2.textContent = 'Character Design vs Polished Anime Portrait & Lip-Sync Verification';
            wrap.appendChild(h2);

            for (const item of items) {
                const row = document.createElement('div');
                row.style.cssText = 'display:flex;align-items:center;gap:14px;margin-bottom:10px;background:#21160a;border:1px solid #e0901f;padding:8px 12px;';
                const title = document.createElement('div');
                title.style.cssText = 'width:210px;font-size:12px;line-height:1.35;color:#ffb000;font-weight:bold;';
                title.textContent = item.title;
                row.appendChild(title);

                // 1. Full body character design
                const mComp = ALOOK.compose(item.look);
                const mc = document.createElement('canvas');
                mc.width = 64; mc.height = 106;
                mc.style.cssText = 'width:76px;height:126px;image-rendering:pixelated;border:1px solid #553818;background:#170f07;';
                const mg = mc.getContext('2d');
                mg.imageSmoothingEnabled = false;
                mg.drawImage(mComp.canvas, 32, 14, 64, 106, 0, 0, 64, 106);
                const mBox = document.createElement('div');
                mBox.style.textAlign = 'center';
                const ml = document.createElement('div');
                ml.style.cssText = 'font-size:10px;color:#d9ad70;margin-bottom:3px;';
                ml.textContent = 'Char Design';
                mBox.append(ml, mc);
                row.appendChild(mBox);

                // 2. Portrait in 4 states: Normal, Blink, Talk 1, Talk 2
                for (const [lbl, st] of [['Portrait (Idle)', {}], ['Blink', {blink:true}], ['Talk (Half)', {mouth:1}], ['Talk (Open)', {mouth:2}]]) {
                    const pc = document.createElement('canvas');
                    pc.width = pc.height = 128;
                    pc.style.cssText = 'width:128px;height:128px;image-rendering:pixelated;';
                    const pg = pc.getContext('2d');
                    ALOOK.drawPortrait(pg, 0, 0, 128, st, item.look);
                    const pBox = document.createElement('div');
                    pBox.style.textAlign = 'center';
                    const pl = document.createElement('div');
                    pl.style.cssText = 'font-size:10px;color:#d9ad70;margin-bottom:3px;';
                    pl.textContent = lbl;
                    pBox.append(pl, pc);
                    row.appendChild(pBox);
                }
                wrap.appendChild(row);
            }
            document.body.appendChild(wrap);
        }""", showcase_looks)

        os.makedirs('office/art/incoming', exist_ok=True)
        page.screenshot(path='office/art/incoming/verify_multiangle_portraits.png', full_page=True)
        page.screenshot(path='scratch/verify_fixed_portraits_showcase.png', full_page=True)
        print('Saved office/art/incoming/verify_multiangle_portraits.png!')
        assert not errs, f"Page errors: {errs}"
        assert not failed_reqs, f"Failed asset requests: {failed_reqs}"
        print('ZERO page errors and ZERO 404 asset requests!')
        br.close()

finally:
    srv.terminate()
