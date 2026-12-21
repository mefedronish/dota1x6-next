local M = {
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

local function clear_tail(arr, used)
	for i = used + 1, #arr do
		arr[i] = nil
	end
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

	if me ~= last_me then
		last_me = me
		M.me_name = NPC.GetUnitName(me)
		M.me_team = Entity.GetTeamNum(me)
		M.me_index = Entity.GetIndex(me)
		M.me_player = Players.GetLocal()
		M.me_pid = M.me_player ~= nil and (Player.GetPlayerID(M.me_player) or -1) or -1
	end

	M.me_alive = Entity.IsAlive(me)
	M.me_x, M.me_y, M.me_z = Entity.GetAbsOriginXYZ(me)

	if now >= next_ping_at then
		next_ping_at = now + 0.25
		M.ping = NetChannel.GetAvgLatency(Enum.Flow.FLOW_OUTGOING) or 0
	end

	local ec, ac, ah, mi = 0, 0, 0, 0
	local my_team = M.me_team
	local all_heroes = Heroes.GetAll()
	for i = 1, #all_heroes do
		local h = all_heroes[i]
		if h ~= nil and not NPC.IsIllusion(h) then
			ah = ah + 1
			M.all_heroes[ah] = h
			if h ~= me and Entity.IsAlive(h) and not Entity.IsDormant(h) then
				if Entity.GetTeamNum(h) == my_team then
					ac = ac + 1
					M.allies[ac] = h
				else
					ec = ec + 1
					M.enemies[ec] = h
				end
			end
		elseif h ~= nil and Entity.IsAlive(h) and not Entity.IsDormant(h)
			and Entity.GetTeamNum(h) == my_team and (M.me_pid < 0 or NPC.IsControllableByPlayer(h, M.me_pid)) then
			mi = mi + 1
			M.my_illusions[mi] = h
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
	clear_tail(M.enemies, 0)
	clear_tail(M.allies, 0)
	clear_tail(M.all_heroes, 0)
	clear_tail(M.my_illusions, 0)
end

return M
