local cfg = use("core.cfg")
local ctx = use("core.ctx")
local loc = use("core.loc")
local log = use("core.log")
local net = use("core.net")
local store = use("core.store")
local theme = use("ui.theme")
local DB = use("features.meta_db")

local M = {}

local ITEM_PFX = "it" .. "em_"
local CFG_FILE = "x6_next_meta"

local K = {
	PRIOR_PLACE = 3.50,
	K_BASE = 25,
	K_TAL = 15,
	K_VS_T = 10,
	K_VS_H = 12,
	PICK_W = 396,
	MATCH_W = 372,
	HDR_H = 30,
	PAD = 10,
	SKILL_TAG = { [0] = "H", [1] = "Q", [2] = "W", [3] = "E", [4] = "R" },
}

local C = {
	BG = Color(15, 17, 23, 240),
	HDR = Color(23, 26, 34, 248),
	PANE = Color(19, 22, 29, 230),
	ROW_A = Color(24, 27, 36, 220),
	ROW_B = Color(20, 23, 30, 220),
	ROW_SEL = Color(58, 66, 108, 220),
	CARD = Color(27, 31, 41, 235),
	CARD_SEL = Color(44, 52, 78, 245),
	CARD_ACT = Color(32, 68, 48, 235),
	CARD_OWN = Color(30, 62, 44, 235),
	BORDER = Color(255, 255, 255, 32),
	BORDER_SEL = Color(125, 165, 250, 220),
	BORDER_ACT = Color(98, 210, 120, 225),
	BORDER_GOLD = Color(240, 195, 75, 225),
	BTN = Color(48, 55, 72, 235),
	BTN_BUY = Color(48, 128, 78, 235),
	TEXT = Color(240, 242, 247, 255),
	MUTED = Color(152, 160, 174, 225),
	GOLD = Color(240, 195, 75, 255),
	GREEN = Color(108, 218, 118, 255),
	CYAN = Color(95, 205, 245, 255),
	RED = Color(235, 100, 100, 255),
	DMG_P = Color(225, 105, 95, 235),
	DMG_M = Color(90, 165, 245, 235),
	DMG_U = Color(235, 195, 85, 235),
	WHITE = Color(255, 255, 255, 255),
}

local UV0 = Vec2(0, 0)
local UV1 = Vec2(1, 1)

local ST = {
	mode = "hidden",
	visible = false,
	was_in_game = false,
	next_tick = 0,
	last_net_ver = -1,
	pid_team = {},
	pid_team_ver = -1,
	ts_cache = {},
	ts_count = 0,
	lp = -1,
	lt = -1,
	my_hid = nil,
	enemy_hids = {},
	counter_enemy = nil,
	unavail_hids = {},
	owned = {},
	detected_tal = nil,
	detected_tals = {},
	manual_tal = nil,
	pick_preview_hid = nil,
	last_sig = "",
	last_log_sig = "",
	last_log_t = 0,
	pick_rows = {},
	pick_preview_items = {},
	scout_rows = {},
	scout_queried = {},
	next_scout_req = 0,
	last_scout_ver = -1,
	match_view = nil,
	pos_loaded = false,
	collapsed = false,
	x = -1,
	y = -1,
	win_w = K.PICK_W,
	win_h = 200,
	drag = false,
	dx = 0,
	dy = 0,
	fonts_ok = false,
	f_bold = 0,
	f_reg = 0,
	f_fa = 0,
	hero_icons = {},
	item_icons = {},
	rects = {
		win = { 0, 0, 0, 0 },
		hdr = { 0, 0, 0, 0 },
		collapse = { 0, 0, 0, 0 },
		buy_all = { 0, 0, 0, 0 },
		pick_rows = {},
		tals = {},
		items = {},
		counter_enemies = {},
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
	if cached ~= nil then return cached end
	local h = F.load_valid_image("panorama/images/heroes/icons/" .. unit .. "_png.vtex_c")
	ST.hero_icons[unit] = h
	return h
end

local item_icons = use("core.item_icons")

function F.item_icon(it)
	if it == nil or type(it.k) ~= "string" then return 0 end
	return item_icons.get(it.k, it.tex)
end

function F.set_rect(r, x, y, w, h)
	r[1], r[2], r[3], r[4] = x, y, w, h
end

function F.in_rect(mx, my, r)
	return mx >= r[1] and mx <= (r[1] + r[3]) and my >= r[2] and my <= (r[2] + r[4])
end

function F.clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

function F.text_size(font, fsize, txt)
	local c = ST.ts_cache
	local t1 = c[font]
	if t1 == nil then
		t1 = {}
		c[font] = t1
	end
	local t2 = t1[fsize]
	if t2 == nil then
		t2 = {}
		t1[fsize] = t2
	end
	local v = t2[txt]
	if v ~= nil then return v end
	if ST.ts_count > 512 then
		ST.ts_cache = {}
		ST.ts_count = 0
		t1 = {}
		ST.ts_cache[font] = t1
		t2 = {}
		t1[fsize] = t2
	end
	v = Render.TextSize(font, fsize, txt)
	t2[txt] = v
	ST.ts_count = ST.ts_count + 1
	return v
end

function F.short_text(txt, max_len)
	if type(txt) ~= "string" then return "" end
	if #txt <= max_len then return txt end
	return txt:sub(1, max_len - 2) .. ".."
end

function F.load_pos(screen)
	if not ST.pos_loaded then
		ST.pos_loaded = true
		local sx = store.read_int(CFG_FILE, "win_x", -1)
		local sy = store.read_int(CFG_FILE, "win_y", -1)
		ST.collapsed = store.read_int(CFG_FILE, "collapsed", 0) == 1
		ST.x = sx >= 0 and sx or math.floor(screen.x - ST.win_w - 24)
		ST.y = sy >= 0 and sy or 140
	end
	if ST.drag and Menu.Opened() then ST.drag = false end
	if ST.drag then
		local mx, my = Input.GetCursorPos()
		ST.x = math.floor(mx - ST.dx + 0.5)
		ST.y = math.floor(my - ST.dy + 0.5)
	end
	local max_x = math.max(6, math.floor(screen.x - ST.win_w - 6))
	local max_y = math.max(6, math.floor(screen.y - ST.win_h - 6))
	ST.x = F.clamp(ST.x, 6, max_x)
	ST.y = F.clamp(ST.y, 6, max_y)
end

function M.reset_pos()
	local screen = Render.ScreenSize()
	ST.pos_loaded = true
	ST.collapsed = false
	ST.x = math.max(6, math.floor(screen.x - ST.win_w - 24))
	ST.y = 140
	store.write_int(CFG_FILE, "win_x", ST.x)
	store.write_int(CFG_FILE, "win_y", ST.y)
	store.write_int(CFG_FILE, "collapsed", 0)
end

function F.reset_match_state()
	ST.visible = false
	ST.drag = false
	ST.shop_paused = false
	ST.pid_team = {}
	ST.pid_team_ver = -1
	ST.last_net_ver = -1
	ST.next_tick = 0
	ST.collect_after = 0
	ST.last_log_sig = ""
	ST.last_log_t = 0
	ST.lp = -1
	ST.lt = -1
	ST.my_hid = nil
	ST.plus_slot, ST.plus_page = nil, 1
	ST.enemy_hids = {}
	ST.counter_enemy = nil
	ST.unavail_hids = {}
	ST.owned = {}
	ST.detected_tal = nil
	ST.detected_tals = {}
	ST.manual_tal = nil
	ST.pick_preview_hid = nil
	ST.last_sig = ""
	ST.pick_rows = {}
	ST.pick_preview_items = {}
	ST.scout_rows = {}
	ST.scout_queried = {}
	ST.next_scout_req = 0
	ST.last_scout_ver = -1
	ST.match_view = nil
end

function F.score_talent_vs(h, t, enemies)
	local base_pl = (h.g * h.pl + K.K_BASE * K.PRIOR_PLACE) / (h.g + K.K_BASE)
	local tal_pl = (t.g * t.pl + K.K_TAL * base_pl) / (t.g + K.K_TAL)
	local tal_t2 = (t.g * t.t2 + K.K_TAL * h.t2) / (t.g + K.K_TAL)
	local n = #enemies
	if n == 0 then
		return tal_pl, tal_t2
	end
	local sum_pl, sum_t2 = 0, 0
	for i = 1, n do
		local eid = enemies[i]
		local tv = t.vs and t.vs[eid] or nil
		local hv = h.vs and h.vs[eid] or nil
		local vs_pl = tal_pl
		local vs_t2 = tal_t2
		if tv ~= nil and tv[1] > 0 then
			vs_pl = (tv[1] * tv[2] + K.K_VS_T * tal_pl) / (tv[1] + K.K_VS_T)
			vs_t2 = (tv[1] * tv[3] + K.K_VS_T * tal_t2) / (tv[1] + K.K_VS_T)
			if hv ~= nil and hv[1] > tv[1] then
				local h_pl = (hv[1] * hv[2] + K.K_VS_H * base_pl) / (hv[1] + K.K_VS_H)
				vs_pl = 0.70 * vs_pl + 0.30 * h_pl
			end
		elseif hv ~= nil and hv[1] > 0 then
			vs_pl = (hv[1] * hv[2] + K.K_VS_H * tal_pl) / (hv[1] + K.K_VS_H)
		end
		sum_pl = sum_pl + vs_pl
		sum_t2 = sum_t2 + vs_t2
	end
	return sum_pl / n, sum_t2 / n
end

function F.eval_hero_talents(h, enemies)
	local tals = h.tal or {}
	if #tals == 0 then return nil end
	local base_pl = (h.g * h.pl + K.K_BASE * K.PRIOR_PLACE) / (h.g + K.K_BASE)
	local def_idx, def_base_pl = 1, 99
	local best_idx, best_pl, best_win = 1, 99, 0
	local scored = {}
	for i = 1, #tals do
		local t = tals[i]
		local uncond_pl = (t.g * t.pl + K.K_TAL * base_pl) / (t.g + K.K_TAL)
		if uncond_pl < def_base_pl then
			def_base_pl = uncond_pl
			def_idx = i
		end
		local pl, win = F.score_talent_vs(h, t, enemies)
		scored[i] = { idx = i, t = t, pl = pl, win = win }
		if pl < best_pl then
			best_pl = pl
			best_win = win
			best_idx = i
		end
	end
	local def_pl = scored[def_idx].pl
	local is_shift = (#enemies > 0) and (best_idx ~= def_idx) and ((def_pl - best_pl) >= 0.08)
	return {
		best_idx = best_idx,
		def_idx = def_idx,
		best_pl = best_pl,
		best_win = best_win,
		is_shift = is_shift,
		scored = scored,
	}
end

function F.build_items_and_counters(t, enemies, owned_map, counter_enemy)
	local cand_by_id = {}
	local cands = {}
	local base_arr = t.it or {}
	local tg = math.max(t.g, 1)
	for i = 1, #base_arr, 4 do
		local iid = base_arr[i]
		local ig = base_arr[i + 1]
		local ipl = base_arr[i + 2]
		local it2 = base_arr[i + 3]
		local item_info = DB.items[iid]
		if item_info ~= nil and item_info.k ~= "soulguard_custom" then
			local sh_t2 = (ig * it2 + 8 * t.t2) / (ig + 8)
			local sh_pl = (ig * ipl + 8 * t.pl) / (ig + 8)
			local pick_bonus = math.min(0.25, (ig / tg) * 0.40)
			local sc = sh_t2 * 1.20 + pick_bonus - (sh_pl - 3.50) * 0.08
			local entry = {
				iid = iid,
				item = item_info,
				score = sc,
				games = ig,
				avg_pl = ipl,
				t2 = it2,
				owned = owned_map ~= nil and owned_map[item_info.k] == true or false,
			}
			cand_by_id[iid] = entry
			cands[#cands + 1] = entry
		end
	end

	local counters = {}
	local n_en = #enemies
	if n_en > 0 and t.vit ~= nil then
		for i = 1, n_en do
			local eid = enemies[i]
			local varr = t.vit[eid]
			local matchup = t.vs and t.vs[eid]
			if varr ~= nil then
				for j = 1, #varr, 4 do
					local iid = varr[j]
					local ig = varr[j + 1]
					local ipl = varr[j + 2]
					local it2 = varr[j + 3]
					local item_info = DB.items[iid]
					if item_info ~= nil and item_info.k ~= "soulguard_custom" then
						local conf = ig / (ig + 6)
						local lift = (it2 - t.t2) * conf
						local pl_gain = (t.pl - ipl) * conf
						local entry = cand_by_id[iid]
						if entry == nil then
							entry = {
								iid = iid,
								item = item_info,
								score = it2 * 0.90 - (ipl - 3.50) * 0.06,
								games = ig,
								avg_pl = ipl,
								t2 = it2,
								owned = owned_map ~= nil and owned_map[item_info.k] == true or false,
							}
							cand_by_id[iid] = entry
							cands[#cands + 1] = entry
						end
						entry.score = entry.score + lift * 0.65 / n_en + pl_gain * 0.05 / n_en
						if matchup ~= nil and (counter_enemy == nil or counter_enemy == eid) then
							local vs_lift = (it2 - matchup[3]) * conf
							local vs_gain = (matchup[2] - ipl) * conf
							if vs_lift >= 0.03 or vs_gain >= 0.12 then
								counters[#counters + 1] = {
									iid = iid, item = item_info, eid = eid, enemy = DB.heroes[eid],
									lift = vs_lift, score_c = vs_lift + vs_gain * 0.15, owned = entry.owned,
								}
							end
						end
					end
				end
			end
		end
	end

	table.sort(cands, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.games > b.games
	end)
	local top6 = {}
	for i = 1, math.min(6, #cands) do
		top6[i] = cands[i]
	end

	table.sort(counters, function(a, b)
		if a.score_c ~= b.score_c then return a.score_c > b.score_c end
		if a.iid ~= b.iid then return a.iid < b.iid end
		return a.eid < b.eid
	end)
	local result, covered, shown = {}, {}, {}
	if counter_enemy == nil then
		for i = 1, #counters do
			local c = counters[i]
			if not covered[c.eid] then
				result[#result + 1] = c
				covered[c.eid], shown[c.iid] = true, true
			end
		end
	end
	for i = 1, #counters do
		if #result >= 4 then break end
		local c = counters[i]
		if not shown[c.iid] then
			result[#result + 1] = c
			shown[c.iid] = true
		end
	end
	return top6, result
end

function F.best_scout_legendary(steamid, target_hero)
	if steamid == nil or steamid == "" then return nil end
	local ph = net.data.player_heroes
	local rec = type(ph) == "table" and ph[steamid] or nil
	if type(rec) ~= "table" or type(rec.rows) ~= "table" then return nil end
	local best_tal = nil
	local best_games = 0
	for i = 1, #rec.rows do
		local r = rec.rows[i]
		if type(r) == "table" and (target_hero == nil or r.hero == target_hero) and type(r.talents) == "table" then
			for j = 1, #r.talents do
				local t = r.talents[j]
				local tg = tonumber(t.games) or 0
				if tg > best_games then
					best_games = tg
					local sk = tonumber(t.skill)
					local tag = sk and K.SKILL_TAG[sk] or tostring(t.skill or "?")
					best_tal = string.format("[%s] %.1f", tag, tonumber(t.place) or 0)
				end
			end
		end
	end
	return best_tal
end

function F.build_scout_row(pid, v, sdata, sub, lpo, now)
	local pkey = tostring(pid)
	local sd = type(sdata[pkey]) == "table" and sdata[pkey] or {}
	local sb = type(sub[pkey]) == "table" and sub[pkey] or {}
	local rating = tonumber(sd.rating) or 0
	local calib = (tonumber(sd.calibration) or 0) == 1
	local games = tonumber(sd.total_games) or 0
	local is_lp = (tonumber(sd.lp_games_remaining) or 0) > 0 or type(lpo[pkey]) == "table"

	local heroes = {}
	if type(sb.heroes_data) == "table" then
		for hname, hd in pairs(sb.heroes_data) do
			if type(hd) == "table" then
				local lv = tonumber(hd.l) or 0
				local ex = tonumber(hd.e) or 0
				if lv > 1 or ex > 0 then
					heroes[#heroes + 1] = { unit = hname, lvl = lv, exp = ex }
				end
			end
		end
		table.sort(heroes, function(a, b)
			if a.lvl ~= b.lvl then return a.lvl > b.lvl end
			return a.exp > b.exp
		end)
	end

	local top3 = {}
	for i = 1, math.min(3, #heroes) do
		top3[i] = heroes[i]
	end

	local steamid = v.steamid ~= nil and string.format("%.0f", tonumber(v.steamid) or 0) or ""
	if steamid == "0" then steamid = "" end
	local picked = type(v.picked_hero) == "string" and v.picked_hero or nil

	if cfg.v.meta.lobby_scout_builds and steamid ~= "" and not ST.scout_queried[steamid] and now >= ST.next_scout_req then
		ST.next_scout_req = now + 1.5
		ST.scout_queried[steamid] = net.send_custom("mm_1x6_player_heroes", { account = steamid })
	end

	local target_hero = picked or (top3[1] and top3[1].unit or nil)
	local leg_tag = cfg.v.meta.lobby_scout_builds and F.best_scout_legendary(steamid, target_hero) or nil

	return {
		pid = pid,
		rating = rating,
		calib = calib,
		games = games,
		is_lp = is_lp,
		picked = picked,
		top3 = top3,
		leg_tag = leg_tag,
	}
end

function F.update_lobby_scout(now)
	local builds = cfg.v.meta.lobby_scout_builds
	if not cfg.v.meta.lobby_scout then
		if #ST.scout_rows > 0 then ST.scout_rows = {} end
		ST.last_scout_ver = -1
		return
	end
	if ST.last_scout_ver == net.version and ST.scout_builds == builds and ST.scout_lp == ST.lp and ST.scout_lt == ST.lt
		and (not builds or now < ST.next_scout_req) then
		return
	end
	ST.last_scout_ver = net.version
	ST.scout_builds = builds
	ST.scout_lp = ST.lp
	ST.scout_lt = ST.lt

	local cp = type(net.data.custom_pick) == "table" and net.data.custom_pick or {}
	local lobby = type(cp.player_lobby) == "table" and cp.player_lobby.lobby_players or nil
	if type(lobby) ~= "table" then
		ST.scout_rows = {}
		return
	end

	local lp = ST.lp
	local lt = ST.lt
	local sdata = type(net.data.server_data) == "table" and net.data.server_data or {}
	local sub = type(net.data.sub_data) == "table" and net.data.sub_data or {}
	local lpo = type(cp.lp_offers) == "table" and cp.lp_offers or {}
	local rows = {}

	for k, v in pairs(lobby) do
		local pid = tonumber(k)
		if pid ~= nil and type(v) == "table" and (lp < 0 or pid ~= lp) then
			local pt = tonumber(v.player_team)
			if lt < 0 or pt == nil or pt < 0 or pt ~= lt then
				rows[#rows + 1] = F.build_scout_row(pid, v, sdata, sub, lpo, now)
			end
		end
	end

	if #rows == 0 and cfg.v.core.debug and lp >= 0 then
		local me_v = lobby[tostring(lp)]
		if type(me_v) == "table" then
			rows[1] = F.build_scout_row(lp, me_v, sdata, sub, lpo, now)
		end
	end

	table.sort(rows, function(a, b)
		if a.rating ~= b.rating then return a.rating > b.rating end
		return a.pid < b.pid
	end)
	ST.scout_rows = rows
	if builds and ST.next_scout_req <= now then
		ST.next_scout_req = now + 1.5
	end
end

function F.recompute_pick()
	local list = {}
	for hid, h in pairs(DB.heroes) do
		if not ST.unavail_hids[hid] then
			local ev = F.eval_hero_talents(h, ST.enemy_hids)
			if ev ~= nil then
				local best_t = ev.scored[ev.best_idx]
				list[#list + 1] = {
					hid = hid,
					h = h,
					ev = ev,
					best_t = best_t.t,
					pl = best_t.pl,
					win = best_t.win,
					is_shift = ev.is_shift,
				}
			end
		end
	end
	table.sort(list, function(a, b)
		if math.abs(a.pl - b.pl) > 0.001 then return a.pl < b.pl end
		return a.h.g > b.h.g
	end)
	local top = {}
	for i = 1, math.min(10, #list) do
		top[i] = list[i]
	end
	ST.pick_rows = top

	local p_items = {}
	if ST.pick_preview_hid ~= nil then
		for i = 1, #top do
			if top[i].hid == ST.pick_preview_hid then
				p_items = F.build_items_and_counters(top[i].best_t, ST.enemy_hids, nil)
				break
			end
		end
		if #p_items == 0 then
			ST.pick_preview_hid = nil
		end
	end
	ST.pick_preview_items = p_items
end

local PLUS = use("features.plus_db")
local PAGE_KEYS = { "x6_ma_plus_items", "x6_ma_plus_alt", "x6_ma_plus_rates" }
local STAGE_KEYS = { "x6_ma_plus_start", "x6_ma_plus_early", "x6_ma_plus_mid", "x6_ma_plus_late", "x6_ma_plus_sit", "x6_ma_plus_shard" }

function F.prepare_plus(h, tag)
	local all = PLUS[h.k]
	if not all then return nil end
	local slot = ST.plus_slot or tag
	if not slot or slot < 1 or slot > 4 then
		for i = 1, 4 do
			if all[i] then slot = i; break end
		end
	end
	if not slot then return nil end
	local branch = all[slot]
	local pages = branch and branch.pages or {}
	local idx = F.clamp(ST.plus_page or 1, 1, math.max(1, #pages))
	local page = pages[idx]
	local view = { slot = slot, all = all, idx = idx, n = #pages, rows = {}, buttons = {}, cells = {} }
	if not page then return view end
	view.index = tostring(idx) .. "/" .. tostring(#pages)
	view.kind = page[1]
	local rows = page[2]
	for i = 1, #rows do
		local row = rows[i]
		if view.kind == 3 then
			local key = row[1]:gsub("^modifier_", ""):gsub("^" .. h.k:gsub("^npc_dota_hero_", "") .. "_", ""):gsub("^up_", "")
			local title = key:gsub("_", " "):gsub("^%l", string.upper)
			local num = string.format("%.1f", row[2]):gsub("%.0$", "")
			view.rows[i] = { name = F.short_text(title, 18), full = row[1], value = num .. "%" }
		else
			local icons = {}
			for j, key in ipairs(row[2]) do
				local title = key:gsub("_custom$", ""):gsub("_", " "):gsub("%f[%a]%l", string.upper)
				icons[j] = { k = key, name = title, short = title:sub(1, 3), owned = ST.owned[key] }
			end
			view.rows[i] = { title = STAGE_KEYS[row[1]], icons = icons }
		end
	end
	return view
end

function F.plus_btn(view, id, label, active, selected, x, y, w, h, fs)
	local r = view.buttons[id]
	if not r then r = {}; view.buttons[id] = r end
	F.set_rect(r, x, y, w, h)
	r.enabled = active
	F.draw_btn(x, y, w, h, selected and C.CARD_SEL or C.CARD, selected and C.BORDER_SEL or C.BORDER,
		label, active and C.TEXT or C.MUTED, ST.f_bold, fs, 3)
end

function F.draw_plus(view, x, y, w, s)
	if not view then return y end
	local fs, bh = math.floor(10 * s), math.floor(19 * s)
	local mx, my = Input.GetCursorPos()
	local hover = nil
	Render.Text(ST.f_bold, math.floor(11 * s), "1x6 Plus", Vec2(x, y + math.floor(3*s)), C.CYAN)
	for slot = 1, 4 do
		F.plus_btn(view, slot, K.SKILL_TAG[slot], view.all[slot] ~= nil, view.slot == slot,
			x + math.floor((65 + (slot-1)*32)*s), y, math.floor(28*s), bh, fs)
	end
	if view.index then
		F.plus_btn(view, 5, "<", view.n > 1, false, x+w-math.floor(96*s), y, bh, bh, fs)
		F.plus_btn(view, 6, ">", view.n > 1, false, x+w-bh, y, bh, bh, fs)
		local size = F.text_size(ST.f_bold, fs, view.index)
		Render.Text(ST.f_bold, fs, view.index, Vec2(x+w-math.floor(48*s + size.x/2), y+math.floor(3*s)), C.TEXT)
	end
	local ty = y + bh + math.floor(3*s)
	y = ty + math.floor(16*s)
	local count = 0
	if view.kind == 3 then
		local cw, rh = math.floor(w/2), math.floor(18*s)
		for i, row in ipairs(view.rows) do
			local px, py = x+((i-1)%2)*cw, y+math.floor((i-1)/2)*rh
			local size = F.text_size(ST.f_bold, fs, row.value)
			Render.Text(ST.f_reg, fs, row.name, Vec2(px, py), C.TEXT)
			Render.Text(ST.f_bold, fs, row.value, Vec2(px+cw-size.x-6, py), C.GREEN)
			if mx >= px and mx < px+cw and my >= py and my < py+rh then hover = row.full end
		end
		y = y + math.ceil(#view.rows/2)*rh
	elseif view.kind then
		local iw, ih, step = math.floor(29*s), math.floor(21*s), math.floor(33*s)
		for _, row in ipairs(view.rows) do
			Render.Text(ST.f_reg, fs, loc.t(row.title), Vec2(x, y+math.floor(4*s)), C.TEXT)
			for j, it in ipairs(row.icons) do
				local ix = x + math.floor(80*s) + (j-1)*step
				local ic = F.item_icon(it)
				if ic > 0 then
					Render.Image(ic, Vec2(ix,y), Vec2(iw,ih), C.WHITE, 2, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
				else
					Render.Text(ST.f_reg, fs, it.short, Vec2(ix,y+3), C.MUTED)
				end
				count = count + 1
				local r = view.cells[count]
				if not r then r = {}; view.cells[count] = r end
				F.set_rect(r, ix, y, iw, ih)
				r.key = it.k
				local over = F.in_rect(mx, my, r)
				if over then hover = it.name end
				if over or it.owned then Render.Rect(Vec2(ix,y), Vec2(ix+iw,y+ih), over and C.GOLD or C.GREEN, 2, Enum.DrawFlags.RoundCornersAll, 1) end
			end
			y = y + ih + math.floor(3*s)
		end
	end
	local caption = hover and F.short_text(hover, 49) or loc.t(PAGE_KEYS[view.kind] or "x6_ma_plus_missing")
	Render.Text(ST.f_reg, fs, caption, Vec2(x,ty), hover and C.GOLD or C.MUTED)
	return y + math.floor(5*s)
end

function F.click_plus(mv, mx, my)
	local view = mv and mv.plus
	if not view then return false end
	for id, r in pairs(view.buttons) do
		if r.enabled and F.in_rect(mx, my, r) then
			if id <= 4 then
				ST.plus_slot, ST.plus_page = id, 1
				for i, sc in ipairs(mv.ev.scored) do
					if sc.t.s == id then
						ST.manual_tal = i
						ST.plus_slot = nil
						break
					end
				end
			else
				ST.plus_page = ((view.idx - 1 + (id == 5 and -1 or 1)) % view.n) + 1
			end
			ST.last_sig, ST.next_tick = "", 0
			return true
		end
	end
	for _, r in ipairs(view.cells) do
		if F.in_rect(mx, my, r) then
			local shift = Input.IsKeyDown(Enum.ButtonCode.KEY_LSHIFT, true) or Input.IsKeyDown(Enum.ButtonCode.KEY_RSHIFT, true)
			F.queue_item(r.key, not shift)
			return true
		end
	end
	return false
end

function F.recompute_match()
	local h = ST.my_hid and DB.heroes[ST.my_hid] or nil
	if h == nil then
		ST.match_view = nil
		return
	end
	local ev = F.eval_hero_talents(h, ST.enemy_hids)
	if ev == nil then
		local plus = F.prepare_plus(h, nil)
		ST.match_view = plus and {
			hero = h, plus = plus, ev = { scored = {} }, items = {}, counters = {}, dmg = { 0, 0, 0, 0 },
		} or nil
		return
	end

	local sel_idx = ST.manual_tal or ST.detected_tal or ev.best_idx
	if ev.scored[sel_idx] == nil then
		sel_idx = ev.best_idx
	end

	local phys_s, mag_s, pure_s, dmg_n = 0, 0, 0, 0
	for i = 1, #ST.enemy_hids do
		local eh = DB.heroes[ST.enemy_hids[i]]
		if eh ~= nil and eh.dmg ~= nil then
			phys_s = phys_s + eh.dmg[1]
			mag_s = mag_s + eh.dmg[2]
			pure_s = pure_s + eh.dmg[3]
			dmg_n = dmg_n + 1
		end
	end
	local dmg_p, dmg_m, dmg_u = 34, 33, 33
	if dmg_n > 0 then
		dmg_p = math.floor(phys_s / dmg_n + 0.5)
		dmg_m = math.floor(mag_s / dmg_n + 0.5)
		dmg_u = math.max(0, 100 - dmg_p - dmg_m)
	end

	local top6, counters = F.build_items_and_counters(ev.scored[sel_idx].t, ST.enemy_hids, ST.owned, ST.counter_enemy)
	for i = 1, #ev.scored do
		local sc = ev.scored[i]
		sc.title_txt = "[" .. (K.SKILL_TAG[sc.t.s] or "?") .. "] " .. F.short_text(sc.t.n, 16)
		sc.pl_txt = string.format("%.2f", sc.pl)
	end
	for i = 1, #top6 do
		local entry = top6[i]
		entry.short_n = F.short_text(entry.item.n, 11)
	end
	for i = 1, #counters do
		local ct = counters[i]
		ct.label_txt = string.format("%s %+d%%", F.short_text(ct.item.n, 10), math.floor(ct.lift * 100 + 0.5))
	end
	ST.match_view = {
		hero = h,
		ev = ev,
		sel_idx = sel_idx,
		dmg = { dmg_p, dmg_m, dmg_u, dmg_n },
		dmg_txt_lang = nil,
		dmg_txt = "",
		items = top6,
		plus = F.prepare_plus(h, ev.scored[sel_idx].t.s),
		counters = counters,
	}
end

function F.add_pid_hero(enemy_by_pid, pid_team, lp, lt, pid, hname)
	if pid == nil or (lp >= 0 and pid == lp) then return end
	local pt = pid_team[pid]
	if lt >= 0 and pt ~= nil and pt >= 0 and pt == lt then return end
	if type(hname) == "string" then
		local hid = DB.hero_idx[hname]
		if hid ~= nil and enemy_by_pid[pid] == nil then
			enemy_by_pid[pid] = hid
		end
	end
end

function F.has_pick_panel()
	return net.find_panel("hero_pick") ~= nil
end

function F.collect_state()
	local in_game = Engine.IsInGame()
	local ui_ingame = Engine.GetUIState() == Enum.UIState.DOTA_GAME_UI_DOTA_INGAME
	if not in_game and ST.was_in_game then
		ST.was_in_game = false
		ST.mode = "hidden"
		F.reset_match_state()
	end
	if not ui_ingame then
		if not in_game and ST.mode ~= "hidden" then
			ST.mode = "hidden"
			F.reset_match_state()
		end
		return "hidden", nil, {}, {}, {}, nil, {}, "", ""
	end
	local cp = type(net.data.custom_pick) == "table" and net.data.custom_pick or {}
	local lobby = type(cp.player_lobby) == "table" and cp.player_lobby.lobby_players or nil
	local in_session = in_game or F.has_pick_panel() or cp.pick_state ~= nil or lobby ~= nil or next(net.data.players_heroes) ~= nil

	if not in_session then
		if ST.mode ~= "hidden" then
			ST.mode = "hidden"
			F.reset_match_state()
		end
		return "hidden", nil, {}, {}, {}, nil, {}, "", ""
	end
	ST.was_in_game = in_game

	local me = in_game and ctx.me or nil
	if me ~= nil and not Entity.IsEntity(me) then me = nil end

	local lp = net.data.local_player_id
	if (lp == nil or lp < 0) and in_game then
		local p = Players.GetLocal()
		if p ~= nil then
			lp = Player.GetPlayerID(p)
		else
			lp = -1
		end
	end
	if lp == nil then lp = -1 end

	local lt = net.data.local_team
	if (lt == nil or lt < 0) and me ~= nil then
		lt = Entity.GetTeamNum(me)
	end
	if (lt == nil or lt < 0) and lp >= 0 and type(lobby) == "table" then
		local me_lob = lobby[tostring(lp)]
		if type(me_lob) == "table" and me_lob.player_team ~= nil then
			lt = tonumber(me_lob.player_team) or -1
		end
	end
	if lt == nil then lt = -1 end
	ST.lp = lp
	ST.lt = lt

	local pid_team = ST.pid_team
	if type(lobby) == "table" and (not in_game or ST.pid_team_ver ~= net.version) then
		for k, v in pairs(lobby) do
			local pid = tonumber(k)
			if pid ~= nil and type(v) == "table" and v.player_team ~= nil then
				pid_team[pid] = tonumber(v.player_team)
			end
		end
	end
	if in_game and (net.version ~= ST.pid_team_ver or next(pid_team) == nil) then
		ST.pid_team_ver = net.version
		local all_pl = Players.GetAll()
		for i = 1, #all_pl do
			local p = all_pl[i]
			if p ~= nil then
				local pid = Player.GetPlayerID(p)
				if pid ~= nil and pid >= 0 then
					local team = Entity.GetTeamNum(p)
					if team ~= nil and team >= 2 then
						pid_team[pid] = team
					end
				end
			end
		end
	end

	local lp_str = lp >= 0 and tostring(lp) or nil
	local my_hero = nil
	if me ~= nil then
		local un = NPC.GetUnitName(me)
		if DB.hero_idx[un] ~= nil then
			my_hero = un
		end
	end
	if my_hero == nil and lp_str ~= nil then
		local nw_me = net.data.networth[lp_str]
		if type(nw_me) == "table" and type(nw_me.hero_name) == "string" and DB.hero_idx[nw_me.hero_name] ~= nil then
			my_hero = nw_me.hero_name
		end
	end
	if my_hero == nil and lp_str ~= nil then
		local ph_me = net.data.players_heroes[lp_str]
		if type(ph_me) == "table" and type(ph_me.hero) == "string" and DB.hero_idx[ph_me.hero] ~= nil then
			my_hero = ph_me.hero
		end
	end
	if my_hero == nil and lp_str ~= nil and type(lobby) == "table" then
		local lb_me = lobby[lp_str]
		if type(lb_me) == "table" and type(lb_me.picked_hero) == "string" and DB.hero_idx[lb_me.picked_hero] ~= nil then
			my_hero = lb_me.picked_hero
		end
	end
	local my_hid = my_hero and DB.hero_idx[my_hero] or nil

	local same_heroes = type(cp.game_mode) == "table" and (cp.game_mode.same_heroes == 1 or cp.game_mode.same_heroes == true)

	local enemy_by_pid = {}
	for k, v in pairs(net.data.networth) do
		if type(v) == "table" then F.add_pid_hero(enemy_by_pid, pid_team, lp, lt, tonumber(k), v.hero_name) end
	end
	if type(lobby) == "table" then
		for k, v in pairs(lobby) do
			if type(v) == "table" then F.add_pid_hero(enemy_by_pid, pid_team, lp, lt, tonumber(k), v.picked_hero) end
		end
	end
	for k, v in pairs(net.data.players_heroes) do
		if type(v) == "table" then F.add_pid_hero(enemy_by_pid, pid_team, lp, lt, tonumber(k), v.hero) end
	end

	local enemy_set = {}
	local enemies = {}
	for _, hid in pairs(enemy_by_pid) do
		if (same_heroes or hid ~= my_hid) and not enemy_set[hid] then
			enemy_set[hid] = true
			enemies[#enemies + 1] = hid
		end
	end

	if in_game then
		local all_heroes = ctx.all_heroes
		for i = 1, #all_heroes do
			local h = all_heroes[i]
			if h ~= nil and h ~= me and Entity.IsEntity(h) and not ctx.is_mk_soldier(h) then
				local ht = Entity.GetTeamNum(h)
				if lt < 0 or ht ~= lt then
					local hid = DB.hero_idx[NPC.GetUnitName(h)]
					if hid ~= nil and (same_heroes or hid ~= my_hid) and not enemy_set[hid] then
						enemy_set[hid] = true
						enemies[#enemies + 1] = hid
					end
				end
			end
		end
	end
	table.sort(enemies)

	local unavail = {}
	if type(cp.banned_heroes) == "table" then
		for _, hn in pairs(cp.banned_heroes) do
			local hid = DB.hero_idx[hn]
			if hid ~= nil then unavail[hid] = true end
		end
	end
	if not same_heroes then
		if type(cp.player_list) == "table" and type(cp.player_list.picked_heroes) == "table" then
			for _, hn in pairs(cp.player_list.picked_heroes) do
				local hid = DB.hero_idx[hn]
				if hid ~= nil then unavail[hid] = true end
			end
		end
		for i = 1, #enemies do unavail[enemies[i]] = true end
		if my_hid ~= nil then unavail[my_hid] = true end
	end

	local det_tal = nil
	local det_tals = {}
	local det_parts = {}
	local owned = {}
	local owned_parts = {}
	if my_hid ~= nil then
		local hdata = DB.heroes[my_hid]
		local tals = hdata and hdata.tal or {}
		local nw_me = lp_str and net.data.networth[lp_str] or nil
		local upg_entry = lp_str and net.data.upgrades[lp_str] or nil
		local upg_map = type(upg_entry) == "table" and type(upg_entry.upgrades) == "table" and upg_entry.upgrades or nil

		local leg_icon = type(nw_me) == "table" and type(nw_me.legendary) == "string" and nw_me.legendary:lower() or nil
		local leg_mod = type(nw_me) == "table" and type(nw_me.legendary_talent) == "string" and nw_me.legendary_talent or nil

		for i = 1, #tals do
			local t = tals[i]
			if (leg_icon ~= nil and t.k == leg_icon)
				or (leg_mod ~= nil and t.mod ~= "" and t.mod == leg_mod)
				or (upg_map ~= nil and t.mod ~= "" and upg_map[t.mod] ~= nil)
				or (me ~= nil and t.mod ~= "" and NPC.HasModifier(me, t.mod)) then
				if det_tal == nil then det_tal = i end
				det_tals[i] = true
				det_parts[#det_parts + 1] = tostring(i)
			end
		end

		if me ~= nil then
			for slot = 0, 8 do
				local it = NPC.GetItemByIndex(me, slot)
				if it ~= nil then
					local sk = Ability.GetName(it):gsub("^" .. ITEM_PFX, "")
					if sk ~= "" and not owned[sk] then
						owned[sk] = true
						owned_parts[#owned_parts + 1] = sk
					end
				end
			end
			for slot = 15, 16 do
				local it = NPC.GetItemByIndex(me, slot)
				if it ~= nil then
					local sk = Ability.GetName(it):gsub("^" .. ITEM_PFX, "")
					if sk ~= "" and not owned[sk] then
						owned[sk] = true
						owned_parts[#owned_parts + 1] = sk
					end
				end
			end
			table.sort(owned_parts)
		end
	end

	local mode = (my_hid ~= nil) and "match" or "pick"
	return mode, my_hid, enemies, unavail, owned, det_tal, det_tals, table.concat(det_parts, ","), table.concat(owned_parts, ",")
end

function F.build_sig(mode, my_hid, enemies, unavail, det_sig, owned_sig)
	local parts = { mode, tostring(my_hid or 0), det_sig or "", tostring(ST.manual_tal or 0), tostring(ST.pick_preview_hid or 0), tostring(ST.counter_enemy or 0), owned_sig }
	for i = 1, #enemies do parts[#parts + 1] = "e" .. tostring(enemies[i]) end
	local u_list = {}
	for hid in pairs(unavail) do u_list[#u_list + 1] = hid end
	table.sort(u_list)
	for i = 1, #u_list do parts[#parts + 1] = "u" .. tostring(u_list[i]) end
	return table.concat(parts, "|")
end

function F.draw_btn(x, y, w, h, bg, border, txt, tcol, fnt, fsize, round)
	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), bg, round or 4, Enum.DrawFlags.RoundCornersAll)
	if border ~= nil then
		Render.Rect(Vec2(x, y), Vec2(x + w, y + h), border, round or 4, Enum.DrawFlags.RoundCornersAll, 1)
	end
	local sz = F.text_size(fnt, fsize, txt)
	Render.Text(fnt, fsize, txt, Vec2(math.floor(x + (w - sz.x) * 0.5), math.floor(y + (h - sz.y) * 0.5)), tcol)
end

function F.draw_enemies_strip(x, y, s, enemies, selectable)
	local n = #enemies
	local rects = ST.rects.counter_enemies
	local nrect = 0
	if n == 0 then
		if selectable then for i = 1, #rects do rects[i] = nil end end
		Render.Text(ST.f_reg, math.floor(11 * s), loc.t("x6_ma_vs_none"), Vec2(x, y + math.floor(2 * s)), C.MUTED)
		return
	end
	local sz = math.floor(18 * s)
	local gap = math.floor(4 * s)
	Render.Text(ST.f_bold, math.floor(10 * s), "VS:", Vec2(x, y + math.floor(3 * s)), C.MUTED)
	local cx = x + math.floor(24 * s)
	if selectable then
		local width = math.floor(34 * s)
		local selected = ST.counter_enemy == nil
		local r = rects[1] or {}
		rects[1] = r
		F.set_rect(r, cx, y, width, sz)
		r.eid = nil
		nrect = 1
		F.draw_btn(cx, y, width, sz, selected and C.CARD_SEL or C.BTN, selected and C.BORDER_SEL or C.BORDER,
			loc.t("x6_ma_counter_all"), C.TEXT, ST.f_bold, math.floor(10 * s), 3)
		cx = cx + width + gap
	end
	for i = 1, n do
		local eh = DB.heroes[enemies[i]]
		if eh ~= nil then
			local ic = F.hero_icon(eh.k)
			if ic > 0 then
				Render.Image(ic, Vec2(cx, y), Vec2(sz, sz), C.WHITE, 3, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
			else
				Render.FilledRect(Vec2(cx, y), Vec2(cx + sz, y + sz), C.CARD, 3, Enum.DrawFlags.RoundCornersAll)
			end
			if selectable then
				nrect = nrect + 1
				local r = rects[nrect] or {}
				rects[nrect] = r
				F.set_rect(r, cx, y, sz, sz)
				r.eid = enemies[i]
				if ST.counter_enemy == r.eid then
					Render.Rect(Vec2(cx, y), Vec2(cx + sz, y + sz), C.BORDER_SEL, 3, Enum.DrawFlags.RoundCornersAll, 2)
				end
			end
			cx = cx + sz + gap
		end
	end
	if selectable then for i = nrect + 1, #rects do rects[i] = nil end end
end

function F.draw_pick_mode(x, y, w, s)
	local pad = math.floor(K.PAD * s)
	local cur_y = y + math.floor(K.HDR_H * s) + math.floor(6 * s)
	local row_h = math.floor(25 * s)
	local col_hdr_h = math.floor(18 * s)

	F.draw_enemies_strip(x + pad, cur_y, s, ST.enemy_hids, false)
	cur_y = cur_y + math.floor(22 * s)

	local c_rk = x + pad
	local c_hr = c_rk + math.floor(22 * s)
	local c_tl = x + math.floor(172 * s)
	local c_pl = x + math.floor(300 * s)
	local c_wn = x + math.floor(344 * s)
	local fs10 = math.floor(10 * s)
	local fs11 = math.floor(11 * s)

	Render.Text(ST.f_bold, fs10, "#", Vec2(c_rk + 2, cur_y + 2), C.MUTED)
	Render.Text(ST.f_bold, fs10, loc.t("x6_ma_col_hero"), Vec2(c_hr, cur_y + 2), C.MUTED)
	Render.Text(ST.f_bold, fs10, loc.t("x6_ma_col_tal"), Vec2(c_tl, cur_y + 2), C.MUTED)
	Render.Text(ST.f_bold, fs10, loc.t("x6_ma_col_pl"), Vec2(c_pl, cur_y + 2), C.MUTED)
	Render.Text(ST.f_bold, fs10, loc.t("x6_ma_col_win"), Vec2(c_wn, cur_y + 2), C.MUTED)
	cur_y = cur_y + col_hdr_h

	local rrects = ST.rects.pick_rows
	local rn = 0
	local rows = ST.pick_rows
	local ic_sz = math.floor(18 * s)

	for i = 1, #rows do
		local r = rows[i]
		local is_sel = ST.pick_preview_hid == r.hid
		local bg = is_sel and C.ROW_SEL or ((i % 2 == 1) and C.ROW_A or C.ROW_B)
		Render.FilledRect(Vec2(x + pad, cur_y), Vec2(x + w - pad, cur_y + row_h - 2), bg, 4, Enum.DrawFlags.RoundCornersAll)
		if is_sel then
			Render.Rect(Vec2(x + pad, cur_y), Vec2(x + w - pad, cur_y + row_h - 2), C.BORDER_SEL, 4, Enum.DrawFlags.RoundCornersAll, 1)
		end

		local ty = cur_y + math.floor((row_h - 2 - fs11) * 0.5)
		Render.Text(ST.f_bold, fs11, tostring(i), Vec2(c_rk + 4, ty), i <= 3 and C.GOLD or C.MUTED)

		local ic = F.hero_icon(r.h.k)
		if ic > 0 then
			Render.Image(ic, Vec2(c_hr, cur_y + math.floor((row_h - 2 - ic_sz) * 0.5)), Vec2(ic_sz, ic_sz), C.WHITE, 3, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
		end
		Render.Text(ST.f_reg, fs11, F.short_text(r.h.en, 16), Vec2(c_hr + ic_sz + math.floor(5 * s), ty), C.TEXT)

		local tag = K.SKILL_TAG[r.best_t.s] or "?"
		local t_str = "[" .. tag .. "] " .. F.short_text(r.best_t.n, 13)
		Render.Text(ST.f_reg, fs11, t_str, Vec2(c_tl, ty), r.is_shift and C.CYAN or C.TEXT)

		local pl_col = r.pl <= 3.0 and C.GREEN or (r.pl <= 3.45 and C.GOLD or C.TEXT)
		Render.Text(ST.f_bold, fs11, string.format("%.2f", r.pl), Vec2(c_pl, ty), pl_col)
		Render.Text(ST.f_reg, fs11, string.format("%d%%", math.floor(r.win * 100 + 0.5)), Vec2(c_wn, ty), C.MUTED)

		rn = rn + 1
		local rr = rrects[rn]
		if rr == nil then rr = {}; rrects[rn] = rr end
		F.set_rect(rr, x + pad, cur_y, w - pad * 2, row_h - 2)
		rr.hid = r.hid

		cur_y = cur_y + row_h
	end
	for i = rn + 1, #rrects do rrects[i] = nil end
	for i = 1, #ST.rects.tals do ST.rects.tals[i] = nil end
	F.set_rect(ST.rects.buy_all, 0, 0, 0, 0)

	local irec = ST.rects.items
	local it_n = 0
	if #ST.pick_preview_items > 0 then
		cur_y = cur_y + math.floor(4 * s)
		Render.Text(ST.f_bold, fs10, loc.t("x6_ma_build_hdr"), Vec2(x + pad, cur_y), C.GOLD)
		cur_y = cur_y + math.floor(16 * s)
		local cols = 3
		local gap = math.floor(4 * s)
		local cw = math.floor((w - pad * 2 - gap * (cols - 1)) / cols)
		local ch = math.floor(26 * s)
		local iw = math.floor(24 * s)
		local ih = math.floor(18 * s)
		for idx = 1, #ST.pick_preview_items do
			local entry = ST.pick_preview_items[idx]
			local col_i = (idx - 1) % cols
			local row_i = math.floor((idx - 1) / cols)
			local cx = x + pad + col_i * (cw + gap)
			local cy = cur_y + row_i * (ch + gap)
			Render.FilledRect(Vec2(cx, cy), Vec2(cx + cw, cy + ch), C.CARD, 4, Enum.DrawFlags.RoundCornersAll)
			Render.Rect(Vec2(cx, cy), Vec2(cx + cw, cy + ch), C.BORDER, 4, Enum.DrawFlags.RoundCornersAll, 1)
			local iic = F.item_icon(entry.item)
			if iic > 0 then
				Render.Image(iic, Vec2(cx + 4, cy + math.floor((ch - ih) * 0.5)), Vec2(iw, ih), C.WHITE, 2, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
			end
			Render.Text(ST.f_reg, fs10, F.short_text(entry.item.n, 11), Vec2(cx + iw + 7, cy + math.floor((ch - fs10) * 0.5)), C.TEXT)
			it_n = it_n + 1
			local ir = irec[it_n]
			if ir == nil then ir = {}; irec[it_n] = ir end
			F.set_rect(ir, cx, cy, cw, ch)
			ir.key = entry.item.k
		end
		local total_rows = math.ceil(#ST.pick_preview_items / cols)
		cur_y = cur_y + total_rows * (ch + gap)
	end
	for i = it_n + 1, #irec do irec[i] = nil end

	if cfg.v.meta.lobby_scout and ST.mode == "pick" and #ST.scout_rows > 0 then
		cur_y = cur_y + math.floor(4 * s)
		Render.Text(ST.f_bold, fs10, loc.t("x6_ma_scout_hdr"), Vec2(x + pad, cur_y), C.CYAN)
		cur_y = cur_y + math.floor(15 * s)
		local srow_h = math.floor(21 * s)
		local sic_sz = math.floor(16 * s)
		for i = 1, math.min(10, #ST.scout_rows) do
			local sr = ST.scout_rows[i]
			local bg = (i % 2 == 1) and C.ROW_A or C.ROW_B
			Render.FilledRect(Vec2(x + pad, cur_y), Vec2(x + w - pad, cur_y + srow_h - 2), bg, 3, Enum.DrawFlags.RoundCornersAll)
			local ty = cur_y + math.floor((srow_h - 2 - fs10) * 0.5)
			local mmr_txt = sr.calib and loc.t("x6_ma_scout_calib") or tostring(sr.rating)
			local mmr_col = sr.rating >= 3000 and C.GOLD or (sr.rating >= 2000 and C.GREEN or C.TEXT)
			Render.Text(ST.f_bold, fs10, mmr_txt, Vec2(x + pad + 4, ty), mmr_col)
			if sr.is_lp then
				Render.Text(ST.f_bold, fs10, loc.t("x6_ma_scout_lp"), Vec2(x + pad + math.floor(42 * s), ty), C.RED)
			end
			local hx = x + pad + math.floor(66 * s)
			for j = 1, #sr.top3 do
				local th = sr.top3[j]
				local hic = F.hero_icon(th.unit)
				if hic > 0 then
					Render.Image(hic, Vec2(hx, cur_y + math.floor((srow_h - 2 - sic_sz) * 0.5)), Vec2(sic_sz, sic_sz), C.WHITE, 2, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
				end
				Render.Text(ST.f_bold, math.floor(10 * s), tostring(th.lvl), Vec2(hx + sic_sz + 2, ty), C.MUTED)
				hx = hx + sic_sz + math.floor(22 * s)
			end
			if sr.leg_tag ~= nil then
				local lsz = F.text_size(ST.f_bold, fs10, sr.leg_tag)
				Render.Text(ST.f_bold, fs10, sr.leg_tag, Vec2(x + w - pad - lsz.x - 4, ty), C.GOLD)
			elseif sr.games > 0 then
				local gtxt = tostring(sr.games) .. loc.t("x6_ma_scout_games")
				local gsz = F.text_size(ST.f_reg, math.floor(10 * s), gtxt)
				Render.Text(ST.f_reg, math.floor(10 * s), gtxt, Vec2(x + w - pad - gsz.x - 4, ty), C.MUTED)
			end
			cur_y = cur_y + srow_h
		end
	end

	return (cur_y - y) + pad
end

function F.draw_match_mode(x, y, w, s)
	local mv = ST.match_view
	local pad = math.floor(K.PAD * s)
	local cur_y = y + math.floor(K.HDR_H * s) + math.floor(6 * s)
	local fs10 = math.floor(10 * s)
	local fs11 = math.floor(11 * s)

	if mv == nil then
		Render.Text(ST.f_reg, fs11, loc.t("x6_ma_no_data"), Vec2(x + pad, cur_y), C.MUTED)
		for i = 1, #ST.rects.pick_rows do ST.rects.pick_rows[i] = nil end
		for i = 1, #ST.rects.tals do ST.rects.tals[i] = nil end
		for i = 1, #ST.rects.items do ST.rects.items[i] = nil end
		for i = 1, #ST.rects.counter_enemies do ST.rects.counter_enemies[i] = nil end
		F.set_rect(ST.rects.buy_all, 0, 0, 0, 0)
		return (cur_y - y) + math.floor(28 * s)
	end

	for i = 1, #ST.rects.pick_rows do ST.rects.pick_rows[i] = nil end

	local hic_sz = math.floor(22 * s)
	local hic = F.hero_icon(mv.hero.k)
	if hic > 0 then
		Render.Image(hic, Vec2(x + pad, cur_y), Vec2(hic_sz, hic_sz), C.WHITE, 4, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
	end
	Render.Text(ST.f_bold, math.floor(12 * s), mv.hero.en, Vec2(x + pad + hic_sz + math.floor(6 * s), cur_y + math.floor(4 * s)), C.TEXT)
	cur_y = cur_y + hic_sz + math.floor(6 * s)

	F.draw_enemies_strip(x + pad, cur_y, s, ST.enemy_hids, false)
	cur_y = cur_y + math.floor(22 * s)

	local dp = mv.dmg
	if dp[4] > 0 then
		local lcode = loc.lang()
		if mv.dmg_txt_lang ~= lcode then
			mv.dmg_txt_lang = lcode
			mv.dmg_txt = string.format("%s %s %d%%  %s %d%%  %s %d%%", loc.t("x6_ma_dmg_hdr"), loc.t("x6_ma_dmg_phys"), dp[1], loc.t("x6_ma_dmg_mag"), dp[2], loc.t("x6_ma_dmg_pure"), dp[3])
		end
		Render.Text(ST.f_reg, fs10, mv.dmg_txt, Vec2(x + pad, cur_y), C.MUTED)
		cur_y = cur_y + math.floor(14 * s)

		local bar_w = w - pad * 2
		local bar_h = math.floor(5 * s)
		local wp = math.floor(bar_w * dp[1] / 100)
		local wm = math.floor(bar_w * dp[2] / 100)
		local wu = math.max(0, bar_w - wp - wm)
		if wp > 0 then Render.FilledRect(Vec2(x + pad, cur_y), Vec2(x + pad + wp, cur_y + bar_h), C.DMG_P, 2, Enum.DrawFlags.RoundCornersLeft) end
		if wm > 0 then Render.FilledRect(Vec2(x + pad + wp, cur_y), Vec2(x + pad + wp + wm, cur_y + bar_h), C.DMG_M, 0, Enum.DrawFlags.None) end
		if wu > 0 then Render.FilledRect(Vec2(x + pad + wp + wm, cur_y), Vec2(x + pad + bar_w, cur_y + bar_h), C.DMG_U, 2, Enum.DrawFlags.RoundCornersRight) end
		cur_y = cur_y + bar_h + math.floor(8 * s)
	else
		Render.Text(ST.f_reg, fs10, loc.t("x6_ma_dmg_empty"), Vec2(x + pad, cur_y), C.MUTED)
		cur_y = cur_y + math.floor(18 * s)
	end
	local bar_w = w - pad * 2

	local gap = math.floor(5 * s)
	local t_cw = math.floor((bar_w - gap) / 2)
	local t_ch = math.floor(32 * s)
	local trects = ST.rects.tals
	local tn = 0

	for i = 1, #mv.ev.scored do
		local sc = mv.ev.scored[i]
		local is_sel = (i == mv.sel_idx)
		local is_act = (ST.detected_tals[i] == true)
		local is_lob = (i == mv.ev.best_idx) and (#ST.enemy_hids > 0)
		local col_i = (i - 1) % 2
		local row_i = math.floor((i - 1) / 2)
		local cx = x + pad + col_i * (t_cw + gap)
		local cy = cur_y + row_i * (t_ch + gap)

		local bg = is_act and C.CARD_ACT or (is_sel and C.CARD_SEL or C.CARD)
		local bd = is_act and C.BORDER_ACT or (is_sel and C.BORDER_GOLD or C.BORDER)
		Render.FilledRect(Vec2(cx, cy), Vec2(cx + t_cw, cy + t_ch), bg, 4, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(cx, cy), Vec2(cx + t_cw, cy + t_ch), bd, 4, Enum.DrawFlags.RoundCornersAll, 1)

		Render.Text(ST.f_bold, fs10, sc.title_txt, Vec2(cx + 6, cy + math.floor(4 * s)), is_sel and C.WHITE or C.TEXT)

		local pl_col = sc.pl <= 3.0 and C.GREEN or (sc.pl <= 3.45 and C.GOLD or C.MUTED)
		Render.Text(ST.f_bold, fs10, sc.pl_txt, Vec2(cx + 6, cy + math.floor(17 * s)), pl_col)

		if is_act then
			local btxt = loc.t("x6_ma_badge_act")
			local bsz = F.text_size(ST.f_bold, fs10, btxt)
			Render.Text(ST.f_bold, fs10, btxt, Vec2(cx + t_cw - bsz.x - 6, cy + math.floor(17 * s)), C.GREEN)
		elseif is_lob then
			local btxt = loc.t("x6_ma_badge_lobby")
			local bsz = F.text_size(ST.f_bold, fs10, btxt)
			Render.Text(ST.f_bold, fs10, btxt, Vec2(cx + t_cw - bsz.x - 6, cy + math.floor(17 * s)), C.CYAN)
		end

		tn = tn + 1
		local tr = trects[tn]
		if tr == nil then tr = {}; trects[tn] = tr end
		F.set_rect(tr, cx, cy, t_cw, t_ch)
		tr.idx = i
	end
	for i = tn + 1, #trects do trects[i] = nil end

	local tal_rows = math.ceil(#mv.ev.scored / 2)
	cur_y = cur_y + tal_rows * (t_ch + gap) + math.floor(4 * s)

	cur_y = F.draw_plus(mv.plus, x + pad, cur_y, bar_w, s)
	Render.Text(ST.f_bold, fs11, loc.t("x6_ma_build_hdr"), Vec2(x + pad, cur_y + math.floor(3 * s)), C.GOLD)
	local buy_w = math.floor(78 * s)
	local buy_h = math.floor(20 * s)
	local bx = x + w - pad - buy_w
	F.set_rect(ST.rects.buy_all, bx, cur_y, buy_w, buy_h)
	F.draw_btn(bx, cur_y, buy_w, buy_h, C.BTN_BUY, C.BORDER_ACT, loc.t("x6_ma_btn_buy"), C.WHITE, ST.f_bold, fs10, 4)
	cur_y = cur_y + buy_h + math.floor(5 * s)

	local irec = ST.rects.items
	local it_n = 0
	local cols = 3
	local igap = math.floor(4 * s)
	local icw = math.floor((bar_w - igap * (cols - 1)) / cols)
	local ich = math.floor(30 * s)
	local iw = math.floor(26 * s)
	local ih = math.floor(20 * s)

	for idx = 1, #mv.items do
		local entry = mv.items[idx]
		local col_i = (idx - 1) % cols
		local row_i = math.floor((idx - 1) / cols)
		local cx = x + pad + col_i * (icw + igap)
		local cy = cur_y + row_i * (ich + igap)

		local bg = entry.owned and C.CARD_OWN or C.CARD
		local bd = entry.owned and C.BORDER_ACT or C.BORDER
		Render.FilledRect(Vec2(cx, cy), Vec2(cx + icw, cy + ich), bg, 4, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(cx, cy), Vec2(cx + icw, cy + ich), bd, 4, Enum.DrawFlags.RoundCornersAll, 1)

		local iic = F.item_icon(entry.item)
		if iic > 0 then
			Render.Image(iic, Vec2(cx + 4, cy + math.floor((ich - ih) * 0.5)), Vec2(iw, ih), C.WHITE, 2, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
		end
		Render.Text(ST.f_reg, fs10, entry.short_n, Vec2(cx + iw + 7, cy + math.floor((ich - fs10) * 0.5)), entry.owned and C.GREEN or C.TEXT)

		it_n = it_n + 1
		local ir = irec[it_n]
		if ir == nil then ir = {}; irec[it_n] = ir end
		F.set_rect(ir, cx, cy, icw, ich)
		ir.key = entry.item.k
	end

	local i_rows = math.max(1, math.ceil(#mv.items / cols))
	cur_y = cur_y + i_rows * (ich + igap)

	if #mv.counters > 0 then
		cur_y = cur_y + math.floor(4 * s)
		Render.Text(ST.f_bold, fs10, loc.t("x6_ma_counters_hdr"), Vec2(x + pad, cur_y), C.CYAN)
		cur_y = cur_y + math.floor(15 * s)

		local c_cols = 2
		local ccw = math.floor((bar_w - igap) / c_cols)
		local cch = math.floor(24 * s)
		local ciw = math.floor(22 * s)
		local cih = math.floor(16 * s)
		local eic_sz = math.floor(15 * s)

		for idx = 1, #mv.counters do
			local ct = mv.counters[idx]
			local col_i = (idx - 1) % c_cols
			local row_i = math.floor((idx - 1) / c_cols)
			local cx = x + pad + col_i * (ccw + igap)
			local cy = cur_y + row_i * (cch + igap)

			Render.FilledRect(Vec2(cx, cy), Vec2(cx + ccw, cy + cch), ct.owned and C.CARD_OWN or C.PANE, 4, Enum.DrawFlags.RoundCornersAll)
			Render.Rect(Vec2(cx, cy), Vec2(cx + ccw, cy + cch), ct.owned and C.BORDER_ACT or C.BORDER, 4, Enum.DrawFlags.RoundCornersAll, 1)

			local iic = F.item_icon(ct.item)
			if iic > 0 then
				Render.Image(iic, Vec2(cx + 4, cy + math.floor((cch - cih) * 0.5)), Vec2(ciw, cih), C.WHITE, 2, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
			end
			if ct.enemy ~= nil then
				local eic = F.hero_icon(ct.enemy.k)
				if eic > 0 then
					Render.Image(eic, Vec2(cx + ciw + 7, cy + math.floor((cch - eic_sz) * 0.5)), Vec2(eic_sz, eic_sz), C.WHITE, 2, Enum.DrawFlags.RoundCornersAll, UV0, UV1, 0)
				end
			end
			Render.Text(ST.f_reg, fs10, ct.label_txt, Vec2(cx + ciw + eic_sz + 10, cy + math.floor((cch - fs10) * 0.5)), C.TEXT)

			it_n = it_n + 1
			local ir = irec[it_n]
			if ir == nil then ir = {}; irec[it_n] = ir end
			F.set_rect(ir, cx, cy, ccw, cch)
			ir.key = ct.item.k
		end
		local c_rows = math.ceil(#mv.counters / c_cols)
		cur_y = cur_y + c_rows * (cch + igap)
	elseif #ST.enemy_hids > 0 then
		Render.Text(ST.f_reg, fs10, loc.t("x6_ma_counter_empty"), Vec2(x + pad, cur_y), C.MUTED)
		cur_y = cur_y + math.floor(16 * s)
	end

	for i = it_n + 1, #irec do irec[i] = nil end

	cur_y = cur_y + math.floor(2 * s)
	Render.Text(ST.f_reg, math.floor(9 * s), loc.t("x6_ma_hint_buy"), Vec2(x + pad, cur_y), C.MUTED)
	cur_y = cur_y + math.floor(13 * s)

	return (cur_y - y) + pad
end

function F.queue_item(short_k, reset)
	if type(short_k) ~= "string" or short_k == "" then return end
	if not Engine.IsInGame() then return end
	Engine.SetQuickBuy(short_k, reset)
end

function M.on_update_ex(now)
	local m = cfg.v.meta
	if not m.enabled or (not m.match and not m.pick) then
		ST.mode = "hidden"
		ST.visible = false
		ST.drag = false
		return
	end
	if ST.mode == "match" and m.match and m.shop_only and ctx.in_game and ctx.me ~= nil and not Engine.IsShopOpen() then
		ST.shop_paused = true
		ST.visible = false
		ST.drag = false
		return
	end
	local dirty = (net.version ~= ST.last_net_ver and ST.mode == "match")
	if not ST.shop_paused and now < ST.next_tick and (not dirty or now < (ST.collect_after or 0)) then
		return
	end
	ST.shop_paused = false
	ST.last_net_ver = net.version
	ST.collect_after = now + 0.25
	ST.next_tick = now + (ST.mode == "match" and 1.0 or 0.25)

	local mode, my_hid, enemies, unavail, owned, det_tal, det_tals, det_sig, owned_sig = F.collect_state()
	if mode == "hidden" then
		ST.mode = "hidden"
		return
	end
	if mode == "pick" and not m.pick then
		ST.mode = "hidden"
		return
	end
	if mode == "match" and not m.match then
		ST.mode = "hidden"
		return
	end

	if my_hid ~= ST.my_hid then
		ST.plus_slot, ST.plus_page = nil, 1
		ST.manual_tal = nil
		ST.pick_preview_hid = nil
		ST.counter_enemy = nil
	elseif ST.counter_enemy ~= nil then
		local found = false
		for i = 1, #enemies do
			if enemies[i] == ST.counter_enemy then found = true; break end
		end
		if not found then ST.counter_enemy = nil end
	end

	ST.mode = mode
	ST.my_hid = my_hid
	ST.enemy_hids = enemies
	ST.unavail_hids = unavail
	ST.owned = owned
	ST.detected_tal = det_tal
	ST.detected_tals = det_tals

	if mode == "pick" then
		F.update_lobby_scout(now)
	elseif ST.last_scout_ver ~= -1 then
		ST.last_scout_ver = -1
		ST.scout_rows = {}
	end

	local sig = F.build_sig(mode, my_hid, enemies, unavail, det_sig, owned_sig)
	if sig ~= ST.last_sig then
		ST.last_sig = sig
		if mode == "match" then
			F.recompute_match()
		else
			F.recompute_pick()
		end
		local lsig = mode .. "|" .. tostring(my_hid or 0) .. "|" .. tostring(#enemies) .. "|" .. tostring(det_tal or 0)
		if cfg.v.core.debug and lsig ~= ST.last_log_sig and (now - ST.last_log_t) >= 2.0 then
			ST.last_log_sig = lsig
			ST.last_log_t = now
			log.info("meta state", {
				mode = mode,
				lp = ST.lp,
				lt = ST.lt,
				my_hid = my_hid or 0,
				enemies = #enemies,
				det_tal = det_tal or 0,
			})
		end
	end
end

function M.on_frame(ctx)
	ST.visible = false
	if ST.mode == "hidden" or not cfg.v.meta.enabled then return end
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then ST.drag = false; return end
	if ST.mode == "pick" and not cfg.v.meta.pick then return end
	if ST.mode == "match" and not cfg.v.meta.match then return end
	if ST.mode == "match" and cfg.v.meta.shop_only and ctx ~= nil and ctx.me ~= nil and not Engine.IsShopOpen() then
		return
	end

	F.ensure_fonts()
	theme.refresh(ctx and ctx.now or nil)
	local tc = theme.C
	C.BG = tc.bg
	C.HDR = tc.hdr
	C.PANE = tc.pane
	C.ROW_A = tc.row_a
	C.ROW_B = tc.row_b
	C.CARD = tc.card
	C.CARD_SEL = tc.card_sel
	C.BORDER = tc.bd
	C.BORDER_SEL = tc.accent
	C.BTN = tc.btn
	C.TEXT = tc.t1
	C.MUTED = tc.t3
	C.GOLD = tc.gold
	C.GREEN = tc.ok
	C.CYAN = tc.info
	C.RED = tc.danger
	local s = (cfg.v.meta.scale or 100) / 100
	local w = math.floor(((ST.mode == "match") and K.MATCH_W or K.PICK_W) * s)
	ST.win_w = w
	local hdr_h = math.floor(K.HDR_H * s)

	local screen = Render.ScreenSize()
	F.load_pos(screen)
	local x, y = ST.x, ST.y

	local body_h = ST.collapsed and hdr_h or ST.win_h
	theme.draw_frame(x, y, w, body_h, hdr_h, ST.collapsed, nil)

	F.set_rect(ST.rects.hdr, x, y, w, hdr_h)
	Render.Text(ST.f_fa, math.floor(12 * s), "\u{f080}", Vec2(x + math.floor(10 * s), y + math.floor(8 * s)), C.GOLD)
	Render.Text(ST.f_bold, math.floor(12 * s), loc.t("x6_ma_title"), Vec2(x + math.floor(28 * s), y + math.floor(8 * s)), C.TEXT)

	local mode_lbl = loc.t(ST.mode == "match" and "x6_ma_mode_match" or "x6_ma_mode_pick")
	local msz = F.text_size(ST.f_bold, math.floor(9 * s), mode_lbl)
	local mbw = msz.x + math.floor(10 * s)
	local mbh = math.floor(16 * s)
	local mbx = x + w - math.floor(32 * s) - mbw
	local mby = y + math.floor((hdr_h - mbh) * 0.5)
	F.draw_btn(mbx, mby, mbw, mbh, C.BTN, C.BORDER, mode_lbl, ST.mode == "match" and C.GREEN or C.CYAN, ST.f_bold, math.floor(9 * s), 3)

	local csz = math.floor(20 * s)
	local cx = x + w - csz - math.floor(6 * s)
	local cy = y + math.floor((hdr_h - csz) * 0.5)
	F.set_rect(ST.rects.collapse, cx, cy, csz, csz)
	F.draw_btn(cx, cy, csz, csz, C.BTN, C.BORDER, ST.collapsed and "+" or "-", C.TEXT, ST.f_bold, math.floor(12 * s), 4)

	if ST.collapsed then
		ST.win_h = hdr_h
		F.set_rect(ST.rects.win, x, y, w, hdr_h)
		ST.visible = true
		return
	end

	local total_h
	if ST.mode == "match" then
		total_h = F.draw_match_mode(x, y, w, s)
	else
		total_h = F.draw_pick_mode(x, y, w, s)
	end
	ST.win_h = math.max(hdr_h + 20, total_h)
	F.set_rect(ST.rects.win, x, y, w, ST.win_h)
	ST.visible = true
end

function M.on_key(data)
	if data == nil or not ST.visible then return true end
	if Menu.Opened() then ST.drag = false; return true end
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then ST.drag = false; return true end
	if data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end

	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP and ST.drag then
		ST.drag = false
		store.write_int(CFG_FILE, "win_x", ST.x)
		store.write_int(CFG_FILE, "win_y", ST.y)
		return false
	end

	if data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN then return true end

	local mx, my = Input.GetCursorPos()
	if not F.in_rect(mx, my, ST.rects.win) then return true end

	if F.in_rect(mx, my, ST.rects.collapse) then
		ST.collapsed = not ST.collapsed
		store.write_int(CFG_FILE, "collapsed", ST.collapsed and 1 or 0)
		return false
	end

	if F.in_rect(mx, my, ST.rects.hdr) then
		ST.drag = true
		ST.dx = mx - ST.x
		ST.dy = my - ST.y
		return false
	end

	if ST.collapsed then return false end

	if ST.mode == "match" then
		if F.click_plus(ST.match_view, mx, my) then return false end
		local counter_rects = ST.rects.counter_enemies
		for i = 1, #counter_rects do
			local r = counter_rects[i]
			if F.in_rect(mx, my, r) then
				ST.counter_enemy = r.eid
				ST.next_tick = 0
				return false
			end
		end
		if F.in_rect(mx, my, ST.rects.buy_all) and ST.match_view ~= nil then
			local items = ST.match_view.items
			local first = true
			for i = 1, #items do
				if not items[i].owned then
					F.queue_item(items[i].item.k, first)
					first = false
				end
			end
			return false
		end

		local trects = ST.rects.tals
		for i = 1, #trects do
			if F.in_rect(mx, my, trects[i]) then
				ST.plus_slot, ST.plus_page = nil, 1
				ST.manual_tal = trects[i].idx
				ST.last_sig = ""
				ST.next_tick = 0
				return false
			end
		end
	else
		local rrects = ST.rects.pick_rows
		for i = 1, #rrects do
			if F.in_rect(mx, my, rrects[i]) then
				local hid = rrects[i].hid
				if ST.pick_preview_hid == hid then ST.pick_preview_hid = nil else ST.pick_preview_hid = hid end
				ST.last_sig = ""
				ST.next_tick = 0
				return false
			end
		end
	end

	local irec = ST.rects.items
	for i = 1, #irec do
		if F.in_rect(mx, my, irec[i]) then
			local shift = Input.IsKeyDown(Enum.ButtonCode.KEY_LSHIFT, true) or Input.IsKeyDown(Enum.ButtonCode.KEY_RSHIFT, true)
			F.queue_item(irec[i].key, not shift)
			return false
		end
	end

	return false
end

function M.on_game_end()
	F.reset_match_state()
	ST.mode = "hidden"
	ST.was_in_game = false
	ST.hero_icons = {}
	ST.item_icons = {}
end

function M.set_db(new_db)
	if type(new_db) ~= "table" or type(new_db.heroes) ~= "table" or type(new_db.hero_idx) ~= "table" or type(new_db.items) ~= "table" then
		return false
	end
	DB = new_db
	F.reset_match_state()
	ST.mode = "hidden"
	return true
end

function M.get_db_info()
	return DB and DB.meta or nil
end

return M
