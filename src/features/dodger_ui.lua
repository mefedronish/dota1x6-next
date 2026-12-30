local cfg = use("core.cfg")
local loc = use("core.loc")
local net = use("core.net")
local store = use("core.store")
local item_icons = use("core.item_icons")
local theme = use("ui.theme")
local ddb = use("features.dodger_db")

local M = {
	open = false,
}

local ROUND_ALL = Enum.DrawFlags.RoundCornersAll
local ROUND_NONE = Enum.DrawFlags.None
local UV0 = Vec2(0, 0)
local UV1 = Vec2(1, 1)

local K = {
	WIN_W = 840,
	WIN_H = 540,
	HDR_H = 34,
	TAB_H = 26,
	FOOTER_H = 24,
	LEFT_W = 228,
	PAD = 10,
	HERO_BAR_H = 38,
	HERO_ROW_H = 30,
	CARD_H = 74,
	CARD_GAP = 6,
	SCROLL_STEP = 40,
	SW_W = 38,
	SW_H = 18,
	FILTERS = {
		{ id = "match", lbl_key = "x6_dg_tab_match" },
		{ id = "all", lbl_key = "x6_dg_tab_all" },
		{ id = "str", raw = "STR" },
		{ id = "agi", raw = "AGI" },
		{ id = "int", raw = "INT" },
		{ id = "uni", raw = "UNI" },
		{ id = "item", lbl_key = "x6_dg_tab_items" },
	},
	KIND_KEYS = {
		proj = "x6_dg_kind_proj",
		linear = "x6_dg_kind_linear",
		aoe = "x6_dg_kind_aoe",
		phase = "x6_dg_kind_phase",
		debuff = "x6_dg_kind_debuff",
		delayed = "x6_dg_kind_delayed",
	},
	CHIP_SPECS = {
		{ opt = "sidestep", lbl_key = "x6_dg_chip_step", tip_key = "x6_dg_tip_step", icon = "boots", mode = "step" },
		{ opt = "blink", lbl_key = "x6_dg_chip_blink", tip_key = "x6_dg_tip_blink", icon = "blink", mode = "no_deb_del" },
		{ opt = "reflect", lbl_key = "x6_dg_chip_reflect", tip_key = "x6_dg_tip_reflect", icon = "lotus_orb", mode = "reflect" },
		{ opt = "invuln", lbl_key = "x6_dg_chip_invuln", tip_key = "x6_dg_tip_invuln", icon = "manta", mode = "no_deb" },
		{ opt = "banish", lbl_key = "x6_dg_chip_banish", tip_key = "x6_dg_tip_banish", icon = "cyclone", mode = "no_deb" },
		{ opt = "bkb", lbl_key = "x6_dg_chip_bkb", tip_key = "x6_dg_tip_bkb", icon = "black_king_bar", mode = "bkb" },
		{ opt = "dispel", lbl_key = "x6_dg_chip_dispel", tip_key = "x6_dg_tip_dispel", icon = "disperser", mode = "deb_del" },
	},
}

local C = {
	WHITE = Color(255, 255, 255, 255),
	KNOB = Color(242, 244, 248, 255),
	HOV = Color(255, 255, 255, 16),
	SW_OFF = Color(48, 52, 62, 235),
	PILL_ON_BG = Color(28, 72, 44, 210),
	PILL_ON_BD = Color(86, 218, 128, 195),
	PILL_OFF_BG = Color(16, 18, 23, 210),
	PILL_OFF_BD = Color(255, 255, 255, 26),
	PILL_HOV_BD = Color(255, 255, 255, 85),
	CLOSE_HOV = Color(205, 58, 58, 235),
	BADGE_BG = Color(255, 255, 255, 16),
	LEG_BG = Color(88, 66, 18, 190),
	LEG_BD = Color(248, 200, 74, 150),
	PIERCE_BG = Color(98, 26, 26, 200),
	PIERCE_BD = Color(235, 86, 86, 165),
	SCROLL_TRK = Color(255, 255, 255, 14),
	SCROLL_THM = Color(255, 255, 255, 70),
	STATUS_ON_BG = Color(24, 68, 40, 210),
	STATUS_OFF_BG = Color(82, 26, 26, 210),
}

local ST = {
	pos_loaded = false,
	x = -1,
	y = -1,
	drag = false,
	dx = 0,
	dy = 0,
	filter = "all",
	filter_picked = false,
	last_filter = nil,
	last_net_ver = -1,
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
	cat_icons = {},
	tip_title = nil,
	tip_desc = nil,
	tip_warn = nil,
	btn_specs = {
		{ rect = { 0, 0, 0, 0 }, lbl_key = "x6_dg_btn_reset", tip_key = "x6_dg_tip_reset", w = 68, is_primary = false },
		{ rect = { 0, 0, 0, 0 }, lbl_key = "x6_dg_btn_all_off", tip_key = "x6_dg_tip_all_off", w = 74, is_primary = false },
		{ rect = { 0, 0, 0, 0 }, lbl_key = "x6_dg_btn_all_on", tip_key = "x6_dg_tip_all_on", w = 68, is_primary = true },
	},
	rects = {
		close = { 0, 0, 0, 0 },
		left = { 0, 0, 0, 0 },
		right = { 0, 0, 0, 0 },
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
	ST.f_bold = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD)
	ST.f_reg = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL)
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
	if cached ~= nil and (cached > 0 or Engine.IsInGame()) then return cached end
	local h = F.load_valid_image("panorama/images/heroes/icons/" .. unit .. "_png.vtex_c")
	if h > 0 or Engine.IsInGame() then
		ST.hero_icons[unit] = h
	end
	return h
end

function F.spell_icon(sp)
	local key = sp.id
	local cached = ST.spell_icons[key]
	if cached ~= nil and (cached > 0 or Engine.IsInGame()) then return cached end
	local in_game = Engine.IsInGame()
	local h = 0
	if sp.cicon ~= nil then
		h = F.load_valid_image(sp.cicon)
	end
	if h == 0 then
		if sp.is_item then
			h = item_icons.get(sp.icon, sp.tex)
		else
			h = F.load_valid_image("panorama/images/spellicons/" .. sp.icon .. "_png.vtex_c")
			if h == 0 then
				local def_name = Ability.GetDefaultName(sp.icon)
				if type(def_name) == "string" and def_name ~= "" and def_name ~= sp.icon then
					h = F.load_valid_image("panorama/images/spellicons/" .. def_name .. "_png.vtex_c")
				end
			end
		end
	end
	if in_game or h > 0 then
		ST.spell_icons[key] = h
	end
	return h
end

function F.cat_icon(opt, icon_name)
	local cached = ST.cat_icons[opt]
	if cached ~= nil and (cached > 0 or Engine.IsInGame()) then return cached end
	local h = item_icons.get(icon_name)
	if h > 0 or Engine.IsInGame() then
		ST.cat_icons[opt] = h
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
	if ST.drag and Menu.Opened() then ST.drag = false end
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
		local me = ctx.me
		local cp = type(net.data.custom_pick) == "table" and net.data.custom_pick or {}
		local lobby = type(cp.player_lobby) == "table" and cp.player_lobby.lobby_players or nil

		local lp = net.data.local_player_id
		if lp == nil or lp < 0 then
			lp = ctx.me_pid
		end
		if lp == nil then lp = -1 end

		local my_team = ctx.me_team
		if (my_team == nil or my_team < 2) and net.data.local_team ~= nil and net.data.local_team >= 2 then
			my_team = net.data.local_team
		end
		if (my_team == nil or my_team < 2) and lp >= 0 and type(lobby) == "table" then
			local me_lob = lobby[tostring(lp)]
			if type(me_lob) == "table" and me_lob.player_team ~= nil then
				my_team = tonumber(me_lob.player_team) or -1
			end
		end
		if my_team == nil then my_team = -1 end

		local pid_team = {}
		if type(lobby) == "table" then
			for k, v in pairs(lobby) do
				local pid = tonumber(k)
				if pid ~= nil and type(v) == "table" and v.player_team ~= nil then
					pid_team[pid] = tonumber(v.player_team)
				end
			end
		end
		local players = Players.GetAll()
		if players ~= nil then
			for i = 1, #players do
				local p = players[i]
				if p ~= nil then
					local pid = Player.GetPlayerID(p)
					if pid ~= nil and pid >= 0 then
						local pt = Entity.GetTeamNum(p)
						if pt ~= nil and pt >= 2 then
							pid_team[pid] = pt
						end
					end
				end
			end
		end

		local function add_enemy_unit(u)
			if type(u) ~= "string" then return end
			local spec = ddb.HERO_BY_UNIT[u]
			if spec ~= nil and not ST.match_set[spec.id] then
				ST.match_set[spec.id] = true
				cnt = cnt + 1
			end
		end

		local function add_pid_unit(pid, u)
			if pid == nil or pid < 0 or (lp >= 0 and pid == lp) then return end
			local pt = pid_team[pid]
			if my_team >= 2 and pt ~= nil and pt >= 2 and pt == my_team then return end
			add_enemy_unit(u)
		end

		if type(net.data.players_heroes) == "table" then
			for k, v in pairs(net.data.players_heroes) do
				if type(v) == "table" then
					add_pid_unit(tonumber(k), v.hero)
				end
			end
		end
		if type(net.data.networth) == "table" then
			for k, v in pairs(net.data.networth) do
				if type(v) == "table" then
					add_pid_unit(tonumber(k), v.hero_name)
				end
			end
		end
		if type(lobby) == "table" then
			for k, v in pairs(lobby) do
				if type(v) == "table" then
					add_pid_unit(tonumber(k), v.picked_hero)
				end
			end
		end

		if players ~= nil then
			for i = 1, #players do
				local p = players[i]
				if p ~= nil then
					local pid = Player.GetPlayerID(p)
					local pt = Entity.GetTeamNum(p)
					if pid ~= nil and pid >= 0 and (lp < 0 or pid ~= lp)
						and not (my_team >= 2 and pt ~= nil and pt >= 2 and pt == my_team) then
						local h = Player.GetAssignedHero(p)
						if h ~= nil and Entity.IsEntity(h) and h ~= me
							and not ctx.is_illusion(h) and not ctx.is_mk_soldier(h) then
							add_enemy_unit(NPC.GetUnitName(h))
						end
					end
				end
			end
		end

		local all = ctx.all_heroes
		for i = 1, #all do
			local h = all[i]
			if h ~= nil and h ~= me and Entity.IsEntity(h)
				and not ctx.is_illusion(h) and not ctx.is_mk_soldier(h) then
				local ht = Entity.GetTeamNum(h)
				if (my_team >= 2 and ht ~= nil and ht ~= my_team) or (me ~= nil and not Entity.IsSameTeam(h, me)) then
					add_enemy_unit(NPC.GetUnitName(h))
				end
			end
		end
	end
	ST.match_count = cnt
end

function F.build_hero_list(ctx)
	local now = (ctx and ctx.now) or 0
	local net_dirty = (net.version ~= ST.last_net_ver)
	if not net_dirty and ST.filter == ST.last_filter and #ST.hero_list > 0 then
		if not (ctx and ctx.in_game) or now < ST.next_list_t then
			return
		end
	end
	ST.last_net_ver = net.version
	F.refresh_match_heroes(ctx)
	if not ST.filter_picked and ST.match_count > 0 then
		ST.filter = "match"
	end
	ST.last_filter = ST.filter
	ST.next_list_t = now + 1.0
	local out = ST.hero_list
	local n = 0
	local flt = ST.filter
	for i = 1, #ddb.HEROES do
		local h = ddb.HEROES[i]
		local list = ddb.BY_HERO[h.id]
		if list ~= nil and #list > 0 then
			local ok = false
			if flt == "all" then
				ok = true
			elseif flt == "match" then
				ok = (h.id == "items") or (ST.match_set[h.id] == true)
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

function F.count_total_enabled()
	local spells = ddb.SPELLS
	local on = 0
	for i = 1, #spells do
		local c = ddb.CFG[spells[i].id]
		if c and c.en then on = on + 1 end
	end
	return on, #spells
end

function F.in_rect(mx, my, r)
	return mx >= r[1] and mx <= (r[1] + r[3]) and my >= r[2] and my <= (r[2] + r[4])
end

function F.set_rect(r, x, y, w, h)
	r[1], r[2], r[3], r[4] = x, y, w, h
end

function F.set_tip(title, desc, warn)
	ST.tip_title = title
	ST.tip_desc = desc
	ST.tip_warn = warn
end

function F.chip_visible(cs, sp)
	local mode = cs.mode
	local k = sp.kind
	if mode == "step" then
		return k == "aoe" or k == "linear"
	elseif mode == "no_deb_del" then
		return k ~= "debuff" and k ~= "delayed"
	elseif mode == "reflect" then
		return sp.reflect == true
	elseif mode == "no_deb" then
		return k ~= "debuff"
	elseif mode == "bkb" then
		return sp.bkb and k ~= "debuff"
	elseif mode == "deb_del" then
		return sp.dispel and (k == "debuff" or k == "delayed")
	end
	return false
end

function F.chip_global_off(opt, dg)
	if opt == "sidestep" then
		return not dg.use_sidestep
	elseif opt == "blink" then
		return not dg.use_blink
	elseif opt == "bkb" then
		return not dg.use_bkb
	elseif opt == "dispel" then
		return not dg.auto_dispel
	end
	return not dg.items and not dg.spells
end

function F.draw_scrollbar(x, y, h, scroll, max_scroll)
	if max_scroll <= 0 then return end
	local bar_w = 4
	local track_h = h - 8
	if track_h < 20 then return end
	local ty = y + 4
	Render.FilledRect(Vec2(x, ty), Vec2(x + bar_w, ty + track_h), C.SCROLL_TRK, 2, ROUND_ALL)
	local ratio = track_h / (track_h + max_scroll)
	local thumb_h = math.max(24, math.floor(track_h * ratio))
	local thumb_y = ty + math.floor((track_h - thumb_h) * (scroll / max_scroll))
	Render.FilledRect(Vec2(x, thumb_y), Vec2(x + bar_w, thumb_y + thumb_h), C.SCROLL_THM, 2, ROUND_ALL)
end

function F.draw_toggle(x, y, on, hov, tc)
	local w = K.SW_W
	local h = K.SW_H
	local track = on and tc.accent or C.SW_OFF
	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), track, 9, ROUND_ALL)
	if hov then
		Render.Rect(Vec2(x, y), Vec2(x + w, y + h), C.PILL_HOV_BD, 9, ROUND_ALL, 1)
	else
		Render.Rect(Vec2(x, y), Vec2(x + w, y + h), on and tc.accent or tc.bd, 9, ROUND_ALL, 1)
	end
	local kx = on and (x + w - 16) or (x + 2)
	local ky = y + 2
	Render.FilledRect(Vec2(kx, ky), Vec2(kx + 14, ky + 14), C.KNOB, 7, ROUND_ALL)
end

function F.draw_tooltip(mx, my, screen, tc)
	local title = ST.tip_title
	if title == nil then return end
	local desc = ST.tip_desc
	local warn = ST.tip_warn
	local pad_x = 10
	local pad_y = 7
	local tsz = Render.TextSize(ST.f_bold, 11, title)
	local max_w = tsz.x
	local h = pad_y * 2 + tsz.y
	local dsz, wsz
	if desc ~= nil and desc ~= "" then
		dsz = Render.TextSize(ST.f_reg, 11, desc)
		if dsz.x > max_w then max_w = dsz.x end
		h = h + 4 + dsz.y
	end
	if warn ~= nil and warn ~= "" then
		wsz = Render.TextSize(ST.f_bold, 10, warn)
		if wsz.x > max_w then max_w = wsz.x end
		h = h + 4 + wsz.y
	end
	local w = max_w + pad_x * 2 + 2
	local tx = mx + 14
	local ty = my + 16
	if (tx + w) > (screen.x - 8) then tx = mx - w - 10 end
	if (ty + h) > (screen.y - 8) then ty = my - h - 10 end
	if tx < 6 then tx = 6 end
	if ty < 6 then ty = 6 end

	Render.FilledRect(Vec2(tx, ty), Vec2(tx + w, ty + h), tc.hdr, 5, ROUND_ALL)
	Render.FilledRect(Vec2(tx + 1, ty + 3), Vec2(tx + 3, ty + h - 3), warn and tc.warn or tc.accent, 1, ROUND_ALL)
	Render.Rect(Vec2(tx, ty), Vec2(tx + w, ty + h), tc.bd, 5, ROUND_ALL, 1)

	local cy = ty + pad_y
	Render.Text(ST.f_bold, 11, title, Vec2(tx + pad_x + 2, cy), tc.t1)
	cy = cy + tsz.y + 4
	if dsz ~= nil then
		Render.Text(ST.f_reg, 11, desc, Vec2(tx + pad_x + 2, cy), tc.t2)
		cy = cy + dsz.y + 4
	end
	if wsz ~= nil then
		Render.Text(ST.f_bold, 10, warn, Vec2(tx + pad_x + 2, cy), tc.warn)
	end
end

function M.toggle()
	M.set_open(not M.open)
end

function M.set_open(val)
	M.open = val == true
	if M.open then
		ST.next_list_t = 0
		ST.last_filter = nil
	else
		ST.drag = false
		ST.tip_title = nil
		ST.tip_desc = nil
		ST.tip_warn = nil
	end
end

function M.on_frame(ctx)
	if not M.open then return end
	F.ensure_fonts()
	theme.refresh(ctx and ctx.now or nil)
	local tc = theme.C
	local dg = cfg.v.dodger
	F.build_hero_list(ctx)

	ST.tip_title = nil
	ST.tip_desc = nil
	ST.tip_warn = nil

	local screen = Render.ScreenSize()
	F.ensure_pos(screen)
	local x, y = ST.x, ST.y
	local w, h = K.WIN_W, K.WIN_H
	local mx, my = Input.GetCursorPos()

	theme.draw_frame(x, y, w, h, K.HDR_H, false, nil)

	Render.Text(ST.f_fa, 13, "\u{f3ed}", Vec2(x + 12, y + 10), tc.accent)
	local title_txt = loc.t("x6_dg_win_title")
	Render.Text(ST.f_bold, 13, title_txt, Vec2(x + 32, y + 9), tc.t1)
	local t_w = Render.TextSize(ST.f_bold, 13, title_txt).x

	local dg_on = cfg.v.core.enabled and dg.enabled
	local st_txt = loc.t(dg_on and "x6_dg_status_on" or "x6_dg_status_off")
	local st_sz = Render.TextSize(ST.f_bold, 10, st_txt)
	local st_x = x + 44 + t_w
	local st_w = st_sz.x + 16
	Render.FilledRect(Vec2(st_x, y + 8), Vec2(st_x + st_w, y + 26), dg_on and C.STATUS_ON_BG or C.STATUS_OFF_BG, 9, ROUND_ALL)
	Render.Text(ST.f_bold, 10, st_txt, Vec2(st_x + 8, y + 11), dg_on and tc.ok or tc.danger)

	local cx = x + w - 30
	local cy = y + 6
	F.set_rect(ST.rects.close, cx, cy, 22, 22)
	local close_hov = F.in_rect(mx, my, ST.rects.close)
	Render.FilledRect(Vec2(cx, cy), Vec2(cx + 22, cy + 22), close_hov and C.CLOSE_HOV or tc.btn, 4, ROUND_ALL)
	Render.Rect(Vec2(cx, cy), Vec2(cx + 22, cy + 22), tc.bd, 4, ROUND_ALL, 1)
	local xsz = Render.TextSize(ST.f_bold, 11, "X")
	Render.Text(ST.f_bold, 11, "X", Vec2(math.floor(cx + (22 - xsz.x) * 0.5), math.floor(cy + (22 - xsz.y) * 0.5)), close_hov and C.WHITE or tc.t2)

	local ty = y + K.HDR_H + 8
	local tx = x + K.PAD
	local tabs = ST.rects.tabs
	for i = 1, #K.FILTERS do
		local flt = K.FILTERS[i]
		local lbl = flt.raw or loc.t(flt.lbl_key)
		if flt.id == "match" and ST.match_count > 0 then
			lbl = lbl .. " (" .. tostring(ST.match_count) .. ")"
		end
		local tsz = Render.TextSize(ST.f_bold, 11, lbl)
		local bw = tsz.x + 20
		local r = tabs[i]
		if r == nil then r = {}; tabs[i] = r end
		F.set_rect(r, tx, ty, bw, K.TAB_H)
		r.id = flt.id
		local active = (ST.filter == flt.id)
		local hov = F.in_rect(mx, my, r)
		local bg = active and tc.card_sel or (hov and tc.card or tc.row_b)
		Render.FilledRect(Vec2(tx, ty), Vec2(tx + bw, ty + K.TAB_H), bg, 4, ROUND_ALL)
		Render.Rect(Vec2(tx, ty), Vec2(tx + bw, ty + K.TAB_H), active and tc.accent or tc.bd, 4, ROUND_ALL, 1)
		if active then
			Render.FilledRect(Vec2(tx + 4, ty + K.TAB_H - 2), Vec2(tx + bw - 4, ty + K.TAB_H), tc.accent, 1, ROUND_ALL)
		end
		Render.Text(ST.f_bold, 11, lbl, Vec2(math.floor(tx + (bw - tsz.x) * 0.5), math.floor(ty + (K.TAB_H - tsz.y) * 0.5)), active and tc.t1 or tc.t2)
		tx = tx + bw + 5
	end
	for i = #K.FILTERS + 1, #tabs do tabs[i] = nil end

	local footer_y = y + h - K.FOOTER_H
	local body_y = ty + K.TAB_H + 8
	local body_h = footer_y - body_y - 6
	local lx = x + K.PAD
	local lw = K.LEFT_W
	F.set_rect(ST.rects.left, lx, body_y, lw, body_h)
	Render.FilledRect(Vec2(lx, body_y), Vec2(lx + lw, body_y + body_h), tc.pane, 6, ROUND_ALL)
	Render.Rect(Vec2(lx, body_y), Vec2(lx + lw, body_y + body_h), tc.bd, 6, ROUND_ALL, 1)

	local total_lh = #ST.hero_list * K.HERO_ROW_H + 8
	ST.max_scroll_l = math.max(0, total_lh - body_h)
	if ST.scroll_l > ST.max_scroll_l then ST.scroll_l = ST.max_scroll_l end
	if ST.scroll_l < 0 then ST.scroll_l = 0 end
	local l_in_w = lw - (ST.max_scroll_l > 0 and 12 or 8)

	Render.PushClip(Vec2(lx + 2, body_y + 2), Vec2(lx + lw - 2, body_y + body_h - 2), false)
	local hrects = ST.rects.heroes
	local hn = 0
	local hy = body_y + 4 - ST.scroll_l
	for i = 1, #ST.hero_list do
		local hr = ST.hero_list[i]
		if (hy + K.HERO_ROW_H) >= body_y and hy <= (body_y + body_h) then
			local sel = (hr.id == ST.sel_hero)
			local ry0 = math.max(body_y, hy)
			local ry1 = math.min(body_y + body_h, hy + K.HERO_ROW_H - 2)
			local hov = mx >= (lx + 4) and mx <= (lx + 4 + l_in_w) and my >= ry0 and my <= ry1
			if sel then
				Render.FilledRect(Vec2(lx + 4, hy), Vec2(lx + 4 + l_in_w, hy + K.HERO_ROW_H - 2), tc.card_sel, 4, ROUND_ALL)
				Render.FilledRect(Vec2(lx + 4, hy + 4), Vec2(lx + 6, hy + K.HERO_ROW_H - 6), tc.accent, 1, ROUND_ALL)
			elseif hov then
				Render.FilledRect(Vec2(lx + 4, hy), Vec2(lx + 4 + l_in_w, hy + K.HERO_ROW_H - 2), C.HOV, 4, ROUND_ALL)
			end
			local icon = hr.unit and F.hero_icon(hr.unit) or 0
			if icon > 0 then
				Render.Image(icon, Vec2(lx + 11, hy + 4), Vec2(20, 20), C.WHITE, 4, ROUND_ALL, UV0, UV1, 0)
			else
				Render.Text(ST.f_fa, 13, hr.unit and "\u{f007}" or "\u{f0b1}", Vec2(lx + 14, hy + 7), tc.gold)
			end
			Render.Text(ST.f_reg, 12, hr.name, Vec2(lx + 37, hy + 7), sel and tc.t1 or tc.t2)
			local on_c, tot_c = F.count_enabled(hr.id)
			local cnt_txt = tostring(on_c) .. "/" .. tostring(tot_c)
			local csz = Render.TextSize(ST.f_bold, 11, cnt_txt)
			Render.Text(ST.f_bold, 11, cnt_txt, Vec2(lx + 4 + l_in_w - csz.x - 6, hy + 8), on_c > 0 and tc.ok or tc.t3)

			if ry1 > ry0 then
				hn = hn + 1
				local rr = hrects[hn]
				if rr == nil then rr = {}; hrects[hn] = rr end
				F.set_rect(rr, lx + 4, ry0, l_in_w, ry1 - ry0)
				rr.id = hr.id
			end
		end
		hy = hy + K.HERO_ROW_H
	end
	for i = hn + 1, #hrects do hrects[i] = nil end
	Render.PopClip()
	F.draw_scrollbar(lx + lw - 6, body_y, body_h, ST.scroll_l, ST.max_scroll_l)

	local rx = lx + lw + 8
	local rw = (x + w - K.PAD) - rx
	F.set_rect(ST.rects.right, rx, body_y, rw, body_h)
	Render.FilledRect(Vec2(rx, body_y), Vec2(rx + rw, body_y + body_h), tc.pane, 6, ROUND_ALL)
	Render.Rect(Vec2(rx, body_y), Vec2(rx + rw, body_y + body_h), tc.bd, 6, ROUND_ALL, 1)

	local sel_h = ddb.HERO_BY_ID[ST.sel_hero]
	local sel_on, sel_tot = F.count_enabled(ST.sel_hero)
	if sel_h ~= nil then
		local hicon = sel_h.unit and F.hero_icon(sel_h.unit) or 0
		if hicon > 0 then
			Render.Image(hicon, Vec2(rx + 10, body_y + 6), Vec2(26, 26), C.WHITE, 5, ROUND_ALL, UV0, UV1, 0)
		else
			Render.Text(ST.f_fa, 16, "\u{f0b1}", Vec2(rx + 14, body_y + 10), tc.gold)
		end
		Render.Text(ST.f_bold, 14, sel_h.name, Vec2(rx + 44, body_y + 5), tc.t1)
		Render.Text(ST.f_reg, 10, string.format(loc.t("x6_dg_hero_count"), sel_on, sel_tot), Vec2(rx + 44, body_y + 22), tc.t3)
	end

	local bx = rx + rw - 10
	local bspecs = ST.btn_specs
	for i = 1, #bspecs do
		local b = bspecs[i]
		local lbl = loc.t(b.lbl_key)
		bx = bx - b.w
		F.set_rect(b.rect, bx, body_y + 8, b.w, 22)
		local hov = F.in_rect(mx, my, b.rect)
		local bg = b.is_primary and (hov and tc.accent or C.STATUS_ON_BG) or (hov and tc.card_sel or tc.btn)
		local bd = b.is_primary and (hov and tc.accent or tc.ok) or (hov and tc.accent or tc.bd)
		Render.FilledRect(Vec2(bx, body_y + 8), Vec2(bx + b.w, body_y + 30), bg, 4, ROUND_ALL)
		Render.Rect(Vec2(bx, body_y + 8), Vec2(bx + b.w, body_y + 30), bd, 4, ROUND_ALL, 1)
		local lsz = Render.TextSize(ST.f_bold, 11, lbl)
		Render.Text(ST.f_bold, 11, lbl, Vec2(math.floor(bx + (b.w - lsz.x) * 0.5), math.floor(body_y + 8 + (22 - lsz.y) * 0.5)), b.is_primary and tc.t1 or (hov and tc.t1 or tc.t2))
		if hov then
			F.set_tip(lbl, loc.t(b.tip_key), nil)
		end
		bx = bx - 6
	end
	Render.FilledRect(Vec2(rx + 1, body_y + K.HERO_BAR_H), Vec2(rx + rw - 1, body_y + K.HERO_BAR_H + 1), tc.sep, 0, ROUND_NONE)

	local list_y = body_y + K.HERO_BAR_H + 4
	local list_h = body_h - K.HERO_BAR_H - 8
	local sp_list = ddb.BY_HERO[ST.sel_hero] or {}
	local total_rh = #sp_list * (K.CARD_H + K.CARD_GAP) + 4
	ST.max_scroll_r = math.max(0, total_rh - list_h)
	if ST.scroll_r > ST.max_scroll_r then ST.scroll_r = ST.max_scroll_r end
	if ST.scroll_r < 0 then ST.scroll_r = 0 end
	local cw = rw - (ST.max_scroll_r > 0 and 22 or 16)

	local srects = ST.rects.spells
	local crects = ST.rects.chips
	local sn, cn = 0, 0
	local sy = list_y + 2 - ST.scroll_r
	local react_lbl = loc.t("x6_dg_react_lbl")
	local react_w = Render.TextSize(ST.f_reg, 10, react_lbl).x
	local leg_lbl = loc.t("x6_dg_badge_leg")
	local pierce_lbl = loc.t("x6_dg_badge_pierce")
	local global_off_lbl = loc.t("x6_dg_global_off")
	local cspecs = K.CHIP_SPECS

	Render.PushClip(Vec2(rx + 2, list_y), Vec2(rx + rw - 2, list_y + list_h), false)
	for i = 1, #sp_list do
		local sp = sp_list[i]
		if (sy + K.CARD_H) >= list_y and sy <= (list_y + list_h) then
			local scfg = ddb.get_cfg(sp.id)
			local en = scfg and scfg.en
			local cx0 = rx + 8
			Render.FilledRect(Vec2(cx0, sy), Vec2(cx0 + cw, sy + K.CARD_H), en and tc.card or tc.row_b, 5, ROUND_ALL)
			Render.Rect(Vec2(cx0, sy), Vec2(cx0 + cw, sy + K.CARD_H), tc.bd, 5, ROUND_ALL, 1)
			if en then
				Render.FilledRect(Vec2(cx0 + 1, sy + 6), Vec2(cx0 + 3, sy + K.CARD_H - 6), tc.accent, 1, ROUND_ALL)
			end

			local sicon = F.spell_icon(sp)
			if sicon > 0 then
				Render.Image(sicon, Vec2(cx0 + 10, sy + 8), Vec2(30, 30), C.WHITE, 4, ROUND_ALL, UV0, UV1, en and 0.0 or 0.78)
			else
				Render.FilledRect(Vec2(cx0 + 10, sy + 8), Vec2(cx0 + 40, sy + 38), tc.btn, 4, ROUND_ALL)
				Render.Text(ST.f_fa, 12, "\u{f0e7}", Vec2(cx0 + 19, sy + 16), tc.t3)
			end

			local nx = cx0 + 48
			Render.Text(ST.f_bold, 12, sp.name, Vec2(nx, sy + 10), en and tc.t1 or tc.t3)
			local bx_tag = nx + Render.TextSize(ST.f_bold, 12, sp.name).x + 8

			local kkey = K.KIND_KEYS[sp.kind]
			local ktxt = kkey and loc.t(kkey) or "Spell"
			local ksz = Render.TextSize(ST.f_bold, 10, ktxt)
			local kw = ksz.x + 10
			Render.FilledRect(Vec2(bx_tag, sy + 10), Vec2(bx_tag + kw, sy + 26), C.BADGE_BG, 4, ROUND_ALL)
			Render.Text(ST.f_bold, 10, ktxt, Vec2(bx_tag + 5, sy + 11), tc.t2)
			bx_tag = bx_tag + kw + 5

			if sp.is_leg then
				local lsz = Render.TextSize(ST.f_bold, 10, leg_lbl)
				local lw_b = lsz.x + 10
				Render.FilledRect(Vec2(bx_tag, sy + 10), Vec2(bx_tag + lw_b, sy + 26), C.LEG_BG, 4, ROUND_ALL)
				Render.Rect(Vec2(bx_tag, sy + 10), Vec2(bx_tag + lw_b, sy + 26), C.LEG_BD, 4, ROUND_ALL, 1)
				Render.Text(ST.f_bold, 10, leg_lbl, Vec2(bx_tag + 5, sy + 11), tc.gold)
				if mx >= bx_tag and mx <= (bx_tag + lw_b) and my >= math.max(list_y, sy + 10) and my <= math.min(list_y + list_h, sy + 26) then
					F.set_tip(leg_lbl, loc.t("x6_dg_tip_leg"), nil)
				end
				bx_tag = bx_tag + lw_b + 5
			end

			if not sp.bkb then
				local psz = Render.TextSize(ST.f_bold, 10, pierce_lbl)
				local pw = psz.x + 10
				Render.FilledRect(Vec2(bx_tag, sy + 10), Vec2(bx_tag + pw, sy + 26), C.PIERCE_BG, 4, ROUND_ALL)
				Render.Rect(Vec2(bx_tag, sy + 10), Vec2(bx_tag + pw, sy + 26), C.PIERCE_BD, 4, ROUND_ALL, 1)
				Render.Text(ST.f_bold, 10, pierce_lbl, Vec2(bx_tag + 5, sy + 11), tc.danger)
				if mx >= bx_tag and mx <= (bx_tag + pw) and my >= math.max(list_y, sy + 10) and my <= math.min(list_y + list_h, sy + 26) then
					F.set_tip(pierce_lbl, loc.t("x6_dg_tip_pierce"), nil)
				end
			end

			local swx = cx0 + cw - K.SW_W - 10
			local swy = sy + 10
			local sw_vis = swy >= list_y and (swy + K.SW_H) <= (list_y + list_h)
			local sw_hov = sw_vis and mx >= swx and mx <= (swx + K.SW_W) and my >= swy and my <= (swy + K.SW_H)
			F.draw_toggle(swx, swy, en, sw_hov, tc)
			if sw_vis then
				sn = sn + 1
				local sr = srects[sn]
				if sr == nil then sr = {}; srects[sn] = sr end
				F.set_rect(sr, swx, swy, K.SW_W, K.SW_H)
				sr.id = sp.id
			end

			local row_y = sy + 44
			Render.Text(ST.f_reg, 10, react_lbl, Vec2(cx0 + 10, row_y + 5), tc.t3)
			local ch_x = cx0 + 16 + react_w
			local ch_h = 22
			local ch_vis = row_y >= list_y and (row_y + ch_h) <= (list_y + list_h)
			for j = 1, #cspecs do
				local cs = cspecs[j]
				if F.chip_visible(cs, sp) then
					local on = scfg and scfg[cs.opt]
					local clbl = loc.t(cs.lbl_key)
					local csz = Render.TextSize(ST.f_bold, 10, clbl)
					local cicon = F.cat_icon(cs.opt, cs.icon)
					local icon_pad = cicon > 0 and 20 or 0
					local g_off = F.chip_global_off(cs.opt, dg)
					local dot_pad = g_off and 9 or 0
					local chw = icon_pad + csz.x + 12 + dot_pad
					local ch_hov = ch_vis and mx >= ch_x and mx <= (ch_x + chw) and my >= row_y and my <= (row_y + ch_h)

					local bg = on and C.PILL_ON_BG or C.PILL_OFF_BG
					local bd = ch_hov and C.PILL_HOV_BD or (on and C.PILL_ON_BD or C.PILL_OFF_BD)
					Render.FilledRect(Vec2(ch_x, row_y), Vec2(ch_x + chw, row_y + ch_h), bg, 4, ROUND_ALL)
					Render.Rect(Vec2(ch_x, row_y), Vec2(ch_x + chw, row_y + ch_h), bd, 4, ROUND_ALL, 1)

					local tx_c = ch_x + 6
					if cicon > 0 then
						Render.Image(cicon, Vec2(tx_c, row_y + 3), Vec2(16, 16), C.WHITE, 3, ROUND_ALL, UV0, UV1, on and 0.0 or 0.72)
						tx_c = tx_c + 20
					end
					Render.Text(ST.f_bold, 10, clbl, Vec2(tx_c, row_y + 5), on and tc.t1 or tc.t3)
					if g_off then
						Render.FilledRect(Vec2(ch_x + chw - 9, row_y + 8), Vec2(ch_x + chw - 4, row_y + 13), tc.warn, 3, ROUND_ALL)
					end

					if ch_hov then
						F.set_tip(clbl, loc.t(cs.tip_key), g_off and global_off_lbl or nil)
					end
					if ch_vis then
						cn = cn + 1
						local cr = crects[cn]
						if cr == nil then cr = {}; crects[cn] = cr end
						F.set_rect(cr, ch_x, row_y, chw, ch_h)
						cr.id = sp.id
						cr.opt = cs.opt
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
	F.draw_scrollbar(rx + rw - 6, list_y, list_h, ST.scroll_r, ST.max_scroll_r)

	Render.FilledRect(Vec2(x + 1, footer_y), Vec2(x + w - 1, footer_y + 1), tc.sep, 0, ROUND_NONE)
	Render.Text(ST.f_reg, 10, loc.t("x6_dg_footer_hint"), Vec2(x + K.PAD + 2, footer_y + 6), tc.t3)
	local tot_on, tot_all = F.count_total_enabled()
	local tot_txt = string.format(loc.t("x6_dg_footer_total"), tot_on, tot_all)
	local tsz_f = Render.TextSize(ST.f_bold, 10, tot_txt)
	Render.Text(ST.f_bold, 10, tot_txt, Vec2(x + w - K.PAD - tsz_f.x - 2, footer_y + 6), tot_on > 0 and tc.ok or tc.t3)

	F.draw_tooltip(mx, my, screen, tc)
end

function M.on_key(data)
	if data == nil then return true end
	if Menu.Opened() then ST.drag = false; return true end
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
			ST.filter_picked = true
			ST.scroll_l = 0
			ST.next_list_t = 0
			return false
		end
	end

	local bspecs = ST.btn_specs
	if F.in_rect(mx, my, bspecs[3].rect) then
		ddb.set_hero_enabled(ST.sel_hero, true)
		return false
	elseif F.in_rect(mx, my, bspecs[2].rect) then
		ddb.set_hero_enabled(ST.sel_hero, false)
		return false
	elseif F.in_rect(mx, my, bspecs[1].rect) then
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
	ST.cat_icons = {}
	ST.filter_picked = false
end

return M
