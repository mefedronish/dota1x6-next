local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "night_stalker_void_custom",
	Q_LEG = "night_stalker_void_custom_legendary",
	W = "night_stalker_crippling_fear_custom",
	E = "night_stalker_midnight_feast_custom",
	E_LEG = "night_stalker_midnight_feast_custom_charge",
	R = "night_stalker_darkness_custom",
	R_LEG = "night_stalker_darkness_custom_legendary",
	MOD_ULT = "modifier_night_stalker_darkness_custom_active",
	MOD_FEAR = "modifier_night_stalker_crippling_fear_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.night_stalker
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("ns")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "ns")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 150,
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

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not NPC.HasModifier(me, K.MOD_ULT)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) and dist <= 1100 then
			local cp = Ability.GetCastPoint(ab_r, true) or 0.3
			if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ns_r") then
				combat.guard_cast(me, ab_r, now, 0.40)
				return
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not NPC.HasModifier(me, K.MOD_FEAR)
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) and dist <= 390 then
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ns_w") then
				combat.guard_cast(me, ab_w, now, 0.35)
				return
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 700) + bonus + hull
			if dist <= q_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.3
					if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ns_q") then
						combat.guard_cast(me, ab_q, now, 0.35)
						return
					end
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and combat.ability_ready(me, ab_ql, mana)
			and not combat.is_guarded(me, ab_ql, now) and dist <= 700 then
			local cp = Ability.GetCastPoint(ab_ql, true) or 0.2
			if orders.cast_no_target(me, ab_ql, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ns_ql") then
				combat.guard_cast(me, ab_ql, now, 0.35)
				return
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local e_rng = combat.cast_range(ab_e, 1000) + bonus + hull
			if dist <= e_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_e) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_e, true) or 0.2
					if orders.cast_target(me, ab_e, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ns_e") then
						combat.guard_cast(me, ab_e, now, 0.35)
						return
					end
				end
			end
		end

		local ab_el = NPC.GetAbility(me, K.E_LEG)
		if combat.is_ability_enabled(hcfg, K.E_LEG) and not rooted and combat.ability_ready(me, ab_el, mana)
			and not combat.is_guarded(me, ab_el, now) and dist >= 250 and dist <= 900 then
			local pred = combat.predict_pos(target, 0.18)
			local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 900 + bonus)
			if orders.cast_position(me, ab_el, pos, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ns_el") then
				combat.guard_cast(me, ab_el, now, 0.40)
				return
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and not rooted and combat.ability_ready(me, ab_rl, mana)
			and not combat.is_guarded(me, ab_rl, now) and dist >= 250 and dist <= 950 then
			local pred = combat.predict_pos(target, 0.18)
			local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 950 + bonus)
			if orders.cast_position(me, ab_rl, pos, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ns_rl") then
				combat.guard_cast(me, ab_rl, now, 0.40)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.night_stalker
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Night Stalker")
end

function M.on_deactivate()
	combat.release_target("ns")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
