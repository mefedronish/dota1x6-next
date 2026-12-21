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

local function build_core(v)
	local page = make_tab("1x6 Next", "Core", "\u{f013}")
	local g_main = cfg.group(page, "x6_grp_core", Enum.GroupSide.Left)
	local g_info = cfg.group(page, "x6_grp_core_info", Enum.GroupSide.Right)

	local w_en = cfg.switch(g_main, v.core, "enabled", "x6_core_enable", true, "\u{f011}", "x6_core_enable_tip", refresh_all)
	local gear = cfg.gear(w_en, "x6_gear_core_diag")
	local w_dbg = cfg.switch(gear, v.core, "debug", "x6_core_debug", false, "\u{f188}", "x6_core_debug_tip", function(on)
		if on then
			use("core.log").info("debug enabled", use("core.router").status())
		end
	end)
	local w_prof_hud
	local w_prof = cfg.switch(gear, v.core, "profiler", "x6_core_profiler", false, "\u{f0e4}", "x6_core_profiler_tip", function(on)
		if w_prof_hud then w_prof_hud:Disabled(not v.core.enabled or not on) end
	end)
	w_prof_hud = cfg.switch(gear, v.core, "profiler_hud", "x6_core_profiler_hud", false, "\u{f06e}", "x6_core_profiler_hud_tip")
	local w_rec = cfg.switch(gear, v.core, "record_actions", "x6_core_record", false, "\u{f111}", "x6_core_record_tip")
	local w_hud = cfg.switch(g_main, v.core, "hud_badges", "x6_core_hud_badges", true, "\u{f205}", "x6_core_hud_badges_tip")
	local w_micro = cfg.switch(g_main, v.core, "auto_micro", "x6_core_auto_micro", true, "\u{f0c0}", "x6_core_auto_micro_tip")

	cfg.label(g_info, "x6_core_status_lbl", "\u{f05a}")
	local w_net = cfg.slider(g_info, v.core, "net_interval", "x6_core_net_interval", 0.25, 1.00, 0.50, "%.2f s", "\u{f021}", "x6_core_net_interval_tip")
	cfg.label(g_info, "x6_core_heroes_hint", "\u{f007}")
	cfg.button(g_info, "x6_core_open_hero", function()
		if Engine.IsInGame() then
			local me = Heroes.GetLocal()
			if me ~= nil then M.sync_hero(NPC.GetUnitName(me)) end
		end
		if hero_page ~= nil then hero_page:Open() end
	end, "\u{f0e7}")
	local updater = use("core.updater")
	local w_upd_lbl = cfg.label(g_info, "x6_upd_script_lbl", "\u{f019}")
	updater.bind_script_label(w_upd_lbl)
	cfg.button(g_info, "x6_upd_script_btn", function()
		updater.check_and_update_script()
	end, "\u{f019}", "x6_upd_script_tip")
	cfg.button(g_info, "x6_upd_meta_btn", function()
		updater.update_meta_db()
	end, "\u{f1c0}", "x6_upd_meta_tip")

	add_refresh(function()
		local on = v.core.enabled
		w_dbg:Disabled(not on)
		w_prof:Disabled(not on)
		w_prof_hud:Disabled(not on or not v.core.profiler)
		w_rec:Disabled(not on)
		w_hud:Disabled(not on)
		w_micro:Disabled(not on)
		w_net:Disabled(not on)
	end)
end

local function build_items(v)
	local page = make_tab("1x6 Next", "Items", "\u{f0b1}")
	local g_heal = cfg.group(page, "x6_grp_it_heal", Enum.GroupSide.Left)
	local g_buff = cfg.group(page, "x6_grp_it_buff", Enum.GroupSide.Right)
	local it = v.items

	local all_deps = {}
	local sub_deps = {}
	local function add_sub(sw, field, key, min_v, max_v, def, fmt, icon)
		local gear = cfg.gear(sw, "x6_it_g_" .. field)
		local sl = cfg.slider(gear, it, field, key, min_v, max_v, def, fmt, icon)
		sub_deps[#sub_deps + 1] = { sw = sw, w = sl }
		return gear
	end

	local w_locket = cfg.switch(g_heal, it, "locket_en", "x6_it_locket", true, "\u{f004}", "x6_it_locket_tip")
	all_deps[#all_deps + 1] = w_locket
	local g_locket = add_sub(w_locket, "locket_charges", "x6_it_locket_ch", 1, 20, 8, "%d", "\u{f0cb}")
	local sl_lock_hp = cfg.slider(g_locket, it, "locket_low_hp", "x6_it_locket_hp", 5, 50, 20, "%d%%", "\u{f004}")
	sub_deps[#sub_deps + 1] = { sw = w_locket, w = sl_lock_hp }

	local w_wand = cfg.switch(g_heal, it, "wand_en", "x6_it_wand", true, "\u{f0d0}")
	all_deps[#all_deps + 1] = w_wand
	local g_wand = add_sub(w_wand, "wand_charges", "x6_it_wand_ch", 1, 20, 8, "%d", "\u{f0cb}")
	local sl_wand_hp = cfg.slider(g_wand, it, "wand_hp", "x6_it_wand_hp", 10, 70, 35, "%d%%", "\u{f004}")
	sub_deps[#sub_deps + 1] = { sw = w_wand, w = sl_wand_hp }

	local w_meka = cfg.switch(g_heal, it, "meka_en", "x6_it_meka", true, "\u{f0fa}")
	all_deps[#all_deps + 1] = w_meka
	add_sub(w_meka, "meka_hp", "x6_it_meka_hp", 15, 85, 55, "%d%%", "\u{f004}")

	local w_emg = cfg.switch(g_heal, it, "emg_en", "x6_it_emg", true, "\u{f06d}")
	all_deps[#all_deps + 1] = w_emg
	add_sub(w_emg, "emg_hp", "x6_it_emg_hp", 10, 50, 25, "%d%%", "\u{f004}")

	local w_mana = cfg.switch(g_heal, it, "mana_en", "x6_it_mana", true, "\u{f043}", "x6_it_mana_tip")
	all_deps[#all_deps + 1] = w_mana
	add_sub(w_mana, "mana_pct", "x6_it_mana_pct", 15, 85, 55, "%d%%", "\u{f043}")

	local w_bottle = cfg.switch(g_heal, it, "bottle_en", "x6_it_bottle", true, "\u{f043}", "x6_it_bottle_tip")
	all_deps[#all_deps + 1] = w_bottle
	add_sub(w_bottle, "bottle_pct", "x6_it_bottle_pct", 25, 95, 70, "%d%%", "\u{f043}")

	local g_arm = cfg.group(page, "x6_grp_it_armlet", Enum.GroupSide.Left)
	local w_arm = cfg.switch(g_arm, it, "armlet_en", "x6_it_armlet", true, "\u{f004}", "x6_it_armlet_tip")
	use("ui.hud_toggles").register_armlet_switch(w_arm)
	all_deps[#all_deps + 1] = w_arm
	local gear_arm = add_sub(w_arm, "armlet_hp", "x6_it_armlet_hp", 150, 850, 320, "%d HP", "\u{f004}")
	local sl_arm_mg = cfg.slider(gear_arm, it, "armlet_margin", "x6_it_armlet_margin", 30, 250, 95, "%d HP", "\u{f132}")
	local w_arm_cb = cfg.switch(gear_arm, it, "armlet_combo", "x6_it_armlet_combo", true, "\u{f0e7}")
	local w_arm_off = cfg.switch(gear_arm, it, "armlet_safe_off", "x6_it_armlet_safe_off", false, "\u{f011}")
	sub_deps[#sub_deps + 1] = { sw = w_arm, w = sl_arm_mg }
	sub_deps[#sub_deps + 1] = { sw = w_arm, w = w_arm_cb }
	sub_deps[#sub_deps + 1] = { sw = w_arm, w = w_arm_off }

	local g_pt = cfg.group(page, "x6_grp_it_treads", Enum.GroupSide.Left)
	local w_pt = cfg.switch(g_pt, it, "treads_en", "x6_it_treads", true, "\u{f54b}", "x6_it_treads_tip")
	all_deps[#all_deps + 1] = w_pt
	local gear_pt = cfg.gear(w_pt, "x6_it_g_treads")
	local w_pt_cast = cfg.switch(gear_pt, it, "treads_cast", "x6_it_treads_cast", true, "\u{f0d0}")
	local w_pt_heal = cfg.switch(gear_pt, it, "treads_heal", "x6_it_treads_heal", true, "\u{f004}")
	local sl_pt_hp = cfg.slider(gear_pt, it, "treads_low_hp", "x6_it_treads_hp", 0, 60, 30, "%d%%", "\u{f132}")
	local cb_pt_def = cfg.combo(gear_pt, it, "treads_default", "x6_it_treads_def", { "x6_pt_auto", "x6_pt_prev", "x6_pt_str", "x6_pt_agi", "x6_pt_int" }, 1, "\u{f021}")
	sub_deps[#sub_deps + 1] = { sw = w_pt, w = w_pt_cast }
	sub_deps[#sub_deps + 1] = { sw = w_pt, w = w_pt_heal }
	sub_deps[#sub_deps + 1] = { sw = w_pt, w = sl_pt_hp }
	sub_deps[#sub_deps + 1] = { sw = w_pt, w = cb_pt_def }

	local w_sat = cfg.switch(g_buff, it, "satanic_en", "x6_it_satanic", true, "\u{f004}")
	all_deps[#all_deps + 1] = w_sat
	add_sub(w_sat, "satanic_hp", "x6_it_satanic_hp", 15, 85, 60, "%d%%", "\u{f004}")

	local w_bs = cfg.switch(g_buff, it, "bloodstone_en", "x6_it_bloodstone", true, "\u{f0e7}")
	all_deps[#all_deps + 1] = w_bs
	add_sub(w_bs, "bloodstone_hp", "x6_it_bloodstone_hp", 20, 95, 80, "%d%%", "\u{f004}")

	local w_crz = cfg.switch(g_buff, it, "crozier_en", "x6_it_crozier", true, "\u{f0d0}")
	all_deps[#all_deps + 1] = w_crz
	add_sub(w_crz, "crozier_hp", "x6_it_crozier_hp", 20, 100, 100, "%d%%", "\u{f004}")

	local w_bm = cfg.switch(g_buff, it, "blademail_en", "x6_it_blademail", true, "\u{f132}")
	all_deps[#all_deps + 1] = w_bm
	add_sub(w_bm, "blademail_hp", "x6_it_blademail_hp", 20, 100, 90, "%d%%", "\u{f004}")

	local w_au = cfg.switch(g_buff, it, "auras_en", "x6_it_auras", true, "\u{f132}")
	all_deps[#all_deps + 1] = w_au
	add_sub(w_au, "auras_hp", "x6_it_auras_hp", 20, 100, 85, "%d%%", "\u{f004}")

	local w_sh = cfg.switch(g_buff, it, "shields_en", "x6_it_shields", true, "\u{f132}")
	all_deps[#all_deps + 1] = w_sh
	add_sub(w_sh, "shields_hp", "x6_it_shields_hp", 20, 100, 100, "%d%%", "\u{f004}")

	local w_oct = cfg.switch(g_buff, it, "octarine_en", "x6_it_octarine", true, "\u{f017}")
	all_deps[#all_deps + 1] = w_oct

	local w_phase = cfg.switch(g_buff, it, "phase_en", "x6_it_phase", true, "\u{f70c}", "x6_it_phase_tip")
	all_deps[#all_deps + 1] = w_phase

	local function sync()
		local on = v.core.enabled
		for i = 1, #all_deps do all_deps[i]:Disabled(not on) end
		for i = 1, #sub_deps do
			local s = sub_deps[i]
			s.w:Disabled(not (on and s.sw:Get()))
		end
	end

	for i = 1, #all_deps do
		local w = all_deps[i]
		local prev = w.SetCallback
		if prev then
			w:SetCallback(function(this)
				local fld
				if this == w_locket then fld = "locket_en"
				elseif this == w_wand then fld = "wand_en"
				elseif this == w_meka then fld = "meka_en"
				elseif this == w_emg then fld = "emg_en"
				elseif this == w_mana then fld = "mana_en"
				elseif this == w_bottle then fld = "bottle_en"
				elseif this == w_phase then fld = "phase_en"
				elseif this == w_arm then fld = "armlet_en"
				elseif this == w_pt then fld = "treads_en"
				elseif this == w_sat then fld = "satanic_en"
				elseif this == w_bs then fld = "bloodstone_en"
				elseif this == w_crz then fld = "crozier_en"
				elseif this == w_bm then fld = "blademail_en"
				elseif this == w_au then fld = "auras_en"
				elseif this == w_sh then fld = "shields_en"
				elseif this == w_oct then fld = "octarine_en"
				end
				if fld then it[fld] = this:Get() end
				sync()
			end, true)
		end
	end

	add_refresh(sync)
end

local function build_overlay(v)
	local page = make_tab("1x6 Next", "Overlay", "\u{f06e}")
	local g_main = cfg.group(page, "x6_grp_overlay_main", Enum.GroupSide.Left)
	local g_size = cfg.group(page, "x6_grp_overlay_size", Enum.GroupSide.Right)

	local children = {}
	local function sync()
		local on = v.core.enabled and v.overlay.enabled
		for i = 1, #children do children[i]:Disabled(not on) end
	end

	local w_en = cfg.switch(g_main, v.overlay, "enabled", "x6_ov_enable", true, "\u{f06e}", "x6_ov_enable_tip", sync)
	children[#children + 1] = cfg.switch(g_main, v.overlay, "abilities", "x6_ov_abilities", true, "\u{f0e7}")
	children[#children + 1] = cfg.switch(g_main, v.overlay, "items", "x6_ov_items", true, "\u{f0b1}")
	children[#children + 1] = cfg.switch(g_main, v.overlay, "glyph", "x6_ov_glyph", true, "\u{f3ed}", "x6_ov_glyph_tip")
	children[#children + 1] = cfg.switch(g_main, v.overlay, "orb_progress", "x6_ov_orb_progress", true, "\u{f111}", "x6_ov_orb_progress_tip")
	children[#children + 1] = cfg.switch(g_main, v.overlay, "stats_cdr", "x6_ov_stats_cdr", true, "\u{f017}", "x6_ov_stats_cdr_tip")
	children[#children + 1] = cfg.switch(g_main, v.overlay, "lethal_hud", "x6_ov_lethal", true, "\u{f54c}", "x6_ov_lethal_tip")
	children[#children + 1] = cfg.switch(g_main, v.overlay, "farm_hud", "x6_ov_farm_hud", true, "\u{f0c0}", "x6_ov_farm_hud_tip")
	local w_fow_insp = cfg.switch(g_main, v.overlay, "fow_inspect", "x6_ov_fow_inspect", false, "\u{f002}", "x6_ov_fow_inspect_tip")
	w_fow_insp:Unsafe(true)
	children[#children + 1] = w_fow_insp
	children[#children + 1] = cfg.slider(g_size, v.overlay, "icon_size", "x6_ov_icon_size", 16, 36, 22, "%d px", "\u{f065}")
	children[#children + 1] = cfg.slider(g_size, v.overlay, "ov_item_size", "x6_ov_item_size", 14, 32, 18, "%d px", "\u{f065}")

	add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_dodger(v)
	local page = make_tab("1x6 Next", "Dodger", "\u{f3ed}")
	local g_main = cfg.group(page, "x6_grp_dodger_main", Enum.GroupSide.Left)
	local g_tools = cfg.group(page, "x6_grp_dodger_tools", Enum.GroupSide.Right)

	local deps = {}
	local function sync()
		local on = v.core.enabled and v.dodger.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
	end

	local w_en = cfg.switch(g_main, v.dodger, "enabled", "x6_dg_enable", true, "\u{f3ed}", "x6_dg_enable_tip", sync)
	deps[#deps + 1] = cfg.button(g_main, "x6_dg_open_ui", function()
		use("features.dodger_ui").toggle()
	end, "\u{f0cb}", "x6_dg_open_ui_tip")
	local w_ui_key = cfg.bind(g_main, v.dodger, "ui_key_bind", "x6_dg_ui_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}", "x6_dg_ui_key_tip", "x6_dg_ui_bind_name", false)
	cfg.bind_codes(w_ui_key, v.dodger, "ui_key_code")
	deps[#deps + 1] = w_ui_key
	deps[#deps + 1] = cfg.switch(g_main, v.dodger, "dodge_aoe", "x6_dg_aoe", true, "\u{f1ce}", "x6_dg_aoe_tip")
	deps[#deps + 1] = cfg.switch(g_main, v.dodger, "dodge_linear", "x6_dg_linear", true, "\u{f061}", "x6_dg_linear_tip")
	deps[#deps + 1] = cfg.switch(g_main, v.dodger, "auto_dispel", "x6_dg_dispel", true, "\u{f2f1}", "x6_dg_dispel_tip")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "items", "x6_dg_items", true, "\u{f0b1}")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "spells", "x6_dg_spells", true, "\u{f0d0}")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "use_bkb", "x6_dg_bkb", true, "\u{f132}", "x6_dg_bkb_tip")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "use_blink", "x6_dg_blink", true, "\u{f0e7}", "x6_dg_blink_tip")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "use_sidestep", "x6_dg_sidestep", true, "\u{f554}", "x6_dg_sidestep_tip")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "draw_debug", "x6_dg_visual", true, "\u{f06e}", "x6_dg_visual_tip")

	add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_chain(v)
	local page = make_tab("1x6 Next", "Chain Control", "\u{f0c1}")
	local g_main = cfg.group(page, "x6_grp_chain_main", Enum.GroupSide.Left)
	local g_extra = cfg.group(page, "x6_grp_chain_extra", Enum.GroupSide.Right)

	local deps = {}
	local function sync()
		local on = v.core.enabled and v.chain.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
	end

	local w_en = cfg.switch(g_main, v.chain, "enabled", "x6_cc_enable", true, "\u{f0c1}", "x6_cc_enable_tip", sync)
	local w_key = cfg.bind(g_main, v.chain, "hold_key_bind", "x6_cc_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}", "x6_cc_key_tip", "x6_cc_bind_name", false)
	cfg.bind_codes(w_key, v.chain, "hold_key_code")
	deps[#deps + 1] = w_key
	deps[#deps + 1] = cfg.slider(g_main, v.chain, "padding", "x6_cc_padding", 0.00, 0.30, 0.06, "%.2f s", "\u{f2f2}", "x6_cc_padding_tip")
	deps[#deps + 1] = cfg.switch(g_main, v.chain, "items", "x6_cc_items", true, "\u{f0b1}")
	deps[#deps + 1] = cfg.switch(g_main, v.chain, "spells", "x6_cc_spells", true, "\u{f0d0}")
	deps[#deps + 1] = cfg.switch(g_extra, v.chain, "linken", "x6_cc_linken", true, "\u{f1ce}", "x6_cc_linken_tip")
	deps[#deps + 1] = cfg.switch(g_extra, v.chain, "silence", "x6_cc_silence", true, "\u{f6a9}", "x6_cc_silence_tip")
	deps[#deps + 1] = cfg.switch(g_extra, v.chain, "root", "x6_cc_root", true, "\u{f70c}", "x6_cc_root_tip")
	deps[#deps + 1] = cfg.switch(g_extra, v.chain, "visual", "x6_cc_visual", true, "\u{f06e}", "x6_cc_visual_tip")

	add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_utility(v)
	local page = make_tab("1x6 Next", "Utility", "\u{f0ad}")
	local g_main = cfg.group(page, "x6_grp_util_main", Enum.GroupSide.Left)
	local g_spec = cfg.group(page, "x6_grp_util_special", Enum.GroupSide.Right)
	local util = use("features.utility")

	local deps = {}
	local midas_deps = {}
	local dust_deps = {}
	local orbs_deps = {}
	local draft_deps = {}
	local treas_deps = {}
	local reroll_deps = {}
	local reroll_btn = nil

	local function sync()
		local on = v.core.enabled and v.utility.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
		local m_on = on and v.utility.midas
		for i = 1, #midas_deps do midas_deps[i]:Disabled(not m_on) end
		local d_on = on and v.utility.dust
		for i = 1, #dust_deps do dust_deps[i]:Disabled(not d_on) end
		local o_on = on and v.utility.orbs
		for i = 1, #orbs_deps do orbs_deps[i]:Disabled(not o_on) end
		local dr_on = on and v.utility.draft
		for i = 1, #draft_deps do draft_deps[i]:Disabled(not dr_on) end
		local tr_on = on and v.utility.treasure
		for i = 1, #treas_deps do treas_deps[i]:Disabled(not tr_on) end
		local rr_on = on and v.utility.reroll
		for i = 1, #reroll_deps do reroll_deps[i]:Disabled(not rr_on) end
		if reroll_btn then reroll_btn:Disabled(not rr_on) end
	end

	local w_en = cfg.switch(g_main, v.utility, "enabled", "x6_ut_enable", true, "\u{f0ad}", "x6_ut_enable_tip", sync)

	local w_midas = cfg.switch(g_main, v.utility, "midas", "x6_ut_midas", true, "\u{f51e}", "x6_ut_midas_tip", sync)
	deps[#deps + 1] = w_midas
	local g_midas = cfg.gear(w_midas, "x6_ut_midas_gear")
	midas_deps[#midas_deps + 1] = cfg.slider(g_midas, v.utility, "midas_min_blue", "x6_ut_midas_min_blue", 2, 15, 6, "%d", "\u{f51e}", "x6_ut_midas_min_blue_tip")
	midas_deps[#midas_deps + 1] = cfg.switch(g_midas, v.utility, "midas_keep_invis", "x6_ut_midas_invis", true, "\u{f070}")

	local w_dust = cfg.switch(g_main, v.utility, "dust", "x6_ut_dust", true, "\u{f06e}", "x6_ut_dust_tip", sync)
	deps[#deps + 1] = w_dust
	local g_dust = cfg.gear(w_dust, "x6_ut_dust_gear")
	dust_deps[#dust_deps + 1] = cfg.switch(g_dust, v.utility, "dust_on_vanish", "x6_ut_dust_vanish", true, "\u{f06e}", "x6_ut_dust_vanish_tip")
	dust_deps[#dust_deps + 1] = cfg.switch(g_dust, v.utility, "dust_keep_invis", "x6_ut_dust_invis", true, "\u{f070}")

	local w_orbs = cfg.switch(g_main, v.utility, "orbs", "x6_ut_orbs", true, "\u{f111}", "x6_ut_orbs_tip", sync)
	deps[#deps + 1] = w_orbs
	local g_orbs = cfg.gear(w_orbs, "x6_ut_orbs_gear")
	orbs_deps[#orbs_deps + 1] = cfg.slider(g_orbs, v.utility, "orbs_delay", "x6_ut_orbs_delay", 0, 30, 2, "%d s", "\u{f2f2}", "x6_ut_orbs_delay_tip")
	orbs_deps[#orbs_deps + 1] = cfg.switch(g_orbs, v.utility, "orbs_deliver", "x6_ut_orbs_deliver", false, "\u{f48b}", "x6_ut_orbs_deliver_tip")

	local w_treas = cfg.switch(g_main, v.utility, "treasure", "x6_ut_treasure", true, "\u{f5b8}", "x6_ut_treasure_tip", sync)
	deps[#deps + 1] = w_treas
	local g_treas = cfg.gear(w_treas, "x6_ut_treasure_gear")
	treas_deps[#treas_deps + 1] = cfg.switch(g_treas, v.utility, "treasure_autodig", "x6_ut_treasure_autodig", false, "\u{f6e3}", "x6_ut_treasure_autodig_tip")
	deps[#deps + 1] = cfg.switch(g_main, v.utility, "snatch", "x6_ut_snatch", true, "\u{f255}", "x6_ut_snatch_tip")
	deps[#deps + 1] = cfg.switch(g_main, v.utility, "sprout_escape", "x6_ut_sprout", true, "\u{f1bb}", "x6_ut_sprout_tip")

	local w_draft = cfg.switch(g_spec, v.utility, "draft", "x6_ut_draft", false, "\u{f007}", "x6_ut_draft_tip", sync)
	deps[#deps + 1] = w_draft
	local g_draft = cfg.gear(w_draft, "x6_ut_draft_gear")
	draft_deps[#draft_deps + 1] = cfg.multi_select_order(g_draft, v.utility, "draft_heroes", "x6_ut_draft_heroes", util.DRAFT_ITEMS, true, "x6_ut_draft_heroes_tip")
	draft_deps[#draft_deps + 1] = cfg.slider(g_draft, v.utility, "draft_delay", "x6_ut_draft_delay", 0.1, 3.0, 0.6, "%.1f s", "\u{f2f2}", "x6_ut_draft_delay_tip")

	local w_reroll = cfg.switch(g_spec, v.utility, "reroll", "x6_ut_reroll", false, "\u{f05b}", "x6_ut_reroll_tip", sync)
	w_reroll:Unsafe(true)
	deps[#deps + 1] = w_reroll
	local g_reroll = cfg.gear(w_reroll, "x6_ut_reroll_gear")
	reroll_deps[#reroll_deps + 1] = cfg.switch(g_reroll, v.utility, "reroll_smart_legen", "x6_ut_reroll_smart_legen", true, "\u{f0e7}", "x6_ut_reroll_smart_legen_tip")

	reroll_btn = cfg.button(g_spec, "x6_ut_reroll_open_ui", function()
		util.toggle_sniper_ui()
	end, "\u{f0cb}", "x6_ut_reroll_open_ui_tip")

	local gray_keys = {
		"x6_ut_gray_none", "x6_ut_gray_damage", "x6_ut_gray_health", "x6_ut_gray_mana",
		"x6_ut_gray_armor", "x6_ut_gray_stats", "x6_ut_gray_spelldamage", "x6_ut_gray_movespeed",
		"x6_ut_gray_lifesteal", "x6_ut_gray_speed", "x6_ut_gray_income", "x6_ut_gray_magicresist",
		"x6_ut_gray_aoe_damage", "x6_ut_gray_javelin", "x6_ut_gray_spell_proc", "x6_ut_gray_control_shield",
	}
	local w_gprio = cfg.combo(g_spec, v.utility, "gray_prio", "x6_ut_gray_prio", gray_keys, 0, "\u{f005}", "x6_ut_gray_prio_tip")
	w_gprio:Unsafe(true)
	deps[#deps + 1] = w_gprio
	local w_gap = cfg.switch(g_spec, v.utility, "gray_autopick", "x6_ut_gray_autopick", false, "\u{f058}", "x6_ut_gray_autopick_tip")
	w_gap:Unsafe(true)
	deps[#deps + 1] = w_gap

	add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_fow(v)
	local page = make_tab("1x6 Next", "FoW Radar", "\u{f05b}")
	local g_main = cfg.group(page, "x6_grp_fow_main", Enum.GroupSide.Left)
	local g_map = cfg.group(page, "x6_grp_fow_map", Enum.GroupSide.Right)

	local deps = {}
	local w_orbs_dur, w_cleave_dur, w_tp_dur
	local function sync()
		local on = v.core.enabled and v.fow.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
		if w_orbs_dur then w_orbs_dur:Disabled(not (on and v.fow.orbs)) end
		if w_cleave_dur then w_cleave_dur:Disabled(not (on and v.fow.cleave)) end
		if w_tp_dur then w_tp_dur:Disabled(not (on and v.fow.tp)) end
	end

	local w_en = cfg.switch(g_main, v.fow, "enabled", "x6_fow_enable", true, "\u{f05b}", "x6_fow_enable_tip", sync)
	local g_fow = cfg.gear(w_en, "x6_fow_gear")
	deps[#deps + 1] = cfg.switch(g_fow, v.fow, "minimap", "x6_fow_minimap", true, "\u{f279}", "x6_fow_minimap_tip")
	deps[#deps + 1] = cfg.switch(g_fow, v.fow, "world", "x6_fow_world", true, "\u{f06e}", "x6_fow_world_tip")

	local w_orbs = cfg.switch(g_main, v.fow, "orbs", "x6_fow_orbs", true, "\u{f111}", "x6_fow_orbs_tip", sync)
	deps[#deps + 1] = w_orbs
	local g_orbs = cfg.gear(w_orbs, "x6_fow_orbs_gear")
	w_orbs_dur = cfg.slider(g_orbs, v.fow, "orbs_duration", "x6_fow_orbs_dur", 1, 20, 7, "%d s", "\u{f2f2}", "x6_fow_orbs_dur_tip")

	local w_cleave = cfg.switch(g_main, v.fow, "cleave", "x6_fow_cleave", true, "\u{f1bb}", "x6_fow_cleave_tip", sync)
	deps[#deps + 1] = w_cleave
	local g_cleave = cfg.gear(w_cleave, "x6_fow_cleave_gear")
	w_cleave_dur = cfg.slider(g_cleave, v.fow, "cleave_duration", "x6_fow_cleave_dur", 1, 20, 7, "%d s", "\u{f2f2}", "x6_fow_cleave_dur_tip")

	local w_tp = cfg.switch(g_map, v.fow, "tp", "x6_fow_tp", true, "\u{f135}", "x6_fow_tp_tip", sync)
	deps[#deps + 1] = w_tp
	local g_tp = cfg.gear(w_tp, "x6_fow_tp_gear")
	w_tp_dur = cfg.slider(g_tp, v.fow, "tp_duration", "x6_fow_tp_dur", 1, 20, 7, "%d s", "\u{f2f2}", "x6_fow_tp_dur_tip")

	deps[#deps + 1] = cfg.switch(g_map, v.fow, "smoke", "x6_fow_smoke", true, "\u{f72e}", "x6_fow_smoke_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "blinks", "x6_fow_blinks", true, "\u{f0e7}", "x6_fow_blinks_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "misc", "x6_fow_misc", true, "\u{f6e3}", "x6_fow_misc_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "wards", "x6_fow_wards", true, "\u{f06e}", "x6_fow_wards_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "activity", "x6_fow_activity", true, "\u{f201}", "x6_fow_activity_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "voice_radius", "x6_fow_voice", true, "\u{f130}", "x6_fow_voice_tip")

	add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_meta(v)
	local page = make_tab("1x6 Next", "Meta Advisor", "\u{f080}")
	local g_main = cfg.group(page, "x6_grp_meta_main", Enum.GroupSide.Left)
	local g_view = cfg.group(page, "x6_grp_meta_view", Enum.GroupSide.Right)

	local deps = {}
	local function sync()
		local on = v.core.enabled and v.meta.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
	end

	local w_en = cfg.switch(g_main, v.meta, "enabled", "x6_ma_enable", true, "\u{f080}", "x6_ma_enable_tip", sync)
	deps[#deps + 1] = cfg.switch(g_main, v.meta, "pick", "x6_ma_pick", true, "\u{f007}")
	deps[#deps + 1] = cfg.switch(g_main, v.meta, "match", "x6_ma_match", true, "\u{f11b}")
	deps[#deps + 1] = cfg.switch(g_main, v.meta, "lobby_scout", "x6_ma_lobby_scout", true, "\u{f002}", "x6_ma_lobby_scout_tip")
	local w_builds = cfg.switch(g_main, v.meta, "lobby_scout_builds", "x6_ma_lobby_builds", false, "\u{f0cb}", "x6_ma_lobby_builds_tip")
	w_builds:Unsafe(true)
	deps[#deps + 1] = w_builds
	deps[#deps + 1] = cfg.switch(g_view, v.meta, "shop_only", "x6_ma_shop_only", false, "\u{f07a}")
	deps[#deps + 1] = cfg.slider(g_view, v.meta, "scale", "x6_ma_scale", 70, 130, 100, "%d%%", "\u{f065}")
	deps[#deps + 1] = cfg.button(g_view, "x6_ma_reset_pos", function()
		use("features.meta_advisor").reset_pos()
	end, "\u{f0e2}", "x6_ma_reset_pos_tip")
	local updater = use("core.updater")
	local w_ma_db_lbl = cfg.label(g_view, "x6_upd_meta_lbl", "\u{f1c0}")
	updater.bind_meta_label(w_ma_db_lbl)
	cfg.button(g_view, "x6_ma_upd_db", function()
		updater.update_meta_db()
	end, "\u{f1c0}", "x6_ma_upd_db_tip")

	add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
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

local HERO_ABILITIES = {
	queenofpain = {
		items = {
			{ "q", "panorama/images/spellicons/queenofpain_shadow_strike_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/queenofpain_blink_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/queenofpain_scream_of_pain_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/queenofpain_sonic_wave_png.vtex_c", true },
		},
		map = {
			custom_queenofpain_shadow_strike = "q",
			custom_queenofpain_blink = "w",
			custom_queenofpain_scream_of_pain = "e",
			custom_queenofpain_sonic_wave = "r",
		},
		legendaries = {
			{ ab = "custom_queenofpain_scepter", key = "x6_qop_scepter", field = "use_scepter", def = true },
			{ ab = "custom_queenofpain_blood_pact", key = "x6_qop_blood_pact", field = "use_blood_pact", def = true },
		},
	},
	arc_warden = {
		items = {
			{ "q", "panorama/images/spellicons/arc_warden_flux_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/arc_warden_magnetic_field_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/arc_warden_spark_wraith_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/arc_warden_tempest_double_png.vtex_c", true },
		},
		map = {
			arc_warden_flux_custom = "q",
			arc_warden_magnetic_field_custom = "w",
			arc_warden_spark_wraith_custom = "e",
			arc_warden_tempest_double_custom = "r",
		},
		legendaries = {
			{ ab = "arc_warden_magnetic_field_custom_legendary", key = "x6_aw_w_leg", field = "use_w_leg", def = true },
			{ ab = "arc_warden_spark_wraith_custom_legendary", key = "x6_aw_cascade", field = "use_cascade", def = true },
			{ ab = "arc_warden_tempest_double_custom_legendary", key = "x6_aw_r_leg", field = "use_r_leg", def = false, tip = "x6_aw_r_leg_tip" },
		},
	},
	furion = {
		items = {
			{ "q", "panorama/images/spellicons/furion_sprout_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/furion_teleportation_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/furion_force_of_nature_png.vtex_c", true },
			{ "in", "panorama/images/spellicons/furion_spirit_of_the_forest_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/furion_wrath_of_nature_png.vtex_c", true },
		},
		map = {
			furion_sprout_custom = "q",
			furion_teleportation_custom = "w",
			furion_force_of_nature_custom = "e",
			furion_innate_custom = "in",
			furion_blooming_flare_custom = "r",
		},
		legendaries = {
			{ ab = "furion_sprout_custom_legendary", key = "x6_np_q_leg", field = "use_q_leg", def = true },
			{ ab = "furion_wrath_of_nature_custom", key = "x6_np_scepter", field = "use_scepter", def = true },
		},
	},
	razor = {
		items = {
			{ "q", "panorama/images/spellicons/razor_plasma_field_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/razor_static_link_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/razor_eye_of_the_storm_png.vtex_c", true },
		},
		map = {
			razor_plasma_field_custom = "q",
			razor_static_link_custom = "w",
			razor_eye_of_the_storm_custom = "r",
		},
		legendaries = {
			{ ab = "razor_plasma_field_custom_clone", key = "x6_rz_q_clone", field = "use_q_clone", def = true },
			{ ab = "razor_static_link_custom_legendary", key = "x6_rz_w_leg", field = "use_w_leg", def = true },
			{ ab = "razor_unstable_current_custom", key = "x6_rz_e_leg", field = "use_e_leg", def = false, tip = "x6_rz_e_leg_tip" },
			{ ab = "razor_eye_of_the_storm_custom_legendary", key = "x6_rz_r_leg", field = "use_r_leg", def = true },
		},
	},
	tinker = {
		items = {
			{ "q", "panorama/images/spellicons/tinker_laser_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/tinker_march_of_the_machines_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/tinker_defense_matrix_png.vtex_c", true },
			{ "m", "panorama/images/spellicons/tinker_heat_seeking_missile_png.vtex_c", true },
			{ "sh", "panorama/images/spellicons/tinker_warp_grenade_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/tinker_rearm_png.vtex_c", true },
		},
		map = {
			tinker_laser_custom = "q",
			tinker_march_of_the_machines_custom = "w",
			tinker_deploy_turrets_custom = "e",
			tinker_heat_seeking_missile_custom = "m",
			tinker_warp_grenade_custom = "sh",
			tinker_rearm_custom = "r",
		},
	},
	zuus = {
		items = {
			{ "q", "panorama/images/spellicons/zuus_arc_lightning_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/zuus_lightning_bolt_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/zuus_heavenly_jump_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/zuus_thundergods_wrath_png.vtex_c", true },
		},
		map = {
			zuus_arc_lightning_custom = "q",
			zuus_lightning_bolt_custom = "w",
			zuus_heavenly_jump_custom = "e",
			zuus_thundergods_wrath_custom = "r",
		},
		legendaries = {
			{ ab = "zuus_stormkeeper_custom", key = "x6_zu_storm", field = "use_storm", def = true },
			{ ab = "zuus_cloud_custom", key = "x6_zu_cloud", field = "use_cloud", def = true },
			{ ab = "zuus_thundergods_wrath_custom_legendary", key = "x6_zu_r_leg", field = "use_r_leg", def = false },
		},
	},
	lina = {
		items = {
			{ "q", "panorama/images/spellicons/lina_dragon_slave_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/lina_light_strike_array_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/lina_laguna_blade_png.vtex_c", true },
		},
		map = {
			lina_dragon_slave_custom = "q",
			lina_light_strike_array_custom = "w",
			lina_laguna_blade_custom = "r",
		},
		legendaries = {
			{ ab = "lina_light_strike_array_custom_legendary", key = "x6_ln_w_leg", field = "use_w_leg", def = true },
			{ ab = "lina_scepter_custom", key = "x6_ln_scepter", field = "use_scepter", def = true },
		},
	},
	skywrath_mage = {
		items = {
			{ "q", "panorama/images/spellicons/skywrath_mage_arcane_bolt_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/skywrath_mage_concussive_shot_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/skywrath_mage_ancient_seal_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/skywrath_mage_mystic_flare_png.vtex_c", true },
		},
		map = {
			skywrath_mage_arcane_bolt_custom = "q",
			skywrath_mage_concussive_shot_custom = "w",
			skywrath_mage_ancient_seal_custom = "e",
			skywrath_mage_mystic_flare_custom = "r",
		},
		legendaries = {
			{ ab = "skywrath_mage_arcane_bolt_custom_legendary", key = "x6_sky_q_leg", field = "use_q_leg", def = true },
			{ ab = "skywrath_mage_ancient_seal_custom_legendary", key = "x6_sky_e_leg", field = "use_e_leg", def = true },
			{ ab = "skywrath_mage_mystic_flare_custom_legendary", key = "x6_sky_r_leg", field = "use_r_leg", def = true },
			{ ab = "skywrath_mage_scepter_shield_custom", key = "x6_sky_scepter", field = "use_scepter", def = true },
		},
	},
	leshrac = {
		items = {
			{ "q", "panorama/images/spellicons/leshrac_split_earth_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/leshrac_diabolic_edict_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/leshrac_lightning_storm_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/leshrac_pulse_nova_png.vtex_c", true },
		},
		map = {
			leshrac_split_earth_custom = "q",
			leshrac_diabolic_edict_custom = "w",
			leshrac_lightning_storm_custom = "e",
			leshrac_pulse_nova_custom = "r",
		},
		legendaries = {
			{ ab = "leshrac_pulse_nova_custom_legendary", key = "x6_ls_r_leg", field = "use_r_leg", def = true },
			{ ab = "leshrac_nihilism_custom", key = "x6_ls_scepter", field = "use_scepter", def = true },
		},
	},
	monkey_king = {
		items = {
			{ "q", "panorama/images/spellicons/monkey_king_boundless_strike_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/monkey_king_wukongs_command_png.vtex_c", true },
		},
		map = {
			monkey_king_boundless_strike_custom = "q",
			monkey_king_wukongs_command_custom = "r",
		},
		legendaries = {
			{ ab = "monkey_king_primal_spring_custom", key = "x6_mk_spring", field = "use_spring", def = true },
		},
	},
	phantom_assassin = {
		items = {
			{ "q", "panorama/images/spellicons/phantom_assassin_stifling_dagger_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/phantom_assassin_phantom_strike_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/phantom_assassin_blur_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/phantom_assassin_coup_de_grace_png.vtex_c", true },
		},
		map = {
			custom_phantom_assassin_stifling_dagger = "q",
			custom_phantom_assassin_phantom_strike = "w",
			custom_phantom_assassin_blur = "e",
			custom_phantom_assassin_coup_de_grace = "r",
		},
		legendaries = {
			{ ab = "custom_phantom_assassin_stifling_dagger_legendary", key = "x6_pa_q_leg", field = "use_q_leg", def = true },
			{ ab = "custom_phantom_assassin_coup_de_grace_legendary", key = "x6_pa_r_leg", field = "use_r_leg", def = true },
			{ ab = "custom_phantom_assassin_fan_of_knives", key = "x6_pa_shard", field = "use_shard", def = true },
		},
	},
	drow_ranger = {
		items = {
			{ "q", "panorama/images/spellicons/drow_ranger_frost_arrows_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/drow_ranger_wave_of_silence_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/drow_ranger_multishot_png.vtex_c", true },
		},
		map = {
			drow_ranger_frost_arrows_custom = "q",
			drow_ranger_wave_of_silence_custom = "w",
			drow_ranger_multishot_custom = "e",
		},
		legendaries = {
			{ ab = "drow_ranger_glacier_custom", key = "x6_dr_shard", field = "use_shard", def = true },
			{ ab = "drow_ranger_wave_of_silence_custom_blink", key = "x6_dr_w_leg", field = "use_w_leg", def = false },
		},
	},
	slark = {
		items = {
			{ "q", "panorama/images/spellicons/slark_dark_pact_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/slark_pounce_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/slark_shadow_dance_png.vtex_c", true },
		},
		map = {
			slark_dark_pact_custom = "q",
			slark_pounce_custom = "w",
			slark_shadow_dance_custom = "r",
		},
		legendaries = {
			{ ab = "slark_pounce_custom_legendary", key = "x6_sl_w_leg", field = "use_w_leg", def = true },
		},
	},
	bloodseeker = {
		items = {
			{ "q", "panorama/images/spellicons/bloodseeker_bloodrage_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/bloodseeker_blood_bath_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/bloodseeker_rupture_png.vtex_c", true },
		},
		map = {
			bloodseeker_bloodrage_custom = "q",
			bloodseeker_blood_bath_custom = "w",
			bloodseeker_rupture_custom = "r",
			bloodseeker_rupture_custom_recast = "r",
		},
		legendaries = {
			{ ab = "bloodseeker_blood_mist_custom", key = "x6_bs_mist", field = "use_mist", def = true },
			{ ab = "bloodseeker_thirst_custom", key = "x6_bs_e_leg", field = "use_e_leg", def = true },
			{ ab = "bloodseeker_rupture_custom_legendary", key = "x6_bs_r_leg", field = "use_r_leg", def = true },
		},
	},
	pudge = {
		items = {
			{ "q", "panorama/images/spellicons/pudge_meat_hook_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/pudge_rot_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/pudge_flesh_heap_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/pudge_dismember_png.vtex_c", true },
		},
		map = {
			custom_pudge_meat_hook = "q",
			custom_pudge_rot = "w",
			custom_pudge_flesh_heap = "e",
			custom_pudge_dismember = "r",
		},
		legendaries = {
			{ ab = "custom_pudge_rot_legendary", key = "x6_pd_w_leg", field = "use_w_leg", def = true },
			{ ab = "custom_pudge_dismember_legendary", key = "x6_pd_r_leg", field = "use_r_leg", def = true },
		},
	},
	legion_commander = {
		items = {
			{ "q", "panorama/images/spellicons/legion_commander_overwhelming_odds_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/legion_commander_press_the_attack_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/legion_commander_duel_png.vtex_c", true },
		},
		map = {
			custom_legion_commander_overwhelming_odds = "q",
			custom_legion_commander_press_the_attack = "w",
			custom_legion_commander_duel = "r",
		},
		legendaries = {
			{ ab = "custom_legion_commander_duel_scepter", key = "x6_lc_scepter", field = "use_scepter", def = true },
		},
	},
	kunkka = {
		items = {
			{ "q", "panorama/images/spellicons/kunkka_torrent_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/kunkka_tidebringer_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/kunkka_x_marks_the_spot_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/kunkka_ghostship_png.vtex_c", true },
		},
		map = {
			kunkka_torrent_custom = "q",
			kunkka_tidebringer_custom = "w",
			kunkka_x_marks_the_spot_custom = "e",
			kunkka_ghostship_custom = "r",
		},
		legendaries = {
			{ ab = "kunkka_tidal_wave_custom", key = "x6_kk_wave", field = "use_wave", def = true },
			{ ab = "kunkka_cannon_custom", key = "x6_kk_cannon", field = "use_cannon", def = true },
		},
	},
	muerta = {
		items = {
			{ "q", "panorama/images/spellicons/muerta_dead_shot_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/muerta_the_calling_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/muerta_pierce_the_veil_png.vtex_c", true },
		},
		map = {
			muerta_dead_shot_custom = "q",
			muerta_the_calling_custom = "w",
			muerta_pierce_the_veil_custom = "r",
		},
		legendaries = {
			{ ab = "muerta_the_calling_custom_shard", key = "x6_mu_shard", field = "use_shard", def = true },
		},
	},
	hoodwink = {
		items = {
			{ "q", "panorama/images/spellicons/hoodwink_acorn_shot_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/hoodwink_bushwhack_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/hoodwink_scurry_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/hoodwink_sharpshooter_png.vtex_c", true },
		},
		map = {
			hoodwink_acorn_shot_custom = "q",
			hoodwink_bushwhack_custom = "w",
			hoodwink_scurry_custom = "e",
			hoodwink_sharpshooter_custom = "r",
		},
		legendaries = {
			{ ab = "hoodwink_hunters_boomerang_custom", key = "x6_hw_boom", field = "use_boom", def = true },
			{ ab = "hoodwink_decoy_custom", key = "x6_hw_decoy", field = "use_decoy", def = true },
		},
	},
	ember_spirit = {
		items = {
			{ "q", "panorama/images/spellicons/ember_spirit_searing_chains_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/ember_spirit_sleight_of_fist_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/ember_spirit_flame_guard_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/ember_spirit_fire_remnant_png.vtex_c", true },
		},
		map = {
			ember_spirit_searing_chains_custom = "q",
			ember_spirit_sleight_of_fist_custom = "w",
			ember_spirit_flame_guard_custom = "e",
			ember_spirit_fire_remnant_custom = "r",
			ember_spirit_activate_fire_remnant_custom = "r",
		},
		legendaries = {
			{ ab = "ember_spirit_fire_remnant_custom_scepter_ability", key = "x6_em_scepter", field = "use_scepter", def = true },
			{ ab = "ember_spirit_fire_remnant_burst", key = "x6_em_burst", field = "use_burst", def = true },
		},
	},
	puck = {
		items = {
			{ "q", "panorama/images/spellicons/puck_illusory_orb_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/puck_waning_rift_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/puck_dream_coil_png.vtex_c", true },
		},
		map = {
			custom_puck_illusory_orb = "q",
			custom_puck_waning_rift = "w",
			custom_puck_dream_coil = "r",
		},
		legendaries = {
			{ ab = "custom_puck_illusory_barrier", key = "x6_pk_barrier", field = "use_q_leg", def = true },
		},
	},
	nevermore = {
		items = {
			{ "q", "panorama/images/spellicons/nevermore_shadowraze1_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/nevermore_shadowraze2_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/nevermore_shadowraze3_png.vtex_c", true },
			{ "f", "panorama/images/spellicons/nevermore_frenzy_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/nevermore_requiem_png.vtex_c", true },
		},
		map = {
			custom_nevermore_shadowraze_close = "q",
			custom_nevermore_shadowraze_medium = "w",
			custom_nevermore_shadowraze_far = "e",
			nevermore_frenzy_custom = "f",
			custom_nevermore_requiem = "r",
		},
	},
	morphling = {
		items = {
			{ "q", "panorama/images/spellicons/morphling_waveform_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/morphling_adaptive_strike_agi_png.vtex_c", true },
		},
		map = {
			morphling_waveform_custom = "q",
			morphling_adaptive_strike_custom = "w",
		},
		legendaries = {
			{ ab = "morphling_attribute_legendary_custom", key = "x6_mp_attr_leg", field = "use_attr_leg", def = true },
		},
	},
	invoker = {
		items = {
			{ "torn", "panorama/images/spellicons/invoker_tornado_png.vtex_c", true },
			{ "emp", "panorama/images/spellicons/invoker_emp_png.vtex_c", true },
			{ "met", "panorama/images/spellicons/invoker_chaos_meteor_png.vtex_c", true },
			{ "sun", "panorama/images/spellicons/invoker_sun_strike_png.vtex_c", true },
			{ "blst", "panorama/images/spellicons/invoker_deafening_blast_png.vtex_c", true },
			{ "snap", "panorama/images/spellicons/invoker_cold_snap_png.vtex_c", true },
			{ "alac", "panorama/images/spellicons/invoker_alacrity_png.vtex_c", true },
			{ "frg", "panorama/images/spellicons/invoker_forge_spirit_png.vtex_c", true },
			{ "wall", "panorama/images/spellicons/invoker_ice_wall_png.vtex_c", true },
		},
		map = {
			invoker_tornado_custom = "torn",
			invoker_emp_custom = "emp",
			invoker_chaos_meteor_custom = "met",
			invoker_sun_strike_custom = "sun",
			invoker_deafening_blast_custom = "blst",
			invoker_cold_snap_custom = "snap",
			invoker_alacrity_custom = "alac",
			invoker_forge_spirit_custom = "frg",
			invoker_ice_wall_custom = "wall",
		},
	},
	antimage = {
		items = {
			{ "w", "panorama/images/spellicons/antimage_blink_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/antimage_counterspell_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/antimage_mana_void_png.vtex_c", true },
		},
		map = {
			antimage_blink_custom = "w",
			antimage_counterspell_custom = "e",
			antimage_mana_void_custom = "r",
		},
		legendaries = {
			{ ab = "antimage_spell_seal_custom", key = "x6_am_seal", field = "use_seal", def = true },
			{ ab = "antimage_mana_overload_custom", key = "x6_am_overload", field = "use_overload", def = true },
		},
	},
	juggernaut = {
		items = {
			{ "q", "panorama/images/spellicons/juggernaut_blade_fury_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/juggernaut_healing_ward_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/juggernaut_omni_slash_png.vtex_c", true },
		},
		map = {
			custom_juggernaut_blade_fury = "q",
			custom_juggernaut_healing_ward = "w",
			custom_juggernaut_omnislash = "r",
		},
		legendaries = {
			{ ab = "custom_juggernaut_whirling_blade_custom", key = "x6_jg_q_leg", field = "use_q_leg", def = true },
			{ ab = "custom_juggernaut_swift_slash", key = "x6_jg_swift", field = "use_swift", def = true },
		},
	},
	primal_beast = {
		items = {
			{ "q", "panorama/images/spellicons/primal_beast_onslaught_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/primal_beast_trample_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/primal_beast_uproar_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/primal_beast_pulverize_png.vtex_c", true },
		},
		map = {
			primal_beast_onslaught_custom = "q",
			primal_beast_trample_custom = "w",
			primal_beast_uproar_custom = "e",
			primal_beast_pulverize_custom = "r",
		},
		legendaries = {
			{ ab = "primal_beast_rock_throw_custom", key = "x6_pb_shard", field = "use_shard", def = true },
		},
	},
	crystal_maiden = {
		items = {
			{ "q", "panorama/images/spellicons/crystal_maiden_crystal_nova_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/crystal_maiden_frostbite_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/crystal_maiden_freezing_field_png.vtex_c", true },
		},
		map = {
			crystal_maiden_crystal_nova_custom = "q",
			crystal_maiden_frostbite_custom = "w",
			crystal_maiden_freezing_field_custom = "r",
		},
		legendaries = {
			{ ab = "crystal_maiden_crystal_nova_custom_legendary", key = "x6_cm_q_leg", field = "use_q_leg", def = true },
			{ ab = "crystal_maiden_freezing_field_legendary", key = "x6_cm_r_leg", field = "use_r_leg", def = true },
		},
	},
	nyx_assassin = {
		items = {
			{ "q", "panorama/images/spellicons/nyx_assassin_impale_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/nyx_assassin_mana_burn_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/nyx_assassin_spiked_carapace_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/nyx_assassin_vendetta_png.vtex_c", true },
		},
		map = {
			nyx_assassin_impale_custom = "q",
			nyx_assassin_jolt_custom = "w",
			nyx_assassin_spiked_carapace_custom = "e",
			nyx_assassin_vendetta_custom = "r",
		},
		legendaries = {
			{ ab = "nyx_assassin_impale_custom_legendary", key = "x6_nx_q_leg", field = "use_q_leg", def = true },
			{ ab = "nyx_assassin_jolt_custom_legendary", key = "x6_nx_w_leg", field = "use_w_leg", def = true },
			{ ab = "nyx_assassin_burrow_custom", key = "x6_nx_burrow", field = "use_burrow", def = false },
		},
	},
	huskar = {
		items = {
			{ "q", "panorama/images/spellicons/huskar_inner_fire_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/huskar_burning_spear_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/huskar_life_break_png.vtex_c", true },
		},
		map = {
			custom_huskar_inner_fire = "q",
			custom_huskar_burning_spear = "w",
			custom_huskar_life_break = "r",
		},
		legendaries = {
			{ ab = "custom_huskar_burning_spear_legendary", key = "x6_hs_w_leg", field = "use_w_leg", def = true },
		},
	},
	marci = {
		items = {
			{ "q", "panorama/images/spellicons/marci_grapple_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/marci_companion_run_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/marci_guardian_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/marci_unleash_png.vtex_c", true },
		},
		map = {
			marci_grapple_custom = "q",
			marci_companion_run_custom = "w",
			marci_guardian_custom = "e",
			marci_unleash_custom = "r",
		},
		legendaries = {
			{ ab = "marci_dispose_hits", key = "x6_mc_q_leg", field = "use_q_leg", def = true },
			{ ab = "marci_summon_custom_wisp", key = "x6_mc_wisp", field = "use_wisp", def = true },
			{ ab = "marci_innate_custom", key = "x6_mc_innate", field = "use_innate", def = true },
		},
	},
	mars = {
		items = {
			{ "q", "panorama/images/spellicons/mars_spear_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/mars_gods_rebuke_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/mars_arena_of_blood_png.vtex_c", true },
		},
		map = {
			mars_spear_custom = "q",
			mars_gods_rebuke_custom = "w",
			mars_arena_of_blood_custom = "r",
		},
		legendaries = {
			{ ab = "mars_avatar_custom", key = "x6_mr_avatar", field = "use_avatar", def = true },
			{ ab = "mars_revenge_custom", key = "x6_mr_revenge", field = "use_revenge", def = true },
			{ ab = "mars_wall_custom", key = "x6_mr_wall", field = "use_wall", def = true },
		},
	},
	void_spirit = {
		items = {
			{ "q", "panorama/images/spellicons/void_spirit_aether_remnant_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/void_spirit_dissimilate_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/void_spirit_resonant_pulse_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/void_spirit_astral_step_png.vtex_c", true },
		},
		map = {
			void_spirit_aether_remnant_custom = "q",
			void_spirit_dissimilate_custom = "w",
			void_spirit_resonant_pulse_custom = "e",
			void_spirit_astral_step_custom = "r",
		},
		legendaries = {
			{ ab = "void_spirit_aether_remnant_custom_legendary", key = "x6_vs_q_leg", field = "use_q_leg", def = true },
			{ ab = "void_spirit_astral_replicant", key = "x6_vs_r_leg", field = "use_r_leg", def = true },
		},
	},
	alchemist = {
		items = {
			{ "q", "panorama/images/spellicons/alchemist_acid_spray_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/alchemist_unstable_concoction_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/alchemist_chemical_rage_png.vtex_c", true },
		},
		map = {
			alchemist_acid_spray_custom = "q",
			alchemist_acid_spray_red_custom = "q",
			alchemist_acid_spray_purple_custom = "q",
			alchemist_unstable_concoction_custom = "w",
			alchemist_chemical_rage_custom = "r",
		},
		legendaries = {
			{ ab = "alchemist_acid_spray_mixing", key = "x6_al_mix", field = "use_mix", def = true },
			{ ab = "alchemist_enrage_potion", key = "x6_al_pot", field = "use_potion", def = true },
		},
	},
	life_stealer = {
		items = {
			{ "q", "panorama/images/spellicons/life_stealer_rage_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/life_stealer_open_wounds_png.vtex_c", true },
		},
		map = {
			life_stealer_rage_custom = "q",
			life_stealer_open_wounds_custom = "w",
		},
		legendaries = {
			{ ab = "life_stealer_unfettered_custom", key = "x6_naix_q_leg", field = "use_q_leg", def = true },
			{ ab = "life_stealer_open_wounds_custom_legendary", key = "x6_naix_w_leg", field = "use_w_leg", def = true },
		},
	},
	skeleton_king = {
		items = {
			{ "q", "panorama/images/spellicons/skeleton_king_hellfire_blast_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/skeleton_king_bone_guard_png.vtex_c", true },
		},
		map = {
			skeleton_king_hellfire_blast_custom = "q",
			skeleton_king_vampiric_aura_custom = "w",
		},
		legendaries = {
			{ ab = "skeleton_king_hellfire_blast_custom_legendary", key = "x6_wk_q_leg", field = "use_q_leg", def = true },
			{ ab = "skeleton_king_reincarnation_custom_legendary", key = "x6_wk_r_leg", field = "use_r_leg", def = true },
		},
	},
	pangolier = {
		items = {
			{ "q", "panorama/images/spellicons/pangolier_swashbuckle_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/pangolier_shield_crash_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/pangolier_gyroshell_png.vtex_c", true },
		},
		map = {
			pangolier_swashbuckle_custom = "q",
			pangolier_shield_crash_custom = "w",
			pangolier_gyroshell_custom = "r",
		},
		legendaries = {
			{ ab = "pangolier_heartpiercer_custom", key = "x6_pg_e_leg", field = "use_e_leg", def = true },
			{ ab = "pangolier_gyroshell_custom_legendary", key = "x6_pg_r_leg", field = "use_r_leg", def = true },
		},
	},
	ogre_magi = {
		items = {
			{ "q", "panorama/images/spellicons/ogre_magi_fireblast_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/ogre_magi_ignite_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/ogre_magi_bloodlust_png.vtex_c", true },
		},
		map = {
			ogre_magi_fireblast_custom = "q",
			ogre_magi_ignite_custom = "w",
			ogre_magi_bloodlust_custom = "e",
		},
		legendaries = {
			{ ab = "ogre_magi_unrefined_fireblast_custom", key = "x6_om_scepter", field = "use_scepter", def = true },
			{ ab = "ogre_magi_shield_custom", key = "x6_om_shard", field = "use_shard", def = true },
			{ ab = "ogre_magi_bloodlust_custom_charge", key = "x6_om_e_leg", field = "use_e_leg", def = true },
		},
	},
	night_stalker = {
		items = {
			{ "q", "panorama/images/spellicons/night_stalker_void_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/night_stalker_crippling_fear_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/night_stalker_hunter_in_the_night_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/night_stalker_darkness_png.vtex_c", true },
		},
		map = {
			night_stalker_void_custom = "q",
			night_stalker_crippling_fear_custom = "w",
			night_stalker_midnight_feast_custom = "e",
			night_stalker_darkness_custom = "r",
		},
		legendaries = {
			{ ab = "night_stalker_void_custom_legendary", key = "x6_ns_q_leg", field = "use_q_leg", def = true },
			{ ab = "night_stalker_midnight_feast_custom_charge", key = "x6_ns_e_leg", field = "use_e_leg", def = true },
			{ ab = "night_stalker_darkness_custom_legendary", key = "x6_ns_r_leg", field = "use_r_leg", def = true },
		},
	},
	abaddon = {
		items = {
			{ "q", "panorama/images/spellicons/abaddon_death_coil_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/abaddon_aphotic_shield_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/abaddon_borrowed_time_png.vtex_c", true },
		},
		map = {
			abaddon_death_coil_custom = "q",
			abaddon_aphotic_shield_custom = "w",
			abaddon_borrowed_time_custom = "r",
		},
		legendaries = {
			{ ab = "abaddon_death_coil_custom_legendary", key = "x6_ab_q_leg", field = "use_q_leg", def = true },
			{ ab = "abaddon_aphotic_shield_custom_legendary", key = "x6_ab_w_leg", field = "use_w_leg", def = true },
			{ ab = "abaddon_borrowed_time_custom_legendary", key = "x6_ab_r_leg", field = "use_r_leg", def = true },
		},
	},
	jakiro = {
		items = {
			{ "q", "panorama/images/spellicons/jakiro_dual_breath_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/jakiro_ice_path_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/jakiro_liquid_fire_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/jakiro_macropyre_png.vtex_c", true },
		},
		map = {
			jakiro_dual_breath_custom = "q",
			jakiro_ice_path_custom = "w",
			jakiro_liquid_fire_custom = "e",
			jakiro_macropyre_custom = "r",
		},
		legendaries = {
			{ ab = "jakiro_liquid_fire_custom_legendary", key = "x6_jk_e_leg", field = "use_e_leg", def = true },
		},
	},
	centaur = {
		items = {
			{ "q", "panorama/images/spellicons/centaur_hoof_stomp_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/centaur_double_edge_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/centaur_stampede_png.vtex_c", true },
		},
		map = {
			centaur_hoof_stomp_custom = "q",
			centaur_double_edge_custom = "w",
			centaur_stampede_custom = "r",
		},
		legendaries = {
			{ ab = "centaur_double_edge_custom_legendary", key = "x6_ct_w_leg", field = "use_w_leg", def = true },
			{ ab = "centaur_stampede_custom_legendary", key = "x6_ct_r_leg", field = "use_r_leg", def = true },
		},
	},
	bane = {
		items = {
			{ "q", "panorama/images/spellicons/bane_enfeeble_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/bane_brain_sap_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/bane_nightmare_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/bane_fiends_grip_png.vtex_c", true },
		},
		map = {
			bane_enfeeble_custom = "q",
			bane_brain_sap_custom = "w",
			bane_nightmare_custom = "e",
			bane_fiends_grip_custom = "r",
		},
		legendaries = {
			{ ab = "bane_brain_sap_custom_legendary", key = "x6_bn_w_leg", field = "use_w_leg", def = true },
			{ ab = "bane_nightmare_custom_legendary", key = "x6_bn_e_leg", field = "use_e_leg", def = true },
		},
	},
	bristleback = {
		items = {
			{ "q", "panorama/images/spellicons/bristleback_viscous_nasal_goo_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/bristleback_quill_spray_png.vtex_c", true },
		},
		map = {
			bristleback_viscous_nasal_goo_custom = "q",
			bristleback_quill_spray_custom = "w",
		},
		legendaries = {
			{ ab = "bristleback_hairball_custom", key = "x6_bb_shard", field = "use_shard", def = true },
			{ ab = "bristleback_quill_spray_custom_legendary", key = "x6_bb_w_leg", field = "use_w_leg", def = true },
		},
	},
	sniper = {
		items = {
			{ "q", "panorama/images/spellicons/sniper_shrapnel_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/sniper_take_aim_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/sniper_assassinate_png.vtex_c", true },
		},
		map = {
			sniper_shrapnel_custom = "q",
			sniper_shrapnel_custom_4 = "q",
			sniper_take_aim_custom = "e",
			sniper_assassinate_custom = "r",
		},
		legendaries = {
			{ ab = "sniper_concussive_grenade", key = "x6_sn_shard", field = "use_shard", def = true },
			{ ab = "sniper_assassinate_custom_legendary", key = "x6_sn_r_leg", field = "use_r_leg", def = true },
		},
	},
	troll_warlord = {
		items = {
			{ "wr", "panorama/images/spellicons/troll_warlord_whirling_axes_ranged_png.vtex_c", true },
			{ "wm", "panorama/images/spellicons/troll_warlord_whirling_axes_melee_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/troll_warlord_battle_trance_png.vtex_c", true },
		},
		map = {
			troll_warlord_whirling_axes_ranged_custom = "wr",
			troll_warlord_whirling_axes_melee_custom = "wm",
			troll_warlord_battle_trance_custom = "r",
		},
		legendaries = {
			{ ab = "troll_warlord_rampage_custom", key = "x6_tw_ramp", field = "use_ramp", def = true },
		},
	},
	axe = {
		items = {
			{ "q", "panorama/images/spellicons/axe_berserkers_call_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/axe_battle_hunger_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/axe_culling_blade_png.vtex_c", true },
		},
		map = {
			axe_berserkers_call_custom = "q",
			axe_battle_hunger_custom = "w",
			axe_culling_blade_custom = "r",
		},
		legendaries = {
			{ ab = "axe_berserkers_call_custom_legendary", key = "x6_ax_q_leg", field = "use_q_leg", def = true },
			{ ab = "axe_culling_blade_custom_legendary", key = "x6_ax_r_leg", field = "use_r_leg", def = true },
		},
	},
	enigma = {
		items = {
			{ "q", "panorama/images/spellicons/enigma_malefice_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/enigma_demonic_conversion_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/enigma_midnight_pulse_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/enigma_black_hole_png.vtex_c", true },
		},
		map = {
			enigma_malefice_custom = "q",
			enigma_demonic_conversion_custom = "w",
			enigma_midnight_pulse_custom = "e",
			enigma_black_hole_custom = "r",
		},
		legendaries = {
			{ ab = "enigma_demonic_conversion_custom_legendary", key = "x6_en_w_leg", field = "use_w_leg", def = true },
			{ ab = "enigma_black_hole_custom_legendary", key = "x6_en_r_leg", field = "use_r_leg", def = true },
		},
	},
	witch_doctor = {
		items = {
			{ "q", "panorama/images/spellicons/witch_doctor_paralyzing_cask_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/witch_doctor_voodoo_restoration_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/witch_doctor_maledict_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/witch_doctor_death_ward_png.vtex_c", true },
		},
		map = {
			witch_doctor_paralyzing_cask_custom = "q",
			witch_doctor_voodoo_restoration_custom = "w",
			witch_doctor_maledict_custom = "e",
			witch_doctor_death_ward_custom = "r",
			witch_doctor_death_ward_custom_legendary = "r",
		},
		legendaries = {
			{ ab = "witch_doctor_maledict_custom_legendary", key = "x6_wd_e_leg", field = "use_e_leg", def = true },
			{ ab = "witch_doctor_voodoo_switcheroo_custom", key = "x6_wd_shard", field = "use_shard", def = true },
			{ ab = "witch_doctor_scepter_ability_custom", key = "x6_wd_scepter", field = "use_scepter", def = true },
		},
	},
	sven = {
		items = {
			{ "q", "panorama/images/spellicons/sven_storm_bolt_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/sven_warcry_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/sven_gods_strength_png.vtex_c", true },
		},
		map = {
			sven_storm_bolt_custom = "q",
			sven_warcry_custom = "e",
			sven_gods_strength_custom = "r",
		},
		legendaries = {
			{ ab = "sven_storm_bolt_custom_legendary", key = "x6_sv_q_leg", field = "use_q_leg", def = true },
			{ ab = "sven_great_cleave_custom_legendary", key = "x6_sv_w_leg", field = "use_w_leg", def = true },
			{ ab = "sven_gods_strength_custom_legendary", key = "x6_sv_r_leg", field = "use_r_leg", def = true },
		},
	},
	terrorblade = {
		items = {
			{ "q", "panorama/images/spellicons/terrorblade_reflection_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/terrorblade_conjure_image_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/terrorblade_metamorphosis_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/terrorblade_sunder_png.vtex_c", true },
		},
		map = {
			custom_terrorblade_reflection = "q",
			custom_terrorblade_conjure_image = "w",
			custom_terrorblade_metamorphosis = "e",
			custom_terrorblade_sunder = "r",
		},
		legendaries = {
			{ ab = "terrorblade_demon_zeal_custom", key = "x6_tb_zeal", field = "use_zeal", def = true },
			{ ab = "custom_terrorblade_terror_wave", key = "x6_tb_wave", field = "use_wave", def = true },
		},
	},
	broodmother = {
		items = {
			{ "q", "panorama/images/spellicons/broodmother_insatiable_hunger_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/broodmother_spin_web_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/broodmother_spawn_spiderlings_png.vtex_c", true },
		},
		map = {
			broodmother_insatiable_hunger_custom = "q",
			broodmother_spin_web_custom = "w",
			broodmother_spawn_spiderlings_custom = "r",
		},
		legendaries = {
			{ ab = "broodmother_shard_ability_custom", key = "x6_bm_shard", field = "use_shard", def = true },
			{ ab = "broodmother_spin_web_custom_legendary", key = "x6_bm_w_leg", field = "use_w_leg", def = true },
		},
	},
	snapfire = {
		items = {
			{ "q", "panorama/images/spellicons/snapfire_scatterblast_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/snapfire_firesnap_cookie_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/snapfire_lil_shredder_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/snapfire_mortimer_kisses_png.vtex_c", true },
		},
		map = {
			snapfire_scatterblast_custom = "q",
			snapfire_firesnap_cookie_custom = "w",
			snapfire_firesnap_cookie_custom_2 = "w",
			snapfire_lil_shredder_custom = "e",
			snapfire_mortimer_kisses_custom = "r",
		},
		legendaries = {
			{ ab = "snapfire_mortimer_kisses_custom_legendary", key = "x6_snf_r_leg", field = "use_r_leg", def = true },
		},
	},
	sand_king = {
		items = {
			{ "q", "panorama/images/spellicons/sandking_burrowstrike_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/sandking_sand_storm_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/sandking_scorpion_strike_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/sandking_epicenter_png.vtex_c", true },
		},
		map = {
			sandking_burrowstrike_custom = "q",
			sandking_burrowstrike_custom_reverse = "q",
			sandking_sand_storm_custom = "w",
			sandking_scorpion_strike_custom = "e",
			sandking_epicenter_custom = "r",
		},
		legendaries = {
			{ ab = "sandking_burrowstrike_custom_legendary", key = "x6_sk_q_leg", field = "use_q_leg", def = true },
			{ ab = "sandking_sand_storm_custom_legendary", key = "x6_sk_w_leg", field = "use_w_leg", def = true },
			{ ab = "sandking_epicenter_custom_legendary", key = "x6_sk_r_leg", field = "use_r_leg", def = true },
		},
	},
	templar_assassin = {
		items = {
			{ "q", "panorama/images/spellicons/templar_assassin_refraction_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/templar_assassin_meld_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/templar_assassin_psionic_trap_png.vtex_c", true },
		},
		map = {
			templar_assassin_refraction_custom = "q",
			templar_assassin_meld_custom = "w",
			templar_assassin_psionic_trap_custom = "r",
			templar_assassin_trap_custom = "r",
		},
	},
}

local CAMP_TIER_ITEMS = {
	{ "easy", "panorama/images/spellicons/kobold_taskmaster_speed_aura_png.vtex_c", true },
	{ "medium", "panorama/images/spellicons/satyr_trickster_purge_png.vtex_c", true },
	{ "hard", "panorama/images/spellicons/centaur_khan_war_stomp_png.vtex_c", true },
	{ "ancient", "panorama/images/spellicons/black_dragon_fireball_png.vtex_c", false },
}

local CLONE_FARM_ITEMS = {
	{ "midas", "panorama/images/items/hand_of_midas_png.vtex_c", true },
	{ "dagon", "panorama/images/items/dagon_png.vtex_c", true },
	{ "octarine", "panorama/images/items/octarine_core_png.vtex_c", true },
	{ "mjollnir", "panorama/images/items/mjollnir_png.vtex_c", true },
	{ "shivas", "panorama/images/items/shivas_guard_png.vtex_c", true },
	{ "mom", "panorama/images/items/mask_of_madness_png.vtex_c", true },
	{ "gungir", "panorama/images/items/gungir_png.vtex_c", true },
	{ "starforge", "panorama/images/items/starforge_png.vtex_c", true },
	{ "meteor", "panorama/images/items/meteor_hammer_png.vtex_c", true },
	{ "manta", "panorama/images/items/manta_png.vtex_c", true },
	{ "blink", "panorama/images/items/blink_png.vtex_c", true },
}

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
	local function sync()
		local on = v.core.enabled and tbl.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
		local it_on = on and tbl.use_items
		for i = 1, #item_deps do item_deps[i]:Disabled(not it_on) end
		if #clone_deps > 0 then
			local cl_on = on and tbl.use_clone
			for i = 1, #clone_deps do clone_deps[i]:Disabled(not cl_on) end
		end
	end

	local w_en = add_w(cfg.switch(g_main, tbl, "enabled", pfx .. "enable", true, "\u{f011}", nil, sync))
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
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "micro_treants", "x6_np_treants", "\u{f0c0}"))
		local w_tf = add_w(h_switch(og, tbl, pfx, "treant_farm", "x6_np_treant_farm", "\u{f1bb}", "x6_np_treant_farm_tip"))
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
		deps[#deps + 1] = add_w(h_switch(og, tbl, pfx, "micro_eidolons", "x6_en_micro", "\u{f0c0}"))
		local w_ef = add_w(h_switch(og, tbl, pfx, "eidolon_farm", "x6_en_eidolon_farm", "\u{f1bb}", "x6_en_eidolon_farm_tip"))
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
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_liquid", "x6_jk_auto_liq", "\u{f06d}"))
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "ult_only_cc", "x6_jk_ult_cc", "\u{f0c1}"))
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
		deps[#deps + 1] = add_w(h_switch(get_opts(), tbl, pfx, "auto_sunder_save", "x6_tb_auto_save", "\u{f132}"))
		deps[#deps + 1] = add_w(h_slider(get_opts(), tbl, pfx, "sunder_hp", "x6_tb_sunder_hp", 10, 55, "%d%%", "\u{f004}"))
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
	build_core(v)
	build_heroes(v)
	build_items(v)
	build_overlay(v)
	build_dodger(v)
	build_chain(v)
	build_utility(v)
	build_fow(v)
	build_meta(v)
	refresh_all()
	if Engine.IsInGame() then
		local me = Heroes.GetLocal()
		if me ~= nil then
			M.sync_hero(NPC.GetUnitName(me))
		end
	end
end

return M
