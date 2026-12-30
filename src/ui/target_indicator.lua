local M = {}

local PARTICLE_PATH = "particles/ui_mouseactions/range_finder_tower_aoe.vpcf"
local ATTACH = Enum.ParticleAttachment.PATTACH_ABSORIGIN_FOLLOW
local ONE_VEC = Vector(1, 0, 0)
local SLOT_KEYS = { "main", "clone", "pve" }

local slots = {
	main = { p = nil, unit = nil, target = nil, seen = 0 },
	clone = { p = nil, unit = nil, target = nil, seen = 0 },
	pve = { p = nil, unit = nil, target = nil, seen = 0 },
}
local frame_id = 0
local active_count = 0

local function destroy_slot(s)
	if s.p ~= nil then
		Particle.Destroy(s.p)
		s.p = nil
		s.unit = nil
		s.target = nil
		if active_count > 0 then
			active_count = active_count - 1
		end
	end
end

local function update_slot(key, unit, target)
	if not unit or not target then return end
	local src = Entity.GetAbsOrigin(unit)
	local dst = Entity.GetAbsOrigin(target)
	if not src or not dst then return end
	local s = slots[key]
	if s.p == nil or s.unit ~= unit or s.target ~= target then
		destroy_slot(s)
		local p = Particle.Create(PARTICLE_PATH, ATTACH, target)
		if p == nil or p < 0 then return end
		s.p = p
		s.unit = unit
		s.target = target
		active_count = active_count + 1
		Particle.SetControlPoint(p, 2, src)
		Particle.SetControlPoint(p, 6, ONE_VEC)
		Particle.SetControlPoint(p, 7, dst)
	else
		Particle.SetControlPoint(s.p, 2, src)
		Particle.SetControlPoint(s.p, 7, dst)
	end
	s.seen = frame_id
end

function M.begin_frame()
	frame_id = frame_id + 1
end

function M.end_frame()
	if active_count == 0 then return end
	for i = 1, #SLOT_KEYS do
		local s = slots[SLOT_KEYS[i]]
		if s.p ~= nil and s.seen ~= frame_id then
			destroy_slot(s)
		end
	end
end

function M.draw(unit, target, role, pve, shared_clone)
	if pve then
		update_slot("pve", unit, target)
	elseif role == "Clone" then
		update_slot("clone", unit, target)
	else
		update_slot("main", unit, target)
		if shared_clone ~= nil and Entity.IsEntity(shared_clone) and Entity.IsAlive(shared_clone) then
			update_slot("clone", shared_clone, target)
		end
	end
end

function M.reset()
	if active_count == 0 then return end
	for i = 1, #SLOT_KEYS do
		destroy_slot(slots[SLOT_KEYS[i]])
	end
	active_count = 0
end

return M
