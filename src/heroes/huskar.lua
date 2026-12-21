local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_huskar_inner_fire",
	W = "custom_huskar_burning_spear",
	W_LEG = "custom_huskar_burning_spear_legendary",
	R = "custom_huskar_life_break",
	MOD_LIFE = "modifier_custom_huskar_life_break",
}

local ST = {
	target = nil,
	spear_auto_on = false,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.spear_auto_on = false
		return
	end

	local hcfg = cfg.v.heroes.huskar
	local me = ctx.me
	local now = ctx.now
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
	local ab_w = NPC.GetAbility(me, K.W)

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("huskar")
			ST.target = nil
		end
		if hcfg.enabled and hcfg.auto_spear and ST.spear_auto_on and ab_w ~= nil then
			if not Ability.GetAutoCastState(ab_w) then
				ST.spear_auto_on = false
			elseif not combat.is_guarded(me, ab_w, now) then
				if orders.toggle_mod(me, ab_w, orders.PRIO.UTILITY, 0.04, 0.25, false, "x6_hs_w_off") then
					combat.guard_cast(me, ab_w, now, 0.50)
					ST.spear_auto_on = false
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)
	if NPC.HasModifier(me, K.MOD_LIFE) or combat.is_unit_busy(me) then return end

	if hcfg.auto_spear and ST.spear_auto_on and ab_w ~= nil and hp_pct < (hcfg.spear_min_hp or 18) then
		if Ability.GetAutoCastState(ab_w) and not combat.is_guarded(me, ab_w, now) then
			if orders.toggle_mod(me, ab_w, orders.PRIO.COMBO, 0.04, 0.20, false, "x6_hs_w_low") then
				combat.guard_cast(me, ab_w, now, 0.40)
				ST.spear_auto_on = false
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "huskar")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 260,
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
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		if hcfg.auto_spear and combat.is_ability_enabled(hcfg, K.W) and ab_w ~= nil and Ability.GetLevel(ab_w) > 0
			and not Ability.GetAutoCastState(ab_w) and hp_pct >= (hcfg.spear_min_hp or 18) and not combat.is_guarded(me, ab_w, now) then
			if orders.toggle_mod(me, ab_w, orders.PRIO.COMBO, 0.04, 0.25, false, "x6_hs_w_on") then
				combat.guard_cast(me, ab_w, now, 0.50)
				ST.spear_auto_on = true
				return
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not rooted and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 550) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.3
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_hs_r") then
						combat.guard_cast(me, ab_r, now, 0.45)
						return
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			if dist <= 470 then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.25
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_hs_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) then
			if dist <= 600 then
				local cp = Ability.GetCastPoint(ab_wl, true) or 0.15
				if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_hs_wl") then
					combat.guard_cast(me, ab_wl, now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.huskar
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Huskar")
end

function M.on_deactivate()
	combat.release_target("huskar")
	ST.target = nil
	ST.spear_auto_on = false
end

function M.on_game_end()
	M.on_deactivate()
end

return M
