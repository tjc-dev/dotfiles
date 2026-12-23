--!strict
-- agent-status: a full-size status icon beside each tab's icon.
-- working -> spinner, waiting_input -> bell, finished unseen -> bell,
-- finished seen -> green check, failed -> x. Covers agents and shells,
-- across every session.

type State = "working" | "waiting" | "finished" | "seen" | "failed"

local states: { [number]: State } = {}
local seeded = false

local PRIORITY: { [string]: number } = {
	waiting = 1,
	failed = 2,
	working = 3,
	finished = 4,
	seen = 5,
}

local function targets(pane: number, suffix: string): string
	return string.format(
		"#sidebar .tn-dk:has(> .tn-dk-c[data-pane='%d'])%s, #tabbar .tn-dk:has(> .tn-dk-c[data-pane='%d'])%s, #sidebar .tn-face[data-pane='%d']%s, #tabbar .tn-face[data-pane='%d']%s",
		pane,
		suffix,
		pane,
		suffix,
		pane,
		suffix,
		pane,
		suffix
	)
end

local function base_rule(pane: number): string
	return targets(pane, "")
		.. " {\n"
		.. "  position: relative;\n"
		.. "  overflow: visible;\n"
		.. "  margin-right: 18px;\n"
		.. "}\n"
end

local function hide_rule(pane: number): string
	return string.format(
		"#sidebar .tn-dk-c[data-pane='%d']::after, #tabbar .tn-dk-c[data-pane='%d']::after {\n"
			.. "  opacity: 0;\n"
			.. "  animation: none;\n"
			.. "  background: none;\n"
			.. "  box-shadow: none;\n"
			.. "  border: 0;\n"
			.. "}\n",
		pane,
		pane
	)
end

local function spinner_rule(pane: number): string
	return targets(pane, "::after")
		.. " {\n"
		.. "  content: '';\n"
		.. "  position: absolute;\n"
		.. "  left: calc(100% + 4px);\n"
		.. "  top: calc(50% - 8px);\n"
		.. "  right: auto;\n"
		.. "  bottom: auto;\n"
		.. "  width: 16px;\n"
		.. "  height: 16px;\n"
		.. "  border: 2px solid var(--accent);\n"
		.. "  border-top-color: transparent;\n"
		.. "  border-radius: 50%;\n"
		.. "  background: transparent;\n"
		.. "  box-shadow: none;\n"
		.. "  opacity: 1;\n"
		.. "  transform: none;\n"
		.. "  pointer-events: none;\n"
		.. "  animation: as-spin 0.9s linear infinite;\n"
		.. "}\n"
end

local function glyph_rule(pane: number, color: string, icon: string): string
	return targets(pane, "::after")
		.. " {\n"
		.. "  content: '';\n"
		.. "  position: absolute;\n"
		.. "  left: calc(100% + 4px);\n"
		.. "  top: calc(50% - 8px);\n"
		.. "  right: auto;\n"
		.. "  bottom: auto;\n"
		.. "  width: 16px;\n"
		.. "  height: 16px;\n"
		.. "  border: 0;\n"
		.. "  border-radius: 0;\n"
		.. "  background-color: "
		.. color
		.. ";\n"
		.. "  background-image: none;\n"
		.. "  box-shadow: none;\n"
		.. "  opacity: 1;\n"
		.. "  transform: none;\n"
		.. "  pointer-events: none;\n"
		.. "  animation: none;\n"
		.. "  mask-image: url(icons/"
		.. icon
		.. ");\n"
		.. "  mask-size: contain;\n"
		.. "  mask-repeat: no-repeat;\n"
		.. "  mask-position: center;\n"
		.. "}\n"
end

local state_rule: { [string]: (number) -> string } = {
	working = spinner_rule,
	waiting = function(pane: number): string
		return glyph_rule(pane, "var(--bad)", "bell-solid.svg")
	end,
	finished = function(pane: number): string
		return glyph_rule(pane, "var(--warn)", "bell-solid.svg")
	end,
	seen = function(pane: number): string
		return glyph_rule(pane, "var(--ok)", "check.svg")
	end,
	failed = function(pane: number): string
		return glyph_rule(pane, "var(--bad)", "x.svg")
	end,
}

local function render(cx: WindowCx)
	local by_tab: { [number]: { number } } = {}
	for _, pane in cx.session:panes() do
		if pane.tab then
			local list = by_tab[pane.tab]
			if list == nil then
				list = {}
				by_tab[pane.tab] = list
			end
			table.insert(list, pane.pane)
		end
	end
	local rules = {}
	for _, tab in cx.session:tabs() do
		local best: State? = nil
		for _, pane in by_tab[tab.id] or {} do
			local state = states[pane]
			if state ~= nil and (best == nil or PRIORITY[state] < PRIORITY[best]) then
				best = state
			end
		end
		if best ~= nil then
			table.insert(rules, base_rule(tab.pane))
			local rule = state_rule[best]
			if rule then
				table.insert(rules, rule(tab.pane))
			end
			for _, pane in by_tab[tab.id] or {} do
				if states[pane] ~= nil then
					table.insert(rules, hide_rule(pane))
				end
			end
		end
	end
	tern.css("status", table.concat(rules, "\n"))
end

local function set_state(pane: number, state: State?, cx: WindowCx)
	if states[pane] == state then
		return
	end
	states[pane] = state
	render(cx)
end

local function seed(cx: WindowCx)
	states = {}
	local focused = cx.session:focused()
	local panes = cx.session:panes()
	local info: { [number]: PaneInfo } = {}
	for _, pane in panes do
		info[pane.pane] = pane
	end
	for _, pane in panes do
		if pane.kind == "terminal" or pane.kind == "agent" then
			if pane.busy or pane.running ~= nil then
				states[pane.pane] = "working"
			elseif pane.alert then
				if pane.last and pane.last.status ~= 0 then
					states[pane.pane] = "failed"
				else
					states[pane.pane] = "finished"
				end
			else
				states[pane.pane] = "seen"
			end
		end
	end
	for _, agent in cx.agents:list() do
		if agent.state == "working" then
			states[agent.pane] = "working"
		elseif agent.state == "waiting_input" then
			states[agent.pane] = "waiting"
		elseif agent.state == "idle" then
			if info[agent.pane] and info[agent.pane].alert and focused ~= agent.pane then
				states[agent.pane] = "finished"
			else
				states[agent.pane] = "seen"
			end
		elseif agent.state == "exited" then
			states[agent.pane] = nil
		end
	end
	seeded = true
	render(cx)
end

local function ensure(cx: WindowCx)
	if not seeded then
		seed(cx)
	end
end

tern.on("window_start", function(cx: WindowCx)
	seed(cx)
end)

-- A reload does not run window_start again; seed on first use.
tern.timer(10, function(cx: WindowCx)
	ensure(cx)
end)

tern.on("command_started", function(ev: { pane: number, line: string }, cx: WindowCx)
	ensure(cx)
	set_state(ev.pane, "working", cx)
end)

tern.on("command_finished", function(ev: { pane: number, line: string, status: number, took_ms: number }, cx: WindowCx)
	ensure(cx)
	if ev.status == 0 then
		set_state(ev.pane, if cx.session:focused() == ev.pane then "seen" else "finished", cx)
	else
		set_state(ev.pane, "failed", cx)
	end
end)

tern.on("agent_state", function(ev: { pane: number, old: string?, new: string }, cx: WindowCx)
	ensure(cx)
	if ev.new == "working" then
		set_state(ev.pane, "working", cx)
	elseif ev.new == "waiting_input" then
		set_state(ev.pane, "waiting", cx)
	elseif ev.new == "idle" then
		if ev.old == "working" or ev.old == "waiting_input" then
			set_state(ev.pane, if cx.session:focused() == ev.pane then "seen" else "finished", cx)
		elseif ev.old == nil then
			set_state(ev.pane, "seen", cx)
		end
	elseif ev.new == "exited" then
		set_state(ev.pane, nil, cx)
	end
end)

tern.on("agent_finished", function(ev: { pane: number, result: string }, cx: WindowCx)
	ensure(cx)
	if ev.result == "done" then
		set_state(ev.pane, if cx.session:focused() == ev.pane then "seen" else "finished", cx)
	elseif ev.result == "failed" then
		set_state(ev.pane, "failed", cx)
	else
		set_state(ev.pane, nil, cx)
	end
end)

tern.on("focus", function(ev: { pane: number, tab: number }, cx: WindowCx)
	ensure(cx)
	local state = states[ev.pane]
	if state == "finished" or state == "failed" then
		set_state(ev.pane, "seen", cx)
	end
end)

tern.on("pane_created", function(ev: { pane: number }, cx: WindowCx)
	ensure(cx)
	local pane = cx.session:pane(ev.pane)
	if pane and (pane.kind == "terminal" or pane.kind == "agent") and states[ev.pane] == nil then
		states[ev.pane] = "seen"
		render(cx)
	end
end)

tern.on("pane_closed", function(ev: { pane: number }, cx: WindowCx)
	if states[ev.pane] ~= nil then
		set_state(ev.pane, nil, cx)
	end
end)

tern.on("unload", function(_cx: WindowCx)
	tern.css("status", "")
end)
