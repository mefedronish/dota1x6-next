local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "morphling_waveform_custom",
	W = "morphling_adaptive_strike_custom",
	MORPH_STR = "morphling_morph_str_custom",
	ATTR_LEG = "morphling_attribute_legendary_custom",
	MORPH_EXIT = "morphling_morph_replicate_custom",
	MOD_WAVE = "modifier_morphling_waveform_custom",
	MOD_REPLICATE = "modifier_morphling_replicate_custom",
	MOD_LEG_STACK = "modifier_morphling_morph_custom_legendary_stack",
	MOD_LEG_ACTIVE = "modifier_morphling_morph_custom_legendary",
}

local ST = {
	target = nil,
	str_auto_on = false,
	safe_since = 0,
	morph_entered_t = 0,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.str_auto_on = false
		ST.safe_since = 0
		ST.morph_entered_t = 0
		return
	end

	local hcfg = cfg.v.heroes.morphling
	local me = ctx.me
	local now = ctx.now

	if hcfg.enabled and hcfg.auto_shift_str then
		local ab_str = NPC.GetAbility(me, K.MORPH_STR)
		if ab_str ~= nil and Ability.GetLevel(ab_str) > 0 then
			local silenced = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_SILENCED)
			local stunned = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_STUNNED)
			local has_shard = NPC.HasModifier(me, "modifier_item_aghanims_shard")
			if not silenced and (not stunned or has_shard) then
				local str_on = Ability.GetToggleState(ab_str)
				local hp = Entity.GetHealth(me) or 1
				local max_hp = math.max(1, Entity.GetMaxHealth(me) or 1)
				local hp_pct = (hp / max_hp) * 100
				local thresh = hcfg.shift_hp_pct or 32
				local min_hp = hcfg.shift_min_hp or 450
				local enemy_near = false
				local attackers = 0
				local my_pos = Entity.GetAbsOrigin(me)
				local enemies = ctx.enemies
				for i = 1, #enemies do
					local e = enemies[i]
					if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) then
						local d = combat.unit_dist(me, e)
						if d <= 1400 then
							enemy_near = true
							if d <= 900 and (NPC.IsAttacking(e) or (NPC.GetTimeToFacePosition(e, my_pos) or 1.0) <= 0.25) then
								attackers = attackers + 1
							end
						end
					end
				end
				if enemy_near then
					ST.safe_since = 0
				elseif ST.safe_since == 0 then
					ST.safe_since = now
				end
				local need_str = enemy_near and (
					hp_pct <= thresh
					or hp <= min_hp
					or (attackers > 0 and hp <= min_hp * 1.35)
					or (stunned and hp_pct <= (thresh + 15))
				)
				if need_str then
					if not str_on and not combat.is_guarded(me, ab_str, now) then
						if orders.toggle(me, ab_str, orders.PRIO.DODGE, 0.04, 0.15, false, "x6_mp_str_on") then
							combat.guard_cast(me, ab_str, now, 0.30)
							ST.str_auto_on = true
						end
					end
				elseif ST.str_auto_on and str_on and (
					(hp_pct >= (thresh + 16) and hp >= min_hp * 1.35)
					or (not enemy_near and ST.safe_since > 0 and (now - ST.safe_since) >= 0.6)
				) then
					if not combat.is_guarded(me, ab_str, now) then
						if orders.toggle(me, ab_str, orders.PRIO.UTILITY, 0.04, 0.15, false, "x6_mp_str_off") then
							combat.guard_cast(me, ab_str, now, 0.30)
							ST.str_auto_on = false
						end
					end
				elseif ST.str_auto_on and not str_on then
					ST.str_auto_on = false
				end
			end
		end
	end

	if hcfg.enabled and hcfg.auto_exit_morph then
		if NPC.HasModifier(me, K.MOD_REPLICATE) then
			if ST.morph_entered_t == 0 then ST.morph_entered_t = now end
			if (now - ST.morph_entered_t) >= 0.35 and not combat.is_unit_busy(me) and not NPC.IsChannellingAbility(me) then
				local cur_mana = NPC.GetMana(me) or 0
				local castable, ready = 0, 0
				for i = 0, 3 do
					local ab = NPC.GetAbilityByIndex(me, i)
					if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsAttributes(ab) and not Ability.IsPassive(ab) and (Ability.GetLevel(ab) or 0) > 0 then
						local an = Ability.GetName(ab) or ""
						if an:sub(1, 10) ~= "morphling_" then
							castable = castable + 1
							if (Ability.GetCooldown(ab) or 0) <= 0.25 and cur_mana >= (Ability.GetManaCost(ab) or 0) then
								ready = ready + 1
							end
						end
					end
				end
				if castable > 0 and ready == 0 then
					local ab_exit = NPC.GetAbility(me, K.MORPH_EXIT)
					if ab_exit ~= nil and not Ability.IsHidden(ab_exit) and combat.ability_ready(me, ab_exit, cur_mana) and not combat.is_guarded(me, ab_exit, now) then
						if orders.cast_no_target(me, ab_exit, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_mp_exit") then
							combat.guard_cast(me, ab_exit, now, 0.40)
							return
						end
					end
				end
			end
		else
			ST.morph_entered_t = 0
		end
	else
		ST.morph_entered_t = 0
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("morph")
			ST.target = nil
		end
		return
	end

	combat.mark_combo_active(now)
	if NPC.HasModifier(me, K.MOD_WAVE) or combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "morph")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = true,
		blink_offset = 420,
	}) then
		return
	end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_al = NPC.GetAbility(me, K.ATTR_LEG)
		if combat.is_ability_enabled(hcfg, K.ATTR_LEG) and not NPC.HasModifier(me, K.MOD_LEG_ACTIVE)
			and combat.ability_ready(me, ab_al, mana) and not combat.is_guarded(me, ab_al, now) then
			local mod_st = NPC.GetModifier(me, K.MOD_LEG_STACK)
			local stacks = mod_st ~= nil and (Modifier.GetStackCount(mod_st) or 0) or 0
			if dist <= 750 and stacks >= (hcfg.attr_leg_stacks or 8) then
				if orders.cast_no_target(me, ab_al, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_mp_al") then
					combat.guard_cast(me, ab_al, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 750) + bonus + hull
			if dist <= w_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.25
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mp_w") then
						combat.guard_cast(me, ab_w, now, 0.30)
						return
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not rooted
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 850) + bonus
			local q_spd = combat.special(ab_q, "speed", 1250)
			if dist <= q_rng and (hcfg.wave_aggro or dist > 450) then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.25
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.55, cp + (dist / math.max(500, q_spd)) + ping)
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
				if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mp_q") then
					combat.guard_cast(me, ab_q, now, 0.40)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.morphling
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Morphling")
end

function M.on_deactivate()
	combat.release_target("morph")
	ST.target = nil
	ST.str_auto_on = false
	ST.safe_since = 0
	ST.morph_entered_t = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
