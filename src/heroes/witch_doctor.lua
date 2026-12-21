local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "witch_doctor_paralyzing_cask_custom",
	W = "witch_doctor_voodoo_restoration_custom",
	E = "witch_doctor_maledict_custom",
	E_LEG = "witch_doctor_maledict_custom_legendary",
	R = "witch_doctor_death_ward_custom",
	R_LEG = "witch_doctor_death_ward_custom_legendary",
	SHARD = "witch_doctor_voodoo_switcheroo_custom",
	SCEPTER = "witch_doctor_scepter_ability_custom",
	MOD_VOODOO = "modifier_witch_doctor_voodoo_restoration_custom",
}

local ST = {
	target = nil,
	voodoo_auto_on = false,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.voodoo_auto_on = false
		return
	end

	local hcfg = cfg.v.heroes.witch_doctor
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local max_mana = math.max(1, NPC.GetMaxMana(me) or 1)
	local mana_pct = (mana / max_mana) * 100
	local ab_w = NPC.GetAbility(me, K.W)

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("wd")
			ST.target = nil
		end
		if hcfg.enabled and hcfg.auto_voodoo_off and ST.voodoo_auto_on and ab_w ~= nil then
			local v_on = Ability.GetToggleState(ab_w) or NPC.HasModifier(me, K.MOD_VOODOO)
			if not v_on then
				ST.voodoo_auto_on = false
			else
				local any_near = false
				local enemies = ctx.enemies
				for i = 1, #enemies do
					local e = enemies[i]
					if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and combat.unit_dist(me, e) <= 600 then
						any_near = true
						break
					end
				end
				if (not any_near or mana_pct < (hcfg.voodoo_min_mana or 15)) and not combat.is_guarded(me, ab_w, now) then
					if orders.toggle(me, ab_w, orders.PRIO.UTILITY, 0.08, 0.25, false, "x6_wd_w_off") then
						combat.guard_cast(me, ab_w, now, 0.35)
						ST.voodoo_auto_on = false
					end
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)

	if NPC.IsChannellingAbility(me) then
		if ab_w ~= nil and combat.is_ability_enabled(hcfg, K.W) and not combat.is_guarded(me, ab_w, now) then
			local v_on = Ability.GetToggleState(ab_w) or NPC.HasModifier(me, K.MOD_VOODOO)
			if ST.voodoo_auto_on and v_on and mana_pct < (hcfg.voodoo_min_mana or 15) then
				if orders.toggle(me, ab_w, orders.PRIO.COMBO, 0.04, 0.10, false, "x6_wd_w_low") then
					combat.guard_cast(me, ab_w, now, 0.35)
					ST.voodoo_auto_on = false
				end
			elseif not v_on and mana_pct >= (hcfg.voodoo_min_mana or 15) and ST.target ~= nil and combat.unit_dist(me, ST.target) <= 550 then
				if orders.toggle(me, ab_w, orders.PRIO.COMBO, 0.04, 0.10, false, "x6_wd_wch") then
					combat.guard_cast(me, ab_w, now, 0.35)
					ST.voodoo_auto_on = true
				end
			end
		end
		return
	end

	if combat.is_unit_busy(me) then return end

	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0

	if can_spell and combat.is_ability_enabled(hcfg, K.E) then
		local ab_e = NPC.GetAbility(me, K.E)
		if combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local e_rng = combat.cast_range(ab_e, 600) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, e_rng)
			if b_tgt ~= nil and b_rem <= 0.45 then
				local cp = Ability.GetCastPoint(ab_e, true) or 0.35
				if orders.cast_position(me, ab_e, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wd_eb") then
					combat.guard_cast(me, ab_e, now, 0.40)
					return
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "wd")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 260,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		if ab_w ~= nil and combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana)
			and not combat.is_guarded(me, ab_w, now) and mana_pct >= (hcfg.voodoo_min_mana or 15) and dist <= 550 then
			local v_on = Ability.GetToggleState(ab_w) or NPC.HasModifier(me, K.MOD_VOODOO)
			if not v_on then
				if orders.toggle(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_wd_w_on") then
					combat.guard_cast(me, ab_w, now, 0.35)
					ST.voodoo_auto_on = true
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 600) + bonus + hull
			if dist <= q_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.2
					if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wd_q") then
						combat.guard_cast(me, ab_q, now, 0.35)
						return
					end
				end
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not bkb_on and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local e_rng = combat.cast_range(ab_e, 600) + bonus
			if dist <= e_rng then
				local cp = Ability.GetCastPoint(ab_e, true) or 0.35
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.30)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, e_rng)
				if orders.cast_position(me, ab_e, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wd_e") then
					combat.guard_cast(me, ab_e, now, 0.40)
					return
				end
			end
		end

		local ab_el = NPC.GetAbility(me, K.E_LEG)
		if combat.is_ability_enabled(hcfg, K.E_LEG) and combat.ability_ready(me, ab_el, mana) and not combat.is_guarded(me, ab_el, now) then
			local el_rng = combat.cast_range(ab_el, 1000) + bonus
			if dist <= el_rng then
				local cp = Ability.GetCastPoint(ab_el, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, el_rng)
				if orders.cast_position(me, ab_el, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wd_el") then
					combat.guard_cast(me, ab_el, now, 0.35)
					return
				end
			end
		end

		local ab_scp = NPC.GetAbility(me, K.SCEPTER)
		if combat.is_ability_enabled(hcfg, K.SCEPTER) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_scp, mana) and not combat.is_guarded(me, ab_scp, now) then
			local s_rng = combat.cast_range(ab_scp, 600) + bonus + hull
			if dist <= s_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_scp) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_scp, true) or 0.2
					if orders.cast_target(me, ab_scp, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_wd_scp") then
						combat.guard_cast(me, ab_scp, now, 0.35)
						return
					end
				end
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and combat.ability_ready(me, ab_sh, mana)
			and not combat.is_guarded(me, ab_sh, now) and hp_pct <= (hcfg.shard_hp or 50) and dist <= 600 then
			if orders.cast_position(me, ab_sh, Entity.GetAbsOrigin(me), orders.PRIO.COMBO, 0.10 + ping, 0.08, false, "x6_wd_sh") then
				combat.guard_cast(me, ab_sh, now, 0.40)
				return
			end
		end

		if combat.is_ability_enabled(hcfg, K.R) then
			local ab_r = NPC.GetAbility(me, K.R)
			if ab_r == nil or Ability.IsHidden(ab_r) then
				ab_r = NPC.GetAbility(me, K.R_LEG)
			end
			if ab_r ~= nil and not Ability.IsHidden(ab_r) and combat.ability_ready(me, ab_r, mana)
				and not combat.is_guarded(me, ab_r, now) and dist <= 700 + bonus then
				local r_rng = combat.cast_range(ab_r, 650) + bonus
				local mx = (ux + tx) * 0.5
				local my = (uy + ty) * 0.5
				local pos = combat.clamp_pos(ux, uy, uz, mx, my, uz, r_rng)
				local cp = Ability.GetCastPoint(ab_r, true) or 0.35
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_wd_r") then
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
	local hcfg = cfg.v.heroes.witch_doctor
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Witch Doctor")
end

function M.on_deactivate()
	combat.release_target("wd")
	ST.target = nil
	ST.voodoo_auto_on = false
end

function M.on_game_end()
	M.on_deactivate()
end

return M
