local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "hoodwink_acorn_shot_custom",
	W = "hoodwink_bushwhack_custom",
	E = "hoodwink_scurry_custom",
	R = "hoodwink_sharpshooter_custom",
	BOOM = "hoodwink_hunters_boomerang_custom",
	DECOY = "hoodwink_decoy_custom",
	MOD_SCURRY = "modifier_hoodwink_scurry_custom_buff",
	MOD_SHARP = "modifier_hoodwink_sharpshooter_custom",
}

local ST = {
	target = nil,
	tree_pos = nil,
	tree_t = 0,
}

local function has_tree_near(pos, radius, now)
	local best_pos = nil
	local best_d = radius + 0.01

	local temp = TempTrees.InRadius(pos, radius)
	if temp ~= nil then
		for i = 1, #temp do
			local tr = temp[i]
			if tr ~= nil then
				local p = Entity.GetAbsOrigin(tr)
				local d = combat.dist2d(pos.x, pos.y, p.x, p.y)
				if d < best_d then
					best_d = d
					best_pos = p
				end
			end
		end
	end

	local trees = Trees.InRadius(pos, radius, true)
	if trees ~= nil then
		for i = 1, #trees do
			local tr = trees[i]
			if tr ~= nil and Tree.IsActive(tr) then
				local p = Entity.GetAbsOrigin(tr)
				local d = combat.dist2d(pos.x, pos.y, p.x, p.y)
				if d < best_d then
					best_d = d
					best_pos = p
				end
			end
		end
	end

	if ST.tree_pos ~= nil and (now - ST.tree_t) <= 2.2 then
		local d = combat.dist2d(pos.x, pos.y, ST.tree_pos.x, ST.tree_pos.y)
		if d < best_d then
			best_pos = ST.tree_pos
		end
	end

	if best_pos ~= nil then
		return true, best_pos
	end
	return false, nil
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.tree_pos = nil
		return
	end

	local hcfg = cfg.v.heroes.hoodwink
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("hw")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if NPC.HasModifier(me, K.MOD_SHARP) or combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "hw")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 500,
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
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if not NPC.HasModifier(me, K.MOD_SCURRY) and dist <= 1150 then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_hw_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 1100) + bonus
			local w_rad = combat.special(ab_w, "trap_radius", 265)
			local w_spd = combat.special(ab_w, "projectile_speed", 1200)
			if dist <= w_rng then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.2
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.55, cp + (dist / math.max(400, w_spd)) + ping)
				local pred = combat.predict_pos(target, lead)
				local search_r = math.max(120, w_rad * 2 - 45)
				local near_tree, t_pos = has_tree_near(pred, search_r, now)
				if near_tree or not hcfg.w_only_near_tree then
					local cx, cy = pred.x, pred.y
					if t_pos ~= nil and combat.dist2d(pred.x, pred.y, t_pos.x, t_pos.y) > math.max(60, w_rad - 30) then
						cx = (pred.x + t_pos.x) * 0.5
						cy = (pred.y + t_pos.y) * 0.5
					end
					local pos = combat.clamp_pos(ux, uy, uz, cx, cy, pred.z, w_rng)
					if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_hw_w") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 750) + bonus
			if dist <= q_rng then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.22)
				local px, py = pred.x, pred.y
				local d_pred = combat.dist2d(ux, uy, px, py)
				if d_pred > 1 then
					local inv = 1 / d_pred
					px = px + (px - ux) * inv * 55
					py = py + (py - uy) * inv * 55
				end
				local pos = combat.clamp_pos(ux, uy, uz, px, py, pred.z, q_rng)
				if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_hw_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					ST.tree_pos = pos
					ST.tree_t = now
					return
				end
			end
		end

		local ab_bm = NPC.GetAbility(me, K.BOOM)
		if combat.is_ability_enabled(hcfg, K.BOOM) and not bkb_on and combat.ability_ready(me, ab_bm, mana) and not combat.is_guarded(me, ab_bm, now) then
			local bm_rng = combat.cast_range(ab_bm, 1250) + bonus
			if dist <= bm_rng then
				local cp = Ability.GetCastPoint(ab_bm, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, bm_rng)
				if orders.cast_position(me, ab_bm, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_hw_bm") then
					combat.guard_cast(me, ab_bm, now, 0.35)
					return
				end
			end
		end

		local ab_dc = NPC.GetAbility(me, K.DECOY)
		if combat.is_ability_enabled(hcfg, K.DECOY) and not bkb_on and combat.ability_ready(me, ab_dc, mana) and not combat.is_guarded(me, ab_dc, now) then
			local dc_rng = combat.cast_range(ab_dc, 1500) + bonus
			if dist <= dc_rng then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, dc_rng)
				if orders.cast_position(me, ab_dc, pos, orders.PRIO.COMBO, 0.06, 0.08, false, "x6_hw_dc") then
					combat.guard_cast(me, ab_dc, now, 0.40)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if (not hcfg.ult_only_cc or combat.is_disabled(target)) and dist <= 2100 and dist >= 350 then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.35)
				if orders.cast_position(me, ab_r, pred, orders.PRIO.COMBO, 0.20, 0.10, false, "x6_hw_r") then
					combat.guard_cast(me, ab_r, now, 0.50)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.hoodwink
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Hoodwink")
end

function M.on_deactivate()
	combat.release_target("hw")
	ST.target = nil
	ST.tree_pos = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
