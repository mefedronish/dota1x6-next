local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "templar_assassin_refraction_custom",
	W = "templar_assassin_meld_custom",
	R = "templar_assassin_psionic_trap_custom",
	TRAP = "templar_assassin_trap_custom",
	SELF_TRAP = "templar_assassin_self_trap_custom",
	TRAP_UNIT = "npc_dota_templar_assassin_psionic_trap",
	MOD_TRAP = "modifier_templar_assassin_psionic_trap_custom_trap",
}

local ST = {
	target = nil,
	trap_pos = nil,
	trap_t = 0,
}

local function find_trap_near(ctx, tx, ty, max_r)
	local raw = NPCs.InRadius(Vector(tx, ty, 0), max_r, ctx.me_team, Enum.TeamType.TEAM_FRIEND, true, true)
	if raw == nil then return false, nil end
	local any_trap = false
	local best_trap = nil
	local best_age = -1
	local now = ctx.now
	for i = 1, #raw do
		local u = raw[i]
		if u ~= nil and Entity.IsAlive(u) and NPC.GetUnitName(u) == K.TRAP_UNIT then
			any_trap = true
			local mod = NPC.GetModifier(u, K.MOD_TRAP)
			local ct = mod ~= nil and Modifier.GetCreationTime(mod) or nil
			local age = (ct ~= nil and ct > 0) and (now - ct) or 1.0
			local ux, uy = Entity.GetAbsOriginXYZ(u)
			local d = combat.dist2d(tx, ty, ux, uy)
			if (age >= 0.55 or (age >= 0.25 and d >= 280)) and age > best_age then
				best_age = age
				best_trap = u
			end
		end
	end
	return any_trap, best_trap
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.trap_pos = nil
		ST.trap_t = 0
		return
	end

	local hcfg = cfg.v.heroes.templar_assassin
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("ta")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "ta")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 170,
	}) then
		return
	end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local atk_rng = (NPC.GetAttackRange(me) or 200) + (NPC.GetAttackRangeBonus(me) or 0) + hull
		local bkb_on = combat.is_bkb(target)
		local ping = ctx.ping or 0

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana)
			and not combat.is_guarded(me, ab_q, now) and dist <= 1100 then
			if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ta_q") then
				combat.guard_cast(me, ab_q, now, 0.35)
				return
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana)
			and not combat.is_guarded(me, ab_w, now) and dist <= atk_rng + 70 then
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ta_w") then
				combat.guard_cast(me, ab_w, now, 0.30)
				return
			end
		end

		local has_trap, ready_trap = find_trap_near(ctx, tx, ty, 385)
		if ready_trap ~= nil and not bkb_on then
			local ab_self = NPC.GetAbility(ready_trap, K.SELF_TRAP)
			if ab_self ~= nil and Ability.IsReady(ab_self) and not combat.is_guarded(ready_trap, ab_self, now) and ctx.me_player ~= nil then
				if orders.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, nil, ab_self, ready_trap, orders.PRIO.COMBO, 0.05, 0.10, false, "x6_ta_self_tr") then
					combat.guard_cast(ready_trap, ab_self, now, 0.40)
					ST.trap_pos = nil
					return
				end
			else
				local ab_tr = NPC.GetAbility(me, K.TRAP)
				if ab_tr ~= nil and combat.ability_ready(me, ab_tr, mana) and not combat.is_guarded(me, ab_tr, now) then
					if orders.cast_no_target(me, ab_tr, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ta_tr") then
						combat.guard_cast(me, ab_tr, now, 0.35)
						ST.trap_pos = nil
						return
					end
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 1800) + bonus
			local recent_same = ST.trap_pos ~= nil and (now - ST.trap_t) < 1.2 and combat.dist2d(tx, ty, ST.trap_pos.x, ST.trap_pos.y) <= 360
			if dist <= r_rng and not has_trap and not recent_same then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.35)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, 0.34 + ping, 0.10, false, "x6_ta_r") then
					combat.guard_cast(me, ab_r, now, 0.50)
					ST.trap_pos = pos
					ST.trap_t = now
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.templar_assassin
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Templar Assassin")
end

function M.on_deactivate()
	combat.release_target("ta")
	ST.target = nil
	ST.trap_pos = nil
	ST.trap_t = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
