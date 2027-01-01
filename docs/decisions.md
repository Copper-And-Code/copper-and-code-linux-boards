# Decisions

Each entry: the date, what was decided, why. Old entries stay as they are.

## 2026-12-08: CI builds for x86-64, not for the boards

The boards' binary needs ST's OpenSTLinux Developer Package SDK. Whether a CI job can download it
without an account or a licence accepted in a browser was not checked: ST's pages did not answer on
that day. The CI therefore builds the same MicroPython variant, C modules and pins with the runner's
own compiler (`HOST=1 scripts/build_mp135.sh lvgl`), starts it and runs `tests/host/`. It catches a
module or a pin that no longer builds; it does not catch an ARM-only fault.

## 2026-12-08: host builds go to `dist/host/`

`scripts/deploy.sh` installs the newest `mpy-repl-hub-*` and `mpy-screenshot-*` of `dist/`: an x86-64
build there would be sent to a board. `HOST=1` writes into `dist/host/` instead.

## 2026-12-08: no SPDX headers in `cores/c64/core/`

`cores/c64/README.md` says those files are the emulator unchanged from its source; the folder's
`LICENSE` (MIT) covers them. A header in each file would make them differ from the source for no
gain.

## 2026-12-08: `linux/uninstall.sh` keeps the old name

It recognises `/etc/bluetooth/main.conf` as ours by the project's name in it. Boards installed
before the repository was renamed carry `lvgl-mpy-linux` there, so the script looks for both names.

## 2026-12-31: the binding is PyDevices' release 9.6.4, not our fork

PyDevices released [omnipython-lvgl v9.6.4](https://github.com/PyDevices/omnipython-lvgl/releases/tag/v9.6.4)
on 2026-12-28 with our two fixes: a constructor that gets NULL from LVGL raises `RuntimeError`
([#58](https://github.com/PyDevices/omnipython-lvgl/pull/58)), and `#undef LV_MEM_SIZE` in `lvmp_tlsf.c`
([#60](https://github.com/PyDevices/omnipython-lvgl/pull/60)). The MCU boards moved to it on 2026-12-29
([their decision](https://github.com/Copper-And-Code/copper-and-code-mcu-boards/blob/main/docs/decisions.md)).
`scripts/build_mp135.sh` names the same commit, `4e54885`, instead of our fork's `2e14f26`. What it
changes here:

- LVGL is the same commit as before (`d8a4e1d`), and #58 was already in our fork;
- #60 changes nothing: `lvmp_tlsf.c` is empty unless a build sets `LVMP_POOL_TLSF` to 1, and the
  unix variant does not;
- the guard that 9.6.4 adds to `lv.init()` for the soft reset
  ([#59](https://github.com/PyDevices/omnipython-lvgl/pull/59)) has nothing to do: a soft reset here is an
  `execve`, and the new process has none of LVGL's old state.

Merged before the tests on the boards, which come later: on this date it was built with the SDK and
for a PC, and the PC build passed the smoke test, `tests/host/` and `tests/hil/test_ctrlc.py` with a
stand-in for the screen. If a board shows a fault, the pin goes back to `2e14f26`.

Copper and Code Studio's simulator still builds `2e14f26` on this date.

2026-12-31, later the same day: Studio moved to `4e54885` too
([#38](https://github.com/Copper-And-Code/copper-and-code-studio/pull/38)).
