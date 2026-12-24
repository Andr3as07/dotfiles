#!/bin/sh
# For the island's bubbles: grab.sh area|screen|color <monitor> <accent color>
# Screenshots go to Pictures/Screenshots and the clipboard, colors only to the clipboard.
accent=${3:-#ffffff}

if [ "$1" = color ]; then
	# Without slurp's tint, to see the real colors. Esc or a right click cancels.
	point=$(slurp -p -b '#00000000') || exit 0
	color=$(grim -s 1 -g "$point" -t ppm - | tail -c 3 | od -An -tx1 | tr -d ' \n')
	[ ${#color} = 6 ] || exit 1
	printf '#%s' "$color" | wl-copy
	swatch=${XDG_RUNTIME_DIR:-/tmp}/island-color-$color.svg
	echo "<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32'><circle cx='16' cy='16' r='15' fill='#$color' stroke='#80808080'/></svg>" >"$swatch"
	exec notify-send -a "Color picker" -i "$swatch" "#$color" "Copied to the clipboard"
fi

folder=$(xdg-user-dir PICTURES 2>/dev/null)
folder=${folder:-$HOME}/Screenshots # GNOME's folder and names
mkdir -p "$folder"
file="$folder/Screenshot From $(date '+%Y-%m-%d %H-%M-%S').png"
if [ "$1" = area ]; then
	area=$(slurp -d -b '#00000066' -c "$accent" -w 2) || exit 0
	grim -g "$area" "$file" || exit 1
else
	sleep 0.7 # until the island has shrunk
	grim -o "$2" "$file" || exit 1
fi
wl-copy --type image/png <"$file"
exec notify-send -a Screenshot -i "$file" "Screenshot saved" "${file##*/}, also in the clipboard"
