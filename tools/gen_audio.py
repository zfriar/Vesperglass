"""Synthesise Vesperglass's audio (original, procedural, deterministic).

Everything is built on the story's four-note resonance: D4 F4 A4 E5, a Dm(add9)
whose unresolved fourth note is the "9th".  Output: assets/audio/*.wav

  amb_keep / amb_saltbreak / amb_index   24 s seamless ambience beds (stereo)
  music_vesper                            64 s seamless modal pad + bell motif
  note_0..3                               the four resonance notes (bells)
  seam_hum_loop                           loop whose pitch the game ties to `w`
  stone_grind_loop                        grinding stone for moving slices
  portal_hum_loop                         extraction-fold hum
  step_stone_1..4, land_thud, jump_whoosh, shift_up, shift_down,
  chime_pickup/heart/seal/checkpoint, ui_notice, prism_ping, bell_toll,
  fall_splash, warden_alert, radio_blip, record_open
"""
from __future__ import annotations

import wave

import numpy as np
from scipy import signal

from art_common import out_path

SR = 44100          # SFX
SR_BED = 22050      # beds + music (band-limited content, smaller files)
NOTES = {"D4": 293.66, "F4": 349.23, "A4": 440.0, "E5": 659.25}
RNG = np.random.default_rng(2024)


def tarr(seconds: float, sr: int = SR) -> np.ndarray:
    return np.arange(int(seconds * sr)) / sr


def white(n: int, seed: int | None = None) -> np.ndarray:
    rng = np.random.default_rng(seed) if seed is not None else RNG
    return rng.standard_normal(n)


def sos_filter(x, kind, cutoff, sr, order=4):
    sos = signal.butter(order, cutoff, btype=kind, fs=sr, output="sos")
    return signal.sosfilt(sos, x)


def brown(n: int, sr: int, seed: int) -> np.ndarray:
    x = np.cumsum(white(n, seed))
    x -= np.linspace(x[0], x[-1], n)
    return x / (np.abs(x).max() + 1e-9)


def bell(freq, seconds, sr=SR, brightness=1.0, decay=1.0):
    """Inharmonic struck-bell tone."""
    t = tarr(seconds, sr)
    partials = [(0.5, 0.35, 2.2), (1.0, 1.0, 1.0), (1.19, 0.55, 0.8), (1.5, 0.35, 0.7),
                (2.0, 0.5, 0.6), (2.76, 0.28 * brightness, 0.45),
                (4.07, 0.16 * brightness, 0.3), (5.4, 0.1 * brightness, 0.2)]
    out = np.zeros_like(t)
    for ratio, amp, d in partials:
        out += amp * np.sin(2 * np.pi * freq * ratio * t + RNG.uniform(0, 6.28)) \
            * np.exp(-t / (decay * d * seconds * 0.28))
    out *= np.minimum(t / 0.003, 1.0)
    return out


def reverb(x, sr, rt60=2.0, wet=0.3, seed=11):
    n = int(rt60 * sr)
    t = np.arange(n) / sr
    decay = 10 ** (-3.0 * t / rt60)
    ir = sos_filter(white(n, seed) * decay, "lowpass", 6000, sr, 2)
    wetsig = signal.fftconvolve(x, ir)[: len(x)]
    wetsig *= np.abs(x).max() / (np.abs(wetsig).max() + 1e-9)
    return x * (1 - wet) + wet * wetsig


def loopify(x, sr, fade=2.0):
    """Make x (len N+fade) seamlessly loop at N using an equal-power crossfade."""
    f = int(fade * sr)
    n = len(x) - f
    ramp = np.linspace(0, np.pi / 2, f)
    out = x[:n].copy()
    out[:f] = x[:f] * np.sin(ramp) + x[n:n + f] * np.cos(ramp)
    return out


def norm(x, peak_db=-3.0):
    return x / (np.abs(x).max() + 1e-9) * 10 ** (peak_db / 20)


def write(name, x, sr=SR):
    path = out_path("assets", "audio", name + ".wav")
    data = np.clip(x, -1.0, 1.0)
    pcm = (data * 32767).astype("<i2")
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1 if pcm.ndim == 1 else pcm.shape[1])
        f.setsampwidth(2)
        f.setframerate(sr)
        f.writeframes(pcm.tobytes())
    print(f"  {name:22s} {len(pcm) / sr:5.1f}s  peak {20 * np.log10(np.abs(data).max() + 1e-9):6.1f} dB")


def ambience(kind: str, seconds: float = 24.0) -> np.ndarray:
    sr = SR_BED
    fade = 2.0
    n = int((seconds + fade) * sr)
    t = np.arange(n) / sr
    chans = []
    for ch in range(2):
        seed = 100 + ch * 7 + {"keep": 0, "saltbreak": 20, "index": 40}[kind]
        sea_gain, wind_gain, drip = {"keep": (1.0, 0.55, 0.0), "saltbreak": (1.2, 1.0, 0.0),
                                     "index": (0.55, 0.15, 1.0)}[kind]
        swell = 0.55 + 0.45 * np.sin(2 * np.pi * t / 6.0 + ch) * 0.6 + 0.4 * np.sin(2 * np.pi * t / 8.0 + 1.0 + ch) * 0.4
        sea = sos_filter(brown(n, sr, seed), "lowpass", 450 if kind != "index" else 260, sr, 3) * swell
        gust = 0.5 + 0.5 * np.sin(2 * np.pi * t / 12.0 + ch * 0.8) * np.sin(2 * np.pi * t / 6.0 + 0.4)
        wind = sos_filter(white(n, seed + 1), "bandpass", [280, 950], sr, 2) * (gust ** 2) * 0.9
        whistle = sos_filter(white(n, seed + 2), "bandpass", [1250, 1500], sr, 3) * (gust ** 3) * 0.7
        d1 = 36.71
        drone = (np.sin(2 * np.pi * d1 * t) + 0.6 * np.sin(2 * np.pi * (d1 * 2 + 0.25 * (1 if ch else -1)) * t)
                 + 0.25 * np.sin(2 * np.pi * d1 * 3 * t)) * 0.07
        x = sea * sea_gain + wind * wind_gain * 0.22 + whistle * wind_gain * 0.05 + drone
        x = sos_filter(x, "highpass", 22, sr, 2)
        if drip > 0:
            rng = np.random.default_rng(seed + 9)
            for _ in range(int(seconds * 0.5)):
                pos = int(rng.uniform(0, n - sr))
                f0 = rng.uniform(900, 2200)
                m = int(0.35 * sr)
                tt = np.arange(m) / sr
                blip = np.sin(2 * np.pi * (f0 + 600 * np.exp(-tt * 40)) * tt) * np.exp(-tt * 18) * rng.uniform(0.05, 0.14)
                x[pos:pos + m] += blip[: len(x[pos:pos + m])]
            x = reverb(x, sr, rt60=3.2, wet=0.45, seed=seed)
        chans.append(x)
    stereo = np.stack(chans, axis=1)
    looped = np.stack([loopify(stereo[:, c], sr, fade) for c in range(2)], axis=1)
    return norm(looped, -9.0) * 0.8


def music(seconds: float = 64.0) -> np.ndarray:
    sr = SR_BED
    fade = 4.0
    n = int((seconds + fade) * sr)
    t = np.arange(n) / sr
    chords = [[146.83, 220.0, 329.63, 349.23], [116.54, 174.61, 220.0, 293.66],
              [98.0, 146.83, 174.61, 233.08], [110.0, 164.81, 220.0, 246.94]]
    pad = np.zeros((n, 2))
    for ci, chord in enumerate(chords):
        start = ci * 16.0
        local = t - start
        a = np.clip(local / 5.0, 0, 1) * np.clip((16.0 + 5.0 - local) / 5.0, 0, 1)
        a = np.where((local > -0.1) & (local < 21.0), a, 0.0)
        for fi, f in enumerate(chord):
            for k, det in enumerate((-0.004, 0.0, 0.004)):
                ff = f * (1 + det)
                voice = sum(np.sin(2 * np.pi * ff * h * t + fi + k) / h ** 1.4 for h in range(1, 6))
                pad[:, 0] += voice * a * (0.5 + 0.1 * k) * 0.05
                pad[:, 1] += voice * a * (0.7 - 0.1 * k) * 0.05
    for c in range(2):
        pad[:, c] = sos_filter(pad[:, c], "lowpass", 1400, sr, 2)
    motif = [("D4", 6.0), ("F4", 22.0), ("A4", 38.0), ("E5", 54.0)]
    bells = np.zeros(n)
    for name, at in motif:
        b = bell(NOTES[name], 9.0, sr, brightness=0.6, decay=1.2)
        i = int(at * sr)
        bells[i:i + len(b)] += b[: len(bells[i:i + len(b)])] * 0.22
    mix = pad + np.stack([bells, np.roll(bells, 40)], axis=1)
    mix = np.stack([reverb(mix[:, c], sr, rt60=4.5, wet=0.55, seed=31 + c) for c in range(2)], axis=1)
    looped = np.stack([loopify(mix[:, c], sr, fade) for c in range(2)], axis=1)
    return norm(looped, -8.0)


def step(variant: int) -> np.ndarray:
    t = tarr(0.3)
    rng = np.random.default_rng(500 + variant)
    thump = np.sin(2 * np.pi * (80 + variant * 6) * t) * np.exp(-t / 0.05)
    grit = sos_filter(rng.standard_normal(len(t)), "bandpass", [260 + 40 * variant, 2200], SR, 2) * np.exp(-t / 0.035)
    click = sos_filter(rng.standard_normal(len(t)), "highpass", 2500, SR, 2) * np.exp(-t / 0.008) * 0.35
    return norm(reverb(thump * 0.9 + grit * 0.9 + click, SR, 1.1, 0.25, 40 + variant), -9.0)


def sweep_tone(f0, f1, seconds):
    t = tarr(seconds)
    f = f0 * (f1 / f0) ** (t / seconds)
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(phase) + 0.45 * np.sin(2.0 * phase) + 0.2 * np.sin(3.01 * phase)
    x *= 0.75 + 0.25 * np.sin(2 * np.pi * 14 * t)
    x += 0.12 * sos_filter(white(len(t), 3), "bandpass", [1500, 5000], SR, 2)
    x *= np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 1.4
    return x


def make_sfx() -> None:
    print("sfx")
    for i in range(4):
        write(f"step_stone_{i + 1}", step(i))
    t = tarr(0.55)
    thud = np.sin(2 * np.pi * (75 * np.exp(-t * 4) + 38) * t) * np.exp(-t / 0.12)
    thud += 0.5 * sos_filter(white(len(t), 8), "lowpass", 600, SR, 2) * np.exp(-t / 0.05)
    write("land_thud", norm(reverb(thud, SR, 1.4, 0.3, 5), -5.0))
    t = tarr(0.35)
    sw = sos_filter(white(len(t), 9), "bandpass", [500, 3200], SR, 2) * np.sin(np.pi * t / 0.35) ** 2
    write("jump_whoosh", norm(sw, -14.0))
    write("shift_up", norm(reverb(sweep_tone(280, 980, 0.55), SR, 1.6, 0.25, 5), -9.0))
    write("shift_down", norm(reverb(sweep_tone(980, 280, 0.55), SR, 1.6, 0.25, 6), -9.0))
    write("chime_pickup", norm(reverb(bell(880, 1.8, decay=0.9), SR, 2.0, 0.3, 7), -7.0))
    chord = sum(bell(f, 3.4, decay=1.4) * a for f, a in [(220, 1.0), (277.2, 0.7), (329.6, 0.7), (440, 0.5)])
    write("chime_heart", norm(reverb(chord, SR, 3.2, 0.4, 8), -5.0))
    seal = bell(660, 2.2) + 0.7 * bell(990, 2.2, brightness=0.5)
    write("chime_seal", norm(reverb(seal, SR, 2.6, 0.35, 9), -6.0))
    cp = bell(523.25, 1.0, decay=0.7) * 0.8
    cp2 = np.zeros(int(1.5 * SR))
    cp2[: len(cp)] += cp
    b2 = bell(783.99, 1.2, decay=0.7)
    off = int(0.22 * SR)
    cp2[off:off + len(b2)] += b2
    write("chime_checkpoint", norm(reverb(cp2, SR, 2.0, 0.3, 10), -8.0))
    t = tarr(0.14)
    write("ui_notice", norm(np.sin(2 * np.pi * 1320 * t) * np.exp(-t / 0.025) + 0.3 * np.sin(2 * np.pi * 1980 * t) * np.exp(-t / 0.02), -20.0))
    t = tarr(1.9)
    ping = np.sin(2 * np.pi * (1500 - 260 * (1 - np.exp(-t * 6))) * t) * np.exp(-t / 0.25)
    out = ping.copy()
    for k, g in [(0.28, 0.45), (0.55, 0.22), (0.9, 0.1)]:
        i = int(k * SR)
        out[i:] += g * ping[: len(out) - i]
    write("prism_ping", norm(reverb(out, SR, 2.0, 0.3, 12), -9.0))
    for idx, name in enumerate(["D4", "F4", "A4", "E5"]):
        write(f"note_{idx}", norm(reverb(bell(NOTES[name], 4.2, decay=1.2), SR, 3.0, 0.35, 20 + idx), -6.0))
    toll = sum(bell(73.42 * r, 9.0, decay=1.6, brightness=0.5) * a for r, a in [(1, 1.0), (2.01, 0.4), (3.0, 0.2)])
    write("bell_toll", norm(reverb(toll, SR, 5.0, 0.45, 30), -4.0))
    t = tarr(1.7)
    boom = np.sin(2 * np.pi * (60 * np.exp(-t * 2) + 28) * t) * np.exp(-t / 0.5)
    spl = sos_filter(white(len(t), 14), "lowpass", 2500, SR, 2) * np.exp(-t / 0.35)
    write("fall_splash", norm(reverb(boom + 0.6 * spl, SR, 2.0, 0.3, 13), -4.0))
    t = tarr(1.0)
    wa = (np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 466.16 * t)) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t))
    wa += 0.4 * sos_filter(white(len(t), 15), "bandpass", [1200, 4200], SR, 2) * (t / 1.0)
    wa *= np.minimum(t / 0.05, 1) * np.exp(-np.maximum(t - 0.55, 0) / 0.15)
    write("warden_alert", norm(wa, -8.0))
    t = tarr(0.22)
    rb = sos_filter(white(len(t), 16), "bandpass", [700, 3200], SR, 3) * (0.4 + 0.6 * (white(len(t), 17) > 0.5))
    rb += 0.5 * np.sin(2 * np.pi * 1480 * t) * np.exp(-t / 0.05)
    rb *= np.minimum(t / 0.004, 1) * np.exp(-np.maximum(t - 0.12, 0) / 0.04)
    write("radio_blip", norm(rb, -14.0))
    t = tarr(0.55)
    rs = sos_filter(white(len(t), 18), "bandpass", [1800, 6500], SR, 2) * (np.sin(np.pi * t / 0.55) ** 2) * (0.5 + 0.5 * white(len(t), 19) ** 2)
    write("record_open", norm(rs, -16.0))


def make_loops() -> None:
    print("loops")
    t = tarr(2.0)
    f0 = 110.0
    hum = sum(np.sin(2 * np.pi * f0 * h * t + h) / h ** 1.2 for h in range(1, 7))
    hum += 0.5 * sum(np.sin(2 * np.pi * (f0 * h + 1.0) * t) / h ** 1.2 for h in range(1, 4))
    hum *= 0.8 + 0.2 * np.sin(2 * np.pi * 2.0 * t)
    write("seam_hum_loop", norm(hum, -6.0))
    n = int(3.0 * SR)
    g = white(n + int(0.5 * SR), 40)
    g = sos_filter(g, "bandpass", [90, 520], SR, 3) * (0.6 + 0.4 * sos_filter(white(len(g), 41), "lowpass", 8, SR, 2) * 6)
    g += 0.25 * sos_filter(white(len(g), 42), "bandpass", [1200, 2600], SR, 2) * (0.4 + 0.6 * np.abs(sos_filter(white(len(g), 43), "lowpass", 14, SR, 2) * 8))
    write("stone_grind_loop", norm(loopify(g, SR, 0.5), -9.0))
    t = tarr(4.0)
    ph = (np.sin(2 * np.pi * 55 * t) + 0.7 * np.sin(2 * np.pi * 110.5 * t) + 0.4 * np.sin(2 * np.pi * 164.75 * t)
          + 0.25 * np.sin(2 * np.pi * 880 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.5 * t)))
    write("portal_hum_loop", norm(ph, -7.0))


def main() -> None:
    print("beds + music")
    for kind in ("keep", "saltbreak", "index"):
        write(f"amb_{kind}", ambience(kind), SR_BED)
    write("music_vesper", music(), SR_BED)
    make_sfx()
    make_loops()


if __name__ == "__main__":
    main()
