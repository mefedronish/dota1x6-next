local log = use("core.log")

local EVENTS = {
	"on_update",
	"on_update_ex",
	"on_draw",
	"on_frame",
	"on_order",
	"on_projectile",
	"on_linear_projectile_create",
	"on_linear_projectile_destroy",
	"on_modifier_create",
	"on_particle_create",
	"on_entity_hurt",
	"on_key",
	"on_game_end",
}

local M = {
	features = {},
	heroes = {},
	universal = nil,
	active_hero = nil,
	active_hero_name = nil,
	hooks = {},
	hook_names = {},
}

for i = 1, #EVENTS do
	M.hooks[EVENTS[i]] = {}
	M.hook_names[EVENTS[i]] = {}
end

local function rebuild_hooks()
	for i = 1, #EVENTS do
		local ev = EVENTS[i]
		local list = M.hooks[ev]
		local names = M.hook_names[ev]
		for j = 1, #list do
			list[j] = nil
			names[j] = nil
		end
		local n = 0
		for j = 1, #M.features do
			local mod = M.features[j]
			if type(mod[ev]) == "function" then
				n = n + 1
				list[n] = mod[ev]
				names[n] = mod._prof_name or ("feat_" .. tostring(j))
			end
		end
	end
end

function M.add_feature(mod, name)
	if type(mod) ~= "table" then return end
	if type(name) == "string" and name ~= "" then
		mod._prof_name = name
	end
	M.features[#M.features + 1] = mod
	rebuild_hooks()
end

function M.add_hero(unit_name, mod)
	if type(unit_name) ~= "string" or type(mod) ~= "table" then return end
	M.heroes[unit_name] = mod
end

function M.set_universal(mod)
	if type(mod) ~= "table" then return end
	M.universal = mod
end

function M.sync_hero(unit_name)
	if unit_name == M.active_hero_name then return false end
	local prev = M.active_hero
	local next_mod = unit_name and (M.heroes[unit_name] or M.universal) or nil
	if prev ~= next_mod then
		if prev and type(prev.on_deactivate) == "function" then
			prev.on_deactivate()
		end
		M.active_hero = next_mod
		if next_mod and type(next_mod.on_activate) == "function" then
			next_mod.on_activate(unit_name)
		end
		log.info("hero module switched", { unit = unit_name or "none", custom = M.heroes[unit_name] ~= nil })
	end
	M.active_hero_name = unit_name
	return true
end

function M.dispatch(ev, ...)
	local list = M.hooks[ev]
	if list ~= nil then
		for i = 1, #list do
			list[i](...)
		end
	end
	local h = M.active_hero
	if h ~= nil then
		local fn = h[ev]
		if type(fn) == "function" then
			fn(...)
		end
	end
end

function M.dispatch_profiled(ev, ...)
	local list = M.hooks[ev]
	local names = M.hook_names[ev]
	if list ~= nil then
		for i = 1, #list do
			local t0 = log.now()
			list[i](...)
			log.prof_mod(names[i], log.now() - t0)
		end
	end
	local h = M.active_hero
	if h ~= nil then
		local fn = h[ev]
		if type(fn) == "function" then
			local t0 = log.now()
			fn(...)
			log.prof_mod("hero", log.now() - t0)
		end
	end
end

function M.dispatch_blockable(ev, ...)
	local list = M.hooks[ev]
	if list ~= nil then
		for i = 1, #list do
			if list[i](...) == false then
				return false
			end
		end
	end
	local h = M.active_hero
	if h ~= nil then
		local fn = h[ev]
		if type(fn) == "function" and fn(...) == false then
			return false
		end
	end
	return true
end

function M.reset()
	M.dispatch("on_game_end")
	if M.active_hero and type(M.active_hero.on_deactivate) == "function" then
		M.active_hero.on_deactivate()
	end
	M.active_hero = nil
	M.active_hero_name = nil
end

function M.status()
	local hero_names = {}
	for k in pairs(M.heroes) do
		hero_names[#hero_names + 1] = k
	end
	table.sort(hero_names)
	return {
		active_hero = M.active_hero_name or "none",
		active_module = M.active_hero ~= nil,
		features = #M.features,
		registered_heroes = hero_names,
	}
end

return M
