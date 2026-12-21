local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "marci_grapple_custom",
	Q_LEG = "marci_dispose_hits",
	W = "marci_companion_run_custom",
	E = "marci_guardian_custom",
	WISP = "marci_summon_custom_wisp",
	R = "marci_unleash_custom",
	INNATE = "marci_innate_custom",
	MOD_ULT = "modifier_marci_unleash_custom",
}

local ST = {
	target = nil,
}

local function find_rebound_unit(me, target, ctx, w_rng, w_jump)
	local best = nil
	local best_score = 99999
	local ux, uy = Entity.GetAbsOriginXYZ(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local units = NPCs.InRadius(Vector(ux, uy, 0), w_rng, ctx.me_team, Enum.TeamType.TEAM_BOTH, false, true)
	for i = 1, #units do
		local u = units[i]
		if u ~= nil and u ~= me and u ~= target and Entity.IsAlive(u) and not Entity.IsDormant(u)
			and not NPC.IsWard(u) and not NPC.IsStructure(u) and not NPC.IsCourier(u) then
			local px, py = Entity.GetAbsOriginXYZ(u)
			local md = combat.dist2d(ux, uy, px, py)
			if md <= w_rng then
				local td = combat.dist2d(px, py, tx, ty)
				if td <= w_jump + 160 then
					local score = td + md * 0.15
					if score < best_score then
						best_score = score
						best = u
					end
				end
			end
		end
	end
	return best
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.marci
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("marci")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "marci")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 140,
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
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if dist <= 750 then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_mc_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end

		local ab_wsp = NPC.GetAbility(me, K.WISP)
		if combat.is_ability_enabled(hcfg, K.WISP) and combat.ability_ready(me, ab_wsp, mana) and not combat.is_guarded(me, ab_wsp, now) then
			if dist <= 900 then
				local cp = Ability.GetCastPoint(ab_wsp, true) or 0.8
				if orders.cast_no_target(me, ab_wsp, orders.PRIO.COMBO, cp + ping + 0.04, 0.12, false, "x6_mc_wsp") then
					combat.guard_cast(me, ab_wsp, now, 0.90)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not NPC.HasModifier(me, K.MOD_ULT)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) and dist <= 650 then
			local cp = Ability.GetCastPoint(ab_r, true) or 0.2
			if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mc_r") then
				combat.guard_cast(me, ab_r, now, 0.40)
				return
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 175) + bonus + hull
			if dist <= q_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.2
					if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mc_q") then
						combat.guard_cast(me, ab_q, now, 0.35)
						return
					end
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not rooted and combat.ability_ready(me, ab_w, mana)
			and not combat.is_guarded(me, ab_w, now) and (dist >= 180 or not combat.is_disabled(target)) then
			local w_rng = combat.cast_range(ab_w, 650) + bonus
			local w_jump = combat.special(ab_w, "max_jump_distance", w_rng) + bonus
			local w_spd = combat.special(ab_w, "move_speed", 1700)
			local jump_u = find_rebound_unit(me, target, ctx, w_rng, w_jump)
			if jump_u ~= nil then
				local jx, jy, jz = Entity.GetAbsOriginXYZ(jump_u)
				local travel = combat.dist2d(ux, uy, jx, jy) + combat.dist2d(jx, jy, tx, ty)
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.32, (travel / w_spd) * 0.55 + ping)
				local pred = combat.predict_pos(target, lead)
				local dir_pos = combat.clamp_pos(jx, jy, jz, pred.x, pred.y, pred.z, w_jump)
				if orders.cast_vector_target(ctx.me_player, me, ab_w, jump_u, dir_pos, orders.PRIO.COMBO, 0.14 + ping, 0.10, false, "x6_mc_w") then
					combat.guard_cast(me, ab_w, now, 0.45)
					return
				end
			end
		end

		local ab_in = NPC.GetAbility(me, K.INNATE)
		if combat.is_ability_enabled(hcfg, K.INNATE) and not rooted and combat.ability_ready(me, ab_in, mana)
			and not combat.is_guarded(me, ab_in, now) and dist >= 200 and dist <= 500 then
			local in_rng = combat.special(ab_in, "range", 400) + bonus
			local pred = combat.predict_pos(target, 0.15)
			local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, in_rng)
			if orders.cast_position(me, ab_in, pos, orders.PRIO.COMBO, 0.10, 0.08, false, "x6_mc_in") then
				combat.guard_cast(me, ab_in, now, 0.40)
				return
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on and combat.ability_ready(me, ab_ql, mana)
			and not combat.is_guarded(me, ab_ql, now) and dist <= 450 then
			if orders.cast_position(me, ab_ql, Entity.GetAbsOrigin(target), orders.PRIO.COMBO, 0.15, 0.10, false, "x6_mc_ql") then
				combat.guard_cast(me, ab_ql, now, 0.50)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.marci
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Marci")
end

function M.on_deactivate()
	combat.release_target("marci")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
