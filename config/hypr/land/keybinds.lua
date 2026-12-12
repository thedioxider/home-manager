hl.config({
	binds = {
		hide_special_on_workspace_change = true,
		workspace_center_on = 1,
	},
})

local programs = require("programs")
local smw = require("smw")

local function dsp_by_layout(cases)
	return function()
		local ws = hl.get_active_workspace()
		if not ws then
			return
		end
		local ws_layout = ws.tiled_layout
		if cases[ws_layout] then
			hl.dispatch(cases[ws_layout])
		elseif cases["default"] then
			hl.dispatch(cases["default"])
		else
			hl.notification.create({
				text = "Layout have no such binding",
				timeout = 1000,
				icon = "confused",
			})
		end
	end
end

local function cycle_workspace(direction)
	return function()
		local count = smw.get_amount_of_workspaces()
		local slot = (hl.get_active_workspace().id - 1) % count + 1
		local wraps = (direction == "prev" and slot == 1) or (direction == "next" and slot == count)
		if wraps then
			require("looks").set_workspace_slide({ reversed = true })
		end
		smw.cycle_workspaces(direction)()
		if wraps then
			require("looks").set_workspace_slide()
		end
	end
end

hl.bind("XF86PowerOff", hl.dsp.exec_cmd("qs ipc call power-menu open"))
hl.bind(MAIN_MOD .. "+T", hl.dsp.exec_cmd(programs.terminal))
hl.bind(MAIN_MOD .. "+C", hl.dsp.window.close())
hl.bind(
	MAIN_MOD .. "+ALT+BackSpace",
	hl.dsp.exec_cmd("graceful-hyprshutdown --top-label 'Exiting Hyprland session...'")
)
hl.bind(MAIN_MOD .. "+E", hl.dsp.exec_cmd(programs.file_manager))
hl.bind(MAIN_MOD .. "+V", hl.dsp.window.float())

hl.bind(MAIN_MOD .. "+N", hl.dsp.exec_cmd("swaync-client -t"))
hl.bind(MAIN_MOD .. "+F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(MAIN_MOD .. "+P", hl.dsp.window.pseudo()) -- dwindle
hl.bind(MAIN_MOD .. "+M", hl.dsp.window.pin())
hl.bind("ALT+Tab", hl.dsp.focus({ urgent_or_last = true }))
hl.bind(MAIN_MOD .. "+U", hl.dsp.window.toggle_swallow())

hl.bind(MAIN_MOD .. "+R", hl.dsp.exec_cmd(programs.launcher))
hl.bind(MAIN_MOD .. "+ALT+V", hl.dsp.exec_cmd(programs.clipboard))
hl.bind(MAIN_MOD .. "+ALT+E", hl.dsp.exec_cmd(programs.emoji_picker))

hl.bind(MAIN_MOD .. "+ALT+H", hl.dsp.focus({ monitor = "l" }))
hl.bind(MAIN_MOD .. "+ALT+L", hl.dsp.focus({ monitor = "r" }))
hl.bind(MAIN_MOD .. "+ALT+K", hl.dsp.focus({ monitor = "u" }))
hl.bind(MAIN_MOD .. "+ALT+J", hl.dsp.focus({ monitor = "d" }))

local function swap_workspaces(a, b)
	local function change_id(from, to)
		hl.dispatch(hl.dsp.workspace.change_id({
			workspace = tostring(from),
			id = to,
		}))
	end
	local function swap_ids(a, b)
		local tmp = 100000
		while hl.get_workspace(tostring(tmp)) do
			tmp = tmp + 1
		end
		change_id(a, tmp)
		change_id(b, a)
		change_id(tmp, b)
	end
	local function move_workspace(id, monitor)
		hl.dispatch(hl.dsp.workspace.move({
			workspace = tostring(id),
			monitor = monitor.name,
		}))
	end

	local wa = hl.get_workspace(tostring(a))
	local wb = hl.get_workspace(tostring(b))
	if wa and wb then
		local amon = wa.monitor
		move_workspace(a, wb.monitor)
		move_workspace(b, amon)
		swap_ids(a, b)
	end
end

-- Swap active workspaces or all same-numbered workspaces
-- between the current and the next monitor
local function swap_with_next_monitor(swapAll)
	local cur = hl.get_active_monitor()
	local nxt = hl.get_monitor("+1")
	if not cur or not nxt or cur.id == nxt.id then
		return
	end
	local a = cur.active_workspace.id
	local b = nxt.active_workspace.id
	if not a or not b or a < 1 or b < 1 then
		return
	end
	require("looks").set_workspace_slide({ distance = 0 })
	local active = hl.get_active_window()
	if swapAll then
		local count = smw.get_amount_of_workspaces()
		local base_a = a - (a - 1) % count
		local base_b = b - (b - 1) % count
		for i = 0, count - 1 do
			swap_workspaces(base_a + i, base_b + i)
		end
		hl.dispatch(hl.dsp.focus({ workspace = tostring(base_a + (b - base_b)) }))
		hl.dispatch(hl.dsp.focus({ workspace = tostring(base_b + (a - base_a)) }))
	else
		swap_workspaces(a, b)
		hl.dispatch(hl.dsp.focus({ workspace = tostring(b) }))
		hl.dispatch(hl.dsp.focus({ workspace = tostring(a) }))
	end
	if active then
		hl.dispatch(hl.dsp.focus({ window = active }))
	end
	require("looks").set_workspace_slide()
end

hl.bind(MAIN_MOD .. "+A", hl.dsp.window.move({ monitor = "+1", follow = true }))
hl.bind(MAIN_MOD .. "+SHIFT+A", function()
	swap_with_next_monitor(false)
end)
hl.bind(MAIN_MOD .. "+ALT+A", function()
	swap_with_next_monitor(true)
end)

hl.layer_rule({ match = { namespace = "selection" }, no_anim = true })
hl.bind("Print", hl.dsp.exec_cmd(programs.screenshot_region))
hl.bind(MAIN_MOD .. "+Print", hl.dsp.exec_cmd(programs.screenshot_window))

-- Move focus with MAIN_MOD + arrow keys
hl.bind(MAIN_MOD .. "+left", hl.dsp.focus({ direction = "l" }))
hl.bind(MAIN_MOD .. "+right", hl.dsp.focus({ direction = "r" }))
hl.bind(MAIN_MOD .. "+up", hl.dsp.focus({ direction = "u" }))
hl.bind(MAIN_MOD .. "+down", hl.dsp.focus({ direction = "d" }))

-- Move focus with MAIN_MOD + vim motions
hl.bind(
	MAIN_MOD .. "+H",
	dsp_by_layout({
		default = hl.dsp.focus({ direction = "l" }),
		scrolling = function()
			if #hl.get_monitors() > 1 or hl.get_active_window() and hl.get_active_window().floating then
				hl.dispatch(hl.dsp.focus({ direction = "l" }))
			else
				hl.dispatch(hl.dsp.layout("focus l"))
			end
		end,
	})
)
hl.bind(
	MAIN_MOD .. "+L",
	dsp_by_layout({
		default = hl.dsp.focus({ direction = "r" }),
		scrolling = function()
			if #hl.get_monitors() > 1 or hl.get_active_window() and hl.get_active_window().floating then
				hl.dispatch(hl.dsp.focus({ direction = "r" }))
			else
				hl.dispatch(hl.dsp.layout("focus r"))
			end
		end,
	})
)
local scrolling_col_single = function()
	local window = hl.get_active_window()
	local layout = window and window.layout
	local col = layout and layout.column
	return not col or #col.windows <= 1
end
hl.bind(
	MAIN_MOD .. "+K",
	dsp_by_layout({
		default = hl.dsp.focus({ direction = "u" }),
		scrolling = function()
			if
				#hl.get_monitors() > 1
				or not scrolling_col_single()
				or hl.get_active_window() and hl.get_active_window().floating
			then
				hl.dispatch(hl.dsp.focus({ direction = "u" }))
			else
				cycle_workspace("prev")()
			end
		end,
	})
)
hl.bind(
	MAIN_MOD .. "+J",
	dsp_by_layout({
		default = hl.dsp.focus({ direction = "d" }),
		scrolling = function()
			if
				#hl.get_monitors() > 1
				or not scrolling_col_single()
				or hl.get_active_window() and hl.get_active_window().floating
			then
				hl.dispatch(hl.dsp.focus({ direction = "d" }))
			else
				cycle_workspace("next")()
			end
		end,
	})
)

-- Switch focus to floating/tiled
hl.bind(MAIN_MOD .. "+I", function()
	local active = hl.get_active_window()
	if not active then
		return
	end
	hl.dispatch(hl.dsp.focus({
		window = active.floating and "tiled" or "floating",
	}))
end)

-- Change current workspace's type
local layout_cycle = { "scrolling", "dwindle", "master" }
hl.bind(MAIN_MOD .. "+ALT+M", function()
	local ws = hl.get_active_workspace()
	if not ws then
		return
	end
	local ws_layout = ws.tiled_layout
	local next_layout = layout_cycle[1]
	for i, name in ipairs(layout_cycle) do
		if name == ws_layout then
			next_layout = layout_cycle[(i % #layout_cycle) + 1]
			break
		end
	end
	hl.workspace_rule({ workspace = tostring(ws.id), layout = next_layout })
end)

-- Layout-specific binds
hl.bind(
	MAIN_MOD .. "+S",
	dsp_by_layout({
		dwindle = hl.dsp.layout("swapsplit"),
		master = hl.dsp.layout("swapprev noloop"),
		scrolling = hl.dsp.layout("swapcol r"),
	})
)
hl.bind(
	MAIN_MOD .. "+SHIFT+S",
	dsp_by_layout({
		master = hl.dsp.layout("swapnext noloop"),
		scrolling = hl.dsp.layout("swapcol l"),
	})
)
hl.bind(
	MAIN_MOD .. "+W",
	dsp_by_layout({
		dwindle = hl.dsp.layout("togglesplit"),
		master = hl.dsp.layout("swapwithmaster master ignoremaster"),
		scrolling = hl.dsp.layout("consume"),
	})
)
hl.bind(
	MAIN_MOD .. "+SHIFT+W",
	dsp_by_layout({
		master = hl.dsp.layout("swapwithmaster master"),
		scrolling = hl.dsp.layout("expel"),
	})
)
hl.bind(
	MAIN_MOD .. "+equal",
	dsp_by_layout({
		dwindle = hl.dsp.layout("splitratio +0.1"),
		master = hl.dsp.layout("mfact +0.05"),
		scrolling = hl.dsp.layout("colresize +0.05"),
	}),
	{ repeating = true }
)
hl.bind(
	MAIN_MOD .. "+minus",
	dsp_by_layout({
		dwindle = hl.dsp.layout("splitratio -0.1"),
		master = hl.dsp.layout("mfact -0.05"),
		scrolling = hl.dsp.layout("colresize -0.05"),
	}),
	{ repeating = true }
)

-- Switch workspaces with MAIN_MOD + [0-9]
-- Move active window to a workspace with MAIN_MOD + SHIFT + [0-9]
for i = 0, 9 do
	hl.bind(MAIN_MOD .. "+" .. i, smw.workspace(i))
	hl.bind(MAIN_MOD .. "+SHIFT+" .. i, smw.move_to_workspace_silent(i))
end

-- Special workspace (scratchpad)
hl.bind(MAIN_MOD .. "+grave", hl.dsp.workspace.toggle_special("magic"))
hl.bind(MAIN_MOD .. "+SHIFT+grave", function()
	local m = hl.get_active_monitor()
	if not m then
		return
	end
	if m.active_special_workspace and m.active_special_workspace.name == "special:magic" then
		hl.dispatch(hl.dsp.window.move({ workspace = m.active_workspace.name }))
	else
		hl.dispatch(hl.dsp.window.move({ workspace = "special:magic" }))
	end
end)

-- Scroll through existing workspaces with MAIN_MOD + scroll
hl.bind(MAIN_MOD .. "+mouse_down", cycle_workspace("next"))
hl.bind(MAIN_MOD .. "+period", cycle_workspace("next"))
hl.bind(MAIN_MOD .. "+SHIFT+period", smw.move_to_workspace("+1"))
hl.bind(MAIN_MOD .. "+mouse_up", cycle_workspace("prev"))
hl.bind(MAIN_MOD .. "+comma", cycle_workspace("prev"))
hl.bind(MAIN_MOD .. "+SHIFT+comma", smw.move_to_workspace("-1"))

-- Move/resize windows with MAIN_MOD + LMB/RMB and dragging
hl.bind(MAIN_MOD .. "+mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(MAIN_MOD .. "+mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(MAIN_MOD .. "+SHIFT+mouse:272", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume --limit 1.0 @DEFAULT_AUDIO_SINK@ 5%+"),
	{ repeating = true, locked = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ repeating = true, locked = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ repeating = true, locked = true }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ repeating = true, locked = true }
)

hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 5%+"), { repeating = true, locked = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"), { repeating = true, locked = true })

-- Requires playerctl
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
