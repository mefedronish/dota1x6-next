local cfg = use("core.cfg")
local ctx = use("core.ctx")
local loc = use("core.loc")
local store = use("core.store")
local theme = use("ui.theme")
local item_icons = use("core.item_icons")
local farm_core = use("core.farm_core")
local aw_farm = use("heroes.arc_warden_farm")
local afk_farm = use("features.afk_farm")

local M = {}

local K = {
	CFG_FILE = "x6_next_farm_hud",
	HERO_AW = "npc_dota_hero_arc_warden",
	HERO_NP = "npc_dota_hero_furion",
	HERO_EN = "npc_dota_hero_enigma",
	HERO_TB = "npc_dota_hero_terrorblade",
	HERO_BM = "npc_dota_hero_broodmother",
	MOD_CLONE = "modifier_arc_warden_tempest_double",
	MOD_CLONE_CUSTOM = "modifier_arc_warden_tempest_double_custom",
	AW_W = 216,
	SUM_W = 200,
	HDR_H = 22,
	PAD = 8,
	SLOT_W = 26,
	SLOT_H = 20,
	SLOT_GAP = 3,
	SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	ROUND_ALL = Enum.DrawFlags.RoundCornersAll,
	ROUND_TOP = Enum.DrawFlags.RoundCornersTop,
}

local TH = {
	next_t = -10,
	bg = Color(16, 18, 22, 225),
	hdr = Color(24, 27, 34, 240),
	bd = Color(54, 58, 68, 210),
	bd_hit = Color(225, 72, 72, 235),
	accent = Color(207, 54, 54, 255),
	t1 = Color(240, 242, 246, 255),
	t2 = Color(180, 186, 198, 255),
	t3 = Color(122, 128, 140, 255),
	slot_bg = Color(10, 12, 15, 215),
	slot_bd = Color(62, 68, 78, 150),
	cd_dim = Color(0, 0, 0, 175),
	mana_dim = Color(32, 78, 165, 115),
	hp = Color(72, 200, 110, 255),
	hp_warn = Color(240, 175, 62, 255),
	hp_low = Color(225, 78, 78, 255),
	mana = Color(74, 150, 240, 255),
	bar_bg = Color(255, 255, 255, 26),
	pill_farm_bg = Color(20, 62, 36, 225),
	pill_farm_tx = Color(110, 232, 148, 255),
	pill_combo_bg = Color(74, 52, 16, 225),
	pill_combo_tx = Color(252, 198, 92, 255),
	pill_hit_bg = Color(98, 22, 26, 235),
	pill_hit_tx = Color(255, 138, 138, 255),
	pill_off_bg = Color(40, 44, 52, 215),
	pill_off_tx = Color(148, 154, 168, 255),
}

local ST = {
	x = 18,
	y = 410,
	w = 216,
	h = 56,
	loaded = false,
	dragging = false,
	drag_dx = 0,
	drag_dy = 0,
	visible = false,
	font_b = nil,
	font_r = nil,
	font_s = nil,
	hero_icons = {},
}

local function refresh_theme(now)
	theme.refresh(now)
	local tc = theme.C
	TH.bg = tc.bg
	TH.hdr = tc.hdr
	TH.bd = tc.bd
	TH.accent = tc.accent
	TH.t1 = tc.t1
	TH.t2 = tc.t2
	TH.t3 = tc.t3
end

local function ensure_init(now)
	if not ST.loaded then
		ST.loaded = true
		ST.x = store.read_int(K.CFG_FILE, "x", 18)
		ST.y = store.read_int(K.CFG_FILE, "y", 410)
		ST.next_theme_t = -10
	end
	if ST.font_b == nil then
		local ff = Enum.FontCreate.FONTFLAG_ANTIALIAS | Enum.FontCreate.FONTFLAG_DROPSHADOW
		ST.font_b = Render.LoadFont("Segoe UI", ff, Enum.FontWeight.BOLD)
		ST.font_r = Render.LoadFont("Segoe UI", ff, Enum.FontWeight.NORMAL)
		ST.font_s = Render.LoadFont("Segoe UI", ff, Enum.FontWeight.BOLD)
	end
	refresh_theme(now)
end

local function load_img(path)
	local h = Render.LoadImage(path)
	if h ~= nil and h > 0 then
		local sz = Render.ImageSize(h)
		if sz ~= nil and sz.x > 0 then
			return h
		end
	end
	return 0
end

local function get_hero_icon(unit_name)
	local cached = ST.hero_icons[unit_name]
	if cached ~= nil then return cached end
	local h = load_img("panorama/images/heroes/icons/" .. unit_name .. "_png.vtex_c")
	ST.hero_icons[unit_name] = h
	return h
end

local function get_item_icon(it_name)
	return item_icons.get(it_name)
end

local function clamp_pos(w, h)
	local ss = Render.ScreenSize()
	if ss == nil then return end
	local mx = math.max(4, math.floor(ss.x - w - 4))
	local my = math.max(4, math.floor(ss.y - h - 4))
	if ST.x < 4 then ST.x = 4 elseif ST.x > mx then ST.x = mx end
	if ST.y < 4 then ST.y = 4 elseif ST.y > my then ST.y = my end
end

local function update_drag(w, h)
	if ST.dragging then
		local cx, cy = Input.GetCursorPos()
		if cx ~= nil and cy ~= nil then
			ST.x = math.floor(cx - ST.drag_dx)
			ST.y = math.floor(cy - ST.drag_dy)
		end
	end
	clamp_pos(w, h)
end

local function draw_shell(x0, y0, w, h, hero_name, title, pill_txt, pill_bg, pill_tx, is_hit)
	local x1 = x0 + w
	theme.draw_frame(x0, y0, w, h, K.HDR_H, false, is_hit and TH.bd_hit or nil)

	local icon = get_hero_icon(hero_name)
	local tx = x0 + K.PAD
	if icon > 0 then
		Render.Image(icon, Vec2(tx, y0 + 4), Vec2(14, 14))
		tx = tx + 18
	end
	Render.Text(ST.font_b, 11, title, Vec2(tx, y0 + 5), TH.t1)

	if pill_txt ~= nil then
		local ps = Render.TextSize(ST.font_s, 10, pill_txt)
		local pw = ps.x + 8
		local px0 = x1 - K.PAD - pw
		local py0 = y0 + 3
		Render.FilledRect(Vec2(px0, py0), Vec2(px0 + pw, py0 + 15), pill_bg, 3, K.ROUND_ALL)
		Render.Text(ST.font_s, 10, pill_txt, Vec2(px0 + 4, py0 + 1), pill_tx)
	end
end

local function draw_aw(c)
	local hcfg = cfg.v.heroes.arc_warden
	if hcfg == nil or not hcfg.use_clone then
		ST.visible = false
		return
	end
	local clone = farm_core.get_clone()
	local alive = clone ~= nil
	if not alive and not hcfg.clone_farm then
		ST.visible = false
		return
	end

	local now = c.now
	local hs = aw_farm.get_hud_state(hcfg, now)
	local phase = hs.phase
	local is_hit = alive and phase == "attack"

	local w = K.AW_W
	local h = alive and (K.HDR_H + 54) or (K.HDR_H + 22)
	ST.w = w
	ST.h = h
	ST.visible = true
	update_drag(w, h)

	local x0, y0 = ST.x, ST.y
	local x1 = x0 + w

	local pill_txt, pill_bg, pill_tx
	if is_hit then
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_hit"), TH.pill_hit_bg, TH.pill_hit_tx
	elseif phase == "combo" then
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_combo"), TH.pill_combo_bg, TH.pill_combo_tx
	elseif hs.farm_on then
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_farm"), TH.pill_farm_bg, TH.pill_farm_tx
	else
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_off"), TH.pill_off_bg, TH.pill_off_tx
	end

	draw_shell(x0, y0, w, h, K.HERO_AW, loc.t("x6_fh_aw_title"), pill_txt, pill_bg, pill_tx, is_hit)

	local status_txt, status_col = loc.t("x6_fh_st_none"), TH.t3
	if alive then
		if phase == "attack" then
			status_txt = loc.t("x6_fh_st_attack")
			if hs.threat_name ~= nil and hs.threat_name ~= "" then
				status_txt = status_txt .. ": " .. hs.threat_name
			end
			status_col = TH.pill_hit_tx
		elseif phase == "combo" then
			status_txt, status_col = loc.t("x6_fh_st_combo"), TH.pill_combo_tx
		elseif phase == "reunion" then
			status_txt, status_col = loc.t("x6_fh_st_reunion"), TH.hp_warn
		elseif phase == "manual" then
			status_txt, status_col = loc.t("x6_fh_st_paused"), TH.t2
		elseif phase == "stack" then
			status_txt, status_col = loc.t("x6_fh_st_stack"), TH.hp
		elseif phase == "respawn" then
			status_txt, status_col = loc.t("x6_fh_st_respawn"), TH.hp_warn
		elseif phase == "rune" then
			status_txt, status_col = loc.t("x6_fh_st_rune"), TH.hp_warn
		elseif phase == "fight" then
			status_txt, status_col = loc.t("x6_fh_st_fight"), TH.t1
		elseif phase == "travel" then
			status_txt, status_col = loc.t("x6_fh_st_travel"), TH.t2
		else
			status_txt, status_col = loc.t("x6_fh_st_idle"), TH.t3
		end
	end

	local ry = y0 + K.HDR_H + 4
	Render.Text(ST.font_r, 10, status_txt, Vec2(x0 + K.PAD, ry), status_col)

	if not alive then return end

	local mod = NPC.GetModifier(clone, K.MOD_CLONE_CUSTOM) or NPC.GetModifier(clone, K.MOD_CLONE)
	if mod ~= nil then
		local rem = (Modifier.GetDieTime(mod) or 0) - now
		if rem > 0 and rem < 300 then
			local ts = string.format("%ds", math.ceil(rem))
			local tsz = Render.TextSize(ST.font_s, 10, ts)
			Render.Text(ST.font_s, 10, ts, Vec2(x1 - K.PAD - tsz.x, ry), TH.t2)
		end
	end

	local bw = w - K.PAD * 2
	local bx = x0 + K.PAD
	local by = ry + 15
	local hp = Entity.GetHealth(clone) or 0
	local mhp = math.max(1, Entity.GetMaxHealth(clone) or 1)
	local hp_f = math.max(0, math.min(1, hp / mhp))
	Render.FilledRect(Vec2(bx, by), Vec2(bx + bw, by + 4), TH.bar_bg, 2, K.ROUND_ALL)
	if hp_f > 0 then
		local hcol = hp_f > 0.5 and TH.hp or (hp_f > 0.25 and TH.hp_warn or TH.hp_low)
		Render.FilledRect(Vec2(bx, by), Vec2(bx + bw * hp_f, by + 4), hcol, 2, K.ROUND_ALL)
	end

	local mana = NPC.GetMana(clone) or 0
	local mm = math.max(1, NPC.GetMaxMana(clone) or 1)
	local mp_f = math.max(0, math.min(1, mana / mm))
	local my = by + 5
	Render.FilledRect(Vec2(bx, my), Vec2(bx + bw, my + 3), TH.bar_bg, 1, K.ROUND_ALL)
	if mp_f > 0 then
		Render.FilledRect(Vec2(bx, my), Vec2(bx + bw * mp_f, my + 3), TH.mana, 1, K.ROUND_ALL)
	end

	local iy = my + 7
	for i = 1, #K.SLOTS do
		local sx = bx + (i - 1) * (K.SLOT_W + K.SLOT_GAP)
		Render.FilledRect(Vec2(sx, iy), Vec2(sx + K.SLOT_W, iy + K.SLOT_H), TH.slot_bg, 2, K.ROUND_ALL)
		local it = NPC.GetItemByIndex(clone, K.SLOTS[i])
		if it ~= nil then
			local nm = Ability.GetName(it)
			if nm ~= nil then
				local ic = get_item_icon(nm)
				if ic > 0 then
					Render.Image(ic, Vec2(sx, iy), Vec2(K.SLOT_W, K.SLOT_H))
				end
				local cd = Ability.GetCooldown(it) or 0
				if cd > 0.05 then
					Render.FilledRect(Vec2(sx, iy), Vec2(sx + K.SLOT_W, iy + K.SLOT_H), TH.cd_dim, 2, K.ROUND_ALL)
					local cds = cd >= 10 and string.format("%d", math.ceil(cd)) or string.format("%.1f", cd)
					local csz = Render.TextSize(ST.font_s, 10, cds)
					Render.Text(ST.font_s, 10, cds, Vec2(math.floor(sx + (K.SLOT_W - csz.x) * 0.5), math.floor(iy + (K.SLOT_H - csz.y) * 0.5)), TH.t1)
				elseif not Ability.IsCastable(it, mana) then
					Render.FilledRect(Vec2(sx, iy), Vec2(sx + K.SLOT_W, iy + K.SLOT_H), TH.mana_dim, 2, K.ROUND_ALL)
				end
			end
		end
		Render.Rect(Vec2(sx, iy), Vec2(sx + K.SLOT_W, iy + K.SLOT_H), TH.slot_bd, 2, K.ROUND_ALL, 1)
	end
end

local function draw_summons(hero_name, sum_key, title_key, farm_on)
	local s = farm_core.get_summary(sum_key)
	local count = s ~= nil and s.count or 0
	if count == 0 and not farm_on then
		ST.visible = false
		return
	end

	local w = K.SUM_W
	local h = count > 0 and (K.HDR_H + 30) or (K.HDR_H + 22)
	ST.w = w
	ST.h = h
	ST.visible = true
	update_drag(w, h)

	local x0, y0 = ST.x, ST.y
	local x1 = x0 + w
	local st = s ~= nil and s.state or "none"

	local pill_txt, pill_bg, pill_tx
	if st == "combo" then
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_combo"), TH.pill_combo_bg, TH.pill_combo_tx
	elseif farm_on then
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_farm"), TH.pill_farm_bg, TH.pill_farm_tx
	else
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_off"), TH.pill_off_bg, TH.pill_off_tx
	end

	local title = loc.t(title_key) .. (count > 0 and (" x" .. tostring(count)) or "")
	draw_shell(x0, y0, w, h, hero_name, title, pill_txt, pill_bg, pill_tx, false)

	local status_txt, status_col = loc.t("x6_fh_st_no_sum"), TH.t3
	if count > 0 then
		if st == "combo" then
			status_txt, status_col = loc.t("x6_fh_st_combo"), TH.pill_combo_tx
		elseif st == "kiting" then
			status_txt, status_col = loc.t("x6_fh_st_kiting"), TH.hp_warn
		elseif st == "paused" then
			status_txt, status_col = loc.t("x6_fh_st_paused"), TH.t2
		elseif st == "farming" then
			local camps = s ~= nil and s.camps or 0
			if s ~= nil and s.mode == 1 and camps > 0 then
				status_txt = loc.t("x6_fh_st_split") .. " " .. tostring(camps)
			else
				status_txt = loc.t("x6_fh_st_fight")
			end
			status_col = TH.hp
		else
			status_txt, status_col = loc.t("x6_fh_st_idle"), TH.t3
		end
	end

	local ry = y0 + K.HDR_H + 4
	Render.Text(ST.font_r, 10, status_txt, Vec2(x0 + K.PAD, ry), status_col)

	if count > 0 then
		local mode_txt = (s ~= nil and s.mode == 1) and loc.t("x6_fh_mode_split") or loc.t("x6_fh_mode_pack")
		local msz = Render.TextSize(ST.font_s, 10, mode_txt)
		Render.Text(ST.font_s, 10, mode_txt, Vec2(math.floor(x1 - K.PAD - msz.x), ry), TH.t3)

		local bw = w - K.PAD * 2
		local bx = x0 + K.PAD
		local by = ry + 15
		local hp_f = math.max(0, math.min(1, (s ~= nil and s.avg_hp or 0) / 100))
		Render.FilledRect(Vec2(bx, by), Vec2(bx + bw, by + 4), TH.bar_bg, 2, K.ROUND_ALL)
		if hp_f > 0 then
			local hcol = hp_f > 0.5 and TH.hp or (hp_f > 0.25 and TH.hp_warn or TH.hp_low)
			Render.FilledRect(Vec2(bx, by), Vec2(bx + bw * hp_f, by + 4), hcol, 2, K.ROUND_ALL)
		end
	end
end

local function draw_afk(c)
	local me = c.me
	local hs = afk_farm.get_hud_state()
	local phase = hs.phase
	local is_alert = phase == "defend" or phase == "retreat" or phase == "duel"
	local w = 212
	local h = K.HDR_H + 34
	ST.w = w
	ST.h = h
	ST.visible = true
	update_drag(w, h)

	local x0, y0 = ST.x, ST.y
	local x1 = x0 + w

	local pill_txt, pill_bg, pill_tx
	if is_alert then
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_afk_pill_def"), TH.pill_hit_bg, TH.pill_hit_tx
	elseif phase == "combo" then
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_pill_combo"), TH.pill_combo_bg, TH.pill_combo_tx
	else
		pill_txt, pill_bg, pill_tx = loc.t("x6_fh_afk_pill_on"), TH.pill_farm_bg, TH.pill_farm_tx
	end

	draw_shell(x0, y0, w, h, c.me_name, loc.t("x6_fh_afk_title"), pill_txt, pill_bg, pill_tx, is_alert)

	local status_txt, status_col = loc.t("x6_fh_afk_idle"), TH.t3
	if phase == "defend" then
		status_txt, status_col = loc.t("x6_fh_afk_defend"), TH.pill_hit_tx
	elseif phase == "base_wait" then
		status_txt, status_col = loc.t("x6_fh_afk_wait"), TH.hp_warn
	elseif phase == "heal" then
		status_txt, status_col = loc.t("x6_fh_afk_heal"), TH.hp_warn
	elseif phase == "duel" then
		status_txt, status_col = loc.t("x6_fh_afk_duel"), TH.pill_hit_tx
	elseif phase == "retreat" then
		status_txt, status_col = loc.t("x6_fh_afk_retreat"), TH.pill_hit_tx
	elseif phase == "farm" then
		status_txt, status_col = loc.t("x6_fh_afk_farm"), TH.hp
	elseif phase == "travel" then
		status_txt, status_col = loc.t("x6_fh_afk_travel"), TH.t2
	elseif phase == "rune" then
		status_txt, status_col = loc.t("x6_fh_afk_rune"), TH.hp_warn
	elseif phase == "combo" then
		status_txt, status_col = loc.t("x6_fh_st_combo"), TH.pill_combo_tx
	elseif phase == "paused" then
		status_txt, status_col = loc.t("x6_fh_afk_paused"), TH.t2
	end

	local ry = y0 + K.HDR_H + 4
	Render.Text(ST.font_r, 10, status_txt, Vec2(x0 + K.PAD, ry), status_col)

	local rt = nil
	if (hs.wave_units or 0) > 0 then
		rt = string.format("%d/%d", hs.wave_units, math.max(hs.wave_units, hs.wave_units_max or hs.wave_units))
	elseif hs.wave_rem ~= nil and hs.wave_rem < 600 then
		rt = string.format("%ds", math.ceil(hs.wave_rem))
	end
	if rt ~= nil then
		local rsz = Render.TextSize(ST.font_s, 10, rt)
		Render.Text(ST.font_s, 10, rt, Vec2(x1 - K.PAD - rsz.x, ry), is_alert and TH.pill_hit_tx or TH.t2)
	end

	local bw = w - K.PAD * 2
	local bx = x0 + K.PAD
	local by = ry + 15
	local hp = Entity.GetHealth(me) or 0
	local mhp = math.max(1, Entity.GetMaxHealth(me) or 1)
	local hp_f = math.max(0, math.min(1, hp / mhp))
	Render.FilledRect(Vec2(bx, by), Vec2(bx + bw, by + 4), TH.bar_bg, 2, K.ROUND_ALL)
	if hp_f > 0 then
		local hcol = hp_f > 0.5 and TH.hp or (hp_f > 0.25 and TH.hp_warn or TH.hp_low)
		Render.FilledRect(Vec2(bx, by), Vec2(bx + bw * hp_f, by + 4), hcol, 2, K.ROUND_ALL)
	end

	local mana = NPC.GetMana(me) or 0
	local mm = math.max(1, NPC.GetMaxMana(me) or 1)
	local mp_f = math.max(0, math.min(1, mana / mm))
	local my = by + 5
	Render.FilledRect(Vec2(bx, my), Vec2(bx + bw, my + 3), TH.bar_bg, 1, K.ROUND_ALL)
	if mp_f > 0 then
		Render.FilledRect(Vec2(bx, my), Vec2(bx + bw * mp_f, my + 3), TH.mana, 1, K.ROUND_ALL)
	end
end

function M.on_draw(c)
	if not cfg.v.overlay.enabled or not cfg.v.overlay.farm_hud then
		ST.visible = false
		return
	end
	if not c.in_game or c.me == nil then
		ST.visible = false
		return
	end
	if afk_farm.is_active() then
		ensure_init(c.now)
		draw_afk(c)
		return
	end
	local nm = c.me_name
	if nm == K.HERO_AW then
		ensure_init(c.now)
		draw_aw(c)
	elseif nm == K.HERO_NP then
		ensure_init(c.now)
		draw_summons(K.HERO_NP, "np_treants", "x6_fh_np_title", cfg.v.heroes.furion.treant_farm)
	elseif nm == K.HERO_EN then
		ensure_init(c.now)
		draw_summons(K.HERO_EN, "en_eidolons", "x6_fh_en_title", cfg.v.heroes.enigma.eidolon_farm)
	elseif nm == K.HERO_TB and (cfg.v.heroes.terrorblade.illusion_farm or not (cfg.v.utility.enabled and cfg.v.utility.illusion_farm)) then
		ensure_init(c.now)
		draw_summons(K.HERO_TB, "tb_illusions", "x6_fh_tb_title", cfg.v.heroes.terrorblade.illusion_farm)
	elseif nm == K.HERO_BM then
		ensure_init(c.now)
		draw_summons(K.HERO_BM, "bm_spiders", "x6_fh_bm_title", cfg.v.heroes.broodmother.spider_farm)
	elseif cfg.v.utility.enabled and cfg.v.utility.illusion_farm then
		local us = farm_core.get_summary("uni_illusions")
		if us ~= nil and (us.count or 0) > 0 then
			ensure_init(c.now)
			draw_summons(nm, "uni_illusions", "x6_fh_illu_title", true)
		else
			ST.visible = false
		end
	else
		ST.visible = false
	end
end

function M.on_key(data)
	if not ST.visible or not cfg.v.overlay.enabled or not cfg.v.overlay.farm_hud then return true end
	if not ctx.in_game or ctx.me == nil then return true end
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then
		ST.dragging = false
		return true
	end
	if data == nil or data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end
	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP then
		if ST.dragging then
			ST.dragging = false
			store.write_int(K.CFG_FILE, "x", ST.x)
			store.write_int(K.CFG_FILE, "y", ST.y)
			return false
		end
		return true
	end
	if data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN then return true end
	if Menu.Opened() or Input.IsInputCaptured() then return true end
	local cx, cy = Input.GetCursorPos()
	if cx == nil or cy == nil then return true end
	if cx >= ST.x and cx <= ST.x + ST.w and cy >= ST.y and cy <= ST.y + K.HDR_H then
		ST.dragging = true
		ST.drag_dx = cx - ST.x
		ST.drag_dy = cy - ST.y
		return false
	end
	return true
end

function M.on_game_end()
	ST.dragging = false
	ST.visible = false
end

return M
