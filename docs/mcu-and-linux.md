# MCU boards and Linux boards

Copper and Code runs the same MicroPython and LVGL on two kinds of boards:

- **MCU boards**, in [copper-and-code-mcu-boards](https://github.com/Copper-And-Code/copper-and-code-mcu-boards):
  RP2350, ESP32-S3, ESP32-P4 and STM32H743 boards with a touch panel, and an STM32F769 one, the
  STM32F769I-DISCO, in development, in no release yet;
- **Linux boards**, in this repository: the STM32MP135F-DK and the STM32MP157C-DK2, two
  STM32MP1 boards running OpenSTLinux.

This page says what they share, where they differ, and what each kind is good at. The facts come
from the two repositories' READMEs and the pages linked below; the states of the boards are in
their READMEs, with the logs.

## What they share

- **MicroPython v1.29.0 and LVGL 9.6.** Built on
  [omnipython-lvgl](https://github.com/PyDevices/omnipython-lvgl), at the same commit on both, the
  release v9.6.4 (the MCU boards' images up to v0.1.19 have our fork of 9.6.3, with the same LVGL).
- **The same `display_driver`.** `import display_driver` is all an application needs; the names
  (`WIDTH`, `HEIGHT`, `start()`, `stop()`, `running()`, ...) and what a Ctrl-C does are the same
  ([the contract](display-driver.md)). An app written for an MCU board runs unchanged on a Linux
  board.
- **The workflow of a MicroPython board.** A REPL on USB serial with raw mode, Ctrl-C and soft
  reset, so `mpremote` (`cp`, `run`, `mount`) and Copper and Code Studio work the same way.
- **Copper and Code Studio.** Each board has a profile; the Studio designs the screens, runs them in
  its simulator and uploads them to either kind of board.
- **A shell and a home on the screen.** A terminal with `vi` and `edit`, and a touch menu of apps
  (on the Linux boards and on three of the MCU boards).
- **`machine`.** `Pin`, `I2C`, `ADC`, `PWM`, `SPI`, `UART` and `Timer` with the names of the MCU
  ports, so hardware code can move between boards.

## Where they differ

| | MCU boards | Linux boards |
|---|---|---|
| MicroPython port | The board's own port (`rp2`, `esp32`, `stm32`), with out-of-tree board definitions and C modules | The `unix` port, as an out-of-tree variant with C modules (`mpyrepl`, `linuxfb`, `linuxproc`, `linuxmachine`) |
| What runs below | MicroPython alone, on bare metal (FreeRTOS on the ESP32) | Linux (OpenSTLinux): MicroPython is one process among the system's |
| Display | Drivers of ours for each panel: RGB scan-out with PIO and DMA, LTDC and DMA2D, MIPI-DSI | DRM: the kernel's driver for the panel, or a monitor on HDMI; the resolution comes from DRM |
| Touch | GT911 or FT6206 drivers, frozen in the image | evdev: the first touchscreen or mouse the kernel offers |
| Install | A firmware image flashed on the board (DFU, UART, `st-flash`, esptool); releases with ready images | A binary and services installed over SSH (`scripts/deploy.sh`) on the board's Linux; `mpy-uninstall` brings the system back |
| An app | Copied to the board's filesystem; new drivers or C code need a new image | Copied the same way; C programs and libraries of the system are already there |
| REPL | The port's USB serial | USB serial (CDC-ACM) and TCP over the USB network, through `mpy-repl-hub` |
| Soft reset | The port's own | A restart in place with `execve` |
| `machine` | The microcontroller's peripherals, with its timing | On the STM32MP157C-DK2, served by our firmware on the Cortex-M4 over RPMsg (about 0.3 ms a request); without an MCU, Linux's drivers (`i2c-dev`, `spidev`, tty, PWM, IIO, GPIO), with Linux's timing |
| Network, audio, storage | What the board's chips and our drivers give: Wi-Fi on the ESP32 boards, Ethernet on the JC1060P470, a DAC or the ES8311 for sound, SD cards | What Linux gives: `wpa_supplicant` and `systemd-networkd`, GStreamer, any USB device with a kernel driver |
| Other programs | None: everything is MicroPython or frozen C | Every Linux program, started and followed from Python (`linuxproc`): `gst-play-1.0`, `curl`, a shell on a pseudo-terminal |
| Start-up | The port's boot, straight into MicroPython | About 33 s on the stock OpenSTLinux image |
| Screen timing | Frame rates measured on each board (42 to 61 fps, in the README of the MCU boards) | No vsync: fast full-screen animations can tear |

## Advantages of the MCU boards

- **Real-time and direct hardware.** `machine` talks to the microcontroller's peripherals, with no
  operating system between the code and the pins.
- **A quick start.** The board boots straight into MicroPython.
- **Simple hardware.** One chip runs everything; there is no operating system to keep up to date.
- **One file to install.** A release image is flashed and the board is ready.
- **A steady screen.** Our panel drivers are written for each board, and their frame rates are
  measured with soaks of 15 minutes or more.

## Advantages of the Linux boards

- **The whole operating system behind the GUI.** A button plays a song with GStreamer, joins a
  Wi-Fi network the standard way, runs a program or powers the board off: no glue in C++ or
  D-Bus.
- **No image to rebuild for an app.** What an app needs from the system is already installed; new
  features come from Linux packages, not from new firmware.
- **The hardware Linux drives.** More memory and storage, any panel or HDMI monitor the kernel
  drives through DRM, any USB device with a kernel driver.
- **A REPL on the network too.** `mpremote` reaches the board over TCP on the USB network, as
  well as over USB serial.
- **Linux and a microcontroller on one board.** On the STM32MP157C-DK2, Python and the GUI run on
  Linux and the real-time work on the Cortex-M4: `machine` answers with microcontroller timing
  while Linux keeps the screen, the network and the programs.
- **Games through libretro.** The [games](retro.md) example runs libretro cores full screen.

## Which one to choose

- A device that must start at once or work with a microcontroller's timing: an **MCU board**.
- A device that needs the network, audio, files or programs of a real operating system: a **Linux
  board**; with an MCU beside it, such as the STM32MP157C-DK2, when it also needs real-time
  hardware.

Since `display_driver` and `machine` are the same, an app can start on one kind of board and move
to the other.
