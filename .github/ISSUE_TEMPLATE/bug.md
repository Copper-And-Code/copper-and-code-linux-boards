---
name: Bug
about: "Something on a supported board does not work: the REPL, the display, machine, an example"
labels: bug
---

**Board and image**
<!-- the board, and the OpenSTLinux release or other distribution it runs -->

**Firmware**
<!-- what `import os; os.uname()` prints on the board -->

**How the board is connected**
<!-- USB to the PC, Wi-Fi, the Studio or mpremote, ... -->

**What I did**

**What I expected**

**What happened**
<!-- the text of any error; `journalctl -u mpy-repl -b` on the board for the REPL or the display -->

**App**
<!-- if the bug needs one: the smallest main.py or project.json that shows it, attached.
     Remove Wi-Fi passwords, tokens and keys first: an issue is public. -->
