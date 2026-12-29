"""Synthesizes 12 original cyber-tactical combat SFX WAVs for PULSE (44.1 kHz, 16-bit mono).
Pure procedural synthesis using numpy + scipy.signal — zero external samples, zero TTS voice.
Run: python c:/Work/pulse/godot/tools/build_combat_sfx.py
"""
import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
OUT_DIR = r"c:\Work\pulse\godot\assets\audio"
rng = np.random.default_rng(2028)


def t_axis(sec: float) -> np.ndarray:
    return np.arange(int(SR * sec)) / float(SR)


def lowpass(x: np.ndarray, hz: float) -> np.ndarray:
    b, a = butter(2, np.clip(hz / (SR / 2.0), 0.001, 0.99), btype="low")
    return lfilter(b, a, x)


def highpass(x: np.ndarray, hz: float) -> np.ndarray:
    b, a = butter(2, np.clip(hz / (SR / 2.0), 0.001, 0.99), btype="high")
    return lfilter(b, a, x)


def bandpass(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    b, a = butter(2, [np.clip(lo / (SR / 2.0), 0.001, 0.98), np.clip(hi / (SR / 2.0), 0.002, 0.99)], btype="band")
    return lfilter(b, a, x)


def sweep_sin(t: np.ndarray, f0: float, f1: float, k: float) -> np.ndarray:
    f = f1 + (f0 - f1) * np.exp(-k * t)
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    return np.sin(phase)


def sweep_saw(t: np.ndarray, f0: float, f1: float, k: float) -> np.ndarray:
    f = f1 + (f0 - f1) * np.exp(-k * t)
    phase = np.cumsum(f) / SR
    return 2.0 * (phase - np.floor(phase + 0.5))


def note_bell(t_local: np.ndarray, freq: float, decay: float, amp: float = 1.0) -> np.ndarray:
    mask = t_local >= 0.0
    tt = np.maximum(0.0, t_local)
    env = np.minimum(1.0, tt / 0.005) * np.exp(-tt * decay) * mask
    fm = np.sin(2.0 * np.pi * freq * 2.0 * tt) * 0.42 * np.exp(-tt * (decay * 1.4))
    sig = 0.72 * np.sin(2.0 * np.pi * freq * tt + fm) + 0.22 * np.sin(2.0 * np.pi * freq * 3.0 * tt) * np.exp(-tt * (decay * 1.7))
    return sig * env * amp


def mix_at(dst: np.ndarray, src: np.ndarray, start_sec: float, gain: float = 1.0) -> None:
    s = int(start_sec * SR)
    if s >= len(dst):
        return
    e = min(len(dst), s + len(src))
    dst[s:e] += src[: e - s] * gain


def save_wav(name: str, x: np.ndarray, drive: float = 1.0, target_db: float = -1.0) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    y = np.tanh(x * drive) if drive > 1.0 else x.copy()
    fi = min(int(SR * 0.003), len(y) // 10)
    fo = min(int(SR * 0.015), len(y) // 6)
    if fi > 0:
        y[:fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 0:
        y[-fo:] *= np.linspace(1.0, 0.0, fo)
    peak = float(np.max(np.abs(y)))
    amp = 10.0 ** (target_db / 20.0)
    y = y / max(peak, 1e-6) * amp
    pcm = np.clip(y * 32767.0, -32767, 32767).astype(np.int16)
    path = os.path.join(OUT_DIR, f"{name}.wav")
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"wrote {name}.wav ({len(y) / SR:.2f}s, {os.path.getsize(path) // 1024} KB)")


def build_prompt_strike() -> None:
    t = t_axis(0.34)
    out = np.zeros_like(t)
    # Crisp data-lock tick
    click = bandpass(rng.standard_normal(int(SR * 0.025)), 2200, 6200) * np.exp(-t_axis(0.025) / 0.006)
    mix_at(out, click, 0.0, 0.85)
    # Upward resonant laser snap
    snap_t = t_axis(0.14)
    snap = sweep_sin(snap_t, 420, 1680, 12) * np.exp(-snap_t / 0.075)
    mix_at(out, snap, 0.018, 0.65)
    # Plasma transient punch
    punch_t = t_axis(0.24)
    punch = (
        sweep_sin(punch_t, 280, 72, 16) * np.exp(-punch_t / 0.095) * 0.9
        + lowpass(sweep_saw(punch_t, 520, 180, 10), 2600) * np.exp(-punch_t / 0.065) * 0.42
        + highpass(rng.standard_normal(len(punch_t)), 2800) * np.exp(-punch_t / 0.018) * 0.55
    )
    mix_at(out, punch, 0.042, 0.95)
    save_wav("sfx_prompt_strike", out, drive=1.5)


def build_prompt_disrupt() -> None:
    t = t_axis(0.38)
    out = np.zeros_like(t)
    # FM cyber-glitch modulation zap
    mod = np.sin(2.0 * np.pi * (46.0 + 90.0 * np.exp(-t * 14.0)) * t) * 4.5
    carrier_f = 1280.0 * np.exp(-t * 3.8) + 210.0
    zap = np.sin(2.0 * np.pi * np.cumsum(carrier_f) / SR + mod) * np.exp(-t / 0.14)
    out += zap * 0.68
    # Crystalline spark ping
    spark = note_bell(t - 0.03, 1568.0, 12.0, 0.48) + note_bell(t - 0.075, 2093.0, 14.0, 0.36)
    out += spark
    # Filtered digital hiss burst
    hiss = bandpass(rng.standard_normal(len(t)), 1900, 6800) * np.exp(-t / 0.045) * 0.42
    out += hiss
    save_wav("sfx_prompt_disrupt", out, drive=1.45)


def build_prompt_support() -> None:
    t = t_axis(0.44)
    out = np.zeros_like(t)
    # Ascending maj9 crystalline synth arpeggio (C5-E5-G5-B5-D6)
    notes = [523.25, 659.25, 783.99, 987.77, 1174.66]
    for i, f in enumerate(notes):
        out += note_bell(t - i * 0.048, f, 8.5 - i * 0.4, 0.42)
    # Warm shimmering tail
    shimmer = np.sin(2.0 * np.pi * 1567.98 * t) * np.minimum(1.0, t / 0.12) * np.exp(-t / 0.22) * 0.16
    out += shimmer
    save_wav("sfx_prompt_support", out, drive=1.08)


def build_pa_cast() -> None:
    t = t_axis(0.62)
    out = np.zeros_like(t)
    # Triple-slot fusion lock-in ticks (0.00, 0.045, 0.09)
    for i, f in enumerate([660.0, 880.0, 1320.0]):
        tt = t_axis(0.055)
        tick = (np.sin(2.0 * np.pi * f * tt) * 0.7 + highpass(rng.standard_normal(len(tt)), 3200) * 0.3) * np.exp(-tt / 0.018)
        mix_at(out, tick, i * 0.045, 0.78)
    # Deep sub-swell into blazing chord fanfare (E4-B4-E5-G#5-B5)
    chord_t = t - 0.12
    sub = sweep_sin(np.maximum(0.0, chord_t), 150.0, 46.0, 7.0) * (chord_t >= 0.0) * np.exp(-np.maximum(0.0, chord_t) / 0.34)
    out += sub * 0.88
    chord = [329.63, 493.88, 659.25, 830.61, 987.77]
    for i, f in enumerate(chord):
        wave_s = lowpass(sweep_saw(np.maximum(0.0, chord_t), f * 0.992, f, 16.0), 4200.0)
        env = (chord_t >= 0.0) * np.minimum(1.0, np.maximum(0.0, chord_t) / 0.016) * np.exp(-np.maximum(0.0, chord_t) / (0.38 - i * 0.02))
        out += wave_s * env * 0.22
    out += note_bell(chord_t, 1661.22, 6.5, 0.35)
    save_wav("sfx_pa_cast", out, drive=1.55)


def build_ult_ready() -> None:
    t = t_axis(0.44)
    out = np.zeros_like(t)
    # Capacitor charge-up sweep (320 -> 1480 Hz)
    sw_t = t_axis(0.18)
    sw = sweep_sin(sw_t, 320.0, 1480.0, 0.01)
    # Linear exponential rise
    f_rise = 320.0 * ((1480.0 / 320.0) ** (sw_t / 0.18))
    sw = np.sin(2.0 * np.pi * np.cumsum(f_rise) / SR) * np.minimum(1.0, sw_t / 0.02) * (1.0 - 0.15 * (sw_t / 0.18))
    mix_at(out, sw, 0.0, 0.58)
    # Bright metallic ready chime (A5 + E6)
    out += note_bell(t - 0.16, 880.0, 8.0, 0.55)
    out += note_bell(t - 0.185, 1318.51, 7.2, 0.52)
    out += note_bell(t - 0.20, 1760.0, 9.5, 0.24)
    save_wav("sfx_ult_ready", out, drive=1.18)


def build_ult_irene_cast() -> None:
    t = t_axis(0.52)
    out = np.zeros_like(t)
    # Tactical slide-rack mechanical clack (2 crisp metallic transients)
    for dt, f_lo, f_hi in [(0.0, 1200, 4800), (0.068, 1800, 6500)]:
        ct = t_axis(0.04)
        clack = bandpass(rng.standard_normal(len(ct)), f_lo, f_hi) * np.exp(-ct / 0.011)
        clack += np.sin(2.0 * np.pi * (420.0 if dt == 0.0 else 640.0) * ct) * np.exp(-ct / 0.015) * 0.45
        mix_at(out, clack, dt, 0.92)
    # Plasma magazine overcharge rise
    rt = t_axis(0.28)
    f_r = 240.0 * ((1560.0 / 240.0) ** (rt / 0.28))
    rise = np.sin(2.0 * np.pi * np.cumsum(f_r) / SR) * np.linspace(0.2, 1.0, len(rt)) * np.exp(-rt / 0.28)
    mix_at(out, rise, 0.11, 0.52)
    # Ignition sub-thump
    it = t_axis(0.26)
    ign = sweep_sin(it, 190.0, 42.0, 13.0) * np.exp(-it / 0.14)
    mix_at(out, ign, 0.24, 0.95)
    save_wav("sfx_ult_irene_cast", out, drive=1.7)


def build_ult_irene_shot() -> None:
    t = t_axis(0.18)
    # Rail-pistol transient crack + brassy FM body + low-mid kick
    crack = highpass(rng.standard_normal(len(t)), 2400) * np.exp(-t / 0.014) * 0.92
    kick = sweep_sin(t, 280.0, 68.0, 24.0) * np.exp(-t / 0.068) * 1.0
    fm = np.sin(2.0 * np.pi * (560.0 - 240.0 * t) * t) * 2.2 * np.exp(-t / 0.032)
    body = np.sin(2.0 * np.pi * np.cumsum(940.0 - 540.0 * np.minimum(1.0, t / 0.10)) / SR + fm) * np.exp(-t / 0.048) * 0.58
    out = crack + kick + body
    save_wav("sfx_ult_irene_shot", out, drive=1.85)


def build_ult_sera_cast() -> None:
    t = t_axis(0.66)
    out = np.zeros_like(t)
    # Regal crystalline harp/bell arpeggio (E5-G#5-B5-D#6-E6)
    notes = [659.25, 830.61, 987.77, 1244.51, 1318.51]
    for i, f in enumerate(notes):
        out += note_bell(t - i * 0.062, f, 6.2 - i * 0.25, 0.42)
    # Ominous orbital lock-on sub-sweep
    sub = sweep_sin(t, 120.0, 52.0, 3.2) * np.minimum(1.0, t / 0.08) * np.exp(-t / 0.42) * 0.62
    out += sub
    save_wav("sfx_ult_sera_cast", out, drive=1.22)


def build_ult_sera_slam() -> None:
    t = t_axis(0.72)
    out = np.zeros_like(t)
    # High-speed descending monolith whistle (0.0 -> 0.16s)
    wt = t_axis(0.18)
    wf = 1600.0 * ((120.0 / 1600.0) ** (wt / 0.18))
    whistle = np.sin(2.0 * np.pi * np.cumsum(wf) / SR) * np.linspace(0.25, 1.0, len(wt)) * 0.48
    mix_at(out, whistle, 0.0, 1.0)
    # Colossal sub-bass shatter on impact (0.14s)
    st = t - 0.14
    mask = st >= 0.0
    stt = np.maximum(0.0, st)
    boom = sweep_sin(stt, 115.0, 30.0, 8.5) * np.exp(-stt / 0.34) * mask * 1.15
    crunch = lowpass(rng.standard_normal(len(t)), 1400) * np.exp(-stt / 0.11) * mask * 0.85
    glass = highpass(rng.standard_normal(len(t)), 3400) * np.exp(-stt / 0.05) * mask * 0.65
    crown_ring = note_bell(st, 1046.5, 4.8, 0.34) + note_bell(st - 0.015, 1567.98, 4.4, 0.28)
    out += boom + crunch + glass + crown_ring
    save_wav("sfx_ult_sera_slam", out, drive=1.8)


def build_ult_rook_cast() -> None:
    t = t_axis(0.56)
    out = np.zeros_like(t)
    # Heavy hydraulic Aegis shield lock-clank
    ct = t_axis(0.08)
    clank = (
        sweep_sin(ct, 210.0, 62.0, 22.0) * np.exp(-ct / 0.045) * 0.9
        + bandpass(rng.standard_normal(len(ct)), 700, 2900) * np.exp(-ct / 0.024) * 0.82
        + np.sin(2.0 * np.pi * 520.0 * ct) * np.exp(-ct / 0.045) * 0.38
    )
    mix_at(out, clank, 0.0, 0.95)
    # Deep turbine power-up (90 -> 420 Hz)
    tt = t_axis(0.36)
    tf = 90.0 * ((420.0 / 90.0) ** (tt / 0.36))
    turbine = lowpass(2.0 * (np.cumsum(tf) / SR - np.floor(np.cumsum(tf) / SR + 0.5)), 1100.0)
    turbine *= np.linspace(0.25, 1.0, len(tt)) * np.exp(-tt / 0.38)
    mix_at(out, turbine, 0.05, 0.58)
    # Steel harmonic ring
    out += note_bell(t - 0.14, 392.0, 6.0, 0.42) + note_bell(t - 0.16, 587.33, 6.5, 0.26)
    save_wav("sfx_ult_rook_cast", out, drive=1.6)


def build_ult_rook_slam() -> None:
    t = t_axis(0.76)
    # Seismic armored kinetic shock-ram
    boom = sweep_sin(t, 132.0, 26.0, 7.5) * np.exp(-t / 0.38) * 1.25
    # Tungsten shield bell clang
    clang = (
        note_bell(t, 293.66, 4.5, 0.58)
        + note_bell(t, 440.0 * 1.414, 6.2, 0.34)
        + note_bell(t, 1174.66, 9.5, 0.26)
    )
    # Sweeping energy wall whoosh
    whoosh_src = rng.standard_normal(len(t))
    whoosh = bandpass(whoosh_src, 320, 2100) * np.minimum(1.0, t / 0.015) * np.exp(-t / 0.22) * 0.92
    snap = highpass(rng.standard_normal(len(t)), 2800) * np.exp(-t / 0.022) * 0.72
    out = boom + clang + whoosh + snap
    save_wav("sfx_ult_rook_slam", out, drive=1.9)


def build_critical_hit() -> None:
    t = t_axis(0.44)
    # Razor-sharp anime flash-chime (A6 + E7) + crisp sub-drop + electric crackle
    chime = note_bell(t, 1760.0, 9.2, 0.46) + note_bell(t - 0.012, 2637.02, 10.5, 0.36)
    sub = sweep_sin(t, 210.0, 42.0, 14.0) * np.exp(-t / 0.16) * 0.95
    crackle = bandpass(rng.standard_normal(len(t)), 2600, 7600) * np.exp(-t / 0.036) * 0.78
    out = chime + sub + crackle
    save_wav("sfx_critical_hit", out, drive=1.6)


if __name__ == "__main__":
    build_prompt_strike()
    build_prompt_disrupt()
    build_prompt_support()
    build_pa_cast()
    build_ult_ready()
    build_ult_irene_cast()
    build_ult_irene_shot()
    build_ult_sera_cast()
    build_ult_sera_slam()
    build_ult_rook_cast()
    build_ult_rook_slam()
    build_critical_hit()
    print("DONE: 12 original combat SFX synthesized.")
