local log = use("core.log")
local M = {}

local function palette(r, g, b)
	return {
		glow = Color(r, g, b, 48),
		edge = Color(r, g, b, 135),
		ink = Color(r, g, b, 245),
	}
end

local HERO = palette(255, 91, 87)
local CLONE = palette(91, 202, 255)
local PVE = palette(255, 185, 71)
local DARK = Color(8, 10, 16, 185)
local TOP = Color(32, 36, 45, 245)
local BOTTOM = Color(13, 16, 23, 243)
local WHITE = Color(248, 249, 253, 255)
local ROUND = Enum.DrawFlags.RoundCornersAll
local font
local tags = { main = {}, Arc = {}, Clone = {}, both = {}, pve = {} }

local function draw_link(unit, dest, style, phase, scale)
	local src, visible = Render.WorldToScreen(Entity.GetAbsOrigin(unit))
	if not visible then return end
	local dx, dy = dest.x - src.x, dest.y - src.y
	local dist = math.sqrt(dx * dx + dy * dy)
	local span = dist - 24 * scale
	if span < 4 * scale then return end
	dx, dy = dx / dist, dy / dist
	local a = Vec2(src.x + dx * 10 * scale, src.y + dy * 10 * scale)
	local b = Vec2(dest.x - dx * 14 * scale, dest.y - dy * 14 * scale)
	Render.Line(a, b, DARK, 3.5 * scale)
	Render.Line(a, b, style.glow, 7 * scale)
	Render.Line(a, b, style.ink, 1.6 * scale)
	if span < 24 * scale then return end

	local travel = 9 * scale + phase * (span - 12 * scale)
	local tip = Vec2(a.x + dx * travel, a.y + dy * travel)
	local arrow = scale * math.min(1, phase * 8, (1 - phase) * 8)
	if arrow < 0.2 then return end
	local bx, by = tip.x - dx * 7 * arrow, tip.y - dy * 7 * arrow
	local left = Vec2(bx - dy * 4 * arrow, by + dx * 4 * arrow)
	local right = Vec2(bx + dy * 4 * arrow, by - dx * 4 * arrow)
	Render.Line(left, tip, DARK, 4 * arrow)
	Render.Line(right, tip, DARK, 4 * arrow)
	Render.Line(left, tip, WHITE, 2 * arrow)
	Render.Line(right, tip, WHITE, 2 * arrow)
end

local function tag_for(target, role, pve, both, size)
	local bucket = pve and tags.pve or both and tags.both or tags[role] or tags.main
	local key = pve and role or NPC.GetUnitName(target)
	if not key or key == "" then return end
	local tag = bucket[key]
	if tag and tag.size == size then return tag end
	local text = key
	if not pve then
		text = GameLocalizer and GameLocalizer.FindNPC and GameLocalizer.FindNPC(key)
		if not text or text == "" or text == key or text:sub(1, 1) == "#" then
			text = key:gsub("^npc_dota_hero_", ""):gsub("^npc_dota_", ""):gsub("_", " ")
		end
		if both then text = "Arc + Clone   " .. text
		elseif role then text = role .. "   " .. text end
	end
	if not font then font = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, 600) end
	local extent = Render.TextSize(font, size, text)
	tag = { text = text, size = size, w = extent.x, h = extent.y }
	bucket[key] = tag
	return tag
end

function M.draw(unit, target, role, pve, shared_clone)
	local pos = Entity.GetAbsOrigin(target)
	local feet, visible = Render.WorldToScreen(pos)
	if not visible then return end
	local screen = Render.ScreenSize()
	local scale = math.max(0.9, math.min(1.6, screen.y / 1080))
	local style = pve and PVE or role == "Clone" and CLONE or HERO
	local phase = (log.now() * 1.25) % 1
	draw_link(unit, feet, style, phase, scale)
	if shared_clone then draw_link(shared_clone, feet, CLONE, phase, scale) end
	local radius = 12 * scale
	Render.Circle(feet, radius, DARK, 4 * scale)
	Render.Circle(feet, radius, style.glow, 6 * scale)
	Render.Circle(feet, radius, style.ink, 2 * scale, 12, 0.43, true)
	Render.Circle(feet, radius, shared_clone and CLONE.ink or style.ink, 2 * scale, 192, 0.43, true)

	-- Reserve the row immediately above HP for Chain Control and Lethal HUD.
	local offset = NPC.GetHealthBarOffset(target, true) or 140
	local bar, on_screen = Render.WorldToScreen(Vector(pos.x, pos.y, pos.z + offset + 38))
	if not on_screen then return end
	local tag = tag_for(target, role, pve, shared_clone, math.floor(12 * scale + 0.5))
	if not tag then return end
	local w, h = math.ceil(tag.w + 29 * scale), math.ceil(22 * scale)
	local x = math.floor(math.max(3, math.min(screen.x - w - 3, bar.x - w * 0.5)))
	local y = math.floor(bar.y - 25 * scale - h)
	if y < 3 then return end
	local a, b = Vec2(x, y), Vec2(x + w, y + h)
	Render.Gradient(a, b, TOP, TOP, BOTTOM, BOTTOM, h * 0.5, ROUND)
	Render.Rect(a, b, style.edge, h * 0.5, ROUND, 1)
	local dot = Vec2(x + 10 * scale, y + h * 0.5)
	Render.FilledCircle(dot, 5 * scale, style.glow)
	Render.FilledCircle(dot, 2.8 * scale, style.ink)
	Render.Text(font, tag.size, tag.text, Vec2(x + math.floor(19 * scale), y + math.floor((h - tag.h) * 0.5)), WHITE)
end

function M.reset()
	tags = { main = {}, Arc = {}, Clone = {}, both = {}, pve = {} }
end

return M
