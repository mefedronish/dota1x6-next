local store = use("core.store")
local ok_json, JSON = pcall(require, "assets.JSON")
if not ok_json or type(JSON) ~= "table" then
	JSON = nil
end

local M = {}

local K = {
	ITEM_PREFIX = "it" .. "em_",
	CFG_FILE = "x6_next_dodger",
	CFG_KEY = "spell_cfg_v2",
	OPT_KEYS = { "en", "sidestep", "blink", "reflect", "invuln", "banish", "bkb", "dispel" },
}

M.HEROES = {
	{ id = "alchemist", unit = "npc_dota_hero_alchemist", name = "Alchemist", attr = "str" },
	{ id = "axe", unit = "npc_dota_hero_axe", name = "Axe", attr = "str" },
	{ id = "bristleback", unit = "npc_dota_hero_bristleback", name = "Bristleback", attr = "str" },
	{ id = "centaur", unit = "npc_dota_hero_centaur", name = "Centaur", attr = "str" },
	{ id = "huskar", unit = "npc_dota_hero_huskar", name = "Huskar", attr = "str" },
	{ id = "kunkka", unit = "npc_dota_hero_kunkka", name = "Kunkka", attr = "str" },
	{ id = "legion_commander", unit = "npc_dota_hero_legion_commander", name = "Legion Commander", attr = "str" },
	{ id = "life_stealer", unit = "npc_dota_hero_life_stealer", name = "Lifestealer", attr = "str" },
	{ id = "mars", unit = "npc_dota_hero_mars", name = "Mars", attr = "str" },
	{ id = "night_stalker", unit = "npc_dota_hero_night_stalker", name = "Night Stalker", attr = "str" },
	{ id = "ogre_magi", unit = "npc_dota_hero_ogre_magi", name = "Ogre Magi", attr = "str" },
	{ id = "primal_beast", unit = "npc_dota_hero_primal_beast", name = "Primal Beast", attr = "str" },
	{ id = "pudge", unit = "npc_dota_hero_pudge", name = "Pudge", attr = "str" },
	{ id = "sven", unit = "npc_dota_hero_sven", name = "Sven", attr = "str" },
	{ id = "skeleton_king", unit = "npc_dota_hero_skeleton_king", name = "Wraith King", attr = "str" },

	{ id = "antimage", unit = "npc_dota_hero_antimage", name = "Antimage", attr = "agi" },
	{ id = "bloodseeker", unit = "npc_dota_hero_bloodseeker", name = "Bloodseeker", attr = "agi" },
	{ id = "broodmother", unit = "npc_dota_hero_broodmother", name = "Broodmother", attr = "agi" },
	{ id = "drow_ranger", unit = "npc_dota_hero_drow_ranger", name = "Drow Ranger", attr = "agi" },
	{ id = "ember_spirit", unit = "npc_dota_hero_ember_spirit", name = "Ember Spirit", attr = "agi" },
	{ id = "hoodwink", unit = "npc_dota_hero_hoodwink", name = "Hoodwink", attr = "agi" },
	{ id = "juggernaut", unit = "npc_dota_hero_juggernaut", name = "Juggernaut", attr = "agi" },
	{ id = "monkey_king", unit = "npc_dota_hero_monkey_king", name = "Monkey King", attr = "agi" },
	{ id = "morphling", unit = "npc_dota_hero_morphling", name = "Morphling", attr = "agi" },
	{ id = "phantom_assassin", unit = "npc_dota_hero_phantom_assassin", name = "Phantom Assassin", attr = "agi" },
	{ id = "razor", unit = "npc_dota_hero_razor", name = "Razor", attr = "agi" },
	{ id = "nevermore", unit = "npc_dota_hero_nevermore", name = "Shadow Fiend", attr = "agi" },
	{ id = "slark", unit = "npc_dota_hero_slark", name = "Slark", attr = "agi" },
	{ id = "sniper", unit = "npc_dota_hero_sniper", name = "Sniper", attr = "agi" },
	{ id = "templar_assassin", unit = "npc_dota_hero_templar_assassin", name = "Templar Assassin", attr = "agi" },
	{ id = "terrorblade", unit = "npc_dota_hero_terrorblade", name = "Terrorblade", attr = "agi" },
	{ id = "troll_warlord", unit = "npc_dota_hero_troll_warlord", name = "Troll Warlord", attr = "agi" },

	{ id = "crystal_maiden", unit = "npc_dota_hero_crystal_maiden", name = "Crystal Maiden", attr = "int" },
	{ id = "invoker", unit = "npc_dota_hero_invoker", name = "Invoker", attr = "int" },
	{ id = "jakiro", unit = "npc_dota_hero_jakiro", name = "Jakiro", attr = "int" },
	{ id = "leshrac", unit = "npc_dota_hero_leshrac", name = "Leshrac", attr = "int" },
	{ id = "lina", unit = "npc_dota_hero_lina", name = "Lina", attr = "int" },
	{ id = "muerta", unit = "npc_dota_hero_muerta", name = "Muerta", attr = "int" },
	{ id = "puck", unit = "npc_dota_hero_puck", name = "Puck", attr = "int" },
	{ id = "queenofpain", unit = "npc_dota_hero_queenofpain", name = "Queen of Pain", attr = "int" },
	{ id = "skywrath_mage", unit = "npc_dota_hero_skywrath_mage", name = "Skywrath Mage", attr = "int" },
	{ id = "tinker", unit = "npc_dota_hero_tinker", name = "Tinker", attr = "int" },
	{ id = "witch_doctor", unit = "npc_dota_hero_witch_doctor", name = "Witch Doctor", attr = "int" },
	{ id = "zuus", unit = "npc_dota_hero_zuus", name = "Zeus", attr = "int" },

	{ id = "abaddon", unit = "npc_dota_hero_abaddon", name = "Abaddon", attr = "uni" },
	{ id = "arc_warden", unit = "npc_dota_hero_arc_warden", name = "Arc Warden", attr = "uni" },
	{ id = "bane", unit = "npc_dota_hero_bane", name = "Bane", attr = "uni" },
	{ id = "enigma", unit = "npc_dota_hero_enigma", name = "Enigma", attr = "uni" },
	{ id = "marci", unit = "npc_dota_hero_marci", name = "Marci", attr = "uni" },
	{ id = "furion", unit = "npc_dota_hero_furion", name = "Nature's Prophet", attr = "uni" },
	{ id = "nyx_assassin", unit = "npc_dota_hero_nyx_assassin", name = "Nyx Assassin", attr = "uni" },
	{ id = "pangolier", unit = "npc_dota_hero_pangolier", name = "Pangolier", attr = "uni" },
	{ id = "sand_king", unit = "npc_dota_hero_sand_king", name = "Sand King", attr = "uni" },
	{ id = "snapfire", unit = "npc_dota_hero_snapfire", name = "Snapfire", attr = "uni" },
	{ id = "void_spirit", unit = "npc_dota_hero_void_spirit", name = "Void Spirit", attr = "uni" },

	{ id = "items", unit = nil, name = "Items (1x6)", attr = "item" },
}

M.ALLOWED_UNITS = {}
M.HERO_BY_UNIT = {}
M.HERO_BY_ID = {}
for i = 1, #M.HEROES do
	local h = M.HEROES[i]
	M.HERO_BY_ID[h.id] = h
	if h.unit then
		M.ALLOWED_UNITS[h.unit] = true
		M.HERO_BY_UNIT[h.unit] = h
	end
end

local function sp(id, hero, name, icon, kind, match, opts)
	local o = opts or {}
	local is_debuff = (kind == "debuff")
	local is_delay = (kind == "delayed")
	local is_step = (kind == "aoe" or kind == "linear")
	local def = o.def or {
		en = o.en ~= false,
		sidestep = is_step and (o.sidestep ~= false) or false,
		blink = (not is_debuff and not is_delay) and (o.blink ~= false) or false,
		reflect = (o.reflect == true) and (o.def_reflect ~= false) or false,
		invuln = (not is_debuff) and (o.invuln ~= false) or false,
		banish = (not is_debuff) and (o.banish ~= false) or false,
		bkb = (not is_debuff) and (o.bkb ~= false) and (o.def_bkb ~= false) or false,
		dispel = (is_debuff or is_delay) and (o.dispel ~= false) or false,
	}
	return {
		id = id,
		hero = hero,
		name = name,
		icon = icon,
		cicon = o.cicon,
		kind = kind,
		match = match,
		proj_particles = o.proj_particles,
		phase_match = o.phase_match,
		windup_match = o.windup_match,
		delayed_match = o.delayed_match,
		phase_no_iframe = o.phase_no_iframe == true,
		use_die_t = o.use_die_t == true,
		extra_delay = o.extra_delay or 0,
		bkb = o.bkb ~= false,
		reflect = o.reflect == true,
		phys = o.phys == true,
		undodgeable = o.undodgeable == true,
		cc = o.cc ~= false,
		is_leg = o.is_leg == true,
		dispel = o.dispel ~= false,
		is_item = (hero == "items"),
		r = o.r,
		rng = o.rng,
		cone = o.cone,
		delay = o.delay,
		lead = o.lead,
		def = def,
	}
end

M.SPELLS = {
	sp("alchemist_unstable", "alchemist", "Unstable Concoction", "alchemist_unstable_concoction", "proj",
		{ "alchemist_unstable_concoction_throw", "alchemist_unstable_concoction_custom", "alchemist_unstable_concoction" },
		{ bkb = true, reflect = true, proj_particles = { "alchemist_unstable_concoction_projectile" } }),
	sp("alchemist_spray", "alchemist", "Acid Spray", "alchemist_acid_spray", "aoe",
		{ "modifier_alchemist_acid_spray_custom_thinker", "modifier_alchemist_acid_spray_thinker" },
		{ bkb = false, r = 625, delay = 0.25, en = false }),

	sp("axe_call", "axe", "Berserker's Call", "axe_berserkers_call", "phase",
		{ "axe_berserkers_call_custom", "axe_berserkers_call" },
		{ bkb = false, r = 340 }),
	sp("axe_call_leg", "axe", "Berserker's Call [L]", "axe_berserkers_call", "phase",
		{ "axe_berserkers_call_custom_legendary" },
		{ cicon = "panorama/images/custom_game/icons/mini/npc_dota_hero_axe/axe_dash_png.vtex_c", bkb = false, r = 420, is_leg = true }),
	sp("axe_hunger", "axe", "Battle Hunger", "axe_battle_hunger", "debuff",
		{ "modifier_axe_battle_hunger_custom_debuff", "modifier_axe_battle_hunger" },
		{ bkb = true, cc = false, en = false }),
	sp("axe_culling", "axe", "Culling Blade", "axe_culling_blade", "phase",
		{ "axe_culling_blade_custom", "axe_culling_blade" },
		{ bkb = false, reflect = true, rng = 320, cone = 0.7 }),
	sp("axe_culling_leg", "axe", "Siegebreaker [L]", "axe_culling_blade", "phase",
		{ "axe_culling_blade_custom_legendary" },
		{ bkb = false, reflect = true, rng = 650, cone = 0.65, is_leg = true }),

	sp("bristle_goo", "bristleback", "Viscous Nasal Goo", "bristleback_viscous_nasal_goo", "proj",
		{ "bristleback_viscous_nasal_goo_custom", "bristleback_viscous_nasal_goo" },
		{ bkb = true, reflect = true, cc = false, en = false, proj_particles = { "bristleback_viscous_nasal_goo" } }),
	sp("bristle_quill", "bristleback", "Quill Spray", "bristleback_quill_spray", "phase",
		{ "bristleback_quill_spray_custom", "bristleback_quill_spray" },
		{ bkb = false, phys = true, r = 700, cc = false, en = false }),
	sp("bristle_quill_leg", "bristleback", "Quill Volley [L]", "bristleback_quill_spray", "phase",
		{ "bristleback_quill_spray_custom_legendary" },
		{ bkb = false, phys = true, rng = 850, cone = 0.6, is_leg = true, en = false }),
	sp("bristle_hairball", "bristleback", "Hairball", "bristleback_hairball", "proj",
		{ "bristleback_hairball_custom", "bristleback_hairball" },
		{ bkb = true, cc = false, en = false, proj_particles = { "bristleback_hairball" } }),

	sp("centaur_stomp", "centaur", "Hoof Stomp", "centaur_hoof_stomp", "aoe",
		{ "modifier_centaur_hoof_stomp_custom_prepair" },
		{ windup_match = { "modifier_centaur_hoof_stomp_custom_prepair" }, phase_match = { "centaur_hoof_stomp" }, bkb = true, r = 360, delay = 0.50 }),
	sp("centaur_edge", "centaur", "Double Edge", "centaur_double_edge", "phase",
		{ "centaur_double_edge_custom", "centaur_double_edge" },
		{ bkb = true, cc = false, r = 280, en = false }),
	sp("centaur_stampede_leg", "centaur", "Thundering Horde [L]", "centaur_work_horse", "aoe",
		{ "modifier_centaur_stampede_custom_legendary_thinker" },
		{ bkb = true, r = 320, delay = 0.60, use_die_t = true, is_leg = true }),

	sp("huskar_inner", "huskar", "Inner Fire", "huskar_inner_fire", "phase",
		{ "custom_huskar_inner_fire", "huskar_inner_fire" },
		{ bkb = true, r = 520 }),
	sp("huskar_lifebreak", "huskar", "Life Break", "huskar_life_break", "phase",
		{ "custom_huskar_life_break", "huskar_life_break" },
		{ bkb = false, reflect = true, rng = 800, cone = 0.5 }),

	sp("kunkka_torrent", "kunkka", "Torrent", "kunkka_torrent", "aoe",
		{ "modifier_kunkka_torrent_custom_delay", "modifier_kunkka_torrent_thinker" },
		{ bkb = true, r = 260, delay = 1.60, use_die_t = true }),
	sp("kunkka_xmarks", "kunkka", "X Marks the Spot", "kunkka_x_marks_the_spot", "delayed",
		{ "modifier_kunkka_xmark_custom_target", "modifier_kunkka_x_marks_the_spot" },
		{ bkb = true, dispel = false, lead = 0.25 }),
	sp("kunkka_ghostship", "kunkka", "Ghostship", "kunkka_ghostship", "aoe",
		{ "modifier_kunkka_ghostship_custom_thinker", "modifier_kunkka_ghostship_thinker" },
		{ bkb = true, r = 425, delay = 2.70, use_die_t = true }),
	sp("kunkka_tidal", "kunkka", "Tidal Wave", "kunkka_tidal_wave", "linear",
		{ "kunkka_tidal_wave_custom", "kunkka_tidal_wave" },
		{ bkb = true, r = 220 }),
	sp("kunkka_cannon", "kunkka", "Cannon Volley [L]", "kunkka_ghostship", "phase",
		{ "kunkka_cannon_custom" },
		{ bkb = true, r = 650, is_leg = true }),

	sp("lc_odds", "legion_commander", "Overwhelming Odds", "legion_commander_overwhelming_odds", "phase",
		{ "custom_legion_commander_overwhelming_odds", "legion_commander_overwhelming_odds" },
		{ bkb = true, cc = false, r = 360, en = false }),
	sp("lc_odds_leg", "legion_commander", "Overwhelming Odds [L]", "legion_commander_overwhelming_odds", "aoe",
		{ "modifier_overwhelming_odds_custom_legendary" },
		{ bkb = true, r = 360, delay = 0.65, use_die_t = true, is_leg = true }),
	sp("lc_duel", "legion_commander", "Duel", "legion_commander_duel", "phase",
		{ "custom_legion_commander_duel", "legion_commander_duel" },
		{ bkb = false, reflect = true, rng = 420, cone = 0.8 }),
	sp("lc_duel_leg", "legion_commander", "Greater Duel [L]", "legion_commander_duel", "phase",
		{ "custom_legion_commander_duel_scepter" },
		{ bkb = true, reflect = true, rng = 550, cone = 0.7, is_leg = true }),

	sp("ls_wounds", "life_stealer", "Open Wounds", "life_stealer_open_wounds", "debuff",
		{ "modifier_life_stealer_open_wounds_custom", "modifier_life_stealer_open_wounds" },
		{ bkb = true, en = false }),
	sp("ls_wounds_leg", "life_stealer", "Gorestorm [L]", "life_stealer_open_wounds", "phase",
		{ "life_stealer_open_wounds_custom_legendary" },
		{ bkb = true, r = 450, is_leg = true }),
	sp("ls_centaur_stun", "life_stealer", "Hoof Stomp [L]", "centaur_khan_war_stomp", "phase",
		{ "life_stealer_centaur_stun" },
		{ bkb = true, r = 340, is_leg = true }),
	sp("ls_ursa_clap", "life_stealer", "Clap [L]", "polar_furbolg_ursa_warrior_thunder_clap", "phase",
		{ "life_stealer_ursa_clap" },
		{ bkb = false, r = 380, is_leg = true }),
	sp("ls_dragon_fire", "life_stealer", "Fireball [L]", "black_dragon_fireball", "aoe",
		{ "modifier_life_stealer_dragon_fireball_thinker" },
		{ bkb = true, r = 350, delay = 0.65, is_leg = true }),

	sp("mars_spear", "mars", "Spear of Mars", "mars_spear", "linear",
		{ "mars_spear_custom", "mars_spear" },
		{ bkb = true, r = 125 }),
	sp("mars_rebuke", "mars", "God's Rebuke", "mars_gods_rebuke", "phase",
		{ "mars_gods_rebuke_custom", "mars_gods_rebuke" },
		{ bkb = true, phys = true, rng = 540, cone = 1.4 }),
	sp("mars_arena", "mars", "Arena of Blood", "mars_arena_of_blood", "phase",
		{ "mars_arena_of_blood_custom", "mars_arena_of_blood" },
		{ bkb = true, rng = 720, cone = 0.8 }),
	sp("mars_revenge", "mars", "Revenge [L]", "mars_spear", "phase",
		{ "mars_revenge_custom" },
		{ bkb = false, r = 420, is_leg = true }),
	sp("mars_wall", "mars", "Barricade [L]", "mars_bulwark", "phase",
		{ "mars_wall_custom" },
		{ bkb = true, rng = 750, cone = 0.7, is_leg = true }),

	sp("ns_void", "night_stalker", "Void", "night_stalker_void", "phase",
		{ "night_stalker_void_custom", "night_stalker_void" },
		{ bkb = true, reflect = true, rng = 650, cone = 0.55 }),
	sp("ns_void_leg", "night_stalker", "Void Convergence [L]", "night_stalker_void", "aoe",
		{ "modifier_night_stalker_void_custom_legendary_thinker" },
		{ bkb = true, r = 360, delay = 0.65, use_die_t = true, is_leg = true }),
	sp("ns_fear", "night_stalker", "Crippling Fear", "night_stalker_crippling_fear", "debuff",
		{ "modifier_night_stalker_crippling_fear_custom", "modifier_night_stalker_crippling_fear" },
		{ bkb = true }),
	sp("ns_dark_leg", "night_stalker", "Shadow Assault [L]", "night_stalker_darkness", "phase",
		{ "night_stalker_darkness_custom_legendary" },
		{ bkb = false, rng = 700, cone = 0.65, is_leg = true }),

	sp("ogre_blast", "ogre_magi", "Fireblast", "ogre_magi_fireblast", "phase",
		{ "ogre_magi_fireblast_custom", "ogre_magi_fireblast" },
		{ bkb = true, reflect = true, rng = 580, cone = 0.55 }),
	sp("ogre_unrefined", "ogre_magi", "Unrefined Fireblast", "ogre_magi_unrefined_fireblast", "phase",
		{ "ogre_magi_unrefined_fireblast_custom", "ogre_magi_unrefined_fireblast" },
		{ bkb = true, reflect = true, rng = 580, cone = 0.55 }),
	sp("ogre_ignite", "ogre_magi", "Ignite", "ogre_magi_ignite", "proj",
		{ "ogre_magi_ignite_custom", "ogre_magi_ignite" },
		{ bkb = true, reflect = true, cc = false, en = false, proj_particles = { "ogre_magi_ignite" } }),

	sp("pb_onslaught", "primal_beast", "Onslaught", "primal_beast_onslaught", "aoe",
		{ "modifier_primal_beast_onslaught_custom_thinker" },
		{ bkb = true, r = 240, delay = 0.55 }),
	sp("pb_pulverize", "primal_beast", "Pulverize", "primal_beast_pulverize", "phase",
		{ "primal_beast_pulverize_custom", "primal_beast_pulverize" },
		{ bkb = false, reflect = true, rng = 360, cone = 0.8 }),
	sp("pb_rock", "primal_beast", "Rock Throw", "primal_beast_rock_throw", "aoe",
		{ "modifier_primal_beast_rock_throw_custom" },
		{ bkb = true, r = 240, delay = 0.75 }),

	sp("pudge_hook", "pudge", "Meat Hook", "pudge_meat_hook", "linear",
		{ "custom_pudge_meat_hook", "pudge_meat_hook", "meat_hook" },
		{ bkb = false, r = 105 }),
	sp("pudge_rot_leg", "pudge", "Putrid Burst [L]", "pudge_rot", "phase",
		{ "custom_pudge_rot_legendary" },
		{ cicon = "panorama/images/custom_game/icons/mini/npc_dota_hero_pudge/rot_legendary_png.vtex_c", bkb = true, r = 450, is_leg = true, en = false }),
	sp("pudge_dismember", "pudge", "Dismember", "pudge_dismember", "phase",
		{ "custom_pudge_dismember", "pudge_dismember" },
		{ bkb = false, reflect = true, rng = 300, cone = 0.9 }),
	sp("pudge_dismember_leg", "pudge", "Miasma [L]", "pudge_dismember", "aoe",
		{ "modifier_custom_pudge_dismember_legendary_thinker" },
		{ cicon = "panorama/images/spellicons/pudge_dismember_legendary_png.vtex_c", bkb = true, r = 340, delay = 0.65, use_die_t = true, is_leg = true }),

	sp("sven_bolt", "sven", "Storm Hammer", "sven_storm_bolt", "proj",
		{ "sven_storm_bolt_custom", "sven_storm_bolt" },
		{ bkb = true, reflect = true, proj_particles = { "sven_spell_storm_bolt" } }),
	sp("sven_bolt_leg", "sven", "Storm Hammer [L]", "sven_storm_bolt", "aoe",
		{ "modifier_sven_storm_bolt_custom_legendary" },
		{ bkb = true, r = 270, delay = 0.50, use_die_t = true, is_leg = true }),
	sp("sven_cleave_leg", "sven", "Great Cleave [L]", "sven_great_cleave", "phase",
		{ "sven_great_cleave_custom_legendary" },
		{ bkb = false, phys = true, rng = 700, cone = 0.6, is_leg = true }),
	sp("sven_god_leg", "sven", "Slam [L]", "sven_gods_strength", "phase",
		{ "sven_gods_strength_custom_legendary" },
		{ cicon = "panorama/images/custom_game/icons/mini/npc_dota_hero_sven/slam_png.vtex_c", bkb = false, rng = 750, cone = 0.7, is_leg = true }),

	sp("wk_blast", "skeleton_king", "Wraithfire Blast", "skeleton_king_hellfire_blast", "proj",
		{ "skeleton_king_hellfire_blast_custom", "skeleton_king_hellfire_blast" },
		{ bkb = true, reflect = true, proj_particles = { "skeletonking_hellfireblast" } }),
	sp("wk_blast_leg", "skeleton_king", "Curse of the Wraith [L]", "skeleton_king_hellfire_blast", "phase",
		{ "skeleton_king_hellfire_blast_custom_legendary" },
		{ bkb = true, reflect = true, rng = 650, cone = 0.65, is_leg = true }),
	sp("wk_death_grip", "skeleton_king", "Death Grip [L]", "skeleton_king_reincarnation", "phase",
		{ "skeleton_king_reincarnation_custom_legendary" },
		{ bkb = true, r = 550, is_leg = true }),

	sp("am_void", "antimage", "Mana Void", "antimage_mana_void", "phase",
		{ "antimage_mana_void_custom", "antimage_mana_void" },
		{ bkb = true, reflect = true, rng = 720, cone = 0.5 }),
	sp("am_seal", "antimage", "Spell Seal [L]", "antimage_counterspell", "phase",
		{ "antimage_spell_seal_custom" },
		{ bkb = false, reflect = true, rng = 720, cone = 0.5, is_leg = true }),
	sp("am_overload", "antimage", "Blink Fragment", "antimage_mana_overload", "phase",
		{ "antimage_mana_overload_custom", "antimage_mana_overload" },
		{ bkb = true, rng = 800, cone = 0.55, en = false }),

	sp("bs_rite", "bloodseeker", "Blood Rite", "bloodseeker_blood_bath", "aoe",
		{ "modifier_bloodseeker_blood_bath_custom_thinker", "modifier_bloodseeker_blood_bath_thinker" },
		{ bkb = true, r = 600, delay = 2.60, use_die_t = true }),
	sp("bs_mist", "bloodseeker", "Blood Mist", "bloodseeker_blood_mist", "phase",
		{ "bloodseeker_blood_mist_custom" },
		{ bkb = true, r = 450, cc = false, en = false }),
	sp("bs_rupture", "bloodseeker", "Rupture", "bloodseeker_rupture", "phase",
		{ "bloodseeker_rupture_custom", "bloodseeker_rupture" },
		{ bkb = false, reflect = true, rng = 950, cone = 0.5 }),
	sp("bs_rupture_leg", "bloodseeker", "Blood Link [L]", "bloodseeker_rupture", "phase",
		{ "bloodseeker_rupture_custom_legendary" },
		{ bkb = true, rng = 600, cone = 0.6, is_leg = true }),

	sp("brood_spawn", "broodmother", "Spawn Spiderlings", "broodmother_spawn_spiderlings", "proj",
		{ "broodmother_spawn_spiderlings_custom", "broodmother_spawn_spiderlings" },
		{ bkb = true, reflect = true, cc = false, en = false, proj_particles = { "broodmother_web_cast" } }),
	sp("brood_snare_leg", "broodmother", "Spinner's Snare [L]", "broodmother_sticky_snare", "aoe",
		{ "modifier_broodmother_spin_web_custom_legendary_thinker" },
		{ bkb = true, r = 350, delay = 0.55, is_leg = true }),
	sp("brood_shard", "broodmother", "Silken Lasso [L]", "broodmother_spin_web", "phase",
		{ "broodmother_shard_ability_custom" },
		{ bkb = false, reflect = true, rng = 650, cone = 0.6, is_leg = true }),

	sp("drow_gust", "drow_ranger", "Gust", "drow_ranger_wave_of_silence", "linear",
		{ "drow_ranger_wave_of_silence_custom", "drow_ranger_wave_of_silence", "drow_silence_wave" },
		{ bkb = true, r = 220 }),
	sp("drow_gust_debuff", "drow_ranger", "Gust Silence", "drow_ranger_wave_of_silence", "debuff",
		{ "modifier_drow_ranger_wave_of_silence", "modifier_drow_ranger_wave_of_silence_custom_silence" },
		{ bkb = true }),
	sp("drow_multishot", "drow_ranger", "Multishot", "drow_ranger_multishot", "linear",
		{ "drow_ranger_multishot_custom", "drow_ranger_multishot", "multi_proj_scepter", "multi_scepter_proc_red_low" },
		{ bkb = false, phys = true, r = 200, en = false }),

	sp("ember_chains", "ember_spirit", "Searing Chains", "ember_spirit_searing_chains", "phase",
		{ "ember_spirit_searing_chains_custom", "ember_spirit_searing_chains" },
		{ bkb = true, r = 420 }),
	sp("ember_burst_leg", "ember_spirit", "Flame Barrage [L]", "ember_spirit_fire_remnant", "aoe",
		{ "modifier_ember_spirit_activate_fire_remnant_custom_thinker" },
		{ cicon = "panorama/images/custom_game/icons/skills/fireremnant_png.vtex_c", bkb = true, r = 450, delay = 0.50, is_leg = true }),

	sp("hood_acorn", "hoodwink", "Acorn Shot", "hoodwink_acorn_shot", "proj",
		{ "hoodwink_acorn_shot_custom", "hoodwink_acorn_shot" },
		{ bkb = true, reflect = true, phys = true, proj_particles = { "hoodwink_acorn_shot_tracking" } }),
	sp("hood_bush", "hoodwink", "Bushwhack", "hoodwink_bushwhack", "aoe",
		{ "modifier_hoodwink_bushwhack_custom_thinker", "modifier_hoodwink_bushwhack_thinker" },
		{ bkb = true, r = 275, delay = 0.35, use_die_t = true }),
	sp("hood_sharp", "hoodwink", "Sharpshooter", "hoodwink_sharpshooter", "linear",
		{ "hoodwink_sharpshooter_custom", "hoodwink_sharpshooter_release_custom", "hoodwink_sharpshooter" },
		{ bkb = true, r = 130 }),
	sp("hood_boom", "hoodwink", "Hunter's Boomerang", "hoodwink_hunters_boomerang", "proj",
		{ "hoodwink_hunters_boomerang_custom", "hoodwink_hunters_boomerang" },
		{ bkb = true, reflect = true, proj_particles = { "hoodwink_boomerang_custom", "hoodwink_boomerang_custom_2", "hoodwink_boomerang" } }),

	sp("jugg_omni", "juggernaut", "Omnislash", "juggernaut_omni_slash", "phase",
		{ "custom_juggernaut_omnislash", "juggernaut_omnislash" },
		{ bkb = false, reflect = true, phys = true, rng = 550, cone = 0.65 }),
	sp("jugg_swift", "juggernaut", "Swiftslash [L]", "juggernaut_omni_slash", "phase",
		{ "custom_juggernaut_swift_slash" },
		{ bkb = true, phys = true, rng = 650, cone = 0.6, is_leg = true }),
	sp("jugg_whirl", "juggernaut", "Whirling Blade [L]", "juggernaut_blade_fury", "aoe",
		{ "modifier_custom_juggernaut_blade_fury_legendary_thinker" },
		{ bkb = true, r = 350, delay = 0.55, use_die_t = true, is_leg = true }),

	sp("mk_boundless", "monkey_king", "Boundless Strike", "monkey_king_boundless_strike", "phase",
		{ "monkey_king_boundless_strike_custom", "monkey_king_boundless_strike" },
		{ bkb = true, phys = true, rng = 1150, cone = 0.35 }),
	sp("mk_spring", "monkey_king", "Primal Spring", "monkey_king_primal_spring", "aoe",
		{ "modifier_monkey_king_primal_spring_custom_delay" },
		{ bkb = true, r = 375, delay = 0.55, use_die_t = true }),
	sp("mk_wukong", "monkey_king", "Wukong's Command", "monkey_king_wukongs_command", "phase",
		{ "monkey_king_wukongs_command_custom", "monkey_king_wukongs_command" },
		{ bkb = true, rng = 750, cone = 0.8 }),

	sp("morph_strike", "morphling", "Adaptive Strike", "morphling_adaptive_strike_agi", "proj",
		{ "morphling_adaptive_strike_custom", "morphling_adaptive_strike_agi", "morphling_adaptive_strike_str" },
		{ bkb = true, reflect = true, proj_particles = { "morphling_adaptive_strike_agi_proj", "morphling_adaptive_strike_str_proj" } }),
	sp("morph_aoe_leg", "morphling", "Adaptive Strike [L]", "morphling_adaptive_strike_agi", "aoe",
		{ "modifier_morphling_adaptive_strike_custom_legendary_aoe" },
		{ bkb = true, r = 340, delay = 0.55, is_leg = true }),
	sp("morph_wave", "morphling", "Waveform", "morphling_waveform", "linear",
		{ "morphling_waveform_custom", "morphling_waveform" },
		{ bkb = true, r = 200 }),

	sp("pa_dagger", "phantom_assassin", "Stifling Dagger", "phantom_assassin_stifling_dagger", "proj",
		{ "custom_phantom_assassin_stifling_dagger", "phantom_assassin_stifling_dagger" },
		{ bkb = true, reflect = true, phys = true, cc = false, en = false, proj_particles = { "phantom_assassin_stifling_dagger", "pa_persona_stifling_dagger" } }),
	sp("pa_dagger_leg", "phantom_assassin", "Final Verdict [L]", "phantom_assassin_fan_of_knives", "phase",
		{ "custom_phantom_assassin_stifling_dagger_legendary" },
		{ bkb = true, phys = true, rng = 700, cone = 0.7, is_leg = true }),
	sp("pa_strike", "phantom_assassin", "Phantom Strike", "phantom_assassin_phantom_strike", "phase",
		{ "custom_phantom_assassin_phantom_strike", "phantom_assassin_phantom_strike" },
		{ bkb = false, reflect = true, rng = 1000, cone = 0.45, en = false }),
	sp("pa_fan", "phantom_assassin", "Fan of Knives", "phantom_assassin_fan_of_knives", "phase",
		{ "custom_phantom_assassin_fan_of_knives" },
		{ bkb = false, r = 550, en = false }),

	sp("razor_plasma", "razor", "Plasma Field", "razor_plasma_field", "aoe",
		{ "modifier_razor_plasma_field_custom" },
		{ bkb = true, r = 700, delay = 0.75, en = false }),
	sp("razor_link", "razor", "Static Link", "razor_static_link", "phase",
		{ "razor_static_link_custom", "razor_static_link" },
		{ bkb = false, reflect = true, rng = 650, cone = 0.5 }),
	sp("razor_link_leg", "razor", "Discharge [L]", "razor_static_link", "phase",
		{ "razor_static_link_custom_legendary" },
		{ bkb = true, reflect = true, rng = 700, cone = 0.55, is_leg = true }),
	sp("razor_eye", "razor", "Eye of the Storm", "razor_eye_of_the_storm", "phase",
		{ "razor_eye_of_the_storm_custom", "razor_eye_of_the_storm" },
		{ bkb = false, r = 550, cc = false, en = false }),
	sp("razor_hurricane_leg", "razor", "Hurricane [L]", "razor_eye_of_the_storm", "phase",
		{ "razor_eye_of_the_storm_custom_legendary" },
		{ bkb = true, r = 650, is_leg = true }),

	sp("sf_raze", "nevermore", "Shadowraze", "nevermore_shadowraze1", "phase",
		{ "custom_nevermore_shadowraze_close", "custom_nevermore_shadowraze_medium", "custom_nevermore_shadowraze_far", "nevermore_shadowraze1", "nevermore_shadowraze2", "nevermore_shadowraze3" },
		{ bkb = true, rng = 950, cone = 0.6 }),
	sp("sf_requiem", "nevermore", "Requiem of Souls", "nevermore_requiem", "phase",
		{ "custom_nevermore_requiem", "nevermore_requiem" },
		{ bkb = true, r = 720 }),

	sp("slark_pact", "slark", "Dark Pact", "slark_dark_pact", "phase",
		{ "slark_dark_pact_custom", "slark_dark_pact" },
		{ bkb = true, cc = false, r = 340, en = false }),
	sp("slark_pounce_leg", "slark", "Fish Bait [L]", "slark_fish_bait", "phase",
		{ "slark_pounce_custom_legendary" },
		{ bkb = true, rng = 650, cone = 0.6, is_leg = true }),

	sp("sniper_shrapnel", "sniper", "Shrapnel", "sniper_shrapnel", "aoe",
		{ "modifier_sniper_shrapnel_custom_thinker", "modifier_sniper_shrapnel_thinker" },
		{ bkb = true, r = 450, delay = 1.20, en = false }),
	sp("sniper_assassinate", "sniper", "Assassinate", "sniper_assassinate", "proj",
		{ "sniper_assassinate_custom", "sniper_assassinate" },
		{ bkb = true, reflect = true, phys = true, proj_particles = { "sniper_assassinate", "sniper_legendary_assassinate" } }),
	sp("sniper_assassinate_leg", "sniper", "Steady Shot [L]", "sniper_assassinate", "linear",
		{ "sniper_assassinate_custom_legendary", "sniper_legendary_assassinate" },
		{ bkb = true, r = 130, is_leg = true }),
	sp("sniper_grenade", "sniper", "Concussive Grenade", "sniper_concussive_grenade", "linear",
		{ "sniper_concussive_grenade" },
		{ bkb = true, r = 200 }),

	sp("ta_trap", "templar_assassin", "Psionic Trap", "templar_assassin_psionic_trap", "phase",
		{ "templar_assassin_psionic_trap_custom" },
		{ bkb = true, rng = 950, cone = 0.55, en = false }),

	sp("tb_reflection", "terrorblade", "Reflection", "terrorblade_reflection", "phase",
		{ "custom_terrorblade_reflection", "terrorblade_reflection" },
		{ bkb = true, rng = 750, cone = 0.7, en = false }),
	sp("tb_terror_wave", "terrorblade", "Terror Wave", "terrorblade_terror_wave", "phase",
		{ "custom_terrorblade_terror_wave" },
		{ bkb = true, r = 1000 }),
	sp("tb_sunder", "terrorblade", "Sunder", "terrorblade_sunder", "phase",
		{ "custom_terrorblade_sunder", "terrorblade_sunder" },
		{ bkb = true, reflect = true, rng = 620, cone = 0.55 }),

	sp("troll_axes_r", "troll_warlord", "Whirling Axes (Ranged)", "troll_warlord_whirling_axes_ranged", "linear",
		{ "troll_warlord_whirling_axes_ranged_custom", "troll_warlord_whirling_axes_ranged", "troll_ranged", "troll_warlord_whirling_axe_ranged" },
		{ bkb = true, r = 160, en = false }),
	sp("troll_axes_m", "troll_warlord", "Whirling Axes (Melee)", "troll_warlord_whirling_axes_melee", "phase",
		{ "troll_warlord_whirling_axes_melee_custom", "troll_warlord_whirling_axes_melee" },
		{ bkb = true, r = 450, cc = false, en = false }),
	sp("troll_rampage_leg", "troll_warlord", "Rampage [L]", "troll_warlord_rampage", "phase",
		{ "troll_warlord_rampage_custom" },
		{ bkb = true, r = 450, is_leg = true }),

	sp("cm_nova", "crystal_maiden", "Crystal Nova", "crystal_maiden_crystal_nova", "phase",
		{ "crystal_maiden_crystal_nova_custom", "crystal_maiden_crystal_nova" },
		{ bkb = true, rng = 950, cone = 0.7, en = false }),
	sp("cm_frostbite", "crystal_maiden", "Frostbite", "crystal_maiden_frostbite", "phase",
		{ "crystal_maiden_frostbite_custom", "crystal_maiden_frostbite" },
		{ bkb = true, reflect = true, rng = 700, cone = 0.55 }),
	sp("cm_freezing", "crystal_maiden", "Freezing Field", "crystal_maiden_freezing_field", "phase",
		{ "crystal_maiden_freezing_field_custom", "crystal_maiden_freezing_field" },
		{ bkb = true, r = 810, en = false }),
	sp("cm_nova_leg", "crystal_maiden", "Ice Rink [L]", "crystal_maiden_crystal_nova", "aoe",
		{ "modifier_crystal_maiden_crystal_nova_legendary" },
		{ bkb = true, r = 425, delay = 0.65, use_die_t = true, is_leg = true }),
	sp("cm_freezing_leg", "crystal_maiden", "Flurry [L]", "crystal_maiden_freezing_field", "aoe",
		{ "modifier_crystal_maiden_freezing_field_custom_legendary", "modifier_crystal_maiden_freezing_field_custom_legendary_mini" },
		{ bkb = true, r = 360, delay = 0.50, is_leg = true }),

	sp("invoker_coldsnap", "invoker", "Cold Snap", "invoker_cold_snap", "debuff",
		{ "modifier_invoker_cold_snap", "modifier_invoker_cold_snap_custom" },
		{ bkb = true }),
	sp("invoker_tornado", "invoker", "Tornado", "invoker_tornado", "linear",
		{ "invoker_tornado_custom", "invoker_tornado" },
		{ bkb = true, r = 200 }),
	sp("invoker_emp", "invoker", "E.M.P.", "invoker_emp", "aoe",
		{ "modifier_invoker_emp_custom", "modifier_invoker_emp" },
		{ bkb = true, r = 675, delay = 2.00, use_die_t = true }),
	sp("invoker_meteor", "invoker", "Chaos Meteor", "invoker_chaos_meteor", "aoe",
		{ "modifier_invoker_chaos_meteor_custom_thinker", "modifier_invoker_chaos_meteor_land" },
		{ bkb = true, r = 275, delay = 1.30, use_die_t = true }),
	sp("invoker_sunstrike", "invoker", "Sun Strike", "invoker_sun_strike", "aoe",
		{ "modifier_invoker_sun_strike_custom", "modifier_invoker_sun_strike_thinker" },
		{ bkb = false, r = 190, delay = 1.70, use_die_t = true }),
	sp("invoker_cataclysm", "invoker", "Cataclysm [L]", "invoker_sun_strike", "aoe",
		{ "modifier_invoker_chaos_meteor_custom_cataclysm" },
		{ bkb = false, r = 190, delay = 1.70, use_die_t = true, is_leg = true }),
	sp("invoker_blast", "invoker", "Deafening Blast", "invoker_deafening_blast", "linear",
		{ "invoker_deafening_blast_custom", "invoker_deafening_blast" },
		{ bkb = true, r = 225 }),

	sp("jakiro_breath", "jakiro", "Dual Breath", "jakiro_dual_breath", "linear",
		{ "jakiro_dual_breath_custom", "jakiro_dual_breath" },
		{ cicon = "panorama/images/spellicons/jakiro_dual_breath_ice_immortal_png.vtex_c", bkb = true, r = 200, en = false }),
	sp("jakiro_icepath", "jakiro", "Ice Path", "jakiro_ice_path", "phase",
		{ "jakiro_ice_path_custom", "jakiro_ice_path" },
		{ bkb = true, rng = 1250, cone = 0.45, extra_delay = 0.50 }),
	sp("jakiro_macropyre", "jakiro", "Macropyre", "jakiro_macropyre", "phase",
		{ "jakiro_macropyre_custom", "jakiro_macropyre" },
		{ bkb = true, rng = 1400, cone = 0.45, en = false }),

	sp("leshrac_earth", "leshrac", "Split Earth", "leshrac_split_earth", "aoe",
		{ "modifier_leshrac_split_earth_custom", "modifier_leshrac_split_earth_thinker" },
		{ phase_match = { "leshrac_split_earth_custom" }, extra_delay = 0.10, rng = 950, cone = 0.65, bkb = true, r = 250, delay = 0.10, use_die_t = true }),
	sp("leshrac_edict", "leshrac", "Diabolic Edict", "leshrac_diabolic_edict", "phase",
		{ "leshrac_diabolic_edict_custom", "leshrac_diabolic_edict" },
		{ bkb = true, r = 500, cc = false, en = false }),
	sp("leshrac_storm", "leshrac", "Lightning Storm", "leshrac_lightning_storm", "proj",
		{ "leshrac_lightning_storm_custom", "leshrac_lightning_storm" },
		{ bkb = true, reflect = true, cc = false, en = false }),
	sp("leshrac_storm_leg", "leshrac", "Arcane Surge [L]", "leshrac_pulse_nova", "aoe",
		{ "modifier_leshrac_lightning_storm_custom_legendary" },
		{ bkb = true, r = 340, delay = 0.55, is_leg = true }),

	sp("lina_slave", "lina", "Dragon Slave", "lina_dragon_slave", "linear",
		{ "lina_dragon_slave_custom", "lina_dragon_slave", "lina_spell_dragon_slave" },
		{ bkb = true, r = 240 }),
	sp("lina_lsa", "lina", "Light Strike Array", "lina_light_strike_array", "aoe",
		{ "modifier_lina_light_strike_array_custom", "modifier_lina_light_strike_array" },
		{ bkb = true, r = 270, delay = 0.50, use_die_t = true }),
	sp("lina_laguna", "lina", "Laguna Blade", "lina_laguna_blade", "phase",
		{ "lina_laguna_blade_custom", "lina_laguna_blade" },
		{ delayed_match = { "modifier_lina_laguna_blade_custom", "modifier_lina_laguna_blade" }, phase_no_iframe = true, dispel = false, lead = 0.25, bkb = true, reflect = true, rng = 900, cone = 0.45 }),
	sp("lina_mirage", "lina", "Blazing Mirage", "lina_flame_cloak", "phase",
		{ "lina_scepter_custom" },
		{ bkb = true, r = 550, is_leg = true }),

	sp("muerta_shot", "muerta", "Dead Shot", "muerta_dead_shot", "proj",
		{ "muerta_dead_shot_custom", "muerta_dead_shot_custom_proc", "muerta_dead_shot" },
		{ bkb = true, reflect = true, proj_particles = { "muerta_deadshot_tracking_proj" } }),
	sp("muerta_calling", "muerta", "The Calling", "muerta_the_calling", "aoe",
		{ "modifier_muerta_the_calling_custom" },
		{ bkb = true, r = 520, delay = 0.55 }),
	sp("muerta_ursa", "muerta", "Earthshock [L]", "polar_furbolg_ursa_warrior_thunder_clap", "phase",
		{ "npc_muerta_ursa_clap" },
		{ bkb = true, r = 380, is_leg = true }),
	sp("muerta_centaur", "muerta", "Hoof Stomp [L]", "centaur_hoof_stomp", "phase",
		{ "npc_muerta_centaur_stun" },
		{ bkb = true, r = 340, is_leg = true }),
	sp("muerta_satyr", "muerta", "Shockwave [L]", "satyr_hellcaller_shockwave", "phase",
		{ "npc_muerta_satyr_silence" },
		{ bkb = true, rng = 650, cone = 0.6, is_leg = true }),
	sp("muerta_ogre", "muerta", "Slam [L]", "ogre_bruiser_ogre_smash", "phase",
		{ "npc_muerta_ogre_hit" },
		{ bkb = true, rng = 450, cone = 0.7, is_leg = true }),

	sp("puck_orb", "puck", "Illusory Orb", "puck_illusory_orb", "linear",
		{ "custom_puck_illusory_orb", "puck_illusory_orb" },
		{ bkb = true, r = 225 }),
	sp("puck_barrier", "puck", "Illusory Barrier [L]", "puck_illusory_orb", "phase",
		{ "custom_puck_illusory_barrier" },
		{ bkb = true, r = 450, is_leg = true }),
	sp("puck_rift", "puck", "Waning Rift", "puck_waning_rift", "phase",
		{ "custom_puck_waning_rift", "puck_waning_rift" },
		{ bkb = true, r = 450 }),
	sp("puck_coil", "puck", "Dream Coil", "puck_dream_coil", "phase",
		{ "custom_puck_dream_coil", "puck_dream_coil" },
		{ bkb = true, rng = 850, cone = 0.7 }),

	sp("qop_dagger", "queenofpain", "Shadow Strike", "queenofpain_shadow_strike", "proj",
		{ "custom_queenofpain_shadow_strike", "queenofpain_shadow_strike" },
		{ bkb = true, reflect = true, cc = false, en = false, proj_particles = { "queen_shadow_strike" } }),
	sp("qop_scream", "queenofpain", "Scream Of Pain", "queenofpain_scream_of_pain", "phase",
		{ "custom_queenofpain_scream_of_pain", "queenofpain_scream_of_pain" },
		{ bkb = true, r = 560, cc = false }),
	sp("qop_sonic", "queenofpain", "Sonic Wave", "queenofpain_sonic_wave", "linear",
		{ "custom_queenofpain_sonic_wave", "queenofpain_sonic_wave", "queen_sonic_wave" },
		{ bkb = true, r = 300 }),
	sp("qop_embrace", "queenofpain", "Torment's Embrace", "queenofpain_sonic_wave", "phase",
		{ "custom_queenofpain_scepter" },
		{ bkb = true, r = 450, cc = false, is_leg = true, en = false }),
	sp("qop_blink_root", "queenofpain", "Blink Root (Shard)", "queenofpain_blink", "debuff",
		{ "modifier_custom_blink_shard_root" },
		{ bkb = true }),

	sp("sky_bolt", "skywrath_mage", "Arcane Bolt", "skywrath_mage_arcane_bolt", "proj",
		{ "skywrath_mage_arcane_bolt_custom", "skywrath_mage_arcane_bolt" },
		{ bkb = true, reflect = true, cc = false, en = false, proj_particles = { "skywrath_mage_arcane_bolt" } }),
	sp("sky_shot", "skywrath_mage", "Concussive Shot", "skywrath_mage_concussive_shot", "proj",
		{ "skywrath_mage_concussive_shot_custom", "skywrath_mage_concussive_shot" },
		{ bkb = true, cc = false, en = false, proj_particles = { "skywrath_mage_concussive_shot" } }),
	sp("sky_seal", "skywrath_mage", "Ancient Seal", "skywrath_mage_ancient_seal", "debuff",
		{ "modifier_skywrath_mage_ancient_seal_custom_silence", "modifier_skywrath_mage_ancient_seal" },
		{ bkb = true }),
	sp("sky_seal_leg", "skywrath_mage", "Ancient Seal [L]", "skywrath_mage_ancient_seal", "aoe",
		{ "modifier_skywrath_mage_ancient_seal_custom_legendary" },
		{ bkb = true, r = 400, delay = 0.50, is_leg = true }),
	sp("sky_flare", "skywrath_mage", "Mystic Flare", "skywrath_mage_mystic_flare", "aoe",
		{ "modifier_skywrath_mage_mystic_flare_custom_thinker" },
		{ bkb = true, r = 240, delay = 0.30 }),

	sp("tinker_laser", "tinker", "Laser", "tinker_laser", "phase",
		{ "tinker_laser_custom", "tinker_laser" },
		{ bkb = true, reflect = true, rng = 850, cone = 0.5 }),
	sp("tinker_march", "tinker", "March of the Machines", "tinker_march_of_the_machines", "phase",
		{ "tinker_march_of_the_machines_custom", "tinker_march_of_the_machines" },
		{ bkb = true, rng = 900, cone = 0.65, en = false }),
	sp("tinker_missile", "tinker", "Heat-Seeking Missile", "tinker_heat_seeking_missile", "proj",
		{ "tinker_heat_seeking_missile_custom", "tinker_heat_seeking_missile" },
		{ bkb = true, cc = false, proj_particles = { "tinker_missile" } }),
	sp("tinker_grenade", "tinker", "Warp Flare", "tinker_warp_grenade", "proj",
		{ "tinker_warp_grenade_custom", "tinker_warp_grenade" },
		{ bkb = true, reflect = true, proj_particles = { "tinker_shard_warp_flare" } }),
	sp("tinker_warp_sil", "tinker", "Warp Flare (Silence)", "tinker_warp_grenade", "debuff",
		{ "modifier_tinker_warp_grenade_custom_silence" },
		{ bkb = true }),

	sp("wd_cask", "witch_doctor", "Paralyzing Cask", "witch_doctor_paralyzing_cask", "proj",
		{ "witch_doctor_paralyzing_cask_custom", "witch_doctor_paralyzing_cask" },
		{ bkb = true, reflect = true, proj_particles = { "witchdoctor_cask" } }),
	sp("wd_maledict", "witch_doctor", "Maledict", "witch_doctor_maledict", "phase",
		{ "witch_doctor_maledict_custom", "witch_doctor_maledict" },
		{ bkb = true, rng = 650, cone = 0.6 }),
	sp("wd_maledict_deb", "witch_doctor", "Maledict Debuff", "witch_doctor_maledict", "debuff",
		{ "modifier_witch_doctor_maledict_custom", "modifier_witch_doctor_maledict" },
		{ bkb = true }),
	sp("wd_ward", "witch_doctor", "Death Ward", "witch_doctor_death_ward", "phase",
		{ "witch_doctor_death_ward_custom", "witch_doctor_death_ward_custom_legendary", "witch_doctor_death_ward" },
		{ bkb = false, phys = true, rng = 750, cone = 0.65, en = false }),
	sp("wd_inversion", "witch_doctor", "Ritual of Inversion", "witch_doctor_voodoo_switcheroo", "phase",
		{ "witch_doctor_scepter_ability_custom" },
		{ bkb = false, reflect = true, rng = 750, cone = 0.55, is_leg = true }),

	sp("zeus_arc", "zuus", "Arc Lightning", "zuus_arc_lightning", "phase",
		{ "zuus_arc_lightning_custom", "zuus_arc_lightning" },
		{ bkb = true, reflect = true, rng = 850, cone = 0.5, cc = false, en = false }),
	sp("zeus_stormkeeper", "zuus", "Storm Keeper [L]", "zuus_lightning_hands", "phase",
		{ "zuus_stormkeeper_custom" },
		{ bkb = true, rng = 750, cone = 0.7, is_leg = true }),
	sp("zeus_bolt", "zuus", "Lightning Bolt", "zuus_lightning_bolt", "phase",
		{ "zuus_lightning_bolt_custom", "zuus_lightning_bolt" },
		{ bkb = true, reflect = true, rng = 950, cone = 0.55 }),
	sp("zeus_cloud", "zuus", "Nimbus", "zuus_cloud", "aoe",
		{ "modifier_zuus_cloud_custom", "modifier_zuus_cloud" },
		{ bkb = true, r = 450, delay = 0.40, en = false }),
	sp("zeus_wrath", "zuus", "Thundergod's Wrath", "zuus_thundergods_wrath", "phase",
		{ "zuus_thundergods_wrath_custom", "zuus_thundergods_wrath" },
		{ bkb = true, r = 99999 }),
	sp("zeus_wrath_leg", "zuus", "Thundergod's Wrath [L]", "zuus_thundergods_wrath", "aoe",
		{ "modifier_zuus_thundergods_wrath_custom_legendary_thinker" },
		{ bkb = true, r = 340, delay = 0.75, use_die_t = true, is_leg = true }),

	sp("aba_coil", "abaddon", "Mist Coil", "abaddon_death_coil", "proj",
		{ "abaddon_death_coil_custom", "abaddon_death_coil" },
		{ bkb = true, reflect = true, cc = false, en = false, proj_particles = { "abaddon_death_coil" } }),
	sp("aba_embrace_leg", "abaddon", "Shadow Embrace [L]", "abaddon_death_coil", "phase",
		{ "abaddon_death_coil_custom_legendary" },
		{ bkb = true, r = 550, is_leg = true }),
	sp("aba_curse_leg", "abaddon", "Dark Chains [L]", "abaddon_borrowed_time", "phase",
		{ "abaddon_borrowed_time_custom_legendary" },
		{ bkb = false, reflect = true, rng = 700, cone = 0.55, is_leg = true }),

	sp("arc_flux", "arc_warden", "Flux", "arc_warden_flux", "debuff",
		{ "modifier_arc_warden_flux_custom", "modifier_arc_warden_flux" },
		{ bkb = true, en = false }),
	sp("arc_spark", "arc_warden", "Spark Wraith", "arc_warden_spark_wraith", "aoe",
		{ "modifier_arc_warden_spark_wraith_custom_thinker" },
		{ bkb = true, r = 375, delay = 1.50 }),
	sp("arc_spark_leg", "arc_warden", "Astral Cascade [L]", "arc_warden_spark_wraith", "aoe",
		{ "modifier_arc_warden_spark_wraith_custom_legendary_thinker" },
		{ bkb = true, r = 375, delay = 0.85, is_leg = true }),

	sp("bane_enfeeble", "bane", "Enfeeble", "bane_enfeeble", "debuff",
		{ "modifier_bane_enfeeble_custom", "modifier_bane_enfeeble" },
		{ bkb = true, cc = false, en = false }),
	sp("bane_sap", "bane", "Brain Sap", "bane_brain_sap", "phase",
		{ "bane_brain_sap_custom", "bane_brain_sap" },
		{ bkb = false, reflect = true, rng = 700, cone = 0.55 }),
	sp("bane_nightmare", "bane", "Nightmare", "bane_nightmare", "phase",
		{ "bane_nightmare_custom", "bane_nightmare" },
		{ bkb = true, reflect = true, rng = 750, cone = 0.55 }),
	sp("bane_nightmare_leg", "bane", "Tormented Slumber [L]", "bane_nightmare", "phase",
		{ "bane_nightmare_custom_legendary" },
		{ bkb = false, reflect = true, rng = 750, cone = 0.55, is_leg = true }),
	sp("bane_grip", "bane", "Fiend's Grip", "bane_fiends_grip", "phase",
		{ "bane_fiends_grip_custom", "bane_fiends_grip" },
		{ bkb = false, reflect = true, rng = 850, cone = 0.5 }),

	sp("enigma_malefice", "enigma", "Malefice", "enigma_malefice", "phase",
		{ "enigma_malefice_custom", "enigma_malefice" },
		{ bkb = true, reflect = true, rng = 800, cone = 0.5 }),
	sp("enigma_pulse", "enigma", "Midnight Pulse", "enigma_midnight_pulse", "aoe",
		{ "modifier_enigma_midnight_pulse_custom" },
		{ bkb = true, r = 550, delay = 0.35, en = false }),
	sp("enigma_bh", "enigma", "Black Hole", "enigma_black_hole", "aoe",
		{ "modifier_enigma_black_hole_custom_delay" },
		{ phase_match = { "enigma_black_hole" }, rng = 750, cone = 0.85, bkb = false, r = 420, delay = 1.20, use_die_t = true }),
	sp("enigma_bh_leg", "enigma", "Lesser Black Hole [L]", "enigma_black_hole", "phase",
		{ "enigma_black_hole_custom_legendary" },
		{ bkb = false, rng = 700, cone = 0.7, is_leg = true }),

	sp("marci_grapple", "marci", "Dispose", "marci_grapple", "phase",
		{ "marci_grapple_custom", "marci_grapple" },
		{ bkb = true, reflect = true, rng = 350, cone = 0.7 }),
	sp("marci_flurry_leg", "marci", "Flurry [L]", "marci_unleash", "phase",
		{ "marci_dispose_hits" },
		{ bkb = true, rng = 500, cone = 0.7, is_leg = true }),
	sp("marci_rebound", "marci", "Rebound", "marci_companion_run", "phase",
		{ "marci_companion_run_custom", "marci_companion_run" },
		{ bkb = true, rng = 800, cone = 0.65, en = false }),

	sp("furion_sprout", "furion", "Sprout", "furion_sprout", "phase",
		{ "furion_sprout_custom", "furion_sprout" },
		{ bkb = true, reflect = true, rng = 950, cone = 0.55 }),
	sp("furion_sprout_leg", "furion", "Sacred Grove [L]", "furion_sprout", "aoe",
		{ "modifier_furion_sprout_custom_delay", "modifier_furion_sprout_custom_legendary" },
		{ bkb = true, r = 300, delay = 0.55, use_die_t = true, is_leg = true }),
	sp("furion_flare", "furion", "Blooming Flare [L]", "furion_wrath_of_nature", "phase",
		{ "furion_blooming_flare_custom" },
		{ cicon = "panorama/images/spellicons/wrath_legendary_png.vtex_c", bkb = true, rng = 1200, cone = 0.5, is_leg = true }),
	sp("furion_wrath", "furion", "Wrath of Nature", "furion_wrath_of_nature", "phase",
		{ "furion_wrath_of_nature_custom", "furion_wrath_of_nature" },
		{ bkb = true, r = 99999, cc = false, en = false }),

	sp("nyx_impale", "nyx_assassin", "Impale", "nyx_assassin_impale", "linear",
		{ "nyx_assassin_impale_custom", "nyx_assassin_impale", "impale_base" },
		{ bkb = true, r = 130 }),
	sp("nyx_impale_leg", "nyx_assassin", "Sundering Spike [L]", "nyx_assassin_impale", "aoe",
		{ "modifier_nyx_assassin_impale_custom_legendary_thinker" },
		{ bkb = true, r = 320, delay = 0.60, use_die_t = true, is_leg = true }),
	sp("nyx_jolt", "nyx_assassin", "Mind Flare", "nyx_assassin_jolt", "phase",
		{ "nyx_assassin_jolt_custom", "nyx_assassin_jolt" },
		{ bkb = true, reflect = true, rng = 850, cone = 0.55 }),
	sp("nyx_burn_leg", "nyx_assassin", "Mana Burn [L]", "nyx_assassin_mana_burn", "phase",
		{ "nyx_assassin_jolt_custom_legendary" },
		{ bkb = true, reflect = true, rng = 850, cone = 0.55, is_leg = true }),

	sp("pango_swash", "pangolier", "Swashbuckle", "pangolier_swashbuckle", "linear",
		{ "pangolier_swashbuckle_custom", "pangolier_swashbuckle" },
		{ bkb = false, phys = true, r = 140 }),
	sp("pango_crash", "pangolier", "Shield Crash", "pangolier_shield_crash", "phase",
		{ "pangolier_shield_crash_custom", "pangolier_shield_crash" },
		{ bkb = true, r = 500, en = false }),
	sp("pango_gyro", "pangolier", "Rolling Thunder", "pangolier_gyroshell", "phase",
		{ "pangolier_gyroshell_custom", "pangolier_gyroshell" },
		{ bkb = true, r = 550 }),
	sp("pango_ram_leg", "pangolier", "Rolling Ram [L]", "pangolier_gyroshell", "phase",
		{ "pangolier_gyroshell_custom_legendary" },
		{ bkb = false, r = 600, is_leg = true }),

	sp("sk_burrow", "sand_king", "Burrowstrike", "sandking_burrowstrike", "phase",
		{ "sandking_burrowstrike_custom", "sandking_burrowstrike_custom_reverse", "sandking_burrowstrike" },
		{ bkb = true, reflect = true, rng = 800, cone = 0.45 }),
	sp("sk_ambush_leg", "sand_king", "Burrowed Ambush [L]", "sandking_burrowstrike", "phase",
		{ "sandking_burrowstrike_custom_legendary" },
		{ bkb = true, r = 550, is_leg = true }),
	sp("sk_stinger", "sand_king", "Stinger", "sandking_scorpion_strike", "phase",
		{ "sandking_scorpion_strike_custom" },
		{ bkb = true, phys = true, rng = 650, cone = 0.6 }),
	sp("sk_epi", "sand_king", "Epicenter", "sandking_epicenter", "phase",
		{ "sandking_epicenter_custom", "sandking_epicenter" },
		{ bkb = true, r = 600 }),
	sp("sk_quake_leg", "sand_king", "Quake and Tremble [L]", "sandking_epicenter", "phase",
		{ "sandking_epicenter_custom_legendary" },
		{ bkb = true, r = 600, is_leg = true }),

	sp("snap_scatter", "snapfire", "Scatterblast", "snapfire_scatterblast", "linear",
		{ "snapfire_scatterblast_custom", "snapfire_scatterblast", "hero_snapfire_shotgun" },
		{ bkb = true, r = 200 }),
	sp("snap_cookie", "snapfire", "Firesnap Cookie", "snapfire_firesnap_cookie", "proj",
		{ "snapfire_firesnap_cookie_custom", "snapfire_firesnap_cookie_custom_2", "snapfire_firesnap_cookie" },
		{ bkb = true }),
	sp("snap_kisses", "snapfire", "Mortimer Kisses", "snapfire_mortimer_kisses", "aoe",
		{ "modifier_snapfire_mortimer_kisses_custom_thinker" },
		{ bkb = true, r = 275, delay = 0.90, use_die_t = true }),
	sp("snap_gobble", "snapfire", "Gobble Up", "snapfire_spit_creep", "phase",
		{ "snapfire_gobble_up_custom" },
		{ bkb = false, reflect = true, rng = 450, cone = 0.6 }),
	sp("snap_firetoad_leg", "snapfire", "Firetoad [L]", "snapfire_gobble_up", "phase",
		{ "snapfire_mortimer_kisses_custom_legendary" },
		{ bkb = true, rng = 800, cone = 0.6, is_leg = true }),

	sp("void_remnant", "void_spirit", "Aether Remnant", "void_spirit_aether_remnant", "aoe",
		{ "modifier_custom_void_remnant_thinker" },
		{ bkb = true, r = 280, delay = 0.40 }),
	sp("void_echo_leg", "void_spirit", "Void Echo [L]", "void_spirit_aether_remnant", "phase",
		{ "void_spirit_aether_remnant_custom_legendary" },
		{ bkb = true, r = 500, is_leg = true }),
	sp("void_dissim", "void_spirit", "Dissimilate", "void_spirit_dissimilate", "phase",
		{ "void_spirit_dissimilate_custom", "void_spirit_dissimilate" },
		{ bkb = true, r = 520 }),
	sp("void_pulse", "void_spirit", "Resonant Pulse", "void_spirit_resonant_pulse", "phase",
		{ "void_spirit_resonant_pulse_custom", "void_spirit_resonant_pulse" },
		{ bkb = true, r = 500, cc = false, en = false }),
	sp("void_step", "void_spirit", "Astral Step", "void_spirit_astral_step", "phase",
		{ "void_spirit_astral_step_custom", "void_spirit_astral_step" },
		{ bkb = false, rng = 1150, cone = 0.45 }),

	sp("it_starforge", "items", "Starforge Seal", "starforge_seal", "aoe",
		{ "modifier_item_starforge_seal_custom_thinker", "modifier_item_alchemist_gold_khanda_thinker" },
		{ bkb = true, r = 400, delay = 1.50, use_die_t = true }),
	sp("it_meteor", "items", "Meteor Hammer", "meteor_hammer", "aoe",
		{ "modifier_item_meteor_hammer_custom_cast" },
		{ bkb = true, r = 400, delay = 0.50 }),
	sp("it_spear", "items", "Celestial Spear", "celestial_spear", "proj",
		{ "celestial_spear_custom", "celestial_spear", "alchemist_gold_daedalus" },
		{ bkb = true, reflect = true, proj_particles = { "celestial_spear_proj" } }),
	sp("it_mercy", "items", "Mercy / Mercy and Grace", "muerta_mercy", "proj",
		{ "muerta_quest_item", "muerta_mercy", "muerta_mercy_and_grace", "muerta_mercy_and_grace_full" },
		{ bkb = true, reflect = true, proj_particles = { "muerta_parting_shot_projectile" } }),
	sp("it_corrosion", "items", "Orb of Corrosion", "orb_of_corrosion", "proj",
		{ "orb_of_corrosion" },
		{ bkb = true, en = false, proj_particles = { "corrosion_custom" } }),
	sp("it_corrosion_slow", "items", "Orb of Corrosion (Slow)", "orb_of_corrosion", "debuff",
		{ "modifier_item_orb_of_corrosion_custom_active_slow" },
		{ bkb = true, en = false }),
	sp("it_harpoon", "items", "Harpoon", "harpoon", "proj",
		{ "harpoon_custom", "harpoon" },
		{ bkb = true, reflect = false, undodgeable = true, proj_particles = { "harpoon_projectile" } }),
	sp("it_gungir", "items", "Gleipnir", "gungir", "proj",
		{ "gungir_custom", "gungir" },
		{ bkb = false, reflect = true, proj_particles = { "gleipnir_projectile" } }),
	sp("it_atos", "items", "Rod of Atos", "rod_of_atos", "proj",
		{ "rod_of_atos_custom", "rod_of_atos" },
		{ bkb = true, reflect = true, proj_particles = { "rod_of_atos_attack" } }),
	sp("it_nullifier", "items", "Nullifier", "nullifier", "proj",
		{ "nullifier_custom", "nullifier" },
		{ bkb = true, reflect = true, proj_particles = { "nullifier_proj" } }),
	sp("it_eblade", "items", "Ethereal Blade", "ethereal_blade", "proj",
		{ "ethereal_blade_custom", "ethereal_blade" },
		{ bkb = true, reflect = true, proj_particles = { "ethereal_blade" } }),
	sp("it_dagon", "items", "Dagon", "dagon_5", "proj",
		{ "dagon", "dagon_2", "dagon_3", "dagon_4", "dagon_5" },
		{ bkb = true, reflect = true, cc = false }),
	sp("it_caduceus", "items", "Caduceus", "force_staff", "proj",
		{ "caduceus_custom", "caduceus" },
		{ bkb = true, reflect = true }),
	sp("it_bloodslinger", "items", "Bloodslinger", "blood_grenade", "proj",
		{ "bloodslinger_custom", "bloodslinger" },
		{ bkb = true }),
	sp("it_blood_grenade", "items", "Blood Grenade", "blood_grenade", "proj",
		{ "blood_grenade_custom", "blood_grenade" },
		{ bkb = true, cc = false, en = false, proj_particles = { "blood_grenade_projectile" } }),
	sp("it_crossbow", "items", "Crippling Crossbow", "lesser_crit", "proj",
		{ "crippling_crossbow_custom", "crippling_crossbow" },
		{ bkb = true, reflect = true, proj_particles = { "hefty_crossbow" } }),
	sp("it_orchid", "items", "Orchid / Bloodthorn", "orchid", "debuff",
		{ "modifier_orchid_malevolence_debuff", "modifier_bloodthorn_debuff", "modifier_item_orchid_custom_debuff", "modifier_item_bloodthorn_custom_debuff" },
		{ bkb = true }),
	sp("it_atos_root", "items", "Atos / Gleipnir Root", "rod_of_atos", "debuff",
		{ "modifier_rod_of_atos_debuff", "modifier_gungir_debuff", "modifier_gungnir_debuff", "modifier_item_rod_of_atos_custom_root", "modifier_item_gungir_custom_root", "modifier_item_alchemist_gold_khanda_root" },
		{ bkb = true }),
	sp("it_sheepstick", "items", "Scythe of Vyse (Hex)", "sheepstick", "debuff",
		{ "modifier_sheepstick_debuff", "modifier_item_sheepstick_custom_debuff" },
		{ bkb = true, en = false }),
	sp("it_disperser", "items", "Diffusal / Disperser", "disperser", "debuff",
		{ "modifier_item_diffusal_blade_slow", "modifier_disperser_debuff", "modifier_item_diffusal_blade_custom_debuff_active", "modifier_item_disperser_custom_debuff_active", "modifier_item_alchemist_gold_skadi_debuff_active" },
		{ bkb = true, en = false }),
	sp("it_shiva", "items", "Shiva's Guard", "shivas_guard", "debuff",
		{ "modifier_item_shivas_guard_blast", "modifier_item_shiva_custom_slow", "modifier_item_shiva_custom_slow_limit", "modifier_alchemist_gold_shiva_custom_slow", "modifier_alchemist_gold_shiva_custom_slow_limit" },
		{ bkb = true, en = false }),
	sp("it_veil", "items", "Veil of Discord", "veil_of_discord", "debuff",
		{ "modifier_item_veil_of_discord_debuff", "modifier_item_veil_of_discord_custom_damage_inc" },
		{ bkb = true, en = false }),
	sp("it_halberd", "items", "Heaven's Halberd", "heavens_halberd", "debuff",
		{ "modifier_heavens_halberd_debuff", "modifier_disarmed", "modifier_item_heavens_halberd_custom_disarm" },
		{ bkb = true }),
	sp("it_eblade_debuff", "items", "Ethereal Blade (Debuff)", "ethereal_blade", "debuff",
		{ "modifier_item_ethereal_blade_custom_active_slow" },
		{ bkb = true }),
}

M.BY_ID = {}
M.BY_HERO = {}
M.BY_PROJ = {}
M.BY_PROJ_PARTICLE = {}
M.BY_LINEAR = {}
M.BY_PHASE = {}
M.BY_THINKER = {}
M.BY_WINDUP = {}
M.BY_DEBUFF = {}
M.BY_DELAYED = {}

for i = 1, #M.HEROES do
	M.BY_HERO[M.HEROES[i].id] = {}
end

for i = 1, #M.SPELLS do
	local s = M.SPELLS[i]
	M.BY_ID[s.id] = s
	local hlist = M.BY_HERO[s.hero]
	if hlist then
		hlist[#hlist + 1] = s
	end
	local bucket = nil
	if s.kind == "proj" then bucket = M.BY_PROJ
	elseif s.kind == "linear" then bucket = M.BY_LINEAR
	elseif s.kind == "phase" then bucket = M.BY_PHASE
	elseif s.kind == "aoe" then bucket = M.BY_THINKER
	elseif s.kind == "debuff" then bucket = M.BY_DEBUFF
	elseif s.kind == "delayed" then bucket = M.BY_DELAYED
	end
	if bucket and s.match then
		for j = 1, #s.match do
			bucket[s.match[j]] = s
		end
	end
	if s.proj_particles then
		for j = 1, #s.proj_particles do
			M.BY_PROJ_PARTICLE[s.proj_particles[j]] = s
		end
	end
	if s.phase_match then
		for j = 1, #s.phase_match do
			M.BY_PHASE[s.phase_match[j]] = s
		end
	end
	if s.windup_match then
		for j = 1, #s.windup_match do
			M.BY_WINDUP[s.windup_match[j]] = s
		end
	end
	if s.delayed_match then
		for j = 1, #s.delayed_match do
			M.BY_DELAYED[s.delayed_match[j]] = s
		end
	end
end

M.TALENT_PIERCE = {
	modifier_huskar_hero_6 = { huskar_lifebreak = true },
	modifier_nevermore_requiem_7 = { sf_requiem = true },
	modifier_queen_sonic_4 = { qop_sonic = true },
	modifier_queen_blink_7 = { qop_sonic = true },
	modifier_ember_chain_4 = { ember_chains = true },
	modifier_pudge_hook_7 = { pudge_hook = true },
	modifier_hoodwink_acorn_4 = { hood_acorn = true },
	modifier_bloodseeker_hero_6 = { bs_rupture = true },
	modifier_bloodseeker_rupture_3 = { bs_rupture = true },
	modifier_axe_culling_4 = { axe_culling = true },
	modifier_axe_culling_7 = { axe_culling = true },
	modifier_leshrac_earth_4 = { leshrac_earth = true },
	modifier_sniper_assassinate_5 = { sniper_assassinate = true },
	modifier_furion_sprout_7 = { furion_sprout = true },
	modifier_enigma_blackhole_7 = { enigma_bh = true },
	modifier_bane_grip_2 = { bane_grip = true },
	modifier_bane_grip_3 = { bane_grip = true },
	modifier_bane_grip_7 = { bane_grip = true },
	modifier_morphling_wave_7 = { morph_wave = true },
	modifier_morphling_attribute_4 = { morph_strike = true },
	modifier_terror_sunder_6 = { tb_sunder = true },
	modifier_void_remnant_legendary = { void_remnant = true },
	modifier_void_step_legendary = { void_step = true },
	modifier_jakiro_path_7 = { jakiro_icepath = true },
	modifier_mars_rebuke_4 = { mars_rebuke = true },
	modifier_monkey_king_boundless_3 = { mk_boundless = true },
	modifier_primal_beast_onslaught_3 = { pb_onslaught = true },
	modifier_alchemist_spray_3 = { alchemist_spray = true },
	modifier_alchemist_spray_legendary = { alchemist_spray = true },
}

M.TALENT_CC = {
	modifier_axe_culling_4 = { axe_culling = true },
	modifier_bane_enfeeble_4 = { bane_sap = true },
	modifier_bloodseeker_bloodrite_4 = { bs_rite = true },
	modifier_bristle_goo_4 = { bristle_goo = true },
	modifier_hoodwink_acorn_4 = { hood_acorn = true },
	modifier_juggernaut_omnislash_4 = { jugg_omni = true },
	modifier_leshrac_storm_4 = { leshrac_storm = true },
	modifier_lina_array_4 = { lina_lsa = true },
	modifier_maiden_crystal_4 = { cm_nova = true },
	modifier_marci_dispose_4 = { marci_grapple = true },
	modifier_muerta_calling_4 = { muerta_calling = true },
	modifier_nyx_mind_4 = { nyx_jolt = true },
	modifier_ogremagi_hero_5 = { ogre_ignite = true },
	modifier_skeleton_blast_4 = { wk_blast = true },
	modifier_tinker_hero_4 = { tinker_laser = true },
	modifier_queen_sonic_4 = { qop_sonic = true },
	modifier_queen_hero_4 = { qop_dagger = true },
}

M.TALENT_FAST = {
	modifier_mars_spear_7 = { mars_spear = true },
	modifier_axe_call_4 = { axe_call = true },
	modifier_lina_laguna_4 = { lina_laguna = true },
	modifier_lina_hero_6 = { lina_lsa = true },
	modifier_leshrac_hero_4 = { leshrac_earth = true },
	modifier_legion_hero_6 = { lc_duel = true },
	modifier_juggernaut_omnislash_4 = { jugg_omni = true },
	modifier_monkey_king_boundless_4 = { mk_boundless = true },
	modifier_nyx_impale_4 = { nyx_impale = true },
	modifier_ogremagi_blast_4 = { ogre_blast = true, ogre_unrefined = true },
	modifier_bloodseeker_hero_6 = { bs_rupture = true },
	modifier_huskar_hero_6 = { huskar_lifebreak = true },
	modifier_mars_hero_5 = { mars_rebuke = true },
}

M.TOOLS_ITEM = {
	lotus_orb = { cat = "reflect", cost = 12, cast = "self_or_no", reflect = true, dispel = true, auto_dispel = true, win = 1.20, mute_dis = true },
	flicker = { cat = "blink", cost = 15, cast = "no_target", blink = true, dispel = true, auto_dispel = true, disjoint = true, aoe = true, linear = true, win = 0.22, aoe_win = 0.55, root_dis = true, mute_dis = true },
	pogo_stick = { cat = "blink", cost = 16, cast = "no_target", dash = true, fwd_dash = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, root_dis = true, mute_dis = true },
	force_boots = { cat = "blink", cost = 17, cast = "no_target", dash = true, fwd_dash = true, dispel = true, auto_dispel = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, root_dis = true, mute_dis = true },
	manta = { cat = "invuln", cost = 20, cast = "no_target", disjoint = true, invul = true, dispel = true, auto_dispel = true, aoe = true, linear = true, win = 0.09, iframe_dur = 0.10, disjoint_win = 0.28, mute_dis = true },
	outworld_staff = { cat = "invuln", cost = 22, cast = "no_target", invul = true, disjoint = true, aoe = true, linear = true, win = 0.28, mute_dis = true },
	force_staff = { cat = "blink", cost = 24, cast = "self_target", dash = true, fwd_dash = true, push = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, mute_dis = true },
	hurricane_pike = { cat = "blink", cost = 25, cast = "self_target", dash = true, fwd_dash = true, push = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, mute_dis = true },
	caduceus = { cat = "blink", cost = 25, cast = "self_target", dash = true, fwd_dash = true, push = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, mute_dis = true },
	blink = { cat = "blink", cost = 26, cast = "point", blink = true, dagger = true, disjoint = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, mute_dis = true },
	swift_blink = { cat = "blink", cost = 26, cast = "point", blink = true, dagger = true, disjoint = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, mute_dis = true },
	arcane_blink = { cat = "blink", cost = 26, cast = "point", blink = true, dagger = true, disjoint = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, mute_dis = true },
	overwhelming_blink = { cat = "blink", cost = 26, cast = "point", blink = true, dagger = true, disjoint = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, mute_dis = true },
	book_of_shadows = { cat = "invuln", cost = 28, cast = "self_target", disjoint = true, win = 0.26, mute_dis = true },
	disperser = { cat = "dispel", cost = 38, cast = "self_target", dispel = true, auto_dispel = true, win = 0.22, mute_dis = true },
	alchemist_gold_skadi = { cat = "dispel", cost = 36, cast = "self_target", dispel = true, auto_dispel = true, win = 0.22, mute_dis = true },
	guardian_greaves = { cat = "dispel", cost = 30, cast = "no_target", dispel = true, auto_dispel = true, win = 0.22, mute_dis = true },
	alchemist_gold_shiva = { cat = "dispel", cost = 40, cast = "no_target", reflect = true, dispel = true, auto_dispel = true, win = 0.65, mute_dis = true },
	cyclone = { cat = "banish", cost = 32, cast = "self_target", invul = true, disjoint = true, dispel = true, aoe = true, linear = true, win = 0.35, mute_dis = true },
	wind_waker = { cat = "banish", cost = 34, cast = "self_target", invul = true, disjoint = true, dispel = true, aoe = true, linear = true, win = 0.35, mute_dis = true },
	minotaur_horn = { cat = "bkb", cost = 42, cast = "no_target", bkb = true, dispel = true, aoe = true, linear = true, win = 0.35, mute_dis = true },
	alchemist_gold_satanic = { cat = "bkb", cost = 44, cast = "no_target", bkb = true, dispel = true, strong_dispel = true, aoe = true, linear = true, win = 0.35, mute_dis = true },
	satanic = { cat = "dispel", cost = 46, cast = "no_target", dispel = true, win = 0.22, mute_dis = true },
	black_king_bar = { cat = "bkb", cost = 52, cast = "no_target", bkb = true, dispel = true, aoe = true, linear = true, win = 0.35, mute_dis = true },
	ghost = { cat = "invuln", cost = 54, cast = "no_target", phys = true, win = 0.28, mute_dis = true },
	crimson_guard = { cat = "invuln", cost = 56, cast = "no_target", dmg = true, win = 0.28, mute_dis = true },
	alchemist_gold_cuirass = { cat = "invuln", cost = 55, cast = "no_target", dmg = true, win = 0.28, mute_dis = true },
}

M.TOOLS_SPELL = {
	puck_phase_shift = { cat = "invuln", cost = 5, cast = "self_or_no", invul = true, disjoint = true, aoe = true, linear = true, win = 0.28, sil_dis = true },
	nyx_assassin_spiked_carapace = { cat = "invuln", cost = 8, cast = "no_target", dmg = true, aoe = true, linear = true, win = 0.30, sil_dis = true },
	antimage_counterspell = { cat = "reflect", cost = 9, cast = "no_target", reflect = true, win = 0.60, sil_dis = true },
	ember_spirit_sleight_of_fist = { cat = "invuln", cost = 14, cast = "enemy_aoe", invul = true, disjoint = true, aoe = true, linear = true, win = 0.18, sil_dis = true },
	templar_assassin_meld = { cat = "dispel", cost = 14, cast = "self_or_no", dispel = true, auto_dispel = true, win = 0.25, sil_dis = true },
	slark_dark_pact = { cat = "dispel", cost = 15, cast = "no_target", dispel = true, auto_dispel = true, strong_dispel = true, win = 0.25, sil_dis = true },
	templar_assassin_refraction = { cat = "invuln", cost = 17, cast = "no_target", dmg = true, aoe = true, linear = true, win = 0.30, sil_dis = true },
	abaddon_aphotic_shield = { cat = "dispel", cost = 18, cast = "self_or_no", dispel = true, auto_dispel = true, strong_dispel = true, dmg = true, win = 0.25, sil_dis = true },
	legion_commander_press_the_attack = { cat = "dispel", cost = 19, cast = "self_or_no", dispel = true, auto_dispel = true, strong_dispel = true, win = 0.25, sil_dis = true },
	ogre_magi_shield = { cat = "dispel", cost = 19, cast = "no_target", dispel = true, auto_dispel = true, dmg = true, win = 0.25, sil_dis = true },
	leshrac_nihilism = { cat = "dispel", cost = 20, cast = "no_target", dispel = true, auto_dispel = true, phys = true, win = 0.28, sil_dis = true },
	arc_warden_magnetic_field_custom_legendary = { cat = "blink", cost = 20, cast = "auto", blink = true, invul = true, disjoint = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, root_dis = true, sil_dis = true },
	razor_unstable_current = { cat = "blink", cost = 20, cast = "point", dash = true, aoe = true, linear = true, win = 0.28, aoe_win = 0.55, sil_dis = true },
	drow_ranger_wave_of_silence_custom_blink = { cat = "blink", cost = 21, cast = "point", blink = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, sil_dis = true },
	zuus_heavenly_jump = { cat = "blink", cost = 22, cast = "auto", dash = true, fwd_dash = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, root_dis = true, sil_dis = true },
	slark_pounce = { cat = "blink", cost = 23, cast = "auto", dash = true, fwd_dash = true, aoe = true, linear = true, win = 0.24, aoe_win = 0.55, root_dis = true, sil_dis = true },
	void_spirit_dissimilate = { cat = "invuln", cost = 24, cast = "no_target", invul = true, disjoint = true, aoe = true, linear = true, win = 0.28, root_dis = true, sil_dis = true },
	monkey_king_innate = { cat = "invuln", cost = 18, cast = "self_or_no", invul = true, disjoint = true, aoe = true, linear = true, win = 0.28, root_dis = true, sil_dis = true },
	morphling_waveform = { cat = "blink", cost = 25, cast = "point", invul = true, disjoint = true, blink = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, sil_dis = true },
	sandking_burrowstrike = { cat = "blink", cost = 26, cast = "point", blink = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, sil_dis = true },
	void_spirit_astral_step = { cat = "blink", cost = 27, cast = "point", blink = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, sil_dis = true },
	queenofpain_blink = { cat = "blink", cost = 28, cast = "point", blink = true, disjoint = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, sil_dis = true },
	antimage_blink = { cat = "blink", cost = 28, cast = "point", blink = true, disjoint = true, aoe = true, linear = true, win = 0.32, aoe_win = 0.55, root_dis = true, sil_dis = true },
	phantom_assassin_blur = { cat = "invuln", cost = 29, cast = "no_target", disjoint = true, win = 0.24, sil_dis = true },
	juggernaut_blade_fury = { cat = "bkb", cost = 44, cast = "no_target", bkb = true, dispel = true, aoe = true, linear = true, win = 0.35, sil_dis = true },
	life_stealer_rage = { cat = "bkb", cost = 44, cast = "no_target", bkb = true, dispel = true, aoe = true, linear = true, win = 0.35, sil_dis = true },
	pangolier_rollup = { cat = "bkb", cost = 45, cast = "no_target", bkb = true, aoe = true, linear = true, win = 0.35, sil_dis = true },
	alchemist_chemical_rage = { cat = "invuln", cost = 48, cast = "no_target", disjoint = true, dispel = true, win = 0.25, sil_dis = true },
	muerta_pierce_the_veil = { cat = "dispel", cost = 50, cast = "no_target", dispel = true, phys = true, win = 0.24, sil_dis = true },
	slark_shadow_dance = { cat = "invuln", cost = 52, cast = "no_target", disjoint = true, win = 0.24, sil_dis = true },
	witch_doctor_voodoo_switcheroo = { cat = "invuln", cost = 54, cast = "self_target", invul = true, disjoint = true, aoe = true, linear = true, win = 0.24, sil_dis = true },
	abaddon_borrowed_time = { cat = "invuln", cost = 60, cast = "no_target", dispel = true, strong_dispel = true, dmg = true, win = 0.28, sil_dis = false, usable_stunned = true },
	troll_warlord_battle_trance = { cat = "dispel", cost = 62, cast = "no_target", dispel = true, win = 0.24, sil_dis = true, usable_stunned = false },
}

M.ANTI_INIT_ITEMS = {
	sheepstick = { prio = 100, cast = "target", pierces_bkb = false, linken = true },
	abyssal_blade = { prio = 95, cast = "target", pierces_bkb = true, linken = true },
	cyclone = { prio = 85, cast = "target", pierces_bkb = false, linken = true },
	wind_waker = { prio = 84, cast = "target", pierces_bkb = false, linken = true },
	bloodthorn = { prio = 72, cast = "target", pierces_bkb = false, linken = true },
	orchid = { prio = 70, cast = "target", pierces_bkb = false, linken = true },
}

M.ANTI_INIT_SPELLS = {
	axe_berserkers_call = { prio = 96, cast = "no_target", radius = 300, pierces_bkb = true, linken = false },
	ogre_magi_fireblast = { prio = 92, cast = "target", pierces_bkb = false, linken = true },
	ogre_magi_unrefined_fireblast = { prio = 90, cast = "target", pierces_bkb = false, linken = true },
	enigma_malefice = { prio = 88, cast = "target", pierces_bkb = false, linken = true },
	crystal_maiden_frostbite = { prio = 86, cast = "target", pierces_bkb = false, linken = true },
	ember_spirit_searing_chains = { prio = 85, cast = "no_target", radius = 400, pierces_bkb = false, linken = false },
	marci_grapple = { prio = 84, cast = "target", pierces_bkb = false, linken = true },
	bane_nightmare = { prio = 80, cast = "target", pierces_bkb = false, linken = true },
	puck_waning_rift = { prio = 78, cast = "self_pos", radius = 380, pierces_bkb = false, linken = false },
	night_stalker_crippling_fear = { prio = 76, cast = "no_target", radius = 360, pierces_bkb = false, linken = false },
	skywrath_mage_ancient_seal = { prio = 74, cast = "target", pierces_bkb = false, linken = true },
	huskar_inner_fire = { prio = 73, cast = "no_target", radius = 500, pierces_bkb = false, linken = false },
}

M.BLINK_ITEMS = {
	blink = true,
	arcane_blink = true,
	swift_blink = true,
	overwhelming_blink = true,
	fallen_sky = true,
}

M.BLINK_SPELLS = {
	antimage_blink = true,
	queenofpain_blink = true,
	void_spirit_astral_step = true,
	phantom_assassin_phantom_strike = true,
	sandking_burrowstrike = true,
	puck_ethereal_jaunt = true,
	ember_spirit_activate_fire_remnant = true,
	faceless_void_time_walk = true,
	slark_pounce = true,
	marci_companion_run = true,
	primal_beast_onslaught = true,
	riki_blink_strike = true,
}

M.INIT_THREAT_ITEMS = {
	sheepstick = true,
	abyssal_blade = true,
	orchid = true,
	bloodthorn = true,
	cyclone = true,
	wind_waker = true,
	gungir = true,
	rod_of_atos = true,
	starforge_seal = true,
	alchemist_gold_khanda = true,
	alchemist_gold_shiva = true,
}

M.CFG = {}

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

local function copy_defaults(sp_obj)
	local d = sp_obj.def
	return {
		en = d.en == true,
		sidestep = d.sidestep == true,
		blink = d.blink == true,
		reflect = d.reflect == true,
		invuln = d.invuln == true,
		banish = d.banish == true,
		bkb = d.bkb == true,
		dispel = d.dispel == true,
	}
end

function M.save()
	if JSON == nil then return end
	local diff = {}
	local has_any = false
	for i = 1, #M.SPELLS do
		local s = M.SPELLS[i]
		local c = M.CFG[s.id]
		if c ~= nil then
			local d = s.def
			local entry = nil
			for k = 1, #K.OPT_KEYS do
				local ok = K.OPT_KEYS[k]
				if (c[ok] == true) ~= (d[ok] == true) then
					if entry == nil then entry = {} end
					entry[ok] = c[ok] == true
				end
			end
			if entry ~= nil then
				diff[s.id] = entry
				has_any = true
			end
		end
	end
	local raw = has_any and JSON:encode(diff) or "{}"
	store.write_str(K.CFG_FILE, K.CFG_KEY, raw)
end

function M.init()
	for i = 1, #M.SPELLS do
		local s = M.SPELLS[i]
		M.CFG[s.id] = copy_defaults(s)
	end
	if JSON == nil then return end
	local raw = store.read_str(K.CFG_FILE, K.CFG_KEY, "")
	if type(raw) ~= "string" or raw == "" or raw == "{}" then return end
	local ok, dec = pcall(JSON.decode, JSON, raw)
	if not ok or type(dec) ~= "table" then return end
	for id, entry in pairs(dec) do
		local c = M.CFG[id]
		if c ~= nil and type(entry) == "table" then
			for k = 1, #K.OPT_KEYS do
				local opt = K.OPT_KEYS[k]
				if type(entry[opt]) == "boolean" then
					c[opt] = entry[opt]
				end
			end
		end
	end
end

function M.get_cfg(id)
	return M.CFG[id]
end

function M.set_opt(id, opt, val)
	local c = M.CFG[id]
	if c == nil then return end
	c[opt] = val == true
	M.save()
end

function M.set_hero_enabled(hero_id, val)
	local list = M.BY_HERO[hero_id]
	if list == nil then return end
	local b = val == true
	for i = 1, #list do
		local c = M.CFG[list[i].id]
		if c ~= nil then c.en = b end
	end
	M.save()
end

function M.reset_hero(hero_id)
	local list = M.BY_HERO[hero_id]
	if list == nil then return end
	for i = 1, #list do
		local s = list[i]
		M.CFG[s.id] = copy_defaults(s)
	end
	M.save()
end

return M
