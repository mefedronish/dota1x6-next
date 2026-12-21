local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "ember_spirit_searing_chains_custom",
	W = "ember_spirit_sleight_of_fist_custom",
	E = "ember_spirit_flame_guard_custom",
	R = "ember_spirit_fire_remnant_custom",
	ACT = "ember_spirit_activate_fire_remnant_custom",
	SCEPTER = "ember_spirit_fire_remnant_custom_scepter_ability",
	BURST = "ember_spirit_fire_remnant_burst",
	MOD_SLEIGHT = "modifier_ember_spirit_sleight_of_fist_custom_caster",
	MOD_GUARD = "modifier_ember_spirit_flame_guard_custom",
	MOD_ACT = "modifier_ember_spirit_activate_fire_remnant_custom_caster",
}

local ST = {
	target = nil,
	rem_pos = nil,
	rem_t = 0,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.rem_pos = nil
		ST.rem_t = 0
		return
	end

	local hcfg = cfg.v.heroes.ember_spirit
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("ember")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	combat.mark_combo_active(now)

	if NPC.HasModifier(me, K.MOD_SLEIGHT) then
		local sl_tgt = ST.target or combat.acquire_target(me, ctx, hcfg, "ember")
		if sl_tgt ~= nil and Entity.IsAlive(sl_tgt) and not combat.is_bkb(sl_tgt) and combat.is_ability_enabled(hcfg, K.Q) then
			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rad = combat.special(ab_q, "radius", 400)
				if combat.unit_dist(me, sl_tgt) <= q_rad then
					if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.06, false, "x6_em_qsl") then
						combat.guard_cast(me, ab_q, now, 0.35)
					end
				end
			end
		end
		return
	end

	if NPC.HasModifier(me, K.MOD_ACT) or combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "ember")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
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
		local bkb_on = combat.is_bkb(target)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if not NPC.HasModifier(me, K.MOD_GUARD) and dist <= 650 then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_em_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rad = combat.special(ab_q, "radius", 400) - 10
			if dist <= q_rad then
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_em_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not rooted and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 650) + bonus
			local w_rad = combat.special(ab_w, "radius", 350)
			if dist <= w_rng + w_rad - 40 then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.03 or 0.08)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
				if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, 0.06, 0.08, false, "x6_em_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end

		if hcfg.use_remnant_combo and not rooted and ST.rem_pos ~= nil then
			local age = now - ST.rem_t
			if age > 6.0 then
				ST.rem_pos = nil
			elseif age >= 0.25 then
				local ab_act = NPC.GetAbility(me, K.ACT)
				if ab_act ~= nil and combat.ability_ready(me, ab_act, mana) and not combat.is_guarded(me, ab_act, now) then
					if orders.cast_position(me, ab_act, ST.rem_pos, orders.PRIO.COMBO, 0.22 + ping, 0.10, false, "x6_em_act") then
						combat.guard_cast(me, ab_act, now, 0.45)
						ST.rem_pos = nil
						return
					end
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if hcfg.use_remnant_combo and combat.is_ability_enabled(hcfg, K.R) and not bkb_on
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local charges = Ability.GetCurrentCharges(ab_r) or 0
			local r_rng = combat.cast_range(ab_r, 1400) + bonus
			if charges > (hcfg.remnant_reserve or 1) and dist <= r_rng then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, 0.06, 0.10, false, "x6_em_r") then
					combat.guard_cast(me, ab_r, now, 0.40)
					ST.rem_pos = pos
					ST.rem_t = now
					return
				end
			end
		end

		local ab_scp = NPC.GetAbility(me, K.SCEPTER)
		if combat.is_ability_enabled(hcfg, K.SCEPTER) and not bkb_on and combat.ability_ready(me, ab_scp, mana) and not combat.is_guarded(me, ab_scp, now) then
			if dist <= 1350 then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 1350 + bonus)
				if orders.cast_position(me, ab_scp, pos, orders.PRIO.COMBO, 0.06, 0.10, false, "x6_em_scp") then
					combat.guard_cast(me, ab_scp, now, 0.40)
					ST.rem_pos = pos
					ST.rem_t = now
					return
				end
			end
		end

		local ab_br = NPC.GetAbility(me, K.BURST)
		if combat.is_ability_enabled(hcfg, K.BURST) and not bkb_on and combat.ability_ready(me, ab_br, mana) and not combat.is_guarded(me, ab_br, now) then
			if dist <= 850 + bonus then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 850 + bonus)
				if orders.cast_position(me, ab_br, pos, orders.PRIO.COMBO, 0.20, 0.10, false, "x6_em_br") then
					combat.guard_cast(me, ab_br, now, 0.50)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.ember_spirit
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Ember Spirit")
end

function M.on_deactivate()
	combat.release_target("ember")
	ST.target = nil
	ST.rem_pos = nil
	ST.rem_t = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
