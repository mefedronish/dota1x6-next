local cfg = use("core.cfg")
local ver = use("core.ver")

local ok_ch, chronos = pcall(require, "chronos")
local clock_fn = (ok_ch and type(chronos) == "table" and type(chronos.nanotime) == "function") and chronos.nanotime or os.clock

local M = {
	stats = {
		update_avg_ms = 0,
		update_max_ms = 0,
		draw_avg_ms = 0,
		draw_max_ms = 0,
		mem_kb = 0,
		fps = 0,
	},
}

local prof = {
	last_flush = clock_fn(),
	frames = 0,
	update = { sum = 0, max = 0, calls = 0 },
	draw = { sum = 0, max = 0, calls = 0 },
	font = nil,
	lines = { "1x6 Next Profiler " .. tostring(ver), "", "", "" },
}

local C_BG = Color(16, 18, 22, 215)
local C_BORDER = Color(255, 255, 255, 35)
local C_TITLE = Color(180, 165, 245, 255)
local C_TEXT = Color(235, 238, 244, 255)

function M.now()
	return clock_fn()
end

local function format_data(data)
	if type(data) ~= "table" then return "" end
	local parts = {}
	for k, v in pairs(data) do
		parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
	end
	table.sort(parts)
	if #parts == 0 then return "" end
	return " | " .. table.concat(parts, " ")
end

local function emit(level, msg, data)
	if level == "info" and not cfg.v.core.debug then return end
	if Log and Log.Write then
		Log.Write("[1x6 Next] [" .. tostring(level) .. "] " .. tostring(msg) .. format_data(data))
	end
	if type(ai_bridge) == "table" and type(ai_bridge.mcp_log) == "function" then
		pcall(ai_bridge.mcp_log, level, "[1x6 Next] " .. tostring(msg), data)
	end
end

function M.info(msg, data)
	emit("info", msg, data)
end

function M.warn(msg, data)
	emit("warn", msg, data)
end

function M.error(msg, data)
	emit("error", msg, data)
end

function M.prof_sample(bucket, dt)
	local b = prof[bucket]
	if b == nil or dt < 0 then return end
	b.sum = b.sum + dt
	b.calls = b.calls + 1
	if dt > b.max then b.max = dt end
	if bucket == "draw" then
		prof.frames = prof.frames + 1
	end
end

function M.prof_snapshot(now)
	local span = now - prof.last_flush
	if span < 1.0 then return false end
	local u, d = prof.update, prof.draw
	local s = M.stats
	s.update_avg_ms = u.calls > 0 and (u.sum * 1000 / u.calls) or 0
	s.update_max_ms = u.max * 1000
	s.draw_avg_ms = d.calls > 0 and (d.sum * 1000 / d.calls) or 0
	s.draw_max_ms = d.max * 1000
	s.mem_kb = math.floor(collectgarbage("count"))
	s.fps = span > 0 and math.floor(prof.frames / span + 0.5) or 0

	prof.lines[1] = "1x6 Next Profiler " .. tostring(ver)
	prof.lines[2] = string.format("FPS: %d  Mem: %.1f MB", s.fps, s.mem_kb / 1024)
	prof.lines[3] = string.format("Upd: %.3f ms (max %.2f)", s.update_avg_ms, s.update_max_ms)
	prof.lines[4] = string.format("Drw: %.3f ms (max %.2f)", s.draw_avg_ms, s.draw_max_ms)

	u.sum, u.max, u.calls = 0, 0, 0
	d.sum, d.max, d.calls = 0, 0, 0
	prof.frames = 0
	prof.last_flush = now
	return true
end

function M.prof_draw()
	if not cfg.v.core.profiler_hud then return end
	if prof.font == nil then
		prof.font = Render.LoadFont("MuseoSansEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 500)
	end
	local screen = Render.ScreenSize()
	local w, h = 236, 78
	local x = screen.x - w - 16
	local y = 48
	local p0 = Vec2(x, y)
	local p1 = Vec2(x + w, y + h)
	Render.FilledRect(p0, p1, C_BG, 6, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(p0, p1, C_BORDER, 6, Enum.DrawFlags.RoundCornersAll, 1)
	Render.Text(prof.font, 13, prof.lines[1], Vec2(x + 10, y + 6), C_TITLE)
	Render.Text(prof.font, 12, prof.lines[2], Vec2(x + 10, y + 24), C_TEXT)
	Render.Text(prof.font, 12, prof.lines[3], Vec2(x + 10, y + 40), C_TEXT)
	Render.Text(prof.font, 12, prof.lines[4], Vec2(x + 10, y + 56), C_TEXT)
end

return M
