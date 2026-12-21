local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "void_spirit_aether_remnant_custom",
	Q_LEG = "void_spirit_aether_remnant_custom_legendary",
	W = "void_spirit_dissimilate_custom",
	E = "void_spirit_resonant_pulse_custom",
	R = "void_spirit_astral_step_custom",
	R_LEG = "void_spirit_astral_replicant",
	MOD_DISS = "modifier_custom_void_dissimilate",
	MOD_SHARD = "modifier_item_aghanims_shard",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.void_spirit
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("vs")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)

	if NPC.HasModifier(me, K.MOD_DISS) then
		local d_tgt = ST.target or combat.acquire_target(me, ctx, hcfg, "vs")
		if d_tgt ~= nil and Entity.IsAlive(d_tgt) then
			orders.move(me, Entity.GetAbsOrigin(d_tgt), orders.PRIO.COMBO, 0.05, 0.08, false, "x6_vs_waim")
		end
		return
	end

	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "vs")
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

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			if dist <= 850 then
				if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_vs_rl") then
					combat.guard_cast(me, ab_rl, now, 0.35)
					return
				end
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not bkb_on and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if dist <= 480 then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_vs_e") then
					combat.guard_cast(me, ab_e, now, 0.30)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not rooted and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local charges = Ability.GetCurrentCharges(ab_r) or 1
			local r_max = combat.special(ab_r, "max_travel_distance", 900) + bonus
			if charges > (hcfg.step_reserve or 0) and dist <= r_max + 80 then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.22)
				local rx, ry = pred.x, pred.y
				local pd = combat.dist2d(ux, uy, rx, ry)
				if pd > 1 then
					local inv = 1 / pd
					rx = rx + (rx - ux) * inv * 120
					ry = ry + (ry - uy) * inv * 120
				end
				local pos = combat.clamp_pos(ux, uy, uz, rx, ry, pred.z, r_max)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_vs_r") then
					combat.guard_cast(me, ab_r, now, 0.40)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 850) + bonus
			if dist <= q_rng + 180 then
				local has_shard = NPC.HasModifier(me, K.MOD_SHARD)
				local q_spd = combat.special(ab_q, "projectile_speed", 900) + (has_shard and combat.special(ab_q, "shard_speed", 200) or 0)
				local q_delay = has_shard and 0 or combat.special(ab_q, "activation_delay", 0.4)
				local total_t = 0.055 + (dist / math.max(300, q_spd)) + q_delay + ping
				local moving = NPC.IsRunning(target) and not combat.is_disabled(target)
				local pred = moving and combat.predict_pos(target, math.min(0.95, total_t)) or combat.predict_pos(target, 0.04)
				local _, yaw = Entity.GetRotationPYR(target)
				local rad = math.rad(yaw or 0)
				local fx, fy = math.cos(rad), math.sin(rad)
				local ahead = moving and 240 or 220
				local sx, sy = pred.x + fx * ahead, pred.y + fy * ahead
				local start_pos = combat.clamp_pos(ux, uy, uz, sx, sy, pred.z, q_rng)
				local sep = combat.dist2d(start_pos.x, start_pos.y, pred.x, pred.y)
				local dir_pos
				if sep >= 130 then
					local inv = 1 / sep
					dir_pos = Vector(start_pos.x + (pred.x - start_pos.x) * inv * 300, start_pos.y + (pred.y - start_pos.y) * inv * 300, start_pos.z)
				else
					local cd = combat.dist2d(ux, uy, pred.x, pred.y)
					local inv = 1 / math.max(1, cd)
					local bx = pred.x - (pred.x - ux) * inv * 220
					local by = pred.y - (pred.y - uy) * inv * 220
					start_pos = combat.clamp_pos(ux, uy, uz, bx, by, pred.z, q_rng)
					local fd = combat.dist2d(start_pos.x, start_pos.y, pred.x, pred.y)
					if fd >= 10 then
						local finv = 1 / fd
						dir_pos = Vector(start_pos.x + (pred.x - start_pos.x) * finv * 300, start_pos.y + (pred.y - start_pos.y) * finv * 300, start_pos.z)
					else
						dir_pos = Vector(start_pos.x + fx * 300, start_pos.y + fy * 300, start_pos.z)
					end
				end
				if orders.cast_vector_pos(ctx.me_player, me, ab_q, start_pos, dir_pos, orders.PRIO.COMBO, 0.08 + ping, 0.10, false, "x6_vs_q") then
					combat.guard_cast(me, ab_q, now, 0.40)
					return
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not rooted and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			if dist <= 850 then
				if orders.cast_no_target(me, ab_ql, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_vs_ql") then
					combat.guard_cast(me, ab_ql, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not rooted and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			if dist <= 520 then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_vs_w") then
					combat.guard_cast(me, ab_w, now, 0.45)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.void_spirit
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Void Spirit")
end

function M.on_deactivate()
	combat.release_target("vs")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
