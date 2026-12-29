local M = {
	UMBRELLA_COMPAT = true,
	in_game = false,
	now = 0,
	dota_time = 0,
	me = nil,
	me_player = nil,
	me_name = nil,
	me_team = -1,
	me_index = -1,
	me_pid = -1,
	me_alive = false,
	me_x = 0,
	me_y = 0,
	me_z = 0,
	ping = 0,
	enemies = {},
	allies = {},
	all_heroes = {},
	my_illusions = {},
}

local last_me = nil
local next_ping_at = 0
local next_assigned_at = 0
local assigned_heroes = {}
local assigned_team = {}
local extra_heroes = {}
local seen_heroes = {}
local MOD_LS_INFEST = "modifier_life_stealer_infest_custom"
local MOD_LS_LEG_CREEP = "modifier_life_stealer_infest_custom_legendary_creep"
local MOD_TEST_HERO = "modifier_test_hero_custom"
local MOD_ILLUSION = "modifier_illusion"

function M.is_illusion(h)
	if h == nil or NPC.HasModifier(h, MOD_TEST_HERO) then
		return false
	end
	if not M.UMBRELLA_COMPAT then
		return NPC.IsIllusion(h)
	end
	return NPC.HasModifier(h, MOD_ILLUSION)
end

local function is_enemy_hero(h, me, my_team)
	local ht = Entity.GetTeamNum(h)
	if not M.UMBRELLA_COMPAT then
		return ht ~= my_team
	end
	if ht ~= nil and ht ~= my_team then
		return true
	end
	if not Entity.IsSameTeam(h, me) then
		return true
	end
	local pt = assigned_team[h]
	if pt ~= nil and pt >= 2 and my_team >= 2 and pt ~= my_team then
		return true
	end
	return false
end

local function clear_map(tbl)
	for k in pairs(tbl) do
		tbl[k] = nil
	end
end

local function refresh_assigned(now, force)
	if not force and now < next_assigned_at then
		return
	end
	next_assigned_at = now + 0.50
	clear_map(assigned_heroes)
	clear_map(assigned_team)
	clear_map(extra_heroes)
	local players = Players.GetAll()
	if players ~= nil then
		for i = 1, #players do
			local p = players[i]
			if p ~= nil then
				local h = Player.GetAssignedHero(p)
				if h ~= nil and Entity.IsEntity(h) then
					assigned_heroes[h] = true
					assigned_team[h] = Entity.GetTeamNum(p)
				end
			end
		end
	end
	local npcs = NPCs.GetAll()
	if npcs ~= nil then
		for i = 1, #npcs do
			local u = npcs[i]
			if u ~= nil and Entity.IsEntity(u) then
				local un = NPC.GetUnitName(u)
				if NPC.IsHero(u) or (un ~= nil and un:sub(1, 14) == "npc_dota_hero_") then
					extra_heroes[u] = true
				end
			end
		end
	end
end

local function clear_tail(arr, used)
	for i = used + 1, #arr do
		arr[i] = nil
	end
end

local MK_SOLDIER_MODS = {
	"modifier_monkey_king_wukongs_command_custom_soldier",
	"modifier_monkey_king_wukongs_command_custom_soldier_active",
	"modifier_monkey_king_wukongs_command_custom_soldier_legendary",
	"modifier_monkey_king_wukongs_command_custom_inactive",
	"modifier_monkey_king_wukongs_command_custom_nodraw",
	"modifier_monkey_king_innate_custom_clone",
	"modifier_monkey_king_fur_army_soldier",
	"modifier_monkey_king_fur_army_soldier_inactive",
	"modifier_monkey_king_fur_army_soldier_in_position",
}

function M.is_mk_soldier(h)
	if h == nil or NPC.GetUnitName(h) ~= "npc_dota_hero_monkey_king" then
		return false
	end
	for i = 1, #MK_SOLDIER_MODS do
		if NPC.HasModifier(h, MK_SOLDIER_MODS[i]) then
			return true
		end
	end
	if NPC.GetAbility(h, "monkey_king_wukongs_command_custom") == nil
		and NPC.GetAbility(h, "monkey_king_jingu_mastery_custom") == nil
		and NPC.GetAbility(h, "monkey_king_tree_dance_custom") == nil
		and NPC.GetAbility(h, "monkey_king_wukongs_command") == nil
		and NPC.GetAbility(h, "monkey_king_jingu_mastery") == nil then
		return true
	end
	return false
end

function M.update()
	if not Engine.IsInGame() then
		M.in_game = false
		M.me = nil
		M.me_alive = false
		clear_tail(M.enemies, 0)
		clear_tail(M.allies, 0)
		clear_tail(M.all_heroes, 0)
		clear_tail(M.my_illusions, 0)
		return false
	end

	M.in_game = true
	local now = GameRules.GetGameTime()
	M.now = now
	M.dota_time = GameRules.GetDOTATime(false, false)

	local me = Heroes.GetLocal()
	M.me = me
	if M.me_player == nil then
		M.me_player = Players.GetLocal()
		M.me_pid = M.me_player ~= nil and (Player.GetPlayerID(M.me_player) or -1) or -1
	end

	if me == nil then
		M.me_alive = false
		clear_tail(M.enemies, 0)
		clear_tail(M.allies, 0)
		clear_tail(M.all_heroes, 0)
		clear_tail(M.my_illusions, 0)
		return false
	end

	local me_changed = false
	if me ~= last_me then
		last_me = me
		me_changed = true
		M.me_name = NPC.GetUnitName(me)
		M.me_index = Entity.GetIndex(me)
		M.me_player = Players.GetLocal()
		M.me_pid = M.me_player ~= nil and (Player.GetPlayerID(M.me_player) or -1) or -1
	end

	M.me_team = Entity.GetTeamNum(me)
	M.me_alive = Entity.IsAlive(me)
	M.me_x, M.me_y, M.me_z = Entity.GetAbsOriginXYZ(me)

	if now >= next_ping_at then
		next_ping_at = now + 0.25
		M.ping = NetChannel.GetAvgLatency(Enum.Flow.FLOW_OUTGOING) or 0
	end

	local compat = M.UMBRELLA_COMPAT
	if compat then
		refresh_assigned(now, me_changed)
		clear_map(seen_heroes)
	end

	local ec, ac, ah, mi = 0, 0, 0, 0
	local my_team = M.me_team

	local function process_hero(h)
		if h == nil then return end
		if M.is_mk_soldier(h) then
			-- Monkey King soldiers can appear as real hero entities.
		elseif not M.is_illusion(h) then
			ah = ah + 1
			M.all_heroes[ah] = h
			if h ~= me and Entity.IsAlive(h) and not Entity.IsDormant(h) then
				if is_enemy_hero(h, me, my_team) then
					ec = ec + 1
					M.enemies[ec] = h
					if NPC.GetUnitName(h) == "npc_dota_hero_life_stealer" and NPC.HasModifier(h, MOD_LS_INFEST) then
						local nearby = NPCs.InRadius(Entity.GetAbsOrigin(h), 320, Entity.GetTeamNum(h), Enum.TeamType.TEAM_FRIEND, true, true)
						if nearby ~= nil then
							for j = 1, #nearby do
								local u = nearby[j]
								if u ~= nil and Entity.IsAlive(u) and not Entity.IsDormant(u) and NPC.HasModifier(u, MOD_LS_LEG_CREEP) then
									ec = ec + 1
									M.enemies[ec] = u
									break
								end
							end
						end
					end
				else
					ac = ac + 1
					M.allies[ac] = h
				end
			end
		elseif Entity.IsAlive(h) and not Entity.IsDormant(h)
			and Entity.GetTeamNum(h) == my_team and (M.me_pid < 0 or NPC.IsControllableByPlayer(h, M.me_pid)) then
			mi = mi + 1
			M.my_illusions[mi] = h
		end
	end

	local all_heroes = Heroes.GetAll()
	for i = 1, #all_heroes do
		local h = all_heroes[i]
		if h ~= nil then
			if compat then
				seen_heroes[h] = true
			end
			process_hero(h)
		end
	end
	if compat then
		for h in pairs(assigned_heroes) do
			if not seen_heroes[h] and Entity.IsEntity(h) then
				seen_heroes[h] = true
				process_hero(h)
			end
		end
		for h in pairs(extra_heroes) do
			if not seen_heroes[h] and Entity.IsEntity(h) then
				seen_heroes[h] = true
				process_hero(h)
			end
		end
	end
	clear_tail(M.enemies, ec)
	clear_tail(M.allies, ac)
	clear_tail(M.all_heroes, ah)
	clear_tail(M.my_illusions, mi)

	return true
end

function M.reset()
	M.in_game = false
	M.now = 0
	M.dota_time = 0
	M.me = nil
	M.me_player = nil
	M.me_name = nil
	M.me_team = -1
	M.me_index = -1
	M.me_pid = -1
	M.me_alive = false
	M.me_x, M.me_y, M.me_z = 0, 0, 0
	M.ping = 0
	last_me = nil
	next_ping_at = 0
	next_assigned_at = 0
	clear_map(assigned_heroes)
	clear_map(assigned_team)
	clear_map(extra_heroes)
	clear_map(seen_heroes)
	clear_tail(M.enemies, 0)
	clear_tail(M.allies, 0)
	clear_tail(M.all_heroes, 0)
	clear_tail(M.my_illusions, 0)
end

return M
