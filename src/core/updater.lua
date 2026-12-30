local loc = use("core.loc")
local log = use("core.log")
local store = use("core.store")

local ok_json, JSON = pcall(require, "assets.JSON")
if not ok_json or type(JSON) ~= "table" then
	JSON = nil
end

local M = {}

local REPO = "mefedronish/dota1x6-next"
local RAW_MIRRORS = {
	"https://raw.githubusercontent.com/" .. REPO .. "/main/%s",
	"https://gcore.jsdelivr.net/gh/" .. REPO .. "@main/%s",
	"https://fastly.jsdelivr.net/gh/" .. REPO .. "@main/%s",
	"https://cdn.jsdelivr.net/gh/" .. REPO .. "@main/%s",
}
local MANIFEST_PATH = "src/manifest.json"
local META_DB_PATH = "src/features/meta_db.json"
local RELEASE_DL_FMT = "https://github.com/" .. REPO .. "/releases/download/v%s/dota1x6_next.lua"
local LATEST_DL_URL = "https://github.com/" .. REPO .. "/releases/latest/download/dota1x6_next.lua"
local LOCAL_VER = tostring(use("core.ver") or "0.4.61"):gsub("^v", "")
local STORE_NS = "meta_db_override"
local GIVE_UP_SEC = 60
local AUTO_CHECK_DELAY_SEC = 3.0
local AUTO_CHECK_INTERVAL_SEC = 1800

local ST = {
	script_labels = {},
	meta_labels = {},
	script_busy = false,
	meta_busy = false,
	script_seq = 0,
	meta_seq = 0,
	script_busy_since = 0,
	meta_busy_since = 0,
	reload_at = 0,
	reinstall_until = 0,
	script_path = nil,
	available_ver = nil,
	banner_status = nil,
	auto_checking = false,
	auto_check_since = 0,
	next_auto_check = 0,
}

local function is_ru()
	return loc.lang() == "ru"
end

local function set_label(w, text)
	if w ~= nil and type(w.ForceLocalization) == "function" then
		w:ForceLocalization(text)
	end
end

local function set_script_status(text, silent_banner)
	for i = 1, #ST.script_labels do
		set_label(ST.script_labels[i], text)
	end
	if not silent_banner and (ST.available_ver ~= nil or ST.script_busy or ST.reload_at > 0) then
		ST.banner_status = text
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

local function get_cheat_dir()
	if not Engine or type(Engine.GetCheatDirectory) ~= "function" then
		return ""
	end
	local raw = Engine.GetCheatDirectory()
	if type(raw) ~= "string" then
		return ""
	end
	return raw:gsub("[/\\]+$", "")
end

local function get_meta_cache_path()
	local dir = get_cheat_dir()
	if dir == "" then return nil end
	return dir .. "\\assets\\data\\x6_meta_db.json"
end

local function read_file(path)
	if type(path) ~= "string" or path == "" or type(io) ~= "table" or type(io.open) ~= "function" then
		return nil
	end
	local f = io.open(path, "rb")
	if f == nil then return nil end
	local data = f:read("a")
	f:close()
	if type(data) ~= "string" then return nil end
	return data
end

local function write_file(path, text)
	if type(path) ~= "string" or path == "" or type(io) ~= "table" or type(io.open) ~= "function" then
		return false, "io.open unavailable"
	end
	local f, oerr = io.open(path, "wb")
	if f == nil then
		return false, tostring(oerr)
	end
	local wok, werr = f:write(text)
	f:close()
	if not wok then
		return false, tostring(werr)
	end
	return true, nil
end

local function get_pathlib()
	local pl = (type(_G) == "table") and _G["pathlib"] or nil
	if type(pl) == "table" and type(pl.listdir) == "function" then
		return pl
	end
	local ok, mod = pcall(require, "pathlib")
	if ok and type(mod) == "table" and type(mod.listdir) == "function" then
		return mod
	end
	return nil
end

local function is_bundle_source(src)
	if type(src) ~= "string" then return false end
	return src:find("Built automatically by tools/build.py", 1, true) ~= nil
		and src:find('return use("main")', math.max(1, #src - 250), true) ~= nil
end

local function resolve_script_path()
	local fallback_bundle = nil
	local function check_candidate(p)
		if type(p) ~= "string" or p == "" then return nil end
		local src = read_file(p)
		if not is_bundle_source(src) then return nil end
		local ver = src:match('__cache%["core%.ver"%]%s*=%s*"v?([^"]+)"')
		if ver == LOCAL_VER then
			ST.script_path = p
			return p
		end
		if fallback_bundle == nil then
			fallback_bundle = p
		end
		return nil
	end

	if type(ST.script_path) == "string" then
		local cached = check_candidate(ST.script_path)
		if cached ~= nil then return cached, nil end
		ST.script_path = nil
	end

	local dir = get_cheat_dir():gsub("/", "\\")
	local scripts_dir = dir ~= "" and (dir .. "\\scripts") or ""

	if type(debug) == "table" and type(debug.getinfo) == "function" then
		local inf = debug.getinfo(1, "S")
		if type(inf) == "table" and type(inf.source) == "string" then
			local s = inf.source:match("^@?%s*(.+%.lua)%s*$")
			if s ~= nil then
				s = s:gsub("/", "\\")
				local hit = check_candidate(s)
				if hit ~= nil then return hit, nil end
				if scripts_dir ~= "" then
					hit = check_candidate(scripts_dir .. "\\" .. s)
					if hit ~= nil then return hit, nil end
					hit = check_candidate(dir .. "\\" .. s)
					if hit ~= nil then return hit, nil end
					local base = s:match("([^\\]+%.lua)$")
					if base ~= nil then
						hit = check_candidate(scripts_dir .. "\\" .. base)
						if hit ~= nil then return hit, nil end
					end
				end
			end
		end
	end

	if dir == "" then
		return nil, "no_cheat_dir"
	end

	local hit = check_candidate(scripts_dir .. "\\dota1x6_next.lua")
	if hit ~= nil then return hit, nil end

	local pl = get_pathlib()
	if pl ~= nil then
		local ok, entries = pcall(pl.listdir, scripts_dir)
		if ok and type(entries) == "table" then
			for i = 1, #entries do
				local raw_entry = entries[i]
				local entry = type(raw_entry) == "string" and raw_entry or (raw_entry ~= nil and tostring(raw_entry) or "")
				if entry:lower():sub(-4) == ".lua" then
					local full = entry:find("[:\\/]") and entry or (scripts_dir .. "\\" .. entry)
					hit = check_candidate(full)
					if hit ~= nil then return hit, nil end
				end
			end
		end
	end

	for i = 1, 20 do
		hit = check_candidate(scripts_dir .. "\\dota1x6_next (" .. i .. ").lua")
		if hit ~= nil then return hit, nil end
		hit = check_candidate(scripts_dir .. "\\dota1x6_next(" .. i .. ").lua")
		if hit ~= nil then return hit, nil end
	end

	if fallback_bundle ~= nil then
		return fallback_bundle, nil
	end
	return nil, "not_found"
end

local function rekey_int_map(m)
	if type(m) ~= "table" then return {} end
	local out = {}
	for k, v in pairs(m) do
		local ik = tonumber(k)
		if ik ~= nil then
			out[ik] = v
		end
	end
	return out
end

local function parse_meta_db(src)
	if JSON == nil then
		return nil, "JSON unavailable"
	end
	if type(src) ~= "string" or #src < 10000 then
		return nil, "invalid size"
	end
	local ok, tbl = pcall(JSON.decode, JSON, src)
	if not ok then
		return nil, tostring(tbl)
	end
	if type(tbl) ~= "table" or type(tbl.heroes) ~= "table" or type(tbl.hero_idx) ~= "table" or type(tbl.items) ~= "table" then
		return nil, "invalid schema"
	end
	for i = 1, #tbl.heroes do
		local h = tbl.heroes[i]
		if type(h) == "table" then
			h.vs = rekey_int_map(h.vs)
			if type(h.tal) == "table" then
				for j = 1, #h.tal do
					local t = h.tal[j]
					if type(t) == "table" then
						t.vs = rekey_int_map(t.vs)
						t.vit = rekey_int_map(t.vit)
					end
				end
			end
		end
	end
	return tbl, nil
end

local function parse_manifest_ver(body)
	if type(body) ~= "string" or #body < 10 then
		return nil, "invalid manifest"
	end
	local ver = body:match('"version"%s*:%s*"([^"]+)"')
	local bld = body:match('"build"%s*:%s*(%d+)')
	if ver == nil or bld == nil then
		return nil, "version parse failed"
	end
	return ver .. "." .. bld, nil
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

local function process_mirror_res(res, validate_fn, idx)
	local code = res and tonumber(res.code) or 0
	local raw = res and res.response or nil
	if res == nil or code ~= 200 or type(raw) ~= "string" then
		local emsg = res and tostring(res.error_message or "") or ""
		return false, nil, nil, "HTTP " .. tostring(code) .. (emsg ~= "" and (": " .. emsg) or "")
	end
	local body = raw:gsub("^\239\187\191", "")
	local val, verr = validate_fn(body)
	if val == nil then
		return false, nil, nil, tostring(verr or "validation failed")
	end
	store.write_int(STORE_NS, "mirror", idx)
	return true, body, val, nil
end

local function fetch_with_mirrors(rel_path, tag, timeout_s, start_idx, validate_fn, on_done)
	local total = #RAW_MIRRORS
	if total == 0 then
		on_done(false, nil, nil, "no mirrors")
		return
	end
	local start = tonumber(start_idx) or 1
	if start < 1 or start > total then start = 1 end
	local last_err = "request failed"

	local function attempt(k)
		if k >= total then
			on_done(false, nil, nil, last_err)
			return
		end
		local idx = ((start - 1 + k) % total) + 1
		local url = string.format(RAW_MIRRORS[idx], rel_path)
		local ok_req = HTTP.Request("GET", url, { timeout = timeout_s }, function(res)
			local cb_ok, ok_val, body, val, err = pcall(process_mirror_res, res, validate_fn, idx)
			if not cb_ok then
				last_err = tostring(ok_val)
				attempt(k + 1)
				return
			end
			if not ok_val then
				last_err = err
				attempt(k + 1)
				return
			end
			on_done(true, body, val, nil)
		end, tag)
		if ok_req == false then
			last_err = "send failed"
			attempt(k + 1)
		end
	end

	attempt(0)
end

function M.init()
	local old_json = store.read_str(STORE_NS, "json_src", "")
	if type(old_json) == "string" and old_json ~= "" then
		store.write_str(STORE_NS, "json_src", "")
	end
	local old_lua = store.read_str(STORE_NS, "lua_src", "")
	if type(old_lua) == "string" and old_lua ~= "" then
		store.write_str(STORE_NS, "lua_src", "")
	end
	local cache_path = get_meta_cache_path()
	if cache_path ~= nil then
		local src = read_file(cache_path)
		if type(src) == "string" and #src > 10000 then
			local tbl, err = parse_meta_db(src)
			if tbl ~= nil then
				use("features.meta_advisor").set_db(tbl)
				log.info("meta db cache loaded", { path = cache_path, matches = tbl.meta and tbl.meta.matches or 0 })
			else
				log.info("meta db cache invalid", { path = cache_path, err = err })
			end
		end
	end
	ST.next_auto_check = os.clock() + AUTO_CHECK_DELAY_SEC
end

function M.check_silent()
	if ST.auto_checking or ST.script_busy or ST.reload_at > 0 then return end
	if not HTTP or type(HTTP.Request) ~= "function" then return end
	ST.auto_checking = true
	ST.auto_check_since = os.clock()
	fetch_with_mirrors(MANIFEST_PATH, "x6_upd_auto", 15, 1, parse_manifest_ver, function(ok, _body, remote_ver, _err)
		ST.auto_checking = false
		ST.auto_check_since = 0
		if not ok or remote_ver == nil or ST.reload_at > 0 then return end
		if cmp_ver(remote_ver, LOCAL_VER) > 0 then
			if ST.available_ver ~= remote_ver then
				ST.available_ver = remote_ver
				ST.banner_status = nil
				set_script_status((is_ru() and "Доступно обновление: v" or "Update available: v") .. remote_ver, true)
				log.info("update available", { local_ver = LOCAL_VER, remote_ver = remote_ver })
			end
		else
			ST.available_ver = nil
			ST.banner_status = nil
		end
	end)
end

function M.get_update_info()
	return ST.available_ver, ST.script_busy, ST.reload_at > 0, ST.banner_status
end

function M.tick()
	local t = os.clock()
	if ST.reload_at == 0 and not ST.script_busy and not ST.meta_busy and not ST.auto_checking and (ST.next_auto_check == 0 or t < ST.next_auto_check) then
		return
	end
	if ST.reload_at > 0 and t >= ST.reload_at then
		ST.reload_at = 0
		if Engine and type(Engine.ReloadScriptSystem) == "function" then
			log.info("script reload requested", { version = LOCAL_VER })
			Engine.ReloadScriptSystem()
		end
		return
	end
	if ST.script_busy and ST.script_busy_since > 0 and (t - ST.script_busy_since) >= GIVE_UP_SEC then
		ST.script_busy = false
		ST.script_busy_since = 0
		set_script_status(is_ru() and "Таймаут запроса (повтори)" or "Request timeout (retry)")
		log.info("script update timeout watchdog reset")
	end
	if ST.meta_busy and ST.meta_busy_since > 0 and (t - ST.meta_busy_since) >= GIVE_UP_SEC then
		ST.meta_busy = false
		ST.meta_busy_since = 0
		set_meta_status(is_ru() and "Таймаут запроса (повтори)" or "Request timeout (retry)")
		log.info("meta db update timeout watchdog reset")
	end
	if ST.auto_checking and ST.auto_check_since > 0 and (t - ST.auto_check_since) >= GIVE_UP_SEC then
		ST.auto_checking = false
		ST.auto_check_since = 0
	end
	if ST.next_auto_check > 0 and t >= ST.next_auto_check and not ST.auto_checking and not ST.script_busy and ST.reload_at == 0 then
		ST.next_auto_check = t + AUTO_CHECK_INTERVAL_SEC
		M.check_silent()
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
	if ST.meta_busy or ST.reload_at > 0 then return end
	if not HTTP or type(HTTP.Request) ~= "function" then
		set_meta_status(is_ru() and "HTTP API недоступен" or "HTTP API unavailable")
		return
	end
	ST.meta_busy = true
	ST.meta_seq = ST.meta_seq + 1
	local seq = ST.meta_seq
	ST.meta_busy_since = os.clock()
	set_meta_status(is_ru() and "Загрузка базы Meta..." or "Downloading Meta DB...")
	local start_mirror = store.read_int(STORE_NS, "mirror", 1)
	fetch_with_mirrors(META_DB_PATH, "x6_upd_meta", 25, start_mirror, parse_meta_db, function(ok, body, tbl, err)
		if seq ~= ST.meta_seq or not ST.meta_busy or ST.reload_at > 0 then return end
		ST.meta_busy = false
		ST.meta_busy_since = 0
		if not ok or tbl == nil then
			set_meta_status((is_ru() and "Ошибка: " or "Error: ") .. tostring(err))
			log.info("meta db update failed", { err = tostring(err) })
			return
		end
		local cache_path = get_meta_cache_path()
		if cache_path ~= nil then
			local wok, werr = write_file(cache_path, body)
			if not wok then
				log.info("meta db cache write failed", { path = cache_path, err = tostring(werr) })
			end
		end
		use("features.meta_advisor").set_db(tbl)
		set_meta_status((is_ru() and "Обновлено: " or "Updated: ") .. format_meta_status())
		log.info("meta db updated", { matches = tbl.meta and tbl.meta.matches or 0, max_date = tbl.meta and tbl.meta.max_date or "" })
	end)
end

local function process_download_res(res, target_ver, url, is_fallback)
	local code = res and tonumber(res.code) or 0
	local body = res and res.response or nil
	if code ~= 200 and not is_fallback then
		return "fallback"
	end
	ST.script_busy = false
	ST.script_busy_since = 0
	if res == nil or code ~= 200 or type(body) ~= "string" then
		local emsg = res and tostring(res.error_message or "") or ""
		local msg = (is_ru() and "Ошибка загрузки HTTP " or "Download HTTP error ") .. tostring(code)
		if emsg ~= "" then msg = msg .. ": " .. emsg end
		set_script_status(msg)
		log.info("script update download failed", { code = code, err = emsg, url = url })
		return "done"
	end
	local tail_pos = math.max(1, #body - 250)
	if #body < 100000 or body:find("Built automatically by tools/build.py", 1, true) == nil or body:find('return use("main")', tail_pos, true) == nil then
		set_script_status(is_ru() and "Файл обновления повреждён" or "Update file validation failed")
		log.info("script update validation failed", { len = #body })
		return "done"
	end
	local dl_ver = body:match('__cache%["core%.ver"%]%s*=%s*"v?([^"]+)"')
	if dl_ver == nil or cmp_ver(dl_ver, target_ver) < 0 then
		set_script_status(is_ru() and ("Релиз v" .. target_ver .. " ещё не готов (на сервере v" .. tostring(dl_ver or "?") .. ")") or ("Release v" .. target_ver .. " not ready yet (got v" .. tostring(dl_ver or "?") .. ")"))
		log.info("script update version mismatch", { want = target_ver, got = tostring(dl_ver or "nil"), url = url })
		return "done"
	end
	if type(load) == "function" then
		local fn, serr = load(body, "x6_script_upd", "t")
		if fn == nil then
			set_script_status((is_ru() and "Ошибка синтаксиса: " or "Syntax error: ") .. tostring(serr))
			log.info("script update syntax failed", { err = tostring(serr) })
			return "done"
		end
	end
	if type(io) ~= "table" or type(io.open) ~= "function" then
		set_script_status(is_ru() and "Запись файлов недоступна (io.open)" or "File write unavailable (io.open)")
		log.info("script update io unavailable")
		return "done"
	end
	return "write", body, dl_ver
end

local function install_downloaded_body(res, target_ver, url, is_fallback)
	local st, body, dl_ver = process_download_res(res, target_ver, url, is_fallback)
	if st ~= "write" then return st end
	local path, path_err = resolve_script_path()
	if path == nil then
		log.info("script update path unresolved", { version = LOCAL_VER, reason = tostring(path_err), dir = get_cheat_dir() })
		if path_err == "no_cheat_dir" then
			set_script_status(is_ru() and "Папка Umbrella недоступна" or "Cheat directory unavailable")
		else
			set_script_status(is_ru() and "Файл скрипта не найден в scripts/" or "Script file not found in scripts/")
		end
		return "done"
	end
	local current = read_file(path)
	local old_ver = current and current:match('__cache%["core%.ver"%]%s*=%s*"v?([^"]+)"')
	if old_ver ~= LOCAL_VER or not current:find("Built automatically by tools/build.py", 1, true) then
		set_script_status(is_ru() and "Файл изменился, перезагрузите скрипт" or "File changed, reload the script")
		log.info("script update file mismatch", { version = LOCAL_VER, disk = tostring(old_ver) })
		return "done"
	end
	local tmp = path .. ".tmp"
	local wok, werr = write_file(tmp, body)
	if not wok then
		set_script_status((is_ru() and "Ошибка записи: " or "Write error: ") .. tostring(werr))
		log.info("script update tmp write failed", { path = tmp, err = tostring(werr) })
		return "done"
	end
	local previous = path .. ".previous"
	if read_file(tmp) ~= body or not os.rename(path, previous) then
		os.remove(tmp)
		set_script_status(is_ru() and "Не удалось подготовить замену" or "Could not stage replacement")
		log.info("script update staging failed", { version = LOCAL_VER })
		return "done"
	end
	local moved, merr = os.rename(tmp, path)
	if not moved then
		local restored = os.rename(previous, path)
		os.remove(tmp)
		if not restored then
			set_script_status(is_ru() and "Восстановите файл из .previous" or "Recover script from .previous")
		else
			set_script_status(is_ru() and "Возвращена предыдущая версия" or "Previous version restored")
		end
		log.info("script update failed", { restored = restored == true, err = tostring(merr) })
		return "done"
	end
	os.remove(previous)
	set_script_status((is_ru() and "Обновлено до v" or "Updated to v") .. target_ver .. (is_ru() and " - перезагрузка..." or " - reloading..."))
	log.info("script updated", { ver = dl_ver, previous = LOCAL_VER, len = #body })
	ST.meta_busy = false
	ST.reload_at = os.clock() + 1.0
	return "done"
end

local function download_and_install(target_ver, url, is_fallback, seq)
	set_script_status((is_ru() and "Загрузка v" or "Downloading v") .. target_ver .. "...")
	local ok_req = HTTP.Request("GET", url, { timeout = 30 }, function(res)
		if seq ~= ST.script_seq or not ST.script_busy or ST.reload_at > 0 then return end
		local cb_ok, cb_res = pcall(install_downloaded_body, res, target_ver, url, is_fallback)
		if not cb_ok then
			ST.script_busy = false
			ST.script_busy_since = 0
			set_script_status((is_ru() and "Ошибка: " or "Error: ") .. tostring(cb_res))
			log.info("script update callback error", { err = tostring(cb_res) })
			return
		end
		if cb_res == "fallback" then
			download_and_install(target_ver, LATEST_DL_URL, true, seq)
		end
	end, "x6_upd_script")
	if ok_req == false then
		ST.script_busy = false
		ST.script_busy_since = 0
		set_script_status(is_ru() and "Не удалось отправить запрос" or "Failed to send request")
	end
end

function M.check_and_update_script()
	if ST.script_busy or ST.reload_at > 0 then return end
	if not HTTP or type(HTTP.Request) ~= "function" then
		set_script_status(is_ru() and "HTTP API недоступен" or "HTTP API unavailable")
		return
	end
	ST.script_busy = true
	ST.script_seq = ST.script_seq + 1
	local seq = ST.script_seq
	ST.script_busy_since = os.clock()
	set_script_status(is_ru() and "Проверка обновлений..." or "Checking for updates...")
	fetch_with_mirrors(MANIFEST_PATH, "x6_upd_manifest", 15, 1, parse_manifest_ver, function(ok, _body, remote_ver, err)
		if seq ~= ST.script_seq or not ST.script_busy or ST.reload_at > 0 then return end
		if not ok or remote_ver == nil then
			ST.script_busy = false
			ST.script_busy_since = 0
			set_script_status((is_ru() and "Ошибка: " or "Error: ") .. tostring(err))
			log.info("script version check failed", { err = tostring(err) })
			return
		end
		local cmp = cmp_ver(remote_ver, LOCAL_VER)
		if cmp < 0 then
			ST.script_busy = false
			ST.script_busy_since = 0
			ST.reinstall_until = 0
			ST.available_ver = nil
			ST.banner_status = nil
			set_script_status((is_ru() and "Локальная версия новее: v" or "Local version is newer: v") .. LOCAL_VER)
			return
		end
		if cmp > 0 then
			ST.reinstall_until = 0
			ST.available_ver = remote_ver
			ST.banner_status = nil
			download_and_install(remote_ver, RELEASE_DL_FMT:format(remote_ver), false, seq)
			return
		end
		ST.available_ver = nil
		ST.banner_status = nil
		local now_t = os.clock()
		if ST.reinstall_until > now_t then
			ST.reinstall_until = 0
			download_and_install(remote_ver, RELEASE_DL_FMT:format(remote_ver), false, seq)
			return
		end
		ST.reinstall_until = now_t + 10
		ST.script_busy = false
		ST.script_busy_since = 0
		if is_ru() then
			set_script_status("Актуальная (v" .. LOCAL_VER .. ") - ещё раз для переустановки")
		else
			set_script_status("Up to date (v" .. LOCAL_VER .. ") - click again to reinstall")
		end
	end)
end

function M.install_update()
	if ST.script_busy or ST.reload_at > 0 then return end
	if ST.available_ver == nil then
		M.check_and_update_script()
		return
	end
	if not HTTP or type(HTTP.Request) ~= "function" then
		set_script_status(is_ru() and "HTTP API недоступен" or "HTTP API unavailable")
		return
	end
	ST.script_busy = true
	ST.script_seq = ST.script_seq + 1
	local seq = ST.script_seq
	ST.script_busy_since = os.clock()
	ST.reinstall_until = 0
	ST.banner_status = nil
	download_and_install(ST.available_ver, RELEASE_DL_FMT:format(ST.available_ver), false, seq)
end

return M
