local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "bloodseeker_bloodrage_custom",
	W = "bloodseeker_blood_bath_custom",
	E = "bloodseeker_thirst_custom",
	MIST = "bloodseeker_blood_mist_custom",
	R = "bloodseeker_rupture_custom",
	R_RECAST = "bloodseeker_rupture_custom_recast",
	R_LEG = "bloodseeker_rupture_custom_legendary",
	MOD_RAGE = "modifier_bloodseeker_bloodrage_custom",
	MOD_MIST = "modifier_bloodseeker_blood_mist_custom",
	MOD_RUPTURE = "modifier_bloodseeker_rupture_custom",
}

local ST = {
	target = nil,
	mist_auto_on = false,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.mist_auto_on = false
		return
	end

	local hcfg = cfg.v.heroes.bloodseeker
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
	local ab_mist = NPC.GetAbility(me, K.MIST)

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("bs")
			ST.target = nil
		end
		if hcfg.enabled and hcfg.auto_mist_off and ST.mist_auto_on and ab_mist ~= nil then
			local mist_on = Ability.GetToggleState(ab_mist) or NPC.HasModifier(me, K.MOD_MIST)
			if not mist_on then
				ST.mist_auto_on = false
			else
				local mist_rad = combat.special(ab_mist, "radius", 450) + 180
				local any_near = false
				local enemies = ctx.enemies
				for i = 1, #enemies do
					local e = enemies[i]
					if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not combat.is_bkb(e)
						and combat.unit_dist(me, e) <= mist_rad then
						any_near = true
						break
					end
				end
				if (not any_near or hp_pct < (hcfg.mist_min_hp or 35)) and not combat.is_guarded(me, ab_mist, now) then
					if orders.toggle(me, ab_mist, orders.PRIO.UTILITY, 0.08, 0.25, false, "x6_bs_m_off") then
						combat.guard_cast(me, ab_mist, now, 0.40)
						ST.mist_auto_on = false
					end
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	if ST.mist_auto_on and ab_mist ~= nil and hp_pct < (hcfg.mist_min_hp or 35) then
		local mist_on = Ability.GetToggleState(ab_mist) or NPC.HasModifier(me, K.MOD_MIST)
		if mist_on and not combat.is_guarded(me, ab_mist, now) then
			if orders.toggle(me, ab_mist, orders.PRIO.COMBO, 0.04, 0.10, false, "x6_bs_m_low") then
				combat.guard_cast(me, ab_mist, now, 0.35)
				ST.mist_auto_on = false
				return
			end
		end
	end

	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0

	if can_spell and combat.is_ability_enabled(hcfg, K.W) then
		local ab_w = NPC.GetAbility(me, K.W)
		if combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 1500) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, w_rng)
			if b_tgt ~= nil then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				local delay = combat.special(ab_w, "delay", 2.6)
				local total_d = cp + delay + ping
				if b_rem <= total_d + 0.08 and b_rem >= total_d - 0.50 then
					if orders.cast_position(me, ab_w, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bs_wb") then
						combat.guard_cast(me, ab_w, now, 0.40)
						return
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "bs")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 170,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			if not NPC.HasModifier(me, K.MOD_RAGE) and hp_pct >= (hcfg.rage_min_hp or 25) and dist <= 1100 then
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_bs_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not untargetable and not has_reflect and block_rem <= 0
			and not NPC.HasModifier(target, K.MOD_RUPTURE)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 800) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.4
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bs_r") then
						combat.guard_cast(me, ab_r, now, 0.40)
						return
					end
				end
			end
		end

		local ab_rr = NPC.GetAbility(me, K.R_RECAST)
		if ab_rr ~= nil and not Ability.IsHidden(ab_rr) and combat.is_ability_enabled(hcfg, K.R)
			and combat.ability_ready(me, ab_rr, mana) and not combat.is_guarded(me, ab_rr, now)
			and NPC.HasModifier(target, K.MOD_RUPTURE) then
			if orders.cast_no_target(me, ab_rr, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_bs_rr") then
				combat.guard_cast(me, ab_rr, now, 0.35)
				return
			end
		end

		if combat.is_ability_enabled(hcfg, K.MIST) and not bkb_on and ab_mist ~= nil
			and combat.ability_ready(me, ab_mist, mana) and not combat.is_guarded(me, ab_mist, now)
			and hp_pct >= (hcfg.mist_min_hp or 35) then
			local mist_on = Ability.GetToggleState(ab_mist) or NPC.HasModifier(me, K.MOD_MIST)
			local mist_rad = combat.special(ab_mist, "radius", 450) + 60
			if not mist_on and dist <= mist_rad then
				if orders.toggle(me, ab_mist, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_bs_m_on") then
					combat.guard_cast(me, ab_mist, now, 0.35)
					ST.mist_auto_on = true
					return
				end
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if ab_e ~= nil and not Ability.IsPassive(ab_e, false) and hcfg.use_e_leg ~= false
			and combat.is_ability_enabled(hcfg, K.E) and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local e_rng = combat.cast_range(ab_e, 600) + bonus
			if dist <= e_rng + 120 then
				local cp = Ability.GetCastPoint(ab_e, true) or 0.15
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.25, cp + ping)
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, e_rng)
				if orders.cast_position(me, ab_e, pos, orders.PRIO.COMBO, cp + ping + 0.05, 0.08, false, "x6_bs_el") then
					combat.guard_cast(me, ab_e, now, 0.40)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 1500) + bonus
			if dist <= w_rng then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				local lead = combat.is_disabled(target) and 0.05 or 0.70
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
				if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bs_w") then
					combat.guard_cast(me, ab_w, now, 0.40)
					return
				end
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local rl_rng = combat.cast_range(ab_rl, 950) + bonus + hull
			if dist <= rl_rng then
				if orders.cast_target(me, ab_rl, target, orders.PRIO.COMBO, 0.20, 0.10, false, "x6_bs_rl") then
					combat.guard_cast(me, ab_rl, now, 0.50)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.bloodseeker
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Bloodseeker")
end

function M.on_deactivate()
	combat.release_target("bs")
	ST.target = nil
	ST.mist_auto_on = false
end

function M.on_game_end()
	M.on_deactivate()
end

return M
