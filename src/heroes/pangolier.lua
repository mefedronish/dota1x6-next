local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "pangolier_swashbuckle_custom",
	W = "pangolier_shield_crash_custom",
	E_LEG = "pangolier_heartpiercer_custom",
	R = "pangolier_gyroshell_custom",
	R_LEG = "pangolier_gyroshell_custom_legendary",
	MOD_GYRO = "modifier_pangolier_gyroshell_custom",
	MOD_ROLL = "modifier_pangolier_rollup_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.pangolier
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("pango")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	combat.mark_combo_active(now)

	if NPC.HasModifier(me, K.MOD_ROLL) then return end

	if NPC.HasModifier(me, K.MOD_GYRO) then
		local g_tgt = combat.acquire_target(me, ctx, hcfg, "pango")
		ST.target = g_tgt
		if g_tgt == nil then return end
		local dist = combat.unit_dist(me, g_tgt)
		if combat.can_cast_spells(me) then
			local ab_w = NPC.GetAbility(me, K.W)
			if combat.is_ability_enabled(hcfg, K.W) and not combat.is_bkb(g_tgt)
				and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) and dist <= 450 then
				if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pg_wg") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
			local ab_rl = NPC.GetAbility(me, K.R_LEG)
			if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana)
				and not combat.is_guarded(me, ab_rl, now) and dist <= 500 then
				if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pg_rl") then
					combat.guard_cast(me, ab_rl, now, 0.35)
					return
				end
			end
		end
		orders.move(me, combat.predict_pos(g_tgt, 0.25), orders.PRIO.COMBO, 0.05, 0.08, false, "x6_pg_roll")
		return
	end

	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "pango")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 180,
	}) then
		return
	end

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
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and combat.ability_ready(me, ab_w, mana)
			and not combat.is_guarded(me, ab_w, now) and dist <= 460 then
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pg_w") then
				combat.guard_cast(me, ab_w, now, 0.35)
				return
			end
		end

		local ab_el = NPC.GetAbility(me, K.E_LEG)
		if combat.is_ability_enabled(hcfg, K.E_LEG) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_el, mana) and not combat.is_guarded(me, ab_el, now) then
			local el_rng = combat.cast_range(ab_el, 600) + bonus + hull
			if dist <= el_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_el) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_el, true) or 0.15
					if orders.cast_target(me, ab_el, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_pg_el") then
						combat.guard_cast(me, ab_el, now, 0.35)
						return
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not rooted and combat.ability_ready(me, ab_q, mana)
			and not combat.is_guarded(me, ab_q, now) then
			local q_dash = combat.special(ab_q, "dash_range", 650) + bonus
			local slash_rng = combat.special(ab_q, "range", 850)
			if dist <= q_dash + slash_rng - 120 then
				local dash_spd = math.max(500, combat.special(ab_q, "dash_speed", 2000))
				local cp = Ability.GetCastPoint(ab_q, true) or 0.15
				local est_dash = (dist <= 450) and 220 or math.min(q_dash, math.max(0, dist - 220))
				local t_hit = 0.055 + cp + (est_dash / dash_spd) + 0.12 + ping
				local moving = NPC.IsRunning(target) and not combat.is_disabled(target)
				local pred = moving and combat.predict_pos(target, math.min(0.85, t_hit)) or combat.predict_pos(target, 0.04)
				local start_pos, dir_pos
				if moving then
					local _, yaw = Entity.GetRotationPYR(target)
					local rad = math.rad(yaw or 0)
					local fx, fy = math.cos(rad), math.sin(rad)
					local ax, ay = pred.x + fx * 240, pred.y + fy * 240
					if combat.dist2d(ux, uy, ax, ay) <= q_dash then
						start_pos = Vector(ax, ay, pred.z)
						dir_pos = Vector(ax - fx * 350, ay - fy * 350, pred.z)
					else
						local pd = math.max(1, combat.dist2d(ux, uy, pred.x, pred.y))
						local sx = pred.x - (pred.x - ux) / pd * 240
						local sy = pred.y - (pred.y - uy) / pd * 240
						start_pos = combat.clamp_pos(ux, uy, uz, sx, sy, pred.z, q_dash)
						local lx, ly = pred.x + fx * 150, pred.y + fy * 150
						local ld = combat.dist2d(start_pos.x, start_pos.y, lx, ly)
						local linv = 1 / math.max(1, ld)
						dir_pos = Vector(start_pos.x + (lx - start_pos.x) * linv * 350, start_pos.y + (ly - start_pos.y) * linv * 350, start_pos.z)
					end
				else
					if dist <= 420 and dist >= 80 then
						start_pos = Vector(ux, uy, uz)
					elseif dist < 80 then
						local pd = combat.dist2d(ux, uy, pred.x, pred.y)
						if pd >= 1 then
							local inv = 1 / pd
							start_pos = Vector(ux - (pred.x - ux) * inv * 180, uy - (pred.y - uy) * inv * 180, uz)
						else
							start_pos = Vector(ux + 180, uy, uz)
						end
					else
						local pd = math.max(1, combat.dist2d(ux, uy, pred.x, pred.y))
						local sx = pred.x - (pred.x - ux) / pd * 240
						local sy = pred.y - (pred.y - uy) / pd * 240
						start_pos = combat.clamp_pos(ux, uy, uz, sx, sy, pred.z, q_dash)
					end
					local sd = combat.dist2d(start_pos.x, start_pos.y, pred.x, pred.y)
					local sinv = 1 / math.max(1, sd)
					dir_pos = Vector(start_pos.x + (pred.x - start_pos.x) * sinv * 350, start_pos.y + (pred.y - start_pos.y) * sinv * 350, start_pos.z)
				end
				if orders.cast_vector_pos(ctx.me_player, me, ab_q, start_pos, dir_pos, orders.PRIO.COMBO, cp + 0.15 + ping, 0.10, false, "x6_pg_q") then
					combat.guard_cast(me, ab_q, now, 0.45)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and not rooted
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if dist <= 700 and (not hcfg.ult_only_cc or combat.is_disabled(target) or dist <= 450) then
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.20, 0.12, false, "x6_pg_r") then
					combat.guard_cast(me, ab_r, now, 0.60)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.pangolier
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Pangolier")
end

function M.on_deactivate()
	combat.release_target("pango")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
