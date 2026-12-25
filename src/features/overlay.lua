local cfg = use("core.cfg")
local loc = use("core.loc")
local log = use("core.log")
local net = use("core.net")
local store = use("core.store")
local theme = use("ui.theme")

local M = {}

local ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 }
local MAX_ABILITIES = 7
local MAX_ITEMS = #ITEM_SLOTS

local SKIP_ABILITIES = {
	[""] = true,
	generic_hidden = true,
	ability_capture = true,
	twin_gate_portal_warp = true,
	abyssal_underlord_portal_warp = true,
	ability_lamp_use = true,
	ability_pluck_famango = true,
	high_five = true,
	mid_teleport = true,
	custom_bkb_effects = true,
	high_five_custom = true,
	custom_ability_smoke = true,
	custom_ability_observer = true,
	custom_ability_sentry = true,
	custom_ability_dust = true,
	custom_general_talents = true,
	generic_aoe_damage = true,
	donate_pet_ability = true,
}

local ABILITY_ICON_MAP = {
	monkey_king_primal_spring_early_custom = "monkey_king_primal_spring",
	marci_summon_custom_wisp_tether = "wisp_tether",
	void_spirit_dissimilate_custom_cancel = "void_spirit_dissimilate",
	skeleton_king_vampiric_aura_custom = "skeleton_king_bone_guard",
	ember_spirit_fire_remnant_burst = "ember_spirit_fire_remnant",
	alchemist_acid_spray_mixing = "alchemist_acid_spray",
	alchemist_enrage_potion = "alchemist_chemical_rage",
	crystal_maiden_arcane_aura = "crystal_maiden_brilliance_aura",
	crystal_maiden_freezing_field_legendary = "crystal_maiden_freezing_field",
	drow_ranger_wave_of_silence_custom_blink = "drow_ranger_wave_of_silence",
	jakiro_dual_breath = "jakiro_dual_breath",
	jakiro_liquid_fire_custom_legendary = "jakiro_liquid_fire",
	arc_warden_tempest_double_custom_reunion = "arc_warden_tempest_double",
	arc_warden_magnetic_field_custom_legendary = "arc_warden_magnetic_field",
	arc_warden_spark_wraith_custom_legendary = "arc_warden_spark_wraith",
	arc_warden_tempest_double_custom_legendary = "arc_warden_tempest_double",
	custom_queenofpain_scepter = "queenofpain_sonic_wave",
	custom_queenofpain_blood_pact = "queenofpain_scream_of_pain",
	furion_blooming_flare_custom = "furion_wrath_of_nature",
	razor_plasma_field_custom_clone = "razor_plasma_field",
	tinker_deploy_turrets_custom = "tinker_defense_matrix",
	zuus_stormkeeper_custom = "zuus_lightning_bolt",
	zuus_thundergods_wrath_custom_legendary = "zuus_thundergods_wrath",
	lina_light_strike_array_custom_legendary = "lina_flame_cloak",
	lina_scepter_custom = "lina_flame_cloak",
	skywrath_mage_scepter_shield_custom = "skywrath_mage_ancient_seal",
	leshrac_pulse_nova_custom_legendary = "leshrac_pulse_nova",
	leshrac_nihilism_custom = "leshrac_greater_lightning_storm",
	monkey_king_primal_spring_custom = "monkey_king_primal_spring",
	custom_phantom_assassin_stifling_dagger_legendary = "phantom_assassin_stifling_dagger",
	custom_phantom_assassin_coup_de_grace_legendary = "phantom_assassin_coup_de_grace",
	custom_phantom_assassin_fan_of_knives = "phantom_assassin_fan_of_knives",
	drow_ranger_glacier_custom = "drow_ranger_glacier",
	slark_pounce_custom_legendary = "slark_pounce",
	bloodseeker_blood_mist_custom = "bloodseeker_blood_mist",
	bloodseeker_rupture_custom_recast = "bloodseeker_rupture",
	bloodseeker_rupture_custom_legendary = "bloodseeker_rupture",
	custom_pudge_rot_legendary = "pudge_rot",
	custom_pudge_dismember_legendary = "pudge_dismember",
	custom_legion_commander_duel_scepter = "legion_commander_duel",
	kunkka_tidal_wave_custom = "kunkka_tidal_wave",
	kunkka_cannon_custom = "kunkka_ghostship",
	muerta_the_calling_custom_shard = "muerta_the_calling",
	hoodwink_hunters_boomerang_custom = "hoodwink_hunters_boomerang",
	hoodwink_decoy_custom = "hoodwink_decoy",
	ember_spirit_fire_remnant_custom_scepter_ability = "ember_spirit_fire_remnant",
	custom_puck_illusory_barrier = "puck_illusory_orb",
	custom_nevermore_shadowraze_close = "nevermore_shadowraze1",
	custom_nevermore_shadowraze_medium = "nevermore_shadowraze2",
	custom_nevermore_shadowraze_far = "nevermore_shadowraze3",
	morphling_adaptive_strike_custom = "morphling_adaptive_strike_agi",
	morphling_attribute_legendary_custom = "morphling_morph_agi",
	antimage_mana_overload_custom = "antimage_mana_void",
	custom_juggernaut_whirling_blade_custom = "juggernaut_blade_fury",
	custom_juggernaut_swift_slash = "juggernaut_swift_slash",
	custom_juggernaut_omnislash = "juggernaut_omni_slash",
	primal_beast_rock_throw_custom = "primal_beast_rock_throw",
	crystal_maiden_crystal_nova_custom_legendary = "crystal_maiden_crystal_nova",
	nyx_assassin_jolt_custom = "nyx_assassin_mana_burn",
	nyx_assassin_jolt_custom_legendary = "nyx_assassin_mana_burn",
	nyx_assassin_impale_custom_legendary = "nyx_assassin_impale",
	custom_huskar_burning_spear_legendary = "huskar_burning_spear",
	marci_dispose_hits = "marci_grapple",
	marci_summon_custom_wisp = "marci_guardian",
	mars_avatar_custom = "mars_gods_rebuke",
	mars_revenge_custom = "mars_arena_of_blood",
	mars_wall_custom = "mars_arena_of_blood",
	void_spirit_astral_replicant = "void_spirit_astral_step",
	alchemist_acid_spray_red_custom = "alchemist_acid_spray",
	alchemist_acid_spray_purple_custom = "alchemist_acid_spray",
	life_stealer_unfettered_custom = "life_stealer_rage",
	skeleton_king_hellfire_blast_custom_legendary = "skeleton_king_hellfire_blast",
	skeleton_king_reincarnation_custom_legendary = "skeleton_king_reincarnation",
	pangolier_heartpiercer_custom = "pangolier_lucky_shot",
	pangolier_gyroshell_custom_legendary = "pangolier_gyroshell",
	ogre_magi_shield_custom = "ogre_magi_smash",
	ogre_magi_bloodlust_custom_charge = "ogre_magi_bloodlust",
	night_stalker_midnight_feast_custom = "night_stalker_hunter_in_the_night",
	night_stalker_midnight_feast_custom_charge = "night_stalker_hunter_in_the_night",
	centaur_double_edge_custom_legendary = "centaur_double_edge",
	centaur_stampede_custom_legendary = "centaur_stampede",
	sniper_shrapnel_custom_4 = "sniper_shrapnel",
	witch_doctor_scepter_ability_custom = "witch_doctor_death_ward",
	troll_warlord_rampage_custom = "troll_warlord_berserkers_rage",
	bristleback_hairball_custom = "bristleback_viscous_nasal_goo",
	axe_culling_blade_custom_legendary = "axe_culling_blade",
	enigma_black_hole_custom_legendary = "enigma_black_hole",
	broodmother_shard_ability_custom = "broodmother_silken_bola",
	sandking_scorpion_strike_custom = "sandking_caustic_finale",
	sandking_burrowstrike_custom_reverse = "sandking_burrowstrike",
	snapfire_firesnap_cookie_custom_2 = "snapfire_firesnap_cookie",
	custom_terrorblade_terror_wave = "terrorblade_metamorphosis",
	terrorblade_demon_zeal_custom = "terrorblade_metamorphosis",
	antimage_spell_seal = "antimage_counterspell",
}

local item_icons = use("core.item_icons")

local C_WHITE = Color(255, 255, 255, 255)
local C_TEXT = Color(240, 240, 242, 255)
local C_MUTED = Color(160, 165, 174, 220)
local C_UNLEARNED = Color(150, 150, 150, 160)
local C_BG_AB = Color(14, 16, 18, 185)
local C_BG_IT = Color(14, 16, 18, 175)
local C_BG_PANEL = Color(14, 16, 18, 200)
local C_BORDER = Color(255, 255, 255, 38)
local C_BORDER_PANEL = Color(255, 255, 255, 32)
local C_BORDER_ULT = Color(235, 195, 75, 220)
local C_BORDER_NEUT = Color(175, 145, 235, 160)
local C_CD_MASK = Color(10, 12, 16, 160)
local C_CD_BAR = Color(240, 190, 75, 230)
local C_NOMANA = Color(35, 110, 235, 125)
local C_LVL_ON = Color(111, 214, 111, 230)
local C_LVL_OFF = Color(255, 255, 255, 35)
local C_READY = Color(111, 214, 111, 255)
local C_ACTIVE = Color(235, 195, 75, 255)
local C_GLYPH_CD = Color(235, 130, 120, 255)
local C_GLYPH_BAR = Color(235, 130, 120, 180)
local C_GLYPH_BAR_BG = Color(255, 255, 255, 24)
local C_HDR_BG = Color(255, 255, 255, 12)
local C_STUB_BG = Color(28, 32, 38, 220)

local UV_ZERO = Vec2(0, 0)
local UV_ONE = Vec2(1, 1)

local font_bold = nil
local font_reg = nil
local font_fa = nil

local hero_icons = {}
local ability_icons = {}

local enemy_pool = {}
local enemy_count = 0
local next_hero_scan = 0

local team_map = {}
local glyph_rows = {}
local glyph_count = 0
local last_glyph_mode = nil
local glyph_duration = 5
local glyph_base_cd = 360
local next_glyph_scan = 0
local last_net_ver = -1

local panel_pos_loaded = false
local panel_x = -1
local panel_y = 140
local panel_w = 154
local header_h = 22
local row_h = 24
local drag = { active = false, dx = 0, dy = 0 }

local fow_intel = {
	next_req = 0,
	next_scan = 0,
	rr_idx = 0,
	rows = {},
	count = 0,
}

local enemy_inv_sig = {}
local enemy_ps_track = {}
local logged_inventory = false
local last_options = -1

local C_BLUE_ORB = Color(85, 175, 255, 255)
local C_PURPLE_ORB = Color(195, 115, 255, 255)
local C_CDR_TXT = Color(125, 225, 195, 255)

local function ensure_fonts()
	if font_bold ~= nil then return end
	font_bold = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD)
	font_reg = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL)
	font_fa = Render.LoadFont("FontAwesomeEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 400)
end

local function load_valid_image(path)
	local h = Render.LoadImage(path)
	if h ~= nil and h > 0 then
		local sz = Render.ImageSize(h)
		if sz ~= nil and sz.x > 0 then
			return h
		end
	end
	return 0
end

local function get_hero_icon(unit_name)
	if type(unit_name) ~= "string" or unit_name == "" then return 0 end
	local cached = hero_icons[unit_name]
	if cached ~= nil then return cached end
	local h = load_valid_image("panorama/images/heroes/icons/" .. unit_name .. "_png.vtex_c")
	hero_icons[unit_name] = h
	return h
end

local function get_ability_icon(ab_name)
	if type(ab_name) ~= "string" or ab_name == "" then return 0 end
	local cached = ability_icons[ab_name]
	if cached ~= nil then return cached end

	local base = ab_name
	base = base:gsub("^custom_", "")
	base = base:gsub("_custom_legendary$", "")
	base = base:gsub("_scepter_ability$", "")
	base = base:gsub("_recast$", "")
	base = base:gsub("_legendary$", "")
	base = base:gsub("_burst$", "")
	base = base:gsub("_stop$", "")
	base = base:gsub("_custom%d*$", "")

	local mapped = ABILITY_ICON_MAP[ab_name] or ABILITY_ICON_MAP[base]
	local def_name = mapped or Ability.GetDefaultName(base)
	if def_name and (def_name:match("^custom_") or def_name:find("_custom", 1, true)) then def_name = base end
	local icon_name = (type(def_name) == "string" and def_name ~= "") and def_name or base
	local h = load_valid_image("panorama/images/spellicons/" .. icon_name .. "_png.vtex_c")
	if h == 0 and icon_name ~= base then
		h = load_valid_image("panorama/images/spellicons/" .. base .. "_png.vtex_c")
	end
	ability_icons[ab_name] = h
	return h
end

local function should_skip_ability(ab, name)
	if not name or SKIP_ABILITIES[name] then return true end
	if name:sub(1, 5) == "plus_" then return true end
	if name:sub(1, 9) == "seasonal_" then return true end
	if name:sub(1, 14) == "special_bonus_" then return true end
	if name:sub(1, 15) == "custom_ability_" then return true end
	if name:find("innate", 1, true) ~= nil then return true end
	if Ability.IsHidden(ab) or Ability.IsAttributes(ab) then return true end
	local t = Ability.GetType(ab)
	if t == Enum.AbilityTypes.ABILITY_TYPE_HIDDEN or t == Enum.AbilityTypes.ABILITY_TYPE_ATTRIBUTES then
		return true
	end
	return false
end

local function get_enemy_slot(idx)
	local slot = enemy_pool[idx]
	if slot ~= nil then return slot end
	slot = {
		hero = nil,
		pid = -1,
		orb_blue = 0,
		orb_max_b = 0,
		orb_purple = 0,
		orb_max_p = 0,
		cdr_pct = 0,
		cast_range = 0,
		ab_count = 0,
		it_count = 0,
		meta_count = 0,
		meta_parts = { {}, {}, {}, {} },
		abilities = {},
		items = {},
	}
	for i = 1, MAX_ABILITIES do
		slot.abilities[i] = {
			icon = 0,
			lvl = 0,
			max_lvl = 4,
			cd = 0,
			cd_len = 0,
			no_mana = false,
			charges = 0,
			is_ult = false,
			cd_txt = "",
			ch_txt = "",
		}
	end
	for i = 1, MAX_ITEMS do
		slot.items[i] = {
			icon = 0,
			cd = 0,
			cd_len = 0,
			no_mana = false,
			charges = 0,
			is_neutral = false,
			cd_txt = "",
			ch_txt = "",
		}
	end
	enemy_pool[idx] = slot
	return slot
end

local function cooldown(ab, charges)
	local cd = Ability.GetCooldown(ab) or 0
	local length = Ability.GetCooldownLength(ab) or 0
	if cd <= 0.05 and charges == 0 then
		local restore = Ability.ChargeRestoreTimeRemaining(ab) or 0
		if restore > 0.05 then return restore, math.max(restore, length) end
	end
	if cd <= 0.05 and length > 0 and (not charges or charges == 0) and not Ability.IsReady(ab) then
		local elapsed = Ability.SecondsSinceLastUse(ab)
		if elapsed and elapsed >= 0 then cd = math.max(0, length - elapsed) end
	end
	return cd, length
end

local function fmt_cd(cd)
	if cd <= 0.05 then return "" end
	return cd >= 10 and tostring(math.ceil(cd)) or string.format("%.1f", cd)
end

local function set_status(dst, ab, mana, charges, cd, length)
	dst.cd, dst.cd_len = cd, length
	dst.no_mana = (Ability.GetManaCost(ab) or 0) > mana
	dst.charges = charges
	dst.cd_txt = fmt_cd(cd)
	dst.ch_txt = charges > 0 and tostring(charges) or ""
end

local function scan_abilities(slot, h, mana)
	local count = 0
	for idx = 0, 23 do
		local ab = NPC.GetAbilityByIndex(h, idx)
		local name = ab and Ability.GetName(ab)
		if name and not should_skip_ability(ab, name) then
			local lvl = Ability.GetLevel(ab) or 0
			local beh = Ability.GetBehavior(ab, false) or 0
			local locked = (beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE) ~= 0
			local innate = Ability.IsInnate(ab) or Ability.IsInnatePassive(ab)
			local charges, cd, length = 0, 0, 0
			if lvl > 0 then
				charges = Ability.GetCurrentCharges(ab) or 0
				cd, length = cooldown(ab, charges)
			end
			local visible = lvl == 0 and not locked and not innate
			if lvl > 0 then
				visible = cd > 0 or length > 0 or not (innate or (locked and Ability.IsPassive(ab, false)))
			end
			if visible then
				local icon = get_ability_icon(name)
				if icon > 0 or not locked or cd > 0.05 then
					count = count + 1
					local dst = slot.abilities[count]
					dst.icon, dst.lvl = icon, lvl
					dst.max_lvl = Ability.GetMaxLevel(ab) or 4
					dst.is_ult = Ability.IsUltimate(ab)
					if lvl > 0 then
						set_status(dst, ab, mana, charges, cd, length)
					else
						dst.cd, dst.cd_len, dst.charges = 0, 0, 0
						dst.no_mana, dst.cd_txt, dst.ch_txt = false, "", ""
					end
					if count >= MAX_ABILITIES then break end
				end
			end
		end
	end
	return count
end

local function scan_items(slot, h, mana, show, now)
	local count, sig = 0, 0
	for i = 1, #ITEM_SLOTS do
		local idx = ITEM_SLOTS[i]
		local it = NPC.GetItemByIndex(h, idx)
		sig = sig * 131 + (it and Entity.GetIndex(it) or 0)
		if show and it and not Item.IsRecipe(it) then
			local name = Ability.GetName(it)
			if name and name ~= "" then
				count = count + 1
				local dst = slot.items[count]
				dst.icon = item_icons.get(name)
				dst.is_neutral = idx == 16
				local has_ch = Item.RequiresCharges(it) or Item.IsStackable(it)
				local charges = has_ch and (Item.GetCurrentCharges(it) or 0) or 0
				set_status(dst, it, mana, charges, cooldown(it))
			end
		end
	end
	if show and sig == 0 then
		local index = Entity.GetIndex(h)
		net.request_inventory(index)
		local age = net.synced_at and now - net.synced_at or -1
		local rows = net.data.inventory[tostring(index)]
		if rows and age >= 0 and age <= (cfg.v.core.net_interval or 0.5) + 0.2 then
			for i = 1, math.min(#rows, MAX_ITEMS) do
				local row = rows[i]
				count = count + 1
				local dst = slot.items[count]
				dst.icon = item_icons.get(row.name)
				dst.is_neutral = row.slot == 16
				dst.no_mana, dst.charges, dst.ch_txt = false, 0, ""
				dst.cd = math.max(0, (tonumber(row.cd) or 0) - age)
				dst.cd_txt = fmt_cd(dst.cd)
			end
		end
	end
	slot.it_count = count
	if show and cfg.v.core.debug and count > 0 and not logged_inventory then
		logged_inventory = true
		log.info("overlay inventory", { hero = NPC.GetUnitName(h), items = count, icon = slot.items[1].icon > 0, via = sig == 0 and "panorama" or "native" })
	end
	return sig
end

local function update_enemies(ctx, ov)
	local show_ab = ov.abilities
	local show_it = ov.items
	local show_meta = ov.orb_progress or ov.stats_cdr
	if not show_ab and not show_it and not show_meta then
		enemy_count = 0
		return
	end

	local enemies = ctx.enemies
	local sp_tbl = ov.orb_progress and net.data.spectator_points or nil
	local ps_tbl = ov.stats_cdr and net.data.player_stats or nil
	local count = 0
	for i = 1, #enemies do
		local h = enemies[i]
		if NPC.IsVisible(h) then
			count = count + 1
			local slot = get_enemy_slot(count)
			slot.hero = h
			local pid = Hero.GetPlayerID(h) or -1
			slot.pid = pid
			local pkey = tostring(pid)
			local spt = (pid >= 0 and type(sp_tbl) == "table") and sp_tbl[pkey] or nil
			if type(spt) == "table" then
				slot.orb_blue = tonumber(spt.blue) or 0
				slot.orb_max_b = tonumber(spt.max) or 0
				slot.orb_purple = tonumber(spt.purple) or 0
				slot.orb_max_p = tonumber(spt.max_p) or 0
			else
				slot.orb_blue, slot.orb_max_b, slot.orb_purple, slot.orb_max_p = 0, 0, 0, 0
			end
			local mana = NPC.GetMana(h) or 0
			slot.ab_count = show_ab and scan_abilities(slot, h, mana) or 0
			slot.it_count = 0
			local sig = (show_it or ov.stats_cdr) and scan_items(slot, h, mana, show_it, ctx.now) or 0
			local live_cr = ov.stats_cdr and math.max(0, math.floor((NPC.GetCastRangeBonus(h) or 0) + 0.5)) or 0
			slot.cast_range = live_cr
			if ov.stats_cdr then
				local hidx = Entity.GetIndex(h)
				local inv = enemy_inv_sig[hidx]
				if inv == nil then
					inv = { sig = sig, changed_t = 0 }
					enemy_inv_sig[hidx] = inv
				elseif inv.sig ~= sig then
					inv.sig = sig
					inv.changed_t = ctx.now
				end

				local pst = (pid >= 0 and type(ps_tbl) == "table") and ps_tbl[pkey] or nil
				local ps_cdr = 0
				local ps_cr = nil
				local ps_t = 0
				if type(pst) == "table" then
					local cdr_v = tonumber(pst.cdr) or 1
					ps_cdr = math.max(0, math.floor((1 - cdr_v) * 100 + 0.5))
					if pst.cast_range ~= nil then
						ps_cr = math.max(0, math.floor((tonumber(pst.cast_range) or 0) + 0.5))
					end
					local tr = enemy_ps_track[pkey]
					if tr == nil then
						tr = { cdr = ps_cdr, cr = ps_cr or 0, updated_t = ctx.now }
						enemy_ps_track[pkey] = tr
					elseif tr.cdr ~= ps_cdr or tr.cr ~= (ps_cr or 0) then
						tr.cdr = ps_cdr
						tr.cr = ps_cr or 0
						tr.updated_t = ctx.now
					end
					ps_t = tr.updated_t
				end

				local hi = math.max(0, math.min(95, NPC.GetModifierPropertyHighest(h, Enum.ModifierFunction.MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE) or 0))
				local st = math.max(0, math.min(95, NPC.GetModifierProperty(h, Enum.ModifierFunction.MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE_STACKING) or 0))
				local live_cdr = math.floor((1 - (1 - hi / 100) * (1 - st / 100)) * 100 + 0.5)
				local ps_fresh = (inv.changed_t == 0 or ps_t >= inv.changed_t or (ctx.now - inv.changed_t) >= 4.5)

				if type(pst) == "table" then
					slot.cdr_pct = ps_fresh and ps_cdr or math.max(ps_cdr, live_cdr)
				else
					slot.cdr_pct = live_cdr
				end

				if ps_cr ~= nil then
					slot.cast_range = ps_fresh and ps_cr or math.max(ps_cr, live_cr)
				else
					slot.cast_range = live_cr
				end
			else
				slot.cdr_pct = 0
			end
			local mn = 0
			if ov.orb_progress then
				if slot.orb_max_b > 0 then
					mn = mn + 1
					local mp = slot.meta_parts[mn]
					mp.txt = string.format("B:%d/%d", slot.orb_blue, slot.orb_max_b)
					mp.col = C_BLUE_ORB
				end
				if slot.orb_max_p > 0 then
					mn = mn + 1
					local mp = slot.meta_parts[mn]
					mp.txt = string.format("P:%d/%d", slot.orb_purple, slot.orb_max_p)
					mp.col = C_PURPLE_ORB
				end
			end
			if ov.stats_cdr then
				if slot.cdr_pct > 0 then
					mn = mn + 1
					local mp = slot.meta_parts[mn]
					mp.txt = string.format("CDR %d%%", slot.cdr_pct)
					mp.col = C_CDR_TXT
				end
				if slot.cast_range > 0 then
					mn = mn + 1
					local mp = slot.meta_parts[mn]
					mp.txt = string.format("+%dCR", slot.cast_range)
					mp.col = C_TEXT
				end
			end
			slot.meta_count = mn
		end
	end
	enemy_count = count
end

local function ensure_team_entry(team)
	local t = team_map[team]
	if t == nil then
		t = { heroes = {}, total_players = 0, elim_players = 0, eliminated = false }
		team_map[team] = t
	end
	return t
end

local function add_team_hero(entry, unit_name)
	if type(unit_name) ~= "string" or unit_name == "" then return end
	local list = entry.heroes
	for i = 1, #list do
		if list[i] == unit_name then return end
	end
	list[#list + 1] = unit_name
end

local function sort_glyph_rows(a, b)
	return a.team < b.team
end

local function set_glyph_row(index, team, data, entry)
	local row = glyph_rows[index]
	if not row then
		row = {}
		glyph_rows[index] = row
	end
	row.team = team
	row.ready = data and tonumber(data.ready) or nil
	row.cd = data and tonumber(data.cd) or glyph_base_cd
	local heroes = entry and entry.heroes
	row.icon1 = heroes and heroes[1] and get_hero_icon(heroes[1]) or 0
	row.icon2 = heroes and heroes[2] and get_hero_icon(heroes[2]) or 0
end

local function update_glyph(ctx)
	for _, t in pairs(team_map) do
		t.total_players = 0
		t.elim_players = 0
		t.eliminated = false
	end

	local heroes = ctx.all_heroes
	for i = 1, #heroes do
		local h = heroes[i]
		if h ~= nil and not NPC.IsIllusion(h) then
			local team = Entity.GetTeamNum(h)
			if team ~= nil and team >= 2 then
				local entry = ensure_team_entry(team)
				add_team_hero(entry, NPC.GetUnitName(h))
			end
		end
	end

	local players_heroes = net.data.players_heroes
	local networth = net.data.networth
	local players = Players.GetAll()
	for i = 1, #players do
		local p = players[i]
		if p ~= nil then
			local pid = Player.GetPlayerID(p)
			local team = Entity.GetTeamNum(p)
			if pid ~= nil and pid >= 0 and team ~= nil and team >= 2 then
				local entry = ensure_team_entry(team)
				entry.total_players = entry.total_players + 1
				local key = tostring(pid)
				local ph = players_heroes[key]
				if type(ph) == "table" and type(ph.hero) == "string" then
					add_team_hero(entry, ph.hero)
				end
				local nw = networth[key]
				if type(nw) == "table" then
					local place = tonumber(nw.place)
					if place ~= nil and place > 0 then
						entry.elim_players = entry.elim_players + 1
					end
				end
			end
		end
	end

	for _, t in pairs(team_map) do
		if t.total_players > 0 and t.elim_players >= t.total_players then
			t.eliminated = true
		end
	end

	local gdata = net.data.glyph
	if type(gdata.info) == "table" then
		local dur = tonumber(gdata.info.duration)
		local bcd = tonumber(gdata.info.cd)
		if dur ~= nil and dur > 0 then glyph_duration = dur end
		if bcd ~= nil and bcd > 0 then glyph_base_cd = bcd end
	end

	local cnt = 0
	local mine, has_enemy
	for k, v in pairs(gdata) do
		local team = tonumber(k)
		if team and team >= 2 and type(v) == "table" then
			if team == ctx.me_team then
				mine = v
			else
				has_enemy = true
				local entry = team_map[team]
				if not entry or not entry.eliminated then
					cnt = cnt + 1
					set_glyph_row(cnt, team, v, entry)
				end
			end
		end
	end

	-- Solo sessions publish only our team. Before game start only glyph.info exists.
	if not has_enemy and ctx.me_team >= 2 and (mine or type(gdata.info) == "table") then
		local own = ensure_team_entry(ctx.me_team)
		add_team_hero(own, ctx.me_name)
		cnt = 1
		set_glyph_row(cnt, ctx.me_team, mine, own)
	end

	for i = cnt + 1, #glyph_rows do
		glyph_rows[i] = nil
	end
	glyph_count = cnt
	if cnt > 1 then
		table.sort(glyph_rows, sort_glyph_rows)
	end
end

local function update_fow_inspect(ctx, now)
	local hidden = {}
	local seen_pid = {}
	local all_h = ctx.all_heroes
	for i = 1, #all_h do
		local h = all_h[i]
		if h ~= nil and h ~= ctx.me and not ctx.is_mk_soldier(h) and not NPC.IsIllusion(h) and Entity.IsAlive(h) then
			local team = Entity.GetTeamNum(h)
			if team ~= nil and team >= 2 and team ~= ctx.me_team and Entity.IsDormant(h) then
				local pid = Hero.GetPlayerID(h) or -1
				if pid >= 0 and not seen_pid[pid] then
					seen_pid[pid] = true
					hidden[#hidden + 1] = h
				end
			end
		end
	end

	if #hidden > 0 and now >= fow_intel.next_req then
		fow_intel.next_req = now + 2.0
		fow_intel.rr_idx = (fow_intel.rr_idx % #hidden) + 1
		local target = hidden[fow_intel.rr_idx]
		local pid = Hero.GetPlayerID(target) or -1
		if pid >= 0 then
			net.send_custom("stats_tooltip_request", { unit = Entity.GetIndex(target), request = pid })
		end
	end

	local tt_tbl = net.data.tooltip
	local cnt = 0
	if type(tt_tbl) == "table" then
		for i = 1, #hidden do
			local h = hidden[i]
			local pid = Hero.GetPlayerID(h) or -1
			local tt = pid >= 0 and tt_tbl[tostring(pid)] or nil
			if type(tt) == "table" then
				local tags = {}
				if type(tt.crits) == "table" and #tt.crits > 0 then
					tags[#tags + 1] = "CRIT"
				end
				if (tonumber(tt.accuracy) or 0) >= 70 then
					tags[#tags + 1] = "MKB"
				end
				if (tonumber(tt.attack_speed_bonus) or 0) >= 120 then
					tags[#tags + 1] = "+AS"
				end
				if (tonumber(tt.attack_lifesteal) or 0) >= 15 or (tonumber(tt.spell_lifesteal) or 0) >= 15 then
					tags[#tags + 1] = "LS"
				end
				if (tonumber(tt.cooldown) or 0) >= 15 then
					tags[#tags + 1] = string.format("CD%d%%", math.floor(tonumber(tt.cooldown) + 0.5))
				end
				if #tags > 0 then
					cnt = cnt + 1
					local r = fow_intel.rows[cnt] or {}
					fow_intel.rows[cnt] = r
					r.icon = get_hero_icon(NPC.GetUnitName(h))
					r.tags = table.concat(tags, " ")
				end
			end
		end
	end
	for i = cnt + 1, #fow_intel.rows do fow_intel.rows[i] = nil end
	fow_intel.count = cnt
end

function M.on_update(ctx)
	local ov = cfg.v.overlay
	if not ov.enabled or not ctx.in_game then
		last_options = -1
		drag.active = false
		enemy_count = 0
		glyph_count = 0
		fow_intel.count = 0
		return
	end

	local now = ctx.now
	local options = (ov.abilities and 1 or 0) + (ov.items and 2 or 0)
		+ (ov.orb_progress and 4 or 0) + (ov.stats_cdr and 8 or 0) + (ov.glyph and 16 or 0)
	if options ~= last_options then
		last_options = options
		next_hero_scan, next_glyph_scan = now, now
	end
	if ctx.me == nil then
		enemy_count, glyph_count, fow_intel.count = 0, 0, 0
		return
	end
	if now >= next_hero_scan then
		next_hero_scan = now + 0.15
		update_enemies(ctx, ov)
	end

	if not ov.glyph then
		drag.active = false
		glyph_count = 0
	elseif ctx.me_team >= 0 and (net.version ~= last_net_ver or now >= next_glyph_scan) then
		last_net_ver = net.version
		next_glyph_scan = now + 1.0
		update_glyph(ctx)
	end

	if ov.fow_inspect and ctx.me_team >= 0 and ctx.dota_time > 5 and net.version > 0
		and GameRules.GetGameState() == Enum.GameState.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS and not GameRules.IsPaused() then
		if now >= fow_intel.next_scan then
			fow_intel.next_scan = now + 0.25
			update_fow_inspect(ctx, now)
		end
	else
		fow_intel.count = 0
	end
end

local function fmt_mmss(sec)
	if sec < 0 then sec = 0 end
	local s = math.ceil(sec)
	local m = math.floor(s / 60)
	local r = s - m * 60
	return string.format("%d:%02d", m, r)
end

local ts_cache = {}
local ts_count = 0

local function text_size(font, fsize, txt)
	local t1 = ts_cache[font]
	if t1 == nil then
		t1 = {}
		ts_cache[font] = t1
	end
	local t2 = t1[fsize]
	if t2 == nil then
		t2 = {}
		t1[fsize] = t2
	end
	local v = t2[txt]
	if v ~= nil then return v end
	if ts_count > 512 then
		ts_cache = {}
		ts_count = 0
		t1 = {}
		ts_cache[font] = t1
		t2 = {}
		t1[fsize] = t2
	end
	v = Render.TextSize(font, fsize, txt)
	t2[txt] = v
	ts_count = ts_count + 1
	return v
end

local function draw_centered_text(font, fsize, txt, cx, cy, color)
	local ts = text_size(font, fsize, txt)
	local x = math.floor(cx - ts.x * 0.5 + 0.5)
	local y = math.floor(cy - ts.y * 0.5 + 0.5)
	Render.Text(font, fsize, txt, Vec2(x, y), color)
end

local function draw_icon_stub(p0, p1, sz, glyph, rounding, unlearned)
	Render.FilledRect(p0, p1, C_STUB_BG, rounding, Enum.DrawFlags.RoundCornersAll)
	draw_centered_text(font_fa, math.max(9, math.floor(sz * 0.52)), glyph, (p0.x + p1.x) * 0.5, (p0.y + p1.y) * 0.5, unlearned and C_UNLEARNED or C_MUTED)
end

local function draw_abilities_row(entry, cx, top_y, sz)
	local count = entry.ab_count
	local gap = 2
	local pad = 3
	local inner_w = count * sz + (count - 1) * gap
	local box_w = inner_w + pad * 2
	local box_h = sz + pad * 2 + 3
	local x0 = math.floor(cx - box_w * 0.5 + 0.5)
	local y0 = math.floor(top_y + 0.5)

	Render.FilledRect(Vec2(x0, y0), Vec2(x0 + box_w, y0 + box_h), C_BG_AB, 4, Enum.DrawFlags.RoundCornersAll)

	local cur_x = x0 + pad
	local iy = y0 + pad
	local fsize = math.max(9, math.floor(sz * 0.46))

	for i = 1, count do
		local ab = entry.abilities[i]
		local p0 = Vec2(cur_x, iy)
		local p1 = Vec2(cur_x + sz, iy + sz)
		local unlearned = ab.lvl <= 0
		local on_cd = ab.cd > 0.05
		local gray = unlearned and 1.0 or (on_cd and 0.75 or 0.0)
		local tint = unlearned and C_UNLEARNED or C_WHITE

		if ab.icon > 0 then
			Render.Image(ab.icon, p0, Vec2(sz, sz), tint, 3, Enum.DrawFlags.RoundCornersAll, UV_ZERO, UV_ONE, gray)
		else
			draw_icon_stub(p0, p1, sz, "\u{f0e7}", 3, unlearned)
		end

		if on_cd then
			Render.FilledRect(p0, p1, C_CD_MASK, 3, Enum.DrawFlags.RoundCornersAll)
			if ab.cd_len > 0 then
				local ratio = math.max(0.0, math.min(1.0, ab.cd / ab.cd_len))
				Render.FilledRect(Vec2(cur_x + 1, iy + sz - 2), Vec2(cur_x + 1 + (sz - 2) * ratio, iy + sz), C_CD_BAR, 0, Enum.DrawFlags.None)
			end
			draw_centered_text(font_bold, fsize, ab.cd_txt, cur_x + sz * 0.5, iy + sz * 0.5, C_TEXT)
		elseif ab.no_mana then
			Render.FilledRect(p0, p1, C_NOMANA, 3, Enum.DrawFlags.RoundCornersAll)
		end

		local border_col = (ab.is_ult and not unlearned and not on_cd) and C_BORDER_ULT or C_BORDER
		Render.Rect(p0, p1, border_col, 3, Enum.DrawFlags.RoundCornersAll, 1)

		if ab.charges > 0 then
			local cs = text_size(font_bold, 9, ab.ch_txt)
			Render.Text(font_bold, 9, ab.ch_txt, Vec2(cur_x + sz - cs.x - 1, iy + sz - cs.y + 1), C_TEXT)
		end

		local max_l = ab.max_lvl > 0 and ab.max_lvl or 4
		if max_l > 6 then max_l = 6 end
		local pip_y = iy + sz + 1
		local pip_w = math.max(1, math.floor((sz - (max_l - 1)) / max_l))
		if pip_w >= 2 then
			local px = cur_x + math.floor((sz - (max_l * pip_w + (max_l - 1))) * 0.5)
			for p = 1, max_l do
				local col = p <= ab.lvl and C_LVL_ON or C_LVL_OFF
				Render.FilledRect(Vec2(px, pip_y), Vec2(px + pip_w, pip_y + 2), col, 0, Enum.DrawFlags.None)
				px = px + pip_w + 1
			end
		elseif ab.lvl > 0 then
			local fill = math.min(1.0, ab.lvl / max_l)
			Render.FilledRect(Vec2(cur_x, pip_y), Vec2(cur_x + sz * fill, pip_y + 2), C_LVL_ON, 0, Enum.DrawFlags.None)
		end

		cur_x = cur_x + sz + gap
	end

	return box_h
end

local function draw_items_row(entry, cx, top_y, isz)
	local count = entry.it_count
	local gap = 2
	local pad = 3
	local inner_w = count * isz + (count - 1) * gap
	local box_w = inner_w + pad * 2
	local box_h = isz + pad * 2
	local x0 = math.floor(cx - box_w * 0.5 + 0.5)
	local y0 = math.floor(top_y + 0.5)

	Render.FilledRect(Vec2(x0, y0), Vec2(x0 + box_w, y0 + box_h), C_BG_IT, 4, Enum.DrawFlags.RoundCornersAll)

	local cur_x = x0 + pad
	local iy = y0 + pad
	local fsize = math.max(8, math.floor(isz * 0.48))

	for i = 1, count do
		local it = entry.items[i]
		local p0 = Vec2(cur_x, iy)
		local p1 = Vec2(cur_x + isz, iy + isz)
		local on_cd = it.cd > 0.05
		local gray = on_cd and 0.75 or 0.0
		local rounding = it.is_neutral and math.floor(isz * 0.5) or 3

		if it.icon > 0 then
			Render.Image(it.icon, p0, Vec2(isz, isz), C_WHITE, rounding, Enum.DrawFlags.RoundCornersAll, UV_ZERO, UV_ONE, gray)
		else
			draw_icon_stub(p0, p1, isz, "\u{f0b1}", rounding)
		end

		if on_cd then
			Render.FilledRect(p0, p1, C_CD_MASK, rounding, Enum.DrawFlags.RoundCornersAll)
			draw_centered_text(font_bold, fsize, it.cd_txt, cur_x + isz * 0.5, iy + isz * 0.5, C_TEXT)
		elseif it.no_mana then
			Render.FilledRect(p0, p1, C_NOMANA, rounding, Enum.DrawFlags.RoundCornersAll)
		end

		local bcol = it.is_neutral and C_BORDER_NEUT or C_BORDER
		Render.Rect(p0, p1, bcol, rounding, Enum.DrawFlags.RoundCornersAll, 1)

		if it.charges > 0 then
			local cs = text_size(font_bold, 8, it.ch_txt)
			Render.Text(font_bold, 8, it.ch_txt, Vec2(cur_x + isz - cs.x - 1, iy + isz - cs.y + 1), C_TEXT)
		end

		cur_x = cur_x + isz + gap
	end
end

local function ensure_panel_pos(screen, total_h)
	if not panel_pos_loaded then
		panel_pos_loaded = true
		local sx = store.read_int("x6_next_overlay", "glyph_x", -1)
		local sy = store.read_int("x6_next_overlay", "glyph_y", -1)
		panel_x = sx >= 0 and sx or math.floor(screen.x - panel_w - 16)
		panel_y = sy >= 0 and sy or 140
	end
	if drag.active and Menu.Opened() then drag.active = false end
	if drag.active then
		local mx, my = Input.GetCursorPos()
		panel_x = math.floor(mx - drag.dx + 0.5)
		panel_y = math.floor(my - drag.dy + 0.5)
	end
	if panel_x < 4 then panel_x = 4 end
	if panel_y < 4 then panel_y = 4 end
	local max_x = math.max(4, math.floor(screen.x - panel_w - 4))
	local max_y = math.max(4, math.floor(screen.y - total_h - 4))
	if panel_x > max_x then panel_x = max_x end
	if panel_y > max_y then panel_y = max_y end
end

local function draw_glyph_panel(ctx)
	if glyph_count <= 0 then return end
	local screen = Render.ScreenSize()
	local total_h = header_h + glyph_count * row_h + 4
	ensure_panel_pos(screen, total_h)
	if cfg.v.core.debug then
		local first = glyph_rows[1]
		local mode = first.team ~= ctx.me_team and "enemy" or (first.ready and "own" or "waiting")
		if mode ~= last_glyph_mode then
			last_glyph_mode = mode
			log.info("overlay glyph", { mode = mode, rows = glyph_count, team = first.team, x = panel_x, y = panel_y })
		end
	end

	local x = panel_x
	local y = panel_y
	local p0 = Vec2(x, y)
	local p1 = Vec2(x + panel_w, y + total_h)

	theme.draw_frame(x, y, panel_w, total_h, header_h, false, nil)

	local gsz = text_size(font_fa, 11, "\u{f3ed}")
	Render.Text(font_fa, 11, "\u{f3ed}", Vec2(x + 8, math.floor(y + (header_h - gsz.y) * 0.5)), C_TEXT)
	local title = loc.t(glyph_rows[1].team == ctx.me_team and "x6_ov_glyph_own" or "x6_ov_glyph_title")
	local tsz = text_size(font_bold, 11, title)
	Render.Text(font_bold, 11, title, Vec2(x + 24, math.floor(y + (header_h - tsz.y) * 0.5)), C_TEXT)

	local ry = y + header_h + 2
	local ready_txt = loc.t("x6_ov_glyph_ready")
	local active_pfx = loc.t("x6_ov_glyph_active")
	local dota_t = ctx.dota_time

	for i = 1, glyph_count do
		local row = glyph_rows[i]
		local ix = x + 8
		local iy = ry + 3
		if row.icon1 > 0 then
			Render.Image(row.icon1, Vec2(ix, iy), Vec2(18, 18), C_WHITE, 9, Enum.DrawFlags.RoundCornersAll, UV_ZERO, UV_ONE, 0)
		else
			draw_icon_stub(Vec2(ix, iy), Vec2(ix + 18, iy + 18), 18, "\u{f007}", 9)
		end
		if row.icon2 > 0 then
			Render.Image(row.icon2, Vec2(ix + 13, iy + 2), Vec2(16, 16), C_WHITE, 8, Enum.DrawFlags.RoundCornersAll, UV_ZERO, UV_ONE, 0)
		end

		local rem = row.ready and (row.ready - dota_t)
		local status_txt
		local status_col
		local bar_ratio = 0

		if rem == nil then
			status_txt = loc.t("x6_ov_glyph_wait")
			status_col = C_MUTED
		elseif row.cd > 0 and row.cd == glyph_base_cd and rem > 0 and (row.cd - rem) < glyph_duration then
			local act_rem = glyph_duration - (row.cd - rem)
			local qk = math.floor(math.max(0, act_rem) * 10)
			if row.q_key ~= qk or row.q_mode ~= 1 or row.q_pfx ~= active_pfx then
				row.q_key = qk
				row.q_mode = 1
				row.q_pfx = active_pfx
				row.status_txt = string.format("%s %.1fs", active_pfx, qk * 0.1)
			end
			status_txt = row.status_txt
			status_col = C_ACTIVE
			bar_ratio = math.max(0, math.min(1, act_rem / glyph_duration))
		elseif rem <= 0 then
			status_txt = ready_txt
			status_col = C_READY
		else
			local qk = math.ceil(rem)
			if row.q_key ~= qk or row.q_mode ~= 2 then
				row.q_key = qk
				row.q_mode = 2
				row.status_txt = fmt_mmss(qk)
			end
			status_txt = row.status_txt
			status_col = C_GLYPH_CD
			if row.cd > 0 then
				bar_ratio = math.max(0, math.min(1, 1 - (rem / row.cd)))
			end
		end

		local ssz = text_size(font_bold, 11, status_txt)
		Render.Text(font_bold, 11, status_txt, Vec2(x + panel_w - ssz.x - 8, math.floor(ry + (row_h - ssz.y) * 0.5 - 1)), status_col)

		if bar_ratio > 0 then
			local bx0 = x + 32
			local bx1 = x + panel_w - 8
			local by = ry + row_h - 3
			Render.FilledRect(Vec2(bx0, by), Vec2(bx1, by + 2), C_GLYPH_BAR_BG, 1, Enum.DrawFlags.RoundCornersAll)
			local bar_col = status_col == C_ACTIVE and C_ACTIVE or C_GLYPH_BAR
			Render.FilledRect(Vec2(bx0, by), Vec2(bx0 + (bx1 - bx0) * bar_ratio, by + 2), bar_col, 1, Enum.DrawFlags.RoundCornersAll)
		end

		ry = ry + row_h
	end
end

local meta_widths = { 0, 0, 0, 0 }

local function draw_meta_strip(entry, cx, top_y)
	local pn = entry.meta_count
	if pn == 0 then return end
	local mp = entry.meta_parts

	local pad = 5
	local gap = 6
	local total_w = pad * 2
	for i = 1, pn do
		local sz = text_size(font_bold, 10, mp[i].txt)
		meta_widths[i] = sz.x
		total_w = total_w + sz.x + (i > 1 and gap or 0)
	end

	local h = 15
	local x0 = math.floor(cx - total_w * 0.5 + 0.5)
	local y0 = math.floor(top_y + 0.5)
	Render.FilledRect(Vec2(x0, y0), Vec2(x0 + total_w, y0 + h), C_BG_IT, 4, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(x0, y0), Vec2(x0 + total_w, y0 + h), C_BORDER, 4, Enum.DrawFlags.RoundCornersAll, 1)

	local cur_x = x0 + pad
	for i = 1, pn do
		Render.Text(font_bold, 10, mp[i].txt, Vec2(cur_x, y0 + 2), mp[i].col)
		cur_x = cur_x + meta_widths[i] + gap
	end
end

local function draw_fow_intel_panel(ctx)
	if fow_intel.count <= 0 then return end
	local screen = Render.ScreenSize()
	local glyph_h = (cfg.v.overlay.glyph and glyph_count > 0) and (header_h + glyph_count * row_h + 10) or 0
	local total_h = header_h + fow_intel.count * 22 + 4
	ensure_panel_pos(screen, glyph_h + total_h)
	local x = panel_x
	local y = panel_y + glyph_h
	local p0 = Vec2(x, y)
	local p1 = Vec2(x + panel_w, y + total_h)

	theme.draw_frame(x, y, panel_w, total_h, header_h, false, nil)
	Render.Text(font_bold, 11, loc.t("x6_ov_fow_intel_title"), Vec2(x + 8, y + 5), C_ACTIVE)

	local ry = y + header_h + 2
	for i = 1, fow_intel.count do
		local row = fow_intel.rows[i]
		if row.icon > 0 then
			Render.Image(row.icon, Vec2(x + 8, ry + 2), Vec2(16, 16), C_WHITE, 8, Enum.DrawFlags.RoundCornersAll, UV_ZERO, UV_ONE, 0)
		end
		Render.Text(font_bold, 10, row.tags, Vec2(x + 28, ry + 4), C_TEXT)
		ry = ry + 22
	end
end

function M.on_draw(ctx)
	local ov = cfg.v.overlay
	if not ov.enabled or not ctx.in_game then return end
	ensure_fonts()
	theme.refresh(ctx.now)
	local tc = theme.C
	C_BG_PANEL = tc.bg
	C_HDR_BG = tc.hdr
	C_BORDER_PANEL = tc.bd
	C_MUTED = tc.t3
	C_TEXT = tc.t1
	C_READY = tc.ok
	C_ACTIVE = tc.warn
	C_GLYPH_CD = tc.danger

	local show_ab = ov.abilities
	local show_it = ov.items
	local show_meta = ov.orb_progress or ov.stats_cdr
	if show_ab or show_it or show_meta then
		local ab_sz = ov.icon_size
		local it_sz = ov.ov_item_size
		for i = 1, enemy_count do
			local entry = enemy_pool[i]
			local h = entry.hero
			if h ~= nil and Entity.IsEntity(h) and Entity.IsAlive(h) and not Entity.IsDormant(h) and NPC.IsVisible(h) then
				local wx, wy, wz = Entity.GetAbsOriginXYZ(h)
				local pos, vis = Render.WorldToScreen(Vector(wx, wy, wz))
				if vis then
					local cx = math.floor(pos.x + 0.5)
					local cur_y = math.floor(pos.y + 0.5) + 16
					if show_ab and entry.ab_count > 0 then
						local h_ab = draw_abilities_row(entry, cx, cur_y, ab_sz)
						cur_y = cur_y + h_ab + 2
					end
					if show_it and entry.it_count > 0 then
						draw_items_row(entry, cx, cur_y, it_sz)
						cur_y = cur_y + it_sz + 8
					end
					if show_meta then
						draw_meta_strip(entry, cx, cur_y)
					end
				end
			end
		end
	end

	if ov.glyph then
		draw_glyph_panel(ctx)
	end
	if ov.fow_inspect then
		draw_fow_intel_panel(ctx)
	end
end

function M.on_key(data)
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then drag.active = false; return true end
	local ov = cfg.v.overlay
	local has_glyph = ov.glyph and glyph_count > 0
	local has_fow = ov.fow_inspect and fow_intel.count > 0
	if not ov.enabled or Menu.Opened() or (not has_glyph and not has_fow) then drag.active = false; return true end
	if data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end

	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN then
		if not Input.IsInputCaptured() and panel_x >= 0 and Input.IsCursorInRect(panel_x, panel_y, panel_w, header_h) then
			local mx, my = Input.GetCursorPos()
			drag.active = true
			drag.dx = mx - panel_x
			drag.dy = my - panel_y
			return false
		end
	elseif data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP and drag.active then
		drag.active = false
		store.write_int("x6_next_overlay", "glyph_x", panel_x)
		store.write_int("x6_next_overlay", "glyph_y", panel_y)
		return false
	end
	return true
end

function M.on_game_end()
	for i = 1, #enemy_pool do
		enemy_pool[i].hero = nil
	end
	enemy_count = 0
	glyph_count = 0
	fow_intel.count = 0
	fow_intel.next_req = 0
	fow_intel.next_scan = 0
	fow_intel.rr_idx = 0
	next_hero_scan = 0
	next_glyph_scan = 0
	last_net_ver = -1
	last_glyph_mode = nil
	drag.active = false
	team_map = {}
	enemy_inv_sig = {}
	enemy_ps_track = {}
	logged_inventory = false
	last_options = -1
	ability_icons = {}
	hero_icons = {}
	item_icons.clear()
	ts_cache = {}
	ts_count = 0
end

return M
