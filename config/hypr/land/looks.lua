hl.config({
	cursor = {
		use_cpu_buffer = true,
		-- no_warps = true,
	},

	decoration = {
		rounding = 24,

		dim_modal = true,
		dim_inactive = false,

		blur = {
			enabled = true,
			ignore_opacity = true,
			popups = true,
			special = true,
			size = 4,
			passes = 2,
			noise = 0.05,
			-- variant = "drops",
		},

		wobble = {
			enabled = true,
		},
	},

	render = {
		new_render_scheduling = true,
	},
})

hl.layer_rule({
	match = { namespace = "swaync-notification-window" },
	blur = true,
	ignore_alpha = 0.2,
})
hl.layer_rule({
	match = { namespace = "rofi" },
	blur = true,
	ignore_alpha = 0.2,
})
hl.layer_rule({
	match = { namespace = "power-menu" },
	blur = true,
	ignore_alpha = 0.2,
})

-- Default curves and animations, see https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

-- Default springs
local function genSpring(name, args)
	local speed = args.speed or 1
	hl.curve(name, {
		type = "spring",
		mass = args.mass or 1,
		stiffness = args.stiffness * speed * speed,
		damping = args.damping * speed,
	})
end

genSpring("easy", { mass = 1, stiffness = 50, damping = 8, speed = 3.3 })
genSpring("easyFaster", { mass = 1, stiffness = 50, damping = 12, speed = 3.6 })
genSpring("easyFastest", { mass = 1, stiffness = 50, damping = 14, speed = 10 })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 1, spring = "easyFaster" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 1, spring = "easy", style = "popin 50%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 50%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 1, spring = "easyFastest" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 7, bezier = "quick" })

local function set_workspace_slide(opts)
	opts = opts or {}
	local distance = opts.distance or 100
	local strDistance = (" %d%%"):format(opts.reversed and -distance or distance)
	if strDistance == " 100%" then
		strDistance = ""
	end
	hl.animation({
		enabled = true,
		leaf = "workspaces",
		speed = 1.94,
		spring = "easyFaster",
		style = "slidevert" .. strDistance,
	})
end

set_workspace_slide()

return {
	set_workspace_slide = set_workspace_slide,
}
