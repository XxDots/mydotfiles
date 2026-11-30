#!/bin/bash

CHOICE=$(wofi --show=dmenu --prompt="Power" --width=200 --height=220 --cache-file=/dev/null --style ~/.config/wofi/style.css << 'EOF'
  Lock
  Logout
  Reboot
  Shutdown
EOF
)

case "$CHOICE" in
  *"Lock"*)     hyprlock ;;
  *"Logout"*)   hyprctl dispatch exit ;;
  *"Reboot"*)   systemctl reboot ;;
  *"Shutdown"*) systemctl poweroff ;;
esac