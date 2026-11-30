#!/bin/bash

WALLPAPER="$1"
CACHE_FILE="$HOME/.cache/awww-last-wallpaper"

# Set wallpaper
awww img "$WALLPAPER"

# Simpan path terakhir
echo "$WALLPAPER" > "$CACHE_FILE"
