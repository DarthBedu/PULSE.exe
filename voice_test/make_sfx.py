"""Makes punchy layered impact sounds for Tensor Grid.
Run: py voice_test/make_sfx.py   -> writes godot/assets/audio/sfx_impact_heavy.wav and sfx_impact_light.wav
All sounds are synthesised here (sine sub-bass + noise burst + click, then soft clipping). No outside audio used.
"""
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
OUT = r"C:\Work\pulse\godot\assets\audio"
rng = np.random.default_rng(7)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def lowpass(x, hz):
    b, a = butter(2, hz / (SR / 2), btype="low")
    return lfilter(b, a, x)


def highpass(x, hz):
    b, a = butter(2, hz / (SR / 2), btype="high")
    return lfilter(b, a, x)


def sweep(t, f0, f1, k):
    # exponential pitch drop f0 -> f1, rate k
    f = f1 + (f0 - f1) * np.exp(-k * t)
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase)


def save(name, x):
    x = np.tanh(x * 1.0)
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.95
    pcm = (x * 32767).astype(np.int16)
    with wave.open(f"{OUT}\\{name}.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", name, len(x) / SR, "s")


# HEAVY: order hit. Deep thump + crunchy body + bright crack + short tail.
t = t_axis(0.85)
sub = sweep(t, 150, 38, 9) * np.exp(-t / 0.32) * 1.0
body = lowpass(rng.standard_normal(len(t)), 900) * np.exp(-t / 0.09) * 0.9
crack = highpass(rng.standard_normal(len(t)), 2500) * np.exp(-t / 0.018) * 0.8
mid = sweep(t, 420, 110, 18) * np.exp(-t / 0.12) * 0.6
tail = lowpass(rng.standard_normal(len(t)), 500) * np.exp(-t / 0.35) * 0.18
x = sub + body + crack + mid + tail
x = np.tanh(x * 2.4)          # crunch
x[: int(SR * 0.002)] *= np.linspace(0, 1, int(SR * 0.002))  # avoid click at start
save("sfx_impact_heavy", x)

# LIGHT: normal shot hit. Short thump + snap.
t = t_axis(0.28)
sub = sweep(t, 220, 70, 16) * np.exp(-t / 0.10)
snap = highpass(rng.standard_normal(len(t)), 1800) * np.exp(-t / 0.014) * 0.7
body = lowpass(rng.standard_normal(len(t)), 1200) * np.exp(-t / 0.05) * 0.5
x = np.tanh((sub + snap + body) * 2.0)
x[: int(SR * 0.0015)] *= np.linspace(0, 1, int(SR * 0.0015))
save("sfx_impact_light", x)
