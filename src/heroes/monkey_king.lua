local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "monkey_king_boundless_strike_custom",
	SPRING = "monkey_king_primal_spring_custom",
	R = "monkey_king_wukongs_command_custom",
	MOD_TREE = "modifier_monkey_king_tree_dance_custom",
	MOD_JINGU_BUFF = "modifier_monkey_king_jingu_mastery_custom_buff",
	MOD_JINGU_HIT = "modifier_monkey_king_jingu_mastery_custom_hit",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.monkey_king
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("mk")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "mk")
	ST.target = target
	if target == nil then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local ping = ctx.ping or 0

	if NPC.HasModifier(me, K.MOD_TREE) then
		if can_spell and combat.is_ability_enabled(hcfg, K.SPRING) then
			local ab_sp = NPC.GetAbility(me, K.SPRING)
			if combat.ability_ready(me, ab_sp, mana) and not combat.is_guarded(me, ab_sp, now) then
				local max_dist = combat.special(ab_sp, "max_distance", 750) + bonus
				if dist <= max_dist + 220 then
					local lead = combat.is_disabled(target) and 0.05 or 0.45
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, max_dist)
					if orders.cast_position(me, ab_sp, pos, orders.PRIO.COMBO, 0.25, 0.12, false, "x6_mk_sp") then
						combat.guard_cast(me, ab_sp, now, 0.50)
						return
					end
				end
			end
		end
		return
	end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 160,
	}) then
		return
	end

	if can_spell then
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100
		local bkb_on = combat.is_bkb(target)

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if dist <= 520 and (tgt_hp_pct >= (hcfg.ult_min_hp or 25) or combat.is_disabled(target)) then
				local r_rng = combat.cast_range(ab_r, 550) + bonus
				local cp = Ability.GetCastPoint(ab_r, true) or 0.8
				local lead = combat.is_disabled(target) and 0.04 or 0.25
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_mk_r") then
					combat.guard_cast(me, ab_r, now, 0.60)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 1100) + bonus
			if dist <= q_rng then
				local allow_q = true
				if hcfg.q_wait_jingu then
					local has_jingu = NPC.HasModifier(me, K.MOD_JINGU_BUFF)
					if not has_jingu and dist <= 360 and tgt_hp_pct > 35 and hp_pct > 45 then
						local j_mod = NPC.GetModifier(target, K.MOD_JINGU_HIT)
						local stacks = j_mod ~= nil and (Modifier.GetStackCount(j_mod) or 0) or 0
						if stacks >= 1 or dist <= 260 then
							allow_q = false
						end
					end
				end
				if allow_q then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.4
					local lead = combat.is_disabled(target) and 0.04 or math.min(0.45, cp + ping)
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mk_q") then
						combat.guard_cast(me, ab_q, now, 0.35)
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
	local hcfg = cfg.v.heroes.monkey_king
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Monkey King")
end

function M.on_deactivate()
	combat.release_target("mk")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
