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
