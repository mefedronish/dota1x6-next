local cfg = use("core.cfg")
local loc = use("core.loc")
local store = use("core.store")
local log = use("core.log")

local M = { pt = false, armlet = false }
local masters = { "Enable", "Enable Script", "Enabled" }
local hero_controls = { "Enable", "Enabled", "Enable Script", "Auto Usage", "Auto Use", "Indicator", "Panel" }
local aliases = {
	["Anti-Mage"] = "Anti Mage",
	["Centaur Warrunner"] = "Centaur Warruner",
	["Keeper of the Light"] = "Keeper Of The Light",
	["Templar Assassin"] = "Templar Assasin",
	Io = "IO",
}
local current_unit, active, status, retry
local pt_widget, armlet_widget
local pending = {}
local writing = false

local function find_control(...)
	local w = Menu.Find(...)
	if not w then return end
	local kind = w:Type()
	if kind == Enum.WidgetType.MenuSwitch or kind == Enum.WidgetType.MenuMultiComboBox then return w end
	if kind == Enum.WidgetType.MenuMultiSelect and not w:OneItemSelection() then return w end
end

local function on_pt(w)
	M.pt = w:Get()
end

local function on_armlet(w)
	M.armlet = w:Get()
end

local function unwatch()
	if pt_widget then pt_widget:UnsetCallback(on_pt) end
	if armlet_widget then armlet_widget:UnsetCallback(on_armlet) end
	pt_widget, armlet_widget = nil, nil
	M.pt, M.armlet = false, false
end

local function watch_items()
	unwatch()
	pt_widget = find_control("General", "Main", "Items Manager", "General", "General", "PT Switcher")
	armlet_widget = find_control("Miscellaneous", "In Game", "Armlet Abuse", "Main", "Armlet Abuse", "Enable")
	if pt_widget and pt_widget:Type() == Enum.WidgetType.MenuSwitch then pt_widget:SetCallback(on_pt, true) else pt_widget = nil end
	if armlet_widget and armlet_widget:Type() == Enum.WidgetType.MenuSwitch then armlet_widget:SetCallback(on_armlet, true) else armlet_widget = nil end
end

local function visit_controls(heroes, visit, state)
	local paths = use("core.umbrella_paths")
	for _, row in ipairs(paths.groups) do
		for _, key in ipairs(masters) do
			visit(state, row[1], row[2], row[3], row[4], row[5], key)
		end
		for i = 6, #row do
			visit(state, row[1], row[2], row[3], row[4], row[5], row[i])
		end
	end
	for _, row in ipairs(paths.gear_switches) do visit(state, table.unpack(row)) end
	for name in pairs(heroes) do
		for _, key in ipairs(masters) do
			visit(state, "Heroes", "Hero List", name, "Main Settings", "Hero Settings", key)
			visit(state, "Heroes", "Hero List", name, "Main Settings", "General", key)
		end
	end
	for _, row in ipairs(paths.hero_groups) do
		if heroes[row[1]] then
			for _, key in ipairs(hero_controls) do
				visit(state, "Heroes", "Hero List", row[1], row[2], row[3], key)
			end
		end
	end
	for _, row in ipairs(paths.hero_switches) do
		if heroes[row[1]] then visit(state, "Heroes", "Hero List", table.unpack(row)) end
	end
	use("core.umbrella_registry").visit(heroes, visit, state)
end

local function read_value(w)
	if w:Type() == Enum.WidgetType.MenuSwitch then return w:Get() end
	local items = w:ListEnabled()
	if type(items) ~= "table" then return nil end
	for _, id in ipairs(items) do
		if type(id) ~= "string" or id == "" or id:find("[%c]") then return nil end
	end
	return #items > 0 and items or false
end

local function save_pending(values)
	local lines = {}
	for key, value in pairs(values) do
		lines[#lines + 1] = value == true and key or key .. "\31" .. table.concat(value, "\31")
	end
	local raw = table.concat(lines, "\n")
	store.write_str("umbrella", "restore", raw)
	return store.read_str("umbrella", "restore", "") == raw
end

local function restore_control(_, ...)
	local key = table.concat({ ... }, "\t")
	local value = pending[key]
	if not value then return end
	local w = find_control(...)
	if not w then return end
	if value == true and w:Type() == Enum.WidgetType.MenuSwitch then
		if not w:Get() then w:Set(true) end
		if w:Get() then pending[key] = nil end
	elseif type(value) == "table" and w:Type() ~= Enum.WidgetType.MenuSwitch then
		local available = {}
		for _, id in ipairs(w:List()) do available[id] = true end
		for _, id in ipairs(value) do if not available[id] then return end end
		w:Set(value)
		for _, id in ipairs(value) do if not w:Get(id) then return end end
		if #w:ListEnabled() == #value then pending[key] = nil end
	end
end

local function recover()
	if not next(pending) then return end
	local heroes = {}
	for key in pairs(pending) do
		local name = key:match("^Heroes\tHero List\t([^\t]+)\t")
		if name then heroes[name] = true end
	end
	visit_controls(heroes, restore_control)
	save_pending(pending)
end

local function disable(w)
	local value = read_value(w)
	if value == nil then return false end
	if not value then return true end
	if value == true then w:Set(false) else w:Set({}) end
	return read_value(w) == false
end

local function keep_off(w)
	if not active or writing then return end
	writing = true
	local ok, off = pcall(disable, w)
	writing = false
	if (not ok or not off) and not active.applying and not M.verify_at then
		M.verify_at = log.now() + 0.1
	end
end

local function detach(session)
	for _, entry in ipairs(session.controls) do
		pcall(entry.w.UnsetCallback, entry.w, keep_off)
	end
end

local function restore()
	M.verify_at = nil
	local session = active
	active = nil
	if session then detach(session) end
	recover()
	if session then log.info("Umbrella restored", { pending = next(pending) ~= nil }) end
end

local function collect(session, ...)
	local key = table.concat({ ... }, "\t")
	if session.seen[key] then return end
	session.seen[key] = true
	local w = find_control(...)
	if not w or session.seen[w] then return end
	local value = read_value(w)
	if value == nil then return end
	session.seen[w] = true
	session.controls[#session.controls + 1] = { w = w, key = key }
	if session.original[key] == nil then
		session.original[key] = value
		if value and not session.saved[key] then
			session.saved[key] = value
			session.dirty = true
		end
	end
end

local function pause()
	local name = Engine.GetDisplayNameByUnitName(current_unit) or ""
	local heroes = { [name] = true }
	if aliases[name] then heroes[aliases[name]] = true end
	local session = { controls = {}, seen = {}, original = {}, saved = {}, changed = 0, remaining = 0 }
	for key, value in pairs(pending) do session.saved[key] = value end
	if active then
		for key, value in pairs(active.original) do session.original[key] = value end
	end
	visit_controls(heroes, collect, session)
	if session.dirty and not save_pending(session.saved) then
		log.warn("Umbrella pause skipped: cannot save switch states")
		if active then active.save_error = true end
		return
	end
	if active then detach(active) end
	active = session
	pending = session.saved
	session.seen, session.saved = nil, nil
	session.applying = true
	for _, entry in ipairs(session.controls) do
		entry.w:SetCallback(keep_off)
		keep_off(entry.w)
	end
	for _, entry in ipairs(session.controls) do
		if read_value(entry.w) ~= false then
			session.remaining = session.remaining + 1
			session.first = session.first or entry.key:match("[^\t]+$")
			log.info("Umbrella still enabled", { path = entry.key })
		elseif session.original[entry.key] then
			session.changed = session.changed + 1
		end
	end
	session.applying = nil
	log.info("Umbrella pause", { hero = name, found = #session.controls, changed = session.changed, remaining = session.remaining })
end

function M.status_text()
	if active then
		if active.save_error then return loc.t("x6_core_umbrella_failed") end
		if #active.controls == 0 then return loc.t("x6_core_umbrella_missing") end
		if active.remaining > 0 then
			return loc.t("x6_core_umbrella_remaining"):format(active.remaining, active.first)
		end
		return loc.t("x6_core_umbrella_count"):format(active.changed, #active.controls)
	end
	if next(pending) then return loc.t("x6_core_umbrella_pending") end
	if current_unit and cfg.v.core.enabled and cfg.v.core.pause_umbrella then
		return loc.t("x6_core_umbrella_failed")
	end
	return "Umbrella"
end

local function update_status(want)
	if not status then return end
	local show = want or next(pending) ~= nil
	if show then status:ForceLocalization(M.status_text()) end
	status:Visible(show)
	retry:Visible(show)
end

function M.sync()
	local want = current_unit ~= nil and cfg.v.core.enabled and cfg.v.core.pause_umbrella
	if want and not active then
		pause()
		M.verify_at = log.now() + 2
	elseif not want then
		restore()
	end
	update_status(want)
end

function M.recheck()
	M.verify_at = nil
	local want = current_unit ~= nil and cfg.v.core.enabled and cfg.v.core.pause_umbrella
	if want then
		watch_items()
		pause()
	else
		restore()
	end
	update_status(want)
end

function M.init(label, button)
	status, retry = label, button
	for line in store.read_str("umbrella", "restore", ""):gmatch("[^\n]+") do
		local key, list = line:match("^([^\31]+)\31(.*)$")
		if key then
			local ids = {}
			for id in list:gmatch("[^\31]+") do ids[#ids + 1] = id end
			if #ids > 0 then pending[key] = ids end
		else
			pending[line] = true
		end
	end
	M.sync()
end

function M.on_game_end()
	current_unit = nil
	M.sync()
	unwatch()
end

function M.on_hero(unit)
	if current_unit then M.on_game_end() end
	current_unit = unit
	watch_items()
	M.sync()
end

return M
