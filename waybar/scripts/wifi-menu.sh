#!/usr/bin/env bash
# WiFi menu for Waybar using wofi + nmcli
# Full featured: connect, disconnect, forget, show password, toggle, VPN, rescan

set -euo pipefail

MENU_CMD="wofi --dmenu --prompt 'WiFi' --width 350 --height 500 --cache-file /dev/null"
NOTIFY="notify-send -a WiFi"

# Get active connection
active_ssid=$(nmcli -t -f NAME,TYPE con show --active 2>/dev/null | grep ':802-11-wireless$' | cut -d: -f1)
active_vpn=$(nmcli -t -f NAME,TYPE con show --active 2>/dev/null | grep ':vpn$' | cut -d: -f1 || true)
wifi_enabled=$(nmcli radio wifi)
eth_enabled=$(nmcli radio wwan)  # placeholder, nmcli doesn't have ethernet radio

# Build menu
build_menu() {
    local menu=""
    
    # WiFi toggle
    if [[ "$wifi_enabled" == "enabled" ]]; then
        menu+="📶  Disable WiFi\n"
    else
        menu+="📶  Enable WiFi\n"
    fi
    
    # Rescan
    menu+="🔍  Rescan Networks\n"
    
    # Separator
    menu+="──────────────────\n"
    
    # Saved connections (known networks)
    local saved=$(nmcli -t -f NAME,TYPE con show 2>/dev/null | grep ':802-11-wireless$' | cut -d: -f1 | sort -u)
    if [[ -n "$saved" ]]; then
        menu+="💾  Saved Networks\n"
        while IFS= read -r ssid; do
            [[ -z "$ssid" ]] && continue
            local marker="  "
            [[ "$ssid" == "$active_ssid" ]] && marker=" ✓ "
            menu+="  $marker$ssid\n"
        done <<< "$saved"
        menu+="──────────────────\n"
    fi
    
    # Available networks (scan results)
    local available=$(nmcli -t -f SSID,SECURITY,SIGNAL,IN-USE dev wifi list 2>/dev/null | \
        awk -F: '!seen[$1]++ && $1!="" {inuse=$4=="*"?"*":" "; printf "%s %s (%s) [%s%%]\n", inuse, $1, $2==""?"open":$2, $3}')
    
    if [[ -n "$available" ]]; then
        menu+="📡  Available Networks\n"
        menu+="$available\n"
        menu+="──────────────────\n"
    fi
    
    # VPN connections
    local vpns=$(nmcli -t -f NAME,TYPE con show 2>/dev/null | grep ':vpn$' | cut -d: -f1 || true)
    if [[ -n "$vpns" ]]; then
        menu+="🔐  VPN\n"
        while IFS= read -r vpn; do
            [[ -z "$vpn" ]] && continue
            local marker="  "
            [[ "$vpn" == "$active_vpn" ]] && marker=" ✓ "
            menu+="  $marker$vpn\n"
        done <<< "$vpns"
        menu+="──────────────────\n"
    fi
    
    # Advanced
    menu+="⚙️  Advanced Settings (nm-connection-editor)\n"
    menu+="🗑️  Forget Network\n"
    
    echo -e "$menu"
}

# Show password for a saved connection
show_password() {
    local ssid="$1"
    local pass=$(nmcli -s -g 802-11-wireless-security.psk con show "$ssid" 2>/dev/null)
    if [[ -n "$pass" && "$pass" != "--" ]]; then
        echo "$pass" | wofi --dmenu --prompt "Password for $ssid (copy with Ctrl+C)" --width 400
    else
        $NOTIFY "No password saved" "Connection '$ssid' has no stored password"
    fi
}

# Forget network
forget_network() {
    local ssid="$1"
    local confirm=$(echo -e "Yes\nNo" | wofi --dmenu --prompt "Forget '$ssid'?" --width 200)
    [[ "$confirm" == "Yes" ]] && nmcli con delete "$ssid" && $NOTIFY "Forgotten" "Network '$ssid' removed"
}

# Main
choice=$(build_menu | eval "$MENU_CMD")
[[ -z "$choice" ]] && exit 0

# Parse choice
case "$choice" in
    "📶  Disable WiFi")
        nmcli radio wifi off
        $NOTIFY "WiFi" "Disabled"
        exec "$0"
        ;;
    "📶  Enable WiFi")
        nmcli radio wifi on
        $NOTIFY "WiFi" "Enabled"
        sleep 2
        exec "$0"
        ;;
    "🔍  Rescan Networks")
        nmcli dev wifi rescan
        $NOTIFY "WiFi" "Rescanning..."
        sleep 2
        exec "$0"
        ;;
    "⚙️  Advanced Settings (nm-connection-editor)")
        kitty -e nm-connection-editor &
        ;;
    "🗑️  Forget Network")
        # Sub-menu for which network to forget
        forget_choice=$(nmcli -t -f NAME,TYPE con show 2>/dev/null | grep ':802-11-wireless$' | cut -d: -f1 | \
            wofi --dmenu --prompt "Select network to forget" --width 300)
        [[ -n "$forget_choice" ]] && forget_network "$forget_choice"
        exec "$0"
        ;;
    "  ✓ "*|"    "*)
        # Clicked on a saved/available network
        # Extract SSID (remove markers)
        ssid=$(echo "$choice" | sed -E 's/^.*?([^ (]+).*/\1/' | xargs)
        [[ -z "$ssid" ]] && exit 0
        
        # Check if saved connection exists
        if nmcli -t -f NAME con show 2>/dev/null | grep -qx "$ssid"; then
            # Saved network - submenu
            action=$(echo -e "🔌 Disconnect\n👁️ Show Password\n🗑️ Forget\n⬅️ Back" | \
                wofi --dmenu --prompt "$ssid" --width 250)
            case "$action" in
                "🔌 Disconnect")
                    nmcli con down "$ssid"
                    $NOTIFY "WiFi" "Disconnected from $ssid"
                    ;;
                "👁️ Show Password")
                    show_password "$ssid"
                    ;;
                "🗑️ Forget")
                    forget_network "$ssid"
                    ;;
            esac
        else
            # Available network - connect
            security=$(nmcli -t -f SSID,SECURITY dev wifi list 2>/dev/null | grep "^$ssid:" | cut -d: -f2)
            if [[ "$security" != "--" && -n "$security" && "$security" != " " ]]; then
                password=$(wofi --dmenu --password --prompt "Password for $ssid" --width 300)
                [[ -z "$password" ]] && exec "$0"
                if nmcli dev wifi connect "$ssid" password "$password"; then
                    $NOTIFY "WiFi" "Connected to $ssid"
                else
                    $NOTIFY "WiFi" "Failed to connect to $ssid"
                fi
            else
                if nmcli dev wifi connect "$ssid"; then
                    $NOTIFY "WiFi" "Connected to $ssid"
                else
                    $NOTIFY "WiFi" "Failed to connect to $ssid"
                fi
            fi
        fi
        exec "$0"
        ;;
    "  ✓ "*" (vpn)"|"    "*" (vpn)")
        # VPN connection clicked
        vpn=$(echo "$choice" | sed -E 's/^.*?([^ (]+).*/\1/' | xargs)
        if [[ "$vpn" == "$active_vpn" ]]; then
            nmcli con down "$vpn"
            $NOTIFY "VPN" "Disconnected from $vpn"
        else
            if nmcli con up "$vpn"; then
                $NOTIFY "VPN" "Connected to $vpn"
            else
                $NOTIFY "VPN" "Failed to connect to $vpn"
            fi
        fi
        exec "$0"
        ;;
esac