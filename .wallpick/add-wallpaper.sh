#!/bin/bash
# Add wallpaper(s) to wallpick directory
# Opens file picker (zenity) to select images, copies to ~/Pictures/wallpapers

WALLPAPER_DIR="${HOME}/Pictures/wallpapers"
mkdir -p "$WALLPAPER_DIR"

# Check for zenity
if ! command -v zenity >/dev/null 2>&1; then
    notify-send -u critical "Wallpaper" "zenity not installed. Install with: sudo pacman -S zenity"
    exit 1
fi

# File selection dialog
CHOSEN=$(zenity --file-selection --multiple --separator=$'\n' --title="Add Wallpapers" \
    --file-filter="Images | *.jpg *.jpeg *.png *.webp *.JPG *.JPEG *.PNG *.WEBP" \
    --filename="$HOME/Pictures/" 2>/dev/null) || exit 0

[[ -n $CHOSEN ]] || exit 0

mapfile -t FILES <<<"$CHOSEN"
ADDED=0
SKIPPED=()
FAILED=()

for FILE in "${FILES[@]}"; do
    NAME=$(basename "$FILE")
    
    # Validate extension
    case "${FILE,,}" in
        *.jpg|*.jpeg|*.png|*.webp) ;;
        *)
            SKIPPED+=("$NAME (invalid format)")
            continue
            ;;
    esac
    
    [[ -f $FILE ]] || { SKIPPED+=("$NAME (not found)"); continue; }
    
    TARGET="$WALLPAPER_DIR/$NAME"
    
    # Handle duplicates
    if [[ -e $TARGET ]] && ! cmp -s "$FILE" "$TARGET"; then
        STEM="${NAME%.*}"
        EXT="${NAME##*.}"
        N=2
        while [[ -e "$WALLPAPER_DIR/$STEM-$N.$EXT" ]]; do
            N=$((N + 1))
        done
        TARGET="$WALLPAPER_DIR/$STEM-$N.$EXT"
    fi
    
    if [[ ! -e $TARGET ]] && cp "$FILE" "$TARGET"; then
        ADDED=$((ADDED + 1))
    else
        FAILED+=("$NAME")
    fi
done

# Notify result
if (( ADDED > 0 )); then
    notify-send "Wallpaper" "Added $ADDED wallpaper(s) to $WALLPAPER_DIR" -i "${FILES[0]}"
    # Refresh wallpick thumbnails by restarting
    pkill -USR1 wallpick 2>/dev/null || true
else
    notify-send "Wallpaper" "No wallpapers added"
fi

if (( ${#SKIPPED[@]} > 0 )); then
    notify-send "Wallpaper" "Skipped: ${SKIPPED[*]}"
fi

if (( ${#FAILED[@]} > 0 )); then
    notify-send -u critical "Wallpaper" "Failed to copy: ${FAILED[*]}"
fi
