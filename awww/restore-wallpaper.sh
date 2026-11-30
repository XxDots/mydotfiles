#!/bin/bash

NAMESPACE="default"
CACHE_FILE="$HOME/.cache/awww-last-wallpaper"

if [[ -f "$CACHE_FILE" ]]; then
    LAST_WP=$(cat "$CACHE_FILE")
    awww img --namespace "$NAMESPACE" "$LAST_WP"
fi