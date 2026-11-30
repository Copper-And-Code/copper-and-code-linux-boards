# SPDX-License-Identifier: MIT
# Games through libretro cores. mpy-retro, a frontend in C, runs one full screen with its own sound
# and input while MicroPython waits; the app's screen comes back when the game ends (Esc, the
# Windows key, or Select and Start together on a gamepad).
#
#   import mpy_retro
#   mpy_retro.games()                    # [(name, path), ...] in /usr/local/mpy/fs/games
#   mpy_retro.play(path)                 # (exit status, the frontend's last messages)
#
# The core comes from the game's extension (SYSTEMS, and LOCAL_SYSTEMS for cores built locally);
# MPY_GAMES names another games folder. The games, and the ROMs some cores need (the C64's, in
# /usr/local/mpy/retro/system/c64), are the user's own files: none comes with the board.

import os
import time

FRONTEND = "/usr/local/mpy/bin/mpy-retro"
CORES = "/usr/local/mpy/retro/cores"
GAMES = os.getenv("MPY_GAMES") or "/usr/local/mpy/fs/games"
SYSTEMS = {
    "prg": "c64",
    "d64": "c64",
    "crt": "c64",
}
# Romsets that are BIOSes, not games: kept next to the games, not listed.
BIOS = ()
# Cores built locally (scripts/build_retro.sh) describe themselves in LOCAL_SYSTEMS, one entry per
# line (the Games app shows them):
#   ext EXT CORE            a game's extension and its core
#   bios NAME               a romset that is a BIOS, not listed
#   system EXT NAME         the tab a game with that extension goes in (tabs in this order)
#   folder DIR NAME         ... or the tab of the games in a folder of that name
#   help NAME|TEXT          the keys of that tab; short NAME|TEXT for small screens ("\n" a new line)
LOCAL_SYSTEMS = "/usr/local/mpy/retro/systems.txt"
TAB_NAMES = {}
FOLDER_NAMES = {}
TAB_ORDER = []
HELP = {}
HELP_SHORT = {}


def _load_local(path=LOCAL_SYSTEMS):
    global BIOS
    bios = list(BIOS)
    try:
        with open(path) as stream:
            for line in stream:
                line = line.strip()
                if not line or line[0] == "#":
                    continue
                kind, _, rest = line.partition(" ")
                fields = rest.split()
                if kind == "ext" and len(fields) == 2:
                    SYSTEMS[fields[0].lower()] = fields[1]
                elif kind == "bios" and len(fields) == 1:
                    bios.append(fields[0].lower())
                elif kind in ("system", "folder") and len(fields) >= 2:
                    name = rest.split(None, 1)[1]
                    (TAB_NAMES if kind == "system" else FOLDER_NAMES)[fields[0].lower()] = name
                    if name not in TAB_ORDER:
                        TAB_ORDER.append(name)
                elif kind in ("help", "short") and "|" in rest:
                    name, text = rest.split("|", 1)
                    (HELP if kind == "help" else HELP_SHORT)[name.strip()] = text.replace("\\n", "\n")
    except OSError:
        pass
    BIOS = tuple(bios)


_load_local()


def _extension(path):
    name = path.rsplit("/", 1)[-1]
    return name.rsplit(".", 1)[-1].lower() if "." in name else ""


def core_for(path):
    name = SYSTEMS.get(_extension(path))
    if name is None:
        raise ValueError("no core for " + path)
    core = "%s/%s_libretro.so" % (CORES, name)
    os.stat(core)  # OSError when the core is not installed
    return core


def _is_dir(path):
    try:
        return os.stat(path)[0] & 0x4000 != 0
    except OSError:
        return False


def games(folder=GAMES):
    """The games in folder and in its subfolders (one per system, for example), by name."""
    found = []
    try:
        names = os.listdir(folder)
    except OSError:
        return found
    for name in names:
        path = folder + "/" + name
        if _is_dir(path):
            found.extend(games(path))
        elif _extension(name) in SYSTEMS and name.rsplit(".", 1)[0].lower() not in BIOS:
            found.append((name.rsplit(".", 1)[0], path))
    found.sort()
    return found


LOG = "/run/mpy-retro.log"


def play(path, core=None):
    """Runs the game full screen and waits for it. Returns (exit status, the last messages)."""
    import display_driver
    import linuxproc

    core = core or core_for(path)
    display_driver.release()
    output = b""
    status = None
    try:
        process = linuxproc.Process([FRONTEND, core, path])
        while status is None:
            data = process.read()
            if data:
                output = (output + data)[-2000:]
            status = process.poll()
            if status is None:
                time.sleep_ms(50)
        data = process.read()
        if data:
            output = (output + data)[-2000:]
    finally:
        display_driver.resume()
    try:
        with open(LOG, "wb") as log:  # the last game's messages, timings included
            log.write(output)
    except OSError:
        pass
    return status, output.decode("utf-8", "replace")
