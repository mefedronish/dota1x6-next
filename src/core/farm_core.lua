local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	CAMP_INSIDE = 400,
	SPAWN_SLACK = 0.5,
	STOMP_ABILITY = "neutral_centaur_stun",
	STOMP_CAST = "modifier_neutral_cast",
	STOMP_CD = "modifier_neutral_cast_cd",
	STOMP_RADIUS = 250,
	STOMP_MANA = 200,
	STOMP_SLACK = 60,
	STOMP_CLOSE = 220,
	STOMP_GAP = 0.2,
	BLOCK_SLACK = 150,
	AWAY_DIST = 900,
	LOW_HP_PCT = 38,
	LOW_HP_THREAT_D = 240,
	LOW_HP_PULL_D = 320,
	LOW_HP_KITE_DUR = 0.9,
	ORDER_GAP = 0.45,
	TEAM_BOTH = Enum.TeamType.TEAM_BOTH,
	ORDER_ATK_MOVE = Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE,
	ORDER_MOVE = Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,
	STATE_INVULN = Enum.ModifierState.MODIFIER_STATE_INVULNERABLE,
	STATE_CMD_RESTR = Enum.ModifierState.MODIFIER_STATE_COMMAND_RESTRICTED,
}

local TIER_KEYS = {
	[0] = "easy",
	[1] = "medium",
	[2] = "hard",
	[3] = "ancient",
}

local AWAY_DIRS = {}
do
	local degs = { 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 }
	for i = 1, #degs do
		local a = math.rad(degs[i])
		AWAY_DIRS[i] = { c = math.cos(a), s = math.sin(a) }
	end
end

local ST = {
	camps = nil,
	cleared = {},
	manual_until = {},
	unit_order_t = {},
	unit_kite_until = {},
	unit_camp = {},
	pack_camp = {},
	stomp_t = {},
	summary = {},
	clone = nil,
	next_illu_t = 0,
}

function M.get_camps()
	if ST.camps ~= nil and #ST.camps > 0 then
		return ST.camps
	end
	local list = {}
	local raw = Camps.GetAll()
	if raw ~= nil then
		for i = 1, #raw do
			local h = raw[i]
			local box = Camp.GetCampBox(h)
			if box ~= nil and box.min ~= nil and box.max ~= nil then
				local cx = (box.min.x + box.max.x) * 0.5
				local cy = (box.min.y + box.max.y) * 0.5
				local cz = (box.min.z + box.max.z) * 0.5
				local extent = math.max(math.abs(box.max.x - box.min.x), math.abs(box.max.y - box.min.y)) * 0.5
				local kind = Camp.GetType(h)
				if type(kind) ~= "number" then kind = 1 end
				list[#list + 1] = {
					pos = Vector(cx, cy, cz),
					x = cx,
					y = cy,
					z = cz,
					radius = math.max(K.CAMP_INSIDE, extent + 150),
					kind = kind,
					index = #list + 1,
				}
			end
		end
	end
	ST.camps = list
	return list
end

function M.get_clock()
	local t = GameRules.GetDOTATime(false, false)
	if type(t) ~= "number" then return nil, nil end
	return t % 60, math.floor(t / 60)
end

function M.next_spawn(now)
	local t = GameRules.GetDOTATime(false, false)
	if type(t) ~= "number" then return now + 30 end
	return now + (60 - (t % 60)) + K.SPAWN_SLACK
end

function M.mark_cleared(camp_idx, until_t)
	if camp_idx == nil then return end
	ST.cleared[camp_idx] = until_t
end

function M.is_cleared(camp_idx, now)
	local u = ST.cleared[camp_idx]
	return u ~= nil and now < u
end

function M.is_tier_on(tiers_map, kind)
	if tiers_map == nil then return true end
	local k = TIER_KEYS[kind]
	if k == nil then return true end
	return tiers_map[k] ~= false
end

function M.is_camp_open(camp_idx, now, tiers_map, avoid_pos, avoid_until, avoid_r, claims, exclude)
	local camps = M.get_camps()
	local camp = camps[camp_idx]
	if camp == nil then return false end
	if ST.cleared[camp_idx] ~= nil and now < ST.cleared[camp_idx] then return false end
	if claims ~= nil and claims[camp_idx] then return false end
	if exclude ~= nil and exclude[camp_idx] then return false end
	if not M.is_tier_on(tiers_map, camp.kind) then return false end
	if avoid_pos ~= nil and avoid_until ~= nil and now < avoid_until then
		local r = avoid_r or 1800
		if combat.dist2d(camp.x, camp.y, avoid_pos.x, avoid_pos.y) <= r then
			return false
		end
	end
	return true
end

function M.visible_neutrals(unit, pos, radius)
	local out = {}
	if unit == nil or pos == nil then return out end
	local team = Entity.GetTeamNum(unit)
	local raw = NPCs.InRadius(pos, radius, team, K.TEAM_BOTH, true, true)
	if raw == nil then return out end
	local n = 0
	for i = 1, #raw do
		local u = raw[i]
		if u ~= nil and Entity.IsAlive(u) and not Entity.IsDormant(u)
			and NPC.IsNeutral(u) and not NPC.IsWaitingToSpawn(u) and not NPC.IsRoshan(u)
			and NPC.IsVisible(u) and not NPC.HasState(u, K.STATE_INVULN) then
			n = n + 1
			out[n] = u
		end
	end
	return out
end

function M.pick_camp(origin, now, opts)
	if origin == nil then return nil, nil, math.huge end
	local camps = M.get_camps()
	local max_dist = (opts and opts.max_dist) or math.huge
	local anchor = (opts and opts.anchor_pos) or origin
	local tiers_map = opts and opts.tiers or nil
	local avoid_pos = opts and opts.avoid_pos or nil
	local avoid_until = opts and opts.avoid_until or nil
	local avoid_r = opts and opts.avoid_r or 1800
	local claims = opts and opts.claims or nil
	local exclude = opts and opts.exclude or nil

	local best_idx, best_camp, best_d = nil, nil, math.huge
	for i = 1, #camps do
		local camp = camps[i]
		if M.is_camp_open(i, now, tiers_map, avoid_pos, avoid_until, avoid_r, claims, exclude) then
			local ad = combat.dist2d(camp.x, camp.y, anchor.x, anchor.y)
			if ad <= max_dist then
				local d = combat.dist2d(camp.x, camp.y, origin.x, origin.y)
				if d < best_d then
					best_idx, best_camp, best_d = i, camp, d
				end
			end
		end
	end
	return best_idx, best_camp, best_d
end

function M.away_point(camp, origin, away_dist)
	local dist = away_dist or K.AWAY_DIST
	local ox, oy = origin.x, origin.y
	local dx, dy = ox - camp.x, oy - camp.y
	local len = math.max(1, math.sqrt(dx * dx + dy * dy))
	local bx, by = dx / len, dy / len
	local camps = M.get_camps()
	local first = nil
	for i = 1, #AWAY_DIRS do
		local ad = AWAY_DIRS[i]
		local rx = bx * ad.c - by * ad.s
		local ry = bx * ad.s + by * ad.c
		local px = camp.x + rx * dist
		local py = camp.y + ry * dist
		local pt = Vector(px, py, camp.z)
		if first == nil then first = pt end
		local free = true
		for j = 1, #camps do
			local other = camps[j]
			if other ~= camp and combat.dist2d(px, py, other.x, other.y) <= other.radius + K.BLOCK_SLACK then
				free = false
				break
			end
		end
		if free then return pt end
	end
	return first
end

function M.centroid(creeps, fallback)
	local n = creeps ~= nil and #creeps or 0
	if n == 0 then return fallback end
	local sx, sy = 0, 0
	for i = 1, n do
		local p = Entity.GetAbsOrigin(creeps[i])
		sx = sx + p.x
		sy = sy + p.y
	end
	local z = fallback ~= nil and fallback.z or 0
	return Vector(sx / n, sy / n, z)
end

function M.fattest(creeps)
	local best, best_hp = nil, -1
	for i = 1, #creeps do
		local c = creeps[i]
		local hp = Entity.GetHealth(c) or 0
		if hp > best_hp then
			best, best_hp = c, hp
		end
	end
	return best
end

function M.weakest(creeps)
	local best, best_hp = nil, math.huge
	for i = 1, #creeps do
		local c = creeps[i]
		local hp = Entity.GetHealth(c) or 0
		if hp < best_hp then
			best, best_hp = c, hp
		end
	end
	return best
end

function M.dodge_centaur_stomp(unit, ctx, st)
	if unit == nil or not Entity.IsAlive(unit) then return false end
	local now = ctx.now
	local uid = Entity.GetIndex(unit)
	local next_t = st ~= nil and st.stomp_t or ST.stomp_t[uid]
	local origin = Entity.GetAbsOrigin(unit)
	local reach = K.STOMP_RADIUS + (NPC.GetHullRadius(unit) or 24) + K.STOMP_SLACK
	local team = Entity.GetTeamNum(unit)
	local raw = NPCs.InRadius(origin, reach, team, K.TEAM_BOTH, true, true)
	if raw == nil then return false end

	local threat = nil
	for i = 1, #raw do
		local n = raw[i]
		if n ~= nil and NPC.IsNeutral(n) and Entity.IsAlive(n) and NPC.GetAbility(n, K.STOMP_ABILITY) ~= nil then
			local casting = NPC.HasModifier(n, K.STOMP_CAST)
			local armed = (NPC.GetMana(n) or 0) >= K.STOMP_MANA
				and not NPC.HasModifier(n, K.STOMP_CD)
				and combat.unit_dist(unit, n) <= K.STOMP_CLOSE
			if casting or armed then
				threat = n
				if casting then break end
			end
		end
	end
	if threat == nil then return false end
	if next_t ~= nil and now < next_t then return true end
	if st ~= nil then
		st.stomp_t = now + K.STOMP_GAP
	else
		ST.stomp_t[uid] = now + K.STOMP_GAP
	end
	local tp = Entity.GetAbsOrigin(threat)
	local dx, dy = origin.x - tp.x, origin.y - tp.y
	local len = math.max(1, math.sqrt(dx * dx + dy * dy))
	local step = reach + 80
	local dest = Vector(tp.x + dx / len * step, tp.y + dy / len * step, origin.z)
	if ctx.me_player ~= nil then
		orders.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, dest, nil, unit, orders.PRIO.FARM, 0.22, 0.12, false, "x6_farm_stomp")
	else
		orders.move(unit, dest, orders.PRIO.FARM, 0.22, 0.12, false, "x6_farm_stomp")
	end
	return true
end

function M.pause_unit(unit, until_t)
	if unit == nil then return end
	local uid = Entity.GetIndex(unit)
	ST.manual_until[uid] = until_t
end

local function unit_paused(uid, now)
	local u = ST.manual_until[uid]
	return u ~= nil and now < u
end

local function order_summon_at_camp(unit, uid, camp, camp_idx, creeps, ctx, opts, squad_size)
	local now = ctx.now
	if now < (ST.unit_order_t[uid] or 0) then return end

	if opts.dodge_stomp and M.dodge_centaur_stomp(unit, ctx, nil) then
		ST.unit_order_t[uid] = now + K.STOMP_GAP
		return
	end

	local player = ctx.me_player
	if player == nil then return end

	if #creeps == 0 then
		local ux, uy = Entity.GetAbsOriginXYZ(unit)
		local dist = combat.dist2d(ux, uy, camp.x, camp.y)
		if dist <= camp.radius + 250 and FogOfWar.IsPointVisible(camp.pos) then
			M.mark_cleared(camp_idx, M.next_spawn(now))
			return true
		end
		local order_type = dist > camp.radius + 120 and K.ORDER_MOVE or K.ORDER_ATK_MOVE
		if orders.prepare(player, order_type, nil, camp.pos, nil, unit, orders.PRIO.FARM, 0.18, 0.15, false, "x6_sf_mv") then
			ST.unit_order_t[uid] = now + K.ORDER_GAP
		end
		return false
	end

	if opts.pull_low_hp and squad_size >= 2 then
		local hp = Entity.GetHealth(unit) or 0
		local max_hp = math.max(1, Entity.GetMaxHealth(unit) or 1)
		local pct = (hp / max_hp) * 100
		if pct < K.LOW_HP_PCT then
			local nearest, nd = nil, math.huge
			local ux, uy, uz = Entity.GetAbsOriginXYZ(unit)
			for i = 1, #creeps do
				local c = creeps[i]
				local cx, cy = Entity.GetAbsOriginXYZ(c)
				local d = combat.dist2d(ux, uy, cx, cy)
				if d < nd then
					nearest, nd = c, d
				end
			end
			if nearest ~= nil and nd <= K.LOW_HP_THREAT_D then
				ST.unit_kite_until[uid] = now + K.LOW_HP_KITE_DUR
				ST.unit_order_t[uid] = now + 0.30
				local cx, cy = Entity.GetAbsOriginXYZ(nearest)
				local dx, dy = ux - cx, uy - cy
				local len = math.max(1, math.sqrt(dx * dx + dy * dy))
				local dest = Vector(ux + dx / len * K.LOW_HP_PULL_D, uy + dy / len * K.LOW_HP_PULL_D, uz)
				orders.prepare(player, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, dest, nil, unit, orders.PRIO.FARM, 0.25, 0.15, false, "x6_sf_kite")
				return false
			end
		end
		if now < (ST.unit_kite_until[uid] or 0) then
			return false
		end
	end

	local tgt = M.weakest(creeps)
	if tgt ~= nil then
		if orders.attack(player, unit, tgt, orders.PRIO.FARM, 0.18, 0.15, false, "x6_sf_atk") then
			ST.unit_order_t[uid] = now + K.ORDER_GAP
		end
	end
	return false
end

local function avg_hp_pct(units)
	local n = units ~= nil and #units or 0
	if n == 0 then return 0 end
	local sum = 0
	for i = 1, n do
		local u = units[i]
		local hp = Entity.GetHealth(u) or 0
		local mhp = math.max(1, Entity.GetMaxHealth(u) or 1)
		sum = sum + (hp / mhp)
	end
	return (sum / n) * 100
end

local function write_summary(key, count, active, paused, camps, mode, state, avg_hp, now)
	local s = ST.summary[key]
	if s == nil then
		s = {}
		ST.summary[key] = s
	end
	s.count = count
	s.active = active
	s.paused = paused
	s.camps = camps
	s.mode = mode
	s.state = state
	s.avg_hp = avg_hp
	s.updated_t = now
end

function M.set_clone(clone)
	ST.clone = clone
end

function M.get_clone()
	if ST.clone ~= nil and Entity.IsEntity(ST.clone) and Entity.IsAlive(ST.clone) then
		return ST.clone
	end
	ST.clone = nil
	return nil
end

function M.get_summary(key)
	return ST.summary[key]
end

function M.on_combo_active(key, units, now)
	ST.pack_camp[key] = nil
	ST.unit_kite_until = {}
	local n = units ~= nil and #units or 0
	write_summary(key, n, 0, n, 0, 0, "combo", avg_hp_pct(units), now)
end

function M.update_idle_summary(key, units, now, mode)
	local n = units ~= nil and #units or 0
	write_summary(key, n, 0, 0, 0, mode or 0, n > 0 and "idle" or "none", avg_hp_pct(units), now)
end

function M.collect_farm_illusions(ctx)
	local out = {}
	local n = 0
	local list = ctx.my_illusions
	if list == nil then return out end
	for i = 1, #list do
		local u = list[i]
		if u ~= nil and Entity.IsAlive(u) and not Entity.IsDormant(u)
			and not NPC.HasState(u, K.STATE_INVULN)
			and not NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
			and not NPC.HasState(u, K.STATE_CMD_RESTR) then
			n = n + 1
			out[n] = u
		end
	end
	return out
end

function M.tick_illusions(ctx)
	local u = cfg.v.utility
	if not u.enabled or not u.illusion_farm or not ctx.in_game or not ctx.me_alive or ctx.me == nil or ctx.me_player == nil then
		return
	end
	if ctx.me_name == "npc_dota_hero_terrorblade" and cfg.v.heroes.terrorblade.illusion_farm then
		return
	end
	if ctx.now < ST.next_illu_t then return end
	ST.next_illu_t = ctx.now + 0.22
	local list = M.collect_farm_illusions(ctx)
	if #list == 0 then
		if cfg.v.overlay.enabled and cfg.v.overlay.farm_hud then
			M.update_idle_summary("uni_illusions", list, ctx.now, u.illusion_farm_mode or 1)
		end
		return
	end
	if combat.is_combo_active(ctx.now) then
		M.on_combo_active("uni_illusions", list, ctx.now)
		return
	end
	M.run_summons(ctx.me, list, ctx, {
		key = "uni_illusions",
		mode = u.illusion_farm_mode or 1,
		max_dist = u.illusion_farm_range or 3000,
		tiers = u.illusion_farm_tiers,
		dodge_stomp = true,
		pull_low_hp = false,
	})
end

function M.run_summons(me, units, ctx, opts)
	if me == nil or units == nil or #units == 0 or ctx.me_player == nil then return end
	local now = ctx.now
	local key = (opts and opts.key) or "default"
	local mode = (opts and opts.mode) or 0
	if combat.is_combo_active(now) then
		M.on_combo_active(key, units, now)
		return
	end
	local max_dist = (opts and opts.max_dist) or 3500
	local tiers = opts and opts.tiers or nil
	local claims = opts and opts.claims or nil
	local camps = M.get_camps()
	if #camps == 0 then return end

	local active = {}
	local an = 0
	local sx, sy, sz = 0, 0, 0
	local hp_sum = 0
	for i = 1, #units do
		local u = units[i]
		if u ~= nil and Entity.IsAlive(u) then
			local hp = Entity.GetHealth(u) or 0
			local mhp = math.max(1, Entity.GetMaxHealth(u) or 1)
			hp_sum = hp_sum + (hp / mhp)
			local uid = Entity.GetIndex(u)
			if not unit_paused(uid, now) then
				an = an + 1
				active[an] = u
				local ux, uy, uz = Entity.GetAbsOriginXYZ(u)
				sx = sx + ux
				sy = sy + uy
				sz = sz + uz
			end
		end
	end
	local avg_hp = (#units > 0) and ((hp_sum / #units) * 100) or 0
	if an == 0 then
		write_summary(key, #units, 0, #units, 0, mode, "paused", avg_hp, now)
		return
	end

	local anchor = Entity.GetAbsOrigin(me)
	local pick_opts = {
		max_dist = max_dist,
		anchor_pos = anchor,
		tiers = tiers,
		claims = claims,
	}

	if mode == 0 then
		local c_idx = ST.pack_camp[key]
		if c_idx == nil or not M.is_camp_open(c_idx, now, tiers, nil, nil, 0, claims, nil)
			or combat.dist2d(camps[c_idx].x, camps[c_idx].y, anchor.x, anchor.y) > max_dist then
			local origin = Vector(sx / an, sy / an, sz / an)
			c_idx = M.pick_camp(origin, now, pick_opts)
			ST.pack_camp[key] = c_idx
		end
		if c_idx == nil then
			write_summary(key, #units, an, #units - an, 0, mode, "idle", avg_hp, now)
			return
		end
		local camp = camps[c_idx]
		local creeps = M.visible_neutrals(active[1], camp.pos, camp.radius + 280)
		local any_near = false
		if #creeps == 0 and FogOfWar.IsPointVisible(camp.pos) then
			for i = 1, an do
				local ux, uy = Entity.GetAbsOriginXYZ(active[i])
				if combat.dist2d(ux, uy, camp.x, camp.y) <= camp.radius + 250 then
					any_near = true
					break
				end
			end
		end
		if any_near then
			M.mark_cleared(c_idx, M.next_spawn(now))
			ST.pack_camp[key] = nil
			write_summary(key, #units, an, #units - an, 0, mode, "idle", avg_hp, now)
			return
		end
		if claims ~= nil then claims[c_idx] = true end
		local any_kite = false
		for i = 1, an do
			local u = active[i]
			local uid = Entity.GetIndex(u)
			order_summon_at_camp(u, uid, camp, c_idx, creeps, ctx, opts, an)
			if now < (ST.unit_kite_until[uid] or 0) then any_kite = true end
		end
		write_summary(key, #units, an, #units - an, 1, mode, any_kite and "kiting" or "farming", avg_hp, now)
		return
	end

	local local_claims = {}
	if claims ~= nil then
		for k, v in pairs(claims) do
			if v then local_claims[k] = true end
		end
	end
	local camp_counts = {}
	local assigned = {}
	local squad_cap = an >= 4 and 2 or 1

	for i = 1, an do
		local u = active[i]
		local uid = Entity.GetIndex(u)
		local c_idx = ST.unit_camp[uid]
		if c_idx ~= nil then
			local camp = camps[c_idx]
			if camp == nil or M.is_cleared(c_idx, now)
				or not M.is_tier_on(tiers, camp.kind)
				or combat.dist2d(camp.x, camp.y, anchor.x, anchor.y) > max_dist
				or (claims ~= nil and claims[c_idx]) then
				c_idx = nil
				ST.unit_camp[uid] = nil
			elseif (camp_counts[c_idx] or 0) >= (camp.kind == 0 and 1 or squad_cap) then
				c_idx = nil
				ST.unit_camp[uid] = nil
			end
		end
		if c_idx ~= nil then
			camp_counts[c_idx] = (camp_counts[c_idx] or 0) + 1
			local_claims[c_idx] = true
			assigned[i] = c_idx
		end
	end

	for i = 1, an do
		if assigned[i] == nil then
			local u = active[i]
			local uid = Entity.GetIndex(u)
			local u_pos = Entity.GetAbsOrigin(u)
			local found_idx = nil
			for ci, cnt in pairs(camp_counts) do
				local camp = camps[ci]
				local cap = camp.kind == 0 and 1 or squad_cap
				if cnt < cap then
					found_idx = ci
					break
				end
			end
			if found_idx == nil then
				pick_opts.claims = local_claims
				found_idx = M.pick_camp(u_pos, now, pick_opts)
			end
			if found_idx == nil then
				pick_opts.claims = claims
				found_idx = M.pick_camp(u_pos, now, pick_opts)
			end
			if found_idx ~= nil then
				ST.unit_camp[uid] = found_idx
				camp_counts[found_idx] = (camp_counts[found_idx] or 0) + 1
				local_claims[found_idx] = true
				assigned[i] = found_idx
			end
		end
	end

	local camp_creeps = {}
	local any_kite = false
	local n_camps = 0
	for _ in pairs(camp_counts) do n_camps = n_camps + 1 end
	for i = 1, an do
		local c_idx = assigned[i]
		if c_idx ~= nil then
			local camp = camps[c_idx]
			local creeps = camp_creeps[c_idx]
			if creeps == nil then
				creeps = M.visible_neutrals(active[i], camp.pos, camp.radius + 280)
				camp_creeps[c_idx] = creeps
			end
			local u = active[i]
			local uid = Entity.GetIndex(u)
			if claims ~= nil then claims[c_idx] = true end
			local cleared = order_summon_at_camp(u, uid, camp, c_idx, creeps, ctx, opts, camp_counts[c_idx] or 1)
			if now < (ST.unit_kite_until[uid] or 0) then any_kite = true end
			if cleared then
				ST.unit_camp[uid] = nil
			end
		end
	end
	write_summary(key, #units, an, #units - an, n_camps, mode, any_kite and "kiting" or (n_camps > 0 and "farming" or "idle"), avg_hp, now)
end

function M.reset()
	ST.camps = nil
	ST.cleared = {}
	ST.manual_until = {}
	ST.unit_order_t = {}
	ST.unit_kite_until = {}
	ST.unit_camp = {}
	ST.pack_camp = {}
	ST.stomp_t = {}
	ST.summary = {}
	ST.clone = nil
	ST.next_illu_t = 0
end

return M
