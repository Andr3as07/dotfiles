#!/usr/bin/python3
# Makes all windows but the focused one translucent, like Hyprland's
# inactive_opacity. Usage: inactive-opacity.py 0.8. Needs python3-i3ipc.
import sys

import i3ipc

INACTIVE = float(sys.argv[1])
focused = None


def set_opacity(ipc, con_id, value):
    ipc.command(f"[con_id={con_id}] opacity {value}")


def on_focus(ipc, event):
    global focused
    if event.container.id == focused:
        return
    if focused:
        set_opacity(ipc, focused, INACTIVE)  # does nothing if it was closed
    focused = event.container.id
    set_opacity(ipc, focused, 1)


ipc = i3ipc.Connection()
for con in ipc.get_tree().leaves():
    set_opacity(ipc, con.id, 1 if con.focused else INACTIVE)
    if con.focused:
        focused = con.id
ipc.on(i3ipc.Event.WINDOW_FOCUS, on_focus)
ipc.main()
