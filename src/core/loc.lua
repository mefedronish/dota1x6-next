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

if lang_widget and type(lang_widget.List) == "function" then
	local list = lang_widget:List()
	if type(list) == "table" then
		for i, name in ipairs(list) do
			local code = type(name) == "string" and name:match("%a+") or nil
			if code and dict[code] then
				lang_codes[i - 1] = code
			end
		end
	end
end

local function detect_lang(idx)
	if idx == nil and lang_widget and type(lang_widget.Get) == "function" then
		idx = lang_widget:Get()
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

local function apply_label(e)
	if type(e.w.ForceLocalization) == "function" then
		e.w:ForceLocalization(type(e.text) == "function" and e.text() or M.t(e.k))
	end
end

function M.label(widget, key, text)
	if widget == nil or key == nil then return end
	local entry = { w = widget, k = key, text = text }
	labels[#labels + 1] = entry
	apply_label(entry)
end

function M.tip(widget, key)
	if widget == nil or key == nil then return end
	tips[#tips + 1] = { w = widget, k = key }
	if type(widget.ToolTip) == "function" then
		widget:ToolTip(M.t(key))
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
		widget:Properties(format_bind(key, suffix), nil, is_toggle == true)
	end
end

function M.refresh(lang_idx)
	current_lang = detect_lang(lang_idx)
	for i = 1, #labels do
		apply_label(labels[i])
	end
	for i = 1, #tips do
		local e = tips[i]
		if type(e.w.ToolTip) == "function" then
			e.w:ToolTip(M.t(e.k))
		end
	end
	for i = 1, #combos do
		local e = combos[i]
		local cur = type(e.w.Get) == "function" and e.w:Get() or nil
		if type(e.w.Update) == "function" then
			e.w:Update(translate_items(e.keys), type(cur) == "number" and cur or 0)
		end
	end
	for i = 1, #bind_props do
		local e = bind_props[i]
		if type(e.w.Properties) == "function" then
			e.w:Properties(format_bind(e.k, e.suffix), nil, e.toggle)
		end
	end
end

if lang_widget then
	lang_widget:SetCallback(function(this)
		M.refresh(this:Get())
	end, true)
end

return M
