local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "crystal_maiden_crystal_nova_custom",
	Q_LEG = "crystal_maiden_crystal_nova_custom_legendary",
	W = "crystal_maiden_frostbite_custom",
	R = "crystal_maiden_freezing_field_custom",
	R_LEG = "crystal_maiden_freezing_field_legendary",
	MOD_ULT = "modifier_crystal_maiden_freezing_field_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.crystal_maiden
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("cm")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if NPC.HasModifier(me, K.MOD_ULT) or combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0

	if can_spell then
		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, 1000 + bonus)
			if b_tgt ~= nil and b_rem <= 0.65 then
				local cp = Ability.GetCastPoint(ab_rl, true) or 0.1
				if orders.cast_position(me, ab_rl, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_cm_rlb") then
					combat.guard_cast(me, ab_rl, now, 0.35)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 700) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, q_rng)
			if b_tgt ~= nil and b_rem <= 0.45 then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				if orders.cast_position(me, ab_q, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_cm_qb") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "cm")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 260,
	}) then
		return
	end

	if can_spell and not combat.is_bkb(target) then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 600) + bonus + hull
			if dist <= w_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.3
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_cm_w") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 700) + bonus
			if dist <= q_rng + 200 then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
				if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_cm_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			local ql_rng = combat.cast_range(ab_ql, 700) + bonus
			if dist <= ql_rng then
				local cp = Ability.GetCastPoint(ab_ql, true) or 0.4
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.30)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, ql_rng)
				if orders.cast_position(me, ab_ql, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_cm_ql") then
					combat.guard_cast(me, ab_ql, now, 0.40)
					return
				end
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local rl_rng = combat.cast_range(ab_rl, 1000) + bonus
			if dist <= rl_rng then
				local cp = Ability.GetCastPoint(ab_rl, true) or 0.1
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.45)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, rl_rng)
				if orders.cast_position(me, ab_rl, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_cm_rl") then
					combat.guard_cast(me, ab_rl, now, 0.35)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if dist <= 650 then
				local w_ready = combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana)
				local controlled = combat.is_disabled(target) or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_ROOTED)
				if not hcfg.ult_after_w or not w_ready or controlled then
					if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.08, 0.10, false, "x6_cm_r") then
						combat.guard_cast(me, ab_r, now, 0.60)
						return
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.crystal_maiden
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Crystal Maiden")
end

function M.on_deactivate()
	combat.release_target("cm")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
