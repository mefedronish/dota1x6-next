local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "drow_ranger_frost_arrows_custom",
	W = "drow_ranger_wave_of_silence_custom",
	W_LEG = "drow_ranger_wave_of_silence_custom_blink",
	E = "drow_ranger_multishot_custom",
	SHARD = "drow_ranger_glacier_custom",
	MOD_MULTI = "modifier_drow_ranger_multishot_custom",
}

local ST = {
	target = nil,
	frost_auto_on = false,
	multi_hold_until = 0,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.frost_auto_on = false
		return
	end

	local hcfg = cfg.v.heroes.drow_ranger
	local me = ctx.me
	local now = ctx.now
	local ab_q = NPC.GetAbility(me, K.Q)

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("drow")
			ST.target = nil
		end
		if hcfg.enabled and hcfg.auto_frost and ST.frost_auto_on and ab_q ~= nil then
			if not Ability.GetAutoCastState(ab_q) then
				ST.frost_auto_on = false
			elseif not combat.is_guarded(me, ab_q, now) then
				if orders.toggle_mod(me, ab_q, orders.PRIO.UTILITY, 0.04, 0.25, false, "x6_dr_q_off") then
					combat.guard_cast(me, ab_q, now, 0.50)
					ST.frost_auto_on = false
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)
	local ab_e_chk = NPC.GetAbility(me, K.E)
	if now < ST.multi_hold_until or NPC.HasModifier(me, K.MOD_MULTI) or (ab_e_chk ~= nil and (Ability.IsInAbilityPhase(ab_e_chk) or Ability.IsChannelling(ab_e_chk))) or combat.is_unit_busy(me) then
		return
	end

	local target = combat.acquire_target(me, ctx, hcfg, "drow")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 500,
	}) then
		return
	end

	local mana = NPC.GetMana(me) or 0
	local max_mana = math.max(1, NPC.GetMaxMana(me) or 1)
	local mana_pct = (mana / max_mana) * 100
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local bkb_on = combat.is_bkb(target)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local ping = ctx.ping or 0

		if hcfg.auto_frost and combat.is_ability_enabled(hcfg, K.Q) and ab_q ~= nil and Ability.GetLevel(ab_q) > 0
			and not Ability.GetAutoCastState(ab_q) and mana_pct >= 12 and not combat.is_guarded(me, ab_q, now) then
			if orders.toggle_mod(me, ab_q, orders.PRIO.COMBO, 0.04, 0.25, false, "x6_dr_q_on") then
				combat.guard_cast(me, ab_q, now, 0.50)
				ST.frost_auto_on = true
				return
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not rooted and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) then
			if dist <= 350 and dist > 1 then
				local inv = 1 / dist
				local bx = ux + (ux - tx) * inv * 450
				local by = uy + (uy - ty) * inv * 450
				if orders.cast_position(me, ab_wl, Vector(bx, by, uz), orders.PRIO.COMBO, 0.08, 0.08, false, "x6_dr_wl") then
					combat.guard_cast(me, ab_wl, now, 0.40)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 900) + bonus
			if dist <= w_rng and (not NPC.IsSilenced(target) or dist <= 450) then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.25
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.40, cp + (dist / 2000) + ping)
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
				if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_dr_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end

		local atk_rng = (NPC.GetAttackRange(me) or 625) + (NPC.GetAttackRangeBonus(me) or 0)
		local ab_e = ab_e_chk
		local e_ready = combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now)
		if e_ready and dist > atk_rng then
			local e_rng = atk_rng * 1.65
			local min_d = hcfg.multishot_min_dist or 300
			if dist <= e_rng and (dist >= min_d or combat.is_disabled(target)) then
				local lead = combat.is_disabled(target) and 0.04 or 0.14
				local pred = combat.predict_pos(target, lead)
				local cast_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 240)
				if orders.cast_position(me, ab_e, cast_pos, orders.PRIO.COMBO, 0.45, 0.04, false, "x6_dr_e") then
					ST.multi_hold_until = now + 0.45 + ping
					combat.guard_cast(me, ab_e, now, 0.70)
				end
				return
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and not rooted and combat.ability_ready(me, ab_sh, mana) and not combat.is_guarded(me, ab_sh, now) then
			if dist <= (hcfg.glacier_dist or 650) then
				local gx, gy = ux, uy
				if dist > 40 then
					local inv = 1 / dist
					gx = ux + (tx - ux) * inv * 80
					gy = uy + (ty - uy) * inv * 80
				end
				if orders.cast_position(me, ab_sh, Vector(gx, gy, uz), orders.PRIO.COMBO, 0.20, 0.08, false, "x6_dr_sh") then
					combat.guard_cast(me, ab_sh, now, 0.40)
					return
				end
			end
		end

		if e_ready then
			local e_rng = atk_rng * 1.65
			local min_d = hcfg.multishot_min_dist or 300
			if dist <= e_rng and (dist >= min_d or combat.is_disabled(target)) then
				local lead = combat.is_disabled(target) and 0.04 or 0.14
				local pred = combat.predict_pos(target, lead)
				local cast_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 240)
				if orders.cast_position(me, ab_e, cast_pos, orders.PRIO.COMBO, 0.45, 0.04, false, "x6_dr_e") then
					ST.multi_hold_until = now + 0.45 + ping
					combat.guard_cast(me, ab_e, now, 0.70)
				end
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.drow_ranger
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Drow Ranger")
end

function M.on_deactivate()
	combat.release_target("drow")
	ST.target = nil
	ST.frost_auto_on = false
	ST.multi_hold_until = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
