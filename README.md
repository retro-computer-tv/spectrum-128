# The ZX Spectrum 128: programs from the film

The little programs from Retro Computer TV's film [The ZX Spectrum 128: How Did They Do It?](https://www.youtube.com/watch?v=0Z1Rxy2L9E0), ready to load into a Spectrum 128 or an emulator.

| Program | What it shows | In the film |
|---|---|---|
| paging, banks | The 128's eight banks of 16K, seen one at a time through one 16K window at the top of memory. Each bank gets its own picture, then they're called back one by one: BANK 0 to BANK 7, each where it was left. | Where does a 128 keep RoboCop's next level? |
| paging, screens | The 128's two screens. Red border: one picture redrawn on the screen you're looking at, torn as it's drawn. Green border: drawn on the hidden screen and switched in with one bit at the start of a frame, never torn. | The same chapter |
| ball, beeper | A ball crossing the screen while a seven-note tune plays on the beeper. The processor makes every cycle of each note itself, so the ball stops dead on every note. | Why does a tune stop the ball dead? |
| ball, AY | The same tune on the 128's AY sound chip, with a bass and a second voice. The processor only tells the chip when a note changes, so the ball never stops. | The same chapter |
| port test | Four lines of BASIC to type in: a row of stars, then one OUT to a port that only looks like a different one. | How did the 128 stay a 48K? |

## Run them

Nothing to build: everything ready to run is in the [run](run) folder. They need a Spectrum 128 (or an emulator set to one); each was run in an emulator set to a British 128 before it went up.

| Program | Tape file | Tape sound |
|---|---|---|
| paging, banks | [paging-banks.tap](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/paging-banks.tap) | [paging-banks.wav](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/paging-banks.wav) |
| paging, screens | [paging-screens.tap](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/paging-screens.tap) | [paging-screens.wav](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/paging-screens.wav) |
| ball, beeper | [ball-beep.tap](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/ball-beep.tap) | [ball-beep.wav](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/ball-beep.wav) |
| ball, AY | [ball-ay.tap](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/ball-ay.tap) | [ball-ay.wav](https://github.com/retro-computer-tv/spectrum-128/raw/main/run/ball-ay.wav) |

**In an emulator.** Set [Fuse](https://fuse-emulator.sourceforge.net/) or any Spectrum emulator to a Spectrum 128 and open the `.tap` file. It loads from the 128's Tape Loader and starts by itself. Fuse comes with the 128's ROMs.

**On a real Spectrum 128, from the sound file.** Connect a phone or PC's headphone socket to the 128's EAR socket, choose Tape Loader from the menu and play the `.wav` at high volume, as you would a cassette. A tape or SD interface (a TZXDuino, a divMMC and so on) takes the `.tap` file instead.

None of them returns to BASIC: reset the machine to stop one.

**The port test, typed in.** Choose 128 BASIC from the menu, type these four lines and `RUN` them. It clears whatever program you had, so save anything first.

```
10 FOR n=0 TO 31
20 PRINT AT 10,n;"*"
30 PAUSE 4: NEXT n
40 OUT 4660,1
```

A row of stars crosses the screen, then `OUT 4660,1` sends one byte to port 4660, which is 1234 in hex. That isn't the 128's paging port, 7FFD in hex, but the 128 only checks two bits of a port's number, and 1234 has them the same. So the byte reaches the paging port anyway: the screen breaks up, and the machine comes back on the 1982 Spectrum's start-up screen, the program gone.

## Building

Only needed to change a program. The sources are in [paging](paging) and [ball](ball), for [sjasmplus](https://github.com/z00m128/sjasmplus/releases) 1.24.0 or later (download the ready-made release for your system). With it on your PATH, or named by the `SJASMPLUS` environment variable:

```
python build.py
```

writes each program's tape into `run/`. The tape sounds are made from the tapes by `tape2wav`, from [fuse-utils](https://fuse-emulator.sourceforge.net/fuse-utils.php).

## Licence

MIT: see [LICENSE](LICENSE). The programs are ours; the 128's ROMs are not included, and an emulator brings its own.
