#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Every Ctrl-C reaches the program, once, and the screen goes on.

    P=/dev/ttyACM2 tests/hil/test_ctrlc.py [--trials 60] [--log FILE]

P can also be the TCP REPL, socket://192.168.7.1:8266. Runs t23_ctrlc.py from the raw REPL, in two
situations: "sleep", with the screen drawn all the time, and "cb", where LVGL also runs a Python
callback of the program. Nothing is written to the board's filesystem.
"""
import argparse
import os
import random
import re
import sys
import time

import serial

STATUS = re.compile(rb"S (\d+) ([01])\r?\n")


def read_until(port, marker, timeout):
    data = b""
    deadline = time.monotonic() + timeout
    while marker not in data:
        if time.monotonic() > deadline:
            raise SystemExit("no %r from the board: %r" % (marker, data[-300:]))
        data += port.read(port.in_waiting or 1)
    return data


def read_for(port, seconds):
    data = b""
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        data += port.read(port.in_waiting or 1)
    return data


def run(port, mode, trials, out):
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "t23_ctrlc.py"), "rb") as source:
        code = source.read()
    seconds = trials + 10
    code = b'MODE = "%s"\nTRIALS = %d\nSECONDS = %d\n' % (mode.encode(), trials, seconds) + code
    # One Ctrl-C only: MicroPython's unix port exits at a second one that finds the first pending.
    port.write(b"\r\x03")
    read_for(port, 0.5)
    port.write(b"\x01")
    read_until(port, b"raw REPL; CTRL-B to exit\r\n>", 10)
    for i in range(0, len(code), 256):
        port.write(code[i : i + 256])
        time.sleep(0.01)
    port.write(b"\x04")
    read_until(port, b"READY", 20)
    read_for(port, 1)
    bad = 0
    for trial in range(1, trials + 1):
        read_for(port, random.uniform(0.05, 0.35))
        port.write(b"\x03")
        data = read_for(port, 0.4)
        caught = data.count(b"MAIN ")
        status = [(int(n), r) for n, r in STATUS.findall(data)]
        served = len(status) > 1 and status[-1][0] > status[0][0] and all(r == b"1" for _, r in status)
        if caught != 1 or not served or b"Traceback" in data:
            bad += 1
            screen = "on" if served else "STOPPED"
            out("  %s %d: caught %d times, screen %s: %r" % (mode, trial, caught, screen, data[-300:]))
    port.write(b"\x03")  # one more ends the program
    end = read_until(port, b"\x04>", seconds + 10)
    port.write(b"\x02")
    summary = re.search(rb"END (.*?)\r?\n", end)
    said = summary.group(1).decode() if summary else repr(end[-300:])
    out("%s: %d of %d ok; the board: %s" % (mode, trials - bad, trials, said))
    return bad == 0 and summary is not None


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--port", default=os.environ.get("P", "/dev/ttyACM2"))
    parser.add_argument("--trials", type=int, default=60)
    parser.add_argument("--log")
    args = parser.parse_args()
    log = open(args.log, "w") if args.log else None

    def out(line):
        print(line, flush=True)
        if log:
            log.write(line + "\n")

    port = serial.serial_for_url(args.port, 115200, timeout=0.05)
    results = [run(port, mode, args.trials, out) for mode in ("sleep", "cb")]
    port.close()
    out("PASS: every Ctrl-C reached the program" if all(results) else "FAIL")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
