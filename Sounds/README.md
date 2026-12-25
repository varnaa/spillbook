---
tags: [writing, spillbook, sounds]
---
# Sounds

One folder per sound pack: fifteen keyboards and `Mouse`. The build copies this folder into the app.

## What a pack folder holds

| File | What it is |
| --- | --- |
| `config.json` | which recording plays for which key |
| `*.wav` | the recordings it names |
| `LICENSE` | the licence of those recordings |
| `README.md` | optional notes on where they came from |

## config.json

The app reads only `sounds`. Other fields describe the pack and are ignored.

```json
{
  "sounds": {
    "default":   { "down": ["1.wav", "2.wav"], "up": ["101.wav"] },
    "space":     { "down": ["201.wav"], "up": ["251.wav"] },
    "enter":     { "down": ["301.wav"], "up": ["351.wav"] },
    "backspace": { "down": ["401.wav"], "up": ["451.wav"] }
  }
}
```

- Each key has `down` and `up` lists of file names. One file is picked for each stroke.
- A keyboard key without an entry plays `default`. `del` is also accepted for Backspace.
- The `Mouse` pack uses `left` and `right` in place of the keyboard keys.

## Add a keyboard

1. Make a folder here. Its name is the name shown in the Sound menu.
2. Add the recordings, `config.json` and `LICENSE`.
3. Add a row to `THIRD-PARTY-NOTICES.md` in the top folder.
4. Run `scripts/test.sh`. It plays every pack, silently.

## Licences

Only recordings that may be shared inside an app are accepted. Each pack's author, source and licence are listed in `THIRD-PARTY-NOTICES.md`. The full CC0 text is in `LICENSE-cc0.txt`, and the MIT text for the kbsim recordings in `LICENSE-kbsim.txt`.
