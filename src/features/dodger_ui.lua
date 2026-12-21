local cfg = use("core.cfg")
local loc = use("core.loc")
local store = use("core.store")
local ddb = use("features.dodger_db")

local M = {
	open = false,
}

local K = {
	WIN_W = 790,
	WIN_H = 510,
	HDR_H = 34,
	TAB_H = 28,
	LEFT_W = 224,
	PAD = 10,
	HERO_ROW_H = 30,
	CARD_H = 68,
	CARD_GAP = 6,
	SCROLL_STEP = 38,
	FILTERS = {
		{ id = "match", lbl_key = "x6_dg_tab_match" },
		{ id = "all", lbl_key = "x6_dg_tab_all" },
		{ id = "str", raw = "STR" },
		{ id = "agi", raw = "AGI" },
		{ id = "int", raw = "INT" },
		{ id = "uni", raw = "UNI" },
		{ id = "item", lbl_key = "x6_dg_tab_items" },
	},
	KIND_TAG = {
		proj = "PROJ",
		linear = "LINE",
		aoe = "AOE",
		phase = "CAST",
		debuff = "DEBUFF",
		delayed = "DELAY",
	},
}

local C = {
	BG = Color(16, 18, 23, 242),
	HDR = Color(22, 25, 32, 250),
	PANE = Color(12, 14, 18, 220),
	CARD = Color(24, 27, 35, 235),
	CARD_OFF = Color(19, 21, 26, 185),
	BORDER = Color(255, 255, 255, 32),
	BORDER_SEL = Color(145, 130, 240, 210),
	ROW_SEL = Color(78, 68, 135, 165),
	ROW_HOV = Color(255, 255, 255, 16),
	TAB_ON = Color(115, 98, 215, 225),
	TAB_OFF = Color(255, 255, 255, 14),
	CHIP_ON = Color(52, 148, 92, 225),
	CHIP_OFF = Color(42, 46, 56, 215),
	BTN_BG = Color(44, 48, 60, 230),
	BTN_CLOSE = Color(185, 62, 62, 220),
	TEXT = Color(240, 242, 247, 255),
	MUTED = Color(155, 162, 175, 220),
	GOLD = Color(240, 195, 75, 255),
	WARN = Color(240, 125, 85, 255),
	GREEN = Color(111, 214, 111, 255),
	WHITE = Color(255, 255, 255, 255),
}

local UV0 = Vec2(0, 0)
local UV1 = Vec2(1, 1)

local ST = {
	pos_loaded = false,
	x = -1,
	y = -1,
	drag = false,
	dx = 0,
	dy = 0,
	filter = "all",
	last_filter = nil,
	next_list_t = 0,
	sel_hero = "antimage",
	scroll_l = 0,
	scroll_r = 0,
	max_scroll_l = 0,
	max_scroll_r = 0,
	match_set = {},
	match_count = 0,
	hero_list = {},
	fonts_ok = false,
	f_bold = 0,
	f_reg = 0,
	f_fa = 0,
	hero_icons = {},
	spell_icons = {},
	rects = {
		close = { 0, 0, 0, 0 },
		left = { 0, 0, 0, 0 },
		right = { 0, 0, 0, 0 },
		all_on = { 0, 0, 0, 0 },
		all_off = { 0, 0, 0, 0 },
		reset = { 0, 0, 0, 0 },
		tabs = {},
		heroes = {},
		spells = {},
		chips = {},
	},
}

local F = {}

function F.ensure_fonts()
	if ST.fonts_ok then return end
	ST.fonts_ok = true
	ST.f_bold = Render.LoadFont("MuseoSansEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD)
	ST.f_reg = Render.LoadFont("MuseoSansEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL)
	ST.f_fa = Render.LoadFont("FontAwesomeEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 400)
end

function F.load_valid_image(path)
	local h = Render.LoadImage(path)
	if h ~= nil and h > 0 then
		local sz = Render.ImageSize(h)
		if sz ~= nil and sz.x > 0 then
			return h
		end
	end
	return 0
end

function F.hero_icon(unit)
	if type(unit) ~= "string" or unit == "" then return 0 end
	local cached = ST.hero_icons[unit]
	if cached ~= nil then return cached end
	local h = F.load_valid_image("panorama/images/heroes/icons/" .. unit .. "_png.vtex_c")
	ST.hero_icons[unit] = h
	return h
end

function F.spell_icon(sp)
	local key = sp.id
	local cached = ST.spell_icons[key]
	if cached ~= nil then return cached end
	local in_game = Engine.IsInGame()
	local h = 0
	if sp.cicon ~= nil then
		h = F.load_valid_image(sp.cicon)
	end
	if h == 0 then
		local folder = sp.is_item and "items" or "spellicons"
		h = F.load_valid_image("panorama/images/" .. folder .. "/" .. sp.icon .. "_png.vtex_c")
	end
	if in_game or sp.cicon == nil then
		ST.spell_icons[key] = h
	end
	return h
end

function F.ensure_pos(screen)
	if not ST.pos_loaded then
		ST.pos_loaded = true
		local sx = store.read_int("x6_next_dodger", "win_x", -1)
		local sy = store.read_int("x6_next_dodger", "win_y", -1)
		ST.x = sx >= 0 and sx or math.floor((screen.x - K.WIN_W) * 0.5)
		ST.y = sy >= 0 and sy or math.floor((screen.y - K.WIN_H) * 0.5)
	end
	if ST.drag then
		local mx, my = Input.GetCursorPos()
		ST.x = math.floor(mx - ST.dx + 0.5)
		ST.y = math.floor(my - ST.dy + 0.5)
	end
	if ST.x < 8 then ST.x = 8 end
	if ST.y < 8 then ST.y = 8 end
	local mx_lim = math.max(8, math.floor(screen.x - K.WIN_W - 8))
	local my_lim = math.max(8, math.floor(screen.y - K.WIN_H - 8))
	if ST.x > mx_lim then ST.x = mx_lim end
	if ST.y > my_lim then ST.y = my_lim end
end

function F.refresh_match_heroes(ctx)
	for k in pairs(ST.match_set) do ST.match_set[k] = nil end
	local cnt = 0
	if ctx and ctx.in_game and Engine.IsInGame() then
		local all = ctx.all_heroes
		local me = ctx.me
		local my_team = ctx.me_team
		for i = 1, #all do
			local h = all[i]
			if h ~= nil and h ~= me and not NPC.IsIllusion(h) and Entity.GetTeamNum(h) ~= my_team then
				local u = NPC.GetUnitName(h)
				local spec = ddb.HERO_BY_UNIT[u]
				if spec ~= nil and not ST.match_set[spec.id] then
					ST.match_set[spec.id] = true
					cnt = cnt + 1
				end
			end
		end
	end
	ST.match_count = cnt
end

function F.build_hero_list(ctx)
	local now = (ctx and ctx.now) or 0
	if ST.filter == ST.last_filter and #ST.hero_list > 0 then
		if not (ctx and ctx.in_game) or now < ST.next_list_t then
			return
		end
	end
	ST.last_filter = ST.filter
	ST.next_list_t = now + 1.0
	F.refresh_match_heroes(ctx)
	local out = ST.hero_list
	local n = 0
	local flt = ST.filter
	local has_match = ST.match_count > 0
	for i = 1, #ddb.HEROES do
		local h = ddb.HEROES[i]
		local list = ddb.BY_HERO[h.id]
		if list ~= nil and #list > 0 then
			local ok = false
			if flt == "all" then
				ok = true
			elseif flt == "match" then
				ok = (h.id == "items") or (has_match and ST.match_set[h.id] == true) or (not has_match)
			else
				ok = (h.attr == flt)
			end
			if ok then
				n = n + 1
				out[n] = h
			end
		end
	end
	for i = n + 1, #out do out[i] = nil end
	local found_sel = false
	for i = 1, n do
		if out[i].id == ST.sel_hero then found_sel = true; break end
	end
	if not found_sel and n > 0 then
		ST.sel_hero = out[1].id
		ST.scroll_r = 0
	end
end

function F.count_enabled(hero_id)
	local list = ddb.BY_HERO[hero_id]
	if list == nil then return 0, 0 end
	local on = 0
	for i = 1, #list do
		local c = ddb.CFG[list[i].id]
		if c and c.en then on = on + 1 end
	end
	return on, #list
end

function F.in_rect(mx, my, r)
	return mx >= r[1] and mx <= (r[1] + r[3]) and my >= r[2] and my <= (r[2] + r[4])
end

function F.set_rect(r, x, y, w, h)
	r[1], r[2], r[3], r[4] = x, y, w, h
end

function F.draw_btn(x, y, w, h, bg, txt, tcol, fnt, fsize, round)
	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), bg, round or 5, Enum.DrawFlags.RoundCornersAll)
	local sz = Render.TextSize(fnt, fsize, txt)
	Render.Text(fnt, fsize, txt, Vec2(math.floor(x + (w - sz.x) * 0.5), math.floor(y + (h - sz.y) * 0.5)), tcol)
end

function M.toggle()
	M.set_open(not M.open)
end

function M.set_open(val)
	M.open = val == true
	if M.open then
		ST.next_list_t = 0
	else
		ST.drag = false
	end
end

function M.on_frame(ctx)
	if not M.open then return end
	F.ensure_fonts()
	F.build_hero_list(ctx)

	local screen = Render.ScreenSize()
	F.ensure_pos(screen)
	local x, y = ST.x, ST.y
	local w, h = K.WIN_W, K.WIN_H

	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), C.BG, 8, Enum.DrawFlags.RoundCornersAll)
	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + K.HDR_H), C.HDR, 8, Enum.DrawFlags.RoundCornersTop)
	Render.Rect(Vec2(x, y), Vec2(x + w, y + h), C.BORDER, 8, Enum.DrawFlags.RoundCornersAll, 1)

	Render.Text(ST.f_fa, 13, "\u{f3ed}", Vec2(x + 12, y + 10), C.GOLD)
	Render.Text(ST.f_bold, 13, loc.t("x6_dg_win_title"), Vec2(x + 32, y + 9), C.TEXT)

	local cx = x + w - 30
	local cy = y + 6
	F.set_rect(ST.rects.close, cx, cy, 22, 22)
	F.draw_btn(cx, cy, 22, 22, C.BTN_CLOSE, "X", C.WHITE, ST.f_bold, 11, 5)

	local ty = y + K.HDR_H + 8
	local tx = x + K.PAD
	local tabs = ST.rects.tabs
	for i = 1, #K.FILTERS do
		local flt = K.FILTERS[i]
		local lbl = flt.raw or loc.t(flt.lbl_key)
		local tsz = Render.TextSize(ST.f_bold, 11, lbl)
		local bw = tsz.x + 18
		local bg = (ST.filter == flt.id) and C.TAB_ON or C.TAB_OFF
		local r = tabs[i]
		if r == nil then r = {}; tabs[i] = r end
		F.set_rect(r, tx, ty, bw, K.TAB_H)
		r.id = flt.id
		F.draw_btn(tx, ty, bw, K.TAB_H, bg, lbl, C.TEXT, ST.f_bold, 11, 5)
		tx = tx + bw + 6
	end
	for i = #K.FILTERS + 1, #tabs do tabs[i] = nil end

	local body_y = ty + K.TAB_H + 8
	local body_h = (y + h) - body_y - K.PAD
	local lx = x + K.PAD
	local lw = K.LEFT_W
	F.set_rect(ST.rects.left, lx, body_y, lw, body_h)
	Render.FilledRect(Vec2(lx, body_y), Vec2(lx + lw, body_y + body_h), C.PANE, 6, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(lx, body_y), Vec2(lx + lw, body_y + body_h), C.BORDER, 6, Enum.DrawFlags.RoundCornersAll, 1)

	local total_lh = #ST.hero_list * K.HERO_ROW_H + 8
	ST.max_scroll_l = math.max(0, total_lh - body_h)
	if ST.scroll_l > ST.max_scroll_l then ST.scroll_l = ST.max_scroll_l end
	if ST.scroll_l < 0 then ST.scroll_l = 0 end

	Render.PushClip(Vec2(lx + 2, body_y + 2), Vec2(lx + lw - 2, body_y + body_h - 2), false)
	local hrects = ST.rects.heroes
	local hn = 0
	local hy = body_y + 4 - ST.scroll_l
	local mx, my = Input.GetCursorPos()
	for i = 1, #ST.hero_list do
		local hr = ST.hero_list[i]
		if (hy + K.HERO_ROW_H) >= body_y and hy <= (body_y + body_h) then
			local sel = (hr.id == ST.sel_hero)
			local ry0 = math.max(body_y, hy)
			local ry1 = math.min(body_y + body_h, hy + K.HERO_ROW_H - 2)
			local hov = mx >= (lx + 4) and mx <= (lx + lw - 4) and my >= ry0 and my <= ry1
			if sel then
				Render.FilledRect(Vec2(lx + 4, hy), Vec2(lx + lw - 4, hy + K.HERO_ROW_H - 2), C.ROW_SEL, 5, Enum.DrawFlags.RoundCornersAll)
			elseif hov then
				Render.FilledRect(Vec2(lx + 4, hy), Vec2(lx + lw - 4, hy + K.HERO_ROW_H - 2), C.ROW_HOV, 5, Enum.DrawFlags.RoundCornersAll)
			end
			local icon = hr.unit and F.hero_icon(hr.unit) or 0
			if icon > 0 then
				Render.Image(icon, Vec2(lx + 10, hy + 4), Vec2(20, 20), C.WHITE, 4, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
			else
				Render.Text(ST.f_fa, 13, hr.unit and "\u{f007}" or "\u{f0b1}", Vec2(lx + 13, hy + 7), C.GOLD)
			end
			Render.Text(ST.f_reg, 12, hr.name, Vec2(lx + 36, hy + 7), C.TEXT)
			local on_c, tot_c = F.count_enabled(hr.id)
			local cnt_txt = tostring(on_c) .. "/" .. tostring(tot_c)
			local csz = Render.TextSize(ST.f_bold, 11, cnt_txt)
			Render.Text(ST.f_bold, 11, cnt_txt, Vec2(lx + lw - csz.x - 12, hy + 8), on_c > 0 and C.GREEN or C.MUTED)

			if ry1 > ry0 then
				hn = hn + 1
				local rr = hrects[hn]
				if rr == nil then rr = {}; hrects[hn] = rr end
				F.set_rect(rr, lx + 4, ry0, lw - 8, ry1 - ry0)
				rr.id = hr.id
			end
		end
		hy = hy + K.HERO_ROW_H
	end
	for i = hn + 1, #hrects do hrects[i] = nil end
	Render.PopClip()

	local rx = lx + lw + 8
	local rw = (x + w - K.PAD) - rx
	F.set_rect(ST.rects.right, rx, body_y, rw, body_h)
	Render.FilledRect(Vec2(rx, body_y), Vec2(rx + rw, body_y + body_h), C.PANE, 6, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(rx, body_y), Vec2(rx + rw, body_y + body_h), C.BORDER, 6, Enum.DrawFlags.RoundCornersAll, 1)

	local sel_h = ddb.HERO_BY_ID[ST.sel_hero]
	local bar_h = 34
	if sel_h ~= nil then
		local hicon = sel_h.unit and F.hero_icon(sel_h.unit) or 0
		if hicon > 0 then
			Render.Image(hicon, Vec2(rx + 10, body_y + 5), Vec2(24, 24), C.WHITE, 5, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
		else
			Render.Text(ST.f_fa, 15, "\u{f0b1}", Vec2(rx + 13, body_y + 9), C.GOLD)
		end
		Render.Text(ST.f_bold, 14, sel_h.name, Vec2(rx + 42, body_y + 9), C.TEXT)
	end

	local bx = rx + rw - 10
	local btn_specs = {
		{ rect = ST.rects.reset, lbl = loc.t("x6_dg_btn_reset"), w = 64, bg = C.BTN_BG },
		{ rect = ST.rects.all_off, lbl = loc.t("x6_dg_btn_all_off"), w = 68, bg = C.BTN_BG },
		{ rect = ST.rects.all_on, lbl = loc.t("x6_dg_btn_all_on"), w = 64, bg = C.CHIP_ON },
	}
	for i = 1, #btn_specs do
		local b = btn_specs[i]
		bx = bx - b.w
		F.set_rect(b.rect, bx, body_y + 6, b.w, 22)
		F.draw_btn(bx, body_y + 6, b.w, 22, b.bg, b.lbl, C.WHITE, ST.f_bold, 11, 4)
		bx = bx - 6
	end

	local list_y = body_y + bar_h + 4
	local list_h = body_h - bar_h - 8
	local sp_list = ddb.BY_HERO[ST.sel_hero] or {}
	local total_rh = #sp_list * (K.CARD_H + K.CARD_GAP) + 8
	ST.max_scroll_r = math.max(0, total_rh - list_h)
	if ST.scroll_r > ST.max_scroll_r then ST.scroll_r = ST.max_scroll_r end
	if ST.scroll_r < 0 then ST.scroll_r = 0 end

	Render.PushClip(Vec2(rx + 2, list_y), Vec2(rx + rw - 2, list_y + list_h), false)
	local srects = ST.rects.spells
	local crects = ST.rects.chips
	local sn, cn = 0, 0
	local sy = list_y + 2 - ST.scroll_r
	local chip_step = loc.t("x6_dg_chip_step")
	local chip_blink = loc.t("x6_dg_chip_blink")
	local chip_refl = loc.t("x6_dg_chip_reflect")
	local chip_inv = loc.t("x6_dg_chip_invuln")
	local chip_ban = loc.t("x6_dg_chip_banish")
	local chip_bkb = loc.t("x6_dg_chip_bkb")
	local chip_disp = loc.t("x6_dg_chip_dispel")

	for i = 1, #sp_list do
		local sp = sp_list[i]
		if (sy + K.CARD_H) >= list_y and sy <= (list_y + list_h) then
			local scfg = ddb.get_cfg(sp.id)
			local en = scfg and scfg.en
			local cx0 = rx + 8
			local cw = rw - 16
			Render.FilledRect(Vec2(cx0, sy), Vec2(cx0 + cw, sy + K.CARD_H), en and C.CARD or C.CARD_OFF, 6, Enum.DrawFlags.RoundCornersAll)
			Render.Rect(Vec2(cx0, sy), Vec2(cx0 + cw, sy + K.CARD_H), en and C.BORDER_SEL or C.BORDER, 6, Enum.DrawFlags.RoundCornersAll, 1)

			local sicon = F.spell_icon(sp)
			if sicon > 0 then
				Render.Image(sicon, Vec2(cx0 + 8, sy + 8), Vec2(28, 28), C.WHITE, 4, Enum.DrawFlags.RoundCornersAll, UV0, UV1, en and 0.0 or 0.75)
			else
				Render.FilledRect(Vec2(cx0 + 8, sy + 8), Vec2(cx0 + 36, sy + 36), C.CHIP_OFF, 4, Enum.DrawFlags.RoundCornersAll)
				Render.Text(ST.f_fa, 12, "\u{f0e7}", Vec2(cx0 + 17, sy + 15), C.MUTED)
			end

			local nx = cx0 + 44
			Render.Text(ST.f_bold, 12, sp.name, Vec2(nx, sy + 8), en and C.TEXT or C.MUTED)
			local nsz = Render.TextSize(ST.f_bold, 12, sp.name)
			local tag_x = nx + nsz.x + 8
			local ktag = K.KIND_TAG[sp.kind] or "SPELL"
			Render.Text(ST.f_bold, 10, ktag, Vec2(tag_x, sy + 10), C.MUTED)
			tag_x = tag_x + Render.TextSize(ST.f_bold, 10, ktag).x + 8
			if not sp.bkb then
				Render.Text(ST.f_bold, 10, "!BKB", Vec2(tag_x, sy + 10), C.WARN)
			end

			local tgw = 46
			local tgx = cx0 + cw - tgw - 8
			local tgy = sy + 8
			F.draw_btn(tgx, tgy, tgw, 20, en and C.CHIP_ON or C.CHIP_OFF, loc.t(en and "x6_hud_on" or "x6_hud_off"), C.WHITE, ST.f_bold, 10, 4)
			if tgy >= list_y and (tgy + 20) <= (list_y + list_h) then
				sn = sn + 1
				local sr = srects[sn]
				if sr == nil then sr = {}; srects[sn] = sr end
				F.set_rect(sr, tgx, tgy, tgw, 20)
				sr.id = sp.id
			end

			local ch_x = cx0 + 44
			local ch_y = sy + 40
			local is_deb = (sp.kind == "debuff")
			local is_del = (sp.kind == "delayed")
			local chip_defs = {
				{ show = (sp.kind == "aoe" or sp.kind == "linear"), opt = "sidestep", lbl = chip_step },
				{ show = (not is_deb and not is_del), opt = "blink", lbl = chip_blink },
				{ show = (sp.reflect == true), opt = "reflect", lbl = chip_refl },
				{ show = (not is_deb), opt = "invuln", lbl = chip_inv },
				{ show = (not is_deb), opt = "banish", lbl = chip_ban },
				{ show = (sp.bkb and not is_deb), opt = "bkb", lbl = chip_bkb },
				{ show = (is_deb or is_del), opt = "dispel", lbl = chip_disp },
			}
			for j = 1, #chip_defs do
				local cd = chip_defs[j]
				if cd.show then
					local on = scfg and scfg[cd.opt]
					local csz = Render.TextSize(ST.f_bold, 10, cd.lbl)
					local chw = csz.x + 14
					F.draw_btn(ch_x, ch_y, chw, 20, on and C.CHIP_ON or C.CHIP_OFF, cd.lbl, on and C.WHITE or C.MUTED, ST.f_bold, 10, 4)
					if ch_y >= list_y and (ch_y + 20) <= (list_y + list_h) then
						cn = cn + 1
						local cr = crects[cn]
						if cr == nil then cr = {}; crects[cn] = cr end
						F.set_rect(cr, ch_x, ch_y, chw, 20)
						cr.id = sp.id
						cr.opt = cd.opt
					end
					ch_x = ch_x + chw + 5
				end
			end
		end
		sy = sy + K.CARD_H + K.CARD_GAP
	end
	for i = sn + 1, #srects do srects[i] = nil end
	for i = cn + 1, #crects do crects[i] = nil end
	Render.PopClip()
end

function M.on_key(data)
	if data == nil then return true end
	local hk = cfg.v.dodger.ui_key_code
	local alt = cfg.v.dodger.ui_key_code_alt
	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN and hk ~= nil and hk ~= Enum.ButtonCode.KEY_NONE then
		local two_keys = alt ~= nil and alt ~= Enum.ButtonCode.KEY_NONE
		local open_key = (data.key == hk and (not two_keys or Input.IsKeyDown(alt)))
			or (two_keys and data.key == alt and Input.IsKeyDown(hk))
		if open_key and not Input.IsInputCaptured() then
			M.toggle()
			return false
		end
	end

	if not M.open then return true end

	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN and data.key == Enum.ButtonCode.KEY_ESCAPE then
		M.set_open(false)
		return false
	end

	local mx, my = Input.GetCursorPos()
	local in_win = mx >= ST.x and mx <= (ST.x + K.WIN_W) and my >= ST.y and my <= (ST.y + K.WIN_H)

	if data.event == Enum.EKeyEvent.EKeyEvent_SCROLL_UP or data.event == Enum.EKeyEvent.EKeyEvent_SCROLL_DOWN then
		if in_win then
			local delta = (data.event == Enum.EKeyEvent.EKeyEvent_SCROLL_DOWN) and K.SCROLL_STEP or -K.SCROLL_STEP
			if F.in_rect(mx, my, ST.rects.left) then
				ST.scroll_l = math.max(0, math.min(ST.max_scroll_l, ST.scroll_l + delta))
			elseif F.in_rect(mx, my, ST.rects.right) then
				ST.scroll_r = math.max(0, math.min(ST.max_scroll_r, ST.scroll_r + delta))
			end
			return false
		end
		return true
	end

	if data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end

	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP and ST.drag then
		ST.drag = false
		store.write_int("x6_next_dodger", "win_x", ST.x)
		store.write_int("x6_next_dodger", "win_y", ST.y)
		return false
	end

	if data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN or not in_win then
		return true
	end

	if F.in_rect(mx, my, ST.rects.close) then
		M.set_open(false)
		return false
	end

	if my <= (ST.y + K.HDR_H) then
		ST.drag = true
		ST.dx = mx - ST.x
		ST.dy = my - ST.y
		return false
	end

	local tabs = ST.rects.tabs
	for i = 1, #tabs do
		if F.in_rect(mx, my, tabs[i]) then
			ST.filter = tabs[i].id
			ST.scroll_l = 0
			ST.next_list_t = 0
			return false
		end
	end

	if F.in_rect(mx, my, ST.rects.all_on) then
		ddb.set_hero_enabled(ST.sel_hero, true)
		return false
	elseif F.in_rect(mx, my, ST.rects.all_off) then
		ddb.set_hero_enabled(ST.sel_hero, false)
		return false
	elseif F.in_rect(mx, my, ST.rects.reset) then
		ddb.reset_hero(ST.sel_hero)
		return false
	end

	local hrects = ST.rects.heroes
	for i = 1, #hrects do
		if F.in_rect(mx, my, hrects[i]) then
			ST.sel_hero = hrects[i].id
			ST.scroll_r = 0
			return false
		end
	end

	local srects = ST.rects.spells
	for i = 1, #srects do
		local sr = srects[i]
		if F.in_rect(mx, my, sr) then
			local c = ddb.get_cfg(sr.id)
			if c then ddb.set_opt(sr.id, "en", not c.en) end
			return false
		end
	end

	local crects = ST.rects.chips
	for i = 1, #crects do
		local cr = crects[i]
		if F.in_rect(mx, my, cr) then
			local c = ddb.get_cfg(cr.id)
			if c then ddb.set_opt(cr.id, cr.opt, not c[cr.opt]) end
			return false
		end
	end

	return false
end

function M.on_game_end()
	ST.spell_icons = {}
	ST.hero_icons = {}
end

return M
