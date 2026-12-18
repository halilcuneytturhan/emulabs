#!/usr/bin/env python3
"""Menü fon müziği: kodla üretilir (dış ses/lisans yok).
Çalıştır: python3 tool/make_music.py  ->  assets/audio/menu_loop.wav
Neşeli, yumuşak marimba/çan ezgisi, pizzicato bas, hafif shaker. 8 ölçü, döngüsüz kesintisiz."""
import wave, numpy as np, os

RATE = 22050
BPM = 104
BEAT = 60.0 / BPM
BARS = 8
N = int(round(BARS * 4 * BEAT * RATE))
out = np.zeros(N)

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)

def put(start_beat, sig):
    i = int(start_beat * BEAT * RATE)
    for k in range(len(sig)):          # döngü başına sarar: kesintisiz loop
        out[(i + k) % N] += sig[k]

def marimba(m, dur, amp):
    t = np.arange(int(dur * RATE)) / RATE
    f = hz(m)
    env = np.exp(-t * 7.0) * np.minimum(1, t * 600)
    return amp * env * (np.sin(2*np.pi*f*t) + 0.25*np.sin(2*np.pi*4*f*t)*np.exp(-t*20) + 0.1*np.sin(2*np.pi*2*f*t))

def bell(m, dur, amp):
    t = np.arange(int(dur * RATE)) / RATE
    f = hz(m)
    env = np.exp(-t * 3.0) * np.minimum(1, t * 800)
    return amp * env * (np.sin(2*np.pi*f*t) + 0.3*np.sin(2*np.pi*2.76*f*t)*np.exp(-t*6))

def bass(m, dur, amp):
    t = np.arange(int(dur * RATE)) / RATE
    f = hz(m)
    env = np.exp(-t * 5.0) * np.minimum(1, t * 300)
    return amp * env * (np.sin(2*np.pi*f*t) + 0.2*np.sin(2*np.pi*2*f*t))

def shaker(amp):
    t = np.arange(int(0.06 * RATE)) / RATE
    rng = np.random.default_rng(3)
    n = rng.uniform(-1, 1, len(t))
    n = n - np.convolve(n, np.ones(3)/3, 'same')   # tiz gürültü
    return amp * n * np.exp(-t * 60)

# Akorlar (kök MIDI): C, Am, F, G  x2
chords = [(48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [59, 62, 67])] * 2
for bar, (root, tri) in enumerate(chords):
    b0 = bar * 4
    put(b0, bass(root, 0.9, 0.32)); put(b0 + 2, bass(root + 7, 0.9, 0.26))
    put(b0 + 1.5, bass(root + 12, 0.4, 0.12))
    for k, m in enumerate(tri):            # yumuşak akor arpeji
        put(b0 + 1 + k * 0.5 + (bar % 2) * 0.0, marimba(m, 0.6, 0.07))
    for e in range(8):
        put(b0 + e * 0.5 + 0.5, shaker(0.05 if e % 2 else 0.03))

# Ezgi (sekizlikler: [vuruş, nota, uzunluk])
mel = [
    (0, 72, 1), (1, 76, .5), (1.5, 79, .5), (2, 76, 1), (3, 74, 1),
    (4, 72, .5), (4.5, 69, .5), (5, 72, 1), (6, 76, 1.5), (7.5, 74, .5),
    (8, 72, 1), (9, 69, .5), (9.5, 72, .5), (10, 77, 1), (11, 76, 1),
    (12, 74, 1), (13, 71, .5), (13.5, 74, .5), (14, 79, 2),
    (16, 79, .5), (16.5, 77, .5), (17, 76, 1), (18, 79, 1), (19, 84, 1),
    (20, 81, 1), (21, 79, .5), (21.5, 76, .5), (22, 72, 1.5), (23.5, 76, .5),
    (24, 77, 1), (25, 76, .5), (25.5, 74, .5), (26, 72, 1), (27, 69, 1),
    (28, 71, 1), (29, 74, 1), (30, 72, 2),
]
for b, m, d in mel:
    put(b, marimba(m, max(0.5, d * BEAT * 1.6), 0.2))
    if d >= 1.5:
        put(b, bell(m + 12, 1.2, 0.05))

# Yumuşak sınırlama ve normalize
out = np.tanh(out * 1.4)
out *= 0.8 / np.max(np.abs(out))
path = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "menu_loop.wav")
with wave.open(path, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes((out * 32767).astype("<i2").tobytes())
print("yazıldı:", os.path.normpath(path), "%.1f sn" % (N / RATE))
