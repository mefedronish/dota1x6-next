local cfg = use("core.cfg")
local ctx = use("core.ctx")
local loc = use("core.loc")
local net = use("core.net")
local store = use("core.store")
local theme = use("ui.theme")

local M = {}

local K = {
	CFG_FILE = "x6_next_timers",
	W = 180,
	HDR_H = 22,
	ROW_H = 18,
	PAD = 8,
	BOUNTY_CYCLE = 120,
	UPGRADE_CYCLE = 180,
}

local C = {
	BG = Color(14, 17, 22, 212),
	HDR = Color(22, 27, 36, 232),
	BD = Color(68, 82, 104, 175),
	SEP = Color(255, 255, 255, 22),
	TX_TITLE = Color(226, 234, 248, 255),
	TX_LBL = Color(176, 186, 204, 255),
	TX_VAL = Color(238, 242, 250, 255),
	GOLD = Color(252, 204, 76, 255),
	GREEN = Color(86, 232, 134, 255),
	PURPLE = Color(196, 134, 255, 255),
	INDIGO = Color(138, 174, 255, 255),
	AMBER = Color(255, 184, 72, 255),
	MKB_BG = Color(115, 22, 26, 235),
	MKB_BD = Color(255, 86, 92, 240),
	MKB_TX = Color(255, 228, 228, 255),
}

local ST = {
	x = 18,
	y = 260,
	h = 100,
	loaded = false,
	dragging = false,
	drag_dx = 0,
	drag_dy = 0,
	font_b = nil,
	font_r = nil,
	rows = {},
}

local function fmt_mmss(sec)
	local s = math.max(0, math.floor(sec + 0.5))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function push_row(n, lbl, val, col)
	n = n + 1
	local r = ST.rows[n]
	if r == nil then
		r = {}
		ST.rows[n] = r
	end
	r.lbl = lbl
	r.val = val
	r.col = col
	return n
end

local function ensure_init()
	if not ST.loaded then
		ST.loaded = true
		ST.x = store.read_int(K.CFG_FILE, "x", 18)
		ST.y = store.read_int(K.CFG_FILE, "y", 260)
	end
	if ST.font_b == nil then
		ST.font_b = Render.LoadFont("Tahoma", Enum.FontCreate.FONTFLAG_OUTLINE, Enum.FontWeight.BOLD)
		ST.font_r = Render.LoadFont("Tahoma", Enum.FontCreate.FONTFLAG_OUTLINE, Enum.FontWeight.NORMAL)
	end
end

local function clamp_pos()
	local ss = Render.ScreenSize()
	if ss == nil then return end
	local mx = math.max(4, math.floor(ss.x - K.W - 4))
	local my = math.max(4, math.floor(ss.y - ST.h - 4))
	if ST.x < 4 then ST.x = 4 elseif ST.x > mx then ST.x = mx end
	if ST.y < 4 then ST.y = 4 elseif ST.y > my then ST.y = my end
end

function M.on_draw(c)
	if not cfg.v.overlay.enabled or not cfg.v.overlay.timers_hud then return end
	if not c.in_game or c.me == nil then return end

	ensure_init()
	theme.refresh(c.now)
	local tc = theme.C
	C.BG = tc.bg
	C.HDR = tc.hdr
	C.BD = tc.bd
	C.SEP = tc.sep
	C.TX_TITLE = tc.t1
	C.TX_LBL = tc.t2
	C.TX_VAL = tc.t1
	C.GOLD = tc.gold
	C.GREEN = tc.ok
	C.AMBER = tc.warn
	if ST.dragging then
		local cx, cy = Input.GetCursorPos()
		if cx ~= nil and cy ~= nil then
			ST.x = math.floor(cx - ST.drag_dx)
			ST.y = math.floor(cy - ST.drag_dy)
		end
	end
	clamp_pos()

	local dt = math.max(0, c.dota_time or 0)
	local tp = net.data.timer_prog
	local n = 0

	local b_rem = (dt < K.BOUNTY_CYCLE) and (K.BOUNTY_CYCLE - dt) or (K.BOUNTY_CYCLE - (dt % K.BOUNTY_CYCLE))
	n = push_row(n, loc.t("x6_tm_bounty"), fmt_mmss(b_rem), b_rem <= 15 and C.GOLD or C.TX_VAL)

	local sec = math.floor(dt) % 60
	local in_stack = sec >= 52 and sec <= 56
	n = push_row(n, loc.t("x6_tm_stack"), in_stack and loc.t("x6_tm_stack_now") or fmt_mmss(60 - sec), in_stack and C.GREEN or C.TX_VAL)

	if tp ~= nil then
		local p_cnt = tp.patrol_count or 0
		local p_tmr = tp.patrol_timer or -1
		local p_wait = tp.patrol_wait or 0
		if p_cnt > 0 then
			n = push_row(n, loc.t("x6_tm_patrol"), "x" .. tostring(p_cnt), C.PURPLE)
		elseif p_tmr >= 0 then
			n = push_row(n, loc.t("x6_tm_patrol"), fmt_mmss(p_tmr), p_tmr <= 10 and C.AMBER or C.PURPLE)
		elseif p_wait == 1 then
			n = push_row(n, loc.t("x6_tm_patrol"), "WAIT", C.AMBER)
		end
	end

	local u_rem = K.UPGRADE_CYCLE - (dt % K.UPGRADE_CYCLE)
	n = push_row(n, loc.t("x6_tm_upgrade"), fmt_mmss(u_rem), u_rem <= 15 and C.AMBER or C.TX_VAL)

	if tp ~= nil and tp.day_time ~= nil and tp.day_time >= 0 then
		local is_night = tp.day == "night"
		n = push_row(n, loc.t(is_night and "x6_tm_night" or "x6_tm_day"), fmt_mmss(tp.day_time), is_night and C.INDIGO or C.GOLD)
	end

	local total_h = K.HDR_H + n * K.ROW_H + 6
	ST.h = total_h
	local x0, y0 = ST.x, ST.y
	local x1 = x0 + K.W

	theme.draw_frame(x0, y0, K.W, total_h, K.HDR_H, false, nil)

	local title = loc.t("x6_tm_title")
	if tp ~= nil and tp.number ~= nil and tp.number > 0 then
		title = title .. " W" .. tostring(tp.number)
	end
	Render.Text(ST.font_b, 11, title, Vec2(x0 + K.PAD, y0 + 5), C.TX_TITLE)

	if tp ~= nil and tp.mkb == 1 then
		local ms = Render.TextSize(ST.font_b, 9, "MKB")
		local mw = ms.x + 8
		local mx0 = x1 - K.PAD - mw
		local my0 = y0 + 4
		Render.FilledRect(Vec2(mx0, my0), Vec2(mx0 + mw, my0 + 14), C.MKB_BG, 3, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(mx0, my0), Vec2(mx0 + mw, my0 + 14), C.MKB_BD, 3, Enum.DrawFlags.RoundCornersAll, 1)
		Render.Text(ST.font_b, 9, "MKB", Vec2(mx0 + 4, my0 + 2), C.MKB_TX)
	end

	local ry = y0 + K.HDR_H + 3
	for i = 1, n do
		local r = ST.rows[i]
		if i > 1 then
			Render.FilledRect(Vec2(x0 + K.PAD, ry), Vec2(x1 - K.PAD, ry + 1), C.SEP, 0, Enum.DrawFlags.None)
		end
		Render.Text(ST.font_r, 11, r.lbl, Vec2(x0 + K.PAD, ry + 2), C.TX_LBL)
		local vs = Render.TextSize(ST.font_b, 11, r.val)
		Render.Text(ST.font_b, 11, r.val, Vec2(x1 - K.PAD - vs.x, ry + 2), r.col)
		ry = ry + K.ROW_H
	end
end

function M.on_key(data)
	if not cfg.v.overlay.enabled or not cfg.v.overlay.timers_hud then return true end
	if not ctx.in_game or ctx.me == nil then return true end
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then ST.dragging = false; return true end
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
	if cx >= ST.x and cx <= ST.x + K.W and cy >= ST.y and cy <= ST.y + K.HDR_H then
		ST.dragging = true
		ST.drag_dx = cx - ST.x
		ST.drag_dy = cy - ST.y
		return false
	end
	return true
end

function M.on_game_end()
	ST.dragging = false
end

return M
