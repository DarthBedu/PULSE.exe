import subprocess, time, json
from playwright.sync_api import sync_playwright

srv = subprocess.Popen(['python', '-m', 'http.server', '8892', '--bind', '127.0.0.1'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.0)

try:
    with sync_playwright() as pw:
        br = pw.chromium.launch(headless=True)
        ctx = br.new_context(viewport={'width': 412, 'height': 915})
        page = ctx.new_page()

        page.goto('http://127.0.0.1:8892/tensorgrid.html')
        page.evaluate("""() => {
            const look = {
                body: 'male',
                face: 'male_sharp',
                hair: 'spiky',
                outfit: 'combat',
                skin: 'tan',
                hairColor: 'blonde',
                eyes: 'green',
                outfitColor: 'crimson'
            };
            localStorage.setItem('pulse_agent_look', JSON.stringify(look));
        }""")
        page.reload()
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(300)

        page.evaluate("""() => {
            BN.startBattle('task', 0, null, ['Sword','Cannon','Spread','Heal','Cannon']);
            BN.S.state = 'play';
            BN.S.intro = 0;
            BN.S.alert = '';
            BN.S.alertT = 0;
        }""")
        page.wait_for_timeout(100)

        # 1. Idle stance
        page.screenshot(path='office/art/incoming/action_01_idle.png')

        # 2. Buster Cannon shoot
        page.evaluate("""() => {
            BN.busterDown();
            BN.busterUp();
        }""")
        page.wait_for_timeout(60)
        page.screenshot(path='office/art/incoming/action_02_shoot.png')
        page.wait_for_timeout(250)

        # 3. Charging AI Core
        page.evaluate("BN.busterDown()")
        page.wait_for_timeout(750)
        page.screenshot(path='office/art/incoming/action_03_charge.png')
        page.evaluate("BN.busterUp()")
        page.wait_for_timeout(250)

        # 4. Movement dash
        page.evaluate("BN.move(1, 0)")
        page.wait_for_timeout(50)
        page.screenshot(path='office/art/incoming/action_04_move.png')
        page.wait_for_timeout(250)

        # 5. Sword slash chip (find 'Sword' in hand and trigger it)
        page.evaluate("""() => {
            BN.S.gauge = 100;
            const idx = BN.S.hand.findIndex(c => c === 'Sword' || (c && c.name === 'Sword'));
            BN.useChip(idx >= 0 ? idx : 4);
        }""")
        page.wait_for_timeout(75)
        page.screenshot(path='office/art/incoming/action_05_sword.png')

        print("Captured all 5 live combat action screenshots successfully!")
        br.close()
finally:
    srv.terminate()
