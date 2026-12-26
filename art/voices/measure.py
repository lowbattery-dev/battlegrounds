"""Measures how voices sound, since whoever makes them here cannot listen: pitch, how much it moves, pace, brightness, faults.

python -I art/voices/measure.py <folder of wav files> [ids...]
"""
import os, sys, wave
import numpy as np

folder, wanted = sys.argv[1], sys.argv[2:]


def pitch_of(x, rate):
    """The pitch every 10 ms where there is a voice, by matching the sound with itself a moment later."""
    size, step = int(rate * 0.045), int(rate * 0.010)
    found = []
    level = np.sqrt(np.convolve(x * x, np.ones(size) / size, "same"))
    for at in range(0, len(x) - size, step):
        if level[at + size // 2] < 0.18 * level.max():
            continue
        w = x[at:at + size] * np.hanning(size)
        spectrum = np.fft.rfft(w, 4 * size)
        match = np.fft.irfft(spectrum * spectrum.conj())[:size]
        low, high = int(rate / 420), int(rate / 60)
        if match[0] <= 0:
            continue
        best = low + int(np.argmax(match[low:high]))
        if match[best] / match[0] > 0.45:
            found.append(rate / best)
    return np.array(found)


print("%-26s %6s %6s %7s %7s %7s %6s  %s" % ("file", "sec", "Hz", "moves", "bright", "loud", "peak", "faults"))
for name in sorted(os.listdir(folder)):
    if not name.endswith(".wav") or (wanted and name[:-4] not in wanted):
        continue
    with wave.open(os.path.join(folder, name)) as f:
        rate = f.getframerate()
        x = np.frombuffer(f.readframes(f.getnframes()), "<i2").astype(float) / 32768
        if f.getnchannels() == 2:
            x = x.reshape(-1, 2).mean(1)
    pitch = pitch_of(x, rate)
    spectrum = np.abs(np.fft.rfft(x)) ** 2
    hertz = np.fft.rfftfreq(len(x), 1 / rate)
    bright = (spectrum * hertz).sum() / spectrum.sum()
    blocks = np.sqrt((x[:len(x) // 240 * 240].reshape(-1, 240) ** 2).mean(1))
    active = blocks[blocks > 0.1 * blocks.max()]
    faults = []
    if (np.abs(x) > 0.995).sum() > 3:
        faults.append("clips")
    quiet = blocks < 0.02 * blocks.max()
    longest = max((len(run) for run in "".join("q" if q else "x" for q in quiet).split("x")), default=0) * 240 / rate
    if longest > 0.75:
        faults.append("%.1f s of silence" % longest)
    spread = 12 * np.log2(np.percentile(pitch, 90) / np.percentile(pitch, 10)) if len(pitch) > 5 else 0
    print("%-26s %6.2f %6.0f %6.1fst %7.0f %6.1fdB %6.2f  %s" % (name[:-4], len(x) / rate, np.median(pitch) if len(pitch) else 0, spread, bright,
          20 * np.log10(np.sqrt((active ** 2).mean())), np.abs(x).max(), ", ".join(faults)))
