local M = {}

local ROOT_KEY = "dota1x6_next"
local root_branch = nil
local branches = {}

local function open_branch(parent, key)
	if parent == nil then return nil end
	if parent[key] == nil then
		parent[key] = {}
	end
	local b = parent[key]
	if type(b) ~= "userdata" or type(b.to_table) ~= "function" then
		return nil
	end
	return b
end

local function get_branch(ns)
	local b = branches[ns]
	if b ~= nil then return b end
	if type(db) ~= "userdata" then return nil end
	if root_branch == nil then
		root_branch = open_branch(db, ROOT_KEY)
	end
	if root_branch == nil then return nil end
	b = open_branch(root_branch, ns)
	if b ~= nil then
		branches[ns] = b
	end
	return b
end

function M.read_int(ns, key, def)
	local b = get_branch(ns)
	if b == nil then return def end
	local v = b[key]
	if type(v) == "number" then
		return math.floor(v)
	end
	if v == nil and type(db) == "userdata" then
		local old = db[ns .. "." .. key]
		if type(old) == "number" then
			local iv = math.floor(old)
			b[key] = iv
			return iv
		end
	end
	return def
end

function M.write_int(ns, key, val)
	local b = get_branch(ns)
	if b == nil or type(val) ~= "number" then return end
	local iv = math.floor(val)
	if b[key] ~= iv then
		b[key] = iv
	end
end

function M.read_str(ns, key, def)
	local b = get_branch(ns)
	if b == nil then return def end
	local v = b[key]
	if type(v) == "string" then
		return v
	end
	if v == nil and type(db) == "userdata" then
		local old = db[ns .. "." .. key]
		if type(old) == "string" then
			b[key] = old
			return old
		end
	end
	return def
end

function M.write_str(ns, key, val)
	local b = get_branch(ns)
	if b == nil or type(val) ~= "string" then return end
	if b[key] ~= val then
		b[key] = val
	end
end

return M
