local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_legion_commander_overwhelming_odds",
	W = "custom_legion_commander_press_the_attack",
	R = "custom_legion_commander_duel",
	SCEPTER = "custom_legion_commander_duel_scepter",
	MOD_PTA = "modifier_press_the_attack_custom_buff",
	MOD_PTA_LEG = "modifier_press_the_attack_custom_legendary",
	MOD_DUEL = "modifier_legion_commander_duel_custom_buff",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.legion_commander
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("lc")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if NPC.HasModifier(me, K.MOD_DUEL) or combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "lc")
	ST.target = target
	if target == nil then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ux, uy = Entity.GetAbsOriginXYZ(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local ping = ctx.ping or 0

	if can_spell and dist <= 1350 then
		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local has_pta = NPC.HasModifier(me, K.MOD_PTA)
			local pta_recast = has_pta and not NPC.HasModifier(me, K.MOD_PTA_LEG) and (Ability.GetManaCost(ab_w) or 0) == 0
			if not has_pta or pta_recast then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.2
				if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_lc_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end

		local ab_scp = NPC.GetAbility(me, K.SCEPTER)
		if combat.is_ability_enabled(hcfg, K.SCEPTER) and combat.ability_ready(me, ab_scp, mana) and not combat.is_guarded(me, ab_scp, now) then
			if dist <= 1200 then
				local cp = Ability.GetCastPoint(ab_scp, true) or 0.3
				if orders.cast_no_target(me, ab_scp, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_lc_scp") then
					combat.guard_cast(me, ab_scp, now, 0.40)
					return
				end
			end
		end
	end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 100,
	}) then
		return
	end

	if can_spell then
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_q = NPC.GetAbility(me, K.Q)
		if hcfg.q_before_duel and combat.is_ability_enabled(hcfg, K.Q) and not bkb_on
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) and dist <= 490 then
			local cp = Ability.GetCastPoint(ab_q, true) or 0.3
			if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_lc_q") then
				combat.guard_cast(me, ab_q, now, 0.35)
				return
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 275) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.3
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_lc_r") then
						combat.guard_cast(me, ab_r, now, 0.45)
						return
					end
				end
			end
		end

		if not hcfg.q_before_duel and combat.is_ability_enabled(hcfg, K.Q) and not bkb_on
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) and dist <= 490 then
			local r_ready = combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana)
			if not r_ready then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_lc_qf") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.legion_commander
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Legion Commander")
end

function M.on_deactivate()
	combat.release_target("lc")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
