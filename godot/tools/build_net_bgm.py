"""Deterministic procedural chiptune/lo-fi looping BGM synthesizer for PULSE Net Overworld.
Generates 3 seamless looping 16-bit mono 22050Hz WAV tracks in godot/assets/audio/:
  - bgm_net_home.wav       : Warm Dusk Tokyo lo-fi synth (96 BPM, Cmaj7-Am7-Fmaj7-G6)
  - bgm_net_quarantine.wav : Quarantine Firewall tension pulse (116 BPM, D minor)
  - bgm_net_archive.wav    : Old Net Archive crystalline echo (80 BPM, F# minor 9)
"""
import math
import os
import struct
import wave

OUT_DIR = r"c:\Work\pulse\godot\assets\audio"
SR = 22050


def midi_to_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def write_wav(path: str, samples: list[float]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # Peak normalize gently to ~0.78 to keep clean headroom
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.78 / max(peak, 1e-5)
    # Apply 15ms crossfade at loop boundaries for click-free seamless looping
    xf = min(int(SR * 0.015), len(samples) // 8)
    for i in range(xf):
        t = i / float(xf)
        samples[i] = samples[i] * t + samples[-xf + i] * (1.0 - t)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        raw = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(s * scale * 32767.0)))
            raw.extend(struct.pack("<h", v))
        wf.writeframes(bytes(raw))
    print(f"Wrote {os.path.basename(path)} ({len(samples) / SR:.2f}s, {os.path.getsize(path) // 1024} KB)")


def synth_epiano(t_local: float, freq: float, dur: float, amp: float) -> float:
    if t_local < 0.0 or t_local > dur:
        return 0.0
    env = min(1.0, t_local / 0.012) * math.exp(-t_local * 2.2) * min(1.0, (dur - t_local) / 0.04)
    w = 2.0 * math.pi * freq * t_local
    return amp * env * (0.72 * math.sin(w) + 0.22 * math.sin(2.0 * w) * math.exp(-t_local * 3.0) + 0.06 * math.sin(3.0 * w))


def synth_bell(t_local: float, freq: float, dur: float, amp: float) -> float:
    if t_local < 0.0 or t_local > dur:
        return 0.0
    env = min(1.0, t_local / 0.008) * math.exp(-t_local * 3.6) * min(1.0, (dur - t_local) / 0.03)
    w = 2.0 * math.pi * freq * t_local
    return amp * env * (0.75 * math.sin(w) + 0.25 * math.sin(2.0 * w + 0.4 * math.sin(3.0 * w)))


def synth_bass(t_local: float, freq: float, dur: float, amp: float) -> float:
    if t_local < 0.0 or t_local > dur:
        return 0.0
    env = min(1.0, t_local / 0.010) * math.exp(-t_local * 3.2) * min(1.0, (dur - t_local) / 0.025)
    w = 2.0 * math.pi * freq * t_local
    # Warm triangle + fundamental sine
    tri = (2.0 / math.pi) * math.asin(math.sin(w))
    return amp * env * (0.65 * math.sin(w) + 0.35 * tri)


def build_net_home() -> None:
    """Cozy Warm Dusk Tokyo twilight-town theme (92 BPM, 16 bars = ~41.7s loop)."""
    bpm = 92.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    total_dur = bar * 16.0
    n = int(SR * total_dur)
    out = [0.0] * n

    # Section A (bars 0-7): Fmaj7 -> Em7 -> Dm9 -> Cmaj7 (x2)
    # Section B (bars 8-15): Bbmaj7 -> Am7 -> Gm9 -> C9sus4 (x2)
    chords = [
        [65, 69, 72, 76], [64, 67, 71, 74], [62, 65, 69, 72, 76], [60, 64, 67, 71],
        [65, 69, 72, 76], [64, 67, 71, 74], [62, 65, 69, 72, 76], [60, 64, 67, 71],
        [70, 74, 77, 81], [69, 72, 76, 79], [67, 70, 74, 77, 81], [60, 65, 67, 70, 74],
        [70, 74, 77, 81], [69, 72, 76, 79], [67, 70, 74, 77, 81], [60, 65, 67, 70, 74],
    ]
    bass_roots = [41, 40, 38, 36, 41, 40, 38, 36, 46, 45, 43, 36, 46, 45, 43, 36]
    melody = [
        (0.0, 81, 1.5), (1.5, 79, 0.5), (2.0, 77, 1.5), (3.5, 76, 0.5),
        (4.0, 74, 2.0), (6.0, 72, 1.5), (7.5, 74, 0.5),
        (8.0, 76, 1.5), (9.5, 74, 0.5), (10.0, 72, 1.5), (11.5, 69, 0.5),
        (12.0, 71, 2.0), (14.0, 72, 2.0),
        (16.0, 81, 1.5), (17.5, 84, 0.5), (18.0, 83, 1.5), (19.5, 79, 0.5),
        (20.0, 77, 1.5), (21.5, 76, 0.5), (22.0, 74, 2.0),
        (24.0, 76, 1.5), (25.5, 77, 0.5), (26.0, 79, 1.5), (27.5, 76, 0.5),
        (28.0, 74, 2.0), (30.0, 72, 2.0),
        (32.0, 81, 1.5), (33.5, 82, 0.5), (34.0, 84, 1.5), (35.5, 81, 0.5),
        (36.0, 79, 2.0), (38.0, 76, 1.5), (39.5, 79, 0.5),
        (40.0, 77, 1.5), (41.5, 74, 0.5), (42.0, 72, 2.0),
        (44.0, 74, 1.5), (45.5, 76, 0.5), (46.0, 79, 2.0),
        (48.0, 82, 1.5), (49.5, 81, 0.5), (50.0, 79, 1.5), (51.5, 77, 0.5),
        (52.0, 76, 2.0), (54.0, 72, 2.0),
        (56.0, 74, 1.5), (57.5, 77, 0.5), (58.0, 76, 1.5), (59.5, 74, 0.5),
        (60.0, 72, 4.0),
    ]

    for i in range(n):
        t = i / float(SR)
        bar_idx = min(15, int(t // bar))
        t_bar = t - bar_idx * bar
        s = 0.0
        for note in chords[bar_idx]:
            hz = midi_to_hz(note)
            s += synth_epiano(t_bar, hz, bar, 0.11)
            s += synth_epiano(t_bar - beat * 2.5, hz, beat * 1.5, 0.06)
        bhz = midi_to_hz(bass_roots[bar_idx])
        s += synth_bass(t_bar, bhz, beat * 2.0, 0.20)
        s += synth_bass(t_bar - beat * 2.0, bhz, beat * 1.5, 0.14)
        # Gentle kalimba/harp arpeggio shimmer
        arp_idx = int(t_bar // (beat * 0.5)) % len(chords[bar_idx])
        t_arp = t_bar - int(t_bar // (beat * 0.5)) * (beat * 0.5)
        s += synth_bell(t_arp, midi_to_hz(chords[bar_idx][arp_idx] + 12), beat * 0.8, 0.055)
        out[i] = s

    for b_start, note, b_len in melody:
        t0 = b_start * beat
        dur = b_len * beat
        hz = midi_to_hz(note)
        i0 = max(0, int(t0 * SR))
        i1 = min(n, int((t0 + dur) * SR))
        for i in range(i0, i1):
            out[i] += synth_bell((i / float(SR)) - t0, hz, dur, 0.15)

    # Warm 1-pole low-pass smoothing
    lp = 0.0
    alpha = 0.28
    for i in range(n):
        lp = lp + alpha * (out[i] - lp)
        out[i] = lp

    write_wav(os.path.join(OUT_DIR, "bgm_net_home.wav"), out)


def build_net_quarantine() -> None:
    """Tense Firewall pulse (116 BPM, D minor, 4 bars = 8.28s loop)."""
    bpm = 116.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    total_dur = bar * 4.0
    n = int(SR * total_dur)
    out = [0.0] * n

    bass_seq = [38, 38, 41, 38, 45, 43, 41, 40] * 2  # 16 eighth-note driving pattern per 2 bars
    arp = [62, 65, 69, 70, 69, 65, 64, 62]
    step = beat * 0.5

    for i in range(n):
        t = i / float(SR)
        st_idx = int(t // step)
        t_st = t - st_idx * step
        bhz = midi_to_hz(bass_seq[st_idx % len(bass_seq)])
        s = synth_bass(t_st, bhz, step * 0.9, 0.30)
        # Subtle dark pad on D minor / Bb / Gm / A7
        bar_idx = min(3, int(t // bar))
        pad_roots = [[50, 53, 57], [46, 50, 53], [43, 46, 50], [45, 49, 52]][bar_idx]
        for pn in pad_roots:
            w = 2.0 * math.pi * midi_to_hz(pn) * t
            s += 0.065 * math.sin(w) * (0.7 + 0.3 * math.sin(2.0 * math.pi * t / beat))
        # Crisp radar arp every 2nd 8th note
        if st_idx % 2 == 0:
            ahz = midi_to_hz(arp[(st_idx // 2) % len(arp)])
            s += synth_bell(t_st, ahz, step * 1.4, 0.14)
        out[i] = s

    write_wav(os.path.join(OUT_DIR, "bgm_net_quarantine.wav"), out)


def build_net_archive() -> None:
    """Eerie crystalline Old Net Archive echo (80 BPM, F# minor 9, 4 bars = 12.0s loop)."""
    bpm = 80.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    total_dur = bar * 4.0
    n = int(SR * total_dur)
    out = [0.0] * n

    chords = [
        [54, 57, 61, 68],  # F#m9
        [50, 54, 57, 64],  # Dmaj9
        [49, 52, 56, 61],  # C#m7
        [52, 56, 59, 64],  # E6
    ]
    echo_notes = [
        (0.0, 73, 2.0), (2.0, 76, 1.5), (3.5, 78, 0.5),
        (4.0, 73, 2.0), (6.5, 69, 1.5),
        (8.0, 71, 2.0), (10.0, 68, 2.0),
        (12.0, 69, 1.5), (13.5, 71, 0.5), (14.0, 73, 2.0),
    ]

    for i in range(n):
        t = i / float(SR)
        bar_idx = min(3, int(t // bar))
        t_bar = t - bar_idx * bar
        s = 0.0
        # Shimmering glass pad
        for idx, note in enumerate(chords[bar_idx]):
            hz = midi_to_hz(note)
            det = 1.0 + (0.002 if idx % 2 == 0 else -0.002)
            w = 2.0 * math.pi * hz * det * t
            fade = min(1.0, t_bar / 0.25) * min(1.0, (bar - t_bar) / 0.25)
            s += 0.11 * fade * (0.8 * math.sin(w) + 0.2 * math.sin(2.0 * w))
        # Deep archive sub-pulse
        sub_hz = midi_to_hz(chords[bar_idx][0] - 12)
        s += 0.20 * math.sin(2.0 * math.pi * sub_hz * t) * (0.65 + 0.35 * math.sin(2.0 * math.pi * t / (beat * 2.0)))
        out[i] = s

    # Crystalline echoing motif (main + delayed quiet echo)
    for b_start, note, b_len in echo_notes:
        t0 = b_start * beat
        dur = b_len * beat
        hz = midi_to_hz(note)
        for delay, gain in [(0.0, 0.20), (beat * 0.75, 0.09)]:
            ts = (t0 + delay) % total_dur
            i0 = int(ts * SR)
            steps = int(dur * SR)
            for k in range(steps):
                idx = (i0 + k) % n
                out[idx] += synth_bell(k / float(SR), hz, dur, gain)

    write_wav(os.path.join(OUT_DIR, "bgm_net_archive.wav"), out)


if __name__ == "__main__":
    build_net_home()
    build_net_quarantine()
    build_net_archive()
