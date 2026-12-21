local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "razor_plasma_field_custom",
	Q_CLONE = "razor_plasma_field_custom_clone",
	W = "razor_static_link_custom",
	W_LEG = "razor_static_link_custom_legendary",
	E = "razor_unstable_current_custom",
	R = "razor_eye_of_the_storm_custom",
	R_LEG = "razor_eye_of_the_storm_custom_legendary",
	MOD_LINK = "modifier_razor_static_link_custom",
	MOD_LINK_TARGET = "modifier_razor_static_link_custom_target",
	MOD_LINK_LEG = "modifier_razor_static_link_custom_legendary",
	MOD_LINK_LEG_TARGET = "modifier_razor_static_link_custom_legendary_target",
	MOD_EYE = "modifier_razor_eye_of_the_storm_custom",
	MOD_EYE_STACK = "modifier_razor_eye_of_the_storm_custom_tracker",
	MOD_SURGE = "modifier_razor_unstable_current_custom_legendary",
	MOD_ROOTED = Enum.ModifierState.MODIFIER_STATE_ROOTED,
}

local ST = {
	target = nil,
}

local function keep_link(me, ctx, combo_target)
	local legendary = NPC.HasModifier(me, K.MOD_LINK_LEG)
	if not legendary and not NPC.HasModifier(me, K.MOD_LINK) then return false end
	if NPC.HasState(me, K.MOD_ROOTED) or combat.is_unit_busy(me) then return false end
	local target_mod = legendary and K.MOD_LINK_LEG_TARGET or K.MOD_LINK_TARGET
	local target = combo_target
	if target == nil then
		for i = 1, #ctx.enemies do
			local enemy = ctx.enemies[i]
			local mod = NPC.GetModifier(enemy, target_mod)
			if mod ~= nil and Modifier.GetCaster(mod) == me then
				target = enemy
				break
			end
		end
	end
	if target == nil then return false end
	local mod = NPC.GetModifier(target, target_mod)
	if mod == nil or Modifier.GetCaster(mod) ~= me then return false end
	local ab = NPC.GetAbility(me, K.W)
	if ab == nil then return false end
	local range = Ability.GetCastRange(ab) or 0
	local buffer = Ability.GetLevelSpecialValueFor(ab, "drain_range_buffer", -1) or 0
	if range <= 0 or buffer <= 0 then return false end
	local break_dist = range + buffer + (NPC.GetCastRangeBonus(me) or 0)
	local pred = combat.predict_pos(target, 0.30 + (ctx.ping or 0))
	local safe_dist = break_dist - 150
	if combat.unit_dist(me, target) < safe_dist and combat.dist2d(ctx.me_x, ctx.me_y, pred.x, pred.y) < safe_dist then return false end
	return orders.move(me, pred, orders.PRIO.COMBO, 0.08, 0.10, false, "x6_rz_link_mv")
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.razor
	if not hcfg.enabled then
		if ST.target ~= nil then M.on_deactivate() end
		return
	end
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("rz")
			ST.target = nil
		end
		if hcfg.keep_link then keep_link(ctx.me, ctx) end
		return
	end

	local me = ctx.me
	combat.mark_combo_active(ctx.now)
	local target = combat.acquire_target(me, ctx, hcfg, "rz")
	ST.target = target
	if target == nil then
		if hcfg.keep_link then keep_link(me, ctx) end
		return
	end
	if combat.is_unit_busy(me) then return end

	local ux, uy = Entity.GetAbsOriginXYZ(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
	local can_spell = combat.can_cast_spells(me)

	if combat.use_items(me, target, ctx, hcfg, { magic_hero = false }) then
		return
	end

	local link_mod = NPC.GetModifier(me, K.MOD_LINK)
	local ab_w = NPC.GetAbility(me, K.W)

	if can_spell then
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, ctx.now)

		if combat.is_ability_enabled(hcfg, K.W) and link_mod == nil and not untargetable and not has_reflect and block_rem <= 0 then
			if combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, ctx.now) then
				local w_rng = combat.cast_range(ab_w, 550) + bonus + hull
				if dist <= w_rng then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
					elseif not linken_ready then
						local cp = Ability.GetCastPoint(ab_w, true) or 0.3
						if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_rz_w") then
							combat.guard_cast(me, ab_w, ctx.now, 0.30)
							return
						end
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready then
			local ab_wl = NPC.GetAbility(me, K.W_LEG)
			if combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, ctx.now) then
				local wl_rng = combat.cast_range(ab_wl, 550) + bonus + hull
				local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100
				local link_rem = link_mod and ((Modifier.GetDieTime(link_mod) or 0) - ctx.now) or 0
				local should_pop = (link_mod == nil) or (link_rem > 0 and link_rem < 1.6) or (tgt_hp_pct < 45)
				if should_pop and dist <= wl_rng then
					local cp = Ability.GetCastPoint(ab_wl, true) or 0.1
					if orders.cast_target(me, ab_wl, target, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_rz_wl") then
						combat.guard_cast(me, ab_wl, ctx.now, 0.25)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.R) then
			local ab_r = NPC.GetAbility(me, K.R)
			if combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, ctx.now) then
				local r_rad = combat.special(ab_r, "radius", 500)
				if dist <= r_rad + 140 then
					if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_rz_r") then
						combat.guard_cast(me, ab_r, ctx.now, 0.30)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.R_LEG) and NPC.HasModifier(me, K.MOD_EYE) then
			local ab_rl = NPC.GetAbility(me, K.R_LEG)
			if combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, ctx.now) then
				local m_st = NPC.GetModifier(me, K.MOD_EYE_STACK)
				local stacks = m_st and (Modifier.GetStackCount(m_st) or 0) or 0
				local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100
				if stacks >= 3 or (stacks >= 1 and tgt_hp_pct < 45) then
					if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_rz_rl") then
						combat.guard_cast(me, ab_rl, ctx.now, 0.30)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on then
			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, ctx.now) then
				local q_rad = combat.special(ab_q, "radius", 700)
				if dist <= q_rad - 20 then
					if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_rz_q") then
						combat.guard_cast(me, ab_q, ctx.now, 0.25)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q_CLONE) and not bkb_on then
			local ab_qc = NPC.GetAbility(me, K.Q_CLONE)
			if combat.ability_ready(me, ab_qc, mana) and not combat.is_guarded(me, ab_qc, ctx.now) then
				local qc_rng = combat.cast_range(ab_qc, 1150) + bonus
				if dist <= qc_rng then
					local cp = Ability.GetCastPoint(ab_qc, true) or 0.2
					local pred = combat.predict_pos(target, cp + (ctx.ping or 0))
					if orders.cast_position(me, ab_qc, pred, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_rz_qc") then
						combat.guard_cast(me, ab_qc, ctx.now, 0.25)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.E) and not NPC.HasState(me, K.MOD_ROOTED) then
			local ab_e = NPC.GetAbility(me, K.E)
			if combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, ctx.now) then
				local ch_mod = NPC.GetModifier(me, K.MOD_SURGE)
				local face_t = NPC.GetTimeToFace(me, target) or 0
				if ch_mod == nil then
					if dist >= 260 and dist <= 750 and face_t < 0.14 then
						if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.06, 0.10, false, "x6_rz_e1") then
							combat.guard_cast(me, ab_e, ctx.now, 0.25)
							return
						end
					end
				else
					local elapsed = ctx.now - (Modifier.GetCreationTime(ch_mod) or ctx.now)
					if elapsed >= 0.45 and face_t < 0.16 then
						if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.08, 0.10, false, "x6_rz_e2") then
							combat.guard_cast(me, ab_e, ctx.now, 0.25)
							return
						end
					end
				end
			end
		end
	end

	if hcfg.keep_link and keep_link(me, ctx, target) then return end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.razor
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Razor")
end

function M.on_deactivate()
	combat.release_target("rz")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
