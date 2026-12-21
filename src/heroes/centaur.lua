local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "centaur_hoof_stomp_custom",
	W = "centaur_double_edge_custom",
	W_LEG = "centaur_double_edge_custom_legendary",
	R = "centaur_stampede_custom",
	R_LEG = "centaur_stampede_custom_legendary",
	MOD_STAMP = "modifier_centaur_stampede_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.centaur
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("cent")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "cent")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 120,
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
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana)
			and not combat.is_guarded(me, ab_q, now) and dist <= 340 then
			if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ct_q") then
				combat.guard_cast(me, ab_q, now, 0.35)
				return
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and hp_pct >= (hcfg.edge_min_hp or 20)
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 200) + bonus + hull
			if dist <= w_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.25
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ct_w") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on and combat.ability_ready(me, ab_wl, mana)
			and not combat.is_guarded(me, ab_wl, now) and dist <= 450 then
			if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ct_wl") then
				combat.guard_cast(me, ab_wl, now, 0.35)
				return
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not NPC.HasModifier(me, K.MOD_STAMP)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) and dist <= 950 then
			if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ct_r") then
				combat.guard_cast(me, ab_r, now, 0.40)
				return
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana)
			and not combat.is_guarded(me, ab_rl, now) and dist <= 1150 then
			local pred = combat.predict_pos(target, 0.25)
			if orders.cast_vector_pos(ctx.me_player, me, ab_rl, Vector(ux, uy, uz), pred, orders.PRIO.COMBO, 0.24 + ping, 0.10, false, "x6_ct_rl") then
				combat.guard_cast(me, ab_rl, now, 0.45)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.centaur
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Centaur Warrunner")
end

function M.on_deactivate()
	combat.release_target("cent")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
