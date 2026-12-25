"""Checks the finished films: every key is heard when its letter appears, and fast typing is softer.

Run from build/film, after render.py.
"""
import json
import subprocess
from pathlib import Path

import numpy as np

from audio import RATE, loudness_and_peak, read_audio, smoothed

MEDIA = Path(__file__).resolve().parents[2] / "media"
FRAME_MS = 16.7
SLOW_TYPING = (0.5, 3)
MOST_DIFFERENCE_DB = 2.5


def stream_details(film):
    command = ["ffprobe", "-v", "error", "-show_entries",
               "stream=codec_name,pix_fmt,width,height,r_frame_rate,duration", "-of", "json", film]
    return json.loads(subprocess.run(command, capture_output=True, check=True).stdout)["streams"]


def delays(presses, level):
    """How many milliseconds after each logged key press the film gets loud."""
    before, after, step = 1920, 2400, 120
    found = []
    smooth = smoothed(level)
    for press in presses:
        expected = int(press["t"] * RATE)
        first = max(0, expected - before)
        nearby = smooth[first:expected + after]
        rise = nearby[step:] - nearby[:-step]
        heard = first + int(np.argmax(rise)) + step // 2
        found.append((heard - expected) / RATE * 1000)
    return np.array(found)


def decibels(ratio):
    return 20 * np.log10(ratio)


def between(presses, span):
    return [press for press in presses if span[0] <= press["t"] < span[1]]


def check_softer_when_fast(presses, level, cut):
    """The film must soften as much as the app does. `cut` is when the fast sentence ends."""
    fast_typing = (cut - 3.5, cut - 1)

    def heard(span):
        starts = [int(press["t"] * RATE) for press in between(presses, span)]
        return decibels(np.median([level[start - 240:start + 1500].max() for start in starts]))

    def chosen(span):
        return np.mean([press["volume"] for press in between(presses, span)])

    in_app = decibels(chosen(fast_typing) / chosen(SLOW_TYPING))
    in_film = heard(fast_typing) - heard(SLOW_TYPING)
    print(" fast typing against slow, dB: app", round(in_app, 1), "film", round(in_film, 1))
    if abs(in_film - in_app) >= MOST_DIFFERENCE_DB:
        raise SystemExit("the film does not soften the way the app does")


def verify(name):
    film = MEDIA / f"{name}.mp4"
    samples = read_audio(film)
    print(name, stream_details(film), "LUFS,peak", loudness_and_peak(samples))
    log = json.loads(Path(name, "log.json").read_text())
    presses = [sound for sound in log["sounds"] if sound["phase"] == "down"]
    level = np.abs(samples).max(axis=1)

    late = delays(presses, level)
    worst = [(round(presses[index]["t"], 2), presses[index]["folder"], presses[index]["key"],
              round(float(late[index]), 1)) for index in np.argsort(-abs(late))[:8]]
    print(" keys", len(presses), "median offset ms", round(float(np.median(late)), 1),
          "within 16.7ms", int((np.abs(late) <= FRAME_MS).sum()), "worst", worst)
    picture_times = {round(state["t"], 4) for state in log["states"]}
    print(" key times with a picture state at the same time",
          sum(round(press["t"], 4) in picture_times for press in presses))
    if name == "demo":
        cut = json.loads(Path("demo.film.json").read_text())["marks"]["cut"]
        check_softer_when_fast(presses, level, cut)


if __name__ == "__main__":
    for film_name in ("demo", "demo-square", "walkthrough"):
        verify(film_name)
