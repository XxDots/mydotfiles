#!/bin/bash
# Remove wallpaper from wallpick directory
# Shows a list of wallpapers to choose from for deletion

WALLPAPER_DIR="${HOME}/Pictures/wallpapers"

[[ -d $WALLPAPER_DIR ]] || { notify-send "Wallpaper" "Directory not found: $WALLPAPER_DIR"; exit 1; }

# Find all wallpapers
mapfile -t WALLPAPERS < <(find -L "$WALLPAPER_DIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort)

(( ${#WALLPAPERS[@]} > 0 )) || { notify-send "Wallpaper" "No wallpapers found in $WALLPAPER_DIR"; exit 1; }

# Check for zenity
if ! command -v zenity >/dev/null 2>&1; then
    notify-send -u critical "Wallpaper" "zenity not installed. Install with: sudo pacman -S zenity"
    exit 1
fi

# Build list for zenity --list
LIST_ARGS=()
for wp in "${WALLPAPERS[@]}"; do
    NAME=$(basename "$wp")
    LIST_ARGS+=("FALSE" "$NAME" "$wp")
done

# Show selection dialog
CHOSEN=$(zenity --list --title="Remove Wallpaper" --text="Select wallpaper(s) to delete" \
    --checklist --column="Select" --column="Name" --column="Path" \
    --multiple --separator=$'\n' --width=600 --height=400 \
    "${LIST_ARGS[@]}" 2>/dev/null) || exit 0

[[ -n $CHOSEN ]] || exit 0

mapfile -t SELECTED <<<"$CHOSEN"
DELETED=0
FAILED=()

for wp in "${SELECTED[@]}"; do
    if [[ -f $wp ]]; then
        if rm -f "$wp"; then
            DELETED=$((DELETED + 1))
        else
            FAILED+=("$(basename "$wp")")
        fi
    fi
done

if (( DELETED > 0 )); then
    notify-send "Wallpaper" "Deleted $DELETED wallpaper(s)"
    pkill -USR1 wallpick 2>/dev/null || true
else
    notify-send "Wallpaper" "No wallpapers deleted"
fi

if (( ${#FAILED[@]} > 0 )); then
    notify-send -u critical "Wallpaper" "Failed to delete: ${FAILED[*]}"
fi
