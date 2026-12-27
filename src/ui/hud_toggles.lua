local cfg = use("core.cfg")
local net = use("core.net")
local ctx = use("core.ctx")
local loc = use("core.loc")
local store = use("core.store")
local combat = use("heroes.combat_core")

local M = {}

local C = {
	BG_ON = Color(6, 16, 10, 225),
	BD_ON = Color(75, 190, 112, 180),
	TX_ON = Color(150, 240, 175, 255),
	BG_OFF = Color(26, 8, 10, 230),
	BD_OFF = Color(210, 80, 85, 190),
	TX_OFF = Color(255, 135, 135, 255),
}

local BADGE_W = 24
local BADGE_H = 12
local MAX_ABIL_SLOTS = 9
local INV_SLOTS = {
	{ idx = 0, name = "inventory_slot_0" },
	{ idx = 1, name = "inventory_slot_1" },
	{ idx = 2, name = "inventory_slot_2" },
	{ idx = 3, name = "inventory_slot_3" },
	{ idx = 4, name = "inventory_slot_4" },
	{ idx = 5, name = "inventory_slot_5" },
	{ idx = 16, name = "inventory_neutral_slot" },
}

local COMBO_HUD_ITEMS = {
	blink = true,
	arcane_blink = true,
	swift_blink = true,
	overwhelming_blink = true,
	fallen_sky = true,
	harpoon = true,
	hurricane_pike = true,
	force_staff = true,
	patrol_warp_amulet = true,
	sheepstick = true,
	abyssal_blade = true,
	orchid = true,
	bloodthorn = true,
	rod_of_atos = true,
	gungir = true,
	cyclone = true,
	wind_waker = true,
	heavens_halberd = true,
	nullifier = true,
	diffusal_blade = true,
	disperser = true,
	skypiercer = true,
	patrol_trap = true,
	ethereal_blade = true,
	dagon = true,
	veil_of_discord = true,
	shivas_guard = true,
	phylactery = true,
	starforge_seal = true,
	caduceus = true,
	angels_demise = true,
	alchemist_gold_khanda = true,
	alchemist_gold_shiva = true,
	meteor_hammer = true,
	soul_ring = true,
	muerta_mercy = true,
	muerta_mercy_and_grace = true,
	muerta_mercy_and_grace_full = true,
	urn_of_shadows = true,
	spirit_vessel = true,
	blood_grenade = true,
	bloodslinger = true,
	essence_distiller = true,
	celestial_spear = true,
	spell_breaker = true,
	black_king_bar = true,
	minotaur_horn = true,
	manta = true,
	mjollnir = true,
	mask_of_madness = true,
	satanic = true,
	blade_mail = true,
	bloodstone = true,
	crellas_crozier = true,
	silver_edge = true,
	invis_sword = true,
	ancient_janggo = true,
	boots_of_bearing = true,
	octarine_core = true,
	alchemist_gold_satanic = true,
	alchemist_gold_octarine = true,
	patrol_necro = true,
	crimson_guard = true,
	pipe = true,
	patrol_restrained_orb = true,
	alchemist_gold_daedalus = true,
	alchemist_gold_cuirass = true,
	alchemist_gold_skadi = true,
	alchemist_gold_heart = true,
	solar_crest = true,
	pavise = true,
	butterfly = true,
	orb_of_corrosion = true,
	wraith_aura = true,
	ash_legion_shield = true,
	lotus_orb = true,
	gale_guard = true,
	crippling_crossbow = true,
	essence_ring = true,
	flayers_bota = true,
	kobold_cup = true,
	medallion_of_courage = true,
	rippers_lash = true,
	unstable_wand = true,
	dagger_of_ristul = true,
}

local ST = {
	font = nil,
	next_scan = 0,
	next_check = 0,
	last_hero = nil,
	cached_unit = nil,
	cached_is_clone = false,
	last_unit_idx = -1,
	last_ab0_idx = -1,
	last_is_clone = false,
	last_sig = nil,
	last_sw = 0,
	last_sh = 0,
	ab_root = nil,
	inv_root = nil,
	ab_panels = {},
	ab_btns = {},
	inv_panels = {},
	vis_abs = {},
	badges = {},
	n_badges = 0,
	hero_ms = {},
	hero_ab_map = {},
	hero_switches = {},
	armlet_switch = nil,
	suppress_sync = false,
	press = nil,
	last_click_t = 0,
	last_txt_on = nil,
	last_txt_off = nil,
	sz_on = nil,
	sz_off = nil,
	last_ab_on = nil,
	last_ab_off = nil,
	sz_ab_on = nil,
	sz_ab_off = nil,
}

local function load_clone_disabled()
	local raw_it = store.read_str("x6_next_hud", "clone_disabled_items", "")
	local map_it = cfg.v.core.clone_disabled_items
	if type(raw_it) == "string" and raw_it ~= "" then
		for key in raw_it:gmatch("[^;]+") do
			if key ~= "" then map_it[key] = true end
		end
	end
	local raw_ab = store.read_str("x6_next_hud", "clone_disabled_abilities", "")
	local aw = cfg.v.heroes.arc_warden
	if aw ~= nil and type(raw_ab) == "string" and raw_ab ~= "" then
		aw.clone_disabled_abilities = aw.clone_disabled_abilities or {}
		for key in raw_ab:gmatch("[^;]+") do
			if key ~= "" then aw.clone_disabled_abilities[key] = true end
		end
	end
end

local function save_clone_disabled()
	local li = {}
	for k, v in pairs(cfg.v.core.clone_disabled_items) do
		if v == true then li[#li + 1] = k end
	end
	table.sort(li)
	store.write_str("x6_next_hud", "clone_disabled_items", table.concat(li, ";"))

	local la = {}
	local aw = cfg.v.heroes.arc_warden
	if aw ~= nil and aw.clone_disabled_abilities ~= nil then
		for k, v in pairs(aw.clone_disabled_abilities) do
			if v == true then la[#la + 1] = k end
		end
	end
	table.sort(la)
	store.write_str("x6_next_hud", "clone_disabled_abilities", table.concat(la, ";"))
end

function M.register_armlet_switch(w_switch)
	ST.armlet_switch = w_switch
end

local function is_local_clone(u, me)
	if u == nil or u == me or not Entity.IsEntity(u) or not Entity.IsAlive(u) or not Entity.IsSameTeam(u, me) then
		return false
	end
	if NPC.GetUnitName(u) ~= "npc_dota_hero_arc_warden" then return false end
	local mod = NPC.GetModifier(u, "modifier_arc_warden_tempest_double") or NPC.GetModifier(u, "modifier_arc_warden_tempest_double_custom")
	return mod ~= nil and (Entity.GetOwner(u) == me or Modifier.GetCaster(mod) == me)
end

local function get_active_unit(player, me)
	local sel = player ~= nil and Player.GetSelectedUnits(player) or nil
	if sel == nil or #sel == 0 or sel[1] == me then
		return me, false
	end
	if is_local_clone(sel[1], me) then
		return sel[1], true
	end
	return nil, false
end

local function load_disabled_items()
	local raw = store.read_str("x6_next_hud", "disabled_items", "")
	local map = cfg.v.core.disabled_items
	if type(raw) == "string" and raw ~= "" then
		for key in raw:gmatch("[^;]+") do
			if key ~= "" then
				map[key] = true
			end
		end
	end
end

local function save_disabled_items()
	local list = {}
	for k, v in pairs(cfg.v.core.disabled_items) do
		if v == true then
			list[#list + 1] = k
		end
	end
	table.sort(list)
	store.write_str("x6_next_hud", "disabled_items", table.concat(list, ";"))
end

function M.register_hero_ms(hero_name, ms_widget, ab_map)
	ST.hero_ms[hero_name] = ms_widget
	ST.hero_ab_map[hero_name] = ab_map
	local hcfg = cfg.v.heroes[hero_name]
	if hcfg and ms_widget and ab_map then
		hcfg.disabled_abilities = hcfg.disabled_abilities or {}
		for ab_name, id in pairs(ab_map) do
			local on = ms_widget:Get(id)
			if on == false then
				hcfg.disabled_abilities[ab_name] = true
			else
				hcfg.disabled_abilities[ab_name] = nil
			end
		end
	end
end

function M.sync_hero_from_ms(hero_name, ms_map)
	if ST.suppress_sync then return end
	local hcfg = cfg.v.heroes[hero_name]
	local ab_map = ST.hero_ab_map[hero_name]
	if not hcfg or not ms_map or not ab_map then return end
	hcfg.disabled_abilities = hcfg.disabled_abilities or {}
	for ab_name, id in pairs(ab_map) do
		if ms_map[id] == false then
			hcfg.disabled_abilities[ab_name] = true
		else
			hcfg.disabled_abilities[ab_name] = nil
		end
	end
end

function M.register_hero_switch(hero_name, ab_name, w_switch)
	ST.hero_switches[hero_name] = ST.hero_switches[hero_name] or {}
	ST.hero_switches[hero_name][ab_name] = w_switch
	local hcfg = cfg.v.heroes[hero_name]
	if hcfg and w_switch then
		hcfg.disabled_abilities = hcfg.disabled_abilities or {}
		if w_switch:Get() == false then
			hcfg.disabled_abilities[ab_name] = true
		else
			hcfg.disabled_abilities[ab_name] = nil
		end
	end
end

function M.sync_hero_switch(hero_name, ab_name, on)
	if ST.suppress_sync then return end
	local hcfg = cfg.v.heroes[hero_name]
	if not hcfg then return end
	hcfg.disabled_abilities = hcfg.disabled_abilities or {}
	if on == false then
		hcfg.disabled_abilities[ab_name] = true
	else
		hcfg.disabled_abilities[ab_name] = nil
	end
end

local function get_hero_id(me_name)
	if type(me_name) ~= "string" then return nil end
	return me_name:gsub("^npc_dota_hero_", "")
end

local function get_hero_cfg(hero_name)
	return cfg.v.heroes[hero_name] or cfg.v.heroes.universal
end

local SKIP_ABS = {
	generic_hidden = true,
	ability_capture = true,
	custom_ability_dust = true,
	custom_ability_observer = true,
	custom_ability_sentry = true,
	custom_ability_smoke = true,
	mid_teleport = true,
	attribute_bonus = true,
	high_five = true,
	high_five_custom = true,
	donate_pet_ability = true,
	custom_bkb_effects = true,
	custom_general_talents = true,
	generic_aoe_damage = true,
	ability_lamp_use = true,
	ability_pluck_famango = true,
	twin_gate_portal_warp = true,
	abyssal_underlord_portal_warp = true,
	guild_banner = true,
	special_bonus = true,
	twin_gate = true,
	portal_warp = true,
}

local NO_BADGE_ABS = {
	morphling_morph_agi_custom = true,
	morphling_morph_str_custom = true,
	morphling_morph_replicate_custom = true,
	broodmother_spin_web_destroy_custom = true,
	bane_nightmare_end_custom = true,
	monkey_king_primal_spring_early_custom = true,
	sandking_burrowstrike_custom_legendary_exit = true,
}

local function should_skip_ab_name(name)
	if name == "" or SKIP_ABS[name] then return true end
	if name:sub(1, 15) == "custom_ability_" or name:sub(1, 14) == "special_bonus_" then return true end
	return false
end

local function is_toggleable_ability(ab)
	if ab == nil then return false end
	if Ability.IsHidden(ab) then return false end
	if Ability.IsInnatePassive(ab) and Ability.IsPassive(ab, false) then return false end
	if Ability.IsAttributes(ab) then return false end
	if Ability.IsPassive(ab, false) then return false end
	local name = Ability.GetName(ab) or ""
	if should_skip_ab_name(name) or NO_BADGE_ABS[name] then return false end
	return true
end

local function get_cached_panel(key, name)
	local p = ST[key]
	if net.is_panel_valid(p) then
		return p
	end
	p = net.find_panel(name)
	ST[key] = p
	return p
end

local function get_cached_child(cache, key, root, name, fallback_global)
	local p = cache[key]
	if net.is_panel_valid(p) then
		return p
	end
	p = root ~= nil and root:FindChildTraverse(name) or nil
	if p == nil and fallback_global then
		p = net.find_panel(name)
	end
	cache[key] = p
	return p
end

local function set_badge_pos(e, x0, y0, x1, y1)
	if e.x0 ~= x0 or e.y0 ~= y0 or e.x1 ~= x1 or e.y1 ~= y1 or e.p0 == nil or e.p1 == nil then
		e.x0 = x0
		e.y0 = y0
		e.x1 = x1
		e.y1 = y1
		e.p0 = Vec2(x0, y0)
		e.p1 = Vec2(x1, y1)
		e.tx_on_x = nil
		e.tx_off_x = nil
		e.tp_on = nil
		e.tp_off = nil
	end
end

local function compute_hud_sig(unit, unit_idx, is_clone)
	local scr = Render.ScreenSize()
	local sw = math.floor(scr.x)
	local sh = math.floor(scr.y)
	local sig = unit_idx * 131 + (is_clone and 17 or 3)
	sig = sig * 31 + sw
	sig = sig * 31 + sh
	for i = 0, 10 do
		local ab = NPC.GetAbilityByIndex(unit, i)
		sig = (sig * 31 + (ab ~= nil and (Entity.GetIndex(ab) or 0) or 0)) % 2147483647
	end
	for i = 1, #INV_SLOTS do
		local it = NPC.GetItemByIndex(unit, INV_SLOTS[i].idx)
		sig = (sig * 31 + (it ~= nil and (Entity.GetIndex(it) or 0) or 0)) % 2147483647
	end
	return sig, sw, sh
end

local function scan_hud(unit, now, is_clone, fast_rescan)
	local n = 0
	local badges = ST.badges

	local ab_root = get_cached_panel("ab_root", "AbilitiesAndStatBranch")
	if ab_root ~= nil then
		local vis_abs = ST.vis_abs
		local va_n = 0
		for i = 0, 23 do
			local ab = NPC.GetAbilityByIndex(unit, i)
			if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsAttributes(ab) and not (Ability.IsInnatePassive(ab) and Ability.IsPassive(ab, false)) then
				local aname = Ability.GetName(ab) or ""
				if not should_skip_ab_name(aname) then
					va_n = va_n + 1
					vis_abs[va_n] = ab
				end
			end
		end
		for i = va_n + 1, #vis_abs do
			vis_abs[i] = nil
		end

		for slot = 0, MAX_ABIL_SLOTS - 1 do
			local p = get_cached_child(ST.ab_panels, slot, ab_root, "Ability" .. tostring(slot), false)
			local ab = vis_abs[slot + 1]
			if p ~= nil and p:IsVisible() and ab ~= nil and is_toggleable_ability(ab) then
				local btn = get_cached_child(ST.ab_btns, slot, p, "AbilityButton", false) or p
				local b = btn:GetBounds(false)
				if b ~= nil and b.w > 12 and b.h > 12 and (b.x > 1 or b.y > 1) then
					local ab_name = Ability.GetName(ab)
					if ab_name ~= nil and ab_name ~= "" then
						n = n + 1
						local e = badges[n]
						if e == nil then e = {}; badges[n] = e end
						e.kind = "ab"
						e.key = ab_name
						local x1 = math.floor(b.x + b.w - 2)
						local y0 = math.floor(b.y + 2)
						set_badge_pos(e, x1 - BADGE_W, y0, x1, y0 + BADGE_H)
					end
				end
			end
		end
	end

	local inv_root = get_cached_panel("inv_root", "inventory")
	if inv_root ~= nil then
		for i = 1, #INV_SLOTS do
			local s = INV_SLOTS[i]
			local it = NPC.GetItemByIndex(unit, s.idx)
			if it ~= nil then
				local key = combat.normalize_name(Ability.GetName(it))
				local is_combo = COMBO_HUD_ITEMS[key]
				local is_armlet = (not is_clone) and (key == "armlet" or key == "berserkers_sabatons")
				if is_combo or is_armlet then
					local p = get_cached_child(ST.inv_panels, i, inv_root, s.name, s.idx == 16)
					if p ~= nil and p:IsVisible() then
						local b = p:GetBounds(false)
						if b ~= nil and b.w > 12 and b.h > 12 and (b.x > 1 or b.y > 1) then
							if is_combo then
								n = n + 1
								local e = badges[n]
								if e == nil then e = {}; badges[n] = e end
								e.kind = "item"
								e.key = key
								local x1 = math.floor(b.x + b.w - 2)
								local y0 = math.floor(b.y + 2)
								set_badge_pos(e, x1 - BADGE_W, y0, x1, y0 + BADGE_H)
							end
							if is_armlet then
								n = n + 1
								local e = badges[n]
								if e == nil then e = {}; badges[n] = e end
								e.kind = "armlet_abuse"
								e.key = "armlet_abuse"
								local x0 = math.floor(b.x + 1)
								local y1 = math.floor(b.y + b.h - 1)
								set_badge_pos(e, x0, y1 - BADGE_H, x0 + 50, y1)
							end
						end
					end
				end
			end
		end
	end

	for i = n + 1, #badges do
		badges[i] = nil
	end
	ST.n_badges = n
	ST.next_scan = now + ((fast_rescan and 0.25) or (n == 0 and 0.50) or 3.0)
end

function M.init()
	load_disabled_items()
	load_clone_disabled()
end

function M.on_draw(draw_ctx)
	local press = ST.press
	if press ~= nil and not press.cancel then
		local px, py = Input.GetCursorPos()
		press.cancel = px == nil or py == nil
			or math.abs(px - press.x) > 5 or math.abs(py - press.y) > 5
			or (draw_ctx.now - press.t) > 0.45
			or Menu.Opened() or not draw_ctx.me_alive
	end
	if not cfg.v.core.enabled or not cfg.v.core.hud_badges then return end
	if not draw_ctx.in_game or draw_ctx.me == nil or not draw_ctx.me_alive or Menu.Opened() then
		ST.n_badges = 0
		ST.next_scan = 0
		ST.next_check = 0
		ST.cached_unit = nil
		return
	end

	local now = draw_ctx.now
	if now >= ST.next_check or now < ST.next_check - 1.0 or ST.cached_unit == nil then
		ST.next_check = now + 0.20
		local u, ic = get_active_unit(draw_ctx.me_player, draw_ctx.me)
		ST.cached_unit = u
		ST.cached_is_clone = ic
		if u == nil then
			ST.n_badges = 0
			ST.last_unit_idx = -1
			ST.last_ab0_idx = -1
			ST.last_sig = nil
			return
		end
		local unit_idx = Entity.GetIndex(u) or -1
		local ab0 = NPC.GetAbilityByIndex(u, 0)
		local ab0_idx = ab0 ~= nil and (Entity.GetIndex(ab0) or 0) or 0
		local sig, sw, sh = compute_hud_sig(u, unit_idx, ic)
		local changed = (unit_idx ~= ST.last_unit_idx or ic ~= ST.last_is_clone or ab0_idx ~= ST.last_ab0_idx or sig ~= ST.last_sig or sw ~= ST.last_sw or sh ~= ST.last_sh)
		if changed or now >= ST.next_scan or now < ST.next_scan - 4.0 then
			ST.last_hero = draw_ctx.me
			ST.last_unit_idx = unit_idx
			ST.last_ab0_idx = ab0_idx
			ST.last_is_clone = ic
			ST.last_sig = sig
			ST.last_sw = sw
			ST.last_sh = sh
			scan_hud(u, now, ic, changed)
		end
	elseif now >= ST.next_scan or now < ST.next_scan - 4.0 then
		scan_hud(ST.cached_unit, now, ST.cached_is_clone, false)
	end
	if ST.n_badges == 0 then return end

	if ST.font == nil then
		ST.font = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD)
	end

	local is_clone = ST.cached_is_clone
	local hero_id = get_hero_id(draw_ctx.me_name)
	local hcfg = get_hero_cfg(hero_id)
	local dis_ab = is_clone and (hcfg.clone_disabled_abilities or {}) or hcfg.disabled_abilities
	local dis_it = is_clone and cfg.v.core.clone_disabled_items or cfg.v.core.disabled_items
	local hcx, hcy = Input.GetCursorPos()
	local txt_on = loc.t("x6_hud_on")
	local txt_off = loc.t("x6_hud_off")
	local txt_ab_on = loc.t("x6_hud_abuse_on")
	local txt_ab_off = loc.t("x6_hud_abuse_off")
	if ST.last_txt_on ~= txt_on or ST.sz_on == nil then
		ST.last_txt_on = txt_on
		ST.sz_on = Render.TextSize(ST.font, 9, txt_on)
	end
	if ST.last_txt_off ~= txt_off or ST.sz_off == nil then
		ST.last_txt_off = txt_off
		ST.sz_off = Render.TextSize(ST.font, 9, txt_off)
	end
	if ST.last_ab_on ~= txt_ab_on or ST.sz_ab_on == nil then
		ST.last_ab_on = txt_ab_on
		ST.sz_ab_on = Render.TextSize(ST.font, 9, txt_ab_on)
	end
	if ST.last_ab_off ~= txt_ab_off or ST.sz_ab_off == nil then
		ST.last_ab_off = txt_ab_off
		ST.sz_ab_off = Render.TextSize(ST.font, 9, txt_ab_off)
	end
	local sz_on = ST.sz_on
	local sz_off = ST.sz_off
	local arm_on = cfg.v.items.armlet_en

	for i = 1, ST.n_badges do
		local e = ST.badges[i]
		local p0 = e.p0
		local p1 = e.p1
		if e.kind == "armlet_abuse" then
			local bw = e.x1 - e.x0
			if arm_on then
				if e.tp_on == nil or e.tx_on_x ~= ST.sz_ab_on.x then
					e.tx_on_x = ST.sz_ab_on.x
					e.tp_on = Vec2(math.floor(e.x0 + (bw - ST.sz_ab_on.x) * 0.5), math.floor(e.y0 + (BADGE_H - ST.sz_ab_on.y) * 0.5))
				end
				Render.FilledRect(p0, p1, C.BG_ON, 2, Enum.DrawFlags.RoundCornersAll)
				Render.Rect(p0, p1, C.BD_ON, 2, Enum.DrawFlags.RoundCornersAll, 1)
				Render.Text(ST.font, 9, txt_ab_on, e.tp_on, C.TX_ON)
			else
				if e.tp_off == nil or e.tx_off_x ~= ST.sz_ab_off.x then
					e.tx_off_x = ST.sz_ab_off.x
					e.tp_off = Vec2(math.floor(e.x0 + (bw - ST.sz_ab_off.x) * 0.5), math.floor(e.y0 + (BADGE_H - ST.sz_ab_off.y) * 0.5))
				end
				Render.FilledRect(p0, p1, C.BG_OFF, 2, Enum.DrawFlags.RoundCornersAll)
				Render.Rect(p0, p1, C.BD_OFF, 2, Enum.DrawFlags.RoundCornersAll, 1)
				Render.Text(ST.font, 9, txt_ab_off, e.tp_off, C.TX_OFF)
			end
		else
			local on
			if e.kind == "ab" then
				on = not (dis_ab and dis_ab[e.key] == true)
			else
				on = not (dis_it and dis_it[e.key] == true)
			end
			if on then
				if e.tp_on == nil or e.tx_on_x ~= sz_on.x then
					e.tx_on_x = sz_on.x
					e.tp_on = Vec2(math.floor(e.x0 + (BADGE_W - sz_on.x) * 0.5), math.floor(e.y0 + (BADGE_H - sz_on.y) * 0.5))
				end
				Render.FilledRect(p0, p1, C.BG_ON, 2, Enum.DrawFlags.RoundCornersAll)
				local hov = hcx ~= nil and hcy ~= nil and hcx >= e.x0 and hcx < e.x1 and hcy >= e.y0 and hcy < e.y1
				Render.Rect(p0, p1, hov and C.TX_ON or C.BD_ON, 2, Enum.DrawFlags.RoundCornersAll, 1)
				Render.Text(ST.font, 9, txt_on, e.tp_on, C.TX_ON)
			else
				if e.tp_off == nil or e.tx_off_x ~= sz_off.x then
					e.tx_off_x = sz_off.x
					e.tp_off = Vec2(math.floor(e.x0 + (BADGE_W - sz_off.x) * 0.5), math.floor(e.y0 + (BADGE_H - sz_off.y) * 0.5))
				end
				Render.FilledRect(p0, p1, C.BG_OFF, 2, Enum.DrawFlags.RoundCornersAll)
				local hov = hcx ~= nil and hcy ~= nil and hcx >= e.x0 and hcx < e.x1 and hcy >= e.y0 and hcy < e.y1
				Render.Rect(p0, p1, hov and C.TX_OFF or C.BD_OFF, 2, Enum.DrawFlags.RoundCornersAll, 1)
				Render.Text(ST.font, 9, txt_off, e.tp_off, C.TX_OFF)
			end
		end
	end
end

function M.on_key(data)
	if data == nil or data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end
	local release = data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP
	if not release and data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN then return true end
	local press = ST.press
	ST.press = nil
	if release and press == nil then return true end
	if not cfg.v.core.enabled or not cfg.v.core.hud_badges
		or (release and (press.cancel or (ctx.now - press.t) > 0.45))
		or Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME
		or not ctx.in_game or not ctx.me_alive or ctx.me == nil or ST.n_badges == 0
		or Menu.Opened() or Input.IsInputCaptured() then
		return not release
	end
	local unit, is_clone = get_active_unit(ctx.me_player, ctx.me)
	if unit == nil or (Entity.GetIndex(unit) or -1) ~= ST.last_unit_idx or is_clone ~= ST.last_is_clone then
		return not release
	end

	local cx, cy = Input.GetCursorPos()
	if cx == nil or cy == nil then return not release end

	local hero_id = get_hero_id(ctx.me_name)
	for i = 1, ST.n_badges do
		local e = ST.badges[i]
		if cx >= e.x0 and cx < e.x1 and cy >= e.y0 and cy < e.y1 then
			local sig = compute_hud_sig(unit, ST.last_unit_idx, is_clone)
			if sig ~= ST.last_sig then return not release end
			if not release then
				ST.press = {
					x = cx,
					y = cy,
					t = ctx.now,
					unit = unit,
					sig = sig,
					kind = e.kind,
					key = e.key,
					index = i,
					cancel = false,
				}
				return false
			end
			if press.unit ~= unit or press.sig ~= sig or press.kind ~= e.kind or press.key ~= e.key
				or press.index ~= i or math.abs(cx - press.x) > 5 or math.abs(cy - press.y) > 5
				or (ctx.now - ST.last_click_t) < 0.12 then
				return false
			end
			ST.last_click_t = ctx.now

			if e.kind == "armlet_abuse" then
				local new_on = not cfg.v.items.armlet_en
				cfg.v.items.armlet_en = new_on
				if ST.armlet_switch ~= nil then
					ST.armlet_switch:Set(new_on)
				end
			elseif e.kind == "ab" then
				local hcfg = get_hero_cfg(hero_id)
				if is_clone then
					hcfg.clone_disabled_abilities = hcfg.clone_disabled_abilities or {}
					if hcfg.clone_disabled_abilities[e.key] == true then
						hcfg.clone_disabled_abilities[e.key] = nil
					else
						hcfg.clone_disabled_abilities[e.key] = true
					end
					save_clone_disabled()
				else
					hcfg.disabled_abilities = hcfg.disabled_abilities or {}
					local new_on = (hcfg.disabled_abilities[e.key] == true)
					if new_on then
						hcfg.disabled_abilities[e.key] = nil
					else
						hcfg.disabled_abilities[e.key] = true
					end
					ST.suppress_sync = true
					local ms = hero_id and ST.hero_ms[hero_id] or nil
					local ab_map = hero_id and ST.hero_ab_map[hero_id] or nil
					if ms ~= nil and ab_map ~= nil and ab_map[e.key] ~= nil then
						local id = ab_map[e.key]
						ms:Set(id, new_on)
						if hcfg.spells then
							hcfg.spells[id] = new_on
						end
						for ab_k, slot_id in pairs(ab_map) do
							if slot_id == id then
								if new_on then
									hcfg.disabled_abilities[ab_k] = nil
								else
									hcfg.disabled_abilities[ab_k] = true
								end
							end
						end
					end
					local sw_map = hero_id and ST.hero_switches[hero_id] or nil
					local sw = sw_map and sw_map[e.key] or nil
					if sw ~= nil then
						sw:Set(new_on)
					end
					ST.suppress_sync = false
				end
			else
				if is_clone then
					local cdis = cfg.v.core.clone_disabled_items
					if cdis[e.key] == true then
						cdis[e.key] = nil
					else
						cdis[e.key] = true
					end
					save_clone_disabled()
				else
					local dis_it = cfg.v.core.disabled_items
					if dis_it[e.key] == true then
						dis_it[e.key] = nil
					else
						dis_it[e.key] = true
					end
					save_disabled_items()
				end
			end
			return false
		end
	end
	return not release
end

function M.on_game_end()
	ST.next_scan = 0
	ST.next_check = 0
	ST.last_hero = nil
	ST.cached_unit = nil
	ST.cached_is_clone = false
	ST.last_unit_idx = -1
	ST.last_ab0_idx = -1
	ST.last_is_clone = false
	ST.last_sig = nil
	ST.last_sw = 0
	ST.last_sh = 0
	ST.ab_root = nil
	ST.inv_root = nil
	ST.ab_panels = {}
	ST.ab_btns = {}
	ST.inv_panels = {}
	ST.n_badges = 0
	ST.press = nil
	ST.last_click_t = 0
end

return M
