local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")
local lethal_hud = use("features.lethal_hud")

local M = {}

local K = {
	Q = "sniper_shrapnel_custom",
	Q4 = "sniper_shrapnel_custom_4",
	E = "sniper_take_aim_custom",
	R = "sniper_assassinate_custom",
	R_LEG = "sniper_assassinate_custom_legendary",
	SHARD = "sniper_concussive_grenade",
	MOD_AIM = "modifier_sniper_take_aim_custom_active",
	MOD_SHRAP = "modifier_sniper_shrapnel_custom_damage",
}

local SHRAP_VARIANTS = { K.Q, K.Q4 }

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.sniper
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
			local base_rng = combat.cast_range(ab_r, 3000) + bonus
			local me_hull = NPC.GetHullRadius(me) or 24
			local pierce_linken = combat.has_talent(me, "modifier_sniper_assassinate_6")
			local enemies = ctx.enemies
			for i = 1, #enemies do
				local e = enemies[i]
				if combat.is_valid_target(e) then
					local untarg = NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
						or NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
					if not untarg and combat.unit_dist(me, e) <= base_rng + me_hull + (NPC.GetHullRadius(e) or 24) then
						local linken_ready, block_rem, has_reflect = combat.spell_defense(e, now)
						if not has_reflect and (pierce_linken or (not linken_ready and block_rem <= 0)) then
							local dmg, eff_hp, kills = lethal_hud.calc_ult_damage(me, e, "npc_dota_hero_sniper", ab_r, { for_ks = true, ping = ping })
							if kills and dmg >= eff_hp + 8 then
								local cp = Ability.GetCastPoint(ab_r, true) or 1.0
								if orders.cast_target(me, ab_r, e, orders.PRIO.COMBO, cp + ping + 0.04, 0.12, false, "x6_sn_rks") then
									combat.guard_cast(me, ab_r, now, 0.60)
									return
								end
							else
								local amp_it, amp_kind = lethal_hud.find_ks_amp_item(me, e, "npc_dota_hero_sniper", ab_r, ctx, hcfg)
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
			combat.release_target("sniper")
			ST.target = nil
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "sniper")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 650,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local atk_rng = (NPC.GetAttackRange(me) or 550) + (NPC.GetAttackRangeBonus(me) or 0)
		local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not NPC.HasModifier(me, K.MOD_AIM)
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) and dist <= atk_rng + 400 then
			if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sn_e") then
				combat.guard_cast(me, ab_e, now, 0.35)
				return
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and not bkb_on and not rooted
			and combat.ability_ready(me, ab_sh, mana) and not combat.is_guarded(me, ab_sh, now) then
			if dist <= (hcfg.grenade_dist or 400) then
				if orders.cast_position(me, ab_sh, Entity.GetAbsOrigin(target), orders.PRIO.COMBO, 0.12 + ping, 0.08, false, "x6_sn_sh") then
					combat.guard_cast(me, ab_sh, now, 0.40)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not NPC.HasModifier(target, K.MOD_SHRAP) then
			for i = 1, #SHRAP_VARIANTS do
				local ab_q = NPC.GetAbility(me, SHRAP_VARIANTS[i])
				if ab_q ~= nil and not Ability.IsHidden(ab_q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
					local q_rng = combat.cast_range(ab_q, 1800) + bonus
					if dist <= q_rng then
						local cp = Ability.GetCastPoint(ab_q, true) or 0.3
						local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.45)
						local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
						if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_sn_q") then
							combat.guard_cast(me, ab_q, now, 0.60)
							return
						end
					end
					break
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 3000) + bonus + hull
			if dist <= r_rng and (tgt_hp_pct <= (hcfg.ult_max_hp or 50) or dist > atk_rng + 120) then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 1.0
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.12, false, "x6_sn_r") then
						combat.guard_cast(me, ab_r, now, 0.60)
						return
					end
				end
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and not bkb_on
			and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local rl_rng = combat.cast_range(ab_rl, 2500) + bonus
			if dist <= rl_rng then
				local cp = Ability.GetCastPoint(ab_rl, true) or 0.5
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.35)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, rl_rng)
				if orders.cast_position(me, ab_rl, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_sn_rl") then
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
	local hcfg = cfg.v.heroes.sniper
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Sniper")
end

function M.on_deactivate()
	combat.release_target("sniper")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
