local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "skeleton_king_hellfire_blast_custom",
	Q_LEG = "skeleton_king_hellfire_blast_custom_legendary",
	W = "skeleton_king_vampiric_aura_custom",
	R_LEG = "skeleton_king_reincarnation_custom_legendary",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.skeleton_king
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("wk")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "wk")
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
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 525) + bonus + hull
			if dist <= q_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.35
					if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wk_q") then
						combat.guard_cast(me, ab_q, now, 0.35)
						return
					end
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			local ql_rng = combat.cast_range(ab_ql, 800) + bonus + hull
			if dist <= ql_rng then
				local cp = Ability.GetCastPoint(ab_ql, true) or 0.1
				if orders.cast_target(me, ab_ql, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wk_ql") then
					combat.guard_cast(me, ab_ql, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana)
			and not combat.is_guarded(me, ab_w, now) and dist <= 800 then
			local charges = Ability.GetCurrentCharges(ab_w) or 0
			if charges >= (hcfg.min_skel_charges or 2) then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.1
				if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wk_w") then
					combat.guard_cast(me, ab_w, now, 0.40)
					return
				end
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and not bkb_on
			and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) and dist <= 650 then
			if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_wk_rl") then
				combat.guard_cast(me, ab_rl, now, 0.35)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.skeleton_king
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Wraith King")
end

function M.on_deactivate()
	combat.release_target("wk")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
