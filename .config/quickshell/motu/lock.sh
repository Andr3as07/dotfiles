#!/bin/sh
# Locks the screen with Motu, or with swaylock when Motu can't.
# Returns once it is really locked, so swayidle can hold off the suspend until then.
# That only works for 5 seconds, so everything Motu does shares one limit.
timeout 2 sh -c '
	motu() {
		quickshell -c motu ipc call motu "$1" 2>/dev/null
	}
	motu lock || exit 1
	until [ "$(motu isLocked)" = true ]; do sleep 0.05; done
' && exit 0
exec swaylock -f -c 000000
