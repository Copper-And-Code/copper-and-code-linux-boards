# Contributing to copper-and-code-linux-boards

Thank you for your interest. This is a personal project, kept by one person: answers may take some
days, and not every proposal will be taken.

## Reporting a bug

Open an issue with the **Bug** template. Say:

- the board, and the image it runs (the OpenSTLinux release, or another distribution);
- what `import os; os.uname()` prints on the board's REPL;
- what you did, what you expected and what happened, with the text of any error and, for the
  REPL or the display, the output of `journalctl -u mpy-repl -b` on the board;
- if the bug needs an app, the smallest `main.py` or `project.json` that shows it.

A board this repository does not support yet goes in the **Board** template. A problem of the
IDE belongs to [copper-and-code-studio](https://github.com/Copper-And-Code/copper-and-code-studio),
one of a microcontroller board to
[copper-and-code-mcu-boards](https://github.com/Copper-And-Code/copper-and-code-mcu-boards).

A security problem is not reported in an issue: see [SECURITY.md](SECURITY.md).

## Building and testing

[The STM32MP135F-DK](docs/stm32mp135f-dk.md) explains the build with ST's SDK (`scripts/build_mp135.sh`),
and [its installation](docs/stm32mp135f-dk-install.md) the installation on a board. Without a board
or the SDK, the smoke test that the CI runs:

```bash
HOST=1 scripts/build_mp135.sh lvgl
dist/host/micropython-host-lvgl-<revision> -c "import lvgl, linuxfb, mpy_board"
python3 tests/host/test_touch_evdev.py
```

On a board, the tests of `tests/hil/`. A change in behaviour
comes with a test, and a change that touches a board says which tests ran on which board.

## Pull requests

- One change per pull request, with a description of what it changes and why.
- Code, comments, commit messages and documents in English.
- What you write in a document is what you checked: a claim that was not verified stays out, or
  says that it was not verified. A measurement says on which board and commit it was taken.
- The repository is MIT ([LICENSE](LICENSE)), except the font of `examples/shell-linux` (SIL Open
  Font License) and the kernel patch in `scripts/kmods/` (GPL-2.0): a contribution is accepted
  under the licence of the file it changes.

## Contributions written with an AI assistant

They are welcome: most commits of this repository were written with an AI assistant under the
author's direction, and say so in a `Co-Authored-By` line. Say so in the pull request, with the
tool you used, and read and test what you submit as if you had written it yourself: you answer
for it.

## Code of conduct

This project follows the [Contributor Covenant](CODE_OF_CONDUCT.md).
