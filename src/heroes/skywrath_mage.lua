local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "skywrath_mage_arcane_bolt_custom",
	Q_LEG = "skywrath_mage_arcane_bolt_custom_legendary",
	W = "skywrath_mage_concussive_shot_custom",
	E = "skywrath_mage_ancient_seal_custom",
	E_LEG = "skywrath_mage_ancient_seal_custom_legendary",
	R = "skywrath_mage_mystic_flare_custom",
	R_LEG = "skywrath_mage_mystic_flare_custom_legendary",
	SCEPTER = "skywrath_mage_scepter_shield_custom",
	MOD_FLARE_LEG = "modifier_skywrath_mage_mystic_flare_custom_legendary_caster",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.skywrath_mage
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("sky")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	combat.mark_combo_active(ctx.now)
	local target = combat.acquire_target(me, ctx, hcfg, "sky")
	ST.target = target
	if target == nil then return end
	if combat.is_unit_busy(me) then return end

	local now = ctx.now
	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
	local can_spell = combat.can_cast_spells(me)
	local bkb_on = combat.is_bkb(target)
	local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
		or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
	local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

	local ab_q = NPC.GetAbility(me, K.Q)
	local ab_ql = NPC.GetAbility(me, K.Q_LEG)
	local ab_w = NPC.GetAbility(me, K.W)
	local ab_e = NPC.GetAbility(me, K.E)
	local ab_el = NPC.GetAbility(me, K.E_LEG)
	local ab_r = NPC.GetAbility(me, K.R)
	local ab_rl = NPC.GetAbility(me, K.R_LEG)
	local ab_scp = NPC.GetAbility(me, K.SCEPTER)

	if can_spell then
		if combat.is_ability_enabled(hcfg, K.SCEPTER) and combat.ability_ready(me, ab_scp, mana) and not combat.is_guarded(me, ab_scp, now)
			and dist <= 650 and hp_pct <= (hcfg.scepter_hp or 75) then
			if orders.cast_no_target(me, ab_scp, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_sky_scp") then
				combat.guard_cast(me, ab_scp, now, 0.30)
				return
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q_LEG) and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now)
			and dist <= 1100 then
			if orders.cast_no_target(me, ab_ql, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_sky_ql") then
				combat.guard_cast(me, ab_ql, now, 0.30)
				return
			end
		end
	end

	if not bkb_on and linken_ready and hcfg.break_linken and not has_reflect and not untargetable then
		if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
	end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 450,
	}) then
		return
	end

	if can_spell and not bkb_on then
		if combat.is_ability_enabled(hcfg, K.E) and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local e_rng = combat.cast_range(ab_e, 750) + bonus + hull
			if dist <= e_rng then
				local cp = Ability.GetCastPoint(ab_e, true) or 0.1
				if orders.cast_target(me, ab_e, target, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.03, 0.05, false, "x6_sky_e") then
					combat.guard_cast(me, ab_e, now, 0.25)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.E_LEG) and combat.ability_ready(me, ab_el, mana) and not combat.is_guarded(me, ab_el, now) then
			local el_rng = combat.cast_range(ab_el, 750) + bonus
			if dist <= el_rng then
				local pred = combat.predict_pos(target, 0.12 + (ctx.ping or 0))
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, el_rng)
				if orders.cast_position(me, ab_el, pos, orders.PRIO.COMBO, 0.04, 0.05, false, "x6_sky_el") then
					combat.guard_cast(me, ab_el, now, 0.25)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now)
			and dist <= 1550 then
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_sky_w") then
				combat.guard_cast(me, ab_w, now, 0.25)
				return
			end
		end

		if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 1200) + bonus
			local ok_cc = not hcfg.flare_only_cc or combat.is_disabled(target) or (NPC.GetMoveSpeed(target) or 350) <= 260
			if ok_cc and dist <= r_rng then
				local lead = combat.is_disabled(target) and 0.05 or (0.28 + (ctx.ping or 0))
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, 0.14 + (ctx.ping or 0), 0.06, false, "x6_sky_r") then
					combat.guard_cast(me, ab_r, now, 0.30)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.R_LEG) and NPC.HasModifier(me, K.MOD_FLARE_LEG)
			and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local rl_rng = combat.cast_range(ab_rl, 1400) + bonus
			if dist <= rl_rng then
				local pred = combat.predict_pos(target, 0.20 + (ctx.ping or 0))
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, rl_rng)
				if orders.cast_position(me, ab_rl, pos, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sky_rl") then
					combat.guard_cast(me, ab_rl, now, 0.25)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q) and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 875) + bonus + hull
			if dist <= q_rng then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.1
				if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.03, 0.05, false, "x6_sky_q") then
					combat.guard_cast(me, ab_q, now, 0.18)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.skywrath_mage
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Skywrath")
end

function M.on_deactivate()
	combat.release_target("sky")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
