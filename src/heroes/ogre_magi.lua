local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "ogre_magi_fireblast_custom",
	SCEPTER = "ogre_magi_unrefined_fireblast_custom",
	W = "ogre_magi_ignite_custom",
	E = "ogre_magi_bloodlust_custom",
	E_LEG = "ogre_magi_bloodlust_custom_charge",
	SHARD = "ogre_magi_shield_custom",
	MOD_LUST = "modifier_ogre_magi_bloodlust_custom_buff",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.ogre_magi
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("ogre")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "ogre")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 200,
	}) then
		return
	end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell then
		local ux, uy = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not NPC.HasModifier(me, K.MOD_LUST)
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) and dist <= 1050 then
			local cp = Ability.GetCastPoint(ab_e, true) or 0.3
			if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_om_e") then
				combat.guard_cast(me, ab_e, now, 0.35)
				return
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and combat.ability_ready(me, ab_sh, mana)
			and not combat.is_guarded(me, ab_sh, now) and dist <= 850 and hp_pct <= (hcfg.shield_hp or 85) then
			local cp = Ability.GetCastPoint(ab_sh, true) or 0.2
			if orders.cast_no_target(me, ab_sh, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_om_sh") then
				combat.guard_cast(me, ab_sh, now, 0.35)
				return
			end
		end

		local ab_el = NPC.GetAbility(me, K.E_LEG)
		if combat.is_ability_enabled(hcfg, K.E_LEG) and not rooted and combat.ability_ready(me, ab_el, mana)
			and not combat.is_guarded(me, ab_el, now) and dist <= 750 then
			local cp = Ability.GetCastPoint(ab_el, true) or 0.2
			if orders.cast_no_target(me, ab_el, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_om_el") then
				combat.guard_cast(me, ab_el, now, 0.40)
				return
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 800) + bonus + hull
			if dist <= w_rng then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.25
				if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_om_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 525) + bonus + hull
			if dist <= q_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.35
					if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_om_q") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end
		end

		local ab_scp = NPC.GetAbility(me, K.SCEPTER)
		if combat.is_ability_enabled(hcfg, K.SCEPTER) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_scp, mana) and not combat.is_guarded(me, ab_scp, now) then
			local s_rng = combat.cast_range(ab_scp, 525) + bonus + hull
			if dist <= s_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_scp) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_scp, true) or 0.35
					if orders.cast_target(me, ab_scp, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_om_scp") then
						combat.guard_cast(me, ab_scp, now, 0.40)
						return
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.ogre_magi
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Ogre Magi")
end

function M.on_deactivate()
	combat.release_target("ogre")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
