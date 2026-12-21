"""Offline score and foley for Thronebound Chess.

Run from the project root with Python, NumPy, SciPy and SoundFile installed.
This rewrites the four sound files. Godot imports them on its next scan.
"""
import numpy as np
import soundfile as sf
from scipy import signal

rng = np.random.default_rng(706)
sr = 44100
beat = 0.91
bars = 32
length = int(sr * beat * bars * 3)
out = np.zeros((length, 2), np.float32)


def seconds(d):
    return np.arange(int(sr * d), dtype=np.float32) / sr


def noise(t):
    return rng.normal(size=len(t)).astype(np.float32)


def band(y, a, b):
    return signal.sosfilt(signal.butter(2, [a, b], fs=sr, btype='bandpass', output='sos'), y).astype(np.float32)


def place(at, y, gain, pan=0):
    start = int(sr * at) % length
    y = np.asarray(y, dtype=np.float32) * gain
    for ch in [0, 1]:
        v = y * np.sqrt(0.5 + pan * (ch - 0.5))
        n = min(len(y), length - start)
        out[start:start + n, ch] += v[:n]
        out[:len(y) - n, ch] += v[n:]


def freq(m):
    return 440 * 2 ** ((m - 69) / 12)


def pluck(m, at, vol=1, pan=0):
    t = seconds(4.8)
    f = freq(m)
    a = np.zeros_like(t)
    finger = rng.uniform(0.18, 0.245)
    for h in range(1, 16):
        amp = np.sin(np.pi * h * finger) * np.sin(np.pi * h * 0.31) / h ** 1.2
        partial = f * h * (1 + 3.2e-05 * h * h)
        a += amp * np.cos(2 * np.pi * partial * t + 0.12) * np.exp(-t * (1.25 + 0.28 * h + partial / 970))
    a += 0.06 * band(noise(t), 350, 3600) * np.exp(-t * 75)
    a += 0.12 * np.sin(2 * np.pi * 185 * t) * np.exp(-t * 44)
    a *= 1 - np.exp(-t * 580)
    place(at * beat + rng.normal() * 0.009, a, 0.75 * vol, pan)


def bow(m, at, d, vol, pan):
    t = seconds(d * beat + 1.0)
    env = np.minimum(1, t / 0.68) * np.clip((t[-1] - t) / 1.08, 0, 1)
    env = np.sin(env * 1.57) ** 1.7 * (0.84 + 0.13 * np.sin(t * 3.3 + rng.uniform(0, 6)))
    f = freq(m)
    for voice in [-1, 1]:
        ph = rng.uniform(0, 6) + 2 * np.pi * f * (1 + voice * 0.0017) * t + 0.05 * np.sin(2 * np.pi * rng.uniform(4.4, 5.1) * t) + 0.11 * np.sin(t * 3.5)
        a = np.zeros_like(t)
        for h in range(1, 13):
            a += np.sin(h * ph + rng.uniform(0, 6)) * np.exp(-f * h / 1540) / h ** 1.33
        a += 0.04 * band(noise(t), 380, 2900)
        place(at * beat - 0.53, a * env, vol * 0.14, pan + voice * 0.17)


def toll(m, at, vol):
    t = seconds(8)
    a = np.zeros_like(t)
    for h, am in zip([0.5, 1, 1.5, 2.006, 2.405, 3.011, 4.12], [0.52, 1, 0.12, 0.36, 0.055, 0.12, 0.05]):
        a += am * np.sin(2 * np.pi * freq(m) * h * t) * np.exp(-t * (0.7 + h * 0.42))
    place(at * beat, a * (1 - np.exp(-t * 40)), vol, -0.26)


# Each chord and melody pair covers one three-beat bar. Pitches use MIDI numbers.
chords = [
    (38, 45, 53, 57, 64),
    (34, 41, 50, 57, 62),
    (33, 41, 48, 57, 60),
    (36, 43, 52, 55, 62),
    (31, 43, 50, 58, 62),
    (34, 41, 53, 57, 62),
    (33, 40, 52, 55, 62),
    (33, 40, 52, 57, 61),
    (38, 45, 53, 57, 62),
    (36, 43, 52, 55, 62),
    (34, 41, 50, 53, 60),
    (29, 41, 48, 57, 60),
    (31, 38, 50, 55, 58),
    (38, 45, 53, 57, 62),
    (33, 45, 52, 58, 64),
    (33, 45, 52, 57, 61),
    (34, 41, 50, 57, 65),
    (36, 43, 52, 55, 64),
    (38, 45, 53, 57, 62),
    (33, 40, 52, 57, 60),
    (34, 41, 50, 53, 62),
    (31, 38, 50, 55, 58),
    (36, 43, 48, 55, 64),
    (29, 36, 48, 57, 60),
    (31, 38, 50, 58, 62),
    (34, 41, 53, 57, 62),
    (38, 45, 53, 57, 64),
    (36, 43, 52, 55, 62),
    (34, 41, 50, 53, 60),
    (33, 40, 52, 57, 61),
    (38, 45, 53, 57, 62),
    (38, 45, 52, 57, 62),
]
melodies = [
    [69, 65, 64],
    [62, 60],
    [],
    [55, 60, 64],
    [67, 65, 62],
    [65],
    [64, 62],
    [61],
    [62, 65, 69],
    [67, 64],
    [65, 62, 60],
    [57],
    [58, 62, 67],
    [65, 64, 62],
    [64, 65, 64],
    [],
    [74, 72, 69],
    [67, 64],
    [65, 69, 67],
    [64],
    [62, 65, 69],
    [70, 67, 62],
    [64, 67],
    [69],
    [67, 65, 62],
    [65, 64],
    [62, 57, 53],
    [55, 60, 64],
    [65, 62],
    [61, 57],
    [62],
    [],
]

for i, (root, fifth, third, mid, top) in enumerate(chords):
    b = i * 3
    dynamic = 0.78 + 0.22 * np.sin(i * 0.42 + 0.4)
    bow(root, b, 3, 0.79, -0.34)
    bow(mid, b, 3, 0.32 * dynamic, 0.28)
    if 8 <= i < 28:
        bow(top, b, 3, 0.27, 0.1)
    if i in (0, 8, 16, 24, 30):
        toll(50 if i in (0, 8, 30) else 53, b, 0.14)
    pluck(root + 12, b, 0.67, -0.26)
    if i % 8 != 7:
        pluck(fifth + 12, b + 0.55, 0.37, -0.22)
        pluck(third + 12 if third < 50 else third, b + 1.43, 0.3, 0.02)
    if i in range(8, 26):
        pluck(mid, b + 2.51, 0.31, -0.36)
        if i % 2 == 0:
            bow(melodies[i][0] - 12, b + 0.1, 5.4, 0.33, -0.18)
    for j, m in enumerate(melodies[i]):
        off = [0.09, 1.09 if i % 2 else 1.56, 2.1][j]
        pluck(m, b + off, [0.98, 0.58, 0.51][j] * dynamic, 0.34)

# Wrap the late reflections into the opening for a continuous loop.
mono = out.mean(1)
for ch in (0, 1):
    t = seconds(4.9)
    ir = band(noise(t), 160, 5200) * np.exp(-t * 1.65) * np.clip((t - 0.025) * 16, 0, 1)
    ir *= 0.43 / np.sqrt(np.sum(ir * ir))
    for dt, amp in [(0.034, 0.11), (0.051, 0.095), (0.081, 0.07)]:
        ir[int((dt + ch * 0.004) * sr)] += amp
    wet = signal.oaconvolve(mono, ir)
    out[:, ch] += wet[:length]
    out[:len(wet) - length, ch] += wet[length:]
out = np.tanh(out * 1.35)
out *= 0.68 / np.max(np.abs(out))
print('render', out.shape, out.min(), out.max(), flush=True)

with sf.SoundFile('assets/audio/royal_chamber.ogg', mode='w', samplerate=sr, channels=2, subtype='VORBIS') as dest:
    for pos in range(0, len(out), 4096):
        dest.write(out[pos:pos + 4096])
print(len(out) / sr, 10 * np.log10(np.mean(out * out)))

# Short wooden contacts for menu navigation and landing a piece.

def wood(name, base, metal, duration):
    t = seconds(duration)
    y = band(noise(t), 360, 5600) * np.exp(-t * 148) * 0.8 + band(noise(t), 140, 720) * np.exp(-t * 58)
    for h, amp, decay in [(1.0, 0.8, 39), (1.63, 0.35, 56), (2.71, 0.24, 75), (4.7, 0.11, 112), (6.12, 0.12 * metal, 21)]:
        y += amp * np.sin(2 * np.pi * base * h * t) * np.exp(-t * decay)
    y *= np.clip(t * 1200, 0, 1) * np.clip((t[-1] - t) * 120, 0, 1)
    sf.write('assets/audio/' + name + '.wav', 0.75 * y / np.max(abs(y)), sr)

wood('ui/focus', 465, 0.4, 0.14)
wood('ui/confirm', 305, 0.88, 0.23)
wood('piece_settle', 198, 0.16, 0.28)
