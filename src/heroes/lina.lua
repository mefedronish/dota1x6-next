local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")
local lethal_hud = use("features.lethal_hud")

local M = {}

local K = {
	Q = "lina_dragon_slave_custom",
	W = "lina_light_strike_array_custom",
	W_LEG = "lina_light_strike_array_custom_legendary",
	R = "lina_laguna_blade_custom",
	SCEPTER = "lina_scepter_custom",
	MOD_SCEPTER = "modifier_lina_scepter_custom_caster",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.lina
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local ping = ctx.ping or 0
	local can_spell = combat.can_cast_spells(me)

	if hcfg.enabled and hcfg.auto_ks_ult and can_spell and not combat.is_unit_busy(me)
		and combat.is_ability_enabled(hcfg, K.R) then
		local ab_r = NPC.GetAbility(me, K.R)
		if combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local base_rng = combat.cast_range(ab_r, 750) + bonus
			local me_hull = NPC.GetHullRadius(me) or 24
			local enemies = ctx.enemies
			for i = 1, #enemies do
				local e = enemies[i]
				if combat.is_valid_target(e) then
					local untarg = NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
						or NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
					if not untarg and combat.unit_dist(me, e) <= base_rng + me_hull + (NPC.GetHullRadius(e) or 24) then
						local linken_ready, block_rem, has_reflect = combat.spell_defense(e, now)
						if not linken_ready and not has_reflect and block_rem <= 0 then
							local dmg, eff_hp, kills = lethal_hud.calc_ult_damage(me, e, "npc_dota_hero_lina", ab_r, { for_ks = true, ping = ping })
							if kills and dmg >= eff_hp + 8 then
								local cp = Ability.GetCastPoint(ab_r, true) or 0.3
								local turn = NPC.GetTimeToFace(me, e) or 0
								if orders.cast_target(me, ab_r, e, orders.PRIO.COMBO, cp + turn + ping + 0.04, 0.08, false, "x6_ln_rks") then
									combat.guard_cast(me, ab_r, now, 0.45)
									return
								end
							else
								local amp_it, amp_kind = lethal_hud.find_ks_amp_item(me, e, "npc_dota_hero_lina", ab_r, ctx, hcfg)
								if amp_it ~= nil then
									if amp_kind == "eblade" and orders.cast_target(me, amp_it, e, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_ks_eb") then
										combat.guard_cast(me, amp_it, now, 0.30)
										return
									elseif amp_kind == "veil" and combat.cast_auto(me, amp_it, e, Entity.GetAbsOrigin(e), ctx, { id = "x6_ks_veil" }) then
										combat.guard_cast(me, amp_it, now, 0.30)
										return
									end
								end
							end
						end
					end
				end
			end
		end
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("lina")
			ST.target = nil
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	if can_spell and hcfg.lsa_banish and combat.is_ability_enabled(hcfg, K.W) then
		local ab_w = NPC.GetAbility(me, K.W)
		if combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 800) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, w_rng)
			if b_tgt ~= nil then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.45
				local delay = combat.special(ab_w, "light_strike_array_delay_time", 0.50)
				local total_d = cp + delay + (ctx.ping or 0)
				if b_rem <= total_d + 0.06 and b_rem >= total_d - 0.35 then
					local bpos = Entity.GetAbsOrigin(b_tgt)
					if orders.cast_position(me, ab_w, bpos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_ln_wb") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "lina")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 420,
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
		local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now)
			and dist <= 950 then
			if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_ln_wl") then
				combat.guard_cast(me, ab_wl, now, 0.25)
				return
			end
		end

		if not bkb_on then
			local ab_w = NPC.GetAbility(me, K.W)
			if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
				local w_rng = combat.cast_range(ab_w, 800) + bonus
				if dist <= w_rng + 80 then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.45
					local delay = combat.special(ab_w, "light_strike_array_delay_time", 0.50)
					local lead = combat.is_disabled(target) and 0.05 or math.min(0.95, cp + delay + (ctx.ping or 0))
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
					local turn = NPC.GetTimeToFacePosition(me, pos) or 0
					if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.08, false, "x6_ln_w") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end

			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rng = combat.cast_range(ab_q, 1075) + bonus
				if dist <= q_rng then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.25
					local spd = combat.special(ab_q, "dragon_slave_speed", 1200)
					local pred = combat.predict_pos(target, math.min(0.85, cp + dist / math.max(400, spd) + (ctx.ping or 0)))
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_ln_q") then
						combat.guard_cast(me, ab_q, now, 0.25)
						return
					end
				end
			end

			local ab_scp = NPC.GetAbility(me, K.SCEPTER)
			if combat.is_ability_enabled(hcfg, K.SCEPTER) and not NPC.HasModifier(me, K.MOD_SCEPTER)
				and combat.ability_ready(me, ab_scp, mana) and not combat.is_guarded(me, ab_scp, now)
				and dist <= 1050 + bonus then
				local pred = combat.predict_pos(target, math.min(0.85, 0.25 + dist / 1000 + (ctx.ping or 0)))
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 1050 + bonus)
				if orders.cast_position(me, ab_scp, pos, orders.PRIO.COMBO, 0.14 + (ctx.ping or 0), 0.06, false, "x6_ln_scp") then
					combat.guard_cast(me, ab_scp, now, 0.30)
					return
				end
			end

			local ab_r = NPC.GetAbility(me, K.R)
			if combat.is_ability_enabled(hcfg, K.R) and not untargetable and not has_reflect and block_rem <= 0
				and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now)
				and tgt_hp_pct <= (hcfg.laguna_max_hp or 75) then
				local r_rng = combat.cast_range(ab_r, 750) + bonus + hull
				if dist <= r_rng then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg) then return end
					elseif not linken_ready then
						local cp = Ability.GetCastPoint(ab_r, true) or 0.3
						local turn = NPC.GetTimeToFace(me, target) or 0
						if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.06, false, "x6_ln_r") then
							combat.guard_cast(me, ab_r, now, 0.35)
							return
						end
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.lina
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Lina")
end

function M.on_deactivate()
	combat.release_target("lina")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
