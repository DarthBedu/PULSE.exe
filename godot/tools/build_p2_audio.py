"""Generate original Tier P2 audio assets for PULSE (stdlib only, 16-bit mono 22050 Hz WAV)."""
import math
import os
import random
import struct
import wave

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    peak = max(1e-6, max(abs(x) for x in samples))
    scale = min(1.0, 0.92 / peak) if peak > 0.92 else 1.0
    frames = bytearray()
    for x in samples:
        s = max(-1.0, min(1.0, x * scale))
        frames += struct.pack("<h", int(round(s * 32767.0)))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(bytes(frames))
    print(f"Wrote {filename}: {len(samples)} samples ({len(samples)/SR:.3f}s)")


def lowpass(samples: list[float], alpha: float) -> list[float]:
    out = []
    y = 0.0
    for x in samples:
        y += alpha * (x - y)
        out.append(y)
    return out


def env_ad(i: int, n: int, attack_s: float = 0.006, release_pow: float = 1.6) -> float:
    t = i / SR
    dur = n / SR
    a = min(1.0, t / max(1e-5, attack_s))
    r = max(0.0, 1.0 - (t / max(1e-5, dur))) ** release_pow
    return a * r


def gen_chirp_rook() -> list[float]:
    """Resolute stoic baritone square+triangle synth chirp (155 -> 172 Hz)."""
    n = int(SR * 0.090)
    raw = []
    phase = 0.0
    for i in range(n):
        u = i / max(1, n - 1)
        freq = 155.0 + 17.0 * (u ** 0.8)
        phase += 2.0 * math.pi * freq / SR
        tri = (2.0 / math.pi) * math.asin(math.sin(phase))
        sq = 1.0 if math.sin(phase) >= 0.0 else -1.0
        sub = math.sin(0.5 * phase)
        s = (0.52 * tri + 0.30 * sq + 0.22 * sub) * env_ad(i, n, 0.005, 1.35)
        raw.append(s)
    return [x * 0.82 for x in lowpass(raw, 0.34)]


def gen_chirp_noir() -> list[float]:
    """Hard-boiled radio-static censorship blip (128 Hz + bit-crushed static crackle)."""
    rng = random.Random(1954)
    n = int(SR * 0.100)
    raw = []
    phase = 0.0
    hold = 0.0
    for i in range(n):
        u = i / max(1, n - 1)
        freq = 128.0 - 16.0 * u
        phase += 2.0 * math.pi * freq / SR
        body = math.sin(phase) + 0.35 * math.sin(2.0 * phase)
        if i % 4 == 0:
            # Bit-crushed static censorship texture
            hold = round((rng.random() * 2.0 - 1.0) * 5.0) / 5.0
        # Slight mid-blip sputter like a censored voicebar
        gate = 0.45 if 0.42 < u < 0.56 else 1.0
        s = (0.48 * body + 0.42 * hold) * gate * env_ad(i, n, 0.004, 1.25)
        raw.append(s)
    # Band-limit slightly to sound like a gritty detective radio
    lp = lowpass(raw, 0.48)
    out = []
    prev = 0.0
    for x in lp:
        hp = x - 0.82 * prev
        prev = x
        out.append((0.68 * x + 0.32 * hp) * 0.85)
    return out


def gen_chirp_sentinel() -> list[float]:
    """Disciplined military comm-link dual-tone cadence (245 Hz + 368 Hz + squelch)."""
    rng = random.Random(2028)
    n = int(SR * 0.085)
    raw = []
    p1 = 0.0
    p2 = 0.0
    for i in range(n):
        t = i / SR
        u = i / max(1, n - 1)
        f1 = 245.0 if u < 0.48 else 262.0
        f2 = 368.0 if u < 0.48 else 392.0
        p1 += 2.0 * math.pi * f1 / SR
        p2 += 2.0 * math.pi * f2 / SR
        tone = 0.55 * math.sin(p1) + 0.32 * math.sin(p2)
        squelch = (rng.random() * 2.0 - 1.0) * math.exp(-t * 90.0) * 0.45
        env = min(1.0, t / 0.003) * (1.0 - u ** 2.2)
        raw.append((tone + squelch) * env)
    return [x * 0.78 for x in lowpass(raw, 0.52)]


def gen_chirp_hex() -> list[float]:
    """Bright Mod Forge metallic FM chime chirp (370 -> 445 Hz)."""
    n = int(SR * 0.090)
    raw = []
    pc = 0.0
    pm = 0.0
    for i in range(n):
        t = i / SR
        u = i / max(1, n - 1)
        fc = 370.0 + 75.0 * (u ** 0.75)
        fm = fc * 2.5
        pc += 2.0 * math.pi * fc / SR
        pm += 2.0 * math.pi * fm / SR
        mod_idx = 1.6 * math.exp(-t * 28.0)
        s = math.sin(pc + mod_idx * math.sin(pm)) * env_ad(i, n, 0.003, 1.8)
        raw.append(s)
    return [x * 0.76 for x in lowpass(raw, 0.62)]


def gen_step() -> list[float]:
    """Soft grounded boot-tap on dusk stone tile."""
    rng = random.Random(77)
    n = int(SR * 0.055)
    raw = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 115.0 * math.exp(-t * 22.0) + 52.0
        phase += 2.0 * math.pi * freq / SR
        thump = math.sin(phase) * math.exp(-t * 58.0) * 0.65
        grit = (rng.random() * 2.0 - 1.0) * math.exp(-t * 85.0) * 0.55
        raw.append(thump + grit)
    return [x * 0.75 for x in lowpass(raw, 0.28)]


def gen_bgm_undernet() -> list[float]:
    """7.5s seamless loop (96 BPM, 3 bars of 4/4 in D minor) — smoky dark noir alley synth."""
    bpm = 96.0
    beat_s = 60.0 / bpm  # 0.625s
    total_beats = 12  # 3 bars of 4/4 = 7.5s exact
    dur = total_beats * beat_s
    n = int(round(dur * SR))
    tail_n = int(SR * 0.35)
    rng = random.Random(909)

    # Chord progression in D minor (Dm9 -> Bbmaj7 -> Gm9)
    chords = [
        (0.0, 4.0, [146.83, 174.61, 220.00, 261.63, 329.63]),
        (4.0, 4.0, [116.54, 174.61, 220.00, 293.66]),
        (8.0, 4.0, [196.00, 233.08, 293.66, 349.23, 220.00]),
    ]
    # Walking muted upright-style sub bass (beat, len, freq)
    bass = [
        (0.0, 0.9, 73.42), (1.0, 0.45, 73.42), (2.0, 0.9, 87.31), (3.0, 0.9, 65.41),
        (4.0, 0.9, 58.27), (5.0, 0.45, 58.27), (6.0, 0.9, 73.42), (7.0, 0.9, 55.00),
        (8.0, 0.9, 49.00), (9.0, 0.45, 58.27), (10.0, 0.9, 65.41), (11.0, 0.9, 69.30),
    ]
    # Sparse noir high electric-piano motif
    motif = [
        (0.5, 1.1, 587.33), (2.5, 0.9, 523.25),
        (4.5, 1.2, 440.00), (6.75, 0.8, 392.00),
        (8.5, 1.0, 523.25), (10.5, 1.1, 440.00),
    ]

    buf = [0.0] * (n + tail_n)

    # Subtle vinyl rain-air noise bed
    rain = lowpass([rng.random() * 2.0 - 1.0 for _ in range(n + tail_n)], 0.14)
    for i in range(n + tail_n):
        buf[i] += rain[i] * 0.032

    # Warm detuned dark pad chords
    for start_b, len_b, freqs in chords:
        s0 = int(start_b * beat_s * SR)
        sn = int((len_b * beat_s + 0.30) * SR)
        for i in range(sn):
            idx = s0 + i
            if idx >= len(buf):
                break
            t = i / SR
            env = min(1.0, t / 0.25) * max(0.0, 1.0 - (i / sn) ** 2.0)
            val = 0.0
            for f in freqs:
                val += math.sin(2.0 * math.pi * f * t) + 0.45 * math.sin(2.0 * math.pi * (f * 1.003) * t)
            buf[idx] += (val / max(1, len(freqs))) * 0.13 * env

    # Walking muted bass
    for start_b, len_b, f in bass:
        s0 = int(start_b * beat_s * SR)
        sn = int((len_b * beat_s) * SR)
        for i in range(sn):
            idx = s0 + i
            if idx >= len(buf):
                break
            t = i / SR
            env = min(1.0, t / 0.012) * math.exp(-t * 3.8)
            tone = 0.78 * math.sin(2.0 * math.pi * f * t) + 0.22 * math.sin(2.0 * math.pi * f * 2.0 * t)
            buf[idx] += tone * 0.36 * env

    # Sparse moody electric-piano motif
    for start_b, len_b, f in motif:
        s0 = int(start_b * beat_s * SR)
        sn = int((len_b * beat_s) * SR)
        for i in range(sn):
            idx = s0 + i
            if idx >= len(buf):
                break
            t = i / SR
            env = min(1.0, t / 0.015) * math.exp(-t * 2.6)
            bell = math.sin(2.0 * math.pi * f * t + 0.55 * math.exp(-t * 6.0) * math.sin(2.0 * math.pi * f * 2.0 * t))
            buf[idx] += bell * 0.14 * env

    # Subtle swung brush kick/hat pulse
    for b in range(total_beats):
        s0 = int(b * beat_s * SR)
        if b % 4 in (0, 2):
            kn = int(SR * 0.14)
            for i in range(kn):
                if s0 + i >= len(buf):
                    break
                t = i / SR
                kf = 52.0 + 68.0 * math.exp(-t * 30.0)
                buf[s0 + i] += math.sin(2.0 * math.pi * kf * t) * math.exp(-t * 22.0) * 0.22
        hs = s0 + int(beat_s * 0.5 * SR)
        hn = int(SR * 0.05)
        for i in range(hn):
            if hs + i >= len(buf):
                break
            t = i / SR
            buf[hs + i] += (rng.random() * 2.0 - 1.0) * math.exp(-t * 75.0) * 0.05

    # Wrap tail cleanly back onto start for seamless loop
    loop = buf[:n]
    for i in range(tail_n):
        w = 1.0 - (i / max(1, tail_n))
        loop[i] += buf[n + i] * w

    # Final gentle warmth low-pass
    lp = lowpass(loop, 0.42)
    return [x * 0.85 for x in lp]


if __name__ == "__main__":
    write_wav("sfx_chirp_rook.wav", gen_chirp_rook())
    write_wav("sfx_chirp_noir.wav", gen_chirp_noir())
    write_wav("sfx_chirp_sentinel.wav", gen_chirp_sentinel())
    write_wav("sfx_chirp_hex.wav", gen_chirp_hex())
    write_wav("sfx_step.wav", gen_step())
    write_wav("bgm_net_undernet.wav", gen_bgm_undernet())
