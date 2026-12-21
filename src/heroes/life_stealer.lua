local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "life_stealer_rage_custom",
	Q_LEG = "life_stealer_unfettered_custom",
	W = "life_stealer_open_wounds_custom",
	W_LEG = "life_stealer_open_wounds_custom_legendary",
	CONSUME = "life_stealer_consume_custom",
	MOD_RAGE = "modifier_life_stealer_rage_custom",
	MOD_INFEST = "modifier_life_stealer_infest_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.life_stealer
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("naix")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)

	if NPC.HasModifier(me, K.MOD_INFEST) then
		local i_tgt = combat.acquire_target(me, ctx, hcfg, "naix")
		ST.target = i_tgt
		if i_tgt ~= nil and combat.unit_dist(me, i_tgt) <= 650 then
			local ab_con = NPC.GetAbility(me, K.CONSUME)
			if ab_con ~= nil and not Ability.IsHidden(ab_con) and not combat.is_guarded(me, ab_con, now) then
				if orders.cast_no_target(me, ab_con, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ls_con") then
					combat.guard_cast(me, ab_con, now, 0.35)
				end
			end
		end
		return
	end

	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "naix")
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
		local ux, uy = Entity.GetAbsOriginXYZ(me)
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

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not NPC.HasModifier(me, K.MOD_RAGE)
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			if dist <= 650 and hp_pct <= (hcfg.rage_hp or 90) then
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_naix_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 500) + bonus + hull
			if dist <= w_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.2
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_naix_w") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on
			and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) and dist <= 500 then
			local cp = Ability.GetCastPoint(ab_wl, true) or 0.2
			if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_naix_wl") then
				combat.guard_cast(me, ab_wl, now, 0.35)
				return
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not rooted and not bkb_on
			and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			local ql_rng = combat.cast_range(ab_ql, 800) + bonus + hull
			if dist <= ql_rng then
				local cp = Ability.GetCastPoint(ab_ql, true) or 0.1
				if orders.cast_target(me, ab_ql, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_naix_ql") then
					combat.guard_cast(me, ab_ql, now, 0.40)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.life_stealer
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Lifestealer")
end

function M.on_deactivate()
	combat.release_target("naix")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
