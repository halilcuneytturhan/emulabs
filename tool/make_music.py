#!/usr/bin/env python3
"""EmuLabs müzikleri: kodla bestelenip sentezlenir (dış ses/lisans yok).
Çalıştır: python3 tool/make_music.py  ->  assets/audio/menu_loop.ogg, oyun_loop.ogg (ffmpeg gerekir)
Tarz: hoplayan, neşeli parti müziği (pizzicato bas, marimba, ıslık melodi, alkış).
Melodiler bu proje için yazılmıştır."""
import numpy as np, subprocess, os, wave

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")


def hz(n):  # MIDI -> Hz
    return 440.0 * 2 ** ((n - 69) / 12)


def env(n, a, d, sustain=0.0):
    t = np.arange(n) / SR
    e = np.exp(-t / d) * (1 - sustain) + sustain
    att = int(a * SR)
    if att > 0:
        e[:att] *= np.linspace(0, 1, att)
    return e


def marimba(f, dur):
    n = int(dur * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t / 0.03)
    return s * env(n, 0.002, 0.22)


def pluck(f, dur):  # pizzicato bas
    n = int(dur * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * 2 * f * t) + 0.2 * np.sign(np.sin(2 * np.pi * f * t))
    return s * env(n, 0.003, 0.12)


def whistle(f, dur):  # ıslık/kazoo benzeri melodi sesi
    n = int(dur * SR); t = np.arange(n) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 4, 0, 1)
    ph = np.cumsum(2 * np.pi * f * vib / SR)
    s = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
    e = env(n, 0.015, 0.5, 0.55)
    rel = min(n, int(0.04 * SR)); e[-rel:] *= np.linspace(1, 0, rel)
    return s * e


def brass(f, dur):  # parlak nefesli vuruş (stab): testere dalga + yumuşak filtre
    n = int(dur * SR); t = np.arange(n) / SR
    ph = 2 * np.pi * f * t
    s = sum(np.sin(k * ph) / k * (0.85 ** k) for k in range(1, 9))
    s += 0.5 * sum(np.sin(k * ph * 1.004) / k * (0.85 ** k) for k in range(1, 9))   # hafif koro
    e = env(n, 0.012, 0.18, 0.35)
    rel = min(n, int(0.05 * SR)); e[-rel:] *= np.linspace(1, 0, rel)
    return s * e * 0.5


def glock(f, dur):
    n = int(dur * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2.76 * t)) * env(n, 0.001, 0.35)


def kick(dur=0.25):
    n = int(dur * SR); t = np.arange(n) / SR
    f = 130 * np.exp(-t / 0.04) + 48
    return np.sin(np.cumsum(2 * np.pi * f / SR)) * env(n, 0.001, 0.12)


def clap(dur=0.2, seed=1):
    rng = np.random.default_rng(seed); n = int(dur * SR)
    s = rng.standard_normal(n)
    s = np.convolve(s, [1, -0.9], "same")
    e = env(n, 0.001, 0.06)
    for k in (0.01, 0.02):
        i = int(k * SR); e[i:] += env(n - i, 0.0, 0.05) * 0.6
    return s * e * 0.5


def hat(dur=0.06, seed=2):
    rng = np.random.default_rng(seed); n = int(dur * SR)
    s = np.diff(rng.standard_normal(n + 1))
    return s * env(n, 0.0, 0.015) * 0.35


def place(buf, s, at, gain):
    i = int(at * SR)
    j = min(len(buf), i + len(s))
    if i < len(buf):
        buf[i:j] += s[: j - i] * gain


# Akorlar: (kök, tür) ; M=majör, m=minör, 7=dominant
CH = {"M": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10]}


def song(bpm, bars, prog, melody, swing=0.0, energy=1.0, stabs=None):
    beat = 60.0 / bpm
    total = bars * 4 * beat
    L = np.zeros(int(total * SR) + SR); R = np.zeros_like(L)
    for b in range(bars):
        root, kind = prog[b % len(prog)]
        t0 = b * 4 * beat
        notes = [root + i for i in CH[kind]]
        # oom-pah: bas 1 ve 3'te kök/beşli, 2 ve 4'te marimba akoru
        for q in range(4):
            tq = t0 + q * beat
            if q % 2 == 0:
                bn = root - 24 if q == 0 else root - 24 + 7
                s = pluck(hz(bn), beat * 0.9)
                place(L, s, tq, 0.5); place(R, s, tq, 0.5)
                place(L, kick(), tq, 0.55 * energy); place(R, kick(), tq, 0.55 * energy)
            else:
                for k, nn in enumerate(notes[:3]):
                    s = marimba(hz(nn), beat * 0.8)
                    place(L, s, tq + 0.004 * k, 0.12 * (1.2 - 0.4 * k / 2)); place(R, s, tq + 0.004 * k, 0.12 * (0.8 + 0.4 * k / 2))
                c = clap(seed=b * 4 + q)
                place(L, c, tq, 0.35 * energy); place(R, c, tq + 0.003, 0.35 * energy)
            # sekizlik hi-hat (hafif swing)
            for e8 in range(2):
                th = tq + e8 * beat / 2 + (swing * beat / 2 if e8 else 0)
                h = hat(seed=b * 8 + q * 2 + e8)
                place(L, h, th, 0.5 * energy); place(R, h, th, 0.65 * energy)
        # sekizlik marimba arpeji (hareket katar)
        if energy >= 0.8:
            arp = notes[:3] + [notes[1] + 12 if len(notes) > 1 else root + 12]
            for e8 in range(8):
                ta = t0 + e8 * beat / 2 + (swing * beat / 2 if e8 % 2 else 0)
                s = marimba(hz(arp[e8 % 4] + 12), beat * 0.45)
                place(L, s, ta, 0.06 if e8 % 2 else 0.09); place(R, s, ta, 0.09 if e8 % 2 else 0.06)
        # ara vuruşlarda (offbeat) bas sıçraması
        for q in range(4):
            tb = t0 + q * beat + beat / 2
            s = pluck(hz(root - 12 + (7 if q % 2 else 0)), beat * 0.35)
            place(L, s, tb, 0.22 * energy); place(R, s, tb, 0.22 * energy)
        # her 4. ölçünün sonunda trampet/alkış geçişi
        if b % 4 == 3:
            for k in range(4):
                tf = t0 + 3 * beat + k * beat / 4
                c = clap(0.12, seed=900 + b * 4 + k)
                place(L, c, tf, (0.18 + 0.06 * k) * energy); place(R, c, tf, (0.18 + 0.06 * k) * energy)
    # nefesli akor vuruşları: her ölçüde verilen vuruşlarda (ör. [0, 1.5, 3])
    if stabs:
        for b in range(bars):
            root, kind = prog[b % len(prog)]
            notes = [root + i for i in CH[kind]][:3]
            for sb in stabs[b % len(stabs)]:
                ts = (b * 4 + sb) * beat
                for k, nn in enumerate(notes):
                    st_ = brass(hz(nn), beat * 0.45)
                    place(L, st_, ts, 0.07); place(R, st_, ts + 0.002 * k, 0.07)
    # melodi: (bar, beat_ofs, nota, süre_vuruş); None = sus
    for (bar, bo, n, d) in melody:
        if n is None:
            continue
        tm = (bar * 4 + bo) * beat
        s = whistle(hz(n), d * beat)
        place(L, s, tm, 0.22); place(R, s, tm, 0.2)
        if d <= 0.5:
            g = glock(hz(n + 12), 0.4)
            place(L, g, tm, 0.05); place(R, g, tm, 0.07)
    n = int(total * SR)
    L, R = L[:n], R[:n]
    # döngü dikişi için çok kısa giriş/çıkış
    fade = int(0.005 * SR)
    for ch in (L, R):
        ch[:fade] *= np.linspace(0, 1, fade); ch[-fade:] *= np.linspace(1, 0, fade)
    st = np.stack([L, R], 1)
    st = np.tanh(st * 1.1) * 0.6
    return st


def phrase(start_bar, seq):
    """seq: [(nota, vuruş), ...] art arda dizilir."""
    out = []; pos = 0.0
    for n, d in seq:
        out.append((start_bar + int(pos // 4), pos % 4, n, d)); pos += d
    return out


def save(name, st):
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((st * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", "-ar", "32000",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(wav)


C, D, E, F, G, A, B = 72, 74, 76, 77, 79, 81, 83
# --- OYUN: hızlı, hoplayan (F majör hissi, C merkezli)
prog_g = [(60, "M"), (65, "M"), (67, "7"), (60, "M"), (69, "m"), (65, "M"), (62, "m"), (67, "7")]
mel_g = []
a = [(C, .5), (E, .5), (G, 1), (A, .5), (G, .5), (E, 1),
     (F, .5), (A, .5), (C + 12, 1), (A, .5), (F, .5), (D, 1),
     (G, .5), (B, .5), (D + 12, .5), (B, .5), (G, 1), (F, .5), (E, .5),
     (E, .5), (D, .5), (C, .5), (D, .5), (E, 2)]
b = [(A, .75), (G, .25), (E, .5), (C, .5), (D, .5), (E, .5), (C, 1),
     (F, .5), (F, .5), (A, .5), (C + 12, .5), (A, 1), (F, 1),
     (D, .5), (E, .5), (F, .5), (A, .5), (G, .5), (F, .5), (E, .5), (D, .5),
     (G, .5), (A, .5), (B, .5), (C + 12, .5), (D + 12, 1), (None, 1)]
mel_g += phrase(0, a) + phrase(4, b) + phrase(8, a) + phrase(12, b)
oyun = song(168, 16, prog_g, mel_g, swing=0.08, energy=1.15, stabs=[[1.5, 3.5], [1.5, 3.5], [1.5, 3.5], [0.5, 1.5, 2.5, 3.5]])
save("oyun_loop", oyun)

# --- MENÜ: daha sakin, sallanan (swing'li)
prog_m = [(65, "M"), (60, "M"), (62, "m"), (67, "7")]
m1 = [(A, 1), (G, .5), (F, .5), (A, 1.5), (None, .5),
      (G, 1), (E, .5), (C, .5), (E, 1.5), (None, .5),
      (D, .5), (F, .5), (A, .5), (D + 12, .5), (C + 12, 1), (A, 1),
      (B, .5), (A, .5), (G, .5), (F, .5), (G, 2)]
m2 = [(C + 12, 1), (A, .5), (F, .5), (G, 1), (E, 1),
      (G, .5), (F, .5), (E, .5), (D, .5), (C, 2),
      (D, 1), (F, .5), (A, .5), (G, .5), (F, .5), (D, 1),
      (E, .5), (F, .5), (G, .5), (B, .5), (C + 12, 2)]
mel_m = phrase(0, m1) + phrase(4, m2) + phrase(8, m1) + phrase(12, m2)
menu = song(132, 16, prog_m, mel_m, swing=0.22, energy=0.9)
save("menu_loop", menu)
# --- MAÇ ÖNCESİ (çark + tanıtım): heyecan yükselen, nefesli vuruşlu, kısa döngü
prog_h = [(67, "M"), (64, "m"), (60, "M"), (62, "7")]
h1 = [(G, .5), (G, .5), (B, .5), (D + 12, 1), (B, .5), (D + 12, 1),
      (E + 12, .5), (D + 12, .5), (B, .5), (G, .5), (E, 1), (None, 1),
      (C + 12, .5), (C + 12, .5), (E + 12, .5), (G + 12, 1), (E + 12, .5), (C + 12, 1),
      (D + 12, .5), (C + 12, .5), (B, .5), (A, .5), (D + 12, 2)]
mel_h = phrase(0, h1) + phrase(4, h1)
hazir = song(156, 8, prog_h, mel_h, swing=0.0, energy=1.1, stabs=[[0, 1, 2, 3], [0.5, 1.5, 2.5, 3.5]])
save("hazir_loop", hazir)
print("ok")
