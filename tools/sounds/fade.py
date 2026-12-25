"""Gives every recording in Sounds/ a clean fade to silence. Run once on new recordings; running it again changes nothing.

Many source clips are cut while the key is still ringing, which is heard as a hard edge."""
import sys, wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
QUIET = 10 ** (-60 / 20)


def end_level(x):
    """Peak of the last 2 ms against the peak of the clip."""
    tail = min(88, len(x) // 4)
    return np.abs(x[-tail:]).max() / max(1, np.abs(x).max())


def fade(x, rate):
    """A curved fade over the ringing part, never touching the hit itself."""
    peak = int(np.abs(x).max(axis=1).argmax())
    start = max(peak + int(.006 * rate), len(x) - int(.07 * rate))
    start = max(peak + 1, min(start, len(x) - int(.004 * rate)))
    ring = len(x) - start
    hush = min(ring, int(.002 * rate) + 1)
    curve = np.concatenate([np.cos(np.linspace(0, np.pi / 2, ring - hush)) ** 2, np.zeros(hush)])
    y = x.astype(float)
    y[start:] *= curve[:, None]
    return np.round(y).astype(np.int16)


def main(check):
    bad = []
    for path in sorted((ROOT / "Sounds").glob("*/*.wav")):
        with wave.open(str(path)) as w:
            params, raw = w.getparams(), w.readframes(w.getnframes())
        assert params.sampwidth == 2, path
        x = np.frombuffer(raw, np.int16).reshape(-1, params.nchannels)
        if end_level(x) <= QUIET:
            continue
        bad.append(path)
        if not check:
            y = fade(x, params.framerate)
            assert np.abs(y).max() == np.abs(x).max() and end_level(y) <= QUIET, path
            with wave.open(str(path), "wb") as w:
                w.setparams(params)
                w.writeframes(y.tobytes())
    print(("Cut off: " if check else "Faded: ") + str(len(bad)))
    return 1 if check and bad else 0


sys.exit(main("--check" in sys.argv))
