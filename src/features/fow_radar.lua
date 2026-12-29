local cfg = use("core.cfg")
local loc = use("core.loc")
local ctx = use("core.ctx")
local net = use("core.net")
local log = use("core.log")
local ddb = use("features.dodger_db")

local C = {
	PILL_BG = Color(14, 16, 20, 215),
	WHITE = Color(240, 240, 242, 255),
	SMOKE_BD = Color(195, 115, 255, 210),
	SMOKE_TX = Color(205, 135, 255, 255),
	VOICE_BD = Color(255, 95, 95, 220),
	VOICE_TX = Color(255, 105, 105, 255),
	BOUNTY_BD = Color(245, 195, 75, 210),
	BOUNTY_TX = Color(245, 200, 80, 255),
	GANK_BD = Color(255, 155, 65, 200),
	GANK_TX = Color(255, 170, 85, 255),
}

local function hero_display_name(unit)
	if type(unit) ~= "string" or unit == "" then return "?" end
	local info = ddb.HERO_BY_UNIT[unit]
	if info ~= nil and info.name ~= nil then return info.name end
	return (unit:gsub("^npc_dota_hero_", ""))
end

local M = {
	watching_particles = false,
	watching_entity_particles = false,
	watching_destroy = false,
}

local MAX_MARKERS = 24
local UV_ZERO = Vec2(0, 0)
local UV_ONE = Vec2(1, 1)

local EXACT_PARTICLES = {
	gray_drop = {
		cat = "orbs",
		orb_bar = 1,
		lbl = "x6_fow_lbl_gray",
		glyph = "\u{f111}",
		r = 175, g = 180, b = 190,
		fow_only = true,
		skip_ally_r = 1000,
		dedupe_r = 140, dedupe_t = 1.0,
		mm_size = 650,
	},
	blue_drop = {
		cat = "orbs",
		orb_bar = 2,
		lbl = "x6_fow_lbl_blue",
		glyph = "\u{f111}",
		r = 75, g = 165, b = 255,
		fow_only = true,
		skip_ally_r = 1000,
		dedupe_r = 140, dedupe_t = 1.0,
		mm_size = 750,
	},
	purple_drop = {
		cat = "orbs",
		orb_bar = 3,
		lbl = "x6_fow_lbl_purple",
		glyph = "\u{f111}",
		r = 185, g = 95, b = 255,
		fow_only = true,
		skip_ally_r = 1000,
		dedupe_r = 140, dedupe_t = 1.0,
		mm_size = 850,
	},
	orange_drop = {
		cat = "orbs",
		lbl = "x6_fow_lbl_orange",
		glyph = "\u{f111}",
		r = 255, g = 165, b = 45,
		fow_only = true,
		skip_ally_r = 1000,
		dedupe_r = 140, dedupe_t = 1.0,
		mm_size = 950,
	},

	battlefury_cleave_custom = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
	},
	curse_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_abaddon",
	},
	alch_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_alchemist",
	},
	manabreak_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		heroes = { "npc_dota_hero_antimage", "npc_dota_hero_night_stalker" },
	},
	thirst_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
	},
	essence_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		heroes = { "npc_dota_hero_slark", "npc_dota_hero_terrorblade" },
	},
	frost_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		heroes = { "npc_dota_hero_drow_ranger", "npc_dota_hero_arc_warden", "npc_dota_hero_crystal_maiden" },
	},
	attack_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_morphling",
	},
	lucky_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_pangolier",
	},
	headshot_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_sniper",
	},
	ward_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_witch_doctor",
	},
	sven_spell_great_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
	},
	sven_spell_great_cleave_crit = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_sven",
	},
	sven_spell_great_cleave_gods_strength = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_sven",
	},
	sven_spell_great_cleave_gods_strength_crit = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_sven",
	},
	sven_ti7_sword_spell_great_cleave = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_sven",
	},
	sven_ti7_sword_spell_great_cleave_gods_strength = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
	},
	kunkka_spell_tidebringer = {
		cat = "cleave",
		lbl = "x6_fow_lbl_cleave",
		glyph = "\u{f1bb}",
		r = 240, g = 195, b = 80,
		fow_only = true,
		dedupe_r = 350, dedupe_t = 2.5,
		mm_size = 700,
		hero = "npc_dota_hero_kunkka",
	},

	team_portal_active = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_from",
		glyph = "\u{f135}",
		r = 95, g = 215, b = 245,
		fow_only = false,
		skip_ally_r = 550,
		check_my_tp = true,
		need_ent_cp = true,
		dedupe_r = 550, dedupe_t = 4.0,
		countdown = 3.0,
		track_destroy = true,
		mm_size = 900,
	},
	team_portal_pull = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_from",
		glyph = "\u{f135}",
		r = 95, g = 215, b = 245,
		fow_only = false,
		skip_ally_r = 550,
		check_my_tp = true,
		need_ent_cp = true,
		dedupe_r = 550, dedupe_t = 4.0,
		countdown = 3.0,
		track_destroy = true,
		mm_size = 900,
	},
	blink_dagger_fall_2021_end = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_done",
		glyph = "\u{f135}",
		r = 160, g = 200, b = 235,
		fow_only = false,
		skip_ally_r = 550,
		check_my_tp = true,
		dedupe_r = 550, dedupe_t = 4.0,
		mm_size = 850,
	},
	teleport_end = {
		cat = "tp",
		subcat = "tp_to",
		lbl = "x6_fow_lbl_tp_to",
		glyph = "\u{f3c5}",
		r = 255, g = 88, b = 82,
		fow_only = false,
		check_my_tp_dest = true,
		need_ent_cp = true,
		accept_cp1 = true,
		watch_cp3_caster = true,
		dedupe_r = 350, dedupe_t = 4.0,
		countdown = 3.0,
		track_destroy = true,
		mm_size = 950,
	},
	teleport_end_lvl2_ti5 = {
		cat = "tp",
		subcat = "tp_to",
		lbl = "x6_fow_lbl_tp_to",
		glyph = "\u{f3c5}",
		r = 255, g = 88, b = 82,
		fow_only = false,
		check_my_tp_dest = true,
		need_ent_cp = true,
		accept_cp1 = true,
		watch_cp3_caster = true,
		dedupe_r = 350, dedupe_t = 4.0,
		countdown = 3.0,
		track_destroy = true,
		mm_size = 950,
	},
	teleport_start = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_from",
		glyph = "\u{f135}",
		r = 95, g = 215, b = 245,
		fow_only = true,
		skip_ally_r = 450,
		check_my_tp = true,
		dedupe_r = 400, dedupe_t = 3.5,
		countdown = 3.0,
		track_destroy = true,
		mm_size = 900,
	},
	teleport_start_ti10_lvl1_rewardline = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_from",
		glyph = "\u{f135}",
		r = 95, g = 215, b = 245,
		fow_only = true,
		skip_ally_r = 450,
		check_my_tp = true,
		dedupe_r = 400, dedupe_t = 3.5,
		countdown = 3.0,
		track_destroy = true,
		mm_size = 900,
	},
	teleport_start_bots = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_from",
		glyph = "\u{f135}",
		r = 95, g = 215, b = 245,
		fow_only = true,
		skip_ally_r = 450,
		check_my_tp = true,
		dedupe_r = 400, dedupe_t = 3.5,
		countdown = 3.0,
		track_destroy = true,
		mm_size = 900,
	},
	furion_teleport_start = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_from",
		glyph = "\u{f135}",
		r = 95, g = 215, b = 245,
		fow_only = true,
		skip_ally_r = 400,
		check_furion_enemy = true,
		dedupe_r = 400, dedupe_t = 3.5,
		countdown = 3.0,
		track_destroy = true,
		hero = "npc_dota_hero_furion",
		mm_size = 900,
	},
	furion_teleport_start_fast = {
		cat = "tp",
		subcat = "tp_from",
		lbl = "x6_fow_lbl_tp_from",
		glyph = "\u{f135}",
		r = 95, g = 215, b = 245,
		fow_only = true,
		skip_ally_r = 400,
		check_furion_enemy = true,
		dedupe_r = 400, dedupe_t = 3.5,
		countdown = 3.0,
		track_destroy = true,
		hero = "npc_dota_hero_furion",
		mm_size = 900,
	},
	furion_teleport = {
		cat = "tp",
		subcat = "tp_to",
		lbl = "x6_fow_lbl_tp_to",
		glyph = "\u{f3c5}",
		r = 255, g = 88, b = 82,
		fow_only = false,
		check_furion_enemy = true,
		cp_pos = 1,
		dedupe_r = 350, dedupe_t = 3.5,
		countdown = 3.0,
		track_destroy = true,
		hero = "npc_dota_hero_furion",
		mm_size = 950,
	},
	furion_teleport_fast = {
		cat = "tp",
		subcat = "tp_to",
		lbl = "x6_fow_lbl_tp_to",
		glyph = "\u{f3c5}",
		r = 255, g = 88, b = 82,
		fow_only = false,
		check_furion_enemy = true,
		cp_pos = 1,
		dedupe_r = 350, dedupe_t = 3.5,
		countdown = 3.0,
		track_destroy = true,
		hero = "npc_dota_hero_furion",
		mm_size = 950,
	},
	smoke_of_deceit = {
		cat = "smoke",
		subcat = "smoke",
		lbl = "x6_fow_lbl_smoke",
		glyph = "\u{f72e}",
		r = 195, g = 115, b = 255,
		fow_only = false,
		skip_ally_r = 400,
		dedupe_r = 500, dedupe_t = 3.0,
		ttl = 10,
		on_smoke = true,
		mm_size = 950,
	},
	blink_dagger_start = {
		cat = "blinks",
		subcat = "blink",
		lbl = "x6_fow_lbl_blink",
		glyph = "\u{f0e7}",
		r = 110, g = 210, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		check_my_blink = true,
		dedupe_r = 300, dedupe_t = 1.5,
		ttl = 5,
		mm_size = 750,
	},
	blink_dagger_start_ti7 = {
		cat = "blinks",
		subcat = "blink",
		lbl = "x6_fow_lbl_blink",
		glyph = "\u{f0e7}",
		r = 110, g = 210, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		check_my_blink = true,
		dedupe_r = 300, dedupe_t = 1.5,
		ttl = 5,
		mm_size = 750,
	},
	blink_arcane_start = {
		cat = "blinks",
		subcat = "blink",
		lbl = "x6_fow_lbl_blink",
		glyph = "\u{f0e7}",
		r = 110, g = 210, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		check_my_blink = true,
		dedupe_r = 300, dedupe_t = 1.5,
		ttl = 5,
		mm_size = 750,
	},
	blink_swift_start = {
		cat = "blinks",
		subcat = "blink",
		lbl = "x6_fow_lbl_blink",
		glyph = "\u{f0e7}",
		r = 110, g = 210, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		check_my_blink = true,
		dedupe_r = 300, dedupe_t = 1.5,
		ttl = 5,
		mm_size = 750,
	},
	blink_overwhelming_start = {
		cat = "blinks",
		subcat = "blink",
		lbl = "x6_fow_lbl_blink",
		glyph = "\u{f0e7}",
		r = 110, g = 210, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		check_my_blink = true,
		dedupe_r = 300, dedupe_t = 1.5,
		ttl = 5,
		mm_size = 750,
	},
	antimage_blink_start = {
		cat = "blinks",
		subcat = "blink",
		lbl = "x6_fow_lbl_blink",
		glyph = "\u{f0e7}",
		r = 110, g = 210, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		check_my_blink = true,
		dedupe_r = 300, dedupe_t = 1.5,
		ttl = 5,
		mm_size = 750,
	},
	queen_blink_start = {
		cat = "blinks",
		subcat = "blink",
		lbl = "x6_fow_lbl_blink",
		glyph = "\u{f0e7}",
		r = 110, g = 210, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		check_my_blink = true,
		dedupe_r = 300, dedupe_t = 1.5,
		ttl = 5,
		mm_size = 750,
	},
	dust_of_appearance = {
		cat = "misc",
		subcat = "dust",
		lbl = "x6_fow_lbl_dust",
		glyph = "\u{f06e}",
		r = 185, g = 155, b = 255,
		fow_only = true,
		skip_ally_r = 450,
		dedupe_r = 350, dedupe_t = 2.0,
		ttl = 5,
		mm_size = 750,
	},
	shovel_dig = {
		cat = "misc",
		subcat = "dig",
		lbl = "x6_fow_lbl_dig",
		glyph = "\u{f6e3}",
		r = 245, g = 200, b = 85,
		fow_only = true,
		skip_ally_r = 350,
		dedupe_r = 350, dedupe_t = 3.0,
		ttl = 5,
		mm_size = 750,
	},
	experience_shrine_model = {
		cat = "misc",
		subcat = "shrine",
		lbl = "x6_fow_lbl_shrine",
		glyph = "\u{f111}",
		r = 120, g = 235, b = 190,
		fow_only = true,
		skip_ally_r = 350,
		dedupe_r = 350, dedupe_t = 3.0,
		ttl = 6,
		mm_size = 800,
	},
}

local FALLBACK_SVEN = {
	cat = "cleave",
	lbl = "x6_fow_lbl_cleave",
	glyph = "\u{f1bb}",
	r = 240, g = 195, b = 80,
	fow_only = true,
	dedupe_r = 350, dedupe_t = 2.5,
	mm_size = 700,
	hero = "npc_dota_hero_sven",
}

local FALLBACK_KUNKKA = {
	cat = "cleave",
	lbl = "x6_fow_lbl_cleave",
	glyph = "\u{f1bb}",
	r = 240, g = 195, b = 80,
	fow_only = true,
	dedupe_r = 350, dedupe_t = 2.5,
	mm_size = 700,
	hero = "npc_dota_hero_kunkka",
}

local ST = {
	markers = {},
	wards = {},
	watch_cp = {},
	watch_cp_count = 0,
	watch_ent = {},
	watch_ent_count = 0,
	destroy_map = {},
	destroy_count = 0,
	match_enemies = {},
	enemy_heroes = {},
	enemy_by_pid = {},
	has_match_enemies = false,
	last_net_ver = -1,
	last_orb_net_ver = -1,
	next_enemy_scan = 0,
	next_cp_prune = 0,
	next_ward_scan = 0,
	next_ward_ent_scan = 0,
	next_act_scan = 0,
	ward_state = {},
	act_state = {},
	orb_grew = {},
	voice_alerts = {},
	bounty_alert = nil,
	gank_names = nil,
	smoke_until = 0,
	ally_furion_tp = false,
	my_tp_active = false,
	my_tp_until = 0,
	my_tp_x = 0,
	my_tp_y = 0,
	my_blink_t = -10,
	my_blink_x = 0,
	my_blink_y = 0,
	ally_hist = {},
	next_hist_t = 0,
}

local font_bold = nil
local font_reg = nil
local font_fa = nil
local hero_icons = {}

local function ensure_fonts()
	if font_bold ~= nil then return end
	font_bold = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD)
	font_reg = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL)
	font_fa = Render.LoadFont("FontAwesomeEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 400)
end

local function get_hero_icon(unit_name)
	if type(unit_name) ~= "string" or unit_name == "" then return 0 end
	local cached = hero_icons[unit_name]
	if cached ~= nil and cached > 0 then return cached end
	local h = Render.LoadImage("panorama/images/heroes/icons/" .. unit_name .. "_png.vtex_c")
	if h ~= nil and h > 0 then
		hero_icons[unit_name] = h
		return h
	end
	return 0
end

local function get_now()
	if ctx.now > 0 then return ctx.now end
	return GameRules.GetGameTime()
end

local function sync_gates()
	M.watching_particles = ST.watch_cp_count > 0
	M.watching_entity_particles = ST.watch_ent_count > 0
	M.watching_destroy = ST.destroy_count > 0
end

local function clear_destroy_ref(m)
	if m.p_index ~= nil and ST.destroy_map[m.p_index] == m then
		ST.destroy_map[m.p_index] = nil
		ST.destroy_count = math.max(0, ST.destroy_count - 1)
	end
	m.p_index = nil
end

local function clear_all()
	for i = 1, #ST.markers do
		ST.markers[i] = nil
	end
	for i = 1, #ST.wards do
		ST.wards[i] = nil
	end
	ST.watch_cp = {}
	ST.watch_cp_count = 0
	ST.watch_ent = {}
	ST.watch_ent_count = 0
	ST.destroy_map = {}
	ST.destroy_count = 0
	ST.match_enemies = {}
	ST.enemy_heroes = {}
	ST.enemy_by_pid = {}
	ST.has_match_enemies = false
	ST.last_net_ver = -1
	ST.last_orb_net_ver = -1
	ST.next_enemy_scan = 0
	ST.next_cp_prune = 0
	ST.next_ward_scan = 0
	ST.next_act_scan = 0
	ST.ward_state = {}
	ST.deleted_wards = {}
	ST.ward_click = false
	ST.act_state = {}
	ST.orb_grew = {}
	ST.voice_alerts = {}
	ST.bounty_alert = nil
	ST.smoke_until = 0
	ST.ally_furion_tp = false
	ST.my_tp_active = false
	ST.my_tp_until = 0
	ST.my_tp_x = 0
	ST.my_tp_y = 0
	ST.my_blink_t = -10
	ST.my_blink_x = 0
	ST.my_blink_y = 0
	ST.ally_hist = {}
	ST.next_hist_t = 0
	sync_gates()
end

local function scan_match_enemies(now)
	ST.next_enemy_scan = now + 1.0
	ST.last_net_ver = net.version

	local map = ST.match_enemies
	for k in pairs(map) do
		map[k] = nil
	end
	for k in pairs(ST.enemy_by_pid) do
		ST.enemy_by_pid[k] = nil
	end
	local eheroes = ST.enemy_heroes
	local eh_n = 0

	local has = false
	local my_team = ctx.me_team

	local heroes = ctx.all_heroes
	for i = 1, #heroes do
		local h = heroes[i]
		if h ~= nil and Entity.IsEntity(h) and not ctx.is_mk_soldier(h) and not ctx.is_illusion(h) then
			local team = Entity.GetTeamNum(h)
			if my_team >= 2 and team ~= nil and team >= 2 and team ~= my_team then
				local uname = NPC.GetUnitName(h)
				if type(uname) == "string" and uname ~= "" then
					map[uname] = true
					has = true
					eh_n = eh_n + 1
					eheroes[eh_n] = h
					local pid = Hero.GetPlayerID(h)
					if pid ~= nil and pid >= 0 and pid ~= ctx.me_pid then
						ST.enemy_by_pid[pid] = { unit = uname, hero = h }
					end
				end
			end
		end
	end
	for i = eh_n + 1, #eheroes do eheroes[i] = nil end

	local players = Players.GetAll()
	for i = 1, #players do
		local p = players[i]
		if p ~= nil then
			local pid = Player.GetPlayerID(p)
			local h = Player.GetAssignedHero(p)
			local pt = Entity.GetTeamNum(p)
			if pid ~= nil and pid >= 0 and pid ~= ctx.me_pid
				and h ~= nil and Entity.IsEntity(h) and ctx.me ~= nil
				and not ctx.is_mk_soldier(h) and not ctx.is_illusion(h)
				and pt ~= nil and pt >= 2 and my_team >= 2 and pt ~= my_team
				and Entity.GetTeamNum(h) == pt and not Entity.IsSameTeam(h, ctx.me)
				and Hero.GetPlayerID(h) == pid then
				local uname = NPC.GetUnitName(h)
				if type(uname) == "string" and uname ~= "" then
					map[uname] = true
					has = true
					if ST.enemy_by_pid[pid] == nil then
						ST.enemy_by_pid[pid] = { unit = uname, hero = h }
					end
				end
			end
		end
	end

	for pid, st in pairs(ST.act_state) do
		local info = ST.enemy_by_pid[pid]
		if info == nil or info.unit ~= st.unit then
			ST.act_state[pid] = nil
		end
	end
	local alert = ST.bounty_alert
	if alert ~= nil and (ST.enemy_by_pid[alert.pid] == nil or ST.enemy_by_pid[alert.pid].unit ~= alert.unit) then
		ST.bounty_alert = nil
	end

	ST.has_match_enemies = has
end

local function resolve_hero_hint(spec, explicit_unit)
	if type(explicit_unit) == "string" and explicit_unit ~= "" then
		return explicit_unit
	end
	if spec.hero ~= nil then
		if ST.match_enemies[spec.hero] or (not ST.has_match_enemies and cfg.v.core.debug) then
			return spec.hero
		end
		return nil
	end
	if spec.heroes ~= nil then
		local match_u = nil
		local count = 0
		for i = 1, #spec.heroes do
			local u = spec.heroes[i]
			if ST.match_enemies[u] then
				match_u = u
				count = count + 1
				if count > 1 then return nil end
			end
		end
		if count == 1 then return match_u end
	end
	return nil
end

local function is_valid_pos(pos)
	if pos == nil then return false end
	local x, y = pos.x, pos.y
	if x == nil or y == nil then return false end
	if math.abs(x) < 1 and math.abs(y) < 1 then return false end
	if math.abs(x) > 20000 or math.abs(y) > 20000 then return false end
	return true
end

local function dist2d_sq(x1, y1, x2, y2)
	local dx = x1 - x2
	local dy = y1 - y2
	return dx * dx + dy * dy
end

local function near_ally(pos, radius, now)
	local r_sq = radius * radius
	if ctx.me ~= nil and ctx.me_alive then
		if dist2d_sq(ctx.me_x, ctx.me_y, pos.x, pos.y) <= r_sq then
			return true
		end
	end
	local allies = ctx.allies
	for i = 1, #allies do
		local a = allies[i]
		if a ~= nil and Entity.IsAlive(a) then
			local ax, ay = Entity.GetAbsOriginXYZ(a)
			if dist2d_sq(ax, ay, pos.x, pos.y) <= r_sq then
				return true
			end
		end
	end
	local ills = ctx.my_illusions
	if ills ~= nil then
		for i = 1, #ills do
			local il = ills[i]
			if il ~= nil and Entity.IsAlive(il) then
				local ix, iy = Entity.GetAbsOriginXYZ(il)
				if dist2d_sq(ix, iy, pos.x, pos.y) <= r_sq then
					return true
				end
			end
		end
	end
	local hist = ST.ally_hist
	local t = now or get_now()
	for i = 1, #hist do
		local h = hist[i]
		if (t - h.t) <= 0.85 and dist2d_sq(h.x, h.y, pos.x, pos.y) <= r_sq then
			return true
		end
	end
	return false
end

function M.on_order(data)
	local fc = cfg.v.fow
	if not fc.enabled or not fc.blinks or data == nil or data.ability == nil then return true end
	if data.npc ~= nil and ctx.me ~= nil and data.npc ~= ctx.me and not Entity.IsSameTeam(data.npc, ctx.me) then return true end
	local aname = Ability.GetName(data.ability)
	if type(aname) == "string" and aname:find("blink", 1, true) ~= nil then
		local src = data.npc or ctx.me
		if src ~= nil and Entity.IsEntity(src) then
			ST.my_blink_x, ST.my_blink_y = Entity.GetAbsOriginXYZ(src)
			ST.my_blink_t = get_now()
		end
	end
	return true
end

local function remove_marker(target)
	if target == nil then return end
	clear_destroy_ref(target)
	local markers = ST.markers
	local n = #markers
	for i = 1, n do
		if markers[i] == target then
			if i ~= n then
				markers[i] = markers[n]
			end
			markers[n] = nil
			break
		end
	end
	sync_gates()
end

local function commit_marker(spec, pos, p_index, explicit_hero)
	local fc = cfg.v.fow
	if not fc.enabled or not fc[spec.cat] then return nil end
	if not is_valid_pos(pos) then return nil end

	local now = get_now()
	if spec.skip_ally_r and near_ally(pos, spec.skip_ally_r, now) then
		return nil
	end
	if spec.check_my_blink and (now - ST.my_blink_t) <= 1.2 and dist2d_sq(ST.my_blink_x, ST.my_blink_y, pos.x, pos.y) <= 250000 then
		return nil
	end

	if spec.cat == "orbs" and FogOfWar.IsPointVisible(pos) then
		return nil
	end

	local solo_dbg = cfg.v.core.debug and not ST.has_match_enemies

	if not solo_dbg then
		if spec.fow_only and FogOfWar.IsPointVisible(pos) then
			return nil
		end
		if spec.check_my_tp and now <= ST.my_tp_until then
			if dist2d_sq(ST.my_tp_x, ST.my_tp_y, pos.x, pos.y) <= 360000 then
				return nil
			end
		end
		if spec.check_my_tp_dest and ST.my_tp_active and explicit_hero == nil then
			return nil
		end
		if spec.check_furion_enemy and (not ST.match_enemies["npc_dota_hero_furion"] or ST.ally_furion_tp) then
			return nil
		end
	end

	local z = (pos.z ~= 0) and pos.z or World.GetGroundZ(pos.x, pos.y)
	local wpos = Vector(pos.x, pos.y, z)
	local hero_unit = resolve_hero_hint(spec, explicit_hero)
	local ttl = spec.ttl or fc[spec.cat .. "_duration"] or 7
	if spec.on_smoke then
		ST.smoke_until = now + 45.0
	end
	local subcat = spec.subcat or spec.cat
	local dedupe_r_sq = spec.dedupe_r * spec.dedupe_r
	local markers = ST.markers

	for i = 1, #markers do
		local m = markers[i]
		if m.subcat == subcat and (now - m.created_t) <= spec.dedupe_t and dist2d_sq(m.x, m.y, pos.x, pos.y) <= dedupe_r_sq then
			m.lbl = spec.lbl
			m.glyph = spec.glyph
			m.r = spec.r
			m.g = spec.g
			m.b = spec.b
			m.x = pos.x
			m.y = pos.y
			m.z = z
			m.pos = wpos
			if not m.orb_ask then
				m.created_t = now
			end
			m.expire_t = now + ttl
			m.countdown_end = spec.countdown and (now + spec.countdown) or 0
			m.mm_size = spec.mm_size or 700
			m.orb_bar = (hero_unit == nil) and spec.orb_bar or nil
			m.orb_ask = (hero_unit == nil and spec.orb_bar ~= nil) or false
			if hero_unit ~= nil then
				m.hero_unit = hero_unit
				m.hero_icon = get_hero_icon(hero_unit)
			end
			clear_destroy_ref(m)
			if spec.track_destroy and p_index ~= nil then
				m.p_index = p_index
				ST.destroy_map[p_index] = m
				ST.destroy_count = ST.destroy_count + 1
				M.watching_destroy = true
			end
			return m
		end
	end

	local slot
	if #markers < MAX_MARKERS then
		slot = {}
		markers[#markers + 1] = slot
	else
		local oldest_idx = 1
		local oldest_t = markers[1].created_t
		for i = 2, #markers do
			if markers[i].created_t < oldest_t then
				oldest_t = markers[i].created_t
				oldest_idx = i
			end
		end
		slot = markers[oldest_idx]
		clear_destroy_ref(slot)
	end

	slot.cat = spec.cat
	slot.subcat = subcat
	slot.lbl = spec.lbl
	slot.glyph = spec.glyph
	slot.r = spec.r
	slot.g = spec.g
	slot.b = spec.b
	slot.x = pos.x
	slot.y = pos.y
	slot.z = z
	slot.pos = wpos
	slot.created_t = now
	slot.expire_t = now + ttl
	slot.countdown_end = spec.countdown and (now + spec.countdown) or 0
	slot.hero_unit = hero_unit
	slot.hero_icon = hero_unit and get_hero_icon(hero_unit) or 0
	slot.mm_size = spec.mm_size or 700
	slot.orb_bar = (hero_unit == nil) and spec.orb_bar or nil
	slot.orb_ask = (hero_unit == nil and spec.orb_bar ~= nil) or false
	slot.p_index = nil

	if spec.track_destroy and p_index ~= nil then
		slot.p_index = p_index
		ST.destroy_map[p_index] = slot
		ST.destroy_count = ST.destroy_count + 1
		M.watching_destroy = true
	end

	if cfg.v.core.debug then
		log.info("fow", {
			cat = subcat,
			lbl = spec.lbl,
			x = math.floor(pos.x),
			y = math.floor(pos.y),
			hero = hero_unit or "",
		})
	end

	return slot
end

local function extract_pname(data)
	local pname = data.name
	if type(pname) == "string" and pname ~= "" then
		return pname
	end
	local full = data.fullName
	if type(full) == "string" and full ~= "" then
		return full:match("([^/\\]+)%.vpcf$") or full
	end
	return nil
end

local function set_watch_cp(idx, rec)
	if ST.watch_cp[idx] == nil then
		ST.watch_cp_count = ST.watch_cp_count + 1
	end
	ST.watch_cp[idx] = rec
end

local function set_watch_ent(idx, rec)
	if ST.watch_ent[idx] == nil then
		ST.watch_ent_count = ST.watch_ent_count + 1
	end
	ST.watch_ent[idx] = rec
end

local function pop_watch_cp(idx)
	if ST.watch_cp[idx] ~= nil then
		ST.watch_cp[idx] = nil
		ST.watch_cp_count = math.max(0, ST.watch_cp_count - 1)
		sync_gates()
	end
end

local function pop_watch(idx)
	local had_cp = ST.watch_cp[idx] ~= nil
	local had_ent = ST.watch_ent[idx] ~= nil
	if had_cp then
		ST.watch_cp[idx] = nil
		ST.watch_cp_count = math.max(0, ST.watch_cp_count - 1)
	end
	if had_ent then
		ST.watch_ent[idx] = nil
		ST.watch_ent_count = math.max(0, ST.watch_ent_count - 1)
	end
	if had_cp or had_ent then
		sync_gates()
	end
end

local PNAME_CACHE = {}
local PNAME_CACHE_N = 0

local add_ward

function M.on_particle_create(data)
	local fc = cfg.v.fow
	if not fc.enabled or data == nil or data.index == nil then return end

	local pname = extract_pname(data)
	if pname == nil then return end

	-- FoW ward placement particle adapted from yadobivayu (1x6_ward_minimap.lua)
	if fc.wards and pname:find("hero_capture_icon_ward", 1, true) ~= nil then
		local now = get_now()
		local ent = data.entity
		if (ent == nil or not Entity.IsEntity(ent)) and data.entity_id ~= nil then
			ent = Entity.Get(data.entity_id)
		end
		if ent ~= nil and Entity.IsEntity(ent) then
			if ctx.me ~= nil and Entity.IsSameTeam(ent, ctx.me) then return end
			local epos = Entity.GetAbsOrigin(ent)
			if is_valid_pos(epos) then
				local kind = (NPC.GetUnitName(ent) == "npc_dota_sentry_wards") and "sen" or "obs"
				add_ward(kind, epos.x, epos.y, epos.z, nil, kind == "obs" and 360 or 480, kind == "obs" and 1600 or 1000, false, now)
				return
			end
		end
		local rec = { ward_fow = true, start_t = now, ent = ent, entity_id = data.entity_id }
		set_watch_cp(data.index, rec)
		set_watch_ent(data.index, rec)
		sync_gates()
		return
	end

	local spec = EXACT_PARTICLES[pname]
	if spec == nil then
		local cached = PNAME_CACHE[pname]
		if cached == false then
			return
		elseif cached ~= nil then
			if cached.cleave and not (fc.cleave and (data.entity == nil or data.attachType == Enum.ParticleAttachment.PATTACH_WORLDORIGIN)) then
				return
			end
			spec = cached.spec
		else
			local is_cleave = false
			if pname:find("spell_great_cleave", 1, true) ~= nil then
				spec = FALLBACK_SVEN
				is_cleave = true
			elseif pname:find("spell_tidebringer", 1, true) ~= nil then
				spec = FALLBACK_KUNKKA
				is_cleave = true
			elseif pname:find("teleport_", 1, true) ~= nil then
				if pname:find("_end", 1, true) ~= nil then
					spec = EXACT_PARTICLES.teleport_end
				elseif pname:find("_start", 1, true) ~= nil then
					spec = EXACT_PARTICLES.teleport_start
				end
			elseif pname:find("furion_teleport_start", 1, true) ~= nil then
				spec = EXACT_PARTICLES.furion_teleport_start
			elseif pname:find("furion_teleport", 1, true) ~= nil and pname:find("end_team", 1, true) == nil then
				spec = EXACT_PARTICLES.furion_teleport_fast
			elseif pname:find("effect_blink", 1, true) ~= nil
				or (pname:find("blink", 1, true) ~= nil and pname:find("_start", 1, true) ~= nil and pname:find("fall_2021", 1, true) == nil) then
				spec = EXACT_PARTICLES.blink_dagger_start
			end
			if PNAME_CACHE_N > 1024 then
				PNAME_CACHE = {}
				PNAME_CACHE_N = 0
			end
			PNAME_CACHE_N = PNAME_CACHE_N + 1
			if spec ~= nil then
				PNAME_CACHE[pname] = { spec = spec, cleave = is_cleave }
				if is_cleave and not (fc.cleave and (data.entity == nil or data.attachType == Enum.ParticleAttachment.PATTACH_WORLDORIGIN)) then
					return
				end
			else
				PNAME_CACHE[pname] = false
			end
		end
	end

	if spec == nil or not fc[spec.cat] then return end

	local now = get_now()
	local explicit_hero = nil
	local ent = data.entity
	if ent ~= nil and Entity.IsEntity(ent) then
		if Entity.IsHero(ent) and ctx.is_mk_soldier(ent) then return end
		local solo_dbg = cfg.v.core.debug and not ST.has_match_enemies
		if ctx.me ~= nil and not solo_dbg and Entity.IsSameTeam(ent, ctx.me) then
			return
		end
		if spec.cat == "tp" and Entity.IsHero(ent) then
			explicit_hero = NPC.GetUnitName(ent)
		end
		if spec.need_ent_cp then
			local epos = Entity.GetAbsOrigin(ent)
			if is_valid_pos(epos) then
				local m = commit_marker(spec, epos, data.index, explicit_hero)
				if spec.watch_cp3_caster and m ~= nil then
					set_watch_ent(data.index, { spec = spec, start_t = now, hero = explicit_hero, await_cp3_only = true, marker = m })
					sync_gates()
				end
				return
			end
		end
	end

	local rec = { spec = spec, start_t = now, hero = explicit_hero, await_cp3_only = false, marker = nil }
	set_watch_cp(data.index, rec)
	if spec.need_ent_cp then
		set_watch_ent(data.index, rec)
	end
	sync_gates()
end

function M.on_particle_update(data)
	if ST.watch_cp_count == 0 or data == nil then return end
	local rec = ST.watch_cp[data.index]
	if rec == nil then return end
	if rec.ward_fow then
		if data.controlPoint ~= 0 or not is_valid_pos(data.position) then return end
		local ent = rec.ent
		if (ent == nil or not Entity.IsEntity(ent)) and rec.entity_id ~= nil then
			ent = Entity.Get(rec.entity_id)
		end
		if ent ~= nil and Entity.IsEntity(ent) and ctx.me ~= nil and Entity.IsSameTeam(ent, ctx.me) then
			pop_watch(data.index)
			return
		end
		local kind = (ent ~= nil and Entity.IsEntity(ent) and NPC.GetUnitName(ent) == "npc_dota_sentry_wards") and "sen" or "obs"
		add_ward(kind, data.position.x, data.position.y, data.position.z, nil, kind == "obs" and 360 or 480, kind == "obs" and 1600 or 1000, false, get_now())
		pop_watch(data.index)
		return
	end
	local want_cp = rec.spec.cp_pos or 0
	if data.controlPoint ~= want_cp then return end
	pop_watch_cp(data.index)
	local m = commit_marker(rec.spec, data.position, data.index, rec.hero)
	if rec.spec.watch_cp3_caster and m ~= nil and rec.hero == nil then
		rec.await_cp3_only = true
		rec.marker = m
		set_watch_ent(data.index, rec)
		sync_gates()
	else
		pop_watch(data.index)
	end
end

function M.on_particle_update_entity(data)
	if ST.watch_ent_count == 0 or data == nil then return end
	local rec = ST.watch_ent[data.index]
	if rec == nil then return end

	local cp = data.controlPoint
	local ent = data.entity
	local solo_dbg = cfg.v.core.debug and not ST.has_match_enemies

	if rec.ward_fow then
		if ent ~= nil and Entity.IsEntity(ent) then
			if ctx.me ~= nil and Entity.IsSameTeam(ent, ctx.me) then
				pop_watch(data.index)
				return
			end
			local epos = Entity.GetAbsOrigin(ent)
			if is_valid_pos(epos) then
				local kind = (NPC.GetUnitName(ent) == "npc_dota_sentry_wards") and "sen" or "obs"
				add_ward(kind, epos.x, epos.y, epos.z, nil, kind == "obs" and 360 or 480, kind == "obs" and 1600 or 1000, false, get_now())
				pop_watch(data.index)
				return
			end
		end
		return
	end

	if ent ~= nil and Entity.IsEntity(ent) and Entity.IsHero(ent) and ctx.is_mk_soldier(ent) then
		if rec.marker ~= nil then remove_marker(rec.marker) end
		pop_watch(data.index)
		return
	end

	if cp == 3 and rec.spec.watch_cp3_caster then
		if ent ~= nil and Entity.IsEntity(ent) then
			if ctx.me ~= nil and not solo_dbg and Entity.IsSameTeam(ent, ctx.me) then
				remove_marker(rec.marker)
				pop_watch(data.index)
				return
			end
			if Entity.IsHero(ent) then
				local uname = NPC.GetUnitName(ent)
				rec.hero = uname
				if rec.marker ~= nil and type(uname) == "string" and uname ~= "" then
					rec.marker.hero_unit = uname
					rec.marker.hero_icon = get_hero_icon(uname)
				end
			end
		end
		if rec.await_cp3_only then
			pop_watch(data.index)
		end
		return
	end

	if rec.await_cp3_only then return end

	local is_pos_cp = (cp == 0) or (rec.spec.accept_cp1 and (cp == 1 or cp == 5))
	if not is_pos_cp then return end

	local pos = data.position
	local hero = rec.hero
	if ent ~= nil and Entity.IsEntity(ent) then
		local epos = Entity.GetAbsOrigin(ent)
		if is_valid_pos(epos) then
			pos = epos
		end
		if hero == nil and rec.spec.cat == "tp" and Entity.IsHero(ent) then
			hero = NPC.GetUnitName(ent)
		end
	end

	pop_watch_cp(data.index)
	local m = commit_marker(rec.spec, pos, data.index, hero)
	if rec.spec.watch_cp3_caster and m ~= nil and hero == nil then
		rec.await_cp3_only = true
		rec.marker = m
	else
		pop_watch(data.index)
	end
end

function M.on_particle_destroy(data)
	if ST.destroy_count == 0 or data == nil or data.index == nil then return end
	local m = ST.destroy_map[data.index]
	if m == nil then return end
	clear_destroy_ref(m)
	sync_gates()
	local now = get_now()
	if m.expire_t > now + 0.35 then
		m.expire_t = now + 0.35
	end
	m.countdown_end = 0
end

local function is_ward_suppressed(kind, x, y, now)
	local del = ST.deleted_wards
	if del == nil then return false end
	local i = 1
	while i <= #del do
		local d = del[i]
		if now >= d.until_t then
			del[i] = del[#del]
			del[#del] = nil
		elseif d.kind == kind and dist2d_sq(d.x, d.y, x, y) <= 48400 then
			return true
		else
			i = i + 1
		end
	end
	return false
end

add_ward = function(kind, x, y, z, hero_unit, ttl, radius, is_zone, now)
	if is_ward_suppressed(kind, x, y, now) then return end
	local wards = ST.wards
	for i = 1, #wards do
		local w = wards[i]
		if w.kind == kind and w.hero_unit == hero_unit and dist2d_sq(w.x, w.y, x, y) <= 40000 then
			return
		end
	end
	if #wards >= 16 then
		table.remove(wards, 1)
	end
	local wz = (z ~= nil and z ~= 0) and z or World.GetGroundZ(x, y)
	wards[#wards + 1] = {
		kind = kind,
		x = x,
		y = y,
		z = wz,
		pos = Vector(x, y, wz),
		expire_t = now + ttl,
		radius = radius or 0,
		is_zone = is_zone == true,
		hero_unit = hero_unit,
	}
end

local function check_charge(s, h, kind, name, now)
	local mod = NPC.GetModifier(h, name)
	local count = mod ~= nil and Modifier.GetStackCount(mod) or nil
	if count == nil or s.count == nil or (now - s.since) < 0.55 or count ~= s.count - 1 then
		if count == nil or s.count == nil then s.since = now end
		s.count = count
		s.pending = nil
		return
	end
	if s.pending == nil then
		s.pending = now
		local x, y, z = Entity.GetAbsOriginXYZ(h)
		local fwd = Entity.GetRotation(h):GetForward():Normalized():Scaled(320)
		s.x = x + fwd.x
		s.y = y + fwd.y
		s.z = z
	elseif (now - s.pending) >= 0.35 then
		s.count = count
		s.pending = nil
		add_ward(kind, s.x, s.y, s.z, NPC.GetUnitName(h), kind == "obs" and 360 or 480, kind == "sen" and 700 or 0, false, now)
	end
end

function M.on_key(data)
	if data == nil or data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end
	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP and ST.ward_click then
		ST.ward_click = false
		return false
	end
	local fc = cfg.v.fow
	if #ST.wards == 0 or not fc.enabled or not fc.wards or not ctx.in_game
		or data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN
		or not (Input.IsKeyDown(Enum.ButtonCode.KEY_LALT) or Input.IsKeyDown(Enum.ButtonCode.KEY_RALT))
		or Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME
		or Menu.Opened() or Input.IsInputCaptured() then
		return true
	end
	local mm = MiniMap.IsCursorOnMinimap()
	if (mm and not fc.minimap) or (not mm and not fc.world) then return true end
	local pos = mm and MiniMap.GetMousePosInWorld() or nil
	local x, y = Input.GetCursorPos()
	local now = get_now()
	local best, best_d = nil, mm and (750 * 750) or (20 * 20)
	for i = #ST.wards, 1, -1 do
		local w = ST.wards[i]
		if mm and pos ~= nil then
			local d = dist2d_sq(w.x, w.y, pos.x, pos.y)
			if d < best_d then
				best = i
				best_d = d
			end
		elseif not mm and x ~= nil and y ~= nil then
			if w.bx0 ~= nil and (now - (w.drawn_t or 0)) < 0.5
				and x >= w.bx0 and x <= w.bx1 and y >= w.by0 and y <= w.by1 then
				best = i
				best_d = 0
				break
			end
			local sp, vis = Render.WorldToScreen(w.pos)
			if vis then
				local d = dist2d_sq(x, y, sp.x, sp.y)
				if d < best_d then
					best = i
					best_d = d
				end
			end
		end
	end
	if best ~= nil then
		local rem_w = ST.wards[best]
		ST.deleted_wards = ST.deleted_wards or {}
		ST.deleted_wards[#ST.deleted_wards + 1] = {
			kind = rem_w.kind,
			x = rem_w.x,
			y = rem_w.y,
			until_t = now + 6.0,
		}
		table.remove(ST.wards, best)
		ST.ward_click = true
		return false
	end
	return true
end

local function update_wards(now)
	ST.next_ward_scan = now + 0.25
	local enemies = ST.enemy_heroes
	for i = 1, #enemies do
		local h = enemies[i]
		if h ~= nil and Entity.IsEntity(h) then
			local idx = Entity.GetIndex(h)
			if not Entity.IsAlive(h) or Entity.IsDormant(h) then
				ST.ward_state[idx] = nil
			else
				local st = ST.ward_state[idx]
				if st == nil or st.hero ~= h or (now - st.last_vis) > 0.50 then
					st = { hero = h, obs = {}, sen = {}, last_vis = now }
					ST.ward_state[idx] = st
				end
				st.last_vis = now
				check_charge(st.obs, h, "obs", "modifier_item_custom_observer_ward_charges", now)
				check_charge(st.sen, h, "sen", "modifier_item_custom_sentry_ward_charges", now)
			end
		end
	end

	local wards = ST.wards
	local wn = #wards
	if wn > 0 and ctx.me ~= nil and now >= ST.next_ward_ent_scan then
		ST.next_ward_ent_scan = now + 0.50
		local vis_units = NPCs.InRadius(Vector(ctx.me_x, ctx.me_y, ctx.me_z), 1600, ctx.me_team, Enum.TeamType.TEAM_ENEMY, true, true)
		if vis_units ~= nil then
			for j = 1, #vis_units do
				local u = vis_units[j]
				if u ~= nil and Entity.IsAlive(u) and NPC.IsWard(u) then
					local name = NPC.GetUnitName(u)
					local kind = name == "npc_dota_observer_wards" and "obs" or (name == "npc_dota_sentry_wards" and "sen" or nil)
					if kind ~= nil then
						local ux, uy, uz = Entity.GetAbsOriginXYZ(u)
						local closest, limit = nil, 280 * 280
						for k = 1, wn do
							local w = wards[k]
							if w.ent == u then
								closest = nil
								break
							end
							if w.ent == nil and w.kind == kind then
								local d = dist2d_sq(w.x, w.y, ux, uy)
								if d < limit then
									closest = w
									limit = d
								end
							end
						end
						if closest ~= nil then
							closest.ent = u
							closest.x, closest.y, closest.z = ux, uy, uz
							closest.pos = Vector(ux, uy, uz)
							local kmod = NPC.GetModifier(u, "modifier_kill")
							local die = kmod ~= nil and (Modifier.GetDieTime(kmod) or 0) or 0
							if die > now then
								closest.expire_t = die
							end
						end
					end
				end
			end
		end
	end
	local i = 1
	while i <= wn do
		local w = wards[i]
		local dead = w.ent ~= nil and (not Entity.IsEntity(w.ent) or not Entity.IsAlive(w.ent) or not NPC.IsWard(w.ent))
		if now >= w.expire_t or dead then
			wards[i] = wards[wn]
			wards[wn] = nil
			wn = wn - 1
		else
			i = i + 1
		end
	end
end

local function update_activity(c, now)
	ST.next_act_scan = now + 0.50
	ST.last_orb_net_ver = net.version
	local do_act = cfg.v.fow.activity
	if do_act or cfg.v.fow.orbs then
		local sp = net.data.spectator_points
		local nw = net.data.networth
		if type(sp) ~= "table" then
			ST.act_state = {}
			ST.orb_grew = {}
			ST.bounty_alert = nil
		else
			for pid, info in pairs(ST.enemy_by_pid) do
				local key = tostring(pid)
				local pnw = type(nw) == "table" and nw[key] or nil
				local elim = type(pnw) == "table" and (tonumber(pnw.place) or 0) > 0
				local h = info.hero
				local valid = h ~= nil and c.me ~= nil and Entity.IsEntity(h) and not Entity.IsSameTeam(h, c.me)
				local alive = valid and not elim and Entity.IsAlive(h)
				local hidden = valid and Entity.IsDormant(h)
				local pts = sp[key]
				local w = type(pts) == "table" and (tonumber(pts.white) or 0) or 0
				local wmax = type(pts) == "table" and (tonumber(pts.max_w) or 0) or 0
				local b = type(pts) == "table" and (tonumber(pts.blue) or 0) or 0
				local bmax = type(pts) == "table" and (tonumber(pts.max) or 0) or 0
				local p = type(pts) == "table" and (tonumber(pts.purple) or 0) or 0
				local pmax = type(pts) == "table" and (tonumber(pts.max_p) or 0) or 0

				local st = ST.act_state[pid]
				if not valid or elim or type(pts) ~= "table" or pts.blue == nil then
					ST.act_state[pid] = nil
					ST.orb_grew[pid] = nil
					if ST.bounty_alert ~= nil and ST.bounty_alert.pid == pid then
						ST.bounty_alert = nil
					end
				elseif st == nil then
					ST.act_state[pid] = {
						w = w, wmax = wmax, b = b, bmax = bmax, p = p, pmax = pmax,
						seeded = true,
						last_gain_t = now,
						last_vis_t = hidden and 0 or now,
						gank_alert = false,
						unit = info.unit,
					}
				else
					st.unit = info.unit or st.unit
					-- Fog orb owner attribution via spectator_points max growth adapted from yadobivayu (1x6_orb_tracker.lua)
					if wmax > (st.wmax or 0) or bmax > (st.bmax or 0) or pmax > (st.pmax or 0) then
						local og = ST.orb_grew[pid]
						if og == nil then
							og = {}
							ST.orb_grew[pid] = og
						end
						if wmax > (st.wmax or 0) then og[1] = now end
						if bmax > (st.bmax or 0) then og[2] = now end
						if pmax > (st.pmax or 0) then og[3] = now end
					end
					if do_act and alive then
						local dw = w - st.w
						local wrapped = b < st.b and (st.bmax or 0) > 0
						local db_eff = b >= st.b and (b - st.b) or (b + math.max(0, (st.bmax or 0) - st.b))
						if dw > 0 or db_eff > 0 or wrapped or p ~= st.p then
							st.last_gain_t = now
							st.gank_alert = false
							if st.seeded and hidden and alive then
								if db_eff >= 45 then
									ST.bounty_alert = { pid = pid, lbl = "x6_fow_alert_boss", unit = st.unit, until_t = now + 6.0 }
								elseif dw >= 15 and db_eff == 0 then
									ST.bounty_alert = { pid = pid, lbl = "x6_fow_alert_bounty", unit = st.unit, until_t = now + 6.0 }
								end
							end
						end
						if not hidden then
							st.last_vis_t = now
							st.gank_alert = false
						elseif alive and c.dota_time >= 60 and (now - st.last_gain_t) >= 14.0 and (now - st.last_vis_t) >= 10.0 then
							st.gank_alert = true
						else
							st.gank_alert = false
						end
					elseif do_act then
						st.gank_alert = false
					end
					st.w, st.wmax, st.b, st.bmax, st.p, st.pmax = w, wmax, b, bmax, p, pmax
				end
			end
		end
	end

	if cfg.v.fow.voice_radius then
		local alerts = ST.voice_alerts
		local vn = 0
		local vr = net.data.voice_radius
		if type(vr) == "table" and type(vr.config) == "table" and tonumber(vr.config.enabled) == 1
			and type(vr.me) == "table" and type(vr.me.players) == "table" then
			for _, pid_raw in pairs(vr.me.players) do
				local pid = tonumber(pid_raw)
				local info = pid and ST.enemy_by_pid[pid] or nil
				if info ~= nil then
					local h = info.hero
					local is_hidden = h ~= nil and c.me ~= nil and Entity.IsEntity(h) and not Entity.IsSameTeam(h, c.me)
						and (Entity.IsDormant(h) or NPC.HasState(h, Enum.ModifierState.MODIFIER_STATE_INVISIBLE))
					if is_hidden and info.unit ~= nil then
						vn = vn + 1
						alerts[vn] = info.unit
					end
				end
			end
		end
		for i = vn + 1, #alerts do alerts[i] = nil end
	else
		for i = 1, #ST.voice_alerts do ST.voice_alerts[i] = nil end
	end

	if cfg.v.fow.activity then
		local gank_names = nil
		local gank_n = 0
		for _, st in pairs(ST.act_state) do
			if st.gank_alert and st.unit ~= nil then
				gank_n = gank_n + 1
				local short = hero_display_name(st.unit)
				gank_names = gank_names == nil and short or (gank_names .. ", " .. short)
				if gank_n >= 2 then break end
			end
		end
		ST.gank_names = gank_names
	else
		ST.gank_names = nil
	end
end

function M.on_update(c)
	local fc = cfg.v.fow
	if not fc.enabled or not c.in_game or c.me == nil then
		if next(ST.ward_state) or next(ST.act_state) or ST.smoke_until > 0 or #ST.markers > 0 or #ST.wards > 0 or ST.watch_cp_count > 0 or ST.watch_ent_count > 0 then
			clear_all()
		end
		return
	end

	local now = c.now

	if fc.blinks and now >= ST.next_hist_t then
		ST.next_hist_t = now + 0.10
		local hist = ST.ally_hist
		for i = #hist, 1, -1 do
			if (now - hist[i].t) > 0.85 then
				table.remove(hist, i)
			end
		end
		if c.me ~= nil and c.me_alive then
			hist[#hist + 1] = { x = c.me_x, y = c.me_y, t = now }
		end
		local allies_h = c.allies
		for i = 1, #allies_h do
			local a = allies_h[i]
			if a ~= nil and Entity.IsAlive(a) then
				local ax, ay = Entity.GetAbsOriginXYZ(a)
				hist[#hist + 1] = { x = ax, y = ay, t = now }
			end
		end
	end

	local any_tp = false
	local ally_furion_tp = false
	if c.me ~= nil and c.me_alive then
		local is_mid_tp = NPC.HasModifier(c.me, "modifier_mid_teleport_cast")
		if is_mid_tp or NPC.HasModifier(c.me, "modifier_teleporting") then
			any_tp = true
			if is_mid_tp then
				ST.my_tp_until = now + 0.6
				ST.my_tp_x = c.me_x
				ST.my_tp_y = c.me_y
			end
		end
		if c.me_name == "npc_dota_hero_furion" and NPC.HasModifier(c.me, "modifier_furion_teleportation_custom") then
			ally_furion_tp = true
		end
	end
	if not any_tp or not ally_furion_tp then
		local allies = c.allies
		for i = 1, #allies do
			local a = allies[i]
			if a ~= nil and Entity.IsAlive(a) then
				local is_mid_tp = NPC.HasModifier(a, "modifier_mid_teleport_cast")
				if is_mid_tp or NPC.HasModifier(a, "modifier_teleporting") then
					any_tp = true
					if is_mid_tp then
						ST.my_tp_until = now + 0.6
						ST.my_tp_x, ST.my_tp_y = Entity.GetAbsOriginXYZ(a)
					end
				end
				if not ally_furion_tp and NPC.GetUnitName(a) == "npc_dota_hero_furion" and NPC.HasModifier(a, "modifier_furion_teleportation_custom") then
					ally_furion_tp = true
				end
			end
		end
	end
	ST.my_tp_active = any_tp
	ST.ally_furion_tp = ally_furion_tp

	if now >= ST.next_enemy_scan and (not ST.has_match_enemies or net.version ~= ST.last_net_ver
		or now >= ST.next_enemy_scan + 2.0) then
		scan_match_enemies(now)
	end

	if fc.wards and now >= ST.next_ward_scan then
		update_wards(now)
	elseif not fc.wards and (#ST.wards > 0 or next(ST.ward_state)) then
		ST.ward_state = {}
		for i = 1, #ST.wards do ST.wards[i] = nil end
	end

	if (fc.activity or fc.orbs or fc.voice_radius) and (now >= ST.next_act_scan or net.version ~= ST.last_orb_net_ver) then
		update_activity(c, now)
	end

	if (ST.watch_cp_count > 0 or ST.watch_ent_count > 0) and now >= ST.next_cp_prune then
		ST.next_cp_prune = now + 0.25
		local cp_cnt = 0
		for k, rec in pairs(ST.watch_cp) do
			if now > rec.start_t + 0.5 then
				ST.watch_cp[k] = nil
			else
				cp_cnt = cp_cnt + 1
			end
		end
		ST.watch_cp_count = cp_cnt

		local ent_cnt = 0
		for k, rec in pairs(ST.watch_ent) do
			if now > rec.start_t + 0.5 then
				ST.watch_ent[k] = nil
			else
				ent_cnt = ent_cnt + 1
			end
		end
		ST.watch_ent_count = ent_cnt
		sync_gates()
	end

	local markers = ST.markers
	local n = #markers
	if n > 0 then
		local i = 1
		while i <= n do
			local m = markers[i]
			if now >= m.expire_t then
				clear_destroy_ref(m)
				if i ~= n then
					markers[i] = markers[n]
				end
				markers[n] = nil
				n = n - 1
			elseif m.orb_ask and (now - m.created_t) >= 0.70 then
				-- Fog orb owner attribution adapted from yadobivayu (1x6_orb_tracker.lua)
				local ambig = false
				for j = 1, n do
					if j ~= i then
						local other = markers[j]
						if other.orb_bar == m.orb_bar and math.abs(other.created_t - m.created_t) < 0.85
							and dist2d_sq(other.x, other.y, m.x, m.y) > 90000 then
							ambig = true
							break
						end
					end
				end
				local owner = nil
				if not ambig then
					local found = nil
					for pid, info in pairs(ST.enemy_by_pid) do
						local og = ST.orb_grew[pid]
						local gt = og and og[m.orb_bar]
						local h = info.hero
						if gt ~= nil and h ~= nil and Entity.IsEntity(h)
							and gt >= m.created_t - 0.15 and gt <= m.created_t + 2.20 then
							local near_ok = Entity.IsDormant(h) or not Entity.IsAlive(h)
							if not near_ok then
								local hx, hy = Entity.GetAbsOriginXYZ(h)
								near_ok = dist2d_sq(hx, hy, m.x, m.y) <= 810000
							end
							if near_ok then
								if found ~= nil then
									found = nil
									break
								end
								found = info
							end
						end
					end
					owner = found
				end
				if owner ~= nil then
					m.orb_ask = false
					if cfg.v.core.debug then
						local eb_n, og_n, sp_n = 0, 0, 0
						for _ in pairs(ST.enemy_by_pid) do eb_n = eb_n + 1 end
						for _ in pairs(ST.orb_grew) do og_n = og_n + 1 end
						if type(net.data.spectator_points) == "table" then
							for _ in pairs(net.data.spectator_points) do sp_n = sp_n + 1 end
						end
						log.info("fow orb owner", { bar = m.orb_bar or 0, owner = owner.unit or "?", ambig = ambig, eb = eb_n, og = og_n, sp = sp_n })
					end
					if not Entity.IsAlive(owner.hero) then
						clear_destroy_ref(m)
						if i ~= n then
							markers[i] = markers[n]
						end
						markers[n] = nil
						n = n - 1
					else
						m.hero_unit = owner.unit
						m.hero_icon = get_hero_icon(owner.unit)
						i = i + 1
					end
				else
					if ambig or (now - m.created_t) > 2.20 then
						m.orb_ask = false
						if cfg.v.core.debug then
							local eb_n, og_n, sp_n = 0, 0, 0
							for _ in pairs(ST.enemy_by_pid) do eb_n = eb_n + 1 end
							for _ in pairs(ST.orb_grew) do og_n = og_n + 1 end
							if type(net.data.spectator_points) == "table" then
								for _ in pairs(net.data.spectator_points) do sp_n = sp_n + 1 end
							end
							log.info("fow orb owner", { bar = m.orb_bar or 0, owner = "none", ambig = ambig, eb = eb_n, og = og_n, sp = sp_n })
						end
					end
					i = i + 1
				end
			else
				i = i + 1
			end
		end
		M.watching_destroy = ST.destroy_count > 0
	end
end

local function fmt_mmss(sec)
	local s = math.max(0, math.ceil(sec))
	local m = math.floor(s / 60)
	return string.format("%d:%02d", m, s - m * 60)
end

local function draw_world_circle(wx, wy, wz, radius, col)
	local steps = 20
	local step_a = (math.pi * 2) / steps
	local prev_p, prev_vis = nil, false
	for i = 0, steps do
		local a = i * step_a
		local pt, vis = Render.WorldToScreen(Vector(wx + math.cos(a) * radius, wy + math.sin(a) * radius, wz))
		if i > 0 and vis and prev_vis then
			Render.Line(prev_p, pt, col, 1.5)
		end
		prev_p = pt
		prev_vis = vis
	end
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

local function draw_alert_pill(x, y, w, h, border_col, glyph, title, detail, accent_col)
	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), C.PILL_BG, 6, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(x, y), Vec2(x + w, y + h), border_col, 6, Enum.DrawFlags.RoundCornersAll, 1)
	Render.Text(font_fa, 11, glyph, Vec2(x + 8, y + 6), accent_col)
	Render.Text(font_bold, 11, title, Vec2(x + 24, y + 5), accent_col)
	local dsz = text_size(font_reg, 11, detail)
	Render.Text(font_reg, 11, detail, Vec2(x + w - dsz.x - 8, y + 5), C.WHITE)
end

local function draw_alerts_hud(fc, now)
	local has_smoke = fc.smoke and ST.smoke_until > now
	local has_voice = fc.voice_radius and #ST.voice_alerts > 0
	local has_bounty = fc.activity and ST.bounty_alert ~= nil and ST.bounty_alert.until_t > now
	local has_gank = fc.activity and ST.gank_names ~= nil
	if not has_smoke and not has_voice and not has_bounty and not has_gank then return end

	ensure_fonts()
	local screen = Render.ScreenSize()
	local w = 230
	local h = 23
	local x = math.floor(screen.x * 0.5 - w * 0.5)
	local y = math.max(120, math.floor(screen.y * 0.145))

	if has_smoke then
		draw_alert_pill(x, y, w, h, C.SMOKE_BD, "\u{f72e}", loc.t("x6_fow_alert_smoke"), string.format("%.0fs", ST.smoke_until - now), C.SMOKE_TX)
		y = y + h + 4
	end

	if has_voice then
		local hname = hero_display_name(ST.voice_alerts[1])
		if #ST.voice_alerts > 1 then
			hname = hname .. " +" .. tostring(#ST.voice_alerts - 1)
		end
		draw_alert_pill(x, y, w, h, C.VOICE_BD, "\u{f130}", loc.t("x6_fow_alert_voice"), hname, C.VOICE_TX)
		y = y + h + 4
	end

	if has_bounty then
		local hname = hero_display_name(ST.bounty_alert.unit)
		draw_alert_pill(x, y, w, h, C.BOUNTY_BD, "\u{f51e}", loc.t(ST.bounty_alert.lbl), hname, C.BOUNTY_TX)
		y = y + h + 4
	end

	if has_gank then
		draw_alert_pill(x, y, w, h, C.GANK_BD, "\u{f071}", loc.t("x6_fow_alert_gank"), ST.gank_names, C.GANK_TX)
	end
end

local C_WARD_BG = Color(14, 16, 20, 210)
local C_OBS_RING = Color(245, 205, 75, 110)
local C_OBS_MAIN = Color(245, 205, 75, 240)
local C_OBS_BD = Color(245, 205, 75, 180)
local C_SEN_RING = Color(85, 175, 255, 110)
local C_SEN_MAIN = Color(85, 175, 255, 240)
local C_SEN_BD = Color(85, 175, 255, 180)

function M.on_draw(c)
	local fc = cfg.v.fow
	if not fc.enabled or not c.in_game then return end
	local now = get_now()
	draw_alerts_hud(fc, now)

	local markers = ST.markers
	local n = #markers
	local wards = ST.wards
	local wn = #wards
	if n == 0 and wn == 0 then return end

	local draw_mm = fc.minimap
	local draw_world = fc.world
	if not draw_mm and not draw_world then return end

	if draw_world then
		ensure_fonts()
	end

	for i = 1, wn do
		local w = wards[i]
		local rem = w.expire_t - now
		if rem > 0 then
			local is_obs = w.kind == "obs"
			local r = is_obs and 245 or 85
			local g = is_obs and 205 or 175
			local b = is_obs and 75 or 255
			if draw_mm then
				MiniMap.DrawCircle(w.pos, r, g, b, 235, w.is_zone and 750 or 650)
			end
			if draw_world then
				if w.radius > 0 and not w.is_zone then
					draw_world_circle(w.x, w.y, w.z, w.radius, is_obs and C_OBS_RING or C_SEN_RING)
				end
				local sp, vis = Render.WorldToScreen(w.pos)
				if vis then
					local sx = math.floor(sp.x + 0.5)
					local sy = math.floor(sp.y + 0.5)
					local col = is_obs and C_OBS_MAIN or C_SEN_MAIN
					Render.Circle(Vec2(sx, sy), 9, col, 1.5, 0, 1.0, false, 16)
					local lbl = (w.is_zone and loc.t("x6_fow_lbl_ward_zone") or loc.t(is_obs and "x6_fow_lbl_obs" or "x6_fow_lbl_sen")) .. " " .. fmt_mmss(rem)
					local tsz = text_size(font_bold, 11, lbl)
					local bx = math.floor(sx - (tsz.x + 12) * 0.5)
					local by = sy - 26
					w.sx = sx
					w.sy = sy
					w.bx0 = bx
					w.by0 = by
					w.bx1 = bx + tsz.x + 12
					w.by1 = by + 18
					w.drawn_t = now
					Render.FilledRect(Vec2(bx, by), Vec2(bx + tsz.x + 12, by + 18), C_WARD_BG, 5, Enum.DrawFlags.RoundCornersAll)
					Render.Rect(Vec2(bx, by), Vec2(bx + tsz.x + 12, by + 18), is_obs and C_OBS_BD or C_SEN_BD, 5, Enum.DrawFlags.RoundCornersAll, 1)
					Render.Text(font_bold, 11, lbl, Vec2(bx + 6, by + 3), col)
				end
			end
		end
	end

	for i = 1, n do
		local m = markers[i]
		local rem = m.expire_t - now
		if rem > 0 then
			local fade = rem < 1.0 and rem or 1.0
			local alpha = math.floor(255 * fade)

			if draw_mm then
				if m.hero_unit ~= nil then
					MiniMap.DrawHeroIcon(m.hero_unit, m.pos, 255, 255, 255, alpha, 750)
					MiniMap.DrawCircle(m.pos, m.r, m.g, m.b, math.floor(alpha * 0.85), 850)
				else
					MiniMap.DrawCircle(m.pos, m.r, m.g, m.b, alpha, m.mm_size)
				end
			end

			if draw_world then
				local sp, vis = Render.WorldToScreen(m.pos)
				if vis then
					local sx = math.floor(sp.x + 0.5)
					local sy = math.floor(sp.y + 0.5)
					local accent = Color(m.r, m.g, m.b, alpha)
					Render.Circle(Vec2(sx, sy), 10, Color(m.r, m.g, m.b, math.floor(170 * fade)), 1.5, 0, 1.0, false, 20)
					Render.FilledCircle(Vec2(sx, sy), 3, accent, 0, 1.0, 12)

					local lbl_txt = loc.t(m.lbl)
					local t_txt
					local t_col
					if m.countdown_end > now then
						t_txt = string.format("%.1fs", m.countdown_end - now)
						t_col = accent
					else
						t_txt = string.format("%ds", math.max(0, math.floor(now - m.created_t)))
						t_col = Color(160, 165, 174, alpha)
					end

					local lsz = text_size(font_bold, 11, lbl_txt)
					local tsz = text_size(font_reg, 11, t_txt)

					local h = 22
					local r = 11
					local left_pad = m.hero_icon > 0 and 3 or 6
					local icon_w = m.hero_icon > 0 and 16 or 12
					local w = left_pad + icon_w + 5 + lsz.x + 6 + 1 + 6 + tsz.x + 8
					local x0 = math.floor(sx - w * 0.5 + 0.5)
					local y0 = sy - 32
					local cy = y0 + 11

					Render.FilledRect(Vec2(x0, y0), Vec2(x0 + w, y0 + h), Color(14, 16, 18, math.floor(195 * fade)), r, Enum.DrawFlags.RoundCornersAll)
					Render.Rect(Vec2(x0, y0), Vec2(x0 + w, y0 + h), Color(255, 255, 255, math.floor(38 * fade)), r, Enum.DrawFlags.RoundCornersAll, 1)

					local cur_x = x0 + left_pad
					if m.hero_icon > 0 then
						Render.Image(m.hero_icon, Vec2(cur_x, cy - 8), Vec2(16, 16), Color(255, 255, 255, alpha), 8, Enum.DrawFlags.RoundCornersAll, UV_ZERO, UV_ONE, 0)
					else
						local gsz = text_size(font_fa, 11, m.glyph)
						Render.Text(font_fa, 11, m.glyph, Vec2(cur_x + math.floor((icon_w - gsz.x) * 0.5), math.floor(cy - gsz.y * 0.5)), accent)
					end

					cur_x = cur_x + icon_w + 5
					Render.Text(font_bold, 11, lbl_txt, Vec2(cur_x, math.floor(cy - lsz.y * 0.5)), Color(240, 240, 242, alpha))

					cur_x = cur_x + lsz.x + 6
					Render.FilledRect(Vec2(cur_x, cy - 5), Vec2(cur_x + 1, cy + 5), Color(255, 255, 255, math.floor(46 * fade)), 0, Enum.DrawFlags.None)

					cur_x = cur_x + 7
					Render.Text(font_reg, 11, t_txt, Vec2(cur_x, math.floor(cy - tsz.y * 0.5)), t_col)
				end
			end
		end
	end
end

function M.on_game_end()
	clear_all()
	ST.next_ward_ent_scan = 0
	ST.gank_names = nil
	PNAME_CACHE = {}
	PNAME_CACHE_N = 0
	ts_cache = {}
	ts_count = 0
end

return M
