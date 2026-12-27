local call = "qs -c pinboard ipc call "

hl.on("hyprland.start", function () hl.exec_cmd("env MALLOC_CONF=narenas:1 qs -c pinboard") end)
hl.bind("SUPER + N", hl.dsp.exec_cmd(call .. "note toggle"))  -- sticky note: show / hide (click it to write)
hl.bind("switch:off:Lid Switch", hl.dsp.exec_cmd("for lock in $(pidof hyprlock); do tail --pid=$lock -f /dev/null; done; " .. call .. "note welcome"), { locked = true })
