local orders = use("core.orders")
local log = use("core.log")
local net = use("core.net")
local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local target_indicator = use("ui.target_indicator")

local M = {}

local K = {
	ITEM_PREFIX = "it" .. "em_",
	ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	AB_BEH = Enum.AbilityBehavior,
	MOD_ST = Enum.ModifierState,
	PRIO_COMBO = orders.PRIO.COMBO,
	DMG_MAGICAL = Enum.DamageTypes.DAMAGE_TYPE_MAGICAL,
	TEAM_ENEMY = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_ENEMY,
}

K.MAGIC_ITEMS = {
	dagon = true,
	shivas_guard = true,
	alchemist_gold_shiva = true,
	veil_of_discord = true,
	starforge_seal = true,
	alchemist_gold_khanda = true,
	spirit_vessel = true,
	essence_distiller = true,
	blood_grenade = true,
}

K.EXTRA_SKIP = {
	puck_phase_shift = true,
	puck_phase_shift_custom = true,
	puck_ethereal_jaunt = true,
	puck_ethereal_jaunt_custom = true,
	invoker_ghost_walk = true,
	invoker_ghost_walk_custom = true,
	terrorblade_sunder = true,
	terrorblade_sunder_custom = true,
	drow_ranger_multishot = true,
	drow_ranger_multishot_custom = true,
	muerta_dead_shot = true,
	muerta_dead_shot_custom = true,
	void_spirit_aether_remnant = true,
	void_spirit_aether_remnant_custom = true,
	marci_companion_run = true,
	marci_companion_run_custom = true,
	axe_culling_blade = true,
	axe_culling_blade_custom = true,
	antimage_mana_void = true,
	antimage_mana_void_custom = true,
	zuus_thundergods_wrath = true,
	zuus_thundergods_wrath_custom = true,
	lina_laguna_blade = true,
	lina_laguna_blade_custom = true,
	sniper_assassinate = true,
	sniper_assassinate_custom = true,
	ember_spirit_activate_fire_remnant = true,
	ember_spirit_activate_fire_remnant_custom = true,
	kunkka_return = true,
	kunkka_return_custom = true,
	storm_spirit_ball_lightning = true,
	storm_spirit_ball_lightning_custom = true,
	morphling_morph_replicate = true,
	morphling_morph_replicate_custom = true,
	nyx_assassin_vendetta = true,
	nyx_assassin_vendetta_custom = true,
	bounty_hunter_wind_walk = true,
	bounty_hunter_wind_walk_custom = true,
	clinkz_wind_walk = true,
	clinkz_wind_walk_custom = true,
	weaver_shukuchi = true,
	weaver_shukuchi_custom = true,
	slark_shadow_dance = true,
	slark_shadow_dance_custom = true,
	riki_blink_strike = true,
	juggernaut_blade_fury = true,
	juggernaut_blade_fury_custom = true,
	life_stealer_infest = true,
	life_stealer_infest_custom = true,
	phoenix_supernova = true,
	phoenix_supernova_custom = true,
	furion_teleportation = true,
	furion_teleportation_custom = true,
	wisp_relocate = true,
	twin_gate_portal_warp = true,
	ability_capture = true,
	ability_lamp_use = true,
	ability_pluck_famango = true,
	necrolyte_death_seeker = true,
	alchemist_unstable_concoction_throw = true,
	alchemist_unstable_concoction_throw_custom = true,
	jakiro_innate_custom = true,
	monkey_king_innate_custom = true,
	mars_bulwark_custom = true,
	templar_assassin_trap_teleport_custom = true,
	templar_assassin_self_trap_custom = true,
	snapfire_gobble_up_custom = true,
	life_stealer_infest_custom_legendary = true,
	muerta_dead_shot_custom_proc = true,
}

K.EXTRA_SKIP_PREFIX = {
	"custom_ability_",
	"special_bonus_",
	"plus_",
	"seasonal_",
	"twin_gate_",
	"ability_",
}

K.EXTRA_SKIP_SUFFIX = {
	"_cancel",
	"_stop",
	"_end",
	"_return",
	"_destroy",
	"_reunion",
	"_exit",
	"_early",
}

K.MOD_SPHERE_BLOCK = K.ITEM_PREFIX .. "sphere_custom_block"
K.MOD_MIRROR_BLOCK = "modifier_" .. K.ITEM_PREFIX .. "mirror_shield_custom_block"
K.ITEM_SPHERE = K.ITEM_PREFIX .. "sphere_custom"
K.ITEM_MIRROR = K.ITEM_PREFIX .. "mirror_shield_custom"

K.BANISH_MODS = {
	"modifier_eul_cyclone",
	"modifier_wind_waker",
	"modifier_" .. K.ITEM_PREFIX .. "wind_waker_custom_active",
	"modifier_invoker_tornado_custom",
	"modifier_invoker_tornado",
	"modifier_obsidian_destroyer_astral_imprisonment_prison",
	"modifier_shadow_demon_disruption",
	"modifier_brewmaster_storm_cyclone",
}

K.WIND_WAKER_MODS = {
	"modifier_wind_waker",
	"modifier_" .. K.ITEM_PREFIX .. "wind_waker_custom_active",
}

K.INVULN_STATES = {
	[K.MOD_ST.MODIFIER_STATE_INVULNERABLE] = true,
	[K.MOD_ST.MODIFIER_STATE_OUT_OF_GAME] = true,
}

K.CLONE_MODS = {
	"modifier_arc_warden_tempest_double",
	"modifier_arc_warden_tempest_double_custom",
}

K.REFLECT_MODS = {
	modifier_item_lotus_orb_active = true,
	modifier_item_lotus_orb_custom_reflect = true,
	modifier_alchemist_gold_shiva_custom_reflect = true,
	modifier_antimage_counterspell = true,
	modifier_antimage_counterspell_custom_active = true,
}

K.STAGGER_MODS = {
	sheepstick = { "modifier_" .. K.ITEM_PREFIX .. "sheepstick_custom_debuff", "modifier_sheepstick_debuff" },
	abyssal_blade = { "modifier_bashed" },
	bloodthorn = { "modifier_" .. K.ITEM_PREFIX .. "bloodthorn_custom_debuff", "modifier_bloodthorn_debuff" },
	orchid = { "modifier_" .. K.ITEM_PREFIX .. "orchid_custom_debuff", "modifier_orchid_malevolence_debuff" },
	gungir = { "modifier_" .. K.ITEM_PREFIX .. "gungir_custom_root", "modifier_" .. K.ITEM_PREFIX .. "gungir_custom_leash", "modifier_gungnir_debuff" },
	rod_of_atos = { "modifier_" .. K.ITEM_PREFIX .. "rod_of_atos_custom_root", "modifier_rod_of_atos_debuff" },
	celestial_spear = { "modifier_" .. K.ITEM_PREFIX .. "celestial_spear_custom_leash" },
	diffusal_blade = { "modifier_" .. K.ITEM_PREFIX .. "diffusal_blade_custom_debuff_active", "modifier_" .. K.ITEM_PREFIX .. "diffusal_blade_slow" },
	disperser = { "modifier_" .. K.ITEM_PREFIX .. "disperser_custom_debuff_active", "modifier_" .. K.ITEM_PREFIX .. "diffusal_blade_slow" },
	ethereal_blade = { "modifier_" .. K.ITEM_PREFIX .. "ethereal_blade_custom_active_slow", "modifier_ghost_state" },
	nullifier = { "modifier_" .. K.ITEM_PREFIX .. "nullifier_custom_active_slow", "modifier_" .. K.ITEM_PREFIX .. "nullifier_mute" },
	heavens_halberd = { "modifier_" .. K.ITEM_PREFIX .. "heavens_halberd_custom_disarm" },
	starforge_seal = { "modifier_" .. K.ITEM_PREFIX .. "starforge_seal_custom_stun" },
	alchemist_gold_khanda = { "modifier_" .. K.ITEM_PREFIX .. "alchemist_gold_khanda_stun", "modifier_" .. K.ITEM_PREFIX .. "alchemist_gold_khanda_root" },
	bloodslinger = { "modifier_" .. K.ITEM_PREFIX .. "bloodslinger_custom_debuff" },
	alchemist_gold_daedalus = { "modifier_" .. K.ITEM_PREFIX .. "alchemist_gold_daedalus_leash" },
	alchemist_gold_skadi = { "modifier_" .. K.ITEM_PREFIX .. "alchemist_gold_skadi_debuff_active" },
}

K.ITEMS = {
	blink = { cat = "blink", prio = 99, cast = "point", range = 1200 },
	arcane_blink = { cat = "blink", prio = 99, cast = "point", range = 1400 },
	swift_blink = { cat = "blink", prio = 99, cast = "point", range = 1200 },
	overwhelming_blink = { cat = "blink", prio = 99, cast = "point", range = 1200, blink_off = 80 },
	fallen_sky = { cat = "blink", prio = 99, cast = "point", range = 1200, blink_off = 80 },

	sheepstick = { cat = "cc", prio = 98, cast = "target", linken = true },
	abyssal_blade = { cat = "cc", prio = 96, cast = "target", bkb = true, linken = true },
	bloodthorn = { cat = "cc", prio = 90, cast = "target", linken = true },
	orchid = { cat = "cc", prio = 88, cast = "target", linken = true },
	starforge_seal = { cat = "cc", prio = 86, cast = "point", delay = 1.5, aoe = 400, instant = true },
	alchemist_gold_khanda = { cat = "cc", prio = 87, cast = "point", delay = 1.5, aoe = 400, bkb = true, instant = true },
	meteor_hammer = { cat = "cc", prio = 83, cast = "point", range = 600, delay = 1.7, aoe = 400 },
	gungir = { cat = "cc", prio = 84, cast = "point", speed = 2400, bkb = true, linken = true, instant = true },
	rod_of_atos = { cat = "cc", prio = 82, cast = "target", speed = 1500, linken = true, instant = true },
	celestial_spear = { cat = "cc", prio = 80, cast = "target", speed = 1800, linken = true },
	alchemist_gold_daedalus = { cat = "cc", prio = 81, cast = "target", speed = 1800, linken = true },
	bloodslinger = { cat = "cc", prio = 76, cast = "point", speed = 1600 },
	muerta_mercy = { cat = "off", prio = 77, cast = "target", range = 900, speed = 2000, linken = true, magic_only = true },
	muerta_mercy_and_grace = { cat = "off", prio = 78, cast = "target", range = 900, speed = 2000, linken = true, magic_only = true },
	muerta_mercy_and_grace_full = { cat = "off", prio = 78, cast = "target", range = 900, speed = 2000, linken = true, magic_only = true },

	nullifier = { cat = "off", prio = 85, cast = "target", speed = 1100, bkb = true, linken = true, instant = true },
	veil_of_discord = { cat = "off", prio = 83, cast = "auto", range = 850, instant = true },
	shivas_guard = { cat = "off", prio = 81, cast = "no_target", range = 850, instant = true },
	alchemist_gold_shiva = { cat = "off", prio = 82, cast = "no_target", range = 850, instant = true },
	blood_grenade = { cat = "off", prio = 61, cast = "point", range = 900, speed = 1100 },
	ethereal_blade = { cat = "off", prio = 79, cast = "target", speed = 1400, linken = true, magic_only = true, instant = true },
	dagon = { cat = "off", prio = 75, cast = "target", linken = true, instant = true },
	harpoon = { cat = "off", prio = 74, cast = "target", speed = 2000, linken = true, min_dist = 280 },
	diffusal_blade = { cat = "off", prio = 72, cast = "target", linken = true },
	disperser = { cat = "off", prio = 72, cast = "target", range = 600, linken = true, instant = true },
	alchemist_gold_skadi = { cat = "off", prio = 73, cast = "target", range = 700, linken = true, instant = true },
	holy_locket = { cat = "locket", prio = 57, cast = "auto", range = 650, need_charges = true, instant = true },
	skypiercer = { cat = "off", prio = 71, cast = "target", linken = true },
	heavens_halberd = { cat = "off", prio = 70, cast = "target", linken = true },
	crippling_crossbow = { cat = "off", prio = 68, cast = "target", speed = 1500, linken = true },
	medallion_of_courage = { cat = "off", prio = 66, cast = "target", bkb = true },
	orb_of_corrosion = { cat = "off", prio = 65, cast = "target" },
	spirit_vessel = { cat = "off", prio = 64, cast = "auto", need_charges = true, linken = true },
	essence_distiller = { cat = "off", prio = 64, cast = "auto", need_charges = true, linken = true },
	urn_of_shadows = { cat = "off", prio = 62, cast = "target", need_charges = true, linken = true },
	rippers_lash = { cat = "off", prio = 60, cast = "point", range = 700 },

	black_king_bar = { cat = "buff", prio = 95, cast = "no_target", bkb_opt = true, self_range = 800 },
	minotaur_horn = { cat = "buff", prio = 94, cast = "no_target", bkb_opt = true, self_range = 800 },
	faerie_fire = { cat = "heal_emg", prio = 76, cast = "no_target", self_range = 900, instant = true },
	cheese = { cat = "heal_emg", prio = 76, cast = "no_target", self_range = 900, instant = true },
	mekansm = { cat = "heal", prio = 74, cast = "no_target", self_range = 850, instant = true },
	guardian_greaves = { cat = "heal", prio = 74, cast = "no_target", self_range = 850, instant = true },
	essence_ring = { cat = "heal", prio = 73, cast = "no_target", self_range = 850, instant = true },
	soul_ring = { cat = "mana", prio = 68, cast = "no_target", self_range = 1000, min_hp_pct = 45, instant = true },
	arcane_boots = { cat = "mana", prio = 67, cast = "no_target", self_range = 1000, instant = true },
	mana_draught = { cat = "mana", prio = 66, cast = "no_target", self_range = 1000, instant = true },
	magic_wand = { cat = "wand", prio = 73, cast = "no_target", need_charges = true, self_range = 900, instant = true },
	magic_stick = { cat = "wand", prio = 73, cast = "no_target", need_charges = true, self_range = 900, instant = true },
	satanic = { cat = "buff", prio = 70, cast = "no_target", self_range = 650 },
	alchemist_gold_satanic = { cat = "buff", prio = 72, cast = "no_target", self_range = 650 },
	unstable_wand = { cat = "buff", prio = 46, cast = "no_target", self_range = 750 },
	spell_breaker = { cat = "buff", prio = 54, cast = "no_target", self_range = 800 },
	gale_guard = { cat = "buff", prio = 51, cast = "no_target", self_range = 750 },
	mjollnir = { cat = "buff", prio = 60, cast = "auto", self_range = 750 },
	bloodstone = { cat = "buff", prio = 58, cast = "no_target", self_range = 750 },
	blade_mail = { cat = "buff", prio = 56, cast = "no_target", self_range = 650 },
	manta = { cat = "buff", prio = 55, cast = "no_target", self_range = 750 },
	octarine_core = { cat = "buff", prio = 55, cast = "no_target", self_range = 850 },
	alchemist_gold_octarine = { cat = "buff", prio = 58, cast = "no_target", self_range = 850 },
	butterfly = { cat = "buff", prio = 54, cast = "no_target", self_range = 750 },
	crellas_crozier = { cat = "buff", prio = 54, cast = "no_target", self_range = 850 },
	lotus_orb = { cat = "buff", prio = 53, cast = "auto", self_range = 750 },
	solar_crest = { cat = "buff", prio = 52, cast = "auto", self_range = 800 },
	ash_legion_shield = { cat = "buff", prio = 52, cast = "no_target", self_range = 750 },
	pavise = { cat = "buff", prio = 50, cast = "auto", self_range = 800 },
	crimson_guard = { cat = "buff", prio = 50, cast = "no_target", self_range = 750 },
	alchemist_gold_cuirass = { cat = "buff", prio = 53, cast = "no_target", self_range = 750 },
	alchemist_gold_heart = { cat = "buff", prio = 55, cast = "no_target", self_range = 750 },
	pipe = { cat = "buff", prio = 50, cast = "no_target", self_range = 750 },
	wraith_aura = { cat = "buff", prio = 50, cast = "no_target", self_range = 750 },
	boots_of_bearing = { cat = "buff", prio = 48, cast = "no_target", self_range = 950 },
	ancient_janggo = { cat = "buff", prio = 46, cast = "no_target", self_range = 950 },
	flayers_bota = { cat = "buff", prio = 45, cast = "no_target", self_range = 750 },
	kobold_cup = { cat = "buff", prio = 45, cast = "no_target", self_range = 850 },
	phase_boots = { cat = "buff", prio = 44, cast = "no_target", self_range = 1400 },
	dagger_of_ristul = { cat = "buff", prio = 42, cast = "no_target", self_range = 750, min_hp_pct = 50 },
	mask_of_madness = { cat = "buff", prio = 40, cast = "no_target", self_range = 700, after_spells = true },
}

K.VESSEL_AREA = { cat = "off", prio = 64, cast = "point", range = 750 }
K.URN_CUSTOM = { cat = "off", prio = 62, cast = "target", range = 750, linken = true }

K.BREAK_COSTS = {
	medallion_of_courage = 10,
	urn_of_shadows = 12,
	psychic_headband = 16,
	crippling_crossbow = 18,
	diffusal_blade = 20,
	disperser = 22,
	alchemist_gold_skadi = 23,
	dagon = 26,
	harpoon = 28,
	heavens_halberd = 30,
	skypiercer = 32,
	ethereal_blade = 34,
	nullifier = 36,
	celestial_spear = 38,
	alchemist_gold_daedalus = 39,
	muerta_mercy = 35,
	muerta_mercy_and_grace = 37,
	muerta_mercy_and_grace_full = 37,
	rod_of_atos = 40,
	orchid = 44,
	bloodthorn = 48,
}

K.SKIP_SUMMON_PATTERNS = {
	"ward",
	"trap",
	"mine",
	"cog",
	"tombstone",
	"homing_missile",
	"phoenix_sun",
	"remnant",
	"spark_wraith",
	"observer",
	"sentry",
	"wisp",
	"ignis_fatuus",
}

local ST = {
	targets = {},
	item_cache = {},
	orb_state = {},
	banish_track = {},
	linken_popped = {},
	linken_cd = {},
	cast_guard = {},
	fail_guard = {},
	pending_item = {},
	managed_abilities = {},
	ability_to_hero = {},
	morph_hcfg = nil,
	morph_unit = nil,
	next_illu_t = 0,
	combo_active_until = 0,
	next_diag_t = 0,
}

M.ITEMS = K.ITEMS
M.BREAK_SPELLS = {
	queenofpain_shadow_strike = { is_item = false, cost = 5, speed = 900, label = "Shadow Strike" },
	arc_warden_flux = { is_item = false, cost = 6, label = "Flux" },
	skywrath_mage_arcane_bolt = { is_item = false, cost = 6, speed = 500, label = "Arcane Bolt" },
	zuus_arc_lightning = { is_item = false, cost = 6, label = "Arc Lightning" },
	bristleback_viscous_nasal_goo = { is_item = false, cost = 7, speed = 1000, label = "Nasal Goo" },
	phantom_assassin_stifling_dagger = { is_item = false, cost = 7, speed = 1200, label = "Dagger" },
	bane_enfeeble = { is_item = false, cost = 8, label = "Enfeeble" },
	nyx_assassin_jolt = { is_item = false, cost = 8, label = "Mind Flare" },
	ogre_magi_ignite = { is_item = false, cost = 9, speed = 1000, label = "Ignite" },
	abaddon_death_coil = { is_item = false, cost = 9, speed = 1300, label = "Mist Coil" },
	life_stealer_open_wounds = { is_item = false, cost = 10, label = "Open Wounds" },
	tinker_laser = { is_item = false, cost = 10, label = "Laser" },
	leshrac_lightning_storm = { is_item = false, cost = 11, label = "Lightning" },
	axe_battle_hunger = { is_item = false, cost = 11, label = "Battle Hunger" },
	razor_static_link = { is_item = false, cost = 12, label = "Static Link" },
	broodmother_spawn_spiderlings = { is_item = false, cost = 12, speed = 1200, label = "Spiderlings" },
	hoodwink_acorn_shot = { is_item = false, cost = 13, speed = 2200, label = "Acorn Shot" },
	zuus_lightning_bolt = { is_item = false, cost = 14, label = "Lightning Bolt" },
	bane_brain_sap = { is_item = false, cost = 15, label = "Brain Sap" },
	invoker_cold_snap = { is_item = false, cost = 10, label = "Cold Snap" },
	kunkka_x_marks_the_spot = { is_item = false, cost = 11, label = "X Marks" },
	morphling_adaptive_strike = { is_item = false, cost = 11, speed = 1150, label = "Adaptive Strike" },
	muerta_dead_shot = { is_item = false, cost = 12, speed = 2000, label = "Dead Shot" },
	enigma_malefice = { is_item = false, cost = 13, label = "Malefice" },
	crystal_maiden_frostbite = { is_item = false, cost = 14, label = "Frostbite" },
}

local function item_sort(a, b)
	return a.spec.prio > b.spec.prio
end

function M.normalize_name(raw)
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

function M.dist2d(x1, y1, x2, y2)
	local dx = x2 - x1
	local dy = y2 - y1
	return math.sqrt(dx * dx + dy * dy)
end

function M.cast_range(ab, fallback)
	if ab == nil then return fallback or 0 end
	local v = Ability.GetCastRange(ab)
	if v ~= nil and v > 0 then return v end
	return fallback or 0
end

function M.special(ab, key, fallback)
	if ab == nil or key == nil then return fallback or 0 end
	local v = Ability.GetLevelSpecialValueFor(ab, key, -1)
	if v ~= nil and v > 0 then return v end
	return fallback or 0
end

function M.register_managed(hero_unit, map)
	if hero_unit == nil or type(map) ~= "table" then return end
	ST.managed_abilities[hero_unit] = map
	if hero_unit ~= "npc_dota_hero_morphling" then
		for ab_name in pairs(map) do
			if type(ab_name) == "string" and ab_name ~= "" then
				ST.ability_to_hero[ab_name] = hero_unit
			end
		end
	end
end

function M.detect_morphed_hero(unit)
	if unit == nil then return nil end
	for i = 0, 4 do
		local ab = NPC.GetAbilityByIndex(unit, i)
		if ab ~= nil then
			local an = Ability.GetName(ab) or ""
			if an ~= "" and an ~= "generic_hidden" and an:sub(1, 10) ~= "morphling_" then
				local hero_unit = ST.ability_to_hero[an]
				if hero_unit ~= nil then return hero_unit end
			end
		end
	end
	return nil
end

function M.set_morph_context(morph_hcfg, morphed_unit)
	ST.morph_hcfg = morph_hcfg
	ST.morph_unit = morphed_unit
end

function M.clear_morph_context()
	ST.morph_hcfg = nil
	ST.morph_unit = nil
end

function M.get_locked_target(lock_key)
	local st = ST.targets[lock_key or "default"]
	return st ~= nil and st.target or nil
end

function M.unit_dist(a, b)
	local ax, ay = Entity.GetAbsOriginXYZ(a)
	local bx, by = Entity.GetAbsOriginXYZ(b)
	return M.dist2d(ax, ay, bx, by)
end

function M.key_down(code, alt)
	if not code or code == Enum.ButtonCode.KEY_NONE then return false end
	return Input.IsKeyDown(code) and (not alt or alt == Enum.ButtonCode.KEY_NONE or Input.IsKeyDown(alt))
end

function M.is_key_down(hcfg)
	if ST.morph_hcfg ~= nil then
		return ST.morph_hcfg.enabled and M.key_down(ST.morph_hcfg.key_code, ST.morph_hcfg.key_code_alt)
	end
	if not hcfg or not hcfg.enabled then return false end
	return M.key_down(hcfg.key_code, hcfg.key_code_alt)
end

function M.mark_combo_active(now)
	ST.combo_active_until = now + 0.15
end

function M.is_combo_active(now)
	return now < ST.combo_active_until
end

function M.is_guarded(unit, ab, now)
	if unit == nil or ab == nil then return false end
	local idx = Entity.GetIndex(unit)
	local u = ST.cast_guard[idx]
	if u ~= nil then
		local exp = u[ab]
		if exp ~= nil and now < exp then return true end
	end
	local fg = ST.fail_guard[idx]
	if fg ~= nil then
		local f = fg[ab]
		if f ~= nil and f.until_t ~= nil and now < f.until_t then return true end
	end
	return false
end

function M.notify_cast(unit)
	if unit == nil then return end
	local ost = ST.orb_state[Entity.GetIndex(unit)]
	if ost ~= nil then
		ost.atk_target = nil
		ost.moved = true
	end
end

function M.guard_cast(unit, ab, now, dur)
	if unit == nil or ab == nil then return end
	local idx = Entity.GetIndex(unit)
	local u = ST.cast_guard[idx]
	if u == nil then
		u = {}
		ST.cast_guard[idx] = u
	end
	u[ab] = now + (dur or 0.16)

	local fg = ST.fail_guard[idx]
	if fg == nil then
		fg = {}
		ST.fail_guard[idx] = fg
	end
	local f = fg[ab]
	if f == nil then
		f = { count = 0, last_t = 0, until_t = 0, last_ch = -1 }
		fg[ab] = f
	end
	local ch = Ability.GetCurrentCharges(ab) or 0
	if f.last_ch >= 0 and ch < f.last_ch then
		f.count = 1
	elseif now - f.last_t < 0.45 then
		f.count = f.count + 1
		if f.count >= 3 then
			f.until_t = now + 0.40
			f.count = 0
		end
	else
		f.count = 1
	end
	f.last_ch = ch
	f.last_t = now

	M.notify_cast(unit)
end

function M.has_talent(unit, mod_name)
	if unit == nil or mod_name == nil or mod_name == "" then return false end
	if NPC.HasModifier(unit, mod_name) then return true end
	local me = Heroes.GetLocal()
	if unit == me
		or NPC.HasModifier(unit, "modifier_arc_warden_tempest_double")
		or NPC.HasModifier(unit, "modifier_arc_warden_tempest_double_custom") then
		local p = Players.GetLocal()
		local lp = p and Player.GetPlayerID(p) or -1
		local entry = lp >= 0 and net.data.upgrades[tostring(lp)] or nil
		local map = type(entry) == "table" and type(entry.upgrades) == "table" and entry.upgrades or nil
		if map ~= nil and map[mod_name] ~= nil then
			return true
		end
	end
	return false
end

function M.is_ability_enabled(hcfg, ab_name, is_clone)
	if not ab_name then return true end
	if ST.morph_hcfg ~= nil and not is_clone then
		local mdis = ST.morph_hcfg.disabled_abilities
		return not (mdis and mdis[ab_name] == true)
	end
	if not hcfg then return true end
	if is_clone then
		local cdis = hcfg.clone_disabled_abilities
		return not (cdis and cdis[ab_name] == true)
	end
	local dis = hcfg.disabled_abilities
	return not (dis and dis[ab_name] == true)
end

function M.is_item_enabled(key, is_clone)
	local dis = is_clone and cfg.v.core.clone_disabled_items or cfg.v.core.disabled_items
	return not (dis and key and dis[key] == true)
end

function M.is_banished(target)
	for i = 1, #K.BANISH_MODS do
		if NPC.HasModifier(target, K.BANISH_MODS[i]) then return true end
	end
	return false
end

function M.is_wind_waker(target)
	for i = 1, #K.WIND_WAKER_MODS do
		if NPC.HasModifier(target, K.WIND_WAKER_MODS[i]) then return true end
	end
	return false
end

function M.banish_remaining(target, now)
	local best = 0
	for i = 1, #K.BANISH_MODS do
		local m = NPC.GetModifier(target, K.BANISH_MODS[i])
		if m ~= nil then
			local rem = (Modifier.GetDieTime(m) or 0) - now
			if rem > best then best = rem end
		end
	end
	if best <= 0 and (NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_INVULNERABLE) or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_OUT_OF_GAME)) then
		local st = NPC.GetStatesDuration(target, K.INVULN_STATES, true)
		if st ~= nil then
			local rem = math.max(st[K.MOD_ST.MODIFIER_STATE_INVULNERABLE] or 0, st[K.MOD_ST.MODIFIER_STATE_OUT_OF_GAME] or 0)
			if rem > 0.05 and rem < 10.0 then
				best = rem
			end
		end
	end
	return best
end

function M.predict_banish_pos(target, lead, now)
	local x, y, z = Entity.GetAbsOriginXYZ(target)
	local idx = Entity.GetIndex(target)
	local t = now or ctx_mod.now
	local tr = ST.banish_track[idx]
	local vx, vy = 0, 0
	if tr == nil then
		ST.banish_track[idx] = { x = x, y = y, t = t, vx = 0, vy = 0 }
	else
		local dt = t - tr.t
		if dt >= 0.03 and dt <= 0.45 then
			local nvx = (x - tr.x) / dt
			local nvy = (y - tr.y) / dt
			local nspd = math.sqrt(nvx * nvx + nvy * nvy)
			if nspd <= 750 then
				vx = tr.vx * 0.4 + nvx * 0.6
				vy = tr.vy * 0.4 + nvy * 0.6
			else
				vx, vy = 0, 0
			end
			tr.x, tr.y, tr.t, tr.vx, tr.vy = x, y, t, vx, vy
		elseif dt > 0.45 then
			tr.x, tr.y, tr.t, tr.vx, tr.vy = x, y, t, 0, 0
		else
			vx, vy = tr.vx, tr.vy
		end
	end
	local spd = math.sqrt(vx * vx + vy * vy)
	local ww = M.is_wind_waker(target)
	if lead and lead > 0 and spd > 25 and (ww or spd > 40) then
		local max_spd = ww and 360 or 450
		local scale = spd > max_spd and (max_spd / spd) or 1
		return Vector(x + vx * scale * lead, y + vy * scale * lead, z)
	end
	return Vector(x, y, z)
end

function M.find_banished_enemy(unit, ctx, max_range, hcfg)
	local enemies = ctx.enemies
	if #enemies == 0 then return nil, 0 end
	local ux, uy = Entity.GetAbsOriginXYZ(unit)
	local mode = (hcfg ~= nil) and (hcfg.target_mode or 0) or 0
	local cx, cy = ux, uy
	if mode == 0 then
		local cur = Input.GetWorldCursorPos()
		if cur then cx, cy = cur.x, cur.y end
	end
	local limit = max_range or 1000
	local best, best_rem, best_score = nil, 0, math.huge
	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not ctx_mod.is_illusion(e) then
			local rem = M.banish_remaining(e, ctx.now)
			if rem > 0.05 then
				local ex, ey = Entity.GetAbsOriginXYZ(e)
				local du = M.dist2d(ux, uy, ex, ey)
				if du <= limit then
					local score
					if mode == 0 then
						score = M.dist2d(cx, cy, ex, ey)
					elseif mode == 2 then
						score = Entity.GetHealth(e) or 999999
					else
						score = du
					end
					if score < best_score then
						best = e
						best_rem = rem
						best_score = score
					end
				end
			end
		end
	end
	if best ~= nil then
		M.predict_banish_pos(best, 0, ctx.now)
	end
	return best, best_rem
end

function M.is_valid_target(target)
	if target == nil then return false end
	if not Entity.IsAlive(target) or Entity.IsDormant(target) or ctx_mod.is_illusion(target) then
		return false
	end
	if NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_INVULNERABLE) or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_OUT_OF_GAME) then
		return false
	end
	if M.is_banished(target) then return false end
	return true
end

function M.is_bkb(target)
	return NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_MAGIC_IMMUNE)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_DEBUFF_IMMUNE)
end

function M.is_ethereal(target)
	return NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_ATTACK_IMMUNE)
end

function M.is_disabled(target)
	return NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_STUNNED)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_HEXED)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_ROOTED)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_TETHERED)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_NIGHTMARED)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_FEARED)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_TAUNTED)
end

function M.can_cast_spells(unit)
	return not NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_SILENCED)
end

function M.can_cast_items(unit)
	return not NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_MUTED)
end

function M.is_unit_busy(unit)
	if unit == nil or not Entity.IsAlive(unit) then return true end
	if NPC.IsChannellingAbility(unit) then return true end
	if NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_STUNNED)
		or NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_HEXED)
		or NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_NIGHTMARED)
		or NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_FEARED)
		or NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_TAUNTED)
		or NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_OUT_OF_GAME)
		or NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_INVULNERABLE) then
		return true
	end
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(unit, i)
		if ab ~= nil and Ability.IsInAbilityPhase(ab) then return true end
	end
	for i = 1, #K.ITEM_SLOTS do
		local it = NPC.GetItemByIndex(unit, K.ITEM_SLOTS[i])
		if it ~= nil and Ability.IsInAbilityPhase(it) then return true end
	end
	return false
end

function M.spell_defense(target, now)
	local has_reflect = NPC.HasAnyModifier(target, K.REFLECT_MODS)
	local block_rem = 0
	local block_start = nil

	local m_sph = NPC.GetModifier(target, K.MOD_SPHERE_BLOCK)
	if m_sph ~= nil then
		local r = (Modifier.GetDieTime(m_sph) or 0) - now
		if r > block_rem then block_rem = r end
		local ct = Modifier.GetCreationTime(m_sph)
		if ct ~= nil and ct > 0 then block_start = ct end
	end
	local m_mir = NPC.GetModifier(target, K.MOD_MIRROR_BLOCK)
	if m_mir ~= nil then
		local r = (Modifier.GetDieTime(m_mir) or 0) - now
		if r > block_rem then block_rem = r end
		local ct = Modifier.GetCreationTime(m_mir)
		if ct ~= nil and ct > 0 and (block_start == nil or ct > block_start) then block_start = ct end
	end

	local it_sph = NPC.GetItem(target, K.ITEM_SPHERE, true) or NPC.GetItem(target, K.ITEM_PREFIX .. "sphere", true)
	local it_mir = NPC.GetItem(target, K.ITEM_MIRROR, true) or NPC.GetItem(target, K.ITEM_PREFIX .. "mirror_shield", true)
	local has_sph_target = NPC.HasModifier(target, "modifier_" .. K.ITEM_PREFIX .. "sphere_target")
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

	local idx = Entity.GetIndex(target)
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

	local native_prot = NPC.IsLinkensProtected(target) or NPC.IsMirrorProtected(target)
	local pop_until = ST.linken_popped[idx]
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

	return linken_ready, block_rem, has_reflect
end

function M.predict_pos(target, delay)
	local x, y, z = Entity.GetAbsOriginXYZ(target)
	if not delay or delay <= 0 or not NPC.IsRunning(target) or M.is_disabled(target) then
		return Vector(x, y, z)
	end
	local _, yaw = Entity.GetRotationPYR(target)
	local rad = math.rad(yaw or 0)
	local spd = NPC.GetMoveSpeed(target) or 0
	local step = spd * delay
	return Vector(x + math.cos(rad) * step, y + math.sin(rad) * step, z)
end

function M.clamp_pos(ux, uy, uz, tx, ty, tz, max_range)
	local dx = tx - ux
	local dy = ty - uy
	local d = math.sqrt(dx * dx + dy * dy)
	if d <= 1 or not max_range or max_range <= 0 or d <= max_range then
		return Vector(tx, ty, tz)
	end
	local k = max_range / d
	return Vector(ux + dx * k, uy + dy * k, tz)
end

function M.offset_pos(ux, uy, uz, tx, ty, tz, dist_from_target, max_range)
	local dx = tx - ux
	local dy = ty - uy
	local d = math.sqrt(dx * dx + dy * dy)
	if d <= 1 then return Vector(tx, ty, tz) end
	local want = math.max(0, d - (dist_from_target or 0))
	if max_range and max_range > 0 and want > max_range then
		want = max_range
	end
	local k = want / d
	return Vector(ux + dx * k, uy + dy * k, tz)
end

function M.release_target(lock_key)
	local k = lock_key or "default"
	local st = ST.targets[k]
	if st then
		st.target = nil
		st.lost_at = 0
	end
end

local function log_no_target_diag(unit, ctx, range)
	if not cfg.v.core.debug or ctx.now < ST.next_diag_t then return end
	ST.next_diag_t = ctx.now + 5.0
	local all = Heroes.GetAll()
	local ux, uy = Entity.GetAbsOriginXYZ(unit)
	local parts = {}
	local n = 0
	for i = 1, #all do
		local h = all[i]
		if h ~= nil and h ~= ctx.me then
			n = n + 1
			local uname = NPC.GetUnitName(h) or "?"
			if uname:sub(1, 14) == "npc_dota_hero_" then
				uname = uname:sub(15)
			end
			local hx, hy = Entity.GetAbsOriginXYZ(h)
			local d = math.floor(M.dist2d(ux, uy, hx, hy) + 0.5)
			parts[n] = string.format(
				"%s:al=%d,dm=%d,tm=%s,st=%d,il=%d,mi=%d,mm=%d,ok=%d,d=%d",
				uname,
				Entity.IsAlive(h) and 1 or 0,
				Entity.IsDormant(h) and 1 or 0,
				tostring(Entity.GetTeamNum(h)),
				Entity.IsSameTeam(h, ctx.me) and 1 or 0,
				NPC.IsIllusion(h) and 1 or 0,
				NPC.HasModifier(h, "modifier_illusion") and 1 or 0,
				NPC.HasModifier(h, "modifier_player_main_custom") and 1 or 0,
				M.is_valid_target(h) and 1 or 0,
				d
			)
			if n >= 3 then break end
		end
	end
	local s_str = table.concat(parts, "; ")
	local diag = {
		me_tm = ctx.me_team,
		me_il = (ctx.me ~= nil and NPC.IsIllusion(ctx.me)) and 1 or 0,
		compat = ctx_mod.UMBRELLA_COMPAT and 1 or 0,
		h_all = #all,
		ah = #ctx.all_heroes,
		en = #ctx.enemies,
		al = #ctx.allies,
		rng = range,
		s = s_str,
	}
	log.info("combat no target", diag)
end

function M.acquire_target(unit, ctx, hcfg, lock_key, opts)
	local k = (ST.morph_hcfg ~= nil and unit == ctx.me) and "morph" or (lock_key or "default")
	local st = ST.targets[k]
	if st == nil then
		st = { target = nil, lost_at = 0 }
		ST.targets[k] = st
	end

	local now = ctx.now
	local ux, uy = Entity.GetAbsOriginXYZ(unit)
	local range = (opts and opts.range) or (hcfg and hcfg.range) or 1400
	local max_r = range + 150
	local mode = (opts and opts.target_mode ~= nil) and opts.target_mode or (hcfg and hcfg.target_mode or 0)

	if st.target ~= nil then
		if M.is_valid_target(st.target) then
			local tx, ty = Entity.GetAbsOriginXYZ(st.target)
			if M.dist2d(ux, uy, tx, ty) <= max_r then
				st.lost_at = 0
				return st.target
			end
		elseif Entity.IsAlive(st.target) then
			local tx, ty = Entity.GetAbsOriginXYZ(st.target)
			local du = M.dist2d(ux, uy, tx, ty)
			if M.banish_remaining(st.target, now) > 0.05 and du <= max_r then
				st.lost_at = 0
				return nil
			end
			if st.lost_at == 0 then st.lost_at = now end
			if now - st.lost_at < 0.35 then return nil end
		end
		st.target = nil
		st.lost_at = 0
	end

	local enemies = ctx.enemies
	if #enemies == 0 then
		log_no_target_diag(unit, ctx, range)
		return nil
	end

	local cx, cy = ux, uy
	if mode == 0 then
		local cur = Input.GetWorldCursorPos()
		if cur then cx, cy = cur.x, cur.y end
	end

	local best, best_score = nil, math.huge
	for i = 1, #enemies do
		local e = enemies[i]
		if M.is_valid_target(e) then
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			local du = M.dist2d(ux, uy, ex, ey)
			if du <= range then
				local score
				if mode == 0 then
					score = M.dist2d(cx, cy, ex, ey)
				elseif mode == 2 then
					score = Entity.GetHealth(e) or 999999
				else
					score = du
				end
				if score < best_score then
					best_score = score
					best = e
				end
			end
		end
	end

	st.target = best
	st.lost_at = 0
	if best == nil then
		log_no_target_diag(unit, ctx, range)
	end
	return best
end

function M.ability_ready(unit, ab, mana)
	if ab == nil then return false end
	if Ability.GetLevel(ab) <= 0 then return false end
	if Ability.IsHidden(ab) or Ability.IsPassive(ab, false) then return false end
	if Ability.IsInIndefinateCooldown(ab) or not Ability.IsReady(ab) or not Ability.IsActivated(ab) then return false end
	if (Ability.ChargeRestoreTimeRemaining(ab) or 0) > 0 and (Ability.GetCurrentCharges(ab) or 0) <= 0 then return false end
	local m = mana or NPC.GetMana(unit) or 0
	return Ability.IsCastable(ab, m)
end

function M.cast_auto(unit, ab, target, pos, ctx, opts)
	if ab == nil then return false end
	local beh = Ability.GetBehavior(ab, false) or 0
	if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_PASSIVE) ~= 0 then return false end

	local is_imm = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_IMMEDIATE) ~= 0
	local cp = is_imm and 0 or (Ability.GetCastPoint(ab, true) or 0)
	local turn = 0
	if not is_imm and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) == 0 then
		if pos ~= nil then
			turn = NPC.GetTimeToFacePosition(unit, pos) or 0
		elseif target ~= nil then
			turn = NPC.GetTimeToFace(unit, target) or 0
		end
	end
	local lock = is_imm and 0.04 or math.max(0.10, cp + turn + (ctx.ping or 0) + 0.03)
	local gap = is_imm and 0.04 or 0.08
	local id = (opts and opts.id) or "x6_combo"

	if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0 then
		return orders.cast_no_target(unit, ab, K.PRIO_COMBO, lock, gap, false, id)
	end
	if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0 then
		if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0 and pos ~= nil then
			return orders.cast_position(unit, ab, pos, K.PRIO_COMBO, lock, gap, false, id)
		end
		if target ~= nil then
			return orders.cast_target(unit, ab, target, K.PRIO_COMBO, lock, gap, false, id)
		end
	end
	if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0 and pos ~= nil then
		return orders.cast_position(unit, ab, pos, K.PRIO_COMBO, lock, gap, false, id)
	end
	return false
end

function M.scan_unit_items(unit, now)
	local idx = Entity.GetIndex(unit)
	local cache = ST.item_cache[idx]
	if cache == nil then
		cache = { next_t = 0, list = {}, n = 0 }
		ST.item_cache[idx] = cache
	end
	if now < cache.next_t then return cache.list, cache.n end
	cache.next_t = now + 0.16

	local list = cache.list
	local n = 0
	local mana = NPC.GetMana(unit) or 0
	for i = 1, #K.ITEM_SLOTS do
		local it = NPC.GetItemByIndex(unit, K.ITEM_SLOTS[i])
		if it ~= nil and Item.IsItemEnabled(it) and Ability.IsReady(it) and Ability.IsActivated(it) and Ability.IsCastable(it, mana) then
			local raw = Ability.GetName(it)
			local key = M.normalize_name(raw)
			local spec
			if raw == K.ITEM_PREFIX .. "spirit_vessel_custom" or raw == K.ITEM_PREFIX .. "essence_distiller_custom" then
				spec = K.VESSEL_AREA
			elseif raw == K.ITEM_PREFIX .. "urn_of_shadows_custom" then
				spec = K.URN_CUSTOM
			else
				spec = K.ITEMS[key]
			end
			if spec ~= nil and (not spec.need_charges or (Ability.GetCurrentCharges(it) or 0) > 0) then
				n = n + 1
				local slot = list[n]
				if slot == nil then slot = {}; list[n] = slot end
				slot.ab = it
				slot.key = key
				slot.spec = spec
				slot.range = (spec == K.VESSEL_AREA or spec == K.URN_CUSTOM) and M.cast_range(it, spec.range) or spec.range or M.cast_range(it, 0)
			end
		end
	end
	for i = n + 1, #list do list[i] = nil end
	cache.n = n
	if n > 1 then table.sort(list, item_sort) end
	return list, n
end

function M.try_break_linken(unit, target, ctx, hcfg, cheap_spell, fallback_spells)
	if not hcfg or not hcfg.break_linken then return false end
	if NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE_ENEMY) then
		return false
	end
	local linken_ready, block_rem, has_reflect = M.spell_defense(target, ctx.now)
	if not linken_ready or block_rem > 0 or has_reflect then return false end

	local ux, uy = Entity.GetAbsOriginXYZ(unit)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local dist = M.dist2d(ux, uy, tx, ty)
	local bonus = NPC.GetCastRangeBonus(unit) or 0
	local hull = (NPC.GetHullRadius(unit) or 24) + (NPC.GetHullRadius(target) or 24)

	local best_ab, best_cost, best_speed = nil, 999, 0
	if hcfg.use_items and M.can_cast_items(unit) then
		local list, n = M.scan_unit_items(unit, ctx.now)
		local is_cl = unit ~= ctx.me and ctx.me_name == "npc_dota_hero_arc_warden"
		for i = 1, n do
			local entry = list[i]
			local cost = (entry.spec.cast ~= "point" and M.is_item_enabled(entry.key, is_cl)) and K.BREAK_COSTS[entry.key] or nil
			if cost ~= nil and cost < best_cost and not M.is_guarded(unit, entry.ab, ctx.now)
				and Item.IsItemEnabled(entry.ab) and Ability.IsReady(entry.ab) then
				local r = entry.range
				if r <= 0 then r = M.cast_range(entry.ab, 0) end
				if dist <= r + bonus + hull + 20 then
					best_ab = entry.ab
					best_cost = cost
					best_speed = entry.spec.speed or 0
				end
			end
		end
	end

	if cheap_spell ~= nil and M.can_cast_spells(unit) and M.ability_ready(unit, cheap_spell) then
		local sr = M.cast_range(cheap_spell, 0) + bonus + hull + 20
		if dist <= sr and 8 < best_cost and not M.is_guarded(unit, cheap_spell, ctx.now) then
			best_ab = cheap_spell
			best_cost = 8
			best_speed = 900
		end
	end

	if best_ab == nil and fallback_spells ~= nil and M.can_cast_spells(unit) and not M.is_bkb(target) then
		local mana = NPC.GetMana(unit) or 0
		local enemy_team = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_ENEMY
		for i = 1, #fallback_spells do
			local ab = fallback_spells[i]
			local name = Ability.GetName(ab)
			local spec = M.BREAK_SPELLS[M.normalize_name(name)]
			if M.is_ability_enabled(hcfg, name) and not Ability.IsUltimate(ab)
				and not M.is_guarded(unit, ab, ctx.now) and M.ability_ready(unit, ab, mana)
				and ((Ability.GetBehavior(ab, false) or 0) & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0
				and ((Ability.GetTargetTeam(ab, false) or 0) & enemy_team) ~= 0
				and dist <= M.cast_range(ab, 0) + bonus + hull then
				local cand_cost = spec ~= nil and spec.cost or (50 + math.min(40, Ability.GetCooldownLength(ab) or 0))
				if cand_cost < best_cost then
					best_ab, best_cost, best_speed = ab, cand_cost, (spec and spec.speed) or 0
				end
			end
		end
	end

	if best_ab == nil then return false end
	local travel = best_speed > 0 and (dist / best_speed) or 0.05
	local cast_time = (Ability.GetCastPoint(best_ab, true) or 0) + (NPC.GetTimeToFace(unit, target) or 0) + (ctx.ping or 0)
	if orders.cast_target(unit, best_ab, target, K.PRIO_COMBO, math.max(0.14, cast_time), 0.06, false, "x6_brk_linken") then
		M.guard_cast(unit, best_ab, ctx.now, 0.20)
		local ic = ST.item_cache[Entity.GetIndex(unit)]
		if ic ~= nil then ic.next_t = 0 end
		ST.linken_popped[Entity.GetIndex(target)] = ctx.now + cast_time + travel + 1.15
		return true
	end
	return false
end

local function is_extra_skip(name)
	if K.EXTRA_SKIP[name] then return true end
	for i = 1, #K.EXTRA_SKIP_PREFIX do
		local p = K.EXTRA_SKIP_PREFIX[i]
		if name:sub(1, #p) == p then return true end
	end
	local base = name:gsub("_custom%d*$", "")
	for i = 1, #K.EXTRA_SKIP_SUFFIX do
		local s = K.EXTRA_SKIP_SUFFIX[i]
		if (#name >= #s and name:sub(-#s) == s) or (#base >= #s and base:sub(-#s) == s) then return true end
	end
	return false
end

function M.find_dead_shot_ricochet(unit, target, ctx, ab)
	if unit == nil or target == nil or ab == nil then return nil, false, nil, 0 end
	local ux, uy = Entity.GetAbsOriginXYZ(unit)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local bonus = NPC.GetCastRangeBonus(unit) or 0
	local q_rng = M.cast_range(ab, 1000) + bonus
	local ric_rng = M.special(ab, "range", 1500)
	local q_spd = M.special(ab, "speed", 2000)
	local cp = Ability.GetCastPoint(ab, true) or 0.15
	local ping = ctx and ctx.ping or 0
	local max_ric = math.max(400, ric_rng - 120)
	local disabled = M.is_disabled(target)
	local best, is_tree, best_dir, best_score, best_dist = nil, false, nil, 99999, 0

	local function consider(obj, tree_flag)
		if tree_flag and not Tree.IsActive(obj) then return end
		local ox, oy = Entity.GetAbsOriginXYZ(obj)
		local d_ma = M.dist2d(ux, uy, ox, oy)
		if d_ma < 40 or d_ma > q_rng - 25 then return end
		local d_at = M.dist2d(ox, oy, tx, ty)
		if d_at < 60 or d_at > max_ric then return end
		local lead = disabled and 0.04 or math.min(0.42, ((d_ma + d_at) / q_spd + cp + ping) * 0.52)
		local pred = M.predict_pos(target, lead)
		local pd_at = M.dist2d(ox, oy, pred.x, pred.y)
		if pd_at < 50 or pd_at > max_ric then return end
		local score = d_ma + pd_at + (tree_flag and -40 or 0)
		if score < best_score then
			best_score = score
			best = obj
			is_tree = tree_flag
			best_dir = pred
			best_dist = d_ma + d_at
		end
	end

	local trees = Entity.GetTreesInRadius(unit, q_rng, true)
	if trees ~= nil then
		for j = 1, #trees do
			consider(trees[j], true)
		end
	end
	local ttrees = Entity.GetTempTreesInRadius(unit, q_rng)
	if ttrees ~= nil then
		for j = 1, #ttrees do
			consider(ttrees[j], true)
		end
	end
	local team = ctx and ctx.me_team or Entity.GetTeamNum(unit)
	local units = NPCs.InRadius(Vector(ux, uy, 0), q_rng, team, Enum.TeamType.TEAM_ENEMY, false, true)
	for j = 1, #units do
		local u = units[j]
		if u ~= nil and u ~= unit and u ~= target and Entity.IsAlive(u) and not Entity.IsDormant(u)
			and not NPC.IsWard(u) and not NPC.IsCourier(u) then
			if not Entity.IsHero(u) then
				consider(u, false)
			else
				local lr, br = M.spell_defense(u, ctx.now)
				if not lr and br <= 0 then
					consider(u, false)
				end
			end
		end
	end
	return best, is_tree, best_dir, best_dist
end

local function cast_extra_dead_shot(unit, ab, target, ctx, ux, uy, uz, tx, ty, dist, bonus, hull, untargetable, has_reflect, linken_ready, block_rem)
	if cfg.v.chain.enabled and M.is_disabled(target) then
		return false
	end
	local cp = Ability.GetCastPoint(ab, true) or 0.15
	local ping = ctx.ping or 0
	local best, is_tree, best_dir = M.find_dead_shot_ricochet(unit, target, ctx, ab)
	if best ~= nil and best_dir ~= nil then
		if is_tree then
			return orders.cast_vector_tree(ctx.me_player, unit, ab, best, best_dir, K.PRIO_COMBO, cp + ping + 0.04, 0.06, false, "x6_extra_ds")
		end
		return orders.cast_vector_target(ctx.me_player, unit, ab, best, best_dir, K.PRIO_COMBO, cp + ping + 0.04, 0.06, false, "x6_extra_ds")
	end
	local q_rng = M.cast_range(ab, 1000) + bonus
	if not untargetable and not has_reflect and not linken_ready and block_rem <= 0 and dist <= q_rng + hull then
		return orders.cast_vector_target(ctx.me_player, unit, ab, target, Vector(ux, uy, uz), K.PRIO_COMBO, cp + ping + 0.04, 0.06, false, "x6_extra_ds")
	end
	return false
end

function M.cast_extra_abilities(unit, target, ctx, hcfg, is_clone)
	if unit == nil or target == nil or not hcfg then return false end
	if not M.can_cast_spells(unit) or M.is_unit_busy(unit) then return false end
	if M.is_banished(target) then return false end
	local uname = (ST.morph_unit ~= nil and unit == ctx.me) and ST.morph_unit or NPC.GetUnitName(unit)
	local managed = uname ~= nil and ST.managed_abilities[uname] or nil
	if managed == nil then return false end

	local now = ctx.now
	local mana = NPC.GetMana(unit) or 0
	local ux, uy, uz = Entity.GetAbsOriginXYZ(unit)
	local tx, ty, tz = Entity.GetAbsOriginXYZ(target)
	local dist = M.dist2d(ux, uy, tx, ty)
	local bonus = NPC.GetCastRangeBonus(unit) or 0
	local hull = (NPC.GetHullRadius(unit) or 24) + (NPC.GetHullRadius(target) or 24)
	local bkb_on = M.is_bkb(target)
	local untargetable = NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE_ENEMY)
	local linken_ready, block_rem, has_reflect = M.spell_defense(target, now)
	local bad_beh = K.AB_BEH.DOTA_ABILITY_BEHAVIOR_PASSIVE
		| K.AB_BEH.DOTA_ABILITY_BEHAVIOR_CHANNELLED
		| K.AB_BEH.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING
		| K.AB_BEH.DOTA_ABILITY_BEHAVIOR_TOGGLE
		| K.AB_BEH.DOTA_ABILITY_BEHAVIOR_ATTACK

	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(unit, i)
		if ab ~= nil and M.ability_ready(unit, ab, mana) and not M.is_guarded(unit, ab, now) then
			local name = Ability.GetName(ab) or ""
			if name ~= "" and not managed[name] and not is_extra_skip(name) and M.is_ability_enabled(hcfg, name, is_clone) then
				if name == "muerta_dead_shot_custom" then
					if not bkb_on and ctx.me_player ~= nil and cast_extra_dead_shot(unit, ab, target, ctx, ux, uy, uz, tx, ty, dist, bonus, hull, untargetable, has_reflect, linken_ready, block_rem) then
						M.guard_cast(unit, ab, now, 0.40)
						return true
					end
				else
				local beh = Ability.GetBehavior(ab, false) or 0
				if (beh & bad_beh) == 0 then
					local is_no_t = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0
					local is_unit_t = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0
					local is_pt = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0
					local ok = false
					local imm = Ability.GetImmunityType(ab) or 0
					local pierces_bkb = (imm == Enum.ImmunityTypes.SPELL_IMMUNITY_ENEMIES_YES)

					if is_no_t then
						local r = M.cast_range(ab, 0)
						if r <= 0 then
							r = M.special(ab, "radius", 0)
							if r <= 0 then r = M.special(ab, "aoe", 0) end
							if r <= 0 then r = M.special(ab, "range", 0) end
							if r <= 0 then r = 550 end
						else
							r = r + bonus
						end
						if dist <= r + hull and (not bkb_on or pierces_bkb or (Ability.GetDamageType(ab) or 0) == 0) then
							ok = M.cast_auto(unit, ab, target, nil, ctx, { id = "x6_extra" })
						end
					elseif is_unit_t then
						local tt = Ability.GetTargetTeam(ab, false) or 0
						if (tt & K.TEAM_ENEMY) ~= 0 and not untargetable and not has_reflect and not linken_ready and block_rem <= 0 and (not bkb_on or pierces_bkb) then
							local r = M.cast_range(ab, 600) + bonus + hull
							if dist <= r then
								ok = orders.cast_target(unit, ab, target, K.PRIO_COMBO, 0.14, 0.08, false, "x6_extra")
							end
						end
					elseif is_pt then
						if not bkb_on or pierces_bkb then
							local r = M.cast_range(ab, 600) + bonus
							if dist <= r + hull then
								local pos = M.clamp_pos(ux, uy, uz, tx, ty, tz, r)
								ok = orders.cast_position(unit, ab, pos, K.PRIO_COMBO, 0.14, 0.08, false, "x6_extra")
							end
						end
					end

					if ok then
						M.guard_cast(unit, ab, now, 0.20)
						return true
					end
				end
				end
			end
		end
	end
	return false
end

local function should_use_eblade(unit, target, e_ab, list, n, opts, mana)
	if opts and (opts.magic_hero or opts.use_eblade) then return true end
	if NPC.HasModifier(unit, "modifier_muerta_pierce_the_veil_custom") then return true end
	if M.is_ethereal(target) then return true end
	local is_cl = opts and opts.is_clone == true
	for i = 1, n do
		local ent = list[i]
		if K.MAGIC_ITEMS[ent.key] and M.is_item_enabled(ent.key, is_cl) and Ability.IsReady(ent.ab) then
			return true
		end
	end
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(unit, i)
		if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsPassive(ab, false)
			and Ability.GetLevel(ab) > 0 and Ability.IsReady(ab) and Ability.IsActivated(ab)
			and Ability.IsCastable(ab, mana) and (Ability.GetDamageType(ab) or 0) == K.DMG_MAGICAL then
			return true
		end
	end
	if NPC.IsHero(unit) then
		local base = M.special(e_ab, "blast_damage_base", 60)
		local mult = M.special(e_ab, "blast_stat_multiplier", 80) * 0.01
		local stats = (Hero.GetStrengthTotal(unit) or 0) + (Hero.GetAgilityTotal(unit) or 0) + (Hero.GetIntellectTotal(unit) or 0)
		local raw = base + mult * stats
		local mr = NPC.GetMagicalArmorValue(target) or 0.25
		local est = raw * (1 - mr) * 1.20
		if (Entity.GetHealth(target) or 999999) <= est then
			return true
		end
	end
	return false
end

local function is_stagger_blocked(target, key, spec, dist, now, ping)
	local mods = K.STAGGER_MODS[key]
	if mods == nil then return false end
	local pkey = tostring(Entity.GetIndex(target)) .. "_" .. key
	local pend_t = ST.pending_item[pkey]
	if pend_t ~= nil and now < pend_t then return true end
	local lead = (spec.speed and (dist / spec.speed) or 0) + (spec.delay or 0) + (ping or 0) + 0.18
	for i = 1, #mods do
		local m = NPC.GetModifier(target, mods[i])
		if m ~= nil and ((Modifier.GetDieTime(m) or 0) - now) > lead then
			return true
		end
	end
	return false
end

function M.use_items(unit, target, ctx, hcfg, opts)
	if not hcfg or not hcfg.use_items or not M.can_cast_items(unit) then return false end
	local now = ctx.now
	local idx = Entity.GetIndex(unit)
	local list, n = M.scan_unit_items(unit, now)
	if n == 0 then return false end

	local ux, uy, uz = Entity.GetAbsOriginXYZ(unit)
	local tx, ty, tz = Entity.GetAbsOriginXYZ(target)
	local dist = M.dist2d(ux, uy, tx, ty)
	local mana = NPC.GetMana(unit) or 0
	local bonus = NPC.GetCastRangeBonus(unit) or 0
	local hull = (NPC.GetHullRadius(unit) or 24) + (NPC.GetHullRadius(target) or 24)
	local bkb_on = M.is_bkb(target)
	local untargetable = NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE)
		or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE_ENEMY)
	local linken_ready, block_rem, has_reflect = M.spell_defense(target, now)
	local hp_pct = ((Entity.GetHealth(unit) or 1) / math.max(1, Entity.GetMaxHealth(unit) or 1)) * 100
	local rooted = NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_ROOTED)

	local is_cl = opts and opts.is_clone == true
	if opts and opts.use_blink ~= false and hcfg.use_blink and not opts.skip_blink and not rooted then
		local min_b = opts.blink_min or 450
		local blink_broken = NPC.HasModifier(unit, "modifier_blink_break_custom")
		for i = 1, n do
			local e = list[i]
			if e.spec.cat == "blink" and M.is_item_enabled(e.key, is_cl) and Ability.IsReady(e.ab) and Ability.IsActivated(e.ab) and not M.is_guarded(unit, e.ab, now) then
				local max_r
				if e.key == "fallen_sky" then
					max_r = e.spec.range + bonus
				elseif blink_broken then
					local br = Ability.GetLevelSpecialValueFor(e.ab, "break_range", -1)
					max_r = (br and br > 0) and br or 350
				else
					max_r = e.spec.range
				end
				if dist > min_b and dist <= max_r + 220 then
					local off = opts.blink_offset or e.spec.blink_off or 260
					local pos = M.offset_pos(ux, uy, uz, tx, ty, tz, off, max_r)
					if orders.cast_position(unit, e.ab, pos, K.PRIO_COMBO, 0.04, 0.04, false, "x6_blink") then
						M.guard_cast(unit, e.ab, now, 0.16)
						ST.item_cache[idx].next_t = 0
						return true
					end
				end
				break
			end
		end
	end

	local icfg = cfg.v.items
	for i = 1, n do
		local e = list[i]
		local spec = e.spec
		if spec.cat ~= "blink" and M.is_item_enabled(e.key, is_cl) and Ability.IsReady(e.ab) and Ability.IsActivated(e.ab) and Ability.IsCastable(e.ab, mana) and not M.is_guarded(unit, e.ab, now) then
			local skip = false
			if spec.bkb_opt and not hcfg.use_bkb then skip = true end
			if spec.magic_only and not should_use_eblade(unit, target, e.ab, list, n, opts, mana) then skip = true end
			if spec.after_spells and opts and opts.allow_mom == false then skip = true end
			if spec.max_hp_pct and hp_pct > spec.max_hp_pct then skip = true end
			if spec.min_hp_pct and hp_pct < spec.min_hp_pct then skip = true end
			if spec.min_dist and dist < spec.min_dist then skip = true end
			if opts and opts.stagger_cc and is_stagger_blocked(target, e.key, spec, dist, now, ctx.ping) then skip = true end

			local casted = false
			local lock = (spec.instant or spec.cat == "buff") and 0.03 or 0.06
			local gap = (spec.instant or spec.cat == "buff") and 0.03 or 0.05

			if not skip and spec.cat == "buff" then
				local ok_buff = true
				local k = e.key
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
				if ok_buff and dist <= (spec.self_range or 800) then
					if spec.cast == "auto" then
						casted = M.cast_auto(unit, e.ab, unit, Vector(ux, uy, uz), ctx, opts)
					else
						casted = orders.cast_no_target(unit, e.ab, K.PRIO_COMBO, lock, gap, false, "x6_buff")
					end
				end
			elseif not skip and spec.cat == "locket" then
				if icfg.locket_en then
					local ch = Ability.GetCurrentCharges(e.ab) or 0
					if ch > 0 and (hp_pct <= icfg.locket_low_hp or (ch >= icfg.locket_charges and hp_pct < 98 and dist <= (spec.range or 650))) then
						casted = M.cast_auto(unit, e.ab, unit, Vector(ux, uy, uz), ctx, opts)
					end
				end
			elseif not skip and spec.cat == "wand" then
				if icfg.wand_en then
					local ch = Ability.GetCurrentCharges(e.ab) or 0
					if ch >= icfg.wand_charges and hp_pct <= icfg.wand_hp and dist <= (spec.self_range or 900) then
						casted = orders.cast_no_target(unit, e.ab, K.PRIO_COMBO, lock, gap, false, "x6_wand")
					end
				end
			elseif not skip and spec.cat == "heal" then
				if icfg.meka_en and hp_pct <= icfg.meka_hp and dist <= (spec.self_range or 850) then
					casted = orders.cast_no_target(unit, e.ab, K.PRIO_COMBO, lock, gap, false, "x6_heal")
				end
			elseif not skip and spec.cat == "heal_emg" then
				if icfg.emg_en and hp_pct <= icfg.emg_hp and dist <= (spec.self_range or 900) then
					casted = orders.cast_no_target(unit, e.ab, K.PRIO_COMBO, lock, gap, false, "x6_emg")
				end
			elseif not skip and spec.cat == "mana" then
				if icfg.mana_en then
					local mana_pct = (mana / math.max(1, NPC.GetMaxMana(unit) or 1)) * 100
					if mana_pct <= (icfg.mana_pct or 55) and dist <= (spec.self_range or 1000) then
						casted = orders.cast_no_target(unit, e.ab, K.PRIO_COMBO, lock, gap, false, "x6_mana")
					end
				end
			elseif not skip and spec.cat == "dash" then
				local leashed = NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_TETHERED)
				if hcfg.use_blink and not rooted and not leashed then
					local atk_rng = (NPC.GetAttackRange(unit) or 150) + (NPC.GetAttackRangeBonus(unit) or 0) + hull
					if dist > atk_rng + 120 and dist <= atk_rng + 480 then
						local dash_r = M.special(e.ab, "range", spec.range or 270)
						local pos = M.clamp_pos(ux, uy, uz, tx, ty, uz, dash_r)
						casted = orders.cast_position(unit, e.ab, pos, K.PRIO_COMBO, 0.12 + (ctx.ping or 0), 0.10, false, "x6_cc_falcon")
					end
				end
			elseif not skip then
				if bkb_on and not spec.bkb then skip = true end
				if e.key == "meteor_hammer" and not skip then
					local hard_st = NPC.GetStatesDuration(target, {
						[K.MOD_ST.MODIFIER_STATE_STUNNED] = true,
						[K.MOD_ST.MODIFIER_STATE_HEXED] = true,
						[K.MOD_ST.MODIFIER_STATE_NIGHTMARED] = true,
						[K.MOD_ST.MODIFIER_STATE_TAUNTED] = true,
						[K.MOD_ST.MODIFIER_STATE_FEARED] = true,
						[K.MOD_ST.MODIFIER_STATE_FROZEN] = true,
					}, true)
					local h_rem = math.max(
						hard_st[K.MOD_ST.MODIFIER_STATE_STUNNED] or 0,
						hard_st[K.MOD_ST.MODIFIER_STATE_HEXED] or 0,
						hard_st[K.MOD_ST.MODIFIER_STATE_NIGHTMARED] or 0,
						hard_st[K.MOD_ST.MODIFIER_STATE_TAUNTED] or 0,
						hard_st[K.MOD_ST.MODIFIER_STATE_FEARED] or 0,
						hard_st[K.MOD_ST.MODIFIER_STATE_FROZEN] or 0
					)
					if h_rem < 1.35 or M.is_banished(target) then skip = true end
				end
				if spec.cast == "target" and untargetable then skip = true end
				if spec.cast == "auto" and untargetable then
					local abeh = Ability.GetBehavior(e.ab, false) or 0
					if (abeh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0 and (abeh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) == 0 then
						skip = true
					end
				end
				if spec.linken and (has_reflect or block_rem > 0) then skip = true end
				if not skip and spec.linken and linken_ready then
					if M.try_break_linken(unit, target, ctx, hcfg) then return true end
					skip = true
				end
				if not skip then
					local r = e.range > 0 and e.range or M.cast_range(e.ab, 0)
					if (e.key == "starforge_seal" or e.key == "alchemist_gold_khanda") and not M.is_disabled(target) and dist > 650 then
						skip = true
					end
					if not skip and dist <= r + bonus + hull then
						local pred
						if spec.delay then
							pred = M.predict_pos(target, M.is_disabled(target) and 0.1 or 0.55)
						elseif spec.speed then
							pred = M.predict_pos(target, dist / spec.speed + (ctx.ping or 0))
						else
							pred = Vector(tx, ty, tz)
						end
						if spec.cast == "no_target" then
							casted = orders.cast_no_target(unit, e.ab, K.PRIO_COMBO, lock, gap, false, "x6_item")
						elseif spec.cast == "point" then
							local cpos = r > 0 and M.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r + bonus) or pred
							casted = orders.cast_position(unit, e.ab, cpos, K.PRIO_COMBO, lock, gap, false, "x6_item")
						elseif spec.cast == "target" then
							casted = orders.cast_target(unit, e.ab, target, K.PRIO_COMBO, lock, gap, false, "x6_item")
						else
							casted = M.cast_auto(unit, e.ab, target, pred, ctx, opts)
						end
					end
				end
			end

			if casted then
				if cfg.v.core.debug and (e.key == "guardian_greaves" or e.key == "spirit_vessel" or e.key == "crimson_guard") then
					log.info("combo item order", { item = e.key, hp = math.floor(hp_pct), dist = math.floor(dist), clone = is_cl, cast = spec.cast })
				end
				M.guard_cast(unit, e.ab, now, 0.16)
				ST.item_cache[idx].next_t = 0
				if opts and opts.stagger_cc and K.STAGGER_MODS[e.key] ~= nil then
					local pkey = tostring(Entity.GetIndex(target)) .. "_" .. e.key
					ST.pending_item[pkey] = now + (spec.speed and (dist / spec.speed) or 0) + (spec.delay or 0) + 0.35
				end
				return true
			end
		end
	end
	return false
end

function M.on_projectile(data)
	if data == nil or data.isAttack ~= true or data.source == nil then return end
	local ost = ST.orb_state[Entity.GetIndex(data.source)]
	if ost ~= nil then
		local t = GameRules.GetGameTime()
		ost.proj_t = t
		ost.windup_end_t = 0
		local spa = NPC.GetSecondsPerAttack(data.source, false) or NPC.GetAttackTime(data.source) or 1.0
		ost.next_atk_t = t + math.max(0.08, spa - (ost.windup or 0.2) - 0.04)
	end
end

function M.is_winding_up(unit, now)
	if unit == nil then return false end
	local ost = ST.orb_state[Entity.GetIndex(unit)]
	if ost == nil or ost.atk_cmd_t <= 0 or ost.proj_t >= ost.atk_cmd_t then return false end
	local t = now or ctx_mod.now
	if NPC.IsRanged(unit) then
		return t < ost.windup_end_t + 0.35 and (NPC.IsAttacking(unit) or t < ost.atk_cmd_t + 0.25)
	end
	return t < ost.windup_end_t
end

function M.orbwalk(unit, target, ctx, hcfg, opts)
	if not hcfg then return false end
	if not (opts and opts.skip_extra) and M.cast_extra_abilities(unit, target, ctx, hcfg, opts and opts.is_clone) then
		return true
	end
	if cfg.v.core.auto_micro and not (opts and opts.is_clone) and unit == ctx.me then
		M.micro_illusions(unit, target, ctx)
	end
	if NPC.HasState(unit, K.MOD_ST.MODIFIER_STATE_DISARMED) then return false end

	local now = ctx.now
	local idx = Entity.GetIndex(unit)
	local ost = ST.orb_state[idx]
	if ost == nil then
		ost = { atk_cmd_t = 0, windup_end_t = 0, next_atk_t = 0, proj_t = 0, windup = 0.25, atk_target = nil, moved = false }
		ST.orb_state[idx] = ost
	end

	local ux, uy, uz = Entity.GetAbsOriginXYZ(unit)
	local tx, ty, tz = Entity.GetAbsOriginXYZ(target)
	local dist = M.dist2d(ux, uy, tx, ty)
	local atk_range = (NPC.GetAttackRange(unit) or 150) + (NPC.GetAttackRangeBonus(unit) or 0)
	local hull = (NPC.GetHullRadius(unit) or 24) + (NPC.GetHullRadius(target) or 24)
	local eff_range = atk_range + hull
	local in_range = dist <= eff_range + 20
	local ethereal = M.is_ethereal(target)
	local app_r = opts and opts.approach_range or 0
	local need_approach = app_r > 0 and dist > app_r - 20 and dist <= app_r + 300

	if ethereal then
		local keep = math.max(180, eff_range - 100)
		if app_r > 0 and app_r < keep then keep = math.max(180, app_r - 30) end
		if dist > keep + 45 then
			ost.moved = true
			ost.atk_target = nil
			local pos = M.offset_pos(ux, uy, uz, tx, ty, tz, keep, 0)
			return orders.move(unit, pos, K.PRIO_COMBO, 0.06, 0.12, false, "x6_orb_eth")
		end
		return false
	end

	local ranged = NPC.IsRanged(unit)
	local do_orb
	if opts and opts.orbwalk ~= nil then
		do_orb = opts.orbwalk == true
	else
		do_orb = (hcfg.orbwalk == true) and not (opts and opts.is_clone)
	end

	if not in_range then
		if not do_orb then
			if ost.atk_target ~= target or ost.moved or (not NPC.IsAttacking(unit) and not NPC.IsRunning(unit) and (now - ost.atk_cmd_t) >= 0.35) then
				if orders.attack(ctx.me_player, unit, target, K.PRIO_COMBO, 0.06, 0.12, false, "x6_orb_atk") then
					ost.atk_target = target
					ost.moved = false
					ost.atk_cmd_t = now
				end
			end
			return true
		end
		if ost.atk_cmd_t > 0 and ost.proj_t < ost.atk_cmd_t and dist <= eff_range + 180
			and (ranged and now < ost.windup_end_t + 0.35 or now < ost.windup_end_t) then
			return true
		end
		ost.moved = true
		ost.atk_target = nil
		return orders.move(unit, Vector(tx, ty, tz), K.PRIO_COMBO, 0.06, 0.10, false, "x6_orb_chase")
	end

	local cur = nil
	local wants_kite = false
	if do_orb and need_approach then
		cur = Vector(tx, ty, tz)
		wants_kite = true
	elseif do_orb then
		cur = Input.GetWorldCursorPos()
		if cur ~= nil and M.dist2d(cur.x, cur.y, tx, ty) > 190 and M.dist2d(ux, uy, cur.x, cur.y) > 100 then
			wants_kite = true
		end
	end

	if not wants_kite then
		if ost.atk_target ~= target or ost.moved or (not NPC.IsAttacking(unit) and (now - ost.atk_cmd_t) >= 0.35) then
			if orders.attack(ctx.me_player, unit, target, K.PRIO_COMBO, 0.06, 0.08, false, "x6_orb_atk") then
				ost.atk_target = target
				ost.moved = false
				ost.atk_cmd_t = now
			end
		end
		return true
	end

	if ost.atk_cmd_t > 0 and ost.proj_t < ost.atk_cmd_t then
		if ranged then
			if now < ost.windup_end_t + 0.45 then return true end
		elseif now < ost.windup_end_t then
			return true
		end
	end

	if now >= ost.next_atk_t then
		local atk_time = NPC.GetSecondsPerAttack(unit, false) or NPC.GetAttackTime(unit) or 1.0
		local raw_as = NPC.GetAttackSpeed(unit) or 1.0
		local as_mult = raw_as > 10 and (raw_as / 100) or math.max(0.2, raw_as)
		local base_pt = NPC.GetAttackAnimPoint(unit) or 0.30
		local windup = math.max(0.04, math.min(0.55, base_pt / as_mult))
		local turn = NPC.GetTimeToFace(unit, target) or 0
		if orders.attack(ctx.me_player, unit, target, K.PRIO_COMBO, 0.06, 0.07, false, "x6_orb_atk") then
			ost.atk_cmd_t = now
			ost.windup = windup
			ost.windup_end_t = now + turn + windup + (ctx.ping or 0) + 0.08
			ost.next_atk_t = now + math.max(0.14, atk_time - 0.03)
			ost.atk_target = target
			ost.moved = false
			return true
		end
		return false
	end

	local can_move = ranged and (ost.proj_t >= ost.atk_cmd_t) or (not ranged and now >= ost.windup_end_t)
	if can_move and now < ost.next_atk_t - 0.05 then
		if orders.move(unit, cur, K.PRIO_COMBO, 0.05, 0.08, false, "x6_orb_mv") then
			ost.moved = true
		end
	end
	return true
end

local function is_combat_summon(u, me, pid)
	if u == nil or u == me or not Entity.IsAlive(u) then return false end
	if NPC.IsIllusion(u) then
		return pid >= 0 and NPC.IsControllableByPlayer(u, pid)
	end
	if NPC.IsHero(u) then return false end
	if NPC.HasModifier(u, K.CLONE_MODS[1]) or NPC.HasModifier(u, K.CLONE_MODS[2]) then return false end
	if pid < 0 or not NPC.IsControllableByPlayer(u, pid) then return false end
	if NPC.IsCourier(u) or NPC.IsStructure(u) or NPC.IsWard(u) or NPC.IsWaitingToSpawn(u) then return false end
	if NPC.HasState(u, K.MOD_ST.MODIFIER_STATE_INVULNERABLE)
		or NPC.HasState(u, K.MOD_ST.MODIFIER_STATE_OUT_OF_GAME)
		or NPC.HasState(u, K.MOD_ST.MODIFIER_STATE_DISARMED) then
		return false
	end
	if (NPC.GetTrueDamage(u) or 0) <= 0 then return false end
	local uname = NPC.GetUnitName(u) or ""
	local pats = K.SKIP_SUMMON_PATTERNS
	for i = 1, #pats do
		if uname:find(pats[i], 1, true) ~= nil then
			return false
		end
	end
	return true
end

function M.micro_illusions(me, target, ctx)
	if not cfg.v.core.auto_micro then return end
	if me == nil or target == nil or ctx.me_player == nil or ctx.now < ST.next_illu_t then return end
	ST.next_illu_t = ctx.now + 0.25
	local pid = ctx.me_pid or -1
	local t_pos = Entity.GetAbsOrigin(target)
	local units = NPCs.InRadius(t_pos, 1200, ctx.me_team, Enum.TeamType.TEAM_FRIEND, false, true)
	for i = 1, #units do
		local u = units[i]
		if is_combat_summon(u, me, pid) then
			orders.attack(ctx.me_player, u, target, K.PRIO_COMBO, 0.12, 0.22, false, "x6_micro")
		end
	end
end

function M.draw_target(unit, target, hcfg, label, force, shared_clone)
	if not force and (not hcfg or not hcfg.draw_target) then return end
	if not unit or not target or not Entity.IsEntity(unit) or not Entity.IsEntity(target) then return end
	if not Entity.IsAlive(unit) or not Entity.IsAlive(target) or Entity.IsDormant(target) then return end
	-- Regular hero call sites pass the caster's name. Only Arc and PvE supply role labels.
	target_indicator.draw(unit, target, force and label or nil, hcfg == nil, shared_clone)
end

function M.reset()
	ST.targets = {}
	ST.banish_track = {}
	ST.item_cache = {}
	ST.orb_state = {}
	ST.linken_popped = {}
	ST.linken_cd = {}
	ST.cast_guard = {}
	ST.fail_guard = {}
	ST.pending_item = {}
	ST.morph_hcfg = nil
	ST.morph_unit = nil
	ST.next_illu_t = 0
	ST.combo_active_until = 0
	ST.next_diag_t = 0
	target_indicator.reset()
end

return M
