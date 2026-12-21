local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "bane_enfeeble_custom",
	W = "bane_brain_sap_custom",
	W_LEG = "bane_brain_sap_custom_legendary",
	E = "bane_nightmare_custom",
	E_LEG = "bane_nightmare_custom_legendary",
	R = "bane_fiends_grip_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.bane
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("bane")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if NPC.IsChannellingAbility(me) or combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "bane")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 240,
	}) then
		return
	end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell then
		local ux, uy = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 900) + bonus + hull
			if dist <= q_rng then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.2
				if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bn_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 625) + bonus + hull
			if dist <= w_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.2
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bn_w") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and combat.ability_ready(me, ab_wl, mana)
			and not combat.is_guarded(me, ab_wl, now) and dist <= 650 then
			if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_bn_wl") then
				combat.guard_cast(me, ab_wl, now, 0.35)
				return
			end
		end

		local ab_el = NPC.GetAbility(me, K.E_LEG)
		if combat.is_ability_enabled(hcfg, K.E_LEG) and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_el, mana) and not combat.is_guarded(me, ab_el, now) then
			local el_rng = combat.cast_range(ab_el, 800) + bonus + hull
			if dist <= el_rng then
				local cp = Ability.GetCastPoint(ab_el, true) or 0.3
				if orders.cast_target(me, ab_el, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bn_el") then
					combat.guard_cast(me, ab_el, now, 0.35)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 625) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.2
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_bn_r") then
						combat.guard_cast(me, ab_r, now, 0.55)
						return
					end
				end
			end
		end

		if hcfg.use_nightmare_combo then
			local ab_e = NPC.GetAbility(me, K.E)
			if combat.is_ability_enabled(hcfg, K.E) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
				and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
				local e_rng = combat.cast_range(ab_e, 600) + bonus + hull
				if dist <= e_rng then
					local cp = Ability.GetCastPoint(ab_e, true) or 0.4
					if orders.cast_target(me, ab_e, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bn_e") then
						combat.guard_cast(me, ab_e, now, 0.40)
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
	local hcfg = cfg.v.heroes.bane
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Bane")
end

function M.on_deactivate()
	combat.release_target("bane")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
