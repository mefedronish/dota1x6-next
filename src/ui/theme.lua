local log = use("core.log")
local M = {}

local ROUND_ALL = Enum.DrawFlags.RoundCornersAll
local ROUND_TOP = Enum.DrawFlags.RoundCornersTop
local ROUND_NONE = Enum.DrawFlags.None

M.C = {
	bg = Color(16, 18, 22, 228),
	hdr = Color(24, 27, 34, 242),
	pane = Color(20, 23, 30, 228),
	row_a = Color(24, 27, 36, 220),
	row_b = Color(19, 22, 29, 220),
	card = Color(27, 31, 41, 235),
	card_sel = Color(44, 52, 78, 245),
	btn = Color(42, 48, 62, 235),
	bd = Color(58, 64, 76, 210),
	sep = Color(255, 255, 255, 22),
	accent = Color(207, 54, 54, 255),
	t1 = Color(240, 242, 246, 255),
	t2 = Color(184, 190, 202, 255),
	t3 = Color(132, 138, 150, 255),
	ok = Color(86, 218, 128, 255),
	warn = Color(244, 184, 70, 255),
	danger = Color(235, 86, 86, 255),
	info = Color(95, 195, 245, 255),
	gold = Color(248, 200, 74, 255),
	mana = Color(74, 150, 240, 255),
}

local next_t = -10

local function clamp255(n)
	if n < 0 then return 0 end
	if n > 255 then return 255 end
	return math.floor(n + 0.5)
end

local function shift(c, d, a)
	return Color(clamp255(c.r + d), clamp255(c.g + d), clamp255(c.b + d), a)
end

function M.refresh(_now)
	local t = log.now()
	if t < next_t then return end
	next_t = t + 5.0
	local C = M.C

	local bg = Menu.Style("main_background")
	if bg ~= nil and bg.r ~= nil then
		C.bg = Color(bg.r, bg.g, bg.b, 228)
		C.pane = shift(bg, 5, 228)
		C.row_a = shift(bg, 9, 220)
		C.row_b = shift(bg, 4, 220)
		C.card = shift(bg, 12, 235)
	end
	local hdr = Menu.Style("button_background")
	if hdr ~= nil and hdr.r ~= nil then
		C.hdr = Color(hdr.r, hdr.g, hdr.b, 242)
		C.btn = shift(hdr, 12, 235)
	end
	local bd = Menu.Style("outline")
	if bd ~= nil and bd.r ~= nil then
		C.bd = Color(bd.r, bd.g, bd.b, 210)
	end
	local ac = Menu.Style("primary")
	if ac ~= nil and ac.r ~= nil then
		C.accent = Color(ac.r, ac.g, ac.b, 255)
		C.card_sel = Color(
			clamp255(C.bg.r * 0.72 + ac.r * 0.28),
			clamp255(C.bg.g * 0.72 + ac.g * 0.28),
			clamp255(C.bg.b * 0.72 + ac.b * 0.28),
			245
		)
	end
	local t1 = Menu.Style("active_widgets_text")
	if t1 ~= nil and t1.r ~= nil then
		C.t1 = Color(t1.r, t1.g, t1.b, 255)
	end
	local t2 = Menu.Style("primary_widgets_text")
	if t2 ~= nil and t2.r ~= nil then
		C.t2 = Color(t2.r, t2.g, t2.b, 255)
	end
	local t3 = Menu.Style("section_group_text")
	if t3 ~= nil and t3.r ~= nil then
		C.t3 = Color(t3.r, t3.g, t3.b, 255)
	end
end

function M.draw_frame(x, y, w, h, hdr_h, collapsed, bd_override)
	local C = M.C
	local x1 = x + w
	local y1 = y + h
	Render.FilledRect(Vec2(x, y), Vec2(x1, y1), C.bg, 6, ROUND_ALL)
	Render.FilledRect(Vec2(x, y), Vec2(x1, y + hdr_h), C.hdr, 6, collapsed and ROUND_ALL or ROUND_TOP)
	local ay0 = y + 4
	local ay1 = y + hdr_h - 4
	if ay1 > ay0 then
		Render.FilledRect(Vec2(x + 1, ay0), Vec2(x + 3, ay1), C.accent, 1, ROUND_ALL)
	end
	if not collapsed then
		Render.FilledRect(Vec2(x + 1, y + hdr_h), Vec2(x1 - 1, y + hdr_h + 1), C.sep, 0, ROUND_NONE)
	end
	local bw = bd_override ~= nil and 1.5 or 1
	Render.Rect(Vec2(x, y), Vec2(x1, y1), bd_override or C.bd, 6, ROUND_ALL, bw)
end

return M
