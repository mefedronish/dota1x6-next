local loc = use("core.loc")
local updater = use("core.updater")
local theme = use("ui.theme")

local M = {}

local ROUND_ALL = Enum.DrawFlags.RoundCornersAll
local BANNER_Y = 62
local BANNER_H = 34
local PAD_X = 12
local GAP = 10
local BTN_H = 22
local BTN_PAD_X = 10
local CLOSE_W = 22
local FONT_SIZE = 13
local BTN_FONT_SIZE = 12

local COLOR_ACCENT_HOV = Color(235, 76, 76, 255)
local COLOR_BTN_BUSY = Color(64, 70, 82, 235)
local COLOR_BTN_TEXT = Color(255, 255, 255, 255)
local COLOR_CLOSE_HOV = Color(255, 255, 255, 28)

local ST = {
	visible = false,
	dismissed_ver = nil,
	font_b = nil,
	font_r = nil,
	cached_text = nil,
	cached_text_w = 0,
	cached_btn = nil,
	cached_btn_w = 0,
	bx = 0,
	by = 0,
	bw = 0,
	bh = BANNER_H,
	ux = 0,
	uy = 0,
	uw = 0,
	uh = BTN_H,
	cx = 0,
	cy = 0,
	cw = CLOSE_W,
	ch = BTN_H,
}

local function ensure_fonts()
	if ST.font_b == nil then
		local ff = Enum.FontCreate.FONTFLAG_ANTIALIAS | Enum.FontCreate.FONTFLAG_DROPSHADOW
		ST.font_b = Render.LoadFont("Segoe UI", ff, Enum.FontWeight.BOLD)
		ST.font_r = Render.LoadFont("Segoe UI", ff, Enum.FontWeight.NORMAL)
	end
end

local function is_in_rect(px, py, x, y, w, h)
	return px >= x and px <= x + w and py >= y and py <= y + h
end

function M.on_draw()
	local ver, busy, reloading, status = updater.get_update_info()
	if ver == nil or ST.dismissed_ver == ver then
		ST.visible = false
		return
	end
	ensure_fonts()
	theme.refresh()
	local C = theme.C
	local ru = loc.lang() == "ru"

	local text
	if status ~= nil then
		text = status
	elseif ru then
		text = "1x6 Next: доступно обновление v" .. ver
	else
		text = "1x6 Next: update v" .. ver .. " available"
	end

	local btn_text
	if reloading then
		btn_text = ru and "Перезагрузка..." or "Reloading..."
	elseif busy then
		btn_text = ru and "Загрузка..." or "Updating..."
	else
		btn_text = ru and "Обновить" or "Update"
	end

	if ST.cached_text ~= text then
		ST.cached_text = text
		local sz = Render.TextSize(ST.font_r, FONT_SIZE, text)
		ST.cached_text_w = sz ~= nil and sz.x or 180
	end
	if ST.cached_btn ~= btn_text then
		ST.cached_btn = btn_text
		local sz = Render.TextSize(ST.font_b, BTN_FONT_SIZE, btn_text)
		ST.cached_btn_w = sz ~= nil and sz.x or 60
	end

	local ss = Render.ScreenSize()
	if ss == nil then
		ST.visible = false
		return
	end

	local uw = math.ceil(ST.cached_btn_w + BTN_PAD_X * 2)
	local total_w = math.ceil(4 + PAD_X + ST.cached_text_w + GAP + uw + 6 + CLOSE_W + PAD_X - 4)
	local bx = math.floor((ss.x - total_w) * 0.5)
	local by = BANNER_Y
	if bx < 8 then bx = 8 end

	local ux = bx + 4 + PAD_X + math.ceil(ST.cached_text_w) + GAP
	local uy = by + math.floor((BANNER_H - BTN_H) * 0.5)
	local cx = ux + uw + 6
	local cy = uy

	ST.bx = bx
	ST.by = by
	ST.bw = total_w
	ST.bh = BANNER_H
	ST.ux = ux
	ST.uy = uy
	ST.uw = uw
	ST.uh = BTN_H
	ST.cx = cx
	ST.cy = cy
	ST.cw = CLOSE_W
	ST.ch = BTN_H
	ST.visible = true

	local hov_upd = false
	local hov_cls = false
	if not Menu.Opened() then
		local mx, my = Input.GetCursorPos()
		if mx ~= nil and my ~= nil then
			hov_upd = (not busy and not reloading) and is_in_rect(mx, my, ux, uy, uw, BTN_H)
			hov_cls = is_in_rect(mx, my, cx, cy, CLOSE_W, BTN_H)
		end
	end

	local bx1 = bx + total_w
	local by1 = by + BANNER_H
	Render.FilledRect(Vec2(bx, by), Vec2(bx1, by1), C.bg, 6, ROUND_ALL)
	Render.FilledRect(Vec2(bx + 1, by + 5), Vec2(bx + 4, by1 - 5), C.accent, 1, ROUND_ALL)
	Render.Rect(Vec2(bx, by), Vec2(bx1, by1), C.bd, 6, ROUND_ALL, 1)

	local ty = by + math.floor((BANNER_H - FONT_SIZE) * 0.5) - 1
	Render.Text(ST.font_r, FONT_SIZE, text, Vec2(bx + 4 + PAD_X, ty), C.t1)

	local btn_col = (busy or reloading) and COLOR_BTN_BUSY or (hov_upd and COLOR_ACCENT_HOV or C.accent)
	Render.FilledRect(Vec2(ux, uy), Vec2(ux + uw, uy + BTN_H), btn_col, 4, ROUND_ALL)
	local btx = ux + math.floor((uw - ST.cached_btn_w) * 0.5)
	local bty = uy + math.floor((BTN_H - BTN_FONT_SIZE) * 0.5) - 1
	Render.Text(ST.font_b, BTN_FONT_SIZE, btn_text, Vec2(btx, bty), COLOR_BTN_TEXT)

	if hov_cls then
		Render.FilledRect(Vec2(cx, cy), Vec2(cx + CLOSE_W, cy + BTN_H), COLOR_CLOSE_HOV, 4, ROUND_ALL)
	end
	Render.Text(ST.font_b, BTN_FONT_SIZE, "x", Vec2(cx + 8, bty), hov_cls and C.t1 or C.t2)
end

function M.on_key(data)
	if not ST.visible or data == nil then return true end
	if data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end
	if data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN then return true end
	if Menu.Opened() or Input.IsInputCaptured() then return true end
	local mx, my = Input.GetCursorPos()
	if mx == nil or my == nil then return true end
	local ver, busy, reloading = updater.get_update_info()
	if ver == nil or ST.dismissed_ver == ver then
		ST.visible = false
		return true
	end
	if is_in_rect(mx, my, ST.cx, ST.cy, ST.cw, ST.ch) then
		ST.dismissed_ver = ver
		ST.visible = false
		return false
	end
	if is_in_rect(mx, my, ST.ux, ST.uy, ST.uw, ST.uh) then
		if not busy and not reloading then
			updater.install_update()
		end
		return false
	end
	return true
end

return M
