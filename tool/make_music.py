#!/usr/bin/env python3
"""EmuLabs müzikleri: kodla bestelenip sentezlenir (dış ses/lisans yok).
Çalıştır: python3 tool/make_music.py  ->  assets/audio/{menu,hazir,oyun}_loop.ogg (numpy ve ffmpeg gerekir)
Tarz: modern elektronik. Menü sakin ve havalı (100 bpm), çark gerilimli, oyun içi enerjik (124 bpm).
Islık, marimba, kazoo YOK: kullanıcı eskisini "çocuk müziği gibi" buldu (2026-12-22).
Melodiler bu proje için yazılmıştır."""
import numpy as np, subprocess, os, wave
from functools import lru_cache
from multiprocessing import Pool

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")


def hz(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def times(dur):
    return np.arange(int(dur * SR)) / SR


def ends(s, a=0.003, r=0.02):
    """Tık sesi olmasın: başı ve sonu yumuşat."""
    i, j = max(1, int(a * SR)), min(len(s), max(1, int(r * SR)))
    s[:i] *= np.linspace(0, 1, i)
    s[-j:] *= np.linspace(1, 0, j)
    return s


def synth(f, dur, lo, hi, tau, detune=0.0, odd=False, phase=0.0):
    """Testere (odd: kare) dalga; alçak geçiren süzgeç hi'den lo'ya tau hızında kapanır."""
    t = times(dur)
    cut = lo + (hi - lo) * np.exp(-t / tau)
    s = np.zeros(len(t))
    for d in ([0.0] if detune == 0 else [-detune, 0.0, detune]):
        ff = f * 2 ** (d / 1200)
        for k in range(1, min(48, int(15000 / ff)) + 1, 2 if odd else 1):
            s += np.sin(2 * np.pi * k * ff * t + phase + d * k) / k / np.sqrt(1 + (k * ff / cut) ** 4)
    return s / (1 if detune == 0 else 2.0)


# --- Çalgılar
@lru_cache(None)
def bass(n, dur):
    s = synth(hz(n), dur, 180, 1400, 0.09) + 0.8 * np.sin(2 * np.pi * hz(n) * times(dur))
    return ends(np.tanh(s * 1.3) * 0.7, 0.004, 0.03)


@lru_cache(None)
def sub(n, dur):
    s = np.sin(2 * np.pi * hz(n) * times(dur))
    return ends(np.tanh(s * 1.6) * 0.7, 0.01, 0.06)


@lru_cache(None)
def pluck(n, dur, bright=3500):
    return ends(synth(hz(n), dur, 250, bright, 0.07, 7) * np.exp(-times(dur) / 0.16), 0.002)


@lru_cache(None)
def lead(n, dur):
    s = synth(hz(n), dur, 1300, 4200, 0.18, 9) + 0.35 * synth(hz(n - 12), dur, 900, 2500, 0.2, odd=True)
    return ends(s * (0.55 + 0.45 * np.exp(-times(dur) / 0.25)), 0.006, 0.05)


@lru_cache(None)
def pad(n, dur, cut=900, phase=0.0):
    return ends(synth(hz(n), dur, cut, cut, 1.0, 11, phase=phase), min(0.25, dur * 0.2), min(0.3, dur * 0.2))


@lru_cache(None)
def stab(n, dur):
    return ends(synth(hz(n), dur, 500, 5000, 0.09, 12) * np.exp(-times(dur) / 0.2), 0.002)


@lru_cache(None)
def epiano(n, dur):
    t = times(dur)
    f = hz(n)
    s = np.sin(2 * np.pi * f * t + 1.1 * np.exp(-t / 0.5) * np.sin(2 * np.pi * f * t))
    s += 0.12 * np.sin(2 * np.pi * f * 7 * t) * np.exp(-t / 0.06)
    return ends(s * np.exp(-t / 1.1), 0.004, 0.08)


# --- Davul
def noise(dur, seed, lo, hi):
    n = int(dur * SR)
    x = np.fft.rfft(np.random.default_rng(seed).standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    x *= (f / lo) ** 2 / (1 + (f / lo) ** 2) / (1 + (f / hi) ** 4)
    return np.fft.irfft(x, n) * 0.6


@lru_cache(None)
def kick(soft=False):
    t = times(0.34)
    f = 46 + (90 if soft else 150) * np.exp(-t / 0.03)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.13)
    if not soft:
        s = s + 0.25 * noise(0.34, 5, 2000, 9000) * np.exp(-t / 0.004)
    return ends(np.tanh(s * (1.2 if soft else 1.9)), 0.001, 0.04)


@lru_cache(None)
def clap(seed=1):
    t = times(0.28)
    e = np.exp(-t / 0.075)
    for d in (0.011, 0.022):
        e += np.where(t > d, np.exp(-(t - d) / 0.012), 0) * 0.7
    return ends(noise(0.28, seed, 1100, 7000) * e, 0.001)


@lru_cache(None)
def snare(seed=3, g=1.0):
    t = times(0.24)
    s = noise(0.24, seed, 900, 8500) * np.exp(-t / 0.07) + 0.5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.05)
    return ends(s * g, 0.001)


@lru_cache(None)
def hat(seed=2, tau=0.022):
    d = tau * 6
    return ends(noise(d, seed, 7000, 15000) * np.exp(-times(d) / tau), 0.001, 0.01)


@lru_cache(None)
def riser(dur, seed=9):
    x = np.linspace(0, 1, int(dur * SR))
    return ends(noise(dur, seed, 500, 3000) * (1 - x) * x + noise(dur, seed + 1, 3000, 14000) * x ** 2.5, 0.05, 0.01)


class Song:
    """Kayıt dairesel: sondan taşan ses başa eklenir, döngü dikişsiz döner."""

    def __init__(self, bpm, bars):
        self.b = 60.0 / bpm
        self.n = int(round(bars * 4 * self.b * SR))
        self.music = np.zeros((2, self.n))   # kick'te kısılan taraf
        self.dry = np.zeros((2, self.n))
        self.send = np.zeros((2, self.n))    # yankıya giden
        self.kicks = []

    def put(self, s, beat, gain, pan=0.0, wet=0.0, dry=False):
        i = int(round(beat * self.b * SR))
        at = np.arange(i, i + len(s)) % self.n
        bus = self.dry if dry else self.music
        for c, g in ((0, 1 - max(0, pan)), (1, 1 + min(0, pan))):
            bus[c, at] += s * gain * g
            if wet:
                self.send[c, at] += s * gain * g * wet

    def kick(self, beat, gain=0.9, soft=False):
        self.kicks.append(beat)
        self.put(kick(soft), beat, gain, dry=True)

    def mix(self, duck=0.6):
        # Yan zincir: her kick'te müzik kısılıp geri kabarır (elektronik müziğin "pompalaması")
        g = np.ones(self.n)
        t = times(self.b * 0.95)
        dip = 1 - duck * np.exp(-t / (self.b * 0.28))
        for k in self.kicks:
            at = (int(round(k * self.b * SR)) + np.arange(len(t))) % self.n
            g[at] = np.minimum(g[at], dip)
        # Yankı: noktalı sekizlik, sağ sol çapraz + kısa oda
        wet = np.zeros_like(self.send)
        d = int(self.b * 0.75 * SR)
        src = self.send
        for k in range(1, 5):
            src = np.roll(src[::-1], d, axis=1) * 0.45
            wet += src
        room = np.random.default_rng(11).standard_normal((2, int(1.3 * SR)))
        room *= np.exp(-times(1.3) / 0.3) * 0.012
        for c in (0, 1):
            ir = np.zeros(self.n)
            ir[:room.shape[1]] = room[c]
            wet[c] += np.fft.irfft(np.fft.rfft(self.send[c]) * np.fft.rfft(ir), self.n)
        return (self.music + wet) * g + self.dry


def save(name, x, level, tilt=(-4, -3, 0, 6, 9, 8)):
    # Alttaki uğultuyu at, ses düzeyini eşitle, tepeleri yumuşakça sınırla
    f = np.fft.rfftfreq(x.shape[1], 1 / SR)
    # Telefon hoparlörü derin bası vermez: bas biraz kısılır, melodi ve ziller öne çıkar (dB)
    eq = 10 ** (np.interp(np.log10(f + 1), np.log10([40, 120, 300, 900, 3000, 10000]), tilt) / 20)
    x = np.fft.irfft(np.fft.rfft(x) * eq * (f / 32) ** 2 / (1 + (f / 32) ** 2), x.shape[1])
    x = np.tanh(x * level / np.sqrt(np.mean(x ** 2))) * 0.92
    pcm = (x.T * 32767).astype("<i2")
    p = os.path.join(OUT, name + ".wav")
    with wave.open(p, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "4",
                    "-map_metadata", "-1", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(p)


# Fa minör: Fm Db Ab Eb
FM = [(41, [53, 60, 63, 68]), (37, [53, 56, 61, 68]), (44, [56, 60, 63, 67]), (39, [55, 58, 63, 70])]


def oyun():
    """32 ölçü: A ritim ve arpej, B melodi, C nefes alma ve yükselme, D her şey."""
    s = Song(124, 32)
    # (vuruş, nota, uzunluk): 4 ölçülük ezgi, ikinci tekrarda sonu değişir
    hook = [(0, 72, .75), (.75, 75, .75), (1.5, 72, .5), (2.5, 70, .5), (3, 68, 1),
            (4, 68, .75), (4.75, 72, .75), (5.5, 70, .5), (6.5, 68, .5), (7, 65, 1),
            (8, 67, .75), (8.75, 68, .75), (9.5, 72, .5), (10.5, 75, .5), (11, 72, 1),
            (12, 70, 1.5), (13.5, 67, .5), (14, 70, 1), (15, 63, 1)]
    turn = hook[:-4] + [(12, 70, .75), (12.75, 72, .75), (13.5, 75, .5), (14, 79, 1), (15, 77, 1)]
    for bar in range(32):
        part, t = bar // 8, bar * 4
        root, ch = FM[bar % 4]
        calm, full, build = part == 2, part in (1, 3), bar in (22, 23)
        if not calm:
            for q in range(4):
                s.kick(t + q)
                if q % 2:
                    s.put(clap(bar + q), t + q, 0.42, wet=0.15, dry=True)
                s.put(hat(q, 0.05), t + q + .5, 0.42, 0.15, dry=True)
            for i in range(16):
                s.put(hat(20 + i % 5), t + i / 4, [.22, .1, .16, .13][i % 4], -0.2, dry=True)
            if bar % 8 == 7:   # bölüm sonu geçişi
                for i in range(4):
                    s.put(snare(i, .4 + .15 * i), t + 3 + i / 4, 0.4, dry=True)
        elif not build:
            s.kick(t, 0.7)
            s.put(clap(bar), t + 2, 0.3, wet=0.6, dry=True)
        if build:
            step = .5 if bar == 22 else .25
            for i in range(int(4 / step)):
                s.put(snare(i, .3 + .6 * ((bar - 22) * 4 + i * step) / 8), t + i * step, 0.42, dry=True)
            if bar == 22:
                s.put(riser(8 * s.b), t, 0.4, dry=True)
        # Bas: on altılık, kesik; sakin bölümde uzun
        if calm:
            s.put(sub(root - 12 if root > 40 else root, 3.8 * s.b), t, 0.5)
        else:
            for at, up, ln in [(0, 0, .4), (.75, 0, .22), (1.5, 0, .4), (2.25, 12, .2), (2.5, 0, .4), (3.25, 0, .2), (3.5, 7, .4)]:
                s.put(bass(root + up, ln * s.b), t + at, 0.62)
        for i, n in enumerate(ch):
            s.put(pad(n, 4 * s.b, 1500 if calm else 800, i), t, 0.1 if calm else 0.055, [-.6, .3, -.3, .6][i], 0.4)
        # Arpej: 3+3+2 vurgulu
        for i in range(16):
            n = ch[[0, 2, 3, 1, 2, 3, 0, 2][i % 8]] + 12
            acc = 1.0 if i % 8 in (0, 3, 6) else 0.5
            s.put(pluck(n, .3, 1200 + 180 * (bar - 16) if calm else 3000), t + i / 4, 0.13 * acc * (.7 if full else 1), .5 if i % 2 else -.5, 0.5)
        if part == 3 or (part == 1 and bar % 2):
            for at in (0, .75, 1.5):
                for n in ch:
                    s.put(stab(n + 12, .3), t + at, 0.075, 0, 0.35)
    for start, mel in ((32, hook), (48, turn), (96, hook), (112, turn)):
        for at, n, ln in mel:
            s.put(lead(n, ln * s.b * .92), start + at, 0.2, 0, 0.4)
    save("oyun_loop", s.mix(0.6), 0.19)


def hazir():
    """8 ölçü: çark ve tanıtım; nabız gibi bas, büyüyen gerilim."""
    s = Song(124, 8)
    for bar in range(8):
        t = bar * 4
        root = [41, 41, 37, 39][bar // 2]
        ch = [[53, 56, 60], [53, 56, 60], [53, 56, 61], [55, 58, 63]][bar // 2]
        for q in (0, 1, 2, 3) if bar >= 4 else (0, 2):
            s.kick(t + q, 0.85)
        for i in range(8):
            s.put(bass(root + (12 if i == 5 else 0), .36 * s.b), t + i / 2, 0.55)
        for i in range(16):
            s.put(hat(i % 5), t + i / 4, [.24, .1, .17, .12][i % 4] * (.6 + bar / 18), -.2, dry=True)
            s.put(pluck(ch[[0, 1, 2, 1][i % 4]] + 12, .25, 1000 + 330 * bar), t + i / 4, 0.12, .5 if i % 2 else -.5, 0.5)
        s.put(clap(bar), t + 2 if bar < 4 else t + 1, 0.4, wet=.2, dry=True)
        if bar >= 4:
            s.put(clap(bar + 9), t + 3, 0.4, wet=.2, dry=True)
        for i, n in enumerate(ch):
            s.put(pad(n, 4 * s.b, 500 + 150 * bar, i), t, 0.08, (-.5, 0, .5)[i], .4)
            if bar % 2 == 0:
                s.put(stab(n + 12, .4), t, 0.13, 0, .7)
                s.put(stab(n + 12, .3), t + .75, 0.09, 0, .7)
        if bar == 7:
            for i in range(8):
                s.put(snare(i, .3 + .08 * i), t + 2 + i / 4, 0.42, dry=True)
    s.put(riser(16 * s.b), 16, 0.32, dry=True)
    save("hazir_loop", s.mix(0.55), 0.18)


def menu():
    """16 ölçü: sakin, havalı; elektrikli piyano, derin bas, geride kalan davul."""
    s = Song(100, 16)
    prog = [(40, [55, 59, 62, 66]), (36, [55, 59, 62, 64]), (43, [54, 59, 62, 66]), (38, [54, 57, 61, 64])]
    sw = 0.06   # on altılıklar hafif geç: rahat salınım
    mel = [(.5, 71, .5), (1, 74, .75), (1.75, 71, 1), (3.5, 69, .5), (4, 67, 1.5), (6.5, 64, .5), (7, 67, 1),
           (8.5, 66, .5), (9, 71, .75), (9.75, 69, 1), (11.5, 66, .5), (12, 64, 1.5), (14.5, 66, .5), (15, 69, 1)]
    for bar in range(16):
        t = bar * 4
        root, ch = prog[bar % 4]
        for at in (0, 1.75 + sw, 2.5) if bar % 2 == 0 else (0, .75 + sw, 2.5):
            s.kick(t + at, 0.75, True)
        for q in (1, 3):
            s.put(snare(q + bar, .8), t + q + .015, 0.33, wet=.15, dry=True)
        for i in range(16):
            if i % 2 == 0 or i in (7, 15):
                s.put(hat(i % 5, .05 if i == 14 else .02), t + i / 4 + (sw if i % 2 else 0), [.24, .1, .17, .1][i % 4], .2, dry=True)
        for at, ln, up in [(0, 1.3, 0), (1.75 + sw, .6, 0), (2.5, .9, 0), (3.5, .45, 7 if bar % 2 else 12)]:
            s.put(sub(root + up, ln * s.b), t + at, 0.3)
            s.put(bass(root + up, ln * s.b), t + at, 0.16)
        for at, ln, g in [(0, 1.6, 1), (1.75 + sw, .7, .7), (2.75 + sw, 1.2, .8)]:
            for i, n in enumerate(ch):
                s.put(epiano(n, ln * s.b), t + at + i * .012, 0.17 * g, (-.4, .2, -.2, .4)[i], .3)
        for i, n in enumerate(ch):
            s.put(pad(n, 4 * s.b, 650, i), t, 0.045, (-.6, .3, -.3, .6)[i], .4)
    for start in (16, 48):
        for at, n, ln in mel:
            s.put(pluck(n, max(.35, ln * s.b), 3200), start + at + (sw if at % .5 else 0), 0.42, .1, .7)
    save("menu_loop", s.mix(0.4), 0.16)


if __name__ == "__main__":
    with Pool(3) as pool:
        for job in [pool.apply_async(f) for f in (oyun, hazir, menu)]:
            job.get()
    print("ok")
