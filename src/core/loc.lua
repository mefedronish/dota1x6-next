local M = {}

local dict = {
	en = use("core.loc_en"),
	ru = use("core.loc_ru"),
}

local lang_widget = Menu.Find("SettingsHidden", "", "", "", "Main", "Language")
local lang_codes = {}
local current_lang = "en"
local labels = {}
local tips = {}
local combos = {}
local bind_props = {}

if lang_widget then
	local ok, list = pcall(lang_widget.List, lang_widget)
	if ok and type(list) == "table" then
		for i, name in ipairs(list) do
			local code = type(name) == "string" and name:match("%a+") or nil
			if code and dict[code] then
				lang_codes[i - 1] = code
			end
		end
	end
end

local function detect_lang(idx)
	if idx == nil and lang_widget then
		local ok, val = pcall(lang_widget.Get, lang_widget)
		if ok then idx = val end
	end
	return lang_codes[idx] or "en"
end

current_lang = detect_lang(nil)

function M.lang()
	return current_lang
end

function M.t(key)
	if type(key) ~= "string" then return tostring(key or "") end
	local tbl = dict[current_lang]
	if tbl and tbl[key] ~= nil then return tbl[key] end
	return dict.en[key] or key
end

function M.add(en_map, ru_map)
	if type(en_map) == "table" then
		for k, v in pairs(en_map) do dict.en[k] = v end
	end
	if type(ru_map) == "table" then
		for k, v in pairs(ru_map) do dict.ru[k] = v end
	end
end

function M.label(widget, key)
	if widget == nil or key == nil then return end
	labels[#labels + 1] = { w = widget, k = key }
	if type(widget.ForceLocalization) == "function" then
		pcall(widget.ForceLocalization, widget, M.t(key))
	end
end

function M.tip(widget, key)
	if widget == nil or key == nil then return end
	tips[#tips + 1] = { w = widget, k = key }
	if type(widget.ToolTip) == "function" then
		pcall(widget.ToolTip, widget, M.t(key))
	end
end

local function translate_items(keys)
	local out = {}
	for i = 1, #keys do
		out[i] = M.t(keys[i])
	end
	return out
end

function M.combo_items(keys)
	return translate_items(keys)
end

function M.combo(widget, keys)
	if widget == nil or type(keys) ~= "table" then return end
	combos[#combos + 1] = { w = widget, keys = keys }
end

local function format_bind(key, suffix)
	local base = M.t(key)
	if suffix ~= nil and suffix ~= "" then
		return base .. ": " .. suffix
	end
	return base
end

function M.bind_prop(widget, key, is_toggle, suffix)
	if widget == nil or key == nil then return end
	bind_props[#bind_props + 1] = { w = widget, k = key, toggle = is_toggle == true, suffix = suffix }
	if type(widget.Properties) == "function" then
		pcall(widget.Properties, widget, format_bind(key, suffix), nil, is_toggle == true)
	end
end

function M.refresh(lang_idx)
	current_lang = detect_lang(lang_idx)
	for i = 1, #labels do
		local e = labels[i]
		if type(e.w.ForceLocalization) == "function" then
			pcall(e.w.ForceLocalization, e.w, M.t(e.k))
		end
	end
	for i = 1, #tips do
		local e = tips[i]
		if type(e.w.ToolTip) == "function" then
			pcall(e.w.ToolTip, e.w, M.t(e.k))
		end
	end
	for i = 1, #combos do
		local e = combos[i]
		local ok, cur = pcall(e.w.Get, e.w)
		pcall(e.w.Update, e.w, translate_items(e.keys), ok and type(cur) == "number" and cur or 0)
	end
	for i = 1, #bind_props do
		local e = bind_props[i]
		if type(e.w.Properties) == "function" then
			pcall(e.w.Properties, e.w, format_bind(e.k, e.suffix), nil, e.toggle)
		end
	end
end

if lang_widget then
	lang_widget:SetCallback(function(this)
		M.refresh(this:Get())
	end, true)
end

return M
