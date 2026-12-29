local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")
local lethal_hud = use("features.lethal_hud")

local M = {}

local K = {
	W = "antimage_blink_custom",
	E = "antimage_counterspell_custom",
	R = "antimage_mana_void_custom",
	SEAL = "antimage_spell_seal_custom",
	OVERLOAD = "antimage_mana_overload_custom",
	MOD_COUNTER = "modifier_antimage_counterspell_custom_active",
	MOD_W_LEG = "modifier_antimage_blink_7",
	MOD_W_DASH = "modifier_antimage_blink_custom_active",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.antimage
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
			local base_rng = combat.cast_range(ab_r, 600) + bonus
			local me_hull = NPC.GetHullRadius(me) or 24
			local enemies = ctx.enemies
			for i = 1, #enemies do
				local e = enemies[i]
				if combat.is_valid_target(e) and not combat.is_bkb(e) then
					local untarg = NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
						or NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
					if not untarg then
						local r_rng = base_rng + me_hull + (NPC.GetHullRadius(e) or 24)
						if combat.unit_dist(me, e) <= r_rng then
							local linken_ready, block_rem, has_reflect = combat.spell_defense(e, now)
							if not linken_ready and not has_reflect and block_rem <= 0 then
								local dmg, eff_hp, kills = lethal_hud.calc_ult_damage(me, e, "npc_dota_hero_antimage", ab_r, { for_ks = true, ping = ping })
								if kills and dmg >= eff_hp + 5 then
									local cp = Ability.GetCastPoint(ab_r, true) or 0.3
									if orders.cast_target(me, ab_r, e, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_am_rks") then
										combat.guard_cast(me, ab_r, now, 0.45)
										return
									end
								else
									local amp_it, amp_kind = lethal_hud.find_ks_amp_item(me, e, "npc_dota_hero_antimage", ab_r, ctx, hcfg)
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
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("am")
			ST.target = nil
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "am")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 150,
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
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 600) + bonus + hull
			if dist <= r_rng then
				local _, _, should_r = lethal_hud.calc_ult_damage(me, target, "npc_dota_hero_antimage", ab_r)
				if not should_r and not hcfg.ult_only_kill then
					local tgt_mp_pct = ((NPC.GetMana(target) or 0) / math.max(1, NPC.GetMaxMana(target) or 1)) * 100
					local tgt_hp_frac = (Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)
					should_r = tgt_mp_pct <= 30 and tgt_hp_frac <= 0.55
				end
				if should_r then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
					elseif not linken_ready then
						local cp = Ability.GetCastPoint(ab_r, true) or 0.3
						if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_am_r") then
							combat.guard_cast(me, ab_r, now, 0.45)
							return
						end
					end
				end
			end
		end

		local ab_sl = NPC.GetAbility(me, K.SEAL)
		if combat.is_ability_enabled(hcfg, K.SEAL) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_sl, mana) and not combat.is_guarded(me, ab_sl, now) then
			local s_rng = combat.cast_range(ab_sl, 950) + bonus + hull
			if dist <= s_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_sl) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_sl, true) or 0.15
					if orders.cast_target(me, ab_sl, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_am_sl") then
						combat.guard_cast(me, ab_sl, now, 0.35)
						return
					end
				end
			end
		end

		local ab_ov = NPC.GetAbility(me, K.OVERLOAD)
		if combat.is_ability_enabled(hcfg, K.OVERLOAD) and not bkb_on
			and combat.ability_ready(me, ab_ov, mana) and not combat.is_guarded(me, ab_ov, now) then
			local ov_rng = combat.cast_range(ab_ov, 1000) + bonus
			if dist <= ov_rng then
				local cp = Ability.GetCastPoint(ab_ov, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, ov_rng)
				if orders.cast_position(me, ab_ov, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_am_ov") then
					combat.guard_cast(me, ab_ov, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not rooted
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			if combat.has_talent(me, K.MOD_W_LEG) then
				if not NPC.HasModifier(me, K.MOD_W_DASH) then
					local w_rng = 550
					if dist <= w_rng + 120 then
						local lead = combat.is_disabled(target) and 0.02 or math.min(0.18, ping + dist / 2000)
						local pred = combat.predict_pos(target, lead)
						local vx, vy = pred.x - ux, pred.y - uy
						local d = math.sqrt(vx * vx + vy * vy)
						if d < 1 then
							vx, vy = tx - ux, ty - uy
							d = math.sqrt(vx * vx + vy * vy)
						end
						local dx, dy
						if d >= 1 then
							dx, dy = vx / d, vy / d
						else
							local fv = Entity.GetRotation(me)
							local rad = math.rad(fv and fv.yaw or 0)
							dx, dy = math.cos(rad), math.sin(rad)
						end
						local desired = math.max(260, math.min(w_rng, dist + 110))
						if orders.cast_position(me, ab_w, Vector(ux + dx * desired, uy + dy * desired, uz), orders.PRIO.COMBO, ping + 0.04, 0.06, false, "x6_am_w") then
							combat.guard_cast(me, ab_w, now, 0.22)
							return
						end
					end
				end
			else
				local w_rng = combat.special(ab_w, "blink_range", 950) + bonus
				if dist >= (hcfg.blink_min_dist or 320) and dist <= w_rng + 250 then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.4
					local inv = 1 / math.max(1, dist)
					local desired = math.min(w_rng, math.max(100, dist - 120))
					local bx = ux + (tx - ux) * inv * desired
					local by = uy + (ty - uy) * inv * desired
					if orders.cast_position(me, ab_w, Vector(bx, by, uz), orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_am_w") then
						combat.guard_cast(me, ab_w, now, 0.40)
						return
					end
				end
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if not NPC.HasModifier(me, K.MOD_COUNTER) and dist <= 650 and hp_pct <= (hcfg.counter_hp or 55) then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_am_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.antimage
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Anti-Mage")
end

function M.on_deactivate()
	combat.release_target("am")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
