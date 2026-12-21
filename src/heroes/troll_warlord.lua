local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "troll_warlord_berserkers_rage_custom",
	W_RNG = "troll_warlord_whirling_axes_ranged_custom",
	W_MEL = "troll_warlord_whirling_axes_melee_custom",
	R = "troll_warlord_battle_trance_custom",
	RAMP = "troll_warlord_rampage_custom",
	MOD_MELEE = "modifier_troll_warlord_berserkers_rage_custom",
	MOD_ULT = "modifier_troll_warlord_battle_trance_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.troll_warlord
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("troll")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "troll")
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
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local ping = ctx.ping or 0

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not NPC.HasModifier(me, K.MOD_ULT)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now)
			and hp_pct <= (hcfg.ult_hp or 35) and dist <= 850 then
			if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_tw_r") then
				combat.guard_cast(me, ab_r, now, 0.40)
				return
			end
		end

		local ab_rmp = NPC.GetAbility(me, K.RAMP)
		if combat.is_ability_enabled(hcfg, K.RAMP) and not rooted and not bkb_on
			and combat.ability_ready(me, ab_rmp, mana) and not combat.is_guarded(me, ab_rmp, now) and dist <= 850 then
			local cp = Ability.GetCastPoint(ab_rmp, true) or 0.35
			if orders.cast_no_target(me, ab_rmp, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_tw_rmp") then
				combat.guard_cast(me, ab_rmp, now, 0.40)
				return
			end
		end

		local ab_wm = NPC.GetAbility(me, K.W_MEL)
		if ab_wm ~= nil and not Ability.IsHidden(ab_wm) and combat.is_ability_enabled(hcfg, K.W_MEL) and not bkb_on
			and combat.ability_ready(me, ab_wm, mana) and not combat.is_guarded(me, ab_wm, now) and dist <= 430 then
			if orders.cast_no_target(me, ab_wm, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_tw_wm") then
				combat.guard_cast(me, ab_wm, now, 0.30)
				return
			end
		end

		local ab_wr = NPC.GetAbility(me, K.W_RNG)
		if ab_wr ~= nil and not Ability.IsHidden(ab_wr) and combat.is_ability_enabled(hcfg, K.W_RNG) and not bkb_on
			and combat.ability_ready(me, ab_wr, mana) and not combat.is_guarded(me, ab_wr, now) then
			local wr_rng = combat.cast_range(ab_wr, 950) + bonus
			if dist <= wr_rng then
				local cp = Ability.GetCastPoint(ab_wr, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, wr_rng)
				if orders.cast_position(me, ab_wr, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_tw_wr") then
					combat.guard_cast(me, ab_wr, now, 0.35)
					return
				end
			end
		end

		if hcfg.auto_stance then
			local ab_q = NPC.GetAbility(me, K.Q)
			if ab_q ~= nil and Ability.GetLevel(ab_q) > 0 and not combat.is_guarded(me, ab_q, now) then
				local is_melee = Ability.GetToggleState(ab_q) or NPC.HasModifier(me, K.MOD_MELEE)
				if not is_melee and dist <= 290 then
					if orders.toggle(me, ab_q, orders.PRIO.COMBO, 0.04, 0.25, false, "x6_tw_qm") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				elseif is_melee and dist > 420 and dist <= 880 then
					local wr_ready = ab_wr ~= nil and (Ability.GetCooldown(ab_wr) or 0) <= 0.1
					if wr_ready or dist > 540 then
						if orders.toggle(me, ab_q, orders.PRIO.COMBO, 0.04, 0.25, false, "x6_tw_qr") then
							combat.guard_cast(me, ab_q, now, 0.40)
							return
						end
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.troll_warlord
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Troll Warlord")
end

function M.on_deactivate()
	combat.release_target("troll")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
