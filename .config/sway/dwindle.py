#!/usr/bin/python3
# Splits the longer side of the focused window, so new windows spiral inwards
# like in Hyprland's dwindle layout. Needs python3-i3ipc.
import i3ipc


def on_focus(ipc, event):
    con = ipc.get_tree().find_by_id(event.container.id)
    # Leaves floating, fullscreen, tabbed and stacked windows alone
    if not con or con.type != "con" or con.fullscreen_mode:
        return
    if con.parent.layout not in ("splith", "splitv"):
        return
    layout = "splitv" if con.rect.height > con.rect.width else "splith"
    if con.parent.layout != layout:
        ipc.command(f"[con_id={con.id}] {layout}")


ipc = i3ipc.Connection()
ipc.on(i3ipc.Event.WINDOW_FOCUS, on_focus)
ipc.main()
