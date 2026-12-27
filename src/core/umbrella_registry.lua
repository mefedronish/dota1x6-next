local M = {}
local sections = {
	General = { Main = true },
	Creeps = { Main = true },
	["Info Screen"] = { Main = true },
	Miscellaneous = { ["In Game"] = true, Other = true },
	Changer = { Main = true },
}
local hero_pages = {
	["Main Settings"] = true, ["Extra Settings"] = true,
	["Auto Usage"] = true, ["Clone Settings"] = true,
	["Panels Settings"] = true, ["Requiem Settings"] = true,
}
local names = {
	Enable = true, Enabled = true, ["Enable Script"] = true,
	["Enable Kill Stealer"] = true, Indicator = true, Panel = true,
	Notifications = true, Orbwalker = true,
}

local function native_switch(w)
	if type(w.Type) ~= "function" or w:Type() ~= Enum.WidgetType.MenuSwitch then return end
	local name = w:Name()
	if type(name) ~= "string" or name:find("[%c]") then return end
	if not names[name] and not name:match("^Auto ") and not name:match("^Draw ") and not name:match("^Show ") then return end
	local path = { name }
	for i = 2, 8 do
		w = w:Parent()
		if not w then return end
		local part = w:Name()
		if type(part) ~= "string" or part:find("[%c]") then return end
		table.insert(path, 1, part)
		if w:Type() == Enum.WidgetType.MenuFirstTab then
			if i == 6 or i == 8 then return path end
			return
		end
	end
end

local function allowed(path, heroes)
	if path[1] == "Heroes" then
		return path[2] == "Hero List" and heroes[path[3]] and hero_pages[path[4]]
	end
	local root = sections[path[1]]
	return root and root[path[2]] and path[4] ~= "Debug"
end

local function inspect(state, value, depth)
	local kind = type(value)
	if kind ~= "table" and kind ~= "userdata" then return end
	if state.seen[value] then return end
	state.seen[value] = true
	if kind == "userdata" then
		local ok, path = pcall(native_switch, value)
		if ok and path and allowed(path, state.heroes) then state.visit(state.session, table.unpack(path)) end
	elseif depth < 9 then
		for k, v in next, value do
			if state.remaining <= 0 then break end
			state.remaining = state.remaining - 1
			if type(k) == "userdata" then inspect(state, k, depth + 1) end
			inspect(state, v, depth + 1)
		end
	end
end

function M.visit(heroes, visit, session)
	if type(LoadedMenus) ~= "table" then return end
	inspect({ seen = {}, heroes = heroes, visit = visit, session = session, remaining = 12000 }, LoadedMenus, 0)
end

return M
