local cfg = use("core.cfg")

local M = {}

local HEAL_ITEMS = {
	{ "locket", "panorama/images/items/holy_locket_png.vtex_c", true },
	{ "wand", "panorama/images/items/magic_wand_png.vtex_c", true },
	{ "meka", "panorama/images/items/guardian_greaves_png.vtex_c", true },
	{ "emg", "panorama/images/items/faerie_fire_png.vtex_c", true },
	{ "mana", "panorama/images/items/arcane_boots_png.vtex_c", true },
	{ "bottle", "panorama/images/items/bottle_png.vtex_c", true },
}

local BUFF_ITEMS = {
	{ "satanic", "panorama/images/items/satanic_png.vtex_c", true },
	{ "bloodstone", "panorama/images/items/bloodstone_png.vtex_c", true },
	{ "crozier", "panorama/images/items/crellas_crozier_png.vtex_c", true },
	{ "blademail", "panorama/images/items/blade_mail_png.vtex_c", true },
	{ "auras", "panorama/images/items/crimson_guard_png.vtex_c", true },
	{ "shields", "panorama/images/items/lotus_orb_png.vtex_c", true },
	{ "octarine", "panorama/images/items/octarine_core_png.vtex_c", true },
	{ "phase", "panorama/images/items/phase_boots_png.vtex_c", true },
}

local HEAL_MAP = {
	{ "locket", "locket_en" },
	{ "wand", "wand_en" },
	{ "meka", "meka_en" },
	{ "emg", "emg_en" },
	{ "mana", "mana_en" },
	{ "bottle", "bottle_en" },
}

local BUFF_MAP = {
	{ "satanic", "satanic_en" },
	{ "bloodstone", "bloodstone_en" },
	{ "crozier", "crozier_en" },
	{ "blademail", "blademail_en" },
	{ "auras", "auras_en" },
	{ "shields", "shields_en" },
	{ "octarine", "octarine_en" },
	{ "phase", "phase_en" },
}

local function build_humanizer_check(gear, humanizer)
	local loc, ctx = use("core.loc"), use("core.ctx")
	local function result()
		return humanizer.report and humanizer.report.remaining and humanizer.report or humanizer.last
	end
	local function status()
		local r = humanizer.report
		if not r then
			if not humanizer.last then return loc.t("x6_human_status") end
			return loc.t(humanizer.last.unsaved and "x6_human_unsaved" or "x6_human_last")
		end
		if not r.remaining then return loc.t("x6_human_no_match") end
		if r.remaining > 0 then return loc.t("x6_human_time"):format(r.remaining) end
		return loc.t(r.unsaved and "x6_human_unsaved" or "x6_human_done")
	end
	local function queue_text()
		local r = result()
		if not r or r.standard == 0 then return loc.t("x6_human_no_sample") end
		if r.unavailable then return loc.t("x6_human_no_api") end
		return loc.t(r.seen and "x6_human_seen" or "x6_human_unseen")
	end
	local button = cfg.button(gear, "x6_human_test", function()
		humanizer.start_check(ctx.in_game and ctx.me and ctx.now or nil, cfg.v.core)
	end, "\u{f04b}", "x6_human_test_tip")
	local state = cfg.label(gear, "x6_human_status", nil, status)
	local rows = {}
	local function row(key, tip, a, b)
		local function counts()
			local r = result()
			return loc.t(key):format(r and r[a] or 0, r and r[b] or 0)
		end
		local text = a and counts or queue_text
		local label = cfg.label(gear, key, nil, text)
		loc.tip(label, tip)
		rows[#rows + 1] = { label = label, text = text }
	end
	row("x6_human_inputs", "x6_human_input_tip", "inputs", "pauses")
	row("x6_human_stops", "x6_human_stops_tip", "stops", "ignored")
	row("x6_human_moves", "x6_human_sent_tip", "moves", "attacks")
	row("x6_human_casts", "x6_human_sent_tip", "spells", "items")
	row("x6_human_outputs", "x6_human_output_tip", "standard", "repeats")
	row("x6_human_no_sample", "x6_human_queue_tip")
	local function refresh()
		local visible = result() ~= nil
		state:ForceLocalization(status())
		for i = 1, #rows do
			local entry = rows[i]
			entry.label:Visible(visible)
			if visible then entry.label:ForceLocalization(entry.text()) end
		end
	end
	humanizer.bind_check(refresh, use("core.store"))
	refresh()
	return button
end

local function build_core(v, api)
	local page = api.make_tab("1x6 Next", "Core", "\u{f013}")
	local g_main = cfg.group(page, "x6_grp_core", Enum.GroupSide.Left)
	local g_info = cfg.group(page, "x6_grp_core_info", Enum.GroupSide.Right)

	local w_en = cfg.switch(g_main, v.core, "enabled", "x6_core_enable", true, "\u{f011}", "x6_core_enable_tip", api.refresh_all)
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
	local umbrella = use("core.umbrella")
	local w_pause = cfg.switch(g_main, v.core, "pause_umbrella", "x6_core_pause_umbrella", false, "\u{f04c}", "x6_core_pause_umbrella_tip", umbrella.sync)
	local w_count = cfg.label(g_main, "x6_core_umbrella_count", "\u{f05a}", umbrella.status_text)
	use("core.loc").tip(w_count, "x6_core_umbrella_count_tip")
	local w_retry = cfg.button(g_main, "x6_core_umbrella_retry", umbrella.recheck, "\u{f021}", "x6_core_umbrella_retry_tip")
	umbrella.init(w_count, w_retry)
	local w_hud = cfg.switch(g_main, v.core, "hud_badges", "x6_core_hud_badges", true, "\u{f205}", "x6_core_hud_badges_tip")
	local w_micro = cfg.switch(g_main, v.core, "auto_micro", "x6_core_auto_micro", true, "\u{f0c0}", "x6_core_auto_micro_tip")
	local humanizer = use("core.humanizer")
	local w_human = cfg.switch(g_main, v.core, "humanizer", "x6_core_humanizer", false, "\u{f256}", "x6_core_humanizer_tip", function()
		humanizer.reset("toggle")
		api.refresh_all()
	end)
	local h_gear = cfg.gear(w_human, "x6_gear_humanizer")
	local w_queue = cfg.combo(h_gear, v.core, "humanizer_queue", "x6_humanizer_queue",
		{ "x6_humanizer_keep", "x6_humanizer_move", "x6_humanizer_cast" }, 1, nil, "x6_humanizer_queue_tip")
	local w_hold = cfg.slider(h_gear, v.core, "humanizer_pause_ms", "x6_humanizer_pause", 50, 1000, 250, "%d ms", nil, "x6_humanizer_pause_tip")
	local w_stop = cfg.slider(h_gear, v.core, "humanizer_stop_ms", "x6_humanizer_stop", 0, 2000, 750, "%d ms", nil, "x6_humanizer_stop_tip")
	local w_repeat = cfg.slider(h_gear, v.core, "humanizer_repeat_ms", "x6_humanizer_repeat", 0, 300, 120, "%d ms", nil, "x6_humanizer_repeat_tip")
	local w_dodger = cfg.switch(h_gear, v.core, "humanizer_allow_dodger", "x6_humanizer_dodger", false, nil, "x6_humanizer_dodger_tip")
	local w_test = build_humanizer_check(h_gear, humanizer)

	cfg.label(g_info, "x6_core_status_lbl", "\u{f05a}")
	local w_net = cfg.slider(g_info, v.core, "net_interval", "x6_core_net_interval", 0.25, 1.00, 0.50, "%.2f s", "\u{f021}", "x6_core_net_interval_tip")
	cfg.label(g_info, "x6_core_heroes_hint", "\u{f007}")
	cfg.button(g_info, "x6_core_open_hero", function()
		if Engine.IsInGame() then
			local me = Heroes.GetLocal()
			if me ~= nil then use("ui.menu").sync_hero(NPC.GetUnitName(me)) end
		end
		api.open_hero_page()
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

	api.add_refresh(function()
		local on = v.core.enabled
		w_pause:Disabled(not on)
		umbrella.sync()
		w_dbg:Disabled(not on)
		w_prof:Disabled(not on)
		w_prof_hud:Disabled(not on or not v.core.profiler)
		w_rec:Disabled(not on)
		w_hud:Disabled(not on)
		w_micro:Disabled(not on)
		w_human:Disabled(not on)
		w_queue:Disabled(not on or not v.core.humanizer)
		w_hold:Disabled(not on or not v.core.humanizer)
		w_stop:Disabled(not on or not v.core.humanizer)
		w_repeat:Disabled(not on or not v.core.humanizer)
		w_dodger:Disabled(not on or not v.core.humanizer)
		w_test:Disabled(not on or not v.core.humanizer)
		if not on then use("core.orders").reset("core_disabled") end
		w_net:Disabled(not on)
	end)
end

local function build_items(v, api)
	local page = api.make_tab("1x6 Next", "Items", "\u{f0b1}")
	local g_heal = cfg.group(page, "x6_grp_it_heal", Enum.GroupSide.Left)
	local g_mech = cfg.group(page, "x6_grp_it_mech", Enum.GroupSide.Left)
	local g_buff = cfg.group(page, "x6_grp_it_buff", Enum.GroupSide.Right)
	local it = v.items

	local sync
	local function on_sync()
		if sync then sync() end
	end

	local w_heal = cfg.switch(g_heal, it, "heal_master", "x6_it_heal_master", true, "\u{f004}", nil, on_sync)
	local gear_heal = cfg.gear(w_heal, "x6_it_g_heal")
	local heal_sliders = {
		{ id = "locket", w = cfg.slider(gear_heal, it, "locket_charges", "x6_it_locket_ch", 1, 20, 8, "%d", "\u{f0cb}") },
		{ id = "locket", w = cfg.slider(gear_heal, it, "locket_low_hp", "x6_it_locket_hp", 5, 50, 20, "%d%%", "\u{f004}") },
		{ id = "wand", w = cfg.slider(gear_heal, it, "wand_charges", "x6_it_wand_ch", 1, 20, 8, "%d", "\u{f0cb}") },
		{ id = "wand", w = cfg.slider(gear_heal, it, "wand_hp", "x6_it_wand_hp", 10, 70, 35, "%d%%", "\u{f004}") },
		{ id = "meka", w = cfg.slider(gear_heal, it, "meka_hp", "x6_it_meka_hp", 15, 85, 55, "%d%%", "\u{f004}") },
		{ id = "emg", w = cfg.slider(gear_heal, it, "emg_hp", "x6_it_emg_hp", 10, 50, 25, "%d%%", "\u{f004}") },
		{ id = "mana", w = cfg.slider(gear_heal, it, "mana_pct", "x6_it_mana_pct", 15, 85, 55, "%d%%", "\u{f043}") },
		{ id = "bottle", w = cfg.slider(gear_heal, it, "bottle_pct", "x6_it_bottle_pct", 25, 95, 70, "%d%%", "\u{f043}") },
	}
	local ms_heal = cfg.multi_select_raw(g_heal, "x6_it_ms_heal", HEAL_ITEMS, true, "x6_it_ms_heal_tip")

	local w_arm = cfg.switch(g_mech, it, "armlet_en", "x6_it_armlet", true, "\u{f004}", "x6_it_armlet_tip", on_sync)
	use("ui.hud_toggles").register_armlet_switch(w_arm)
	local gear_arm = cfg.gear(w_arm, "x6_it_g_armlet_hp")
	local arm_deps = {
		cfg.slider(gear_arm, it, "armlet_hp", "x6_it_armlet_hp", 150, 850, 320, "%d HP", "\u{f004}"),
		cfg.slider(gear_arm, it, "armlet_margin", "x6_it_armlet_margin", 30, 250, 95, "%d HP", "\u{f132}"),
		cfg.switch(gear_arm, it, "armlet_combo", "x6_it_armlet_combo", true, "\u{f0e7}"),
		cfg.switch(gear_arm, it, "armlet_safe_off", "x6_it_armlet_safe_off", false, "\u{f011}"),
	}

	local w_pt = cfg.switch(g_mech, it, "treads_en", "x6_it_treads", true, "\u{f54b}", "x6_it_treads_tip", on_sync)
	local gear_pt = cfg.gear(w_pt, "x6_it_g_treads")
	local pt_deps = {
		cfg.switch(gear_pt, it, "treads_cast", "x6_it_treads_cast", true, "\u{f0d0}"),
		cfg.switch(gear_pt, it, "treads_heal", "x6_it_treads_heal", true, "\u{f004}"),
		cfg.slider(gear_pt, it, "treads_low_hp", "x6_it_treads_hp", 0, 60, 30, "%d%%", "\u{f132}"),
		cfg.combo(gear_pt, it, "treads_default", "x6_it_treads_def", { "x6_pt_auto", "x6_pt_prev", "x6_pt_str", "x6_pt_agi", "x6_pt_int" }, 1, "\u{f021}"),
	}

	local w_buff = cfg.switch(g_buff, it, "buff_master", "x6_it_buff_master", true, "\u{f132}", nil, on_sync)
	local gear_buff = cfg.gear(w_buff, "x6_it_g_buff")
	local buff_sliders = {
		{ id = "satanic", w = cfg.slider(gear_buff, it, "satanic_hp", "x6_it_satanic_hp", 15, 85, 60, "%d%%", "\u{f004}") },
		{ id = "bloodstone", w = cfg.slider(gear_buff, it, "bloodstone_hp", "x6_it_bloodstone_hp", 20, 95, 80, "%d%%", "\u{f004}") },
		{ id = "crozier", w = cfg.slider(gear_buff, it, "crozier_hp", "x6_it_crozier_hp", 20, 100, 100, "%d%%", "\u{f004}") },
		{ id = "blademail", w = cfg.slider(gear_buff, it, "blademail_hp", "x6_it_blademail_hp", 20, 100, 90, "%d%%", "\u{f004}") },
		{ id = "auras", w = cfg.slider(gear_buff, it, "auras_hp", "x6_it_auras_hp", 20, 100, 85, "%d%%", "\u{f004}") },
		{ id = "shields", w = cfg.slider(gear_buff, it, "shields_hp", "x6_it_shields_hp", 20, 100, 100, "%d%%", "\u{f004}") },
	}
	local ms_buff = cfg.multi_select_raw(g_buff, "x6_it_ms_buff", BUFF_ITEMS, true, "x6_it_ms_buff_tip")

	sync = function()
		local on = v.core.enabled
		local heal_on = on and it.heal_master
		local buff_on = on and it.buff_master
		local arm_on = on and it.armlet_en
		local pt_on = on and it.treads_en

		w_heal:Disabled(not on)
		ms_heal:Disabled(not heal_on)
		w_buff:Disabled(not on)
		ms_buff:Disabled(not buff_on)
		w_arm:Disabled(not on)
		w_pt:Disabled(not on)

		for i = 1, #HEAL_MAP do
			local e = HEAL_MAP[i]
			it[e[2]] = it.heal_master and ms_heal:Get(e[1])
		end
		for i = 1, #BUFF_MAP do
			local e = BUFF_MAP[i]
			it[e[2]] = it.buff_master and ms_buff:Get(e[1])
		end
		for i = 1, #heal_sliders do
			local s = heal_sliders[i]
			s.w:Disabled(not (heal_on and ms_heal:Get(s.id)))
		end
		for i = 1, #buff_sliders do
			local s = buff_sliders[i]
			s.w:Disabled(not (buff_on and ms_buff:Get(s.id)))
		end
		for i = 1, #arm_deps do arm_deps[i]:Disabled(not arm_on) end
		for i = 1, #pt_deps do pt_deps[i]:Disabled(not pt_on) end
	end

	ms_heal:SetCallback(sync, true)
	ms_buff:SetCallback(sync, true)
	sync()
	api.add_refresh(sync)
end

local function build_overlay(v, api)
	local page = api.make_tab("1x6 Next", "Overlay", "\u{f06e}")
	local g_main = cfg.group(page, "x6_grp_overlay_main", Enum.GroupSide.Left)
	local g_hud = cfg.group(page, "x6_grp_overlay_hud", Enum.GroupSide.Right)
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
	children[#children + 1] = cfg.switch(g_hud, v.overlay, "lethal_hud", "x6_ov_lethal", true, "\u{f54c}", "x6_ov_lethal_tip")
	children[#children + 1] = cfg.switch(g_hud, v.overlay, "farm_hud", "x6_ov_farm_hud", true, "\u{f0c0}", "x6_ov_farm_hud_tip")
	children[#children + 1] = cfg.slider(g_size, v.overlay, "icon_size", "x6_ov_icon_size", 16, 36, 22, "%d px", "\u{f065}")
	children[#children + 1] = cfg.slider(g_size, v.overlay, "ov_item_size", "x6_ov_item_size", 14, 32, 18, "%d px", "\u{f065}")

	api.add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_dodger(v, api)
	local page = api.make_tab("1x6 Next", "Dodger", "\u{f3ed}")
	local g_main = cfg.group(page, "x6_grp_dodger_main", Enum.GroupSide.Left)
	local g_tools = cfg.group(page, "x6_grp_dodger_tools", Enum.GroupSide.Right)

	local deps = {}
	local ai_deps = {}
	local function sync()
		local on = v.core.enabled and v.dodger.enabled
		for i = 1, #deps do deps[i]:Disabled(not on) end
		local ai_on = on and v.dodger.anti_init
		for i = 1, #ai_deps do ai_deps[i]:Disabled(not ai_on) end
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
	deps[#deps + 1] = cfg.switch(g_main, v.dodger, "creep_dispel", "x6_dg_creep_dispel", false, "\u{f2f1}", "x6_dg_creep_dispel_tip")
	deps[#deps + 1] = cfg.switch(g_main, v.dodger, "creep_dodge", "x6_dg_creep_dodge", false, "\u{f554}", "x6_dg_creep_dodge_tip")
	local w_ai = cfg.switch(g_main, v.dodger, "anti_init", "x6_dg_anti_init", true, "\u{f0e7}", "x6_dg_anti_init_tip", sync)
	deps[#deps + 1] = w_ai
	local g_ai = cfg.gear(w_ai, "x6_dg_anti_init_gear")
	ai_deps[#ai_deps + 1] = cfg.slider(g_ai, v.dodger, "anti_init_range", "x6_dg_anti_init_range", 350, 900, 650, "%d", "\u{f1ce}")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "items", "x6_dg_items", true, "\u{f0b1}")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "spells", "x6_dg_spells", true, "\u{f0d0}")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "use_bkb", "x6_dg_bkb", true, "\u{f132}", "x6_dg_bkb_tip")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "use_blink", "x6_dg_blink", true, "\u{f0e7}", "x6_dg_blink_tip")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "use_sidestep", "x6_dg_sidestep", true, "\u{f554}", "x6_dg_sidestep_tip")
	deps[#deps + 1] = cfg.switch(g_tools, v.dodger, "draw_debug", "x6_dg_visual", true, "\u{f06e}", "x6_dg_visual_tip")

	api.add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_chain(v, api)
	local page = api.make_tab("1x6 Next", "Chain Control", "\u{f0c1}")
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

	api.add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_utility(v, api)
	local page = api.make_tab("1x6 Next", "Utility", "\u{f0ad}")
	local g_main = cfg.group(page, "x6_grp_util_main", Enum.GroupSide.Left)
	local g_spec = cfg.group(page, "x6_grp_util_special", Enum.GroupSide.Right)
	local util = use("features.utility")

	local deps = {}
	local midas_deps = {}
	local dust_deps = {}
	local orbs_deps = {}
	local draft_deps = {}
	local treas_deps = {}
	local gray_deps = {}
	local illu_deps = {}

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
		local gp_on = on and v.utility.gray_autopick
		for i = 1, #gray_deps do gray_deps[i]:Disabled(not gp_on) end
		local il_on = on and v.utility.illusion_farm
		for i = 1, #illu_deps do illu_deps[i]:Disabled(not il_on) end
	end

	local w_en = cfg.switch(g_main, v.utility, "enabled", "x6_ut_enable", true, "\u{f0ad}", "x6_ut_enable_tip", sync)

	local w_midas = cfg.switch(g_main, v.utility, "midas", "x6_ut_midas", true, "\u{f51e}", "x6_ut_midas_tip", sync)
	deps[#deps + 1] = w_midas
	local g_midas = cfg.gear(w_midas, "x6_ut_midas_gear")
	midas_deps[#midas_deps + 1] = cfg.slider(g_midas, v.utility, "midas_min_blue", "x6_ut_midas_min_blue", 2, 15, 6, "%d", "\u{f51e}", "x6_ut_midas_min_blue_tip")
	midas_deps[#midas_deps + 1] = cfg.switch(g_midas, v.utility, "midas_keep_invis", "x6_ut_midas_invis", true, "\u{f070}")

	deps[#deps + 1] = cfg.switch(g_main, v.utility, "gadget_refresh", "x6_ut_gadget", false, "\u{f0e7}", "x6_ut_gadget_tip")
	local w_dust = cfg.switch(g_main, v.utility, "dust", "x6_ut_dust", true, "\u{f06e}", "x6_ut_dust_tip", sync)
	deps[#deps + 1] = w_dust
	local g_dust = cfg.gear(w_dust, "x6_ut_dust_gear")
	dust_deps[#dust_deps + 1] = cfg.switch(g_dust, v.utility, "dust_on_vanish", "x6_ut_dust_vanish", true, "\u{f06e}", "x6_ut_dust_vanish_tip")
	dust_deps[#dust_deps + 1] = cfg.switch(g_dust, v.utility, "dust_keep_invis", "x6_ut_dust_invis", true, "\u{f070}")

	local w_orbs = cfg.switch(g_main, v.utility, "orbs", "x6_ut_orbs", true, "\u{f111}", "x6_ut_orbs_tip", sync)
	deps[#deps + 1] = w_orbs
	local g_orbs = cfg.gear(w_orbs, "x6_ut_orbs_gear")
	orbs_deps[#orbs_deps + 1] = cfg.slider(g_orbs, v.utility, "orbs_delay", "x6_ut_orbs_delay", 0, 30, 2, "%d s", "\u{f2f2}", "x6_ut_orbs_delay_tip")
	orbs_deps[#orbs_deps + 1] = cfg.switch(g_orbs, v.utility, "orbs_deliver", "x6_ut_orbs_deliver", true, "\u{f48b}", "x6_ut_orbs_deliver_tip")
	deps[#deps + 1] = cfg.switch(g_main, v.utility, "courier_burst", "x6_ut_cour_burst", true, "\u{f48b}", "x6_ut_cour_burst_tip")

	local w_ilf = cfg.switch(g_main, v.utility, "illusion_farm", "x6_ut_illu_farm", false, "\u{f1bb}", "x6_ut_illu_farm_tip", sync)
	deps[#deps + 1] = w_ilf
	local g_ilf = cfg.gear(w_ilf, "x6_ut_illu_farm_gear")
	illu_deps[#illu_deps + 1] = cfg.combo(g_ilf, v.utility, "illusion_farm_mode", "x6_farm_mode", { "x6_farm_mode_pack", "x6_farm_mode_split" }, 1, "\u{f074}")
	illu_deps[#illu_deps + 1] = cfg.slider(g_ilf, v.utility, "illusion_farm_range", "x6_farm_range", 1200, 6000, 3000, "%d", "\u{f1ce}")
	illu_deps[#illu_deps + 1] = cfg.multi_select(g_ilf, v.utility, "illusion_farm_tiers", "x6_farm_tiers", use("ui.menu_hero_abilities").CAMP_TIER_ITEMS, true, "x6_farm_tiers_tip")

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

	local gray_keys = {
		"x6_ut_gray_none", "x6_ut_gray_damage", "x6_ut_gray_health", "x6_ut_gray_mana",
		"x6_ut_gray_armor", "x6_ut_gray_stats", "x6_ut_gray_spelldamage", "x6_ut_gray_movespeed",
		"x6_ut_gray_lifesteal", "x6_ut_gray_speed", "x6_ut_gray_income", "x6_ut_gray_magicresist",
		"x6_ut_gray_aoe_damage", "x6_ut_gray_javelin", "x6_ut_gray_spell_proc", "x6_ut_gray_control_shield",
	}
	local w_gprio = cfg.combo(g_spec, v.utility, "gray_prio", "x6_ut_gray_prio", gray_keys, 0, "\u{f005}", "x6_ut_gray_prio_tip")
	w_gprio:Unsafe(true)
	gray_deps[#gray_deps + 1] = w_gprio
	local w_gap = cfg.switch(g_spec, v.utility, "gray_autopick", "x6_ut_gray_autopick", false, "\u{f058}", "x6_ut_gray_autopick_tip", sync)
	w_gap:Unsafe(true)
	deps[#deps + 1] = w_gap

	api.add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_fow(v, api)
	local page = api.make_tab("1x6 Next", "FoW Radar", "\u{f05b}")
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

	local w_tp = cfg.switch(g_main, v.fow, "tp", "x6_fow_tp", true, "\u{f135}", "x6_fow_tp_tip", sync)
	deps[#deps + 1] = w_tp
	local g_tp = cfg.gear(w_tp, "x6_fow_tp_gear")
	w_tp_dur = cfg.slider(g_tp, v.fow, "tp_duration", "x6_fow_tp_dur", 1, 20, 7, "%d s", "\u{f2f2}", "x6_fow_tp_dur_tip")

	deps[#deps + 1] = cfg.switch(g_main, v.fow, "wards", "x6_fow_wards", true, "\u{f06e}", "x6_fow_wards_tip")

	deps[#deps + 1] = cfg.switch(g_map, v.fow, "smoke", "x6_fow_smoke", true, "\u{f72e}", "x6_fow_smoke_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "blinks", "x6_fow_blinks", true, "\u{f0e7}", "x6_fow_blinks_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "misc", "x6_fow_misc", true, "\u{f6e3}", "x6_fow_misc_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "activity", "x6_fow_activity", true, "\u{f201}", "x6_fow_activity_tip")
	deps[#deps + 1] = cfg.switch(g_map, v.fow, "voice_radius", "x6_fow_voice", true, "\u{f130}", "x6_fow_voice_tip")

	api.add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_meta(v, api)
	local page = api.make_tab("1x6 Next", "Meta Advisor", "\u{f080}")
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

	api.add_refresh(function()
		w_en:Disabled(not v.core.enabled)
		sync()
	end)
end

local function build_pve_farm(v, api)
	local page = api.make_tab("1x6 Next", "PvE & Farm", "\u{f1bb}")
	local g_pve = cfg.group(page, "x6_grp_pve_combo", Enum.GroupSide.Left)
	local g_afk = cfg.group(page, "x6_grp_afk_farm", Enum.GroupSide.Right)
	local pve = v.pve
	local farm = v.farm

	local pve_deps = {}
	local afk_deps = {}
	local function sync()
		local on = v.core.enabled
		local pve_on = on and pve.enabled
		local afk_on = on and farm.afk_enabled
		for i = 1, #pve_deps do pve_deps[i]:Disabled(not pve_on) end
		for i = 1, #afk_deps do afk_deps[i]:Disabled(not afk_on) end
	end

	local w_pve_en = cfg.switch(g_pve, pve, "enabled", "x6_pve_enable", true, "\u{f0e7}", "x6_pve_enable_tip", sync)
	local w_pve_key = cfg.bind(g_pve, pve, "key_bind", "x6_pve_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}", "x6_pve_key_tip", "x6_pve_bind_name", false)
	cfg.bind_codes(w_pve_key, pve, "key_code")
	pve_deps[#pve_deps + 1] = w_pve_key
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve, pve, "use_items", "x6_pve_items", true, "\u{f0b1}")
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve, pve, "use_spells", "x6_pve_spells", true, "\u{f0d0}")
	pve_deps[#pve_deps + 1] = cfg.combo(g_pve, pve, "ult_mode", "x6_pve_ult_mode", { "x6_pve_ult_boss", "x6_pve_ult_never", "x6_pve_ult_always" }, 0, "\u{f005}", "x6_pve_ult_mode_tip")
	local g_pve_opt = cfg.gear(w_pve_en, "x6_pve_gear")
	pve_deps[#pve_deps + 1] = cfg.slider(g_pve_opt, pve, "range", "x6_pve_range", 600, 1800, 1200, "%d", "\u{f1ce}")
	pve_deps[#pve_deps + 1] = cfg.slider(g_pve_opt, pve, "hover_radius", "x6_pve_hover_r", 100, 400, 220, "%d", "\u{f05b}", "x6_pve_hover_r_tip")
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve_opt, pve, "include_patrols", "x6_pve_patrols", true, "\u{f0c0}")
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve_opt, pve, "include_neutrals", "x6_pve_neutrals", false, "\u{f1bb}")
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve_opt, pve, "use_bkb", "x6_pve_bkb", false, "\u{f132}", "x6_pve_bkb_tip")
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve_opt, pve, "use_blink", "x6_pve_blink", false, "\u{f0e7}")
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve_opt, pve, "orbwalk", "x6_pve_orbwalk", true, "\u{f54b}")
	pve_deps[#pve_deps + 1] = cfg.switch(g_pve_opt, pve, "draw_target", "x6_pve_draw", true, "\u{f06e}")

	local w_afk_en = cfg.switch(g_afk, farm, "afk_enabled", "x6_afk_enable", false, "\u{f1bb}", "x6_afk_enable_tip", function(on)
		use("features.afk_farm").set_enabled(on)
		sync()
	end)
	local w_afk_key = cfg.bind(g_afk, farm, "afk_key_bind", "x6_afk_key", Enum.ButtonCode.KEY_NONE, "\u{f11c}", "x6_afk_key_tip", "x6_afk_bind_name", true)
	cfg.bind_codes(w_afk_key, farm, "afk_key_code")
	afk_deps[#afk_deps + 1] = w_afk_key
	afk_deps[#afk_deps + 1] = cfg.slider(g_afk, farm, "afk_base_lead", "x6_afk_base_lead", 5, 25, 10, "%d s", "\u{f017}", "x6_afk_base_lead_tip")
	afk_deps[#afk_deps + 1] = cfg.switch(g_afk, farm, "afk_use_tp", "x6_afk_tp", true, "\u{f135}", "x6_afk_tp_tip")
	afk_deps[#afk_deps + 1] = cfg.switch(g_afk, farm, "afk_spells", "x6_afk_spells", true, "\u{f0d0}")
	afk_deps[#afk_deps + 1] = cfg.switch(g_afk, farm, "afk_items", "x6_afk_items", true, "\u{f0b1}")
	local g_afk_opt = cfg.gear(w_afk_en, "x6_afk_gear")
	afk_deps[#afk_deps + 1] = cfg.slider(g_afk_opt, farm, "afk_max_range", "x6_farm_range", 1200, 6000, 3200, "%d", "\u{f1ce}")
	afk_deps[#afk_deps + 1] = cfg.multi_select(g_afk_opt, farm, "afk_tiers", "x6_farm_tiers", use("ui.menu_hero_abilities").CAMP_TIER_ITEMS, true, "x6_farm_tiers_tip")
	afk_deps[#afk_deps + 1] = cfg.slider(g_afk_opt, farm, "afk_heal_hp", "x6_afk_heal_hp", 15, 70, 35, "%d%%", "\u{f004}")
	afk_deps[#afk_deps + 1] = cfg.slider(g_afk_opt, farm, "afk_min_mana", "x6_afk_min_mana", 0, 80, 30, "%d%%", "\u{f043}")
	afk_deps[#afk_deps + 1] = cfg.slider(g_afk_opt, farm, "afk_danger_range", "x6_afk_danger", 600, 2000, 1100, "%d", "\u{f071}")
	afk_deps[#afk_deps + 1] = cfg.switch(g_afk_opt, farm, "afk_bounty", "x6_afk_bounty", true, "\u{f51e}")
	afk_deps[#afk_deps + 1] = cfg.switch(g_afk_opt, farm, "afk_fight_duel", "x6_afk_duel", true, "\u{f0e7}")
	afk_deps[#afk_deps + 1] = cfg.switch(g_afk_opt, farm, "afk_ult_boss", "x6_afk_ult_boss", true, "\u{f005}")

	api.add_refresh(function()
		w_pve_en:Disabled(not v.core.enabled)
		w_afk_en:Disabled(not v.core.enabled)
		sync()
	end)
end

function M.build_all(v, api)
	build_core(v, api)
	build_items(v, api)
	build_overlay(v, api)
	build_dodger(v, api)
	build_chain(v, api)
	build_utility(v, api)
	build_pve_farm(v, api)
	build_fow(v, api)
	build_meta(v, api)
end

return M
