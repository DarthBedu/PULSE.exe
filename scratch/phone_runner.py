import subprocess
import time
import sys

ADB = r"C:\Users\haika\AppData\Local\Android\Sdk\platform-tools\adb.exe"
DEVICE = "100.79.146.127:5555"

def run_adb(args):
    cmd = [ADB, "-s", DEVICE] + args
    res = subprocess.run(cmd, capture_output=True, text=True)
    return res.stdout.strip()

def ensure_connected():
    subprocess.run([ADB, "connect", DEVICE], capture_output=True, text=True)
    time.sleep(1)

def wake_and_launch():
    ensure_connected()
    # Force stop previous instance
    run_adb(["shell", "am", "force-stop", "com.pulse.tensorgrid"])
    time.sleep(0.5)
    # Stay on
    run_adb(["shell", "svc", "power", "stayon", "true"])
    # Wake screen
    run_adb(["shell", "input", "keyevent", "224"])
    # Dismiss keyguard
    run_adb(["shell", "wm", "dismiss-keyguard"])
    time.sleep(0.5)
    # Launch app
    out = run_adb(["shell", "am", "start", "-n", "com.pulse.tensorgrid/com.godot.game.GodotAppLauncher"])
    print("Launched:", out)
    time.sleep(3.5)

def capture(out_path):
    ensure_connected()
    run_adb(["shell", "screencap", "-p", "/sdcard/screen.png"])
    subprocess.run([ADB, "-s", DEVICE, "pull", "/sdcard/screen.png", out_path], capture_output=True)
    print("Captured to:", out_path)

def tap(x, y):
    ensure_connected()
    run_adb(["shell", "input", "tap", str(x), str(y)])
    print(f"Tapped ({x}, {y})")

def swipe(x1, y1, x2, y2, dur=300):
    ensure_connected()
    run_adb(["shell", "input", "swipe", str(x1), str(y1), str(x2), str(y2), str(dur)])
    print(f"Swiped ({x1},{y1}) -> ({x2},{y2})")

def get_logcat():
    ensure_connected()
    res = subprocess.run([ADB, "-s", DEVICE, "logcat", "-d", "-s", "godot:*"], capture_output=True, text=True)
    return res.stdout

if __name__ == "__main__":
    action = sys.argv[1] if len(sys.argv) > 1 else "launch"
    if action == "launch":
        wake_and_launch()
    elif action == "capture":
        path = sys.argv[2] if len(sys.argv) > 2 else "s24_view_live.png"
        capture(path)
    elif action == "tap":
        tap(int(sys.argv[2]), int(sys.argv[3]))
    elif action == "logcat":
        print(get_logcat()[-2500:])
    elif action == "install":
        ensure_connected()
        apk = sys.argv[2] if len(sys.argv) > 2 else r"c:\Work\pulse\godot\build\pulse_tensorgrid.apk"
        res = subprocess.run([ADB, "-s", DEVICE, "install", "-r", apk], capture_output=True, text=True)
        print("Install result:", res.stdout, res.stderr)
    elif action == "reset":
        ensure_connected()
        run_adb(["shell", "pm", "clear", "com.pulse.tensorgrid"])
        print("Data cleared.")
        wake_and_launch()
        capture(sys.argv[2] if len(sys.argv) > 2 else r"C:\Users\haika\.gemini\antigravity\brain\15e67bf6-06e8-43f9-a150-5f23637cec2d\s24_view_fresh_emergence.png")
    elif action == "play":
        wake_and_launch()
        capture(sys.argv[2] if len(sys.argv) > 2 else "s24_view_live.png")
