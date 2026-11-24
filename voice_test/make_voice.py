"""Makes announcer-style voice lines for Tensor Grid (Windows text-to-speech + effects).
Deep + echo for attacks and Think mode. Happy (higher, brighter, with a chime) for heal/support and a landed parry.
Output goes straight into godot/assets/audio/voice/.  Run: py make_voice.py"""
import subprocess, os
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "godot", "assets", "audio", "voice"))
os.makedirs(OUT, exist_ok=True)

# key -> (spoken text, style)
LINES = {
    "think_slowdown": ("SLOW DOWN", "deep"),
    "parry_success": ("PARRY", "happy"),
    # Attacks: deep
    "cannon": ("CANNON", "power"), "sword": ("SWORD", "power"), "spread": ("SPREAD", "power"),
    "quickshot": ("QUICK SHOT", "power"), "bomb": ("BOMB", "power"), "tick": ("TICK", "power"),
    "clearout": ("CLEAR OUT", "power"), "priority": ("PRIORITY", "power"), "lantern": ("LANTERN", "power"),
    "breaker": ("BREAKER", "power"), "streak": ("STREAK", "power"), "done": ("DONE", "power"),
    # Heal and support: happy
    "heal": ("HEAL", "happy"), "barrier": ("BARRIER", "happy"), "jump": ("JUMP", "happy"),
    "snooze": ("SNOOZE", "happy"), "recall": ("RECALL", "happy"), "restore": ("RESTORE", "happy"),
    "lullaby": ("LULLABY", "happy"), "dawn": ("DAWN", "happy"), "keepsake": ("KEEPSAKE", "happy"),
}

PS = r'''
Add-Type -AssemblyName System.Speech
$s = New-Object System.Speech.Synthesis.SpeechSynthesizer
$s.SelectVoice("Microsoft David Desktop")
$s.Rate = %d
$s.Volume = 100
$s.SetOutputToWaveFile("%s")
$s.Speak("%s")
$s.Dispose()
'''

def tts(text, path, rate):
    f = os.path.join(HERE, "_tts.ps1")
    open(f, "w").write(PS % (rate, path, text))
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", f], check=True)

def prep(x):
    x = x.astype(np.float32)
    if x.ndim > 1:
        x = x.mean(axis=1)
    return x / max(1e-6, np.abs(x).max())

def echo(x, sr, delay, g1, g2):
    e = int(sr * delay)
    out = np.zeros(len(x) + e * 3, dtype=np.float32)
    out[:len(x)] += x
    out[e:e + len(x)] += x * g1
    out[e * 2:e * 2 + len(x)] += x * g2
    return out

def fx_deep(x, sr):
    x = resample(x, int(len(x) * 1.18))            # deeper and a little slower
    x = np.round(x * 48) / 48                       # light digital grit
    d = int(sr * 0.012)
    ring = np.zeros_like(x); ring[d:] = x[:-d] * 0.45
    x = echo(x + ring, sr, 0.11, 0.35, 0.15)        # metallic ring + echo
    x = np.tanh(x * 1.6)
    return x / np.abs(x).max()

def fx_power(x, sr):
    """Shouted, huge, battle-announcer: CANNON! with a sub boom, heavy crunch and long echo."""
    from scipy.signal import butter, lfilter
    x = resample(x, int(len(x) * 1.30))             # much deeper
    n = len(x)
    t = np.arange(n) / sr
    x = x * (1.0 + 1.8 * np.exp(-t / 0.06))        # hard punch on the first syllable
    sub = resample(x, int(n * 2.0))[:n]             # octave-down copy for chest weight
    if len(sub) < n:
        sub = np.pad(sub, (0, n - len(sub)))
    b, a = butter(2, 380.0 / (sr / 2), "low")
    sub = lfilter(b, a, sub).astype(np.float32)
    x = x + sub * 1.2
    x = np.tanh(x * 3.2)                            # heavy saturation = loud and aggressive
    d = int(sr * 0.010)
    ring = np.zeros_like(x); ring[d:] = x[:-d] * 0.5
    x = x + ring
    # boom under the first moment of the word
    bn = int(sr * 0.45)
    bt = np.arange(bn) / sr
    boom = np.sin(2 * np.pi * (38.0 * bt + 70.0 * (1 - np.exp(-bt * 9.0)) / 9.0 * 0 + 90.0 * np.exp(-bt * 8.0) * 0.12)) * np.exp(-bt * 6.5)
    boom += np.sin(2 * np.pi * (140.0 * bt - 220.0 * bt * bt)) * np.exp(-bt * 14.0) * 0.6
    out = np.zeros(max(n, bn), dtype=np.float32)
    out[:n] += x / max(1e-6, np.abs(x).max())
    out[:bn] += boom.astype(np.float32) * 0.55
    out = echo(out, sr, 0.16, 0.45, 0.24)           # long stadium echo
    out = np.tanh(out * 1.5)
    return out / np.abs(out).max()

def chime(sr, notes=(784.0, 988.0, 1318.5), step=0.07, ring=0.22):
    n = int(sr * (step * len(notes) + ring))
    t = np.arange(n) / sr
    out = np.zeros(n, dtype=np.float32)
    for i, f in enumerate(notes):
        s = int(sr * step * i)
        tt = t[: n - s]
        env = np.exp(-tt * 9.0)
        out[s:] += (np.sin(2 * np.pi * f * tt) * 0.5 + np.sin(2 * np.pi * f * 2 * tt) * 0.18) * env
    return out / np.abs(out).max() * 0.55

def fx_happy(x, sr):
    x = resample(x, int(len(x) * 0.86))             # higher and quicker: sounds cheerful
    x = echo(x, sr, 0.07, 0.18, 0.06)               # short, light echo
    x = np.tanh(x * 1.1)
    x /= np.abs(x).max()
    c = chime(sr)
    out = np.zeros(len(x) + len(c) - int(sr * 0.05), dtype=np.float32)
    out[:len(x)] += x * 0.95
    off = len(x) - int(sr * 0.05)                   # sparkle right after the word
    out[off:off + len(c)] += c
    return out / np.abs(out).max()

for key, (text, style) in LINES.items():
    raw = os.path.join(HERE, key + "_raw.wav")
    tts(text + ("!" if style == "power" else ""), raw, {"deep": -3, "power": -1}.get(style, 1))
    sr, data = wavfile.read(raw)
    y = {"deep": fx_deep, "power": fx_power}.get(style, fx_happy)(prep(data), sr)
    wavfile.write(os.path.join(OUT, key + ".wav"), sr, (y * 0.97 * 32767).astype(np.int16))
    os.remove(raw)
os.remove(os.path.join(HERE, "_tts.ps1"))
print("made %d lines in %s" % (len(LINES), OUT))
