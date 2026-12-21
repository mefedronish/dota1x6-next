local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_phantom_assassin_stifling_dagger",
	Q_LEG = "custom_phantom_assassin_stifling_dagger_legendary",
	W = "custom_phantom_assassin_phantom_strike",
	E = "custom_phantom_assassin_blur",
	R = "custom_phantom_assassin_coup_de_grace",
	R_LEG = "custom_phantom_assassin_coup_de_grace_legendary",
	SHARD = "custom_phantom_assassin_fan_of_knives",
	MOD_FOCUS = "modifier_phantom_assassin_phantom_coup_de_grace_focus",
	MOD_BLUR = "modifier_phantom_assassin_phantom_blur",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.phantom_assassin
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("pa")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "pa")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 180,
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
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if not NPC.HasModifier(me, K.MOD_FOCUS) and dist <= 850 then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.3
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_pa_r") then
					combat.guard_cast(me, ab_r, now, 0.35)
					return
				end
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			if dist <= 750 then
				local cp = Ability.GetCastPoint(ab_rl, true) or 0.2
				if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_pa_rl") then
					combat.guard_cast(me, ab_rl, now, 0.35)
					return
				end
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if not NPC.HasModifier(me, K.MOD_BLUR) and dist <= 800 and hp_pct <= (hcfg.blur_hp or 65) then
				local cp = Ability.GetCastPoint(ab_e, true) or 0.3
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_pa_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 800) + bonus + hull
			if dist <= q_rng then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.06, false, "x6_pa_q") then
					combat.guard_cast(me, ab_q, now, 0.30)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not untargetable and not has_reflect and block_rem <= 0 and not rooted
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 600) + bonus + hull
			if dist <= w_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.25
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.06, false, "x6_pa_w") then
						combat.guard_cast(me, ab_w, now, 0.30)
						return
					end
				end
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and not bkb_on and combat.ability_ready(me, ab_sh, mana) and not combat.is_guarded(me, ab_sh, now) then
			if dist <= 600 then
				local cp = Ability.GetCastPoint(ab_sh, true) or 0.15
				if orders.cast_no_target(me, ab_sh, orders.PRIO.COMBO, cp + ping + 0.04, 0.06, false, "x6_pa_sh") then
					combat.guard_cast(me, ab_sh, now, 0.35)
					return
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			local ql_rng = combat.cast_range(ab_ql, 1150) + bonus
			if dist <= ql_rng and dist >= 220 then
				local lead = combat.is_disabled(target) and 0.04 or 0.20
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, ql_rng)
				if orders.cast_position(me, ab_ql, pos, orders.PRIO.COMBO, 0.22, 0.10, false, "x6_pa_ql") then
					combat.guard_cast(me, ab_ql, now, 0.50)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.phantom_assassin
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Phantom Assassin")
end

function M.on_deactivate()
	combat.release_target("pa")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
