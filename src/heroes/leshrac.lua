local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "leshrac_split_earth_custom",
	W = "leshrac_diabolic_edict_custom",
	E = "leshrac_lightning_storm_custom",
	R = "leshrac_pulse_nova_custom",
	R_LEG = "leshrac_pulse_nova_custom_legendary",
	SCEPTER = "leshrac_nihilism_custom",
	MOD_NOVA = "modifier_leshrac_pulse_nova_custom",
}

local ST = {
	target = nil,
	nova_auto_on = false,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.nova_auto_on = false
		return
	end

	local hcfg = cfg.v.heroes.leshrac
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local max_mana = math.max(1, NPC.GetMaxMana(me) or 1)
	local mana_pct = (mana / max_mana) * 100
	local ab_r = NPC.GetAbility(me, K.R)

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("lesh")
			ST.target = nil
		end
		if hcfg.enabled and hcfg.auto_nova_off and ST.nova_auto_on and ab_r ~= nil then
			local nova_on = Ability.GetToggleState(ab_r) or NPC.HasModifier(me, K.MOD_NOVA)
			if not nova_on then
				ST.nova_auto_on = false
			else
				local nova_rad = combat.special(ab_r, "radius", 500) + 280
				local any_near = false
				local enemies = ctx.enemies
				for i = 1, #enemies do
					local e = enemies[i]
					if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not combat.is_bkb(e)
						and combat.unit_dist(me, e) <= nova_rad then
						any_near = true
						break
					end
				end
				if (not any_near or mana_pct < (hcfg.nova_min_mana or 12)) and not combat.is_guarded(me, ab_r, now) then
					if orders.toggle(me, ab_r, orders.PRIO.UTILITY, 0.08, 0.25, false, "x6_ls_r_off") then
						combat.guard_cast(me, ab_r, now, 0.40)
						ST.nova_auto_on = false
					end
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell and combat.is_ability_enabled(hcfg, K.Q) then
		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 750) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, q_rng)
			if b_tgt ~= nil then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.7
				local delay = combat.special(ab_q, "delay", 0.1)
				local total_d = cp + delay + (ctx.ping or 0)
				if b_rem <= total_d + 0.06 and b_rem >= total_d - 0.35 then
					if orders.cast_position(me, ab_q, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_ls_qb") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "lesh")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 240,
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

		if not bkb_on then
			if combat.is_ability_enabled(hcfg, K.R) and ab_r ~= nil and combat.ability_ready(me, ab_r, mana)
				and not combat.is_guarded(me, ab_r, now) and mana_pct >= (hcfg.nova_min_mana or 12) then
				local nova_on = Ability.GetToggleState(ab_r) or NPC.HasModifier(me, K.MOD_NOVA)
				local nova_rad = combat.special(ab_r, "radius", 500) + 140
				if not nova_on and dist <= nova_rad then
					if orders.toggle(me, ab_r, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_ls_r_on") then
						combat.guard_cast(me, ab_r, now, 0.35)
						ST.nova_auto_on = true
						return
					end
				end
			end

			local ab_e = NPC.GetAbility(me, K.E)
			if combat.is_ability_enabled(hcfg, K.E) and not untargetable and not has_reflect and block_rem <= 0
				and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
				local e_rng = combat.cast_range(ab_e, 600) + bonus + hull
				if dist <= e_rng then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_e) then return end
					elseif not linken_ready then
						local cp = Ability.GetCastPoint(ab_e, true) or 0.3
						if orders.cast_target(me, ab_e, target, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_ls_e") then
							combat.guard_cast(me, ab_e, now, 0.25)
							return
						end
					end
				end
			end

			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rng = combat.cast_range(ab_q, 750) + bonus
				if dist <= q_rng + 80 then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.7
					local delay = combat.special(ab_q, "delay", 0.1)
					local lead = combat.is_disabled(target) and 0.05 or math.min(0.95, cp + delay + (ctx.ping or 0))
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_ls_q") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end

			local ab_w = NPC.GetAbility(me, K.W)
			if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now)
				and dist <= 580 then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_ls_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end

			local ab_rl = NPC.GetAbility(me, K.R_LEG)
			if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now)
				and dist <= 560 then
				if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, 0.12, 0.08, false, "x6_ls_rl") then
					combat.guard_cast(me, ab_rl, now, 0.35)
					return
				end
			end

			local ab_scp = NPC.GetAbility(me, K.SCEPTER)
			if combat.is_ability_enabled(hcfg, K.SCEPTER) and combat.ability_ready(me, ab_scp, mana) and not combat.is_guarded(me, ab_scp, now)
				and dist <= 500 and hp_pct <= (hcfg.scepter_hp or 70) then
				if orders.cast_no_target(me, ab_scp, orders.PRIO.COMBO, 0.04, 0.06, false, "x6_ls_scp") then
					combat.guard_cast(me, ab_scp, now, 0.30)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.leshrac
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Leshrac")
end

function M.on_deactivate()
	combat.release_target("lesh")
	ST.target = nil
	ST.nova_auto_on = false
end

function M.on_game_end()
	M.on_deactivate()
end

return M
