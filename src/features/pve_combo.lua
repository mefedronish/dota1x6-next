local cfg = use("core.cfg")
local orders = use("core.orders")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")
local ctx_mod = use("core.ctx")
local log = use("core.log")

local M = {}

local ITEM_PFX = "it" .. "em_"

local K = {
	TEAM_CUSTOM_5 = 10,
	TEAM_ENEMY = Enum.TeamType.TEAM_ENEMY,
	TEAM_BOTH = Enum.TeamType.TEAM_BOTH,
	AB_BEH = Enum.AbilityBehavior,
	MOD_ST = Enum.ModifierState,
	TT_FRIEND = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_FRIENDLY,
	TT_ENEMY = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_ENEMY,
	TY_HERO = Enum.TargetType.DOTA_UNIT_TARGET_HERO,
	TY_CREEP = Enum.TargetType.DOTA_UNIT_TARGET_CREEP,
	TY_BASIC = Enum.TargetType.DOTA_UNIT_TARGET_BASIC,
	DMG_MAG = Enum.DamageTypes.DAMAGE_TYPE_MAGICAL,
	IMM_YES = Enum.ImmunityTypes.SPELL_IMMUNITY_ENEMIES_YES,
	MOD_BOSS = "modifier_waveupgrade_boss",
	MOD_WAVE = "modifier_waveupgrade",
	MOD_PATROL = "modifier_patrol_death",
	MOD_TORM = "modifier_tormentor_custom",
	MOD_ABA_ULT = "modifier_abbadon_buff",
	MOD_GRAVE = "modifier_dazzle_grave",
	MOD_MUERTA_ULT = "modifier_muerta_pierce_the_veil_custom",
	MAIN_BOSSES = {
		npc_lich = true,
		npc_warlock = true,
		npc_enigma = true,
		npc_roshan_custom = true,
		npc_dota_tormentor_custom = true,
	},
	BOSS_UNITS = {
		npc_lich = true,
		npc_warlock = true,
		npc_enigma = true,
		npc_roshan_custom = true,
		npc_dota_tormentor_custom = true,
		npc_muerta_ursa = true,
		npc_muerta_centaur = true,
		npc_muerta_satyr = true,
		npc_muerta_ogre = true,
		npc_warlock_golem_custom = true,
	},
	PATROL_UNITS = {
		patrol_melee_good = true,
		patrol_range_good = true,
		patrol_melee_bad = true,
		patrol_range_bad = true,
	},
	SKIP_UNITS = {
		npc_techies_bomb = true,
		npc_dummy_unit = true,
		npc_lich_ice_unit = true,
		npc_dota_companion = true,
	},
	LOW_PRIO_UNITS = {
		npc_skelet_tomb = true,
	},
	EXPENSIVE_TARGET_ITEMS = {
		sheepstick = true,
		abyssal_blade = true,
		bloodthorn = true,
		orchid = true,
		nullifier = true,
		ethereal_blade = true,
		dagon = true,
		celestial_spear = true,
		alchemist_gold_daedalus = true,
		alchemist_gold_skadi = true,
		disperser = true,
		diffusal_blade = true,
		muerta_mercy = true,
		muerta_mercy_and_grace = true,
		muerta_mercy_and_grace_full = true,
		heavens_halberd = true,
	},
	NEUTRAL_SKIP_ITEMS = {
		sheepstick = true,
		abyssal_blade = true,
		bloodthorn = true,
		orchid = true,
		nullifier = true,
		ethereal_blade = true,
		heavens_halberd = true,
		celestial_spear = true,
		alchemist_gold_daedalus = true,
		alchemist_gold_skadi = true,
		diffusal_blade = true,
		disperser = true,
		muerta_mercy = true,
		muerta_mercy_and_grace = true,
		muerta_mercy_and_grace_full = true,
		blood_grenade = true,
		spirit_vessel = true,
		essence_distiller = true,
		urn_of_shadows = true,
	},
	NEUTRAL_ALLOW_ITEMS = {
		mjollnir = true,
		shivas_guard = true,
		alchemist_gold_shiva = true,
		mask_of_madness = true,
		manta = true,
		octarine_core = true,
		alchemist_gold_octarine = true,
		gungir = true,
		starforge_seal = true,
		alchemist_gold_khanda = true,
		meteor_hammer = true,
		dagon = true,
		veil_of_discord = true,
		soul_ring = true,
		arcane_boots = true,
		mana_draught = true,
	},
	ITEM_DEBUFF_MODS = {
		sheepstick = { "modifier_" .. ITEM_PFX .. "sheepstick_custom_debuff", "modifier_sheepstick_debuff" },
		abyssal_blade = { "modifier_bashed" },
		bloodthorn = { "modifier_" .. ITEM_PFX .. "bloodthorn_custom_debuff", "modifier_bloodthorn_debuff" },
		orchid = { "modifier_" .. ITEM_PFX .. "orchid_custom_debuff", "modifier_orchid_malevolence_debuff" },
		gungir = { "modifier_" .. ITEM_PFX .. "gungir_custom_root", "modifier_" .. ITEM_PFX .. "gungir_custom_leash", "modifier_gungnir_debuff" },
		rod_of_atos = { "modifier_" .. ITEM_PFX .. "rod_of_atos_custom_root", "modifier_rod_of_atos_debuff" },
		ethereal_blade = { "modifier_" .. ITEM_PFX .. "ethereal_blade_custom_active_slow", "modifier_ghost_state" },
		nullifier = { "modifier_" .. ITEM_PFX .. "nullifier_custom_active_slow", "modifier_" .. ITEM_PFX .. "nullifier_mute" },
		heavens_halberd = { "modifier_" .. ITEM_PFX .. "heavens_halberd_custom_disarm" },
	},
	MAGIC_ITEMS = {
		dagon = true,
		shivas_guard = true,
		alchemist_gold_shiva = true,
		veil_of_discord = true,
		starforge_seal = true,
		alchemist_gold_khanda = true,
	},
	SKIP_SPELLS = {
		custom_queenofpain_blink = true,
		antimage_blink_custom = true,
		antimage_blink = true,
		puck_phase_shift = true,
		puck_phase_shift_custom = true,
		puck_ethereal_jaunt = true,
		puck_ethereal_jaunt_custom = true,
		invoker_ghost_walk = true,
		invoker_ghost_walk_custom = true,
		invoker_quas_custom = true,
		invoker_wex_custom = true,
		invoker_exort_custom = true,
		invoker_invoke_custom = true,
		terrorblade_sunder = true,
		terrorblade_sunder_custom = true,
		furion_teleportation = true,
		furion_teleportation_custom = true,
		life_stealer_infest = true,
		life_stealer_infest_custom = true,
		life_stealer_infest_custom_legendary = true,
		nyx_assassin_vendetta = true,
		nyx_assassin_vendetta_custom = true,
		slark_shadow_dance = true,
		slark_shadow_dance_custom = true,
		ember_spirit_fire_remnant = true,
		ember_spirit_fire_remnant_custom = true,
		ember_spirit_activate_fire_remnant = true,
		ember_spirit_activate_fire_remnant_custom = true,
		void_spirit_astral_step = true,
		void_spirit_astral_step_custom = true,
		storm_spirit_ball_lightning = true,
		storm_spirit_ball_lightning_custom = true,
		kunkka_return = true,
		kunkka_return_custom = true,
		kunkka_x_marks_the_spot = true,
		kunkka_x_marks_the_spot_custom = true,
		bane_nightmare = true,
		bane_nightmare_custom = true,
		bane_nightmare_end_custom = true,
		pudge_rot = true,
		pudge_rot_custom = true,
		bloodseeker_blood_mist = true,
		bloodseeker_blood_mist_custom = true,
		alchemist_unstable_concoction = true,
		alchemist_unstable_concoction_custom = true,
		alchemist_unstable_concoction_throw = true,
		alchemist_unstable_concoction_throw_custom = true,
		abaddon_borrowed_time = true,
		abaddon_borrowed_time_custom = true,
		phoenix_supernova = true,
		phoenix_supernova_custom = true,
		morphling_morph_replicate = true,
		morphling_morph_replicate_custom = true,
		morphling_adaptive_strike_str = true,
		morphling_adaptive_strike_str_custom = true,
		morphling_morph_str = true,
		morphling_morph_str_custom = true,
		morphling_morph_agi = true,
		morphling_morph_agi_custom = true,
		monkey_king_innate_custom = true,
		monkey_king_tree_dance = true,
		monkey_king_tree_dance_custom = true,
		monkey_king_primal_spring = true,
		monkey_king_primal_spring_custom = true,
		jakiro_innate_custom = true,
		mars_bulwark_custom = true,
		razor_unstable_current_custom = true,
		templar_assassin_psionic_trap = true,
		templar_assassin_psionic_trap_custom = true,
		templar_assassin_trap = true,
		templar_assassin_trap_custom = true,
		templar_assassin_self_trap = true,
		templar_assassin_self_trap_custom = true,
		templar_assassin_trap_teleport_custom = true,
		snapfire_gobble_up_custom = true,
		hoodwink_sharpshooter = true,
		hoodwink_sharpshooter_custom = true,
		hoodwink_sharpshooter_release_custom = true,
		mid_teleport = true,
		high_five = true,
		high_five_custom = true,
		donate_pet_ability = true,
		generic_hidden = true,
	},
	SELF_COST_SPELLS = {
		huskar_life_break = true,
		huskar_life_break_custom = true,
		centaur_double_edge = true,
		centaur_double_edge_custom = true,
		custom_queenofpain_blood_pact = true,
		custom_queenofpain_scepter = true,
	},
	SKIP_PREFIX = {
		"custom_ability_",
		"special_bonus_",
		"plus_",
		"seasonal_",
		"twin_gate_",
		"ability_",
	},
	SKIP_SUFFIX = {
		"_cancel",
		"_stop",
		"_end",
		"_return",
		"_destroy",
		"_reunion",
		"_exit",
		"_early",
	},
	RAZE_RANGES = {
		nevermore_shadowraze1 = 200,
		nevermore_shadowraze1_custom = 200,
		nevermore_shadowraze2 = 450,
		nevermore_shadowraze2_custom = 450,
		nevermore_shadowraze3 = 700,
		nevermore_shadowraze3_custom = 700,
	},
}

local ST = {
	draw_tgt = nil,
	draw_label = "WAVE",
	next_micro_t = 0,
	next_diag_t = 0,
}

local function get_active_hcfg(me_name)
	if me_name ~= nil and me_name:sub(1, 14) == "npc_dota_hero_" then
		local id = me_name:sub(15)
		local tbl = cfg.v.heroes[id]
		if tbl ~= nil then return tbl end
	end
	return cfg.v.heroes.universal
end

local function is_skip_spell(name)
	if name == "" or K.SKIP_SPELLS[name] then return true end
	for i = 1, #K.SKIP_PREFIX do
		local p = K.SKIP_PREFIX[i]
		if name:sub(1, #p) == p then return true end
	end
	local base = name:gsub("_custom%d*$", "")
	for i = 1, #K.SKIP_SUFFIX do
		local s = K.SKIP_SUFFIX[i]
		if (#name >= #s and name:sub(-#s) == s) or (#base >= #s and base:sub(-#s) == s) then
			return true
		end
	end
	return false
end

local function no_burst(u)
	return u ~= nil and (NPC.HasModifier(u, K.MOD_ABA_ULT) or NPC.HasModifier(u, K.MOD_GRAVE))
end

function M.is_boss(u)
	if u == nil then return false end
	if NPC.HasModifier(u, K.MOD_BOSS) or NPC.HasModifier(u, K.MOD_TORM) then return true end
	if NPC.IsBoss(u) or NPC.IsRoshan(u) or NPC.IsTormentor(u) then return true end
	local un = NPC.GetUnitName(u)
	return un ~= nil and K.BOSS_UNITS[un] == true
end

function M.is_wave_creep(u)
	if u == nil then return false end
	if NPC.HasModifier(u, K.MOD_WAVE) then return true end
	if Entity.GetTeamNum(u) == K.TEAM_CUSTOM_5 then return true end
	if NPC.IsLaneCreep(u) then return true end
	if ctx_mod.UMBRELLA_COMPAT then
		local un = NPC.GetUnitName(u)
		if un ~= nil and (un:sub(1, 15) == "npc_dota_creep_" or un:find("_siege", 1, true) ~= nil) then
			return true
		end
	end
	return false
end

function M.is_patrol(u)
	if u == nil then return false end
	if NPC.HasModifier(u, K.MOD_PATROL) then return true end
	local un = NPC.GetUnitName(u)
	return un ~= nil and K.PATROL_UNITS[un] == true
end

function M.collect_pack(me, center, radius, include_patrols, include_neutrals)
	local pack = {}
	if me == nil or center == nil then return pack, false end
	local my_team = Entity.GetTeamNum(me)
	local r = radius or 1200
	local used_both = ctx_mod.UMBRELLA_COMPAT
	local raw = NPCs.InRadius(center, r, my_team, used_both and K.TEAM_BOTH or K.TEAM_ENEMY, true, true)
	if raw == nil then return pack, false end

	local primary = {}
	local neutrals = {}
	local pn, nn = 0, 0
	local has_boss = false

	for i = 1, #raw do
		local u = raw[i]
		if u ~= nil and u ~= me
			and (not used_both or Entity.GetTeamNum(u) ~= my_team or not Entity.IsSameTeam(u, me))
			and Entity.IsAlive(u) and not Entity.IsDormant(u)
			and not NPC.IsHero(u) and not ctx_mod.is_illusion(u) and not NPC.IsStructure(u)
			and not NPC.IsWard(u) and not NPC.IsCourier(u) and not NPC.IsWaitingToSpawn(u)
			and NPC.IsVisible(u)
			and not NPC.HasState(u, K.MOD_ST.MODIFIER_STATE_INVULNERABLE)
			and not NPC.HasState(u, K.MOD_ST.MODIFIER_STATE_OUT_OF_GAME)
			and not combat.is_banished(u) then
			local un = NPC.GetUnitName(u) or ""
			if not K.SKIP_UNITS[un] then
				local boss = M.is_boss(u)
				local wave = M.is_wave_creep(u)
				local patrol = include_patrols and M.is_patrol(u)
				if boss or wave or patrol then
					pn = pn + 1
					primary[pn] = u
					if boss then has_boss = true end
				elseif include_neutrals and NPC.IsNeutral(u) then
					nn = nn + 1
					neutrals[nn] = u
				end
			end
		end
	end

	if pn > 0 then
		return primary, has_boss
	end
	if nn > 0 then
		return neutrals, false
	end
	return pack, false
end

function M.best_aoe_pos(pack, anchor, radius)
	local n = pack ~= nil and #pack or 0
	if n == 0 then
		return anchor ~= nil and Entity.GetAbsOrigin(anchor) or Vector(0, 0, 0)
	end
	if n == 1 then
		return Entity.GetAbsOrigin(pack[1])
	end
	local r = radius or 360
	local best_i, best_cnt = 1, 0
	for i = 1, n do
		local ax, ay = Entity.GetAbsOriginXYZ(pack[i])
		local cnt = 0
		for j = 1, n do
			local bx, by = Entity.GetAbsOriginXYZ(pack[j])
			if combat.dist2d(ax, ay, bx, by) <= r then
				cnt = cnt + 1
			end
		end
		if cnt > best_cnt then
			best_cnt = cnt
			best_i = i
		end
	end
	local ax, ay, az = Entity.GetAbsOriginXYZ(pack[best_i])
	local sx, sy, cnt = 0, 0, 0
	for j = 1, n do
		local bx, by = Entity.GetAbsOriginXYZ(pack[j])
		if combat.dist2d(ax, ay, bx, by) <= r then
			sx = sx + bx
			sy = sy + by
			cnt = cnt + 1
		end
	end
	if cnt > 0 then
		return Vector(sx / cnt, sy / cnt, az)
	end
	return Vector(ax, ay, az)
end

function M.analyze_pack(me, pack, cursor_pos, hover_radius, allow_auto_single)
	local main_units = {}
	local bosses = {}
	local mn, bn = 0, 0
	for i = 1, #pack do
		local u = pack[i]
		local un = NPC.GetUnitName(u) or ""
		local mhp = Entity.GetMaxHealth(u) or 0
		if M.is_boss(u) then
			bn = bn + 1
			bosses[bn] = u
		end
		if not K.LOW_PRIO_UNITS[un] and mhp > 50 then
			mn = mn + 1
			main_units[mn] = u
		end
	end

	local hr = hover_radius or 220
	local hover_tgt = nil
	if cursor_pos ~= nil and mn > 0 then
		local best_d = math.huge
		local best_clean = false
		for i = 1, mn do
			local u = main_units[i]
			local ux, uy = Entity.GetAbsOriginXYZ(u)
			local d = combat.dist2d(cursor_pos.x, cursor_pos.y, ux, uy)
			local lim = math.max(hr, (NPC.GetHullRadius(u) or 24) + hr * 0.75)
			if d <= lim then
				local clean = not no_burst(u)
				if (clean and not best_clean) or (clean == best_clean and d < best_d) then
					hover_tgt = u
					best_d = d
					best_clean = clean
				end
			end
		end
	end

	if bn > 0 then
		local best_b = bosses[1]
		local best_score = -1
		for i = 1, bn do
			local b = bosses[i]
			local un = NPC.GetUnitName(b) or ""
			local sc = K.MAIN_BOSSES[un] and 10000000 or 0
			if b == hover_tgt then sc = sc + 500000 end
			sc = sc + (Entity.GetMaxHealth(b) or 0)
			if not no_burst(b) then sc = sc + 1000000 end
			if sc > best_score then
				best_score = sc
				best_b = b
			end
		end
		return {
			mode = "boss",
			pack = pack,
			targeted_tgt = best_b,
			atk_tgt = best_b,
			aoe_pos = M.best_aoe_pos(pack, best_b, 360),
		}
	end

	if mn == 0 then
		local fallback = pack[1]
		return {
			mode = "equal",
			pack = pack,
			targeted_tgt = nil,
			atk_tgt = fallback,
			aoe_pos = M.best_aoe_pos(pack, fallback, 360),
		}
	end

	local min_mhp, max_mhp = math.huge, -1
	for i = 1, mn do
		local mhp = Entity.GetMaxHealth(main_units[i]) or 0
		if mhp < min_mhp then min_mhp = mhp end
		if mhp > max_mhp then max_mhp = mhp end
	end

	local fat_units = {}
	local fat_set = {}
	local fn = 0
	for i = 1, mn do
		local u = main_units[i]
		local mhp = Entity.GetMaxHealth(u) or 0
		if mhp >= max_mhp * 0.94 then
			fn = fn + 1
			fat_units[fn] = u
			fat_set[u] = true
		end
	end

	local has_fat = (mn >= 2 and max_mhp >= min_mhp * 1.15 and fn <= math.floor(mn * 0.6))
		or (mn == 1 and (NPC.GetUnitName(main_units[1]) == "npc_troll"))

	if has_fat then
		local fat_tgt = nil
		if hover_tgt ~= nil and fat_set[hover_tgt] and not no_burst(hover_tgt) then
			fat_tgt = hover_tgt
		else
			local mx, my = Entity.GetAbsOriginXYZ(me)
			local best_clean, best_mhp, best_hp, best_d = false, -1, -1, math.huge
			for i = 1, fn do
				local u = fat_units[i]
				local clean = not no_burst(u)
				local mhp = Entity.GetMaxHealth(u) or 0
				local hp = Entity.GetHealth(u) or 0
				local ux, uy = Entity.GetAbsOriginXYZ(u)
				local d = combat.dist2d(mx, my, ux, uy)
				local better = false
				if clean and not best_clean then
					better = true
				elseif clean == best_clean then
					if mhp > best_mhp then
						better = true
					elseif mhp == best_mhp and hp > best_hp then
						better = true
					elseif mhp == best_mhp and hp == best_hp and d < best_d then
						better = true
					end
				end
				if better then
					fat_tgt = u
					best_clean, best_mhp, best_hp, best_d = clean, mhp, hp, d
				end
			end
		end
		return {
			mode = "fat",
			pack = pack,
			targeted_tgt = fat_tgt,
			atk_tgt = fat_tgt,
			aoe_pos = M.best_aoe_pos(pack, fat_tgt, 360),
		}
	end

	local targeted_tgt = hover_tgt
	if targeted_tgt == nil and allow_auto_single then
		local f = farm_core.fattest(main_units)
		if f ~= nil and not no_burst(f) and (Entity.GetHealth(f) or 0) >= 350 then
			targeted_tgt = f
		end
	end

	local atk_tgt = nil
	if hover_tgt ~= nil and not no_burst(hover_tgt) then
		atk_tgt = hover_tgt
	else
		local mx, my = Entity.GetAbsOriginXYZ(me)
		local best_d = math.huge
		local best_clean = false
		for i = 1, mn do
			local u = main_units[i]
			local clean = not no_burst(u)
			local ux, uy = Entity.GetAbsOriginXYZ(u)
			local d = combat.dist2d(mx, my, ux, uy)
			if (clean and not best_clean) or (clean == best_clean and d < best_d) then
				atk_tgt = u
				best_d = d
				best_clean = clean
			end
		end
		if atk_tgt == nil then atk_tgt = pack[1] end
	end

	return {
		mode = "equal",
		pack = pack,
		targeted_tgt = targeted_tgt,
		atk_tgt = atk_tgt,
		aoe_pos = M.best_aoe_pos(pack, atk_tgt, 360),
	}
end

local function has_magic_follow(me, target, list, n, mana)
	if NPC.HasModifier(me, K.MOD_MUERTA_ULT) or combat.is_ethereal(target) then
		return true
	end
	for i = 1, n do
		local ent = list[i]
		if K.MAGIC_ITEMS[ent.key] and combat.is_item_enabled(ent.key, false) and Ability.IsReady(ent.ab) then
			return true
		end
	end
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(me, i)
		if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsPassive(ab, false)
			and Ability.GetLevel(ab) > 0 and Ability.IsReady(ab) and Ability.IsActivated(ab)
			and Ability.IsCastable(ab, mana) and (Ability.GetDamageType(ab) or 0) == K.DMG_MAG then
			return true
		end
	end
	return false
end

local function item_debuff_active(target, key)
	local mods = K.ITEM_DEBUFF_MODS[key]
	if mods == nil then return false end
	for i = 1, #mods do
		if NPC.HasModifier(target, mods[i]) then return true end
	end
	return false
end

function M.cast_pve_items(me, info, ctx, opts)
	if not opts or opts.use_items == false or not combat.can_cast_items(me) then return false end
	local now = ctx.now
	local list, n = combat.scan_unit_items(me, now)
	if n == 0 then return false end

	local prio = opts.prio or orders.PRIO.COMBO
	local icfg = cfg.v.items
	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
	local atk = info.atk_tgt
	local ax, ay = Entity.GetAbsOriginXYZ(atk)
	local atk_dist = combat.dist2d(ux, uy, ax, ay)
	local aoe = info.aoe_pos
	local aoe_dist = combat.dist2d(ux, uy, aoe.x, aoe.y)
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
	local rooted = NPC.HasState(me, K.MOD_ST.MODIFIER_STATE_ROOTED)
	local is_boss = info.mode == "boss"
	local neutral_farm = opts.is_neutral_farm == true

	for i = 1, n do
		local e = list[i]
		local spec = e.spec
		local k = e.key
		if combat.is_item_enabled(k, false) and Ability.IsReady(e.ab) and Ability.IsActivated(e.ab)
			and Ability.IsCastable(e.ab, mana) and not combat.is_guarded(me, e.ab, now) then
			local skip = false
			if neutral_farm then
				local is_sustain = spec.cat == "locket" or spec.cat == "wand" or spec.cat == "heal" or spec.cat == "heal_emg" or spec.cat == "mana"
				if K.NEUTRAL_SKIP_ITEMS[k] or (not is_sustain and not K.NEUTRAL_ALLOW_ITEMS[k]) then
					skip = true
				end
			end
			if spec.bkb_opt and not (opts.use_bkb and is_boss) then skip = true end
			if (spec.cat == "blink" or spec.cat == "dash") and (not opts.use_blink or rooted or atk_dist <= 480) then
				skip = true
			end
			if spec.after_spells and opts.allow_mom == false then skip = true end
			if spec.max_hp_pct and hp_pct > spec.max_hp_pct then skip = true end
			if spec.min_hp_pct and hp_pct < spec.min_hp_pct then skip = true end
			if spec.min_dist and atk_dist < spec.min_dist then skip = true end

			local casted = false
			local lock = (spec.instant or spec.cat == "buff") and 0.04 or 0.08
			local gap = (spec.instant or spec.cat == "buff") and 0.04 or 0.06

			if not skip and (spec.cat == "blink" or spec.cat == "dash") then
				local max_r = (e.range > 0 and e.range or combat.cast_range(e.ab, 1200))
				if atk_dist <= max_r + 220 then
					local pos = combat.offset_pos(ux, uy, uz, ax, ay, aoe.z, 220, max_r)
					casted = orders.cast_position(me, e.ab, pos, prio, 0.06, 0.06, false, "x6_pve_blink")
				end
			elseif not skip and spec.cat == "buff" then
				local ok_buff = true
				if k == "satanic" or k == "alchemist_gold_satanic" then
					ok_buff = icfg.satanic_en and hp_pct <= icfg.satanic_hp
				elseif k == "bloodstone" then
					ok_buff = icfg.bloodstone_en and hp_pct <= icfg.bloodstone_hp
				elseif k == "crellas_crozier" then
					ok_buff = icfg.crozier_en and hp_pct <= icfg.crozier_hp
				elseif k == "blade_mail" then
					ok_buff = icfg.blademail_en and hp_pct <= icfg.blademail_hp
				elseif k == "crimson_guard" or k == "pipe" then
					ok_buff = icfg.auras_en and hp_pct <= icfg.auras_hp
				elseif k == "solar_crest" or k == "pavise" or k == "ash_legion_shield" or k == "lotus_orb" or k == "spell_breaker" or k == "gale_guard" then
					ok_buff = icfg.shields_en and hp_pct <= icfg.shields_hp
				elseif k == "octarine_core" or k == "alchemist_gold_octarine" then
					ok_buff = icfg.octarine_en
				end
				if ok_buff and atk_dist <= (spec.self_range or 800) then
					if spec.cast == "auto" then
						casted = combat.cast_auto(me, e.ab, me, Vector(ux, uy, uz), ctx, { id = "x6_pve_buff" })
					else
						casted = orders.cast_no_target(me, e.ab, prio, lock, gap, false, "x6_pve_buff")
					end
				end
			elseif not skip and spec.cat == "locket" then
				if icfg.locket_en then
					local ch = Ability.GetCurrentCharges(e.ab) or 0
					if ch > 0 and (hp_pct <= icfg.locket_low_hp or (ch >= icfg.locket_charges and hp_pct < 98 and atk_dist <= (spec.range or 650))) then
						casted = combat.cast_auto(me, e.ab, me, Vector(ux, uy, uz), ctx, { id = "x6_pve_heal" })
					end
				end
			elseif not skip and spec.cat == "wand" then
				if icfg.wand_en then
					local ch = Ability.GetCurrentCharges(e.ab) or 0
					if ch >= icfg.wand_charges and hp_pct <= icfg.wand_hp and atk_dist <= (spec.self_range or 900) then
						casted = orders.cast_no_target(me, e.ab, prio, lock, gap, false, "x6_pve_wand")
					end
				end
			elseif not skip and spec.cat == "heal" then
				if icfg.meka_en and hp_pct <= icfg.meka_hp and atk_dist <= (spec.self_range or 850) then
					casted = orders.cast_no_target(me, e.ab, prio, lock, gap, false, "x6_pve_heal")
				end
			elseif not skip and spec.cat == "heal_emg" then
				if icfg.emg_en and hp_pct <= icfg.emg_hp and atk_dist <= (spec.self_range or 900) then
					casted = orders.cast_no_target(me, e.ab, prio, lock, gap, false, "x6_pve_emg")
				end
			elseif not skip and spec.cat == "mana" then
				if icfg.mana_en then
					local mana_pct = (mana / math.max(1, NPC.GetMaxMana(me) or 1)) * 100
					if mana_pct <= (icfg.mana_pct or 55) and atk_dist <= (spec.self_range or 1000) then
						casted = orders.cast_no_target(me, e.ab, prio, lock, gap, false, "x6_pve_mana")
					end
				end
			elseif not skip then
				local beh = Ability.GetBehavior(e.ab, false) or 0
				local is_no_t = spec.cast == "no_target" or (k == "veil_of_discord" and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0)
				local is_pt = spec.cast == "point" or (k == "veil_of_discord" and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0)
				if is_no_t then
					local r = e.range > 0 and e.range or combat.cast_range(e.ab, 750)
					if aoe_dist <= r then
						casted = orders.cast_no_target(me, e.ab, prio, lock, gap, false, "x6_pve_aoe")
					end
				elseif is_pt then
					local r = (e.range > 0 and e.range or combat.cast_range(e.ab, 600)) + bonus
					local ok_pt = true
					if k == "meteor_hammer" then
						ok_pt = (is_boss or #info.pack >= 2) and hp_pct >= 30
					end
					if ok_pt and aoe_dist <= r + 100 then
						local cpos = combat.clamp_pos(ux, uy, uz, aoe.x, aoe.y, aoe.z, r)
						local pt_lock = k == "meteor_hammer" and 1.35 or lock
						casted = orders.cast_position(me, e.ab, cpos, prio, pt_lock, gap, false, "x6_pve_pt")
					end
				else
					local tgt = info.targeted_tgt
					if tgt ~= nil and Entity.IsAlive(tgt) and not no_burst(tgt) then
						local untargetable = NPC.HasState(tgt, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE)
							or NPC.HasState(tgt, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE_ENEMY)
						local bkb_on = combat.is_bkb(tgt)
						local hp = Entity.GetHealth(tgt) or 0
						local min_hp = neutral_farm and 450 or 220
						if not untargetable and (not bkb_on or spec.bkb)
							and (is_boss or not K.EXPENSIVE_TARGET_ITEMS[k] or hp >= min_hp)
							and (not spec.magic_only or has_magic_follow(me, tgt, list, n, mana))
							and not item_debuff_active(tgt, k) then
							local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(tgt) or 24)
							local r = (e.range > 0 and e.range or combat.cast_range(e.ab, 600)) + bonus + hull
							if combat.unit_dist(me, tgt) <= r then
								casted = orders.cast_target(me, e.ab, tgt, prio, lock, gap, false, "x6_pve_tgt")
							end
						end
					end
				end
			end

			if casted then
				combat.guard_cast(me, e.ab, now, 0.22)
				return true
			end
		end
	end
	return false
end

function M.cast_pve_spells(me, info, ctx, hcfg, opts)
	if not opts or opts.use_spells == false or not combat.can_cast_spells(me) then return false end
	local now = ctx.now
	local prio = opts.prio or orders.PRIO.COMBO
	local ult_mode = opts.ult_mode or 0
	local is_boss = info.mode == "boss"
	local mana = NPC.GetMana(me) or 0
	local max_mana = math.max(1, NPC.GetMaxMana(me) or 1)
	local mana_pct = (mana / max_mana) * 100
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
	local atk = info.atk_tgt
	local ax, ay = Entity.GetAbsOriginXYZ(atk)
	local atk_dist = combat.dist2d(ux, uy, ax, ay)
	local aoe = info.aoe_pos
	local aoe_dist = combat.dist2d(ux, uy, aoe.x, aoe.y)
	local ping = ctx.ping or 0

	local bad_beh = K.AB_BEH.DOTA_ABILITY_BEHAVIOR_PASSIVE
		| K.AB_BEH.DOTA_ABILITY_BEHAVIOR_CHANNELLED
		| K.AB_BEH.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING

	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(me, i)
		if ab ~= nil and combat.ability_ready(me, ab, mana) and not combat.is_guarded(me, ab, now) then
			local name = Ability.GetName(ab) or ""
			if not is_skip_spell(name) and combat.is_ability_enabled(hcfg, name, false) then
				local is_ult = Ability.IsUltimate(ab)
				local ult_ok = (ult_mode == 2) or (ult_mode == 0 and is_boss)
				if not is_ult or ult_ok then
					local beh = Ability.GetBehavior(ab, false) or 0
					if name == "leshrac_pulse_nova_custom" or name == "leshrac_pulse_nova" then
						if not Ability.GetToggleState(ab) and atk_dist <= 500 and mana_pct >= 25 then
							if orders.toggle(me, ab, prio, 0.10, 0.10, false, "x6_pve_nova") then
								combat.guard_cast(me, ab, now, 0.40)
								return true
							end
						end
					elseif name == "tinker_march_of_the_machines_custom" and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING) ~= 0 then
						if not orders.has_pending_vec() and ctx.me_player ~= nil then
							local w_rng = combat.cast_range(ab, 900) + bonus
							if aoe_dist <= w_rng + 150 then
								local start_pos = combat.clamp_pos(ux, uy, uz, aoe.x, aoe.y, aoe.z, w_rng)
								local dx, dy = aoe.x - ux, aoe.y - uy
								local len = math.max(1, math.sqrt(dx * dx + dy * dy))
								local dir_pos = Vector(start_pos.x + dx / len * 250, start_pos.y + dy / len * 250, start_pos.z)
								local cp = Ability.GetCastPoint(ab, true) or 0.3
								if orders.cast_vector_pos(ctx.me_player, me, ab, start_pos, dir_pos, prio, cp + ping + 0.10, 0.12, false, "x6_pve_tk_w7") then
									combat.guard_cast(me, ab, now, 0.40)
									return true
								end
							end
						end
					elseif name == "tinker_rearm_custom" and mana_pct >= 25 and not NPC.HasModifier(me, "modifier_tinker_rearm_custom") then
						local ab_w = NPC.GetAbility(me, "tinker_march_of_the_machines_custom")
						local ab_q = NPC.GetAbility(me, "tinker_laser_custom")
						local ab_e = NPC.GetAbility(me, "tinker_deploy_turrets_custom")
						local ab_m = NPC.GetAbility(me, "tinker_heat_seeking_missile_custom")
						local need_r = (ab_w ~= nil and (Ability.GetCooldown(ab_w) or 0) > 1.0)
							or (ab_q ~= nil and (Ability.GetCooldown(ab_q) or 0) > 1.0)
							or (ab_e ~= nil and (Ability.GetCooldown(ab_e) or 0) > 1.0)
							or (ab_m ~= nil and (Ability.GetCooldown(ab_m) or 0) > 1.0)
						if need_r then
							if combat.is_item_enabled("soul_ring") and hp_pct >= 40 and (Entity.GetHealth(me) or 0) > 250
								and mana_pct < 90 and not NPC.HasState(me, K.MOD_ST.MODIFIER_STATE_MUTED) then
								local sr = NPC.GetItem(me, ITEM_PFX .. "soul_ring_custom", true) or NPC.GetItem(me, ITEM_PFX .. "soul_ring", true)
								if sr ~= nil and Item.IsItemEnabled(sr) and Ability.IsReady(sr) and not combat.is_guarded(me, sr, now) then
									if orders.cast_no_target(me, sr, prio, 0.04, 0.06, false, "x6_pve_tk_sr") then
										combat.guard_cast(me, sr, now, 0.40)
										return true
									end
								end
							end
							if orders.cast_no_target(me, ab, prio, 0.30, 0.18, false, "x6_pve_tk_r") then
								combat.guard_cast(me, ab, now, 0.55)
								return true
							end
						end
					elseif (beh & bad_beh) == 0 and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_TOGGLE) == 0 then
						local self_ok = not K.SELF_COST_SPELLS[name] or hp_pct >= 45
						local raze_rng = K.RAZE_RANGES[name]
						if self_ok and raze_rng ~= nil then
							local eff = combat.special(ab, "shadowraze_range", raze_rng)
							if math.abs(aoe_dist - eff) <= 225 and (NPC.GetTimeToFacePosition(me, aoe) or 1) <= 0.08 then
								local cp = Ability.GetCastPoint(ab, true) or 0.45
								if orders.cast_no_target(me, ab, prio, cp + ping + 0.05, 0.08, false, "x6_pve_raze") then
									combat.guard_cast(me, ab, now, 0.30)
									return true
								end
							end
						elseif self_ok and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_AUTOCAST) ~= 0 and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_ATTACK) ~= 0 then
							if not Ability.GetAutoCastState(ab) and not no_burst(atk) then
								local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(atk) or 24)
								local ar = (NPC.GetAttackRange(me) or 150) + (NPC.GetAttackRangeBonus(me) or 0) + hull
								if atk_dist <= ar + 80 and orders.cast_target(me, ab, atk, prio, 0.10, 0.08, false, "x6_pve_atksp") then
									combat.guard_cast(me, ab, now, 0.25)
									return true
								end
							end
						elseif self_ok then
							local is_no_t = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0
							local is_pt = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0
							local is_unit = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0
							local imm = Ability.GetImmunityType(ab) or 0
							local pierces_bkb = (imm == K.IMM_YES) or ((Ability.GetDamageType(ab) or 0) == 0)
							local cp = Ability.GetCastPoint(ab, true) or 0.15
							local ok = false

							if is_no_t then
								local r = combat.cast_range(ab, 0)
								if r <= 0 then
									r = combat.special(ab, "radius", 0)
									if r <= 0 then r = combat.special(ab, "aoe", 0) end
									if r <= 0 then r = combat.special(ab, "area_of_effect", 0) end
									if r <= 0 then r = combat.special(ab, "distance", 0) end
									if r <= 0 then r = 500 end
								else
									r = r + bonus
								end
								if atk_dist <= r - 20 and (not combat.is_bkb(atk) or pierces_bkb) then
									ok = orders.cast_no_target(me, ab, prio, cp + ping + 0.04, 0.08, false, "x6_pve_sp")
								end
							elseif is_unit then
								local tt_team = Ability.GetTargetTeam(ab, false) or 0
								local friendly_only = (tt_team & K.TT_FRIEND) ~= 0 and (tt_team & K.TT_ENEMY) == 0
								if friendly_only then
									if atk_dist <= 650 then
										ok = orders.cast_target(me, ab, me, prio, cp + ping + 0.04, 0.08, false, "x6_pve_sbuff")
									end
								else
									local tgt = info.targeted_tgt
									if tgt == nil and info.mode == "equal" and (Ability.GetCooldownLength(ab) or 0) <= 10 then
										tgt = atk
									end
									if tgt ~= nil and Entity.IsAlive(tgt) and not no_burst(tgt) then
										local tt_type = Ability.GetTargetType(ab, false) or 0
										local hero_only = (tt_type & K.TY_HERO) ~= 0
											and (tt_type & K.TY_CREEP) == 0
											and (tt_type & K.TY_BASIC) == 0
										local untarg = NPC.HasState(tgt, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE)
											or NPC.HasState(tgt, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE_ENEMY)
										if (not hero_only or NPC.IsConsideredHero(tgt)) and not untarg
											and (not combat.is_bkb(tgt) or pierces_bkb) then
											local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(tgt) or 24)
											local r = combat.cast_range(ab, 600) + bonus + hull
											if combat.unit_dist(me, tgt) <= r then
												if is_pt then
													local tx, ty, tz = Entity.GetAbsOriginXYZ(tgt)
													local pos = combat.clamp_pos(ux, uy, uz, tx, ty, tz, combat.cast_range(ab, 600) + bonus)
													ok = orders.cast_position(me, ab, pos, prio, cp + ping + 0.04, 0.08, false, "x6_pve_sp")
												else
													ok = orders.cast_target(me, ab, tgt, prio, cp + ping + 0.04, 0.08, false, "x6_pve_sp")
												end
											end
										end
									end
								end
							elseif is_pt then
								local r = combat.cast_range(ab, 600) + bonus
								if aoe_dist <= r + 150 and (not combat.is_bkb(atk) or pierces_bkb) then
									local cpos = combat.clamp_pos(ux, uy, uz, aoe.x, aoe.y, aoe.z, r)
									ok = orders.cast_position(me, ab, cpos, prio, cp + ping + 0.04, 0.08, false, "x6_pve_sp")
								end
							end

							if ok then
								combat.guard_cast(me, ab, now, 0.25)
								return true
							end
						end
					end
				end
			end
		end
	end
	return false
end

function M.run_pve_pack(me, pack, ctx, hcfg, opts)
	if me == nil or pack == nil or #pack == 0 then return nil end
	local cursor = (opts and opts.allow_auto_single) and nil or Input.GetWorldCursorPos()
	local hover_r = (opts and opts.hover_radius) or cfg.v.pve.hover_radius or 220
	local info = M.analyze_pack(me, pack, cursor, hover_r, opts and opts.allow_auto_single)
	if info.atk_tgt == nil then return info end

	if opts and opts.micro and ctx.me_player ~= nil and ctx.now >= ST.next_micro_t then
		ST.next_micro_t = ctx.now + 0.25
		local ills = farm_core.collect_farm_illusions(ctx)
		for i = 1, #ills do
			orders.attack(ctx.me_player, ills[i], info.atk_tgt, opts.prio or orders.PRIO.FARM, 0.12, 0.22, false, "x6_pve_micro")
		end
	end

	if not combat.is_unit_busy(me) then
		local item_opts = {
			use_items = opts.use_items,
			use_bkb = opts.use_bkb,
			use_blink = opts.use_blink,
			allow_mom = false,
			prio = opts.prio,
			is_neutral_farm = opts.is_neutral_farm,
		}
		if M.cast_pve_items(me, info, ctx, item_opts) then return info end
		if M.cast_pve_spells(me, info, ctx, hcfg, opts) then return info end
		item_opts.allow_mom = true
		if M.cast_pve_items(me, info, ctx, item_opts) then return info end
	end

	local prio = opts.prio or orders.PRIO.COMBO
	if prio >= orders.PRIO.COMBO then
		combat.orbwalk(me, info.atk_tgt, ctx, hcfg, { skip_extra = true, orbwalk = opts.orbwalk })
	elseif ctx.me_player ~= nil then
		orders.attack(ctx.me_player, me, info.atk_tgt, prio, 0.18, 0.16, false, "x6_pve_atk")
	end
	return info
end

local function has_enemy_hero_in_range(ctx, range)
	local enemies = ctx.enemies
	if #enemies == 0 then return false end
	local mx, my = ctx.me_x, ctx.me_y
	for i = 1, #enemies do
		local e = enemies[i]
		if combat.is_valid_target(e) then
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			if combat.dist2d(mx, my, ex, ey) <= range then
				return true
			end
		end
	end
	return false
end

local function log_no_pack_diag(me, ctx, center, radius)
	local now = ctx.now
	if not cfg.v.core.debug or now < ST.next_diag_t then return end
	ST.next_diag_t = now + 5.0
	local my_team = Entity.GetTeamNum(me)
	local raw_en = NPCs.InRadius(center, radius, my_team, K.TEAM_ENEMY, true, true)
	local raw_both = NPCs.InRadius(center, radius, my_team, K.TEAM_BOTH, true, true)
	local n_en = raw_en and #raw_en or 0
	local n_both = raw_both and #raw_both or 0
	local samples = {}
	local sn = 0
	if raw_both ~= nil then
		for i = 1, #raw_both do
			if sn >= 3 then break end
			local u = raw_both[i]
			if u ~= nil and u ~= me and Entity.IsAlive(u) then
				sn = sn + 1
				local un = NPC.GetUnitName(u) or "?"
				samples[sn] = string.format(
					"%s(tm=%s,st=%d,h=%d,il=%d,mi=%d,vis=%d,b=%d,w=%d)",
					un,
					tostring(Entity.GetTeamNum(u)),
					Entity.IsSameTeam(u, me) and 1 or 0,
					NPC.IsHero(u) and 1 or 0,
					NPC.IsIllusion(u) and 1 or 0,
					NPC.HasModifier(u, "modifier_illusion") and 1 or 0,
					NPC.IsVisible(u) and 1 or 0,
					M.is_boss(u) and 1 or 0,
					M.is_wave_creep(u) and 1 or 0
				)
			end
		end
	end
	local samples_str = sn > 0 and table.concat(samples, ";") or "none"
	local diag = {
		me_tm = my_team,
		me_il = NPC.IsIllusion(me) and 1 or 0,
		compat = ctx_mod.UMBRELLA_COMPAT and 1 or 0,
		raw_en = n_en,
		raw_both = n_both,
		s = samples_str,
	}
	log.info("pve no pack", diag)
end

function M.on_update(ctx)
	local pve = cfg.v.pve
	if not pve.enabled or not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.draw_tgt = nil
		return
	end

	local hcfg = get_active_hcfg(ctx.me_name)
	local pve_key = combat.key_down(pve.key_code, pve.key_code_alt)
	local active = pve_key
	if not active and pve.on_hero_combo and combat.is_key_down(hcfg) then
		if not has_enemy_hero_in_range(ctx, hcfg.range or 1400) then
			active = true
		end
	end

	if not active then
		ST.draw_tgt = nil
		return
	end

	local me = ctx.me
	local center = Vector(ctx.me_x, ctx.me_y, ctx.me_z)
	local pve_r = pve.range or 1200
	local pack = M.collect_pack(me, center, pve_r, pve.include_patrols, pve.include_neutrals)
	if #pack == 0 then
		log_no_pack_diag(me, ctx, center, pve_r)
		ST.draw_tgt = nil
		return
	end

	combat.mark_combo_active(ctx.now)
	local info = M.run_pve_pack(me, pack, ctx, hcfg, {
		use_items = pve.use_items,
		use_spells = pve.use_spells,
		ult_mode = pve.ult_mode or 0,
		use_bkb = pve.use_bkb,
		use_blink = pve.use_blink,
		orbwalk = pve.orbwalk,
		hover_radius = pve.hover_radius or 220,
		prio = orders.PRIO.COMBO,
		micro = cfg.v.core.auto_micro,
	})
	if info ~= nil then
		ST.draw_tgt = info.targeted_tgt or info.atk_tgt
		if info.mode == "boss" then
			ST.draw_label = "BOSS"
		elseif info.mode == "fat" then
			ST.draw_label = "FAT"
		else
			ST.draw_label = info.targeted_tgt ~= nil and "HOVER" or "WAVE"
		end
	end
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.draw_tgt == nil then return end
	if not cfg.v.pve.enabled or not cfg.v.pve.draw_target then return end
	if not Entity.IsEntity(ST.draw_tgt) or not Entity.IsAlive(ST.draw_tgt) then
		ST.draw_tgt = nil
		return
	end
	combat.draw_target(ctx.me, ST.draw_tgt, nil, ST.draw_label, true)
end

function M.on_game_end()
	ST.draw_tgt = nil
	ST.draw_label = "WAVE"
	ST.next_micro_t = 0
	ST.next_diag_t = 0
end

return M
