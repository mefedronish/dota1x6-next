local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "mars_spear_custom",
	W = "mars_gods_rebuke_custom",
	R = "mars_arena_of_blood_custom",
	AVATAR = "mars_avatar_custom",
	REVENGE = "mars_revenge_custom",
	WALL = "mars_wall_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.mars
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("mars")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0

	if can_spell and combat.is_ability_enabled(hcfg, K.Q) then
		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.special(ab_q, "spear_range", 1000) + bonus
			local q_spd = combat.special(ab_q, "spear_speed", 1400)
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, q_rng)
			if b_tgt ~= nil then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.25
				local bd = combat.unit_dist(me, b_tgt)
				local total_d = cp + (bd / math.max(500, q_spd)) + ping
				if b_rem <= total_d + 0.08 and b_rem >= total_d - 0.30 then
					if orders.cast_position(me, ab_q, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mr_qb") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "mars")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 160,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local bkb_on = combat.is_bkb(target)

		local ab_av = NPC.GetAbility(me, K.AVATAR)
		if combat.is_ability_enabled(hcfg, K.AVATAR) and combat.ability_ready(me, ab_av, mana) and not combat.is_guarded(me, ab_av, now) then
			if dist <= 750 then
				if orders.cast_no_target(me, ab_av, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_mr_av") then
					combat.guard_cast(me, ab_av, now, 0.35)
					return
				end
			end
		end

		local ab_rv = NPC.GetAbility(me, K.REVENGE)
		if combat.is_ability_enabled(hcfg, K.REVENGE) and combat.ability_ready(me, ab_rv, mana) and not combat.is_guarded(me, ab_rv, now) then
			if dist <= 650 then
				local cp = Ability.GetCastPoint(ab_rv, true) or 0.3
				if orders.cast_no_target(me, ab_rv, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mr_rv") then
					combat.guard_cast(me, ab_rv, now, 0.40)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		local r_rng = (ab_r ~= nil and combat.cast_range(ab_r, 400) or 400) + bonus
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if dist <= r_rng + 220 then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mr_r") then
					combat.guard_cast(me, ab_r, now, 0.45)
					return
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.WALL)
		if combat.is_ability_enabled(hcfg, K.WALL) and not bkb_on and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) then
			if dist <= 950 then
				local cp = Ability.GetCastPoint(ab_wl, true) or 0.1
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
				local wx, wy = pred.x, pred.y
				local pd = combat.dist2d(ux, uy, wx, wy)
				if pd > 1 then
					local inv = 1 / pd
					wx = wx + (wx - ux) * inv * 180
					wy = wy + (wy - uy) * inv * 180
				end
				local pos = combat.clamp_pos(ux, uy, uz, wx, wy, pred.z, 1000 + bonus)
				if orders.cast_position(me, ab_wl, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mr_wl") then
					combat.guard_cast(me, ab_wl, now, 0.40)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local r_waiting = hcfg.spear_after_arena and combat.is_ability_enabled(hcfg, K.R)
				and combat.ability_ready(me, ab_r, mana) and dist <= r_rng + 220
			if not r_waiting then
				local q_rng = combat.special(ab_q, "spear_range", 1000) + bonus
				local q_spd = combat.special(ab_q, "spear_speed", 1400)
				if dist <= q_rng then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.25
					local lead = combat.is_disabled(target) and 0.04 or math.min(0.65, cp + (dist / math.max(500, q_spd)) + ping)
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mr_q") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			if dist <= 570 then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.15)
				if orders.cast_position(me, ab_w, pred, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mr_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.mars
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Mars")
end

function M.on_deactivate()
	combat.release_target("mars")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
