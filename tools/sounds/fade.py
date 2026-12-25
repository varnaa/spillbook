"""Gives every recording in Sounds/ a clean fade to silence.

Many source clips are cut while the key is still ringing, which is heard as a hard edge.
Run once on new recordings; running it again changes nothing. With --check it only counts
the ones that are cut off, and fails if there are any.
"""
import sys
import wave
from pathlib import Path

import numpy as np

SOUNDS = Path(__file__).resolve().parents[2] / "Sounds"
SILENT_ENDING = 10 ** (-60 / 20)  # 60 dB below the loudest point
ENDING_SAMPLES = 88  # 2 ms at 44.1 kHz
# Seconds.
FADE = 0.07
SHORTEST_FADE = 0.004
KEPT_AFTER_HIT = 0.006
SILENCE_AT_END = 0.002


def loudest(samples):
    return np.abs(samples.astype(int)).max()


def is_cut_off(samples):
    ending = samples[-min(ENDING_SAMPLES, len(samples) // 4):]
    return loudest(ending) / max(1, loudest(samples)) > SILENT_ENDING


def faded(samples, rate):
    """A curved fade over the ringing part, never touching the hit itself."""
    hit = int(np.abs(samples.astype(int)).max(axis=1).argmax())
    start = max(hit + int(KEPT_AFTER_HIT * rate), len(samples) - int(FADE * rate))
    start = max(hit + 1, min(start, len(samples) - int(SHORTEST_FADE * rate)))
    length = len(samples) - start
    silence = min(length, int(SILENCE_AT_END * rate) + 1)
    curve = np.concatenate([np.cos(np.linspace(0, np.pi / 2, length - silence)) ** 2, np.zeros(silence)])
    result = samples.astype(float)
    result[start:] *= curve[:, None]
    return np.round(result).astype(np.int16)


def read_wave(path):
    with wave.open(str(path)) as file:
        settings, data = file.getparams(), file.readframes(file.getnframes())
    if settings.sampwidth != 2:
        raise SystemExit(f"{path} is not a 16-bit recording")
    return settings, np.frombuffer(data, np.int16).reshape(-1, settings.nchannels)


def write_wave(path, settings, samples):
    with wave.open(str(path), "wb") as file:
        file.setparams(settings)
        file.writeframes(samples.tobytes())


def fade_file(path, settings, samples):
    result = faded(samples, settings.framerate)
    if loudest(result) != loudest(samples) or is_cut_off(result):
        raise SystemExit(f"{path} cannot be faded without changing the hit")
    write_wave(path, settings, result)


def main():
    check_only = "--check" in sys.argv
    count = 0
    for path in sorted(SOUNDS.glob("*/*.wav")):
        settings, samples = read_wave(path)
        if is_cut_off(samples):
            count += 1
            if not check_only:
                fade_file(path, settings, samples)
    print("Cut off:" if check_only else "Faded:", count)
    return 1 if check_only and count else 0


if __name__ == "__main__":
    sys.exit(main())
