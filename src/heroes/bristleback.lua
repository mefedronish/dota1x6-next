local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "bristleback_viscous_nasal_goo_custom",
	W = "bristleback_quill_spray_custom",
	W_LEG = "bristleback_quill_spray_custom_legendary",
	SHARD = "bristleback_hairball_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.bristleback
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("bb")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "bb")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 170,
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
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local _, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana)
			and not combat.is_guarded(me, ab_w, now) and dist <= 640 then
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_bb_w") then
				combat.guard_cast(me, ab_w, now, 0.25)
				return
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.special(ab_q, "cast_range", combat.cast_range(ab_q, 650)) + bonus + hull
			if dist <= q_rng then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bb_q") then
					combat.guard_cast(me, ab_q, now, 0.30)
					return
				end
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and not bkb_on
			and combat.ability_ready(me, ab_sh, mana) and not combat.is_guarded(me, ab_sh, now) then
			local sh_rng = combat.cast_range(ab_sh, 750) + bonus
			if dist <= sh_rng then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, sh_rng)
				if orders.cast_position(me, ab_sh, pos, orders.PRIO.COMBO, 0.12 + ping, 0.08, false, "x6_bb_sh") then
					combat.guard_cast(me, ab_sh, now, 0.35)
					return
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and combat.ability_ready(me, ab_wl, mana)
			and not combat.is_guarded(me, ab_wl, now) then
			if dist <= 800 + bonus then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 800 + bonus)
				if orders.cast_position(me, ab_wl, pos, orders.PRIO.COMBO, 0.08 + ping, 0.08, false, "x6_bb_wl") then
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
	local hcfg = cfg.v.heroes.bristleback
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Bristleback")
end

function M.on_deactivate()
	combat.release_target("bb")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
