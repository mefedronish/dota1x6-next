local loc = use("core.loc")
local log = use("core.log")
local store = use("core.store")

local M = {}

local MANIFEST_URL = "https://raw.githubusercontent.com/mefedronish/dota1x6-next/main/src/manifest.json"
local RELEASE_DL_FMT = "https://github.com/mefedronish/dota1x6-next/releases/download/v%s/dota1x6_next.lua"
local LATEST_DL_URL = "https://github.com/mefedronish/dota1x6-next/releases/latest/download/dota1x6_next.lua"
local META_DB_URL = "https://raw.githubusercontent.com/mefedronish/dota1x6-next/main/src/features/meta_db.lua"
local LOCAL_VER = tostring(use("core.ver") or "0.4.61")
local STORE_NS = "meta_db_override"

local ST = {
	script_labels = {},
	meta_labels = {},
	script_busy = false,
	meta_busy = false,
	reinstall_until = 0,
}

local function is_ru()
	return loc.lang() == "ru"
end

local function set_label(w, text)
	if w ~= nil and type(w.ForceLocalization) == "function" then
		pcall(w.ForceLocalization, w, text)
	end
end

local function set_script_status(text)
	for i = 1, #ST.script_labels do
		set_label(ST.script_labels[i], text)
	end
end

local function set_meta_status(text)
	for i = 1, #ST.meta_labels do
		set_label(ST.meta_labels[i], text)
	end
end

local function parse_ver(s)
	if type(s) ~= "string" then return 0, 0, 0 end
	local a, b, c = s:match("(%d+)%.(%d+)%.(%d+)")
	if a ~= nil then
		return tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0
	end
	a, b = s:match("(%d+)%.(%d+)")
	if a ~= nil then
		return tonumber(a) or 0, tonumber(b) or 0, 0
	end
	return 0, 0, 0
end

local function cmp_ver(a, b)
	local a1, a2, a3 = parse_ver(a)
	local b1, b2, b3 = parse_ver(b)
	if a1 ~= b1 then return a1 > b1 and 1 or -1 end
	if a2 ~= b2 then return a2 > b2 and 1 or -1 end
	if a3 ~= b3 then return a3 > b3 and 1 or -1 end
	return 0
end

local function parse_meta_db(src)
	if type(src) ~= "string" or #src < 10000 then
		return nil, "invalid size"
	end
	local fn, err = load(src, "x6_meta_db", "t", {})
	if fn == nil then
		return nil, tostring(err)
	end
	local ok, tbl = pcall(fn)
	if not ok then
		return nil, tostring(tbl)
	end
	if type(tbl) ~= "table" or type(tbl.heroes) ~= "table" or type(tbl.hero_idx) ~= "table" or type(tbl.items) ~= "table" then
		return nil, "invalid schema"
	end
	return tbl, nil
end

local function format_meta_status()
	local meta = use("features.meta_advisor").get_db_info()
	local dt = type(meta) == "table" and tostring(meta.max_date or "?") or "?"
	local cnt = type(meta) == "table" and tostring(meta.matches or "?") or "?"
	if is_ru() then
		return "База Meta: " .. dt .. " (" .. cnt .. ")"
	end
	return "Meta DB: " .. dt .. " (" .. cnt .. ")"
end

function M.init()
	local src = store.read_str(STORE_NS, "lua_src", "")
	if type(src) == "string" and #src > 10000 then
		local tbl, err = parse_meta_db(src)
		if tbl ~= nil then
			use("features.meta_advisor").set_db(tbl)
			log.info("meta db override loaded", { matches = tbl.meta and tbl.meta.matches or 0 })
		else
			log.info("meta db override invalid", { err = err })
		end
	end
end

function M.bind_script_label(w)
	if w == nil then return end
	ST.script_labels[#ST.script_labels + 1] = w
	set_label(w, (is_ru() and "Скрипт: v" or "Script: v") .. LOCAL_VER)
end

function M.bind_meta_label(w)
	if w == nil then return end
	ST.meta_labels[#ST.meta_labels + 1] = w
	set_label(w, format_meta_status())
end

function M.update_meta_db()
	if ST.meta_busy then return end
	if not HTTP or type(HTTP.Request) ~= "function" then
		set_meta_status(is_ru() and "HTTP API недоступен" or "HTTP API unavailable")
		return
	end
	ST.meta_busy = true
	set_meta_status(is_ru() and "Загрузка базы Meta..." or "Downloading Meta DB...")
	local ok_req = HTTP.Request("GET", META_DB_URL, { timeout = 25 }, function(res)
		ST.meta_busy = false
		local code = res and tonumber(res.code) or 0
		if res == nil or code ~= 200 or type(res.response) ~= "string" then
			local emsg = res and tostring(res.error_message or "") or ""
			local msg = (is_ru() and "Ошибка HTTP " or "HTTP error ") .. tostring(code)
			if emsg ~= "" then msg = msg .. ": " .. emsg end
			set_meta_status(msg)
			log.info("meta db update failed", { code = code, err = emsg })
			return
		end
		local tbl, err = parse_meta_db(res.response)
		if tbl == nil then
			set_meta_status((is_ru() and "Ошибка разбора: " or "Parse error: ") .. tostring(err))
			log.info("meta db parse failed", { err = err })
			return
		end
		store.write_str(STORE_NS, "lua_src", res.response)
		use("features.meta_advisor").set_db(tbl)
		set_meta_status((is_ru() and "Обновлено: " or "Updated: ") .. format_meta_status())
		log.info("meta db updated", { matches = tbl.meta and tbl.meta.matches or 0, max_date = tbl.meta and tbl.meta.max_date or "" })
	end)
	if not ok_req then
		ST.meta_busy = false
		set_meta_status(is_ru() and "Не удалось отправить запрос" or "Failed to send request")
	end
end

local function download_and_install(target_ver, url, is_fallback)
	set_script_status((is_ru() and "Загрузка v" or "Downloading v") .. target_ver .. "...")
	local ok_req = HTTP.Request("GET", url, { timeout = 30 }, function(res)
		local code = res and tonumber(res.code) or 0
		local body = res and res.response or nil
		if code ~= 200 and not is_fallback then
			download_and_install(target_ver, LATEST_DL_URL, true)
			return
		end
		ST.script_busy = false
		if res == nil or code ~= 200 or type(body) ~= "string" then
			local emsg = res and tostring(res.error_message or "") or ""
			local msg = (is_ru() and "Ошибка загрузки HTTP " or "Download HTTP error ") .. tostring(code)
			if emsg ~= "" then msg = msg .. ": " .. emsg end
			set_script_status(msg)
			log.info("script update download failed", { code = code, err = emsg, url = url })
			return
		end
		if #body < 100000 or body:find("Built automatically by tools/build.py", 1, true) == nil then
			set_script_status(is_ru() and "Файл обновления повреждён" or "Update file validation failed")
			log.info("script update validation failed", { len = #body })
			return
		end
		local fn, serr = load(body, "x6_script_upd", "t")
		if fn == nil then
			set_script_status((is_ru() and "Ошибка синтаксиса: " or "Syntax error: ") .. tostring(serr))
			log.info("script update syntax failed", { err = tostring(serr) })
			return
		end
		if type(io) ~= "table" or type(io.open) ~= "function" then
			set_script_status(is_ru() and "Запись файлов недоступна (io.open)" or "File write unavailable (io.open)")
			log.info("script update io unavailable")
			return
		end
		if not Engine or type(Engine.GetCheatDirectory) ~= "function" then
			set_script_status(is_ru() and "Папка Umbrella недоступна" or "Cheat directory unavailable")
			return
		end
		local dir = tostring(Engine.GetCheatDirectory() or ""):gsub("[/\\]+$", "")
		if dir == "" then
			set_script_status(is_ru() and "Пустая папка Umbrella" or "Empty cheat directory")
			return
		end
		local path = dir .. "\\scripts\\dota1x6_next.lua"
		local f, oerr = io.open(path, "wb")
		if f == nil then
			set_script_status((is_ru() and "Ошибка записи: " or "Write error: ") .. tostring(oerr))
			log.info("script update open failed", { path = path, err = tostring(oerr) })
			return
		end
		local wok, werr = f:write(body)
		f:close()
		if not wok then
			set_script_status((is_ru() and "Ошибка записи: " or "Write error: ") .. tostring(werr))
			log.info("script update write failed", { path = path, err = tostring(werr) })
			return
		end
		set_script_status((is_ru() and "Обновлено до v" or "Updated to v") .. target_ver .. (is_ru() and " - перезагрузка..." or " - reloading..."))
		log.info("script updated", { ver = target_ver, path = path, len = #body })
		if Engine.ReloadScriptSystem then
			Engine.ReloadScriptSystem()
		end
	end)
	if not ok_req then
		ST.script_busy = false
		set_script_status(is_ru() and "Не удалось отправить запрос" or "Failed to send request")
	end
end

function M.check_and_update_script()
	if ST.script_busy then return end
	if not HTTP or type(HTTP.Request) ~= "function" then
		set_script_status(is_ru() and "HTTP API недоступен" or "HTTP API unavailable")
		return
	end
	ST.script_busy = true
	set_script_status(is_ru() and "Проверка обновлений..." or "Checking for updates...")
	local ok_req = HTTP.Request("GET", MANIFEST_URL, { timeout = 15 }, function(res)
		local code = res and tonumber(res.code) or 0
		local body = res and res.response or nil
		if res == nil or code ~= 200 or type(body) ~= "string" then
			ST.script_busy = false
			local emsg = res and tostring(res.error_message or "") or ""
			local msg = (is_ru() and "Ошибка HTTP " or "HTTP error ") .. tostring(code)
			if emsg ~= "" then msg = msg .. ": " .. emsg end
			set_script_status(msg)
			log.info("script version check failed", { code = code, err = emsg })
			return
		end
		local ver = body:match('"version"%s*:%s*"([^"]+)"')
		local bld = body:match('"build"%s*:%s*(%d+)')
		if ver == nil or bld == nil then
			ST.script_busy = false
			set_script_status(is_ru() and "Не удалось прочитать версию" or "Failed to parse version")
			return
		end
		local remote_ver = ver .. "." .. bld
		local cmp = cmp_ver(remote_ver, LOCAL_VER)
		if cmp > 0 then
			ST.reinstall_until = 0
			download_and_install(remote_ver, RELEASE_DL_FMT:format(remote_ver), false)
			return
		end
		local now_t = os.clock()
		if ST.reinstall_until > now_t then
			ST.reinstall_until = 0
			download_and_install(remote_ver, RELEASE_DL_FMT:format(remote_ver), false)
			return
		end
		ST.reinstall_until = now_t + 10
		ST.script_busy = false
		if is_ru() then
			set_script_status("Актуальная (v" .. LOCAL_VER .. ") - ещё раз для переустановки")
		else
			set_script_status("Up to date (v" .. LOCAL_VER .. ") - click again to reinstall")
		end
	end)
	if not ok_req then
		ST.script_busy = false
		set_script_status(is_ru() and "Не удалось отправить запрос" or "Failed to send request")
	end
end

return M
