-- Autostart configuration
-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:

hl.on("hyprland.start", function()
	-- hl.exec_cmd(terminal)
	-- hl.exec_cmd("nm-applet")
	hl.exec_cmd("waybar &")
	-- hl.exec_cmd("hyprpaper &")
	-- hl.exec_cmd("firefox")
	hl.exec_cmd("awww-daemon --namespace default &")
	hl.exec_cmd("sleep 2 && ~/.config/awww/restore-wallpaper.sh &")
end)
