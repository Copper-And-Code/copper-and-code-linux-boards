# Games: mpy-retro

`mpy-retro` is a libretro frontend in C for these boards: it loads one core (a `.so`), runs one game
full screen and gives the screen back to MicroPython when the game ends. An LVGL app chooses the
game ([the Games example](examples.md#games)); the emulation is C, on its own CPU.

## The C64

The C64 core of the STM32H743 and RP2350 projects, in this repository as a libretro core
([cores/c64](https://github.com/Copper-And-Code/copper-and-code-linux-boards/tree/main/cores/c64)): 6510, CIAs,
VIC-II, SID, the emulated 1541 and cartridges. `.prg`, `.d64` (loaded and run by itself) and `.crt`
files start from the Games list. On the STM32MP157C-DK2 it runs at 50.1 emulated and 49.9 shown
frames a second (the panel switched to 50 Hz), 5.4 ms to draw a frame; while a disk loads, three
frames run for each one shown, about 2.5 times real speed.

The whole keyboard is the C64's, by position (as VICE's positional map): Esc RUN/STOP, Tab CTRL,
left Ctrl C=, Home CLR/HOME, Insert £, Page Up ↑, the backquote ←, F2 F4 F6 F8 as the shifted
function keys. The joystick is in port 2: a gamepad, or the keypad's 8 4 6 2 and 0; the gamepad's
Select moves it to port 1. The Windows key, or Select and Start together, come back to the list.

The Commodore ROMs are the user's, in `/usr/local/mpy/retro/system/c64/` (see
[the core's notes](https://github.com/Copper-And-Code/copper-and-code-linux-boards/tree/main/cores/c64)). The
demo used to check it, [Nine](https://www.linusakesson.net/scene/nine/) by Linus Åkesson, comes
from its author's page.

## The frontend

| | |
|---|---|
| Screen | DRM/KMS: the screen `display_driver` would choose (a monitor before the panel), at the refresh nearest the game's, three buffers flipped on the vertical blank. A second thread scales the frame to the largest size with the core's aspect, and turns it with the panel (`MPY_DISPLAY_ROTATION`) |
| Sound | ALSA, the device of `MPY_AUDIO_SINK` (the headphone jack, or HDMI on a monitor). Writing the samples paces the game; without a sound card a clock does |
| Input | evdev keyboards and gamepads as player 1's RetroPad, also those plugged in during the game (gamepad drivers: `scripts/build_kmods.sh`). The REPL hub lends the keyboards while `/run/mpy-keyboard-lent` names the frontend's live process |
| Keyboard | A core that reads the keyboard (the C64) gets all of it: then it is no RetroPad and Esc is the core's. A key pressed and released between two polls still counts once |
| Leaving | Esc (unless the core has the keyboard), the Windows key, Select and Start together, the gamepad's home button, SIGTERM |
| Saves | The core's save RAM next to the game, as `GAME.srm` |
| ROMs | The cores' system folder: `/usr/local/mpy/retro/system` (`MPY_RETRO_SYSTEM`) |
| Options | `key = "value"` lines as in RetroArch: `GAME.opt` next to a game, then `/usr/local/mpy/retro/options.cfg` (`MPY_RETRO_OPTIONS`) |
| Keeping time | When the sound buffer runs low the next frame is emulated but not drawn (never two in a row); `--bench` runs without sound or pacing, to measure the headroom |

```sh
mpy-retro /usr/local/mpy/retro/cores/c64_libretro.so "/usr/local/mpy/fs/games/c64/My game.d64"
```

mpy-retro prints the frame rates when a game ends; the Games app keeps the last game's in
`/run/mpy-retro.log`.

Only with the screen free: from MicroPython, `mpy_retro.play(path)` does it all.

## Building

```sh
scripts/build_retro.sh      # the frontend and the cores, with the board's SDK
scripts/deploy.sh           # installs dist/retro/ when present
```

The C64 core is in `cores/c64`, MIT. The frontend and `tools/mpy-retro/libretro.h` are MIT. No
game, demo or ROM comes with the board or this repository.

## Other cores, built locally

Other libretro cores can be built and installed locally, without changing this repository. Put the
files in `scripts/retro/local/`, which git ignores:

| File | What it holds |
|---|---|
| `cores.txt` | One core per line: `NAME REPOSITORY COMMIT FOLDER PLATFORM` (the folder of its libretro Makefile, its `platform=`). `build_retro.sh` fetches each at its commit into `work/retro/NAME` and builds it |
| `NAME-*.patch` | Changes to that core, applied once (`git apply`) |
| `retro-options.cfg` | Its options, appended to the board's `options.cfg` by `deploy.sh` |
| `systems.txt` | Installed as `/usr/local/mpy/retro/systems.txt`. The games' extensions and the core of each (`ext EXT CORE`), romsets that are a BIOS (`bios NAME`), and how the Games app shows them: `system EXT NAME` and `folder DIR NAME` for the tabs, `help NAME\|TEXT` and `short NAME\|TEXT` for the keys |

The licenses of such cores are their own; respect them, and use only games you own.

## Next

- More cores, each measured the same way before it is listed: NES, Game Boy, Mega Drive, PC Engine,
  Game Boy Advance, PlayStation.
- A real C64 joystick or a gamepad on the Arduino connector, read by the Cortex-M4.
