local cfg = use("core.cfg")
local loc = use("core.loc")
local log = use("core.log")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {
	watching_particles = false,
}

local K = {
	ITEM_PREFIX = "it" .. "em_",
	ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	MAX_SCAN_DIST = 1500,
	CHECK_STATES = {
		[Enum.ModifierState.MODIFIER_STATE_STUNNED] = true,
		[Enum.ModifierState.MODIFIER_STATE_HEXED] = true,
		[Enum.ModifierState.MODIFIER_STATE_NIGHTMARED] = true,
		[Enum.ModifierState.MODIFIER_STATE_TAUNTED] = true,
		[Enum.ModifierState.MODIFIER_STATE_FEARED] = true,
		[Enum.ModifierState.MODIFIER_STATE_FROZEN] = true,
		[Enum.ModifierState.MODIFIER_STATE_ROOTED] = true,
		[Enum.ModifierState.MODIFIER_STATE_TETHERED] = true,
		[Enum.ModifierState.MODIFIER_STATE_SILENCED] = true,
		[Enum.ModifierState.MODIFIER_STATE_INVULNERABLE] = true,
		[Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME] = true,
		[Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE] = true,
		[Enum.ModifierState.MODIFIER_STATE_DEBUFF_IMMUNE] = true,
	},
	NO_THINK_STATES = {
		Enum.ModifierState.MODIFIER_STATE_STUNNED,
		Enum.ModifierState.MODIFIER_STATE_HEXED,
		Enum.ModifierState.MODIFIER_STATE_NIGHTMARED,
		Enum.ModifierState.MODIFIER_STATE_FEARED,
		Enum.ModifierState.MODIFIER_STATE_TAUNTED,
		Enum.ModifierState.MODIFIER_STATE_FROZEN,
		Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME,
		Enum.ModifierState.MODIFIER_STATE_INVULNERABLE,
	},
	REFLECT_MODS = {
		modifier_item_lotus_orb_active = true,
		modifier_item_lotus_orb_custom_reflect = true,
		modifier_alchemist_gold_shiva_custom_reflect = true,
		modifier_antimage_counterspell = true,
		modifier_antimage_counterspell_custom_active = true,
	},
	CC_ITEMS = {
		sheepstick = { is_item = true, cat = "hard", cast = "target", prio = 94, linken = true, pierces_bkb = false, label = "Hex" },
		abyssal_blade = { is_item = true, cat = "hard", cast = "target", prio = 92, bkb_prio = 115, linken = true, pierces_bkb = true, label = "Abyssal" },
		meteor_hammer = { is_item = true, cat = "hard", cast = "point", prio = 96, linken = false, pierces_bkb = false, delay = 1.7, delay_key = "max_duration", delay_extra_key = "land_time", delay_extra = 0.5, aoe = 400, label = "Meteor" },
		starforge_seal = { is_item = true, cat = "hard", cast = "point", prio = 98, linken = false, pierces_bkb = false, delay = 1.5, delay_key = "max_duration", aoe = 400, label = "Starforge" },
		alchemist_gold_khanda = { is_item = true, cat = "hard", cast = "point", prio = 98, linken = false, pierces_bkb = true, delay = 1.5, delay_key = "max_duration", aoe = 400, label = "Gold Khanda" },
		alchemist_gold_shiva = { is_item = true, cat = "hard", cast = "no_target", prio = 84, linken = false, pierces_bkb = false, radius = 950, speed = 1000, label = "Gold Shiva" },
		gungir = { is_item = true, cat = "root", cast = "point", prio = 78, linken = true, pierces_bkb = true, speed = 2400, speed_key = "projectile_speed", aoe = 350, label = "Gleipnir" },
		rod_of_atos = { is_item = true, cat = "root", cast = "target", prio = 75, linken = true, pierces_bkb = false, speed = 1500, speed_key = "projectile_speed", label = "Atos" },
		celestial_spear = { is_item = true, cat = "root", cast = "target", prio = 68, linken = true, pierces_bkb = false, speed = 1800, speed_key = "projectile_speed", label = "Spear" },
		alchemist_gold_daedalus = { is_item = true, cat = "root", cast = "target", prio = 70, linken = true, pierces_bkb = false, speed = 1800, speed_key = "projectile_speed", label = "Gold Daedalus" },
		bloodthorn = { is_item = true, cat = "silence", cast = "target", prio = 62, linken = true, pierces_bkb = false, label = "Bloodthorn" },
		orchid = { is_item = true, cat = "silence", cast = "target", prio = 60, linken = true, pierces_bkb = false, label = "Orchid" },
	},
	CC_SPELLS = {
		ogre_magi_fireblast = { is_item = false, cat = "hard", cast = "target", prio = 94, linken = true, pierces_bkb = false, label = "Fireblast" },
		ogre_magi_unrefined_fireblast = { is_item = false, cat = "hard", cast = "target", prio = 92, linken = true, pierces_bkb = false, label = "Unrefined" },
		sven_storm_bolt = { is_item = false, cat = "hard", cast = "target", prio = 94, linken = true, pierces_bkb = false, speed = 1000, speed_key = "bolt_speed", label = "Storm Bolt" },
		skeleton_king_hellfire_blast = { is_item = false, cat = "hard", cast = "target", prio = 94, linken = true, pierces_bkb = false, speed = 1200, speed_key = "blast_speed", label = "Wraithfire" },
		witch_doctor_paralyzing_cask = { is_item = false, cat = "hard", cast = "target", prio = 92, linken = true, pierces_bkb = false, speed = 1000, speed_key = "speed", label = "Cask" },
		enigma_malefice = { is_item = false, cat = "hard", cast = "target", prio = 90, linken = true, pierces_bkb = false, label = "Malefice" },
		night_stalker_void = { is_item = false, cat = "hard", cast = "target", prio = 88, linken = true, pierces_bkb = false, night_only = true, label = "Void" },
		invoker_cold_snap = { is_item = false, cat = "hard", cast = "target", prio = 82, linken = true, pierces_bkb = false, label = "Cold Snap" },
		centaur_hoof_stomp = { is_item = false, cat = "hard", cast = "no_target", prio = 95, linken = false, pierces_bkb = false, delay = 0.5, delay_key = "windup_time", radius = 325, radius_key = "radius", label = "Hoof Stomp" },
		axe_berserkers_call = { is_item = false, cat = "hard", cast = "no_target", prio = 95, bkb_prio = 115, linken = false, pierces_bkb = true, radius = 300, radius_key = "radius", label = "Call" },
		leshrac_split_earth = { is_item = false, cat = "hard", cast = "point", prio = 95, linken = false, pierces_bkb = false, delay = 0.1, delay_key = "delay", aoe = 200, label = "Split Earth" },
		lina_light_strike_array = { is_item = false, cat = "hard", cast = "point", prio = 95, linken = false, pierces_bkb = false, delay = 0.5, delay_key = "light_strike_array_delay_time", aoe = 250, label = "LSA" },
		kunkka_torrent = { is_item = false, cat = "hard", cast = "point", prio = 96, linken = false, pierces_bkb = false, delay = 1.6, delay_key = "delay", aoe = 250, label = "Torrent" },
		jakiro_ice_path = { is_item = false, cat = "hard", cast = "point", prio = 94, linken = false, pierces_bkb = false, delay = 0.5, delay_key = "path_delay", aoe = 150, label = "Ice Path" },
		nyx_assassin_impale = { is_item = false, cat = "hard", cast = "point", prio = 94, linken = false, pierces_bkb = false, speed = 1600, speed_key = "speed", aoe = 140, label = "Impale" },
		monkey_king_boundless_strike = { is_item = false, cat = "hard", cast = "point", prio = 92, linken = false, pierces_bkb = false, aoe = 150, label = "Boundless" },
		sandking_burrowstrike = { is_item = false, cat = "hard", cast = "point", prio = 95, linken = true, pierces_bkb = false, speed = 2000, aoe = 150, label = "Burrowstrike" },
		marci_grapple = { is_item = false, cat = "hard", cast = "target", prio = 93, linken = true, pierces_bkb = false, label = "Dispose" },
		pudge_dismember = { is_item = false, cat = "hard", cast = "target", prio = 93, bkb_prio = 116, linken = true, pierces_bkb = true, label = "Dismember" },
		primal_beast_pulverize = { is_item = false, cat = "hard", cast = "target", prio = 93, bkb_prio = 116, linken = true, pierces_bkb = true, label = "Pulverize" },
		morphling_adaptive_strike = { is_item = false, cat = "hard", cast = "target", prio = 89, linken = true, pierces_bkb = false, speed = 1150, speed_key = "projectile_speed", label = "Adaptive Strike" },
		mars_spear = { is_item = false, cat = "hard", cast = "point", prio = 90, linken = false, pierces_bkb = false, speed = 1400, speed_key = "spear_speed", aoe = 125, label = "Spear" },
		hoodwink_bushwhack = { is_item = false, cat = "hard", cast = "point", prio = 93, linken = false, pierces_bkb = false, speed = 1300, speed_key = "projectile_speed", aoe = 265, label = "Bushwhack" },
		invoker_deafening_blast = { is_item = false, cat = "hard", cast = "point", prio = 86, linken = false, pierces_bkb = false, speed = 1100, speed_key = "travel_speed", aoe = 175, label = "Deafening" },
		kunkka_ghostship = { is_item = false, cat = "hard", cast = "point", prio = 91, linken = false, pierces_bkb = false, delay = 2.7, aoe = 425, label = "Ghostship" },
		bane_nightmare = { is_item = false, cat = "hard", cast = "target", prio = 78, linken = true, pierces_bkb = false, label = "Nightmare" },
		snapfire_firesnap_cookie = { is_item = false, cat = "hard", cast = "point", prio = 92, linken = false, pierces_bkb = false, delay = 0.3, aoe = 300, label = "Cookie" },
		crystal_maiden_frostbite = { is_item = false, cat = "root", cast = "target", prio = 84, linken = true, pierces_bkb = false, label = "Frostbite" },
		ember_spirit_searing_chains = { is_item = false, cat = "root", cast = "no_target", prio = 84, linken = false, pierces_bkb = false, radius = 400, radius_key = "radius", label = "Chains" },
		furion_sprout = { is_item = false, cat = "root", cast = "point", prio = 76, linken = false, pierces_bkb = false, aoe = 200, label = "Sprout" },
		puck_dream_coil = { is_item = false, cat = "root", cast = "point", prio = 88, linken = false, pierces_bkb = false, aoe = 375, label = "Dream Coil" },
		skywrath_mage_ancient_seal = { is_item = false, cat = "silence", cast = "target", prio = 64, linken = true, pierces_bkb = false, label = "Ancient Seal" },
		drow_ranger_wave_of_silence = { is_item = false, cat = "silence", cast = "point", prio = 58, linken = false, pierces_bkb = false, speed = 2000, speed_key = "wave_speed", aoe = 250, label = "Gust" },
		puck_waning_rift = { is_item = false, cat = "silence", cast = "self_pos", prio = 56, linken = false, pierces_bkb = false, radius = 380, radius_key = "radius", label = "Waning Rift" },
		night_stalker_crippling_fear = { is_item = false, cat = "silence", cast = "no_target", prio = 58, linken = false, pierces_bkb = false, radius = 360, radius_key = "radius", label = "Fear" },
		muerta_the_calling = { is_item = false, cat = "silence", cast = "point", prio = 54, linken = false, pierces_bkb = false, delay = 0.35, aoe = 400, label = "The Calling" },
		antimage_spell_seal = { is_item = false, cat = "silence", cast = "target", prio = 56, linken = true, pierces_bkb = true, label = "Spell Seal" },
		bloodseeker_blood_bath = { is_item = false, cat = "silence", cast = "point", prio = 66, linken = false, pierces_bkb = false, delay = 2.6, delay_key = "delay", aoe = 600, label = "Blood Rite" },
		huskar_inner_fire = { is_item = false, cat = "silence", cast = "no_target", prio = 60, linken = false, pierces_bkb = false, radius = 500, radius_key = "radius", label = "Inner Fire" },
		tinker_warp_grenade = { is_item = false, cat = "silence", cast = "target", prio = 64, linken = true, pierces_bkb = false, speed = 1900, speed_key = "speed", label = "Warp Grenade" },
		muerta_dead_shot = { is_item = false, cat = "hard", cast = "dead_shot", prio = 86, linken = false, pierces_bkb = false, speed = 2000, label = "Dead Shot" },
	},
	BREAK_ITEMS = {
		medallion_of_courage = { is_item = true, cost = 10, label = "Medallion" },
		urn_of_shadows = { is_item = true, cost = 12, need_charges = true, label = "Urn" },
		spirit_vessel = { is_item = true, cost = 14, need_charges = true, label = "Vessel" },
		psychic_headband = { is_item = true, cost = 16, label = "Headband" },
		crippling_crossbow = { is_item = true, cost = 18, speed = 1500, label = "Crossbow" },
		diffusal_blade = { is_item = true, cost = 20, label = "Diffusal" },
		disperser = { is_item = true, cost = 22, label = "Disperser" },
		alchemist_gold_skadi = { is_item = true, cost = 23, label = "Gold Skadi" },
		force_staff = { is_item = true, cost = 24, strict_linken = true, label = "Force Staff" },
		hurricane_pike = { is_item = true, cost = 26, strict_linken = true, label = "Hurricane Pike" },
		caduceus = { is_item = true, cost = 26, strict_linken = true, label = "Caduceus" },
		dagon = { is_item = true, cost = 28, label = "Dagon" },
		harpoon = { is_item = true, cost = 30, speed = 2000, label = "Harpoon" },
		heavens_halberd = { is_item = true, cost = 32, label = "Halberd" },
		skypiercer = { is_item = true, cost = 34, label = "Skypiercer" },
		ethereal_blade = { is_item = true, cost = 36, speed = 1275, label = "E-Blade" },
		nullifier = { is_item = true, cost = 38, speed = 1100, label = "Nullifier" },
		celestial_spear = { is_item = true, cost = 40, speed = 1800, label = "Spear" },
		alchemist_gold_daedalus = { is_item = true, cost = 41, speed = 1800, label = "Gold Daedalus" },
		rod_of_atos = { is_item = true, cost = 42, speed = 1500, label = "Atos" },
		orchid = { is_item = true, cost = 45, label = "Orchid" },
		bloodthorn = { is_item = true, cost = 48, label = "Bloodthorn" },
		cyclone = { is_item = true, cost = 52, strict_linken = true, label = "Eul" },
		wind_waker = { is_item = true, cost = 54, strict_linken = true, label = "Wind Waker" },
		book_of_shadows = { is_item = true, cost = 56, label = "Book" },
	},
}

K.FADE_MODS = {
	["modifier_" .. K.ITEM_PREFIX .. "invisibility_edge_windwalk"] = true,
	["modifier_" .. K.ITEM_PREFIX .. "silver_edge_windwalk"] = true,
	["modifier_" .. K.ITEM_PREFIX .. "glimmer_cape_fade"] = true,
	["modifier_" .. K.ITEM_PREFIX .. "glimmer_cape_custom_active"] = true,
	["modifier_" .. K.ITEM_PREFIX .. "shadow_amulet_fade"] = true,
	[K.ITEM_PREFIX .. "invis_sword_custom_surge"] = true,
	[K.ITEM_PREFIX .. "silver_edge_custom_surge"] = true,
	[K.ITEM_PREFIX .. "silver_edge_custom_blur"] = true,
	modifier_invoker_ghost_walk_custom = true,
	modifier_slark_shadow_dance_custom = true,
	modifier_sniper_headshot_custom_invis = true,
	modifier_hoodwink_bushwhack_custom_legendary_invis = true,
	modifier_sandking_sand_storm_custom_fade = true,
	modifier_furion_innate_custom_tree = true,
	modifier_nyx_assassin_vendetta_custom = true,
	modifier_phantom_assassin_phantom_blur = true,
	modifier_templar_assassin_meld_custom_buff = true,
}

K.MOD_SPHERE_BLOCK = K.ITEM_PREFIX .. "sphere_custom_block"
K.MOD_MIRROR_BLOCK = "modifier_" .. K.ITEM_PREFIX .. "mirror_shield_custom_block"
K.ITEM_SPHERE = K.ITEM_PREFIX .. "sphere_custom"
K.ITEM_MIRROR = K.ITEM_PREFIX .. "mirror_shield_custom"
K.MOD_WW_ACTIVE = "modifier_" .. K.ITEM_PREFIX .. "wind_waker_custom_active"
K.BANISH_MODS = {
	"modifier_eul_cyclone",
	"modifier_wind_waker",
	K.MOD_WW_ACTIVE,
	"modifier_invoker_tornado_custom",
	"modifier_invoker_tornado",
	"modifier_obsidian_destroyer_astral_imprisonment_prison",
	"modifier_shadow_demon_disruption",
	"modifier_brewmaster_storm_cyclone",
}

local C = {
	BG = Color(14, 17, 22, 215),
	BORDER_CC = Color(95, 195, 255, 190),
	BORDER_LINK = Color(255, 185, 70, 210),
	TEXT = Color(240, 244, 250, 255),
	ACCENT_CC = Color(115, 210, 255, 255),
	ACCENT_LINK = Color(255, 195, 85, 255),
}

local ST = {
	cc_tools = {},
	break_tools = {},
	pending = {},
	recent_banish = {},
	linken_popped = {},
	linken_cd = {},
	linken_followup = {},
	wk_reinc = {},
	wk_alive = {},
	wk_last_pos = {},
	watch_pt = {},
	watch_pt_n = 0,
	hud = {},
	hud_count = 0,
	next_scan_t = 0,
	next_prune_t = 0,
	font = nil,
	txt_sz = {},
	txt_sz_n = 0,
}

local F = {}

function F.normalize_name(raw)
	if type(raw) ~= "string" or raw == "" then return "" end
	local s = raw
	if s:sub(1, 5) == K.ITEM_PREFIX then
		s = s:sub(6)
	elseif s:sub(1, 7) == "custom_" then
		s = s:sub(8)
	end
	s = s:gsub("_custom_legendary$", "")
	s = s:gsub("_custom%d*$", "")
	s = s:gsub("_legendary$", "")
	s = s:gsub("_%d+$", "")
	return s
end

function F.is_night()
	if GameRules.IsNightstalkerNight() or GameRules.IsTemporaryNight() then return true end
	if GameRules.IsTemporaryDay() then return false end
	local tod = GameRules.GetTimeOfDay() or 0
	local day_t = GameRules.GetDaytimeStart() or 0
	local night_t = GameRules.GetNighttimeStart() or 0
	if night_t > day_t then
		return tod >= night_t or tod < day_t
	end
	return tod >= night_t and tod < day_t
end

function F.me_blocked(me)
	if NPC.IsChannellingAbility(me) then return true end
	if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) or NPC.HasAnyModifier(me, K.FADE_MODS) then return true end
	for i = 1, #K.NO_THINK_STATES do
		if NPC.HasState(me, K.NO_THINK_STATES[i]) then return true end
	end
	return false
end

local function break_sort(a, b)
	return a.spec.cost < b.spec.cost
end

function F.scan_tools(me, now)
	if now < ST.next_scan_t then return end
	ST.next_scan_t = now + 0.25
	local cc = ST.cc_tools
	local brk = ST.break_tools
	local n_cc, n_brk = 0, 0
	local mana = NPC.GetMana(me) or 0
	local me_name = NPC.GetUnitName(me) or ""
	local hero_id = me_name:gsub("^npc_dota_hero_", "")
	local hcfg = cfg.v.heroes[hero_id] or cfg.v.heroes.universal

	for i = 1, #K.ITEM_SLOTS do
		local it = NPC.GetItemByIndex(me, K.ITEM_SLOTS[i])
		if it ~= nil and Item.IsItemEnabled(it) and Ability.IsReady(it) and Ability.IsCastable(it, mana) then
			local key = F.normalize_name(Ability.GetName(it))
			if combat.is_item_enabled(key) then
				local cspec = K.CC_ITEMS[key]
				if cspec ~= nil then
					n_cc = n_cc + 1
					local slot = cc[n_cc]
					if slot == nil then slot = {}; cc[n_cc] = slot end
					slot.ab = it
					slot.name = key
					slot.spec = cspec
					slot.cp = Ability.GetCastPoint(it, true) or 0
					slot.range = combat.cast_range(it, 0)
				end
				local bspec = K.BREAK_ITEMS[key]
				local raw_it = Ability.GetName(it)
				if bspec ~= nil and (key == "spirit_vessel" or key == "essence_distiller")
					and ((Ability.GetBehavior(it, false) or 0) & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) == 0 then
					bspec = nil
				end
				local need_ch = bspec ~= nil and bspec.need_charges and raw_it ~= "item_urn_of_shadows_custom"
				if bspec ~= nil and (not need_ch or (Ability.GetCurrentCharges(it) or 0) > 0) then
					n_brk = n_brk + 1
					local slot = brk[n_brk]
					if slot == nil then slot = {}; brk[n_brk] = slot end
					slot.ab = it
					slot.name = key
					slot.spec = bspec
					slot.cp = Ability.GetCastPoint(it, true) or 0
					slot.range = combat.cast_range(it, 0)
				end
			end
		end
	end

	for idx = 0, 23 do
		local ab = NPC.GetAbilityByIndex(me, idx)
		if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsPassive(ab) and Ability.IsReady(ab) and Ability.IsCastable(ab, mana) then
			local raw_name = Ability.GetName(ab)
			if combat.is_ability_enabled(hcfg, raw_name) then
				local key = F.normalize_name(raw_name)
				local cspec = K.CC_SPELLS[key]
				if cspec ~= nil then
					n_cc = n_cc + 1
					local slot = cc[n_cc]
					if slot == nil then slot = {}; cc[n_cc] = slot end
					slot.ab = ab
					slot.name = key
					slot.spec = cspec
					slot.cp = Ability.GetCastPoint(ab, true) or 0
					slot.range = combat.cast_range(ab, 0)
				end
				local bspec = combat.BREAK_SPELLS[key]
				if bspec ~= nil then
					n_brk = n_brk + 1
					local slot = brk[n_brk]
					if slot == nil then slot = {}; brk[n_brk] = slot end
					slot.ab = ab
					slot.name = key
					slot.spec = bspec
					slot.cp = Ability.GetCastPoint(ab, true) or 0
					slot.range = combat.cast_range(ab, 0)
				end
			end
		end
	end

	for i = n_cc + 1, #cc do cc[i] = nil end
	for i = n_brk + 1, #brk do brk[i] = nil end

	if n_brk > 1 then
		table.sort(brk, break_sort)
	end
end

function F.any_casting(me)
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(me, i)
		if ab ~= nil and Ability.IsInAbilityPhase(ab) then return true end
	end
	for i = 1, #ST.cc_tools do
		if Ability.IsInAbilityPhase(ST.cc_tools[i].ab) then return true end
	end
	for i = 1, #ST.break_tools do
		if Ability.IsInAbilityPhase(ST.break_tools[i].ab) then return true end
	end
	return false
end

function F.enemy_banish_rem(enemy, now)
	local best = 0
	for i = 1, #K.BANISH_MODS do
		local m = NPC.GetModifier(enemy, K.BANISH_MODS[i])
		if m ~= nil then
			local r = (Modifier.GetDieTime(m) or 0) - now
			if r > best then best = r end
		end
	end
	return best
end

function F.enemy_spell_defense(enemy, idx, now)
	local has_reflect = NPC.HasAnyModifier(enemy, K.REFLECT_MODS)
	local block_rem = 0
	local block_start = nil

	local m_sph = NPC.GetModifier(enemy, K.MOD_SPHERE_BLOCK)
	if m_sph ~= nil then
		local r = (Modifier.GetDieTime(m_sph) or 0) - now
		if r > block_rem then block_rem = r end
		local ct = Modifier.GetCreationTime(m_sph)
		if ct ~= nil and ct > 0 then block_start = ct end
	end
	local m_mir = NPC.GetModifier(enemy, K.MOD_MIRROR_BLOCK)
	if m_mir ~= nil then
		local r = (Modifier.GetDieTime(m_mir) or 0) - now
		if r > block_rem then block_rem = r end
		local ct = Modifier.GetCreationTime(m_mir)
		if ct ~= nil and ct > 0 and (block_start == nil or ct > block_start) then block_start = ct end
	end

	local it_sph = NPC.GetItem(enemy, K.ITEM_SPHERE, true) or NPC.GetItem(enemy, "it" .. "em_sphere", true)
	local it_mir = NPC.GetItem(enemy, K.ITEM_MIRROR, true) or NPC.GetItem(enemy, "it" .. "em_mirror_shield", true)
	local has_sph_target = NPC.HasModifier(enemy, "modifier_" .. "it" .. "em_sphere_target")
	local cd_start = nil

	-- Cooldown-elapsed block window & 18s enemy CD tracking adapted from yadobivayu (ulib/linken.lua)
	if it_sph ~= nil then
		local left_s = Ability.GetCooldown(it_sph) or 0
		local len_s = Ability.GetCooldownLength(it_sph) or 0
		if left_s > 0 and len_s > 0 then
			local el_s = len_s - left_s
			if el_s >= 0 and el_s < 1.15 then
				local r = 1.15 - el_s
				if r > block_rem then block_rem = r end
				local st_t = now - el_s
				if block_start == nil or st_t > block_start then block_start = st_t end
			end
			if el_s >= 0 then
				cd_start = now - el_s
			end
		end
	end
	if it_mir ~= nil then
		local left_m = Ability.GetCooldown(it_mir) or 0
		local len_m = Ability.GetCooldownLength(it_mir) or 0
		if left_m > 0 and len_m > 0 then
			local el_m = len_m - left_m
			if el_m >= 0 and el_m < 1.35 then
				local r = 1.35 - el_m
				if r > block_rem then block_rem = r end
				local st_t = now - el_m
				if block_start == nil or st_t > block_start then block_start = st_t end
			end
			if el_m >= 0 then
				local cm = now - el_m
				if cd_start == nil or cm > cd_start then cd_start = cm end
			end
		end
	end

	if block_rem <= 0 then
		if it_sph ~= nil then
			local el = Ability.SecondsSinceLastUse(it_sph) or -1
			if el >= 0 and el < 1.15 then
				local r = 1.15 - el
				if r > block_rem then block_rem = r end
				block_start = now - el
			end
		end
		if it_mir ~= nil then
			local el = Ability.SecondsSinceLastUse(it_mir) or -1
			if el >= 0 and el < 1.35 then
				local r = 1.35 - el
				if r > block_rem then block_rem = r end
				local st_t = now - el
				if block_start == nil or st_t > block_start then block_start = st_t end
			end
		end
	end

	local cd_t = ST.linken_cd[idx]
	if cd_t ~= nil and (now < cd_t or now - cd_t >= 17.5) then
		ST.linken_cd[idx] = nil
		cd_t = nil
	end
	if block_rem > 0 and (cd_t == nil or now - cd_t > 1.5) then
		local anchor = block_start or now
		ST.linken_cd[idx] = anchor
		cd_t = anchor
	elseif cd_t == nil and cd_start ~= nil and now - cd_start < 17.5 then
		ST.linken_cd[idx] = cd_start
		cd_t = cd_start
	end

	local pop_until = ST.linken_popped[idx]
	if block_rem > 0 and pop_until ~= nil then
		ST.linken_followup[idx] = math.max(ST.linken_followup[idx] or 0, now + block_rem + 0.35)
	end

	local native_prot = NPC.IsLinkensProtected(enemy) or NPC.IsMirrorProtected(enemy)
	local linken_ready = false
	if block_rem <= 0 then
		if (it_sph ~= nil or it_mir ~= nil or has_sph_target) and native_prot then
			linken_ready = true
		elseif it_sph ~= nil and Ability.IsReady(it_sph) then
			linken_ready = true
		elseif it_mir ~= nil and Ability.IsReady(it_mir) then
			linken_ready = true
		end
	end

	if block_rem <= 0 and linken_ready and cd_t ~= nil and not has_sph_target and not native_prot then
		linken_ready = false
	end

	if block_rem <= 0 and linken_ready and pop_until ~= nil and now < pop_until then
		block_rem = pop_until - now
		linken_ready = false
	end

	return has_reflect, block_rem, linken_ready
end

function F.tool_eff_range(tool, me, enemy, me_hull, en_hull)
	local spec = tool.spec
	local ab = tool.ab
	if spec.cast == "no_target" or spec.cast == "self_pos" then
		local rad = spec.radius or 350
		if spec.radius_key ~= nil then
			local kv = Ability.GetLevelSpecialValueFor(ab, spec.radius_key)
			if kv ~= nil and kv > 0 then rad = kv end
		end
		return rad + en_hull - 18
	end
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local r = tool.range
	if r <= 0 then r = 600 end
	if spec.cast == "dead_shot" then
		return r + bonus + 600
	end
	if spec.cast == "point" then
		return r + bonus + math.min(120, (spec.aoe or 0) * 0.45)
	end
	return r + bonus + me_hull + en_hull
end

function F.tool_lead(tool, me, enemy, dist, hull_sum, ping, padding)
	local spec = tool.spec
	local ab = tool.ab
	local cp = tool.cp or 0
	local turn = 0
	if spec.cast ~= "no_target" and spec.cast ~= "self_pos" then
		turn = math.min(0.45, NPC.GetTimeToFace(me, enemy) or 0)
	end
	local delay = spec.delay or 0
	if spec.delay_key ~= nil then
		local kv = Ability.GetLevelSpecialValueFor(ab, spec.delay_key)
		if kv ~= nil and kv > 0 then delay = kv end
	end
	if spec.delay_extra_key ~= nil or spec.delay_extra ~= nil then
		local extra = spec.delay_extra or 0
		if spec.delay_extra_key ~= nil then
			local kv_e = Ability.GetLevelSpecialValueFor(ab, spec.delay_extra_key)
			if kv_e ~= nil and kv_e > 0 then extra = kv_e end
		end
		delay = delay + extra
	end
	local travel = 0
	if spec.speed ~= nil then
		local spd = spec.speed
		if spec.speed_key ~= nil then
			local kv = Ability.GetLevelSpecialValueFor(ab, spec.speed_key)
			if kv ~= nil and kv > 0 then spd = kv end
		end
		if spd > 0 then
			local travel_dist = (spec.cast == "dead_shot" and tool.ds_dist ~= nil) and tool.ds_dist or math.max(0, dist - hull_sum)
			travel = travel_dist / spd
		end
	end
	return cp + turn + delay + travel + ping + padding
end

function F.tool_allowed(tool, is_silenced, is_muted, is_night_now, bkb_on, has_reflect, is_untargetable, linken_ready)
	local spec = tool.spec
	if spec.is_item then
		if not cfg.v.chain.items or is_muted then return false end
	else
		if not cfg.v.chain.spells or is_silenced then return false end
	end
	if spec.night_only and not is_night_now then return false end
	if bkb_on and not spec.pierces_bkb then return false end
	if spec.cast == "target" then
		if is_untargetable or has_reflect then return false end
	end
	if spec.linken and linken_ready then
		return false
	end
	return true
end

function F.issue_tool(me, tool, enemy, lead, now, idx, enemy_pos, me_pos)
	local spec = tool.spec
	local ab = tool.ab
	local lock = math.max(0.18, (tool.cp or 0) + 0.12)
	local ok = false
	if spec.cast == "dead_shot" then
		local pl = Players.GetLocal()
		if tool.ds_anchor ~= nil and tool.ds_dir ~= nil and pl ~= nil then
			local ds_lock = math.max(0.12, (tool.cp or 0) + 0.06)
			if tool.ds_tree then
				ok = orders.cast_vector_tree(pl, me, ab, tool.ds_anchor, tool.ds_dir, orders.PRIO.CHAIN, ds_lock, 0.06, false, "x6_chain")
			else
				ok = orders.cast_vector_target(pl, me, ab, tool.ds_anchor, tool.ds_dir, orders.PRIO.CHAIN, ds_lock, 0.06, false, "x6_chain")
			end
		end
	elseif spec.cast == "target" then
		ok = orders.cast_target(me, ab, enemy, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain")
	elseif spec.cast == "point" then
		local cast_pos = enemy_pos
		if (spec.delay ~= nil or spec.speed ~= nil) and NPC.IsRunning(enemy) and not combat.is_disabled(enemy) then
			local pred = combat.predict_pos(enemy, math.min(0.85, lead))
			local max_r = (tool.range > 0 and tool.range or 600) + (NPC.GetCastRangeBonus(me) or 0)
			cast_pos = combat.clamp_pos(me_pos.x, me_pos.y, me_pos.z, pred.x, pred.y, pred.z, max_r)
		end
		ok = orders.cast_position(me, ab, cast_pos, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain")
	elseif spec.cast == "self_pos" then
		ok = orders.cast_position(me, ab, me_pos, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain")
	else
		ok = orders.cast_no_target(me, ab, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain")
	end
	if ok then
		ST.pending[idx] = { until_t = now + lead + 0.30, cat = spec.cat, label = spec.label }
		ST.linken_followup[idx] = nil
		ST.next_scan_t = now + 0.05
		log.info("chain cast", { tool = spec.label, cat = spec.cat, lead = string.format("%.2f", lead) })
	end
	return ok
end

function F.find_breaker(me, enemy, dist, me_hull, en_hull, is_silenced, is_muted, bkb_on, ping, padding, ctrl_rem)
	local brk = ST.break_tools
	local hull_sum = me_hull + en_hull
	local fallback_tool = nil
	local fallback_lead = 0
	local max_fast = (ctrl_rem > 0 and ctrl_rem <= 1.35) and math.max(0.08, ctrl_rem - 1.02) or nil
	local bonus = NPC.GetCastRangeBonus(me) or 0
	for i = 1, #brk do
		local tool = brk[i]
		local spec = tool.spec
		local allowed = true
		if spec.is_item then
			if not cfg.v.chain.items or is_muted then allowed = false end
		else
			if not cfg.v.chain.spells or is_silenced then allowed = false end
		end
		if allowed and bkb_on and not spec.pierces_bkb then
			allowed = false
		end
		if allowed then
			local rng = (tool.range > 0 and tool.range or 600) + bonus + hull_sum
			if dist <= rng then
				local lead = F.tool_lead(tool, me, enemy, dist, hull_sum, ping, padding)
				if fallback_tool == nil then
					fallback_tool = tool
					fallback_lead = lead
				end
				if max_fast == nil then
					return tool, lead
				end
				if spec.cost <= 35 then
					local travel = spec.speed and spec.speed > 0 and (math.max(0, dist - hull_sum) / spec.speed) or 0
					if (tool.cp or 0) + travel <= max_fast then
						return tool, lead
					end
				end
			end
		end
	end
	return fallback_tool, fallback_lead
end

function F.has_targeted_cc_ready(me, enemy, dist, me_hull, en_hull, is_silenced, is_muted, is_night_now, bkb_on)
	local cc = ST.cc_tools
	for i = 1, #cc do
		local tool = cc[i]
		local spec = tool.spec
		if spec.linken then
			local ok = true
			if spec.is_item then
				if not cfg.v.chain.items or is_muted then ok = false end
			else
				if not cfg.v.chain.spells or is_silenced then ok = false end
			end
			if ok and spec.night_only and not is_night_now then ok = false end
			if ok and bkb_on and not spec.pierces_bkb then ok = false end
			if ok and spec.cat == "root" and not cfg.v.chain.root then ok = false end
			if ok and spec.cat == "silence" and not cfg.v.chain.silence then ok = false end
			if ok then
				local rng = F.tool_eff_range(tool, me, enemy, me_hull, en_hull)
				if dist <= rng then
					return true
				end
			end
		end
	end
	return false
end

function F.push_hud(enemy, rem, tag, is_linken)
	local n = ST.hud_count + 1
	local entry = ST.hud[n]
	if entry == nil then
		entry = {}
		ST.hud[n] = entry
	end
	entry.enemy = enemy
	entry.pos = nil
	entry.rem = rem
	entry.tag = tag
	entry.is_linken = is_linken
	ST.hud_count = n
end

function F.push_hud_pos(pos, rem, tag)
	local n = ST.hud_count + 1
	local entry = ST.hud[n]
	if entry == nil then
		entry = {}
		ST.hud[n] = entry
	end
	entry.enemy = nil
	entry.pos = pos
	entry.rem = rem
	entry.tag = tag
	entry.is_linken = true
	ST.hud_count = n
end

local WK_PT_CACHE = {}
local WK_PT_CACHE_N = 0

function M.on_particle_create(data)
	if not cfg.v.chain.enabled or data == nil or data.index == nil then return end
	local pname = data.name
	local full = data.fullName
	local key = (type(full) == "string" and full ~= "") and full or pname
	if key == nil then return end
	local kind = WK_PT_CACHE[key]
	if kind == false then return end
	if kind == nil then
		local is_reinc = (pname == "wraith_king_reincarnate") or (type(full) == "string" and full:find("wraith_king_reincarnate", 1, true) ~= nil and full:find("slow", 1, true) == nil)
		local is_tomb = not is_reinc and ((pname == "wraith_king_tombstone_default") or (type(full) == "string" and full:find("wraith_king_tombstone", 1, true) ~= nil))
		if WK_PT_CACHE_N > 512 then
			WK_PT_CACHE = {}
			WK_PT_CACHE_N = 0
		end
		WK_PT_CACHE_N = WK_PT_CACHE_N + 1
		if is_reinc then
			kind = "reinc"
		elseif is_tomb then
			kind = "tomb"
		else
			WK_PT_CACHE[key] = false
			return
		end
		WK_PT_CACHE[key] = kind
	end
	local me = Heroes.GetLocal()
	if me == nil then return end
	if data.entity ~= nil and Entity.IsEntity(data.entity) and Entity.IsSameTeam(data.entity, me) then return end
	if ST.watch_pt[data.index] == nil then
		ST.watch_pt_n = ST.watch_pt_n + 1
	end
	ST.watch_pt[data.index] = {
		kind = kind,
		start_t = GameRules.GetGameTime(),
		pos = nil,
		dur = nil,
		ent = data.entity,
	}
	M.watching_particles = true
end

function M.on_particle_update(data)
	if ST.watch_pt_n == 0 or data == nil then return end
	local rec = ST.watch_pt[data.index]
	if rec == nil then return end
	local cp = data.controlPoint
	local pos = data.position
	if pos == nil then return end
	if cp == 0 then
		rec.pos = Vector(pos.x, pos.y, pos.z)
	elseif ((rec.kind == "reinc" and cp == 1) or (rec.kind == "tomb" and cp == 2)) and pos.x >= 1.2 and pos.x <= 6.0 then
		rec.dur = pos.x
	end
	if rec.pos == nil then return end
	local wk_key = -data.index
	if rec.ent ~= nil and Entity.IsEntity(rec.ent) then
		wk_key = Entity.GetIndex(rec.ent)
	end
	local dur = rec.dur or 3.0
	local cur = ST.wk_reinc[wk_key]
	if cur ~= nil then
		cur.pos = rec.pos
		if rec.dur ~= nil then cur.end_t = rec.start_t + rec.dur end
	else
		ST.wk_reinc[wk_key] = {
			pos = rec.pos,
			end_t = rec.start_t + dur,
			pending_until = 0,
		}
	end
end

function F.tool_lead_pos(tool, me, pos, dist, hull_sum, ping, padding)
	local spec = tool.spec
	local ab = tool.ab
	local cp = tool.cp or 0
	local turn = 0
	if spec.cast ~= "no_target" and spec.cast ~= "self_pos" then
		turn = math.min(0.45, NPC.GetTimeToFacePosition(me, pos) or 0)
	end
	local delay = spec.delay or 0
	if spec.delay_key ~= nil then
		local kv = Ability.GetLevelSpecialValueFor(ab, spec.delay_key)
		if kv ~= nil and kv > 0 then delay = kv end
	end
	if spec.delay_extra_key ~= nil or spec.delay_extra ~= nil then
		local extra = spec.delay_extra or 0
		if spec.delay_extra_key ~= nil then
			local kv_e = Ability.GetLevelSpecialValueFor(ab, spec.delay_extra_key)
			if kv_e ~= nil and kv_e > 0 then extra = kv_e end
		end
		delay = delay + extra
	end
	local travel = 0
	if spec.speed ~= nil then
		local spd = spec.speed
		if spec.speed_key ~= nil then
			local kv = Ability.GetLevelSpecialValueFor(ab, spec.speed_key)
			if kv ~= nil and kv > 0 then spd = kv end
		end
		if spd > 0 then
			local travel_dist = (spec.cast == "dead_shot" and tool.ds_dist ~= nil) and tool.ds_dist or math.max(0, dist - hull_sum)
			travel = travel_dist / spd
		end
	end
	return cp + turn + delay + travel + ping + padding
end

function F.track_wk_reinc(ctx)
	local now = ctx.now
	if ST.watch_pt_n > 0 then
		for idx, p in pairs(ST.watch_pt) do
			if now > p.start_t + 1.5 then
				ST.watch_pt[idx] = nil
				ST.watch_pt_n = math.max(0, ST.watch_pt_n - 1)
			end
		end
		M.watching_particles = ST.watch_pt_n > 0
	end
	local heroes = ctx.all_heroes
	if heroes == nil then return end
	for i = 1, #heroes do
		local h = heroes[i]
		if h ~= nil and Entity.GetTeamNum(h) ~= ctx.me_team and NPC.GetUnitName(h) == "npc_dota_hero_skeleton_king" then
			local idx = Entity.GetIndex(h)
			local alive = Entity.IsAlive(h)
			local prev_alive = ST.wk_alive[idx]
			ST.wk_alive[idx] = alive
			if alive then
				if not Entity.IsDormant(h) then
					ST.wk_last_pos[idx] = Entity.GetAbsOrigin(h)
				end
				local cur = ST.wk_reinc[idx]
				if cur ~= nil and now <= cur.end_t + 0.35 then
					ST.recent_banish[idx] = now + 0.25
					ST.wk_reinc[idx] = nil
				end
			elseif prev_alive == true and ST.wk_reinc[idx] == nil then
				local ab_r = NPC.GetAbility(h, "skeleton_king_reincarnation_custom")
				if ab_r ~= nil then
					local cd = Ability.GetCooldown(ab_r) or 0
					local full_cd = Ability.GetCooldownLength(ab_r) or 0
					if cd > 0 and full_cd > 0 and (full_cd - cd) <= 0.8 then
						local pos = ST.wk_last_pos[idx] or Entity.GetAbsOrigin(h)
						if pos ~= nil then
							local dur = combat.has_talent(h, "modifier_skeleton_hero_6") and 2.0 or 3.0
							ST.wk_reinc[idx] = { pos = pos, end_t = now + dur, pending_until = 0 }
						end
					end
				end
			end
		end
	end
end

function F.handle_wk_reinc(me, me_x, me_y, me_hull, is_silenced, is_muted, is_night_now, ping, padding, now, can_order, issued)
	local me_pos = nil
	for k, rec in pairs(ST.wk_reinc) do
		if now > rec.end_t + 0.30 then
			ST.wk_reinc[k] = nil
		else
			local rem = rec.end_t - now
			local dist = combat.dist2d(me_x, me_y, rec.pos.x, rec.pos.y)
			if rem > 0.04 and dist <= K.MAX_SCAN_DIST then
				local best_tool, best_score, best_lead, best_label = nil, -1, 0, nil
				local bonus = NPC.GetCastRangeBonus(me) or 0
				for j = 1, #ST.cc_tools do
					local tool = ST.cc_tools[j]
					local spec = tool.spec
					if spec.cast == "point" or spec.cast == "no_target" or spec.cast == "self_pos" then
						local cat_ok = (spec.cat == "hard")
							or (spec.cat == "root" and cfg.v.chain.root)
							or (spec.cat == "silence" and cfg.v.chain.silence)
						if cat_ok and F.tool_allowed(tool, is_silenced, is_muted, is_night_now, false, false, false, false) then
							local eff_r
							if spec.cast == "no_target" or spec.cast == "self_pos" then
								local rad = spec.radius or 300
								if spec.radius_key ~= nil then
									local kv = Ability.GetLevelSpecialValueFor(tool.ab, spec.radius_key)
									if kv ~= nil and kv > 0 then rad = kv end
								end
								eff_r = rad + 6
							else
								local r = tool.range > 0 and tool.range or 600
								eff_r = r + bonus + math.min(120, (spec.aoe or 0) * 0.45)
							end
							if dist <= eff_r then
								local lead = F.tool_lead_pos(tool, me, rec.pos, dist, me_hull + 24, ping, -0.05)
								if lead > 0.05 then
									local score = spec.prio
									if score > best_score then
										best_score = score
										best_label = spec.label
										if rem <= lead then
											best_tool = tool
											best_lead = lead
										end
									end
								end
							end
						end
					end
				end
				if cfg.v.chain.visual then
					F.push_hud_pos(rec.pos, rem, best_label or loc.t("x6_cc_reinc_tag"))
				end
				if not issued and can_order and best_tool ~= nil and now >= (rec.pending_until or 0) then
					local lock = math.max(0.18, (best_tool.cp or 0) + 0.12)
					local ok = false
					if best_tool.spec.cast == "point" then
						ok = orders.cast_position(me, best_tool.ab, rec.pos, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain_wk")
					elseif best_tool.spec.cast == "self_pos" then
						if me_pos == nil then me_pos = Entity.GetAbsOrigin(me) end
						ok = orders.cast_position(me, best_tool.ab, me_pos, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain_wk")
					else
						ok = orders.cast_no_target(me, best_tool.ab, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain_wk")
					end
					if ok then
						rec.pending_until = now + best_lead + 0.40
						ST.next_scan_t = now + 0.05
						issued = true
						log.info("chain wk reinc", { tool = best_tool.spec.label, lead = string.format("%.2f", best_lead) })
					end
				end
			end
		end
	end
	return issued
end

function M.on_update(ctx)
	ST.hud_count = 0
	if not cfg.v.chain.enabled then return end
	if not ctx.in_game or not ctx.me_alive then return end
	F.track_wk_reinc(ctx)
	if combat.is_combo_active(ctx.now) then return end
	if #ctx.enemies == 0 and next(ST.wk_reinc) == nil then return end

	local key = cfg.v.chain.hold_key_code
	if key ~= nil and key ~= Enum.ButtonCode.KEY_NONE then
		if not combat.key_down(key, cfg.v.chain.hold_key_code_alt) then return end
	end

	local me = ctx.me
	local now = ctx.now
	if F.me_blocked(me) then return end

	F.scan_tools(me, now)
	if #ST.cc_tools == 0 and #ST.break_tools == 0 then return end
	if F.any_casting(me) then return end

	if now >= ST.next_prune_t then
		ST.next_prune_t = now + 2.0
		for k, p in pairs(ST.pending) do
			if now >= p.until_t then ST.pending[k] = nil end
		end
		for k, t in pairs(ST.recent_banish) do
			if now > t + 0.5 then ST.recent_banish[k] = nil end
		end
		for k, t in pairs(ST.linken_popped) do
			if now > t + 0.5 then ST.linken_popped[k] = nil end
		end
		for k, t in pairs(ST.linken_followup) do
			if now > t + 0.5 then ST.linken_followup[k] = nil end
		end
	end

	local is_silenced = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_SILENCED)
	local is_muted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
	local is_night_now = F.is_night()
	local me_hull = NPC.GetHullRadius(me) or 24
	local me_x, me_y = ctx.me_x, ctx.me_y
	local me_pos = nil
	local padding = cfg.v.chain.padding or 0.06
	local ping = ctx.ping or 0
	local can_order = orders.can_issue(me, orders.PRIO.CHAIN, now, 0.08)

	local enemies = ctx.enemies
	local issued = false
	if next(ST.wk_reinc) ~= nil then
		issued = F.handle_wk_reinc(me, me_x, me_y, me_hull, is_silenced, is_muted, is_night_now, ping, padding, now, can_order, issued)
	end

	for i = 1, #enemies do
		local enemy = enemies[i]
		local ex, ey = Entity.GetAbsOriginXYZ(enemy)
		local dx = ex - me_x
		local dy = ey - me_y
		local dist = math.sqrt(dx * dx + dy * dy)
		if dist <= K.MAX_SCAN_DIST then
			local idx = Entity.GetIndex(enemy)
			local en_hull = NPC.GetHullRadius(enemy) or 24
			local states = NPC.GetStatesDuration(enemy, K.CHECK_STATES, true)

			local hard_rem = math.max(
				states[Enum.ModifierState.MODIFIER_STATE_STUNNED] or 0,
				states[Enum.ModifierState.MODIFIER_STATE_HEXED] or 0,
				states[Enum.ModifierState.MODIFIER_STATE_NIGHTMARED] or 0,
				states[Enum.ModifierState.MODIFIER_STATE_TAUNTED] or 0,
				states[Enum.ModifierState.MODIFIER_STATE_FEARED] or 0,
				states[Enum.ModifierState.MODIFIER_STATE_FROZEN] or 0
			)
			local root_rem = math.max(
				states[Enum.ModifierState.MODIFIER_STATE_ROOTED] or 0,
				states[Enum.ModifierState.MODIFIER_STATE_TETHERED] or 0
			)
			local sil_rem = states[Enum.ModifierState.MODIFIER_STATE_SILENCED] or 0

			local raw_invuln = math.max(
				states[Enum.ModifierState.MODIFIER_STATE_INVULNERABLE] or 0,
				states[Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME] or 0
			)
			local invuln_rem = 0
			if raw_invuln > 0 then
				local b_rem = F.enemy_banish_rem(enemy, now)
				if b_rem > 0 then
					invuln_rem = b_rem
					ST.recent_banish[idx] = now + invuln_rem
				end
			end

			local just_landed = false
			if invuln_rem <= 0 and hard_rem <= 0.05 then
				local bt = ST.recent_banish[idx]
				if bt ~= nil and now <= bt + 0.25 then
					just_landed = true
				end
			end

			local hard_or_root_rem = math.max(hard_rem, invuln_rem, cfg.v.chain.root and root_rem or 0)
			local sil_active = cfg.v.chain.silence and sil_rem or 0
			local ctrl_rem = (hard_or_root_rem > 0.04) and hard_or_root_rem or sil_active
			local any_ctrl = math.max(hard_or_root_rem, sil_active)
			local lf_until = ST.linken_followup[idx]
			local has_linken_followup = (lf_until ~= nil and now <= lf_until)
			local only_silenced = (hard_or_root_rem <= 0.04 and sil_active > 0.04 and not just_landed and not has_linken_followup)

			if any_ctrl > 0.04 or just_landed or has_linken_followup then
				local bkb_on = (states[Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE] or 0) > 0
					or (states[Enum.ModifierState.MODIFIER_STATE_DEBUFF_IMMUNE] or 0) > 0
				local is_untargetable = raw_invuln > 0
					or NPC.HasState(enemy, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
					or NPC.HasState(enemy, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
				local untracked_invuln = (raw_invuln > 0 and invuln_rem <= 0)

				local pend = ST.pending[idx]
				if pend ~= nil and now >= pend.until_t then
					ST.pending[idx] = nil
					pend = nil
				end

				local has_reflect, block_rem, linken_ready = F.enemy_spell_defense(enemy, idx, now)

				local best_tool = nil
				local best_score = -1
				local best_lead = 0
				local next_label = nil
				local next_score = -1
				local next_cat = nil
				local enemy_running = only_silenced and NPC.IsRunning(enemy)

				for j = 1, #ST.cc_tools do
					local tool = ST.cc_tools[j]
					local spec = tool.spec
					local cat_ok = (spec.cat == "hard")
						or (spec.cat == "root" and cfg.v.chain.root)
						or (spec.cat == "silence" and cfg.v.chain.silence)
					local skip_delayed_on_sil = enemy_running and (spec.delay ~= nil and spec.delay > 0)

					if not untracked_invuln and cat_ok and not skip_delayed_on_sil and F.tool_allowed(tool, is_silenced, is_muted, is_night_now, bkb_on, has_reflect, is_untargetable, linken_ready) then
						local eff_range = F.tool_eff_range(tool, me, enemy, me_hull, en_hull)
						if dist <= eff_range then
							local ds_ok = true
							if spec.cast == "dead_shot" then
								local anc, is_t, dpos, ddist = combat.find_dead_shot_ricochet(me, enemy, ctx, tool.ab)
								if anc ~= nil and dpos ~= nil and ctx.me_player ~= nil then
									tool.ds_anchor, tool.ds_tree, tool.ds_dir, tool.ds_dist = anc, is_t, dpos, ddist
								else
									ds_ok = false
								end
							end
							local eff_pad = (invuln_rem > 0 and ctrl_rem <= invuln_rem + 0.01) and -0.04 or padding
							local lead = ds_ok and F.tool_lead(tool, me, enemy, dist, me_hull + en_hull, ping, eff_pad) or 0
							if ds_ok and (not spec.linken or block_rem <= 0 or block_rem <= lead) then
								local sil_eff = (spec.cat == "silence") and math.max(sil_rem, hard_rem, invuln_rem) or 0
								local can_chain = (spec.cat == "silence")
									and (sil_eff > 0.04 or just_landed or has_linken_followup)
									or (ctrl_rem > 0.04 or just_landed or has_linken_followup)
								if can_chain then
									local score = (bkb_on and spec.bkb_prio) and spec.bkb_prio or spec.prio
									if score > next_score then
										next_score = score
										next_label = spec.label
										next_cat = spec.cat
									end
									local fire_ok = false
									if pend == nil then
										if spec.cat == "silence" then
											if sil_rem <= lead and sil_eff <= lead then
												fire_ok = true
											end
										else
											if ctrl_rem <= lead then
												fire_ok = true
											end
										end
									end
									if fire_ok and score > best_score then
										best_score = score
										best_tool = tool
										best_lead = lead
									end
								end
							end
						end
					end
				end

				if cfg.v.chain.visual then
					local hud_tag = pend and pend.label or next_label
					local hud_rem = any_ctrl
					if pend == nil and next_cat == "silence" then
						hud_rem = math.max(sil_rem, hard_or_root_rem)
					elseif pend == nil and next_cat ~= nil then
						hud_rem = ctrl_rem
					end
					if linken_ready then
						F.push_hud(enemy, hud_rem, hud_tag or loc.t("x6_cc_linken_tag"), true)
					elseif block_rem > 0 and hud_tag ~= nil then
						F.push_hud(enemy, math.max(hud_rem, block_rem), hud_tag, true)
					elseif hud_tag ~= nil then
						F.push_hud(enemy, hud_rem, hud_tag, false)
					end
				end

				if not issued and can_order and pend == nil then
					if best_tool ~= nil then
						local epos = Entity.GetAbsOrigin(enemy)
						if me_pos == nil then me_pos = Entity.GetAbsOrigin(me) end
						if F.issue_tool(me, best_tool, enemy, best_lead, now, idx, epos, me_pos) then
							issued = true
						end
					elseif cfg.v.chain.linken and linken_ready and not has_reflect and not is_untargetable then
						if F.has_targeted_cc_ready(me, enemy, dist, me_hull, en_hull, is_silenced, is_muted, is_night_now, bkb_on) then
							local brk_tool, brk_lead = F.find_breaker(me, enemy, dist, me_hull, en_hull, is_silenced, is_muted, bkb_on, ping, padding, ctrl_rem)
							if brk_tool ~= nil and ((ctrl_rem <= 1.35 + brk_lead and (ctrl_rem >= 0.15 or just_landed)) or (only_silenced and sil_rem <= 1.35 + brk_lead and sil_rem >= 0.15)) then
								local lock = math.max(0.18, (brk_tool.cp or 0) + 0.10)
								if orders.cast_target(me, brk_tool.ab, enemy, orders.PRIO.CHAIN, lock, 0.08, false, "x6_chain_brk") then
									ST.linken_popped[idx] = now + brk_lead + 1.05
									ST.linken_followup[idx] = now + brk_lead + 1.45
									ST.next_scan_t = now + 0.05
									issued = true
									log.info("chain break linken", { tool = brk_tool.spec.label })
								end
							end
						end
					end
				end
			end
		end
	end
end

function M.on_draw(ctx)
	if not cfg.v.chain.enabled or not cfg.v.chain.visual or ST.hud_count == 0 then return end
	if not ctx.in_game then return end

	if ST.font == nil then
		ST.font = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS | Enum.FontCreate.FONTFLAG_DROPSHADOW, 600)
	end

	for i = 1, ST.hud_count do
		local entry = ST.hud[i]
		local world_pos = nil
		if entry.pos ~= nil then
			world_pos = Vector(entry.pos.x, entry.pos.y, entry.pos.z + 140)
		elseif entry.enemy ~= nil and Entity.IsAlive(entry.enemy) then
			local pos = Entity.GetAbsOrigin(entry.enemy)
			local h_off = NPC.GetHealthBarOffset(entry.enemy, true) or 140
			world_pos = Vector(pos.x, pos.y, pos.z + h_off + 38)
		end
		if world_pos ~= nil then
			local scr, vis = Render.WorldToScreen(world_pos)
			if vis then
				local txt
				if entry.is_linken then
					txt = string.format("%.1fs [%s] %s", entry.rem, loc.t("x6_cc_linken_tag"), entry.tag)
				else
					txt = string.format("%.1fs -> %s", entry.rem, entry.tag)
				end
				local ts = ST.txt_sz[txt]
				if ts == nil then
					if ST.txt_sz_n >= 64 then
						ST.txt_sz = {}
						ST.txt_sz_n = 0
					end
					ts = Render.TextSize(ST.font, 12, txt)
					ST.txt_sz[txt] = ts
					ST.txt_sz_n = ST.txt_sz_n + 1
				end
				local pw = ts.x + 14
				local ph = 20
				local x0 = math.floor(scr.x - pw * 0.5)
				local y0 = math.floor(scr.y - ph)
				local p0 = Vec2(x0, y0)
				local p1 = Vec2(x0 + pw, y0 + ph)
				local border = entry.is_linken and C.BORDER_LINK or C.BORDER_CC
				local tcol = entry.is_linken and C.ACCENT_LINK or C.ACCENT_CC
				Render.FilledRect(p0, p1, C.BG, 5, Enum.DrawFlags.RoundCornersAll)
				Render.Rect(p0, p1, border, 5, Enum.DrawFlags.RoundCornersAll, 1)
				Render.Text(ST.font, 12, txt, Vec2(x0 + 7, y0 + 3), tcol)
			end
		end
	end
end

function M.on_game_end()
	ST.cc_tools = {}
	ST.break_tools = {}
	ST.pending = {}
	ST.recent_banish = {}
	ST.linken_popped = {}
	ST.linken_cd = {}
	ST.linken_followup = {}
	ST.wk_reinc = {}
	ST.wk_alive = {}
	ST.wk_last_pos = {}
	ST.watch_pt = {}
	ST.watch_pt_n = 0
	M.watching_particles = false
	WK_PT_CACHE = {}
	WK_PT_CACHE_N = 0
	ST.hud_count = 0
	ST.next_scan_t = 0
	ST.next_prune_t = 0
	ST.txt_sz = {}
	ST.txt_sz_n = 0
end

return M
