local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")
local lethal_hud = use("features.lethal_hud")

local M = {}

local K = {
	Q = "axe_berserkers_call_custom",
	Q_LEG = "axe_berserkers_call_custom_legendary",
	W = "axe_battle_hunger_custom",
	R = "axe_culling_blade_custom",
	R_LEG = "axe_culling_blade_custom_legendary",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.axe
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
			local base_rng = combat.cast_range(ab_r, 175) + bonus
			local me_hull = NPC.GetHullRadius(me) or 24
			local enemies = ctx.enemies
			for i = 1, #enemies do
				local e = enemies[i]
				if combat.is_valid_target(e) then
					local untarg = NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
						or NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
					if not untarg then
						local r_rng = base_rng + me_hull + (NPC.GetHullRadius(e) or 24)
						if combat.unit_dist(me, e) <= r_rng then
							local dmg, eff_hp, kills = lethal_hud.calc_ult_damage(me, e, "npc_dota_hero_axe", ab_r, { for_ks = true, ping = ping })
							if kills and eff_hp <= dmg - 3 then
								local linken_ready, block_rem, has_reflect = combat.spell_defense(e, now)
								if not linken_ready and not has_reflect and block_rem <= 0 then
									local cp = Ability.GetCastPoint(ab_r, true) or 0.3
									if orders.cast_target(me, ab_r, e, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ax_rks") then
										combat.guard_cast(me, ab_r, now, 0.40)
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
			combat.release_target("axe")
			ST.target = nil
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "axe")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 100,
	}) then
		return
	end

	if can_spell then
		local ux, uy = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 175) + bonus + hull
			if dist <= r_rng then
				local _, _, kills = lethal_hud.calc_ult_damage(me, target, "npc_dota_hero_axe", ab_r)
				if kills then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
					elseif not linken_ready then
						local cp = Ability.GetCastPoint(ab_r, true) or 0.3
						if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ax_r") then
							combat.guard_cast(me, ab_r, now, 0.40)
							return
						end
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rad = combat.special(ab_q, "radius", 315)
			if dist <= q_rad - 15 then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.4
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ax_q") then
					combat.guard_cast(me, ab_q, now, 0.40)
					return
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on
			and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) and dist <= 450 then
			local cp = Ability.GetCastPoint(ab_ql, true) or 0.2
			if orders.cast_no_target(me, ab_ql, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ax_ql") then
				combat.guard_cast(me, ab_ql, now, 0.35)
				return
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and not rooted and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local rl_rng = combat.cast_range(ab_rl, 850) + bonus + hull
			if dist <= rl_rng then
				local cp = Ability.GetCastPoint(ab_rl, true) or 0.3
				if orders.cast_target(me, ab_rl, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ax_rl") then
					combat.guard_cast(me, ab_rl, now, 0.40)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 775) + bonus + hull
			if dist <= w_rng then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_ax_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.axe
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Axe")
end

function M.on_deactivate()
	combat.release_target("axe")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
