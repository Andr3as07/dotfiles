#!/bin/sh
# Locks the screen with Motu, or with swaylock when Motu can't.
# Returns once it is really locked, so swayidle can hold off the suspend until then.
motu() {
	timeout 2 quickshell -c motu ipc call motu "$1" 2>/dev/null
}

if motu lock; then
	for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
		[ "$(motu isLocked)" = true ] && exit 0
		sleep 0.1
	done
fi
exec swaylock -f -c 000000
