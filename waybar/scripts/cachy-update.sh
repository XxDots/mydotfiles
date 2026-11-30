#!/usr/bin/env bash
# Waybar module for cachy-update
# Shows number of pending updates, click to run interactive update

updates=$(cachy-update -l 2>/dev/null | grep -c "^[a-zA-Z]")

if [[ $updates -gt 0 ]]; then
    # Get package names for tooltip (first 10)
    pkg_list=$(cachy-update -l 2>/dev/null | head -10 | awk '{print $1}' | paste -sd "\\n" -)
    tooltip=$(echo "$pkg_list" | sed ':a;N;$!ba;s/\n/\\n/g')
    
    echo "{\"text\": \"󰏗 $updates\", \"tooltip\": \"$updates updates available:\\n$tooltip\", \"class\": \"has-updates\"}"
else
    echo "{\"text\": \"󰏗\", \"tooltip\": \"System is up to date\", \"class\": \"no-updates\"}"
fi