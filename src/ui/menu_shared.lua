local cfg = use("core.cfg")

local M = {}

function M.build_all(v, api)
	local function build_core(v)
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
		local page = api.make_tab("1x6 Next", "Items", "\u{f0b1}")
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

		api.add_refresh(sync)
	end

	local function build_overlay(v)
		local page = api.make_tab("1x6 Next", "Overlay", "\u{f06e}")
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

		api.add_refresh(function()
			w_en:Disabled(not v.core.enabled)
			sync()
		end)
	end

	local function build_dodger(v)
		local page = api.make_tab("1x6 Next", "Dodger", "\u{f3ed}")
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

		api.add_refresh(function()
			w_en:Disabled(not v.core.enabled)
			sync()
		end)
	end

	local function build_chain(v)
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

	local function build_utility(v)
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

		api.add_refresh(function()
			w_en:Disabled(not v.core.enabled)
			sync()
		end)
	end

	local function build_fow(v)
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

		api.add_refresh(function()
			w_en:Disabled(not v.core.enabled)
			sync()
		end)
	end

	local function build_meta(v)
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

		api.add_refresh(function()
			w_en:Disabled(not v.core.enabled)
			sync()
		end)
	end
	build_core(v)
	build_items(v)
	build_overlay(v)
	build_dodger(v)
	build_chain(v)
	build_utility(v)
	build_fow(v)
	build_meta(v)
end

return M
