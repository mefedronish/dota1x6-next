local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local orders = use("core.orders")

local M = {}

local K = {
	ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	MOD_CLONE = "modifier_arc_warden_tempest_double",
	MOD_CLONE_CUSTOM = "modifier_arc_warden_tempest_double_custom",
}

local function is_clone_unit(u, me)
	if u == nil or u == me then return false end
	if not Entity.IsSameTeam(u, me) or not Entity.IsAlive(u) then return false end
	return NPC.HasModifier(u, K.MOD_CLONE) or NPC.HasModifier(u, K.MOD_CLONE_CUSTOM)
end

local ST = {
	clone = nil,
	next_clone_t = 0,
	ready_state = {},
	motion_state = {},
}

local function write_line(line)
	if Log and Log.Write then
		Log.Write(line)
	end
end

local function is_tracked_unit(unit, ctx)
	if unit == nil then return false, nil end
	if unit == ctx.me then return true, "me" end
	if ST.clone ~= nil and unit == ST.clone then return true, "clone" end
	if is_clone_unit(unit, ctx.me) then
		ST.clone = unit
		return true, "clone"
	end
	return false, nil
end

local function nearest_enemy_dist(unit, ctx)
	local enemies = ctx.enemies
	if unit == nil or #enemies == 0 then return -1 end
	local ux, uy = Entity.GetAbsOriginXYZ(unit)
	local best = 99999
	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil and Entity.IsAlive(e) then
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			local dx, dy = ex - ux, ey - uy
			local d = math.sqrt(dx * dx + dy * dy)
			if d < best then best = d end
		end
	end
	return best < 99999 and best or -1
end

local function poll_unit(unit, tag, ctx)
	local idx = Entity.GetIndex(unit)
	local rtbl = ST.ready_state[idx]
	if rtbl == nil then
		rtbl = {}
		ST.ready_state[idx] = rtbl
	end

	local now = ctx.now
	local dist = nearest_enemy_dist(unit, ctx)

	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(unit, i)
		if ab ~= nil and Ability.GetLevel(ab) > 0 and not Ability.IsHidden(ab) and not Ability.IsPassive(ab, false) then
			local key = "a" .. tostring(i)
			local ready = Ability.IsReady(ab) and not Ability.IsInAbilityPhase(ab)
			local prev = rtbl[key]
			if prev == true and not ready then
				local name = Ability.GetName(ab) or "?"
				local cd = Ability.GetCooldown(ab) or 0
				write_line(string.format("[X6Rec] t=%.3f CAST unit=%s ab=%s cd=%.1f dist=%.0f", now, tag, name, cd, dist))
			end
			rtbl[key] = ready
		end
	end

	for i = 1, #K.ITEM_SLOTS do
		local s = K.ITEM_SLOTS[i]
		local it = NPC.GetItemByIndex(unit, s)
		local key = "i" .. tostring(s)
		if it ~= nil then
			local ready = Ability.IsReady(it)
			local prev = rtbl[key]
			if prev == true and not ready then
				local name = Ability.GetName(it) or "?"
				local cd = Ability.GetCooldown(it) or 0
				write_line(string.format("[X6Rec] t=%.3f CAST unit=%s ab=%s cd=%.1f dist=%.0f", now, tag, name, cd, dist))
			end
			rtbl[key] = ready
		else
			rtbl[key] = nil
		end
	end

	local mst = ST.motion_state[idx]
	if mst == nil then
		mst = { atk = false, run = false, next_t = 0 }
		ST.motion_state[idx] = mst
	end
	if now >= mst.next_t then
		local is_atk = NPC.IsAttacking(unit)
		local is_run = NPC.IsRunning(unit)
		if is_atk and not mst.atk then
			write_line(string.format("[X6Rec] t=%.3f ATK_START unit=%s dist=%.0f", now, tag, dist))
			mst.next_t = now + 0.15
		elseif is_run and not mst.run and not is_atk then
			write_line(string.format("[X6Rec] t=%.3f MOVE_START unit=%s dist=%.0f", now, tag, dist))
			mst.next_t = now + 0.15
		end
		mst.atk = is_atk
		mst.run = is_run
	end
end

function M.on_update(ctx)
	if not cfg.v.core.record_actions then return end
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then return end

	if ST.clone ~= nil and (not Entity.IsAlive(ST.clone) or (not NPC.HasModifier(ST.clone, K.MOD_CLONE) and not NPC.HasModifier(ST.clone, K.MOD_CLONE_CUSTOM))) then
		ST.clone = nil
	end
	if ST.clone == nil and ctx.me_name == "npc_dota_hero_arc_warden" and ctx.now >= ST.next_clone_t then
		ST.next_clone_t = ctx.now + 0.25
		local allies = ctx.allies
		for i = 1, #allies do
			if is_clone_unit(allies[i], ctx.me) then
				ST.clone = allies[i]
				break
			end
		end
		if ST.clone == nil then
			local npcs = NPCs.GetAll()
			for i = 1, #npcs do
				if is_clone_unit(npcs[i], ctx.me) then
					ST.clone = npcs[i]
					break
				end
			end
		end
	end

	poll_unit(ctx.me, "me", ctx)
	if ST.clone ~= nil then
		poll_unit(ST.clone, "clone", ctx)
	end
end

function M.on_order(data)
	if not cfg.v.core.record_actions then return true end
	if data == nil or data.npc == nil then return true end
	local ctx = ctx_mod
	local ok, tag = is_tracked_unit(data.npc, ctx)
	if not ok then return true end

	local ab_name = data.ability ~= nil and (Ability.GetName(data.ability) or "?") or "-"
	local tgt_name = data.target ~= nil and (NPC.GetUnitName(data.target) or "?") or "-"
	local dist = nearest_enemy_dist(data.npc, ctx)
	write_line(string.format("[X6Rec] t=%.3f ORD unit=%s ord=%s ab=%s tgt=%s dist=%.0f",
		ctx.now, tag, tostring(data.order), ab_name, tgt_name, dist))
	return true
end

orders.set_observer(function(unit, kind, ability, target, id)
	if not cfg.v.core.record_actions or unit == nil then return end
	local ctx = ctx_mod
	local ok, tag = is_tracked_unit(unit, ctx)
	if not ok then return end

	local ab_name = ability ~= nil and (Ability.GetName(ability) or "?") or "-"
	local tgt_name = target ~= nil and (NPC.GetUnitName(target) or "?") or "-"
	local dist = nearest_enemy_dist(unit, ctx)
	write_line(string.format("[X6Rec] t=%.3f ORD_S unit=%s ord=%s ab=%s tgt=%s id=%s dist=%.0f",
		ctx.now, tag, tostring(kind), ab_name, tgt_name, tostring(id or "-"), dist))
end)

function M.on_projectile(data)
	if not cfg.v.core.record_actions then return end
	if data == nil or data.source == nil then return end
	local ctx = ctx_mod
	local ok, tag = is_tracked_unit(data.source, ctx)
	if not ok then return end

	local tgt_name = data.target ~= nil and (NPC.GetUnitName(data.target) or "?") or "-"
	write_line(string.format("[X6Rec] t=%.3f PROJ unit=%s atk=%s name=%s tgt=%s",
		ctx.now, tag, tostring(data.isAttack == true), tostring(data.name or "?"), tgt_name))
end

function M.on_modifier_create(entity, mod)
	if not cfg.v.core.record_actions then return end
	if entity == nil or mod == nil then return end
	if Modifier.GetProvidedByAura(mod) then return end

	local ctx = ctx_mod
	if not ctx.in_game or ctx.me == nil then return end

	local ok, tag = is_tracked_unit(entity, ctx)
	local ent_label = tag
	if not ok then
		if not Entity.IsHero(entity) or Entity.IsSameTeam(entity, ctx.me) then return end
		local ux, uy = Entity.GetAbsOriginXYZ(ctx.me)
		local ex, ey = Entity.GetAbsOriginXYZ(entity)
		local dx, dy = ex - ux, ey - uy
		if (dx * dx + dy * dy) > (1600 * 1600) then return end
		ent_label = NPC.GetUnitName(entity) or "enemy"
	end

	local mname = Modifier.GetName(mod) or "?"
	local dur = Modifier.GetDuration(mod) or 0
	write_line(string.format("[X6Rec] t=%.3f MOD ent=%s mod=%s dur=%.2f", ctx.now, ent_label, mname, dur))
end

function M.on_game_end()
	ST.clone = nil
	ST.next_clone_t = 0
	ST.ready_state = {}
	ST.motion_state = {}
end

return M
