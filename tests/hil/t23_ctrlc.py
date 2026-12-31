# SPDX-License-Identifier: MIT
# The board side of test_ctrlc.py, which puts MODE, TRIALS and SECONDS in front of it. It ends at the
# Ctrl-C after TRIALS, or after SECONDS if some were lost. The screen is drawn all the time; in "cb"
# mode an lv.timer of the program also runs a Python loop, so that a Ctrl-C often arrives while LVGL
# is in a callback of the application.
#   MAIN n     the program caught a KeyboardInterrupt
#   S n r      n refreshes so far; r: 1 while display_driver serves LVGL
import time

import display_driver as dd
import lvgl as lv

refreshes = 0
callbacks = 0


def on_refresh(_event):
    global refreshes
    refreshes += 1


def on_load(_timer):
    screen.invalidate()


def on_busy(_timer):
    global callbacks
    callbacks += 1
    for _ in range(20000):
        pass


before = lv.screen_active()
screen = lv.obj()
label = lv.label(screen)
label.set_text("Ctrl-C test: " + MODE)  # noqa: F821  from test_ctrlc.py
label.center()
lv.screen_load(screen)
event = dd.display.get_event_count()
dd.display.add_event_cb(on_refresh, lv.EVENT.REFR_READY, None)
timers = [lv.timer_create(on_load, 0, None)]
if MODE == "cb":  # noqa: F821
    timers.append(lv.timer_create(on_busy, 20, None))

caught = 0
start = last = time.ticks_ms()
print("READY")
while time.ticks_diff(time.ticks_ms(), start) < SECONDS * 1000:  # noqa: F821
    try:
        time.sleep_ms(10)
        if time.ticks_diff(time.ticks_ms(), last) >= 100:
            last = time.ticks_ms()
            print("S", refreshes, int(dd.running()))
    except KeyboardInterrupt:
        caught += 1
        if caught > TRIALS:  # noqa: F821
            break
        print("MAIN", caught)

for timer in timers:
    timer.delete()
dd.display.remove_event(event)
lv.screen_load(before)
screen.delete()
print("END %d refreshes, %d application callbacks" % (refreshes, callbacks))
