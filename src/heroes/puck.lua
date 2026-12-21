local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_puck_illusory_orb",
	Q_LEG = "custom_puck_illusory_barrier",
	JAUNT = "custom_puck_ethereal_jaunt",
	W = "custom_puck_waning_rift",
	R = "custom_puck_dream_coil",
	MOD_PHASE = "modifier_custom_puck_phase_shift",
}

local ST = {
	target = nil,
	orb_x = 0,
	orb_y = 0,
	orb_dx = 0,
	orb_dy = 0,
	orb_t = 0,
	orb_spd = 750,
	orb_max_d = 2000,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.orb_t = 0
		return
	end

	local hcfg = cfg.v.heroes.puck
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("puck")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if NPC.HasModifier(me, K.MOD_PHASE) or combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "puck")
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
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local bkb_on = combat.is_bkb(target)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local ping = ctx.ping or 0

		if hcfg.auto_jaunt and not rooted and ST.orb_t > 0 then
			local elapsed = now - ST.orb_t
			local max_t = (ST.orb_max_d / math.max(300, ST.orb_spd)) + 0.10
			if elapsed > max_t then
				ST.orb_t = 0
			else
				local ab_j = NPC.GetAbility(me, K.JAUNT)
				if ab_j ~= nil and not Ability.IsHidden(ab_j) and Ability.IsCastable(ab_j, mana) and not combat.is_guarded(me, ab_j, now) then
					local ox = ST.orb_x + ST.orb_dx * elapsed * ST.orb_spd
					local oy = ST.orb_y + ST.orb_dy * elapsed * ST.orb_spd
					if combat.dist2d(ox, oy, tx, ty) <= 340 and dist > 420 then
						if orders.cast_no_target(me, ab_j, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pk_j") then
							combat.guard_cast(me, ab_j, now, 0.35)
							ST.orb_t = 0
							return
						end
					end
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 650) + bonus
			if dist <= r_rng + 200 then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.1
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.12)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_pk_r") then
					combat.guard_cast(me, ab_r, now, 0.40)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.special(ab_w, "max_distance", 400) + bonus
			local w_rad = combat.special(ab_w, "radius", 400)
			if dist <= w_rng + w_rad - 60 then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.1
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.03 or 0.08)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
				if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_pk_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_spd = combat.special(ab_q, "orb_speed", 750)
			local q_max = combat.special(ab_q, "max_distance", 2000)
			if dist <= q_max - 150 then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.1
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.85, cp + (dist / math.max(400, q_spd)) + ping)
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_max)
				if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_pk_q") then
					combat.guard_cast(me, ab_q, now, 0.40)
					local d = combat.dist2d(ux, uy, pos.x, pos.y)
					if d > 1 then
						local inv = 1 / d
						ST.orb_x = ux
						ST.orb_y = uy
						ST.orb_dx = (pos.x - ux) * inv
						ST.orb_dy = (pos.y - uy) * inv
						ST.orb_t = now + cp
						ST.orb_spd = q_spd
						ST.orb_max_d = q_max
					end
					return
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			if dist <= 1100 then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.15)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 1100 + bonus)
				if orders.cast_position(me, ab_ql, pos, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pk_ql") then
					combat.guard_cast(me, ab_ql, now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.puck
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Puck")
end

function M.on_deactivate()
	combat.release_target("puck")
	ST.target = nil
	ST.orb_t = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
