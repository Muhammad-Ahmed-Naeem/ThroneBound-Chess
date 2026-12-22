"""Render short piece collisions from the local CC0 Kenney Impact Sounds pack.

Run from the project root using NumPy, SciPy and SoundFile.
"""
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

RATE = 44100
SOURCE = Path("kenney_impact_temp/Audio")
rng = np.random.default_rng(57)


def contact(index, pitch, delay):
    wood, rate = sf.read(SOURCE / f"impactWood_light_{index:03}.ogg")
    assert rate == RATE
    if wood.ndim > 1:
        wood = wood.mean(axis=1)
    t = np.arange(len(wood)) / RATE
    # The bases excite a lower, more damped response than the two crowns.
    y = 0.66 * wood * np.exp(-t * 22)
    for at, weight, scale in [(0, 1, pitch), (delay, 0.57, 0.59)]:
        u = np.maximum(0, t - at)
        force = np.minimum(u * 5800, 1)
        noise = signal.sosfilt(signal.butter(2, [620, 9300], fs=RATE,
                                            btype="bandpass", output="sos"),
                               rng.normal(size=len(t)))
        tap = noise * (0.68 * np.exp(-u * 650) + 0.14 * np.exp(-u * 100))
        for hz, level, decay in [(652, .45, 75), (991, .35, 84), (1678, .49, 115),
                                 (2352, .38, 125), (3580, .22, 185), (5983, .12, 260)]:
            freq = hz * scale * rng.uniform(0.97, 1.03)
            tap += level * np.sin(2 * np.pi * freq * u) * np.exp(-u * decay)
        y += force * tap * weight
    # Soft early reflections off the table and stone floor.
    dry = y.copy()
    for samples, amount in [(235, .092), (670, .061), (1231, .038)]:
        y[samples:] += dry[:-samples] * amount
    y = np.tanh(1.18 * y)
    y *= np.clip((t[-1] - t) * 120, 0, 1)
    return y * 0.9 / abs(y).max()


if __name__ == "__main__":
    for i, (pitch, delay) in enumerate([(1.0, .042), (.93, .055), (1.06, .034)]):
        sf.write(f"assets/audio/piece_contact_{i}.wav", contact(i, pitch, delay), RATE)
