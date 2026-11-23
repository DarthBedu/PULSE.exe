import subprocess, time
from playwright.sync_api import sync_playwright

srv = subprocess.Popen(['python', '-m', 'http.server', '8893', '--bind', '127.0.0.1'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.0)
try:
    with sync_playwright() as pw:
        br = pw.chromium.launch(headless=True)
        page = br.new_page(viewport={'width': 412, 'height': 915})
        page.goto('http://127.0.0.1:8893/tensorgrid.html')
        page.evaluate("""() => {
            const look = { body: 'base', face: 'sharp', hair: 'ponytail', outfit: 'coat', skin: 'light', hairColor: 'purple', eyes: 'cyan', outfitColor: 'violet', accent: 'cyan' };
            localStorage.setItem('pulse_agent_look', JSON.stringify(look));
        }""")
        page.reload()
        page.wait_for_function('window.ALOOK && ALOOK.ready', timeout=8000)
        page.wait_for_timeout(300)
        page.evaluate("BN.startBattle('task', 0, null, ['Sword','Cannon','Spread','Heal','Cannon'])")
        page.wait_for_timeout(500)
        page.screenshot(path='office/art/incoming/female_battle_grid.png')
        print('Female battle grid screenshot captured successfully!')
        br.close()
finally:
    srv.terminate()
