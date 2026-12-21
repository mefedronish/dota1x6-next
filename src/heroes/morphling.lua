local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local orders = use("core.orders")
local router = use("core.router")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "morphling_waveform_custom",
	W = "morphling_adaptive_strike_custom",
	R = "morphling_replicate_custom",
	MORPH_STR = "morphling_morph_str_custom",
	ATTR_LEG = "morphling_attribute_legendary_custom",
	MORPH_EXIT = "morphling_morph_replicate_custom",
	MOD_WAVE = "modifier_morphling_waveform_custom",
	MOD_REPLICATE = "modifier_morphling_replicate_custom",
	MOD_REPLICATE_ACTIVE = "modifier_morphling_replicate_custom_active",
	MOD_SCEPTER_SAVE = "modifier_morphling_replicate_custom_scepter_save",
	MOD_LEG_STACK = "modifier_morphling_morph_custom_legendary_stack",
	MOD_LEG_ACTIVE = "modifier_morphling_morph_custom_legendary",
	MOD_UPROAR_STACK = "modifier_primal_beast_uproar_custom_stack",
	MOD_SCURRY = "modifier_hoodwink_scurry_custom_buff",
	MOD_COUNTER = "modifier_antimage_counterspell_custom_active",
	MOD_ALAC = "modifier_invoker_alacrity_custom",
	ITEM_PREFIX = "it" .. "em_",
	AB_BEH = Enum.AbilityBehavior,
	SKIP_BEH = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_PASSIVE
		| Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_TOGGLE
		| Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_ATTACK,
	TT = Enum.TargetType,
	UO = Enum.UnitOrder,
	TEAM_TYPE = Enum.TeamType,
}

local SYNC_KEYS = {
	"key_code",
	"key_code_alt",
	"target_mode",
	"range",
	"use_items",
	"break_linken",
	"use_blink",
	"use_bkb",
	"orbwalk",
	"draw_target",
}

local DISABLE_KEYS = {
	"auto_ks_ult",
	"auto_sunder_save",
	"use_clone",
	"treant_farm",
	"eidolon_farm",
	"auto_orbs",
	"auto_invoke",
	"use_leg_book",
}

local DEF_HP_KEYS = {
	"counter_hp",
	"carapace_hp",
	"shield_hp",
	"rage_hp",
	"ward_hp",
	"blur_hp",
}

local SAVED = {}

local ST = {
	target = nil,
	str_auto_on = false,
	safe_since = 0,
	morph_entered_t = 0,
	morph_unusable = {},
	morph_try_ab = nil,
	morph_try_name = nil,
	morph_try_t = 0,
	morphed_unit = nil,
	morphed_mod = nil,
	combo_was_down = false,
	morph_cast_count = 0,
	morph_last_cast_t = 0,
	morph_combo_idle_since = 0,
	last_seen_cast_t = 0,
}

local function deactivate_morphed()
	local mm = ST.morphed_mod
	if mm ~= nil and type(mm.on_deactivate) == "function" then
		mm.on_deactivate()
	end
end

local function reset_morph_state()
	deactivate_morphed()
	ST.morph_entered_t = 0
	ST.morph_unusable = {}
	ST.morph_try_ab = nil
	ST.morph_try_name = nil
	ST.morph_try_t = 0
	ST.morphed_unit = nil
	ST.morphed_mod = nil
	ST.combo_was_down = false
	ST.morph_cast_count = 0
	ST.morph_last_cast_t = 0
	ST.morph_combo_idle_since = 0
	ST.last_seen_cast_t = 0
end

local function is_copied_ability_ready(me, ab, an, cur_mana, cur_hp, bonus, hcfg)
	if ST.morph_unusable[an] then return false end
	if not combat.is_ability_enabled(hcfg, an) then return false end
	if not Ability.IsActivated(ab) or Ability.IsInIndefinateCooldown(ab) or not Ability.IsReady(ab) then
		return false
	end
	if (Ability.GetCooldown(ab) or 0) > 0.25 then return false end
	if (Ability.ChargeRestoreTimeRemaining(ab) or 0) > 0 and (Ability.GetCurrentCharges(ab) or 0) <= 0 then
		return false
	end
	if cur_mana < (Ability.GetManaCost(ab) or 0) then return false end
	local hp_cost = Ability.GetHealthCost(ab) or 0
	if hp_cost > 0 and cur_hp <= hp_cost + 1 then return false end
	local can_ex = Ability.CanBeExecuted(ab)
	if can_ex ~= nil and can_ex ~= -1 then return false end
	if an == "primal_beast_uproar_custom" then
		local m = NPC.GetModifier(me, K.MOD_UPROAR_STACK)
		if m == nil or (Modifier.GetStackCount(m) or 0) < 1 then return false end
	elseif an == "hoodwink_scurry_custom" and NPC.HasModifier(me, K.MOD_SCURRY) then
		return false
	elseif an == "antimage_counterspell_custom" and NPC.HasModifier(me, K.MOD_COUNTER) then
		return false
	elseif an == "invoker_alacrity_custom" and NPC.HasModifier(me, K.MOD_ALAC) then
		return false
	end
	local beh = Ability.GetBehavior(ab, false) or 0
	if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0
		and (beh & (K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET | K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT)) == 0 then
		local ttype = Ability.GetTargetType(ab, false) or 0
		if ttype == K.TT.DOTA_UNIT_TARGET_TREE then return false end
		if (ttype & K.TT.DOTA_UNIT_TARGET_HERO) == 0
			and (ttype & (K.TT.DOTA_UNIT_TARGET_CREEP | K.TT.DOTA_UNIT_TARGET_BASIC)) ~= 0 then
			local search_r = combat.cast_range(ab, 700) + bonus + 350
			local units = NPCs.InRadius(Entity.GetAbsOrigin(me), search_r, Entity.GetTeamNum(me), K.TEAM_TYPE.TEAM_BOTH, true, true)
			local has_creep = false
			for j = 1, #units do
				local u = units[j]
				if u ~= nil and Entity.IsAlive(u) and NPC.IsCreep(u) and not NPC.IsHero(u) then
					has_creep = true
					break
				end
			end
			if not has_creep then return false end
		end
	end
	return true
end

local function run_morphed_combo(ctx, hcfg, morphed_unit, morphed_mod)
	local hid = morphed_unit:gsub("^npc_dota_hero_", "")
	local thcfg = cfg.v.heroes[hid]
	if thcfg == nil then
		combat.mark_combo_active(ctx.now)
		local target = combat.acquire_target(ctx.me, ctx, hcfg, "morph")
		ST.target = target
		if target == nil then return end
		if combat.use_items(ctx.me, target, ctx, hcfg, { magic_hero = false, use_eblade = true, blink_offset = 420 }) then
			return
		end
		combat.orbwalk(ctx.me, target, ctx, hcfg)
		return
	end

	SAVED.enabled = thcfg.enabled
	thcfg.enabled = true
	for i = 1, #SYNC_KEYS do
		local k = SYNC_KEYS[i]
		SAVED[k] = thcfg[k]
		thcfg[k] = hcfg[k]
	end
	for i = 1, #DISABLE_KEYS do
		local k = DISABLE_KEYS[i]
		if thcfg[k] ~= nil then
			SAVED[k] = thcfg[k]
			thcfg[k] = false
		else
			SAVED[k] = nil
		end
	end
	for i = 1, #DEF_HP_KEYS do
		local k = DEF_HP_KEYS[i]
		if thcfg[k] ~= nil then
			SAVED[k] = thcfg[k]
			thcfg[k] = 100
		else
			SAVED[k] = nil
		end
	end
	if thcfg.tornado_open ~= nil then
		SAVED.tornado_open = thcfg.tornado_open
		thcfg.tornado_open = true
	else
		SAVED.tornado_open = nil
	end

	combat.set_morph_context(hcfg, morphed_unit)
	morphed_mod.on_update(ctx)
	combat.clear_morph_context()

	thcfg.enabled = SAVED.enabled
	SAVED.enabled = nil
	for i = 1, #SYNC_KEYS do
		local k = SYNC_KEYS[i]
		thcfg[k] = SAVED[k]
		SAVED[k] = nil
	end
	for i = 1, #DISABLE_KEYS do
		local k = DISABLE_KEYS[i]
		if SAVED[k] ~= nil then
			thcfg[k] = SAVED[k]
			SAVED[k] = nil
		end
	end
	for i = 1, #DEF_HP_KEYS do
		local k = DEF_HP_KEYS[i]
		if SAVED[k] ~= nil then
			thcfg[k] = SAVED[k]
			SAVED[k] = nil
		end
	end
	if SAVED.tornado_open ~= nil then
		thcfg.tornado_open = SAVED.tornado_open
		SAVED.tornado_open = nil
	end

	ST.target = combat.get_locked_target("morph")
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.str_auto_on = false
		ST.safe_since = 0
		if ST.morph_entered_t ~= 0 or ST.morphed_mod ~= nil then
		reset_morph_state()
	end
		return
	end

	local hcfg = cfg.v.heroes.morphling
	local me = ctx.me
	local now = ctx.now

	if hcfg.enabled and hcfg.auto_shift_str then
		local ab_str = NPC.GetAbility(me, K.MORPH_STR)
		if ab_str ~= nil and not Ability.IsHidden(ab_str) and Ability.GetLevel(ab_str) > 0 then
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

	local in_morph = NPC.HasModifier(me, K.MOD_REPLICATE)
	if in_morph then
		if ST.morph_entered_t == 0 then ST.morph_entered_t = now end
		local morphed_unit = combat.detect_morphed_hero(me)
		local morphed_mod = morphed_unit ~= nil and router.heroes[morphed_unit] or nil
		if ST.morphed_mod ~= morphed_mod then
			deactivate_morphed()
			ST.morphed_unit = morphed_unit
			ST.morphed_mod = morphed_mod
		end

		if hcfg.enabled and hcfg.auto_exit_morph and ST.morph_try_ab ~= nil then
			if Ability.IsInAbilityPhase(ST.morph_try_ab)
				or Ability.IsChannelling(ST.morph_try_ab)
				or (Ability.GetCooldown(ST.morph_try_ab) or 0) > 0.1 then
				ST.morph_try_ab = nil
				ST.morph_try_name = nil
				ST.morph_try_t = 0
			elseif (now - ST.morph_try_t) >= (0.22 + (ctx.ping or 0)) then
				if ST.morph_try_name ~= nil and ST.morph_try_name ~= "" then
					ST.morph_unusable[ST.morph_try_name] = true
				end
				ST.morph_try_ab = nil
				ST.morph_try_name = nil
				ST.morph_try_t = 0
			end
		end

		local key_down = combat.is_key_down(hcfg)
		if key_down then
			ST.combo_was_down = true
			local prev_cast_t = orders.get_last_cast(me)
			if morphed_mod ~= nil then
				run_morphed_combo(ctx, hcfg, morphed_unit, morphed_mod)
			else
				combat.mark_combo_active(now)
				if not combat.is_unit_busy(me) then
					local target = combat.acquire_target(me, ctx, hcfg, "morph")
					ST.target = target
					if target ~= nil then
						if not combat.use_items(me, target, ctx, hcfg, {
							magic_hero = false,
							use_eblade = true,
							blink_offset = 420,
						}) then
							combat.orbwalk(me, target, ctx, hcfg)
						end
					end
				end
			end
			local after_cast_t, after_cast_ab = orders.get_last_cast(me)
			if after_cast_t > prev_cast_t and after_cast_ab ~= nil then
				local an = Ability.GetName(after_cast_ab) or ""
				if an ~= "" and an:sub(1, 5) ~= K.ITEM_PREFIX and an:sub(1, 10) ~= "morphling_" then
					ST.morph_cast_count = ST.morph_cast_count + 1
					ST.morph_last_cast_t = now
					ST.last_seen_cast_t = after_cast_t
					ST.morph_combo_idle_since = 0
				end
			end
		elseif ST.combo_was_down then
			combat.release_target("morph")
			deactivate_morphed()
			ST.target = nil
			ST.combo_was_down = false
			ST.morph_combo_idle_since = 0
		end

		if hcfg.enabled and hcfg.auto_exit_morph then
			if (now - ST.morph_entered_t) >= 0.35
				and (now - ST.morph_last_cast_t) >= 0.15
				and not combat.is_unit_busy(me)
				and not NPC.IsChannellingAbility(me)
				and not orders.has_pending(me)
				and not orders.has_pending_vec()
				and combat.can_cast_spells(me) then
				local cur_mana = NPC.GetMana(me) or 0
				local cur_hp = Entity.GetHealth(me) or 1
				local bonus = NPC.GetCastRangeBonus(me) or 0
				local castable, ready, min_ready_r = 0, 0, 99999
				for i = 0, 4 do
					local ab = NPC.GetAbilityByIndex(me, i)
					if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsAttributes(ab) and not Ability.IsPassive(ab) and (Ability.GetLevel(ab) or 0) > 0 then
						local an = Ability.GetName(ab) or ""
						if an ~= "" and an ~= "generic_hidden" and an:sub(1, 10) ~= "morphling_" then
							local beh = Ability.GetBehavior(ab, false) or 0
							if (beh & K.SKIP_BEH) == 0 then
								castable = castable + 1
								if is_copied_ability_ready(me, ab, an, cur_mana, cur_hp, bonus, hcfg) then
									ready = ready + 1
									local rr = combat.cast_range(ab, 650) + bonus
									if rr < min_ready_r then min_ready_r = rr end
								end
							end
						end
					end
				end
				local should_exit = (castable > 0 and ready == 0)
				if not should_exit and key_down and ST.target ~= nil and ready > 0 then
					local eligible = (ST.morph_cast_count > 0 or combat.unit_dist(me, ST.target) <= math.max(650, min_ready_r))
						and combat.find_banished_enemy(me, ctx, 1250) == nil
					if eligible then
						if ST.morph_combo_idle_since == 0 then
							ST.morph_combo_idle_since = now
						elseif (now - ST.morph_combo_idle_since) >= 0.55 then
							should_exit = true
						end
					else
						ST.morph_combo_idle_since = 0
					end
				else
					ST.morph_combo_idle_since = 0
				end
				if should_exit then
					local ab_exit = NPC.GetAbility(me, K.MORPH_EXIT)
					if ab_exit ~= nil and not Ability.IsHidden(ab_exit) and combat.ability_ready(me, ab_exit, cur_mana) and not combat.is_guarded(me, ab_exit, now) then
						if orders.cast_no_target(me, ab_exit, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_mp_exit") then
							combat.guard_cast(me, ab_exit, now, 0.40)
							return
						end
					end
				end
			end
		end
		return
	end

	if ST.morph_entered_t ~= 0 or ST.morphed_mod ~= nil then
		reset_morph_state()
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

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not NPC.HasModifier(me, K.MOD_REPLICATE_ACTIVE)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_beh = Ability.GetBehavior(ab_r, false) or 0
			local cp = Ability.GetCastPoint(ab_r, true) or 0.25
			if (r_beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0 then
				if NPC.HasModifier(me, K.MOD_SCEPTER_SAVE) and dist <= 1000 then
					if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_mp_r") then
						combat.guard_cast(me, ab_r, now, 0.45)
						return
					end
				end
			elseif not untargetable and not has_reflect and block_rem <= 0 then
				local r_rng = combat.cast_range(ab_r, 1000) + bonus + hull
				if dist <= r_rng then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
					elseif not linken_ready then
						if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_mp_r") then
							combat.guard_cast(me, ab_r, now, 0.45)
							return
						end
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_projectile(data)
	local mm = ST.morphed_mod
	if mm ~= nil and type(mm.on_projectile) == "function" then
		mm.on_projectile(data)
	end
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.morphling
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Morphling")
end

function M.on_order(data)
	if not ctx_mod.in_game or not ctx_mod.me_alive or ctx_mod.me == nil then return true end
	local hcfg = cfg.v.heroes.morphling
	if not hcfg.enabled or not hcfg.auto_exit_morph then return true end
	if data == nil or data.ability == nil then return true end
	local me = ctx_mod.me
	if data.npc ~= nil and data.npc ~= me then return true end
	if not NPC.HasModifier(me, K.MOD_REPLICATE) then return true end

	local ord = data.order
	if ord ~= K.UO.DOTA_UNIT_ORDER_CAST_NO_TARGET
		and ord ~= K.UO.DOTA_UNIT_ORDER_CAST_POSITION
		and ord ~= K.UO.DOTA_UNIT_ORDER_CAST_TARGET
		and ord ~= K.UO.DOTA_UNIT_ORDER_CAST_TARGET_TREE then
		return true
	end

	local ab = data.ability
	local an = Ability.GetName(ab) or ""
	if an == "" or an == "generic_hidden" or an:sub(1, 10) == "morphling_" then return true end
	local beh = Ability.GetBehavior(ab, false) or 0
	if (beh & K.SKIP_BEH) ~= 0 then return true end

	local in_range = false
	local max_r = combat.cast_range(ab, 700) + (NPC.GetCastRangeBonus(me) or 0) + 180
	if ord == K.UO.DOTA_UNIT_ORDER_CAST_NO_TARGET then
		in_range = true
	elseif ord == K.UO.DOTA_UNIT_ORDER_CAST_TARGET then
		if data.target ~= nil and combat.unit_dist(me, data.target) <= max_r then
			in_range = true
		end
	elseif data.position ~= nil then
		local ux, uy = Entity.GetAbsOriginXYZ(me)
		if combat.dist2d(ux, uy, data.position.x, data.position.y) <= max_r then
			in_range = true
		end
	end

	if in_range then
		ST.morph_try_ab = ab
		ST.morph_try_name = an
		ST.morph_try_t = ctx_mod.now
	end
	return true
end

function M.on_deactivate()
	combat.release_target("morph")
	ST.target = nil
	ST.str_auto_on = false
	ST.safe_since = 0
	reset_morph_state()
end

function M.on_game_end()
	M.on_deactivate()
end

return M
