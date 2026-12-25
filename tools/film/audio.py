"""Mixes the app's own recordings at the logged times, with the volume and rate the app chose."""
import functools
import re
import subprocess
from pathlib import Path
from typing import NamedTuple

import numpy as np

SOUNDS = Path(__file__).resolve().parents[2] / "Sounds"
RATE = 48000
RAW_STEREO = ["-f", "f32le", "-ac", "2", "-ar", str(RATE)]
# A sound is placed this many samples late, so its attack lands on the frame its letter appears.
LETTER_DELAY = 48
# The next key press turns down what is still ringing, as the app does.
DAMPED_LEVEL = 0.35
DAMPING_TIME = int(0.035 * RATE)
FADE_OUT = int(0.05 * RATE)
PEAK_DB = -1.5


class Strike(NamedTuple):
    """One key sound in the film: its first sample, its samples, and its level over time."""
    start: int
    samples: np.ndarray
    level: np.ndarray


@functools.cache
def read_audio(path):
    command = ["ffmpeg", "-v", "error", "-i", path, *RAW_STEREO, "-"]
    return np.frombuffer(subprocess.run(command, capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)


def smoothed(level):
    return np.convolve(level, np.ones(24) / 24, "same")


def attack(samples):
    """The sample where the main hit is: the steepest rise of the smoothed level."""
    silence, step = 240, 120
    level = smoothed(np.pad(np.abs(samples).max(axis=1), (silence, 0)))
    steepest = int(np.argmax(level[step:] - level[:-step])) + step // 2
    return max(0, steepest - silence)


def resampled(samples, rate):
    """The recording played faster or slower, with values between two samples taken from both."""
    positions = np.arange(0, len(samples) - 1, rate)
    before = positions.astype(int)
    between = (positions - before)[:, None]
    return samples[before] * (1 - between) + samples[before + 1] * between


def strike(sound):
    recording = read_audio(SOUNDS / sound["folder"] / sound["file"])
    samples = resampled(recording, sound["rate"]) * sound["volume"]
    start = int(round(sound["t"] * RATE)) - int(attack(recording) / sound["rate"]) + LETTER_DELAY
    return Strike(max(0, start), samples, np.ones(len(samples)))


def damp(earlier, start):
    """Turns an earlier sound down from the sample where the next key is pressed."""
    offset = start - earlier.start
    if 0 < offset < len(earlier.level):
        ramp = min(DAMPING_TIME, len(earlier.level) - offset)
        earlier.level[offset:offset + ramp] *= np.linspace(1, DAMPED_LEVEL, ramp)
        earlier.level[offset + ramp:] *= DAMPED_LEVEL


def mix(log, seconds):
    strikes, ringing = [], []
    for sound in sorted(log, key=lambda sound: sound["t"]):
        new = strike(sound)
        if sound["phase"] == "down":
            for earlier in ringing:
                damp(earlier, new.start)
        ringing = [earlier for earlier in ringing if new.start - earlier.start < len(earlier.level)] + [new]
        strikes.append(new)

    length = int(round(seconds * RATE))
    track = np.zeros((length + RATE, 2))
    for start, samples, level in strikes:
        count = min(len(samples), len(track) - start)
        track[start:start + count] += (samples * level[:, None])[:count]
    track = track[:length]
    track[-FADE_OUT:] *= np.linspace(1, 0, FADE_OUT)[:, None]
    # One fixed gain for the whole film. A limiter would flatten the app's softer fast typing.
    return track * 10 ** (PEAK_DB / 20) / np.abs(track).max()


def loudness_and_peak(samples):
    """What ffmpeg's EBU R128 meter reports, in LUFS and dBFS."""
    command = ["ffmpeg", "-hide_banner", *RAW_STEREO, "-i", "-", "-af", "ebur128=peak=true", "-f", "null", "-"]
    report = subprocess.run(command, input=samples.astype(np.float32).tobytes(), capture_output=True, check=True)
    summary = report.stderr.decode().rpartition("Summary")[2]
    return tuple(float(re.search(label + r":\s*(-?[\d.]+)", summary)[1]) for label in ("I", "Peak"))
