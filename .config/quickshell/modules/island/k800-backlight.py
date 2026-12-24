"""Print the backlight level (1 is off, 5 the brightest) of a Logitech K800 whenever its keys change it.

The level can't be set: register 0x17 only switches the backlight on (1) or off (2).
The keyboard sets it itself and Linux has no control for it. It only
announces changes over HID++ 1.0 while the "UI" notification flag is set, which it
forgets when switched off, so the flag is set again each time it connects.

Only HID++ messages (report 0x10) are looked at. Key presses have other report
numbers and are ignored. Ends right away if no K800 is paired.
"""
import glob
import os
import select
import sys
import time

READ, WRITE, CONNECTION, BACKLIGHT = 0x81, 0x80, 0x41, 0x17
NOTIFICATIONS = 0x00  # register
UI = 0x000200


def find():
    """The node of the K800's receiver and its number on it, or None."""
    for path in glob.glob("/sys/class/hidraw/hidraw*/device"):
        try:
            with open(path + "/uevent") as f:
                info = dict(line.strip().split("=", 1) for line in f)
            if info["HID_ID"].endswith("0000046D:00002010"):
                receiver = os.listdir(os.path.realpath(path + "/..") + "/hidraw")[0]
                return "/dev/" + receiver, int(info["HID_PHYS"].rsplit(":", 1)[1])
        except (OSError, KeyError, ValueError, IndexError):
            continue  # just being unplugged, or not a paired device
    return None


def handle(data, number):
    """What to do about a message: ("level", n), ("write", flags), ("ask", None) or None."""
    if len(data) < 7 or data[0] != 0x10 or data[1] != number:
        return None
    if data[2] == BACKLIGHT:
        return "level", data[6]
    if data[2] == READ and data[3] == NOTIFICATIONS:
        flags = int.from_bytes(data[4:7], "big")
        return None if flags & UI else ("write", flags | UI)
    if data[2] == CONNECTION and not data[4] & 0x40:  # bit 6: link lost
        return "ask", None
    return None


def listen(node, number):
    fd = os.open(node, os.O_RDWR | os.O_NONBLOCK)
    poll = select.poll()
    poll.register(fd, select.POLLIN)
    poll.register(sys.stdout, 0)  # only reports that the island is gone
    try:
        ask_at = time.monotonic()
        while True:
            wait = None if ask_at is None else max(0, ask_at - time.monotonic()) * 1000
            ready = poll.poll(wait)
            if any(f != fd for f, _ in ready):
                os._exit(0)
            if not ready:
                os.write(fd, bytes([0x10, number, READ, NOTIFICATIONS, 0, 0, 0]))
                ask_at = None
                continue
            action, value = handle(os.read(fd, 64), number) or (None, None)
            if action == "level":
                print(value, flush=True)
            elif action == "write":
                os.write(fd, bytes([0x10, number, WRITE, NOTIFICATIONS]) + value.to_bytes(3, "big"))
            elif action == "ask":
                ask_at = time.monotonic() + 1  # after the kernel's own setup
    finally:
        os.close(fd)


def check():
    m = bytes.fromhex
    assert handle(m("100117 3c 000004"), 1) == ("level", 4)
    assert handle(m("100217 3c 000004"), 1) is None  # another device
    assert handle(m("100181 00 100000"), 1) == ("write", 0x100200)
    assert handle(m("100181 00 100200"), 1) is None  # already set
    assert handle(m("100141 04 611020"), 1) is None  # link lost
    assert handle(m("100141 04 211020"), 1) == ("ask", None)
    assert handle(m("200104 00 000000"), 1) is None  # key press
    print("ok")


def main():
    found = find()
    while found:
        try:
            listen(*found)
        except OSError:
            pass  # receiver unplugged or keyboard out of reach
        found = None
        gone = select.poll()
        gone.register(sys.stdout, 0)
        while not found:
            if gone.poll(5000):
                return
            found = find()


if __name__ == "__main__":
    check() if "--check" in sys.argv else main()
