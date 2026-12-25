# Terminal

The keyclick of a VT220's keyboard, synthesized from the terminal's own specification
rather than recorded — there is nothing mechanical to record. The LK201 is a membrane board
with metal springs, and the click you hear on a VT220 is the beeper inside the keyboard.

From the *VT220 Technical Manual* (EK-VT220-TM-001, Digital Equipment Corporation,
November 1984):

- §7.4.2, Audio Transducer Control Circuit: "The beeper is driven by a transistor whose
  base is connected to a 2 KHz square wave from a 556 timer IC. … The firmware generates a
  keyclick (on for 2 ms) or a bell tone (on for 125 ms)."
- §7.5.3.1, Audio: "The keyclick is a 2 ms beep and the bell is a 125 ms beep."
- §7.5.7.1: the left and right Shift keys "never generate a keyclick"; Ctrl "does not
  generate a click unless enabled by the system module".
- §7.4.2: the keyclick also sounds "when a metronome code is sent" — the keyboard's
  autorepeat.
- Eight volume levels, the default being the third loudest. Volume is set in the Sound menu.

What the files are:

- `click.wav` — the 2 kHz square gated for 2 ms, through a model of the beeper (a resonant
  band-pass, a DC-removing high-pass, a small speaker's low-pass). The ring after the gate
  closes is what makes it a click rather than a beep.
- `release.wav` — a faint membrane release, at −30 dBFS. Not in the manual; a key coming up
  on a membrane board is nearly silent, and this is nearly silent.
- `bell.wav` — the 125 ms bell. Referenced by nothing yet.
