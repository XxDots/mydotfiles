#!/bin/bash

WALLPAPER="$1"
NAMESPACE="default"
CACHE_FILE="$HOME/.cache/awww-last-wallpaper"

# Set wallpaper
awww img --namespace "$NAMESPACE" "$WALLPAPER"

# Simpan path terakhir
echo "$WALLPAPER" > "$CACHE_FILE"