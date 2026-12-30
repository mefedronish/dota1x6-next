local loc = use("core.loc")

local M = {}

M.v = {
	core = {
		enabled = true,
		pause_umbrella = false,
		humanizer = false,
		humanizer_queue = 1,
		humanizer_pause_ms = 250,
		humanizer_stop_ms = 750,
		humanizer_repeat_ms = 120,
		humanizer_allow_dodger = false,
		debug = false,
		profiler = false,
		profiler_hud = false,
		record_actions = false,
		net_interval = 0.5,
		hud_badges = true,
		auto_micro = true,
		disabled_items = {},
		clone_disabled_items = {},
	},
	overlay = {
		enabled = true,
		abilities = true,
		items = true,
		glyph = true,
		orb_progress = true,
		stats_cdr = true,
		lethal_hud = true,
		farm_hud = true,
		icon_size = 22,
		ov_item_size = 18,
	},
	dodger = {
		enabled = true,
		dodge_aoe = true,
		dodge_linear = true,
		auto_dispel = true,
		creep_dispel = false,
		creep_dodge = false,
		anti_init = true,
		anti_init_range = 650,
		items = true,
		spells = true,
		use_bkb = true,
		use_blink = true,
		use_sidestep = true,
		draw_debug = true,
		ui_key_code = Enum.ButtonCode.KEY_NONE,
	},
	chain = {
		enabled = true,
		padding = 0.06,
		linken = true,
		silence = true,
		items = true,
		spells = true,
		root = true,
		visual = true,
		hold_key_code = Enum.ButtonCode.KEY_NONE,
	},
	utility = {
		enabled = true,
		midas = true,
		midas_min_blue = 6,
		midas_keep_invis = true,
		dust = true,
		dust_on_vanish = true,
		dust_keep_invis = true,
		orbs = true,
		orbs_delay = 2,
		orbs_deliver = true,
		courier_burst = true,
		illusion_farm = false,
		illusion_farm_mode = 1,
		illusion_farm_range = 3000,
		illusion_farm_tiers = { easy = true, medium = true, hard = true, ancient = false },
		gadget_refresh = false,
		draft = false,
		draft_heroes = {},
		draft_delay = 0.6,
		treasure = true,
		treasure_autodig = false,
		gray_prio = 0,
		gray_autopick = false,
		snatch = true,
		sprout_escape = true,
	},
	fow = {
		enabled = true,
		orbs = true,
		orbs_duration = 7,
		cleave = true,
		cleave_duration = 7,
		tp = true,
		tp_duration = 7,
		smoke = true,
		blinks = true,
		misc = true,
		wards = true,
		activity = true,
		voice_radius = true,
		minimap = true,
		world = true,
	},
	meta = {
		enabled = true,
		pick = true,
		match = true,
		shop_only = false,
		lobby_scout = true,
		scale = 100,
	},
	items = {
		heal_master = true,
		buff_master = true,
		locket_en = true,
		locket_charges = 8,
		locket_low_hp = 20,
		wand_en = true,
		wand_charges = 8,
		wand_hp = 35,
		meka_en = true,
		meka_hp = 55,
		emg_en = true,
		emg_hp = 25,
		satanic_en = true,
		satanic_hp = 60,
		bloodstone_en = true,
		bloodstone_hp = 80,
		crozier_en = true,
		crozier_hp = 100,
		blademail_en = true,
		blademail_hp = 90,
		auras_en = true,
		auras_hp = 85,
		shields_en = true,
		shields_hp = 100,
		octarine_en = true,
		mana_en = true,
		mana_pct = 55,
		armlet_en = true,
		armlet_hp = 320,
		armlet_margin = 95,
		armlet_combo = true,
		armlet_safe_off = false,
		treads_en = true,
		treads_cast = true,
		treads_heal = true,
		treads_low_hp = 30,
		treads_default = 1,
		phase_en = true,
		bottle_en = true,
		bottle_pct = 70,
	},
	pve = {
		enabled = true,
		key_code = Enum.ButtonCode.KEY_NONE,
		key_code_alt = Enum.ButtonCode.KEY_NONE,
		use_items = true,
		use_spells = true,
		ult_mode = 0,
		range = 1200,
		hover_radius = 220,
		include_patrols = true,
		include_neutrals = false,
		use_bkb = false,
		use_blink = false,
		orbwalk = true,
		draw_target = true,
	},
	farm = {
		afk_enabled = false,
		afk_key_code = Enum.ButtonCode.KEY_NONE,
		afk_key_code_alt = Enum.ButtonCode.KEY_NONE,
		afk_base_lead = 10,
		afk_use_tp = true,
		afk_spells = true,
		afk_items = true,
		afk_max_range = 3200,
		afk_tiers = { easy = true, medium = true, hard = true, ancient = false },
		afk_heal_hp = 35,
		afk_min_mana = 30,
		afk_danger_range = 1100,
		afk_bounty = true,
		afk_fight_duel = true,
		afk_ult_boss = true,
	},
	heroes = use("core.cfg_heroes"),
}

M.w = {}

function M.group(page, key, side, label_key)
	local g = page:Create(key, side)
	loc.label(g, label_key or key)
	return g
end

function M.gear(widget, key, glyph)
	local gear = widget:Gear(key, glyph or "\u{f013}")
	loc.label(gear, key)
	return gear
end

function M.switch(parent, tbl, field, key, default, icon, tip_key, on_change)
	local w = parent:Switch(key, default, icon or "\u{f00c}")
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	w:SetCallback(function(this)
		local val = this:Get()
		tbl[field] = val
		if on_change then on_change(val, this) end
	end, true)
	return w
end

function M.slider(parent, tbl, field, key, min_v, max_v, default, fmt, icon, tip_key, on_change)
	local w = parent:Slider(key, min_v, max_v, default, fmt)
	if icon then w:Icon(icon) end
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	w:SetCallback(function(this)
		local val = this:Get()
		tbl[field] = val
		if on_change then on_change(val, this) end
	end, true)
	return w
end

function M.combo(parent, tbl, field, key, item_keys, default, icon, tip_key, on_change)
	local w = parent:Combo(key, loc.combo_items(item_keys), default or 0)
	if icon then w:Icon(icon) end
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	loc.combo(w, item_keys)
	w:SetCallback(function(this)
		local val = this:Get()
		tbl[field] = val
		if on_change then on_change(val, this) end
	end, true)
	return w
end

function M.combo_raw(parent, tbl, field, key, items, default, icon, tip_key, on_change)
	local w = parent:Combo(key, items, default or 0)
	if icon then w:Icon(icon) end
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	w:SetCallback(function(this)
		local val = this:Get()
		tbl[field] = val
		if on_change then on_change(val, this) end
	end, true)
	return w
end

function M.bind(parent, tbl, field, key, default_code, icon, tip_key, prop_key, is_toggle)
	local w = parent:Bind(key, default_code or Enum.ButtonCode.KEY_NONE, icon or "\u{f11c}")
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	if prop_key then loc.bind_prop(w, prop_key, is_toggle) end
	tbl[field] = w
	return w
end

function M.bind_codes(widget, tbl, field)
	widget:SetCallback(function(this)
		tbl[field], tbl[field .. "_alt"] = this:Buttons()
	end, true)
end

function M.label(parent, key, icon, text)
	local w = parent:Label(key, icon or "\u{f05a}")
	loc.label(w, key, text)
	return w
end

function M.button(parent, key, callback, icon, tip_key)
	local w = parent:Button(key, callback, false, 1.0)
	if icon then w:Icon(icon) end
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	return w
end

function M.multi_select(parent, tbl, field, key, items, expanded, tip_key, on_change)
	local w = parent:MultiSelect(key, items, expanded ~= false)
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	tbl[field] = tbl[field] or {}
	w:SetCallback(function(this)
		local map = tbl[field]
		for i = 1, #items do
			local id = items[i][1]
			map[id] = this:Get(id)
		end
		if on_change then on_change(map, this) end
	end, true)
	return w
end

function M.multi_select_order(parent, tbl, field, key, items, expanded, tip_key, on_change)
	local w = parent:MultiSelect(key, items, expanded ~= false)
	w:DragAllowed(true)
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	tbl[field] = {}
	w:SetCallback(function(this)
		local list = this:ListEnabled() or {}
		tbl[field] = list
		if on_change then on_change(list, this) end
	end, true)
	return w
end

function M.multi_select_raw(parent, key, items, expanded, tip_key, on_change)
	local w = parent:MultiSelect(key, items, expanded ~= false)
	loc.label(w, key)
	if tip_key then loc.tip(w, tip_key) end
	if on_change then w:SetCallback(on_change, true) end
	return w
end

return M
