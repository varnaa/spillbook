# Mouse

The click of a Razer Orochi V2, recorded by Sadiquecat and dedicated to the public domain
under CC0 — the only mouse pack in [Thock's registry](https://github.com/kamillobinski/thock-soundpacks)
whose license permits embedding it here. The other two cannot ship: the Pixabay upload's
license forbids distributing its content standalone, which is exactly what a folder of
`.wav` files inside an app bundle is, and Kamil's own Mamba Elite is licensed for use
within Thock alone.

**There is no DEC mouse to synthesize.** The VT220 had no pointer, and the `Terminal`
pack's trick — building the sound from the hardware's own specification — has nothing to
work from. The nearest real DEC pointer is the VAXstation's VSXXX-AA puck, an ordinary
three-button microswitch mouse, so a recorded microswitch is the right family of sound;
what it needed was to be band-limited into the same era as the keyclick beside it.

What was done to the recordings:

- Summed to mono, at the keyclick's 48 kHz through a windowed sinc.
- A 150 Hz one-pole high-pass, then a 4.5 kHz two-pole low-pass. The source sits at a
  spectral centroid near 8 kHz against `click.wav`'s 2.7 kHz, which reads as a different
  machine; this lands around 5 kHz, of the same era without making a microswitch a beeper.
- Leading silence trimmed — about 5 ms, which is latency you would hear — and the ~60 ms
  of digital silence after the tail cut, with short fades so neither cut is itself a click.
- The press normalized to -6 dBFS and the release to -10. The recordings have it the other
  way round, the release peaking about 5 dB above the press; for a UI sound the press is
  the event.

Source: <https://freesound.org/people/Sadiquecat/sounds/786974/>
