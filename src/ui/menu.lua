local cfg = use("core.cfg")

local M = {}

local HERO_SPECS = {
	{ id = "abaddon", title = "Abaddon", unit = "npc_dota_hero_abaddon" },
	{ id = "alchemist", title = "Alchemist", unit = "npc_dota_hero_alchemist" },
	{ id = "antimage", title = "Anti-Mage", unit = "npc_dota_hero_antimage" },
	{ id = "arc_warden", title = "Arc Warden", unit = "npc_dota_hero_arc_warden" },
	{ id = "axe", title = "Axe", unit = "npc_dota_hero_axe" },
	{ id = "bane", title = "Bane", unit = "npc_dota_hero_bane" },
	{ id = "bloodseeker", title = "Bloodseeker", unit = "npc_dota_hero_bloodseeker" },
	{ id = "bristleback", title = "Bristleback", unit = "npc_dota_hero_bristleback" },
	{ id = "broodmother", title = "Broodmother", unit = "npc_dota_hero_broodmother" },
	{ id = "centaur", title = "Centaur Warrunner", unit = "npc_dota_hero_centaur" },
	{ id = "crystal_maiden", title = "Crystal Maiden", unit = "npc_dota_hero_crystal_maiden" },
	{ id = "drow_ranger", title = "Drow Ranger", unit = "npc_dota_hero_drow_ranger" },
	{ id = "ember_spirit", title = "Ember Spirit", unit = "npc_dota_hero_ember_spirit" },
	{ id = "enigma", title = "Enigma", unit = "npc_dota_hero_enigma" },
	{ id = "hoodwink", title = "Hoodwink", unit = "npc_dota_hero_hoodwink" },
	{ id = "huskar", title = "Huskar", unit = "npc_dota_hero_huskar" },
	{ id = "invoker", title = "Invoker", unit = "npc_dota_hero_invoker" },
	{ id = "jakiro", title = "Jakiro", unit = "npc_dota_hero_jakiro" },
	{ id = "juggernaut", title = "Juggernaut", unit = "npc_dota_hero_juggernaut" },
	{ id = "kunkka", title = "Kunkka", unit = "npc_dota_hero_kunkka" },
	{ id = "legion_commander", title = "Legion Commander", unit = "npc_dota_hero_legion_commander" },
	{ id = "leshrac", title = "Leshrac", unit = "npc_dota_hero_leshrac" },
	{ id = "life_stealer", title = "Lifestealer", unit = "npc_dota_hero_life_stealer" },
	{ id = "lina", title = "Lina", unit = "npc_dota_hero_lina" },
	{ id = "marci", title = "Marci", unit = "npc_dota_hero_marci" },
	{ id = "mars", title = "Mars", unit = "npc_dota_hero_mars" },
	{ id = "monkey_king", title = "Monkey King", unit = "npc_dota_hero_monkey_king" },
	{ id = "morphling", title = "Morphling", unit = "npc_dota_hero_morphling" },
	{ id = "muerta", title = "Muerta", unit = "npc_dota_hero_muerta" },
	{ id = "furion", title = "Nature's Prophet", unit = "npc_dota_hero_furion" },
	{ id = "night_stalker", title = "Night Stalker", unit = "npc_dota_hero_night_stalker" },
	{ id = "nyx_assassin", title = "Nyx Assassin", unit = "npc_dota_hero_nyx_assassin" },
	{ id = "ogre_magi", title = "Ogre Magi", unit = "npc_dota_hero_ogre_magi" },
	{ id = "pangolier", title = "Pangolier", unit = "npc_dota_hero_pangolier" },
	{ id = "phantom_assassin", title = "Phantom Assassin", unit = "npc_dota_hero_phantom_assassin" },
	{ id = "primal_beast", title = "Primal Beast", unit = "npc_dota_hero_primal_beast" },
	{ id = "puck", title = "Puck", unit = "npc_dota_hero_puck" },
	{ id = "pudge", title = "Pudge", unit = "npc_dota_hero_pudge" },
	{ id = "queenofpain", title = "Queen of Pain", unit = "npc_dota_hero_queenofpain" },
	{ id = "razor", title = "Razor", unit = "npc_dota_hero_razor" },
	{ id = "sand_king", title = "Sand King", unit = "npc_dota_hero_sand_king" },
	{ id = "nevermore", title = "Shadow Fiend", unit = "npc_dota_hero_nevermore" },
	{ id = "skywrath_mage", title = "Skywrath Mage", unit = "npc_dota_hero_skywrath_mage" },
	{ id = "slark", title = "Slark", unit = "npc_dota_hero_slark" },
	{ id = "snapfire", title = "Snapfire", unit = "npc_dota_hero_snapfire" },
	{ id = "sniper", title = "Sniper", unit = "npc_dota_hero_sniper" },
	{ id = "sven", title = "Sven", unit = "npc_dota_hero_sven" },
	{ id = "templar_assassin", title = "Templar Assassin", unit = "npc_dota_hero_templar_assassin" },
	{ id = "terrorblade", title = "Terrorblade", unit = "npc_dota_hero_terrorblade" },
	{ id = "tinker", title = "Tinker", unit = "npc_dota_hero_tinker" },
	{ id = "troll_warlord", title = "Troll Warlord", unit = "npc_dota_hero_troll_warlord" },
	{ id = "void_spirit", title = "Void Spirit", unit = "npc_dota_hero_void_spirit" },
	{ id = "witch_doctor", title = "Witch Doctor", unit = "npc_dota_hero_witch_doctor" },
	{ id = "skeleton_king", title = "Wraith King", unit = "npc_dota_hero_skeleton_king" },
	{ id = "zuus", title = "Zeus", unit = "npc_dota_hero_zuus" },
	{ id = "universal", title = "Universal Combo", glyph = "\u{f0e7}" },
}

local refresh_callbacks = {}
local hero_tab = nil
local hero_page = nil
local w_hero_sel = nil
local w_aw_clone_farm = nil

function M.disable_aw_clone_farm()
	cfg.v.heroes.arc_warden.clone_farm = false
	if w_aw_clone_farm ~= nil then
		w_aw_clone_farm:Set(false)
	end
end
local hero_groups = {}
local hero_widgets = {}
local hero_binds = {}
local hero_unit_idx = {}
local universal_idx = 0
local shown_hero_idx = 0
local syncing_hero_sel = false

local function sync_bind_island(active_idx)
	for i = 1, #HERO_SPECS do
		local show = (active_idx ~= nil and i == active_idx)
		local bs = hero_binds[i]
		if bs ~= nil then
			for j = 1, #bs do
				bs[j]:ShowInBindIsland(show)
			end
		end
	end
end

local function apply_hero_view(idx)
	if idx == nil or idx < 1 then idx = 1 end
	if idx > #HERO_SPECS then idx = #HERO_SPECS end
	for i = 1, #HERO_SPECS do
		local vis = (i == idx)
		local gs = hero_groups[i]
		local ws = hero_widgets[i]
		if not vis then
			if ws ~= nil then
				for j = 1, #ws do
					ws[j]:Visible(false)
				end
			end
			if gs ~= nil then
				for j = 1, #gs do
					gs[j]:Visible(false)
					gs[j]:SearchHidden(true)
				end
			end
		else
			if gs ~= nil then
				for j = 1, #gs do
					gs[j]:Visible(true)
					gs[j]:SearchHidden(false)
				end
			end
			if ws ~= nil then
				for j = 1, #ws do
					ws[j]:Visible(true)
				end
			end
		end
	end
	shown_hero_idx = idx
	if hero_tab ~= nil then
		local spec = HERO_SPECS[idx]
		if spec.unit ~= nil then
			hero_tab:Image("panorama/images/heroes/icons/" .. spec.unit .. "_png.vtex_c")
		else
			hero_tab:Icon(spec.glyph or "\u{f0e7}")
		end
	end
end

function M.sync_hero(unit_name)
	if w_hero_sel == nil or type(unit_name) ~= "string" or unit_name == "" then return end
	local idx = hero_unit_idx[unit_name] or universal_idx
	if idx == nil or idx < 1 then return end
	syncing_hero_sel = true
	w_hero_sel:Set(idx - 1)
	syncing_hero_sel = false
	apply_hero_view(idx)
	sync_bind_island(idx)
	use("core.log").info("hero menu synced", { unit = unit_name, title = HERO_SPECS[idx].title })
end

function M.on_game_end()
	sync_bind_island(0)
end

local function add_refresh(fn)
	refresh_callbacks[#refresh_callbacks + 1] = fn
end

local function refresh_all()
	for i = 1, #refresh_callbacks do
		refresh_callbacks[i]()
	end
end

local function make_tab(section, name, glyph, image_path)
	local tab = Menu.Create("Scripts", section, name)
	if image_path then
		tab:Image(image_path)
	elseif glyph then
		tab:Icon(glyph)
	end
	return tab:Create("Settings")
end

local function h_switch(parent, tbl, pfx, field, loc_key, icon, tip_key, on_change)
	local w = cfg.switch(parent, tbl, field, pfx .. field, tbl[field], icon, nil, on_change)
	local loc = use("core.loc")
	loc.label(w, loc_key)
	if tip_key then loc.tip(w, tip_key) end
	return w
end

local function h_slider(parent, tbl, pfx, field, loc_key, min_v, max_v, fmt, icon)
	local w = cfg.slider(parent, tbl, field, pfx .. field, min_v, max_v, tbl[field], fmt, icon)
	use("core.loc").label(w, loc_key)
	return w
end

local hero_data = use("ui.menu_hero_abilities")
local HERO_ABILITIES = hero_data.HERO_ABILITIES
local CAMP_TIER_ITEMS = hero_data.CAMP_TIER_ITEMS
local CLONE_FARM_ITEMS = hero_data.CLONE_FARM_ITEMS

local function build_hero(v, page, spec)
	local loc = use("core.loc")
	local hud_toggles = use("ui.hud_toggles")
	local combat = use("heroes.combat_core")
	local tbl = v.heroes[spec.id]
	local pfx = "x6_" .. spec.id .. "_"
	local g_main = cfg.group(page, pfx .. "grp_main", Enum.GroupSide.Left, "x6_grp_hero_main")
	local g_opts = nil
	local groups = { g_main }
	local widgets = {}
	local binds = {}
	local function add_w(w)
		widgets[#widgets + 1] = w
		return w
	end
	local function get_opts()
		if g_opts == nil then
			g_opts = cfg.group(page, pfx .. "grp_opts", Enum.GroupSide.Right, "x6_grp_hero_opts")
			groups[#groups + 1] = g_opts
		end
		return g_opts
	end

	local deps = {}
	local item_deps = {}
	local clone_deps = {}
	local stance_deps = {}
	local function sync()
		local on = v.core.enabled and tbl.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
		local it_on = on and tbl.use_items
		for i = 1, #item_deps do item_deps[i]:Disabled(not it_on) end
		if #clone_deps > 0 then
			local cl_on = on and tbl.use_clone
			for i = 1, #clone_deps do clone_deps[i]:Disabled(not cl_on) end
		end
		if #stance_deps > 0 then
			local st_on = on and tbl.auto_switch
			for i = 1, #stance_deps do stance_deps[i]:Disabled(not st_on) end
		end
	end

	local w_en = add_w(cfg.switch(g_main, tbl, "enabled", pfx .. "enable", true, "\u{f011}", nil, sync))
	if spec.id == "arc_warden" then
		w_en:Unsafe(true)
	end
	loc.label(w_en, "x6_hero_enable")
	loc.tip(w_en, "x6_hero_enable_tip")

	local g_en = w_en:Gear(pfx .. "main_gear", "\u{f013}")
	loc.label(g_en, "x6_grp_hero_opts")
	local w_tm = cfg.combo(g_en, tbl, "target_mode", pfx .. "target_mode", { "x6_hero_tm_cursor", "x6_hero_tm_hero", "x6_hero_tm_hp" }, 0, "\u{f05b}")
	loc.label(w_tm, "x6_hero_target_mode")
	deps[#deps + 1] = w_tm
	local w_rng = cfg.slider(g_en, tbl, "range", pfx .. "range", 600, 2500, 1400, "%d", "\u{f1ce}")
	loc.label(w_rng, "x6_hero_range")
	deps[#deps + 1] = w_rng
	local w_orb = cfg.switch(g_en, tbl, "orbwalk", pfx .. "orbwalk", true, "\u{f54b}")
	loc.label(w_orb, "x6_hero_orbwalk")
	deps[#deps + 1] = w_orb
	deps[#deps + 1] = h_switch(g_en, tbl, pfx, "draw_target", "x6_hero_draw_target", "\u{f06e}", "x6_hero_draw_target_tip")

	local bind_suffix = (spec.id == "universal") and "Universal" or spec.title
	local w_key = add_w(cfg.bind(g_main, tbl, "key", pfx .. "key", Enum.ButtonCode.KEY_NONE, "\u{f11c}"))
	loc.label(w_key, "x6_hero_key")
	loc.tip(w_key, "x6_hero_key_tip")
	loc.bind_prop(w_key, "x6_hero_bind_name", false, bind_suffix)
	w_key:ShowInBindIsland(false)
	binds[#binds + 1] = w_key
	cfg.bind_codes(w_key, tbl, "key_code")
	deps[#deps + 1] = w_key

	if spec.id == "arc_warden" then
		local w_ckey = add_w(cfg.bind(g_main, tbl, "clone_key", pfx .. "clone_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}"))
		loc.label(w_ckey, "x6_aw_clone_key")
		loc.tip(w_ckey, "x6_aw_clone_key_tip")
		loc.bind_prop(w_ckey, "x6_aw_clone_bind_name", false, spec.title)
		w_ckey:ShowInBindIsland(false)
		binds[#binds + 1] = w_ckey
		cfg.bind_codes(w_ckey, tbl, "clone_key_code")
		clone_deps[#clone_deps + 1] = w_ckey
	end

	local w_items = add_w(cfg.switch(g_main, tbl, "use_items", pfx .. "use_items", true, "\u{f0b1}", nil, sync))
	loc.label(w_items, "x6_hero_items")
	deps[#deps + 1] = w_items
	local g_items = w_items:Gear(pfx .. "items_gear", "\u{f013}")
	loc.label(g_items, "x6_hero_items_gear")
	item_deps[#item_deps + 1] = h_switch(g_items, tbl, pfx, "use_blink", "x6_hero_use_blink", "\u{f0e7}", "x6_hero_use_blink_tip")
	item_deps[#item_deps + 1] = h_switch(g_items, tbl, pfx, "use_bkb", "x6_hero_use_bkb", "\u{f132}", "x6_hero_use_bkb_tip")
	deps[#deps + 1] = add_w(h_switch(g_main, tbl, pfx, "break_linken", "x6_hero_break_linken", "\u{f1ce}", "x6_hero_break_linken_tip"))

	local h_ab = HERO_ABILITIES[spec.id]
	if h_ab then
		local managed = {}
		if h_ab.map then
			for ab_name in pairs(h_ab.map) do
				managed[ab_name] = true
			end
		end
		local w_ms = add_w(cfg.multi_select(g_main, tbl, "spells", pfx .. "spells", h_ab.items, true, "x6_hero_spells_tip", function(ms_map)
			hud_toggles.sync_hero_from_ms(spec.id, ms_map)
		end))
		loc.label(w_ms, "x6_hero_spells")
		hud_toggles.register_hero_ms(spec.id, w_ms, h_ab.map)
		deps[#deps + 1] = w_ms
		if h_ab.legendaries then
			local g_leg = cfg.group(page, pfx .. "grp_leg", Enum.GroupSide.Left, "x6_grp_hero_leg")
			groups[#groups + 1] = g_leg
			for i = 1, #h_ab.legendaries do
				local leg = h_ab.legendaries[i]
				managed[leg.ab] = true
				tbl[leg.field] = leg.def
				local w_sw = add_w(h_switch(g_leg, tbl, pfx, leg.field, leg.key, "\u{f0e7}", leg.tip, function(on)
					hud_toggles.sync_hero_switch(spec.id, leg.ab, on)
				end))
				hud_toggles.register_hero_switch(spec.id, leg.ab, w_sw)
				deps[#deps + 1] = w_sw
			end
		end
		if h_ab.extra_managed then
			for i = 1, #h_ab.extra_managed do
				managed[h_ab.extra_managed[i]] = true
			end
		end
		if spec.unit ~= nil then
			combat.register_managed(spec.unit, managed)
		end
	end

	if spec.id == "queenofpain" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "blink_min_dist", "x6_qop_blink_min", 200, 750, "%d", "\u{f1ce}"))
		local w_scp_hp = add_w(h_slider(get_opts(), tbl, pfx, "scepter_max_hp", "x6_qop_scepter_hp", 10, 95, "%d%%", "\u{f004}"))
		loc.tip(w_scp_hp, "x6_qop_scepter_hp_tip")
		deps[#deps + 1] = w_scp_hp
	elseif spec.id == "arc_warden" then
		local og = get_opts()
		local w_uc = add_w(h_switch(og, tbl, pfx, "use_clone", "x6_aw_clone", "\u{f0c0}", nil, sync))
		w_uc:Unsafe(true)
		deps[#deps + 1] = w_uc
		local g_cl = w_uc:Gear(pfx .. "clone_gear", "\u{f013}")
		loc.label(g_cl, "x6_aw_clone_gear")
		local w_ctm = cfg.combo(g_cl, tbl, "clone_target_mode", pfx .. "clone_target_mode", { "x6_hero_tm_cursor", "x6_hero_tm_hero", "x6_hero_tm_hp" }, 0, "\u{f05b}")
		loc.label(w_ctm, "x6_hero_target_mode")
		clone_deps[#clone_deps + 1] = w_ctm
		local w_crng = cfg.slider(g_cl, tbl, "clone_range", pfx .. "clone_range", 600, 2500, 1400, "%d", "\u{f1ce}")
		loc.label(w_crng, "x6_hero_range")
		clone_deps[#clone_deps + 1] = w_crng
		local w_corb = cfg.switch(g_cl, tbl, "clone_orbwalk", pfx .. "clone_orbwalk", true, "\u{f54b}")
		loc.label(w_corb, "x6_hero_orbwalk")
		clone_deps[#clone_deps + 1] = w_corb
		clone_deps[#clone_deps + 1] = h_switch(g_cl, tbl, pfx, "clone_draw_target", "x6_hero_draw_target", "\u{f06e}", "x6_hero_draw_target_tip")
		local w_cm = add_w(cfg.combo(og, tbl, "clone_cast_mode", pfx .. "clone_cast_mode", { "x6_aw_clone_auto", "x6_aw_clone_key_only" }, 1, "\u{f05b}", "x6_aw_clone_mode_tip"))
		loc.label(w_cm, "x6_aw_clone_mode")
		clone_deps[#clone_deps + 1] = w_cm
		clone_deps[#clone_deps + 1] = add_w(h_switch(og, tbl, pfx, "clone_reunion", "x6_aw_clone_reunion", "\u{f074}"))
		local w_cf = add_w(h_switch(og, tbl, pfx, "clone_farm", "x6_aw_clone_farm", "\u{f1bb}", "x6_aw_clone_farm_tip"))
		w_cf:Unsafe(true)
		w_aw_clone_farm = w_cf
		clone_deps[#clone_deps + 1] = w_cf
		local g_cf = w_cf:Gear(pfx .. "clone_farm_gear", "\u{f013}")
		loc.label(g_cf, "x6_aw_clone_farm_gear")
		local w_cfk = cfg.bind(g_cf, tbl, "clone_farm_key", pfx .. "clone_farm_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}")
		loc.label(w_cfk, "x6_aw_clone_farm_key")
		loc.tip(w_cfk, "x6_aw_clone_farm_key_tip")
		w_cfk:ShowInBindIsland(false)
		cfg.bind_codes(w_cfk, tbl, "clone_farm_key_code")
		clone_deps[#clone_deps + 1] = w_cfk
		local w_cft = cfg.multi_select(g_cf, tbl, "clone_farm_tiers", pfx .. "clone_farm_tiers", CAMP_TIER_ITEMS, true, "x6_farm_tiers_tip")
		loc.label(w_cft, "x6_farm_tiers")
		clone_deps[#clone_deps + 1] = w_cft
		clone_deps[#clone_deps + 1] = h_switch(g_cf, tbl, pfx, "clone_farm_spells", "x6_aw_clone_farm_spells", "\u{f0d0}")
		local w_cff = h_switch(g_cf, tbl, pfx, "clone_farm_fight", "x6_aw_fight", "\u{f0e7}", "x6_aw_fight_tip")
		clone_deps[#clone_deps + 1] = w_cff
		local w_cfe = cfg.multi_select(g_cf, tbl, "clone_farm_enemies", pfx .. "clone_farm_enemies", use("features.utility").DRAFT_ITEMS, true, "x6_aw_fight_list_tip")
		loc.label(w_cfe, "x6_aw_fight_list")
		clone_deps[#clone_deps + 1] = w_cfe
		local w_cfi = h_switch(g_cf, tbl, pfx, "clone_farm_items", "x6_aw_clone_farm_items", "\u{f0b1}")
		clone_deps[#clone_deps + 1] = w_cfi
		local w_cfil = cfg.multi_select(g_cf, tbl, "clone_farm_item_list", pfx .. "clone_farm_item_list", CLONE_FARM_ITEMS, true, "x6_aw_clone_farm_item_list_tip")
		loc.label(w_cfil, "x6_aw_clone_farm_item_list")
		clone_deps[#clone_deps + 1] = w_cfil
		clone_deps[#clone_deps + 1] = h_switch(g_cf, tbl, pfx, "clone_farm_stack", "x6_aw_clone_farm_stack", "\u{f01e}")
		clone_deps[#clone_deps + 1] = h_slider(g_cf, tbl, pfx, "clone_farm_stack_sec", "x6_aw_clone_farm_stack_sec", 48, 57, "%d", "\u{f017}")
		clone_deps[#clone_deps + 1] = h_switch(g_cf, tbl, pfx, "clone_farm_defense", "x6_aw_clone_farm_defense", "\u{f3ed}")
		clone_deps[#clone_deps + 1] = h_switch(g_cf, tbl, pfx, "clone_farm_bounty", "x6_aw_clone_farm_bounty", "\u{f51e}")
		local w_sp = add_w(cfg.combo(og, tbl, "clone_spawn_mode", pfx .. "clone_spawn_mode", { "x6_aw_spawn_self", "x6_aw_spawn_enemy", "x6_aw_spawn_cursor" }, 1, "\u{f24d}"))
		loc.label(w_sp, "x6_aw_clone_spawn")
		deps[#deps + 1] = w_sp
		local w_fx = add_w(cfg.combo(og, tbl, "flux_leg_mode", pfx .. "flux_leg_mode", { "x6_aw_flux_auto", "x6_aw_flux_ground", "x6_aw_flux_self" }, 0, "\u{f0e7}"))
		loc.label(w_fx, "x6_aw_flux_leg_mode")
		deps[#deps + 1] = w_fx
		deps[#deps + 1] = add_w(h_slider(og, tbl, pfx, "cascade_min_stacks", "x6_aw_cascade_stacks", 1, 12, "%d", "\u{f0cb}"))
	elseif spec.id == "furion" then
		local og = get_opts()
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "use_tp", "x6_np_tp", "\u{f135}", "x6_np_tp_tip"))
		local w_mt = add_w(h_switch(og, tbl, pfx, "micro_treants", "x6_np_treants", "\u{f0c0}"))
		w_mt:Unsafe(true)
		deps[#deps + 1] = w_mt
		local w_tf = add_w(h_switch(og, tbl, pfx, "treant_farm", "x6_np_treant_farm", "\u{f1bb}", "x6_np_treant_farm_tip"))
		w_tf:Unsafe(true)
		deps[#deps + 1] = w_tf
		local g_tf = w_tf:Gear(pfx .. "treant_farm_gear", "\u{f013}")
		loc.label(g_tf, "x6_np_treant_farm_gear")
		local w_tfm = cfg.combo(g_tf, tbl, "treant_farm_mode", pfx .. "treant_farm_mode", { "x6_farm_mode_pack", "x6_farm_mode_split" }, 0, "\u{f074}")
		loc.label(w_tfm, "x6_farm_mode")
		deps[#deps + 1] = w_tfm
		local w_tfr = h_slider(g_tf, tbl, pfx, "treant_farm_range", "x6_farm_range", 1200, 6000, "%d", "\u{f1ce}")
		deps[#deps + 1] = w_tfr
		local w_tft = cfg.multi_select(g_tf, tbl, "treant_farm_tiers", pfx .. "treant_farm_tiers", CAMP_TIER_ITEMS, true, "x6_farm_tiers_tip")
		loc.label(w_tft, "x6_farm_tiers")
		deps[#deps + 1] = w_tft
	elseif spec.id == "enigma" then
		local og = get_opts()
		deps[#deps + 1] = add_w(h_slider(og, tbl, pfx, "q_leg_stacks", "x6_en_q_leg_stacks", 1, 12, "%d", "\u{f0e7}", "x6_en_q_leg_stacks_tip"))
		local w_me = add_w(h_switch(og, tbl, pfx, "micro_eidolons", "x6_en_micro", "\u{f0c0}"))
		w_me:Unsafe(true)
		deps[#deps + 1] = w_me
		local w_ef = add_w(h_switch(og, tbl, pfx, "eidolon_farm", "x6_en_eidolon_farm", "\u{f1bb}", "x6_en_eidolon_farm_tip"))
		w_ef:Unsafe(true)
		deps[#deps + 1] = w_ef
		local g_ef = w_ef:Gear(pfx .. "eidolon_farm_gear", "\u{f013}")
		loc.label(g_ef, "x6_en_eidolon_farm_gear")
		local w_efm = cfg.combo(g_ef, tbl, "eidolon_farm_mode", pfx .. "eidolon_farm_mode", { "x6_farm_mode_pack", "x6_farm_mode_split" }, 0, "\u{f074}")
		loc.label(w_efm, "x6_farm_mode")
		deps[#deps + 1] = w_efm
		local w_efr = h_slider(g_ef, tbl, pfx, "eidolon_farm_range", "x6_farm_range", 1200, 6000, "%d", "\u{f1ce}")
		deps[#deps + 1] = w_efr
		local w_eft = cfg.multi_select(g_ef, tbl, "eidolon_farm_tiers", pfx .. "eidolon_farm_tiers", CAMP_TIER_ITEMS, true, "x6_farm_tiers_tip")
		loc.label(w_eft, "x6_farm_tiers")
		deps[#deps + 1] = w_eft
		deps[#deps + 1] = h_switch(g_ef, tbl, pfx, "eidolon_kiting", "x6_en_eidolon_kiting", "\u{f132}", "x6_en_eidolon_kiting_tip")
	elseif spec.id == "razor" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "keep_link", "x6_rz_keep_link", "\u{f554}"))
	elseif spec.id == "tinker" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "rearm_mana_pct", "x6_tk_rearm_mana", 5, 60, "%d%%", "\u{f043}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "safe_rearm", "x6_tk_safe_rearm", "\u{f132}", "x6_tk_safe_rearm_tip"))
	elseif spec.id == "zuus" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_ks_ult", "x6_zu_ks_ult", "\u{f0e7}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "jump_max_dist", "x6_zu_jump_dist", 250, 800, "%d", "\u{f1ce}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "wrath_max_hp", "x6_zu_wrath_hp", 20, 100, "%d%%", "\u{f004}"))
	elseif spec.id == "lina" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_ks_ult", "x6_ln_ks_ult", "\u{f0e7}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "lsa_banish", "x6_ln_lsa_banish", "\u{f017}", "x6_ln_lsa_banish_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "laguna_max_hp", "x6_ln_laguna_hp", 20, 100, "%d%%", "\u{f004}"))
	elseif spec.id == "skywrath_mage" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "flare_only_cc", "x6_sky_flare_cc", "\u{f0c1}", "x6_sky_flare_cc_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "scepter_hp", "x6_sky_scepter_hp", 20, 100, "%d%%", "\u{f132}"))
	elseif spec.id == "leshrac" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_nova_off", "x6_ls_nova_off", "\u{f011}", "x6_ls_nova_off_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "nova_min_mana", "x6_ls_nova_mana", 5, 50, "%d%%", "\u{f043}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "scepter_hp", "x6_ls_scepter_hp", 20, 100, "%d%%", "\u{f132}"))
	elseif spec.id == "monkey_king" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "q_wait_jingu", "x6_mk_q_jingu", "\u{f017}", "x6_mk_q_jingu_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "ult_min_hp", "x6_mk_ult_hp", 10, 80, "%d%%", "\u{f004}"))
	elseif spec.id == "phantom_assassin" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "blur_hp", "x6_pa_blur_hp", 20, 100, "%d%%", "\u{f132}"))
	elseif spec.id == "drow_ranger" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_frost", "x6_dr_auto_frost", "\u{f2dc}", "x6_dr_auto_frost_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "glacier_dist", "x6_dr_glacier_dist", 250, 900, "%d", "\u{f1ce}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "multishot_min_dist", "x6_dr_multi_min", 0, 700, "%d", "\u{f1ce}"))
	elseif spec.id == "slark" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "pounce_turn", "x6_sl_pounce_turn", "\u{f05b}", "x6_sl_pounce_turn_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "ult_hp", "x6_sl_ult_hp", 15, 75, "%d%%", "\u{f132}"))
	elseif spec.id == "bloodseeker" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "rage_min_hp", "x6_bs_rage_hp", 10, 60, "%d%%", "\u{f004}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_mist_off", "x6_bs_mist_off", "\u{f011}", "x6_bs_mist_off_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "mist_min_hp", "x6_bs_mist_hp", 15, 70, "%d%%", "\u{f004}"))
	elseif spec.id == "pudge" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "hook_check_block", "x6_pd_hook_block", "\u{f0c0}", "x6_pd_hook_block_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_rot_off", "x6_pd_rot_off", "\u{f011}", "x6_pd_rot_off_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "rot_min_hp", "x6_pd_rot_hp", 5, 60, "%d%%", "\u{f004}"))
	elseif spec.id == "legion_commander" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "q_before_duel", "x6_lc_q_before", "\u{f0e7}", "x6_lc_q_before_tip"))
	elseif spec.id == "kunkka" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "x_combo", "x6_kk_x_combo", "\u{f017}", "x6_kk_x_combo_tip"))
	elseif spec.id == "muerta" then
		local w_mhp = add_w(h_slider(get_opts(), tbl, pfx, "ult_hp", "x6_mu_ult_hp", 20, 100, "%d%%", "\u{f004}"))
		loc.tip(w_mhp, "x6_mu_ult_hp_tip")
		deps[#deps + 1] = w_mhp
	elseif spec.id == "hoodwink" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "w_only_near_tree", "x6_hw_w_tree", "\u{f1bb}", "x6_hw_w_tree_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "ult_only_cc", "x6_hw_ult_cc", "\u{f0c1}", "x6_hw_ult_cc_tip"))
	elseif spec.id == "ember_spirit" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "use_remnant_combo", "x6_em_rem_combo", "\u{f06d}", "x6_em_rem_combo_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "remnant_reserve", "x6_em_rem_res", 0, 4, "%d", "\u{f132}"))
	elseif spec.id == "puck" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_jaunt", "x6_pk_jaunt", "\u{f0e7}", "x6_pk_jaunt_tip"))
	elseif spec.id == "nevermore" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "raze_turn", "x6_sf_raze_turn", "\u{f05b}", "x6_sf_raze_turn_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "requiem_banish", "x6_sf_req_banish", "\u{f017}", "x6_sf_req_banish_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "eul_requiem", "x6_sf_eul_req", "\u{f72e}", "x6_sf_eul_req_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "requiem_on_cc", "x6_sf_req_cc", "\u{f0c1}"))
	elseif spec.id == "morphling" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_shift_str", "x6_mp_auto_str", "\u{f132}", "x6_mp_auto_str_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "shift_hp_pct", "x6_mp_str_hp", 15, 65, "%d%%", "\u{f004}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "shift_min_hp", "x6_h_mp_min_hp", 200, 1200, "%d HP", "\u{f004}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "wave_aggro", "x6_mp_wave_aggro", "\u{f061}", "x6_mp_wave_aggro_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "attr_leg_stacks", "x6_mp_attr_stacks", 1, 12, "%d", "\u{f0e7}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_exit_morph", "x6_mp_exit_morph", "\u{f08b}", "x6_mp_exit_morph_tip"))
	elseif spec.id == "invoker" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_invoke", "x6_inv_auto_inv", "\u{f0d0}", "x6_inv_auto_inv_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "tornado_open", "x6_inv_torn_open", "\u{f72e}", "x6_inv_torn_open_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "use_leg_book", "x6_inv_leg_book", "\u{f02d}", "x6_inv_leg_book_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_orbs", "x6_h_inv_orbs", "\u{f06e}", "x6_h_inv_orbs_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "orb_quas_hp", "x6_h_inv_quas_hp", 20, 95, "%d%%", "\u{f004}"))
	elseif spec.id == "antimage" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_ks_ult", "x6_am_ks_ult", "\u{f0e7}", "x6_am_ks_ult_tip"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "ult_only_kill", "x6_am_only_kill", "\u{f05b}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "blink_min_dist", "x6_am_blink_min", 150, 750, "%d", "\u{f1ce}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "counter_hp", "x6_am_counter_hp", 20, 100, "%d%%", "\u{f132}"))
	elseif spec.id == "juggernaut" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "ward_hp", "x6_jg_ward_hp", 20, 100, "%d%%", "\u{f004}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "ult_min_hp", "x6_jg_ult_hp", 5, 70, "%d%%", "\u{f004}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "fury_defensive", "x6_jg_fury_def", "\u{f132}", "x6_jg_fury_def_tip"))
	elseif spec.id == "primal_beast" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "uproar_stacks", "x6_pb_uproar_st", 1, 5, "%d", "\u{f0cb}"))
	elseif spec.id == "crystal_maiden" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "ult_after_w", "x6_cm_ult_w", "\u{f0c1}", "x6_cm_ult_w_tip"))
	elseif spec.id == "nyx_assassin" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "vendetta_hit_first", "x6_nx_vend_first", "\u{f06e}", "x6_nx_vend_first_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "carapace_hp", "x6_nx_cara_hp", 20, 100, "%d%%", "\u{f132}"))
	elseif spec.id == "huskar" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_spear", "x6_hs_auto_spear", "\u{f06d}", "x6_hs_auto_spear_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "spear_min_hp", "x6_hs_spear_hp", 5, 50, "%d%%", "\u{f004}"))
	elseif spec.id == "mars" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "spear_after_arena", "x6_mr_spear_arena", "\u{f017}", "x6_mr_spear_arena_tip"))
	elseif spec.id == "void_spirit" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "step_reserve", "x6_vs_step_res", 0, 2, "%d", "\u{f132}"))
	elseif spec.id == "alchemist" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_throw_concoction", "x6_al_auto_throw", "\u{f132}", "x6_al_auto_throw_tip"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "brew_throw_rem", "x6_al_brew_rem", 0.8, 3.5, "%.1f s", "\u{f017}"))
	elseif spec.id == "life_stealer" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "rage_hp", "x6_naix_rage_hp", 20, 100, "%d%%", "\u{f132}"))
	elseif spec.id == "skeleton_king" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "min_skel_charges", "x6_wk_min_skel", 1, 8, "%d", "\u{f0cb}"))
	elseif spec.id == "pangolier" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "ult_only_cc", "x6_pg_ult_cc", "\u{f0c1}"))
	elseif spec.id == "ogre_magi" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "shield_hp", "x6_om_shield_hp", 20, 100, "%d%%", "\u{f132}"))
	elseif spec.id == "abaddon" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "ult_hp", "x6_ab_ult_hp", 10, 60, "%d%%", "\u{f132}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "coil_min_hp", "x6_ab_coil_hp", 10, 60, "%d%%", "\u{f004}"))
	elseif spec.id == "jakiro" then
		local og = get_opts()
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "auto_liquid", "x6_jk_auto_liq", "\u{f06d}"))
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "ult_only_cc", "x6_jk_ult_cc", "\u{f0c1}"))
		local w_sw = add_w(h_switch(og, tbl, pfx, "auto_switch", "x6_jk_auto_switch", "\u{f074}", "x6_jk_auto_switch_tip", function(val)
			hud_toggles.sync_hero_switch("jakiro", "jakiro_innate_custom", val)
			sync()
		end))
		hud_toggles.register_hero_switch("jakiro", "jakiro_innate_custom", w_sw)
		deps[#deps + 1] = w_sw
		local jk_st = { "x6_jk_st_cur", "x6_jk_st_fire", "x6_jk_st_ice", "x6_jk_st_alt" }
		local w_qs = add_w(cfg.combo(og, tbl, "q_stance", pfx .. "q_stance", jk_st, tbl.q_stance, "\u{f06d}"))
		loc.label(w_qs, "x6_jk_q_stance")
		stance_deps[#stance_deps + 1] = w_qs
		local w_ws = add_w(cfg.combo(og, tbl, "w_stance", pfx .. "w_stance", jk_st, tbl.w_stance, "\u{f2dc}"))
		loc.label(w_ws, "x6_jk_w_stance")
		stance_deps[#stance_deps + 1] = w_ws
		local w_es = add_w(cfg.combo(og, tbl, "e_stance", pfx .. "e_stance", jk_st, tbl.e_stance, "\u{f0e7}"))
		loc.label(w_es, "x6_jk_e_stance")
		stance_deps[#stance_deps + 1] = w_es
		local w_rs = add_w(cfg.combo(og, tbl, "r_stance", pfx .. "r_stance", jk_st, tbl.r_stance, "\u{f06d}"))
		loc.label(w_rs, "x6_jk_r_stance")
		stance_deps[#stance_deps + 1] = w_rs
	elseif spec.id == "centaur" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "edge_min_hp", "x6_ct_edge_hp", 10, 60, "%d%%", "\u{f004}"))
	elseif spec.id == "bane" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "use_nightmare_combo", "x6_bn_nm_combo", "\u{f186}"))
	elseif spec.id == "sniper" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_ks_ult", "x6_sn_ks_ult", "\u{f0e7}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "grenade_dist", "x6_sn_gren_dist", 200, 750, "%d", "\u{f1ce}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "ult_max_hp", "x6_sn_ult_hp", 20, 100, "%d%%", "\u{f004}"))
	elseif spec.id == "troll_warlord" then
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "ult_hp", "x6_tw_ult_hp", 15, 70, "%d%%", "\u{f132}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_stance", "x6_tw_auto_stance", "\u{f074}"))
	elseif spec.id == "axe" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_ks_ult", "x6_ax_ks_ult", "\u{f0e7}"))
	elseif spec.id == "witch_doctor" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_voodoo_off", "x6_wd_voodoo_off", "\u{f011}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "voodoo_min_mana", "x6_wd_voodoo_mana", 5, 50, "%d%%", "\u{f043}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "shard_hp", "x6_wd_shard_hp", 20, 90, "%d%%", "\u{f132}"))
	elseif spec.id == "terrorblade" then
		local og = get_opts()
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "auto_sunder_save", "x6_tb_auto_save", "\u{f132}"))
		deps[#deps + 1] = add_w(h_slider(og, tbl, pfx, "sunder_hp", "x6_tb_sunder_hp", 10, 55, "%d%%", "\u{f004}"))
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "micro_illusions", "x6_tb_micro", "\u{f0c0}"))
		local w_if = add_w(h_switch(og, tbl, pfx, "illusion_farm", "x6_tb_illu_farm", "\u{f1bb}", "x6_tb_illu_farm_tip"))
		deps[#deps + 1] = w_if
		local g_if = w_if:Gear(pfx .. "illu_farm_gear", "\u{f013}")
		loc.label(g_if, "x6_tb_illu_farm_gear")
		local w_ifm = cfg.combo(g_if, tbl, "illusion_farm_mode", pfx .. "illu_farm_mode", { "x6_farm_mode_pack", "x6_farm_mode_split" }, 1, "\u{f074}")
		loc.label(w_ifm, "x6_farm_mode")
		deps[#deps + 1] = w_ifm
		deps[#deps + 1] = h_slider(g_if, tbl, pfx, "illusion_farm_range", "x6_farm_range", 1200, 6000, "%d", "\u{f1ce}")
		local w_ift = cfg.multi_select(g_if, tbl, "illusion_farm_tiers", pfx .. "illu_farm_tiers", CAMP_TIER_ITEMS, true, "x6_farm_tiers_tip")
		loc.label(w_ift, "x6_farm_tiers")
		deps[#deps + 1] = w_ift
	elseif spec.id == "broodmother" then
		local og = get_opts()
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "micro_spiders", "x6_bm_micro", "\u{f0c0}"))
		local w_sf = add_w(h_switch(og, tbl, pfx, "spider_farm", "x6_bm_sp_farm", "\u{f1bb}", "x6_bm_sp_farm_tip"))
		deps[#deps + 1] = w_sf
		local g_sf = w_sf:Gear(pfx .. "sp_farm_gear", "\u{f013}")
		loc.label(g_sf, "x6_bm_sp_farm_gear")
		local w_sfm = cfg.combo(g_sf, tbl, "spider_farm_mode", pfx .. "sp_farm_mode", { "x6_farm_mode_pack", "x6_farm_mode_split" }, 0, "\u{f074}")
		loc.label(w_sfm, "x6_farm_mode")
		deps[#deps + 1] = w_sfm
		deps[#deps + 1] = h_slider(g_sf, tbl, pfx, "spider_farm_range", "x6_farm_range", 1200, 6000, "%d", "\u{f1ce}")
		local w_sft = cfg.multi_select(g_sf, tbl, "spider_farm_tiers", pfx .. "sp_farm_tiers", CAMP_TIER_ITEMS, true, "x6_farm_tiers_tip")
		loc.label(w_sft, "x6_farm_tiers")
		deps[#deps + 1] = w_sft
	elseif spec.id == "snapfire" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "ult_only_cc", "x6_snf_ult_cc", "\u{f0c1}"))
	elseif spec.id == "sand_king" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "ult_only_cc", "x6_sk_ult_cc", "\u{f0c1}"))
	elseif spec.id == "universal" then
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "use_spells", "x6_uni_spells", "\u{f0d0}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "skip_ult", "x6_uni_skip_ult", "\u{f05e}", "x6_uni_skip_ult_tip"))
	end

	add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
	return groups, widgets, binds
end

local function build_heroes(v)
	hero_tab = Menu.Create("Scripts", "1x6 Next", "Heroes")
	hero_tab:Icon("\u{f007}")
	hero_page = hero_tab:Create("Settings")
	local g_sel = cfg.group(hero_page, "x6_grp_hero_sel", Enum.GroupSide.Left)
	local names = {}
	hero_unit_idx = {}
	universal_idx = 0
	for i = 1, #HERO_SPECS do
		local spec = HERO_SPECS[i]
		names[i] = spec.title
		if spec.unit ~= nil then
			hero_unit_idx[spec.unit] = i
		elseif spec.id == "universal" then
			universal_idx = i
		end
	end
	hero_groups = {}
	hero_widgets = {}
	hero_binds = {}
	for i = 1, #HERO_SPECS do
		hero_groups[i], hero_widgets[i], hero_binds[i] = build_hero(v, hero_page, HERO_SPECS[i])
	end
	sync_bind_island(0)

	local sel_state = { idx = 0 }
	shown_hero_idx = 0
	w_hero_sel = cfg.combo_raw(g_sel, sel_state, "idx", "x6_hero_selector", names, 0, "\u{f007}", "x6_hero_selector_tip", function(val)
		if syncing_hero_sel then return end
		apply_hero_view((val or 0) + 1)
	end)

	add_refresh(function()
		w_hero_sel:Disabled(not v.core.enabled)
	end)
end

function M.init()
	local v = cfg.v
	use("ui.menu_shared").build_all(v, {
		make_tab = make_tab,
		add_refresh = add_refresh,
		refresh_all = refresh_all,
		open_hero_page = function() if hero_page ~= nil then hero_page:Open() end end,
	})
	build_heroes(v)
	refresh_all()
	if Engine.IsInGame() then
		local me = Heroes.GetLocal()
		if me ~= nil then
			M.sync_hero(NPC.GetUnitName(me))
		end
	end
end

return M
