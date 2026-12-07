"""Build the in-game sound effects and the seamless wind loop."""

import wave
from pathlib import Path

import numpy as np


RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "assets" / "sound"
RNG = np.random.default_rng(42)


def noise(seconds, low, high):
    count = round(seconds * RATE)
    frequencies = np.fft.rfftfreq(count, 1 / RATE)
    spectrum = np.fft.rfft(RNG.standard_normal(count))
    high_pass = np.minimum(1, frequencies / low) ** 2
    low_pass = 1 / (1 + (frequencies / high) ** 4)
    sound = np.fft.irfft(spectrum * high_pass * low_pass, count)
    return sound / max(abs(sound))


def hit(seconds, low, high, decay, rings=()):
    t = np.arange(round(seconds * RATE)) / RATE
    sound = 0.9 * noise(seconds, low, high)
    for pitch, level, ring_decay in rings:
        sound += level * np.sin(2 * np.pi * pitch * t) * np.exp(-t / ring_decay)
    return sound * np.minimum(1, t / 0.002) * np.exp(-t / decay) * np.minimum(1, (seconds - t) / 0.025)


def mix(seconds, *parts):
    track = np.zeros(round(seconds * RATE))
    for when, gain, sound in parts:
        offset = round(when * RATE)
        track[offset:offset + len(sound)] += gain * sound
    return track


def save(name, sound, peak):
    path = OUT / (name + ".wav")
    data = np.round(sound * peak / max(abs(sound)) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(data.tobytes())


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    save("pickaxe", mix(0.24,
        (0.0, 1.0, hit(0.18, 430, 5100, 0.037, ((1730, 0.42, 0.022), (2310, 0.24, 0.039)))),
        (0.040, 0.24, hit(0.19, 110, 1250, 0.042))), 0.77)
    save("delivery", mix(0.25,
        (0.0, 1.0, hit(0.16, 110, 1350, 0.033, ((145, 0.48, 0.032), (265, 0.45, 0.020)))),
        (0.082, 0.34, hit(0.16, 220, 2100, 0.032, ((313, 0.34, 0.023),)))), 0.74)
    save("complete", mix(0.41,
        (0.0, 0.8, hit(0.17, 200, 1900, 0.028, ((165, 0.35, 0.035),))),
        (0.095, 0.55, hit(0.16, 220, 2000, 0.023, ((190, 0.40, 0.030),))),
        (0.205, 0.82, hit(0.20, 650, 5400, 0.031, ((1140, 0.30, 0.070), (1960, 0.22, 0.050))))), 0.71)
    t = np.arange(round(0.18 * RATE)) / RATE
    phase = 2 * np.pi * (620 * t + 510 * t**2)
    buzzer = (np.sin(phase) + 0.22 * np.sin(3 * phase)) * np.minimum(1, t / 0.025) * np.maximum(0, 1 - t / 0.18)
    save("alert", mix(0.44, (0.0, 0.85, buzzer), (0.23, 1.0, buzzer)), 0.60)
    wind = noise(10.0, 90, 950) + 0.23 * noise(10.0, 750, 2300)
    t = np.arange(wind.size) / RATE
    gusts = 0.72 + 0.17 * np.sin(2 * np.pi * t / 10) + 0.08 * np.sin(2 * np.pi * t / 2.5)
    save("wind", wind * gusts, 0.5)


if __name__ == "__main__":
    main()
