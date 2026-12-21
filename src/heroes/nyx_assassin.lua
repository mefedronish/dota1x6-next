local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "nyx_assassin_impale_custom",
	Q_LEG = "nyx_assassin_impale_custom_legendary",
	W = "nyx_assassin_jolt_custom",
	W_LEG = "nyx_assassin_jolt_custom_legendary",
	E = "nyx_assassin_spiked_carapace_custom",
	R = "nyx_assassin_vendetta_custom",
	BURROW = "nyx_assassin_burrow_custom",
	MOD_VEND = "modifier_nyx_assassin_vendetta_custom",
	MOD_BURROW = "modifier_nyx_assassin_burrow_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.nyx_assassin
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("nyx")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0
	local in_vendetta = NPC.HasModifier(me, K.MOD_VEND)

	if not in_vendetta and can_spell and combat.is_ability_enabled(hcfg, K.Q) then
		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 750) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, q_rng)
			if b_tgt ~= nil then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				local bd = combat.unit_dist(me, b_tgt)
				local total_d = cp + (bd / 1600) + ping
				if b_rem <= total_d + 0.08 and b_rem >= total_d - 0.32 then
					if orders.cast_position(me, ab_q, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_nx_qb") then
						combat.guard_cast(me, ab_q, now, 0.35)
						return
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "nyx")
	ST.target = target
	if target == nil then return end

	if hcfg.vendetta_hit_first and in_vendetta then
		combat.orbwalk(me, target, ctx, hcfg)
		return
	end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 170,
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

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 750) + bonus
			if dist <= q_rng then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.60, cp + (dist / 1600) + ping)
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
				if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_nx_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			local ql_rng = combat.cast_range(ab_ql, 750) + bonus
			if dist <= ql_rng then
				local cp = Ability.GetCastPoint(ab_ql, true) or 0.1
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, ql_rng)
				if orders.cast_position(me, ab_ql, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_nx_ql") then
					combat.guard_cast(me, ab_ql, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 800) + bonus + hull
			if dist <= w_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.4
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_nx_w") then
						combat.guard_cast(me, ab_w, now, 0.35)
						return
					end
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) then
			local wl_rng = combat.cast_range(ab_wl, 800) + bonus + hull
			if dist <= wl_rng then
				local cp = Ability.GetCastPoint(ab_wl, true) or 0.2
				if orders.cast_target(me, ab_wl, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_nx_wl") then
					combat.guard_cast(me, ab_wl, now, 0.35)
					return
				end
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if dist <= 500 and hp_pct <= (hcfg.carapace_hp or 75) then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_nx_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not in_vendetta and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if dist <= 750 then
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_nx_r") then
					combat.guard_cast(me, ab_r, now, 0.35)
					return
				end
			end
		end

		local ab_br = NPC.GetAbility(me, K.BURROW)
		if combat.is_ability_enabled(hcfg, K.BURROW) and not NPC.HasModifier(me, K.MOD_BURROW)
			and combat.ability_ready(me, ab_br, mana) and not combat.is_guarded(me, ab_br, now) and dist <= 650 then
			local cp = Ability.GetCastPoint(ab_br, true) or 0.5
			if orders.cast_no_target(me, ab_br, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_nx_br") then
				combat.guard_cast(me, ab_br, now, 0.50)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.nyx_assassin
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Nyx Assassin")
end

function M.on_deactivate()
	combat.release_target("nyx")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
