local cfg = use("core.cfg")
local ctx = use("core.ctx")
local loc = use("core.loc")
local store = use("core.store")
local combat = use("heroes.combat_core")

local M = {}

local C = {
	BG_ON = Color(12, 26, 18, 135),
	BD_ON = Color(70, 175, 105, 115),
	TX_ON = Color(130, 220, 155, 190),
	BG_OFF = Color(38, 14, 16, 150),
	BD_OFF = Color(195, 75, 80, 135),
	TX_OFF = Color(235, 115, 115, 205),
}

local BADGE_W = 22
local BADGE_H = 10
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
	patrol_razor = true,
	patrol_restrained_orb = true,
}

local ST = {
	font = nil,
	next_scan = 0,
	last_hero = nil,
	last_unit = nil,
	last_is_clone = false,
	badges = {},
	n_badges = 0,
	hero_ms = {},
	hero_ab_map = {},
	hero_switches = {},
	armlet_switch = nil,
	suppress_sync = false,
	swallow_mouse_up = false,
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
	if u == nil or u == me or not Entity.IsAlive(u) then return false end
	if NPC.GetUnitName(u) ~= "npc_dota_hero_arc_warden" then return false end
	return NPC.HasModifier(u, "modifier_arc_warden_tempest_double")
		or NPC.HasModifier(u, "modifier_arc_warden_tempest_double_custom")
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

local function should_skip_ab_name(name)
	if name == "" or SKIP_ABS[name] then return true end
	if name:sub(1, 15) == "custom_ability_" or name:sub(1, 14) == "special_bonus_" then return true end
	return false
end

local function is_toggleable_ability(ab)
	if ab == nil then return false end
	if Ability.IsHidden(ab) then return false end
	if Ability.IsInnatePassive(ab) then return false end
	if Ability.IsAttributes(ab) then return false end
	if Ability.IsPassive(ab, false) then return false end
	local name = Ability.GetName(ab) or ""
	if should_skip_ab_name(name) then return false end
	return true
end

local function scan_hud(unit, now, is_clone)
	local n = 0
	local badges = ST.badges

	local ab_root = Panorama.GetPanelByName("AbilitiesAndStatBranch", false)
	if ab_root ~= nil then
		local vis_abs = {}
		local va_n = 0
		for i = 0, 23 do
			local ab = NPC.GetAbilityByIndex(unit, i)
			if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsAttributes(ab) then
				local aname = Ability.GetName(ab) or ""
				if not should_skip_ab_name(aname) then
					va_n = va_n + 1
					vis_abs[va_n] = ab
				end
			end
		end

		for slot = 0, MAX_ABIL_SLOTS - 1 do
			local p = ab_root:FindChildTraverse("Ability" .. tostring(slot))
			local ab = vis_abs[slot + 1]
			if p ~= nil and p:IsVisible() and ab ~= nil and is_toggleable_ability(ab) then
				local btn = p:FindChildTraverse("AbilityButton") or p
				local b = btn:GetBounds(false)
				if b ~= nil and b.w > 12 and b.h > 12 then
					local ab_name = Ability.GetName(ab)
					if ab_name ~= nil and ab_name ~= "" then
						n = n + 1
						local e = badges[n]
						if e == nil then e = {}; badges[n] = e end
						e.kind = "ab"
						e.key = ab_name
						e.x1 = math.floor(b.x + b.w - 2)
						e.x0 = e.x1 - BADGE_W
						e.y0 = math.floor(b.y + 2)
						e.y1 = e.y0 + BADGE_H
					end
				end
			end
		end
	end

	local inv_root = Panorama.GetPanelByName("inventory", false)
	if inv_root ~= nil then
		for i = 1, #INV_SLOTS do
			local s = INV_SLOTS[i]
			local it = NPC.GetItemByIndex(unit, s.idx)
			if it ~= nil then
				local key = combat.normalize_name(Ability.GetName(it))
				local is_combo = COMBO_HUD_ITEMS[key]
				local is_armlet = (not is_clone) and (key == "armlet" or key == "berserkers_sabatons")
				if is_combo or is_armlet then
					local p = inv_root:FindChildTraverse(s.name)
					if p == nil and s.idx == 16 then
						p = Panorama.GetPanelByName(s.name, false)
					end
					if p ~= nil and p:IsVisible() then
						local b = p:GetBounds(false)
						if b ~= nil and b.w > 12 and b.h > 12 then
							if is_combo then
								n = n + 1
								local e = badges[n]
								if e == nil then e = {}; badges[n] = e end
								e.kind = "item"
								e.key = key
								e.x1 = math.floor(b.x + b.w - 2)
								e.x0 = e.x1 - BADGE_W
								e.y0 = math.floor(b.y + 2)
								e.y1 = e.y0 + BADGE_H
							end
							if is_armlet then
								n = n + 1
								local e = badges[n]
								if e == nil then e = {}; badges[n] = e end
								e.kind = "armlet_abuse"
								e.key = "armlet_abuse"
								e.x0 = math.floor(b.x + 1)
								e.x1 = e.x0 + 46
								e.y1 = math.floor(b.y + b.h - 1)
								e.y0 = e.y1 - BADGE_H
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
	ST.next_scan = now + (n > 0 and 0.65 or 0.15)
end

function M.init()
	load_disabled_items()
	load_clone_disabled()
end

function M.on_draw(draw_ctx)
	if not cfg.v.core.enabled or not cfg.v.core.hud_badges then return end
	if not draw_ctx.in_game or draw_ctx.me == nil or not draw_ctx.me_alive or Menu.Opened() then
		ST.n_badges = 0
		ST.next_scan = 0
		return
	end

	local unit, is_clone = get_active_unit(draw_ctx.me_player, draw_ctx.me)
	if unit == nil then
		ST.n_badges = 0
		return
	end

	if draw_ctx.now >= ST.next_scan or draw_ctx.now < ST.next_scan - 1.0 or ST.last_unit ~= unit or ST.last_is_clone ~= is_clone then
		ST.last_hero = draw_ctx.me
		ST.last_unit = unit
		ST.last_is_clone = is_clone
		scan_hud(unit, draw_ctx.now, is_clone)
	end
	if ST.n_badges == 0 then return end

	if ST.font == nil then
		ST.font = Render.LoadFont("Tahoma", Enum.FontCreate.FONTFLAG_OUTLINE, Enum.FontWeight.BOLD)
	end

	local hero_id = get_hero_id(draw_ctx.me_name)
	local hcfg = get_hero_cfg(hero_id)
	local dis_ab = is_clone and hcfg.clone_disabled_abilities or hcfg.disabled_abilities
	local dis_it = is_clone and cfg.v.core.clone_disabled_items or cfg.v.core.disabled_items
	local txt_on = loc.t("x6_hud_on")
	local txt_off = loc.t("x6_hud_off")
	local txt_ab_on = loc.t("x6_hud_abuse_on")
	local txt_ab_off = loc.t("x6_hud_abuse_off")
	if ST.last_txt_on ~= txt_on or ST.sz_on == nil then
		ST.last_txt_on = txt_on
		ST.sz_on = Render.TextSize(ST.font, 8, txt_on)
	end
	if ST.last_txt_off ~= txt_off or ST.sz_off == nil then
		ST.last_txt_off = txt_off
		ST.sz_off = Render.TextSize(ST.font, 8, txt_off)
	end
	if ST.last_ab_on ~= txt_ab_on or ST.sz_ab_on == nil then
		ST.last_ab_on = txt_ab_on
		ST.sz_ab_on = Render.TextSize(ST.font, 7, txt_ab_on)
	end
	if ST.last_ab_off ~= txt_ab_off or ST.sz_ab_off == nil then
		ST.last_ab_off = txt_ab_off
		ST.sz_ab_off = Render.TextSize(ST.font, 7, txt_ab_off)
	end
	local sz_on = ST.sz_on
	local sz_off = ST.sz_off
	local arm_on = cfg.v.items.armlet_en

	for i = 1, ST.n_badges do
		local e = ST.badges[i]
		local p0 = Vec2(e.x0, e.y0)
		local p1 = Vec2(e.x1, e.y1)
		if e.kind == "armlet_abuse" then
			local bw = e.x1 - e.x0
			local txt = arm_on and txt_ab_on or txt_ab_off
			local sz = arm_on and ST.sz_ab_on or ST.sz_ab_off
			Render.FilledRect(p0, p1, arm_on and C.BG_ON or C.BG_OFF, 2, Enum.DrawFlags.RoundCornersAll)
			Render.Rect(p0, p1, arm_on and C.BD_ON or C.BD_OFF, 2, Enum.DrawFlags.RoundCornersAll, 1)
			Render.Text(ST.font, 7, txt, Vec2(math.floor(e.x0 + (bw - sz.x) * 0.5), math.floor(e.y0 + (BADGE_H - sz.y) * 0.5)), arm_on and C.TX_ON or C.TX_OFF)
		else
			local on
			if e.kind == "ab" then
				on = not (dis_ab and dis_ab[e.key] == true)
			else
				on = not (dis_it and dis_it[e.key] == true)
			end
			if on then
				Render.FilledRect(p0, p1, C.BG_ON, 2, Enum.DrawFlags.RoundCornersAll)
				Render.Rect(p0, p1, C.BD_ON, 2, Enum.DrawFlags.RoundCornersAll, 1)
				local tx = math.floor(e.x0 + (BADGE_W - sz_on.x) * 0.5)
				local ty = math.floor(e.y0 + (BADGE_H - sz_on.y) * 0.5)
				Render.Text(ST.font, 8, txt_on, Vec2(tx, ty), C.TX_ON)
			else
				Render.FilledRect(p0, p1, C.BG_OFF, 2, Enum.DrawFlags.RoundCornersAll)
				Render.Rect(p0, p1, C.BD_OFF, 2, Enum.DrawFlags.RoundCornersAll, 1)
				local tx = math.floor(e.x0 + (BADGE_W - sz_off.x) * 0.5)
				local ty = math.floor(e.y0 + (BADGE_H - sz_off.y) * 0.5)
				Render.Text(ST.font, 8, txt_off, Vec2(tx, ty), C.TX_OFF)
			end
		end
	end
end

function M.on_key(data)
	if not cfg.v.core.enabled or not cfg.v.core.hud_badges then return true end
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then ST.swallow_mouse_up = false; return true end
	if data == nil or data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end
	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP then
		if ST.swallow_mouse_up then
			ST.swallow_mouse_up = false
			return false
		end
		return true
	end
	if data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN then return true end
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil or ST.n_badges == 0 then return true end
	if Menu.Opened() or Input.IsInputCaptured() then return true end
	local unit, is_clone = get_active_unit(ctx.me_player, ctx.me)
	if unit == nil or unit ~= ST.last_unit then return true end

	local cx, cy = Input.GetCursorPos()
	if cx == nil or cy == nil then return true end

	local hero_id = get_hero_id(ctx.me_name)
	for i = 1, ST.n_badges do
		local e = ST.badges[i]
		if cx >= e.x0 - 3 and cx <= e.x1 + 3 and cy >= e.y0 - 3 and cy <= e.y1 + 3 then
			if (ctx.now - ST.last_click_t) < 0.12 then
				return false
			end
			ST.last_click_t = ctx.now
			ST.swallow_mouse_up = true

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
	return true
end

function M.on_game_end()
	ST.next_scan = 0
	ST.last_hero = nil
	ST.last_unit = nil
	ST.last_is_clone = false
	ST.n_badges = 0
	ST.swallow_mouse_up = false
	ST.last_click_t = 0
end

return M
