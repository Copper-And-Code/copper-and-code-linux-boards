# Security

## Reporting a vulnerability

Report it in private, by email to **copper.e.code@gmail.com**, not in a public issue. Say what
is affected, the board, the commit, and how to reproduce it. This is a personal
project kept by one person, and there is no bounty.

## What is in scope

- What this repository installs on a board, as root: the MicroPython binary and its C modules, the
  REPL hub (`mpy-repl-hub`), the services and configuration files of `linux/`, the kernel modules
  and the Cortex-M4 firmware, and `install.sh` and `uninstall.sh` themselves.
- The examples, and in particular those that talk on the network: the
  [FTP server](examples/ftp-server), the [web panel](examples/machine/web-panel) and its PIN, the
  radio and the weather apps.

## What is known, by design

- The TCP REPL has no password: it listens only on the USB network between the board and the PC.
  Anyone who can reach that network can run code on the board as root.

## What is not

- The IDE: report it to
  [copper-and-code-studio](https://github.com/Copper-And-Code/copper-and-code-studio), at the same
  address.
- The board's operating system (OpenSTLinux, its kernel and packages), MicroPython, LVGL,
  omnipython-lvgl, GStreamer and the other projects this one uses: report to them.
- The code a user writes and runs on the board.

## Supported versions

Only `main`: there are no release archives yet. A fix goes into `main`.
