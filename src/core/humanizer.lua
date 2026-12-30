local M = {}
local states = {}
local report, refresh, store, serial = nil, nil, nil, 0
local fields = { "inputs", "stops", "pauses", "standard", "repeats", "samples", "moves", "attacks", "spells", "items", "other", "ignored" }

function M.pack_result(r)
	if not r or r.remaining ~= 0 then return end
	local parts = { "v1", r.unavailable and "2" or r.seen and "1" or "0" }
	for i = 1, #fields do parts[i + 2] = tostring(r[fields[i]]) end
	return table.concat(parts, ",")
end

function M.unpack_result(raw)
	if type(raw) ~= "string" or #raw > 180 or not raw:match("^v1,[012],%d") then return end
	local r = { remaining = 0, seen = raw:sub(4,4) == "1", unavailable = raw:sub(4,4) == "2" }
	local n = 0
	for value in raw:sub(6):gmatch("%d+") do
		n = n + 1
		if not fields[n] or #value > 9 then return end
		r[fields[n]] = tonumber(value)
	end
	if n ~= #fields or M.pack_result(r) ~= raw or r.pauses > r.inputs or r.stops > r.inputs
		or r.samples > 24 or r.samples > r.standard or (r.seen and r.samples == 0) then return end
	return r
end

local function save_result(raw)
	if not store then return false end
	store.write_str("humanizer", "last_check", raw)
	return store.read_str("humanizer", "last_check", "") == raw
end

function M.bind_check(fn, storage)
	refresh, store = fn, storage
	if store and not M.last then
		local ok, raw = pcall(store.read_str, "humanizer", "last_check", "")
		if ok then M.last = M.unpack_result(raw) end
	end
end

local function write_check(event)
	local r = report
	local queue = r.unavailable and "unavailable" or r.seen and "seen" or r.samples > 0 and "empty" or "not_sampled"
	r.last_line = string.format("[X6Humanizer] #%d %s t=%d inputs=%d stop_hold=%d pauses=%d standard=%d repeats=%d queue=%s samples=%d%s",
		serial, event, 15 - (r.remaining or 15), r.inputs, r.stops, r.pauses, r.standard, r.repeats, queue, r.samples, r.settings)
	r.last_line = r.last_line .. string.format(" moves=%d attacks=%d spells=%d items=%d other=%d ignored=%d",
		r.moves, r.attacks, r.spells, r.items, r.other, r.ignored)
	if r.remaining == 0 then r.last_line = r.last_line .. (r.unsaved and " saved=0" or " saved=1") end
	if Log and Log.Write then Log.Write(r.last_line) end
end

function M.stop_check(reason)
	if not M.checking then return end
	M.checking = false
	write_check("interrupted=" .. (reason or "reset"))
end

function M.start_check(now, core)
	M.stop_check("restart")
	serial = serial + 1
	report = {
		finish = now and now + 15, remaining = now and 15,
		inputs = 0, stops = 0, pauses = 0, repeats = 0, standard = 0, samples = 0,
		moves = 0, attacks = 0, spells = 0, items = 0, other = 0, ignored = 0,
		settings = core and string.format(" mode=%d pause_ms=%d stop_ms=%d repeat_ms=%d dodger=%d",
			core.humanizer_queue, core.humanizer_pause_ms, core.humanizer_stop_ms, core.humanizer_repeat_ms,
			core.humanizer_allow_dodger and 1 or 0) or "",
	}
	M.report, M.checking = report, now ~= nil
	write_check(now and "start" or "no_match")
	if refresh then refresh() end
end

function M.tick_check(now)
	if not M.checking then return end
	local remaining = math.max(0, math.ceil(report.finish - now))
	if remaining == report.remaining then return end
	local previous = report.remaining
	report.remaining = remaining
	M.checking = remaining > 0
	if not M.checking then
		local ok, saved = pcall(save_result, M.pack_result(report))
		report.unsaved = not (ok and saved)
		M.last = report
		write_check("result")
	elseif (previous > 10 and remaining <= 10) or (previous > 5 and remaining <= 5) then
		write_check("progress")
	end
	if refresh then refresh() end
end

function M.cast_category(name)
	if not name or name == "" then return "other" end
	return name:sub(1, 5) == "item_" and "items" or "spells"
end

function M.note_sent(now, category, fast)
	if not M.checking then return end
	report[category] = report[category] + 1
	if fast == false then M.note_standard(now) end
end

function M.note_standard(now)
	if not M.checking then return end
	report.standard = report.standard + 1
	if report.seen or report.unavailable or report.samples >= 24 or report.sample_at == now then return end
	if type(Humanizer) ~= "table" or type(Humanizer.GetOrderQueue) ~= "function" then
		report.unavailable = true
		return
	end
	report.sample_at = now
	local ok, list = pcall(Humanizer.GetOrderQueue)
	if not ok or (list ~= nil and type(list) ~= "table") then
		report.unavailable = true
		return
	end
	report.samples = report.samples + 1
	report.seen = list ~= nil and next(list) ~= nil
end

function M.note_pause(key)
	local s = states[key]
	if M.checking and s and s.check_id == serial then
		s.check_id = nil
		report.pauses = report.pauses + 1
	end
end

local function state_for(key, unit)
	local s = states[key]
	if s == nil or s.unit ~= unit then
		s = { unit = unit }
		states[key] = s
	end
	return s
end

function M.reset(reason)
	M.stop_check(reason)
	states = {}
	if report then
		report, M.report, M.checking = nil, nil, false
		if refresh then refresh() end
	end
end

function M.is_untagged(data, player)
	return data ~= nil and data.order ~= nil
		and (data.identifier == nil or data.identifier == "")
		and (data.player == nil or data.player == player)
end

function M.use_standard(core, is_cast, urgent, queued)
	if not core.humanizer or urgent or queued then return false end
	return core.humanizer_queue == 2 or (core.humanizer_queue == 1 and not is_cast)
end

function M.expired(now, fire_at)
	return now > fire_at + 0.15
end

function M.hold(key, unit, now, ability, stop, queued)
	local s = state_for(key, unit)
	local append = queued and s.manual_at and now >= s.manual_at
	if M.checking then
		report.inputs = report.inputs + 1
		if stop then report.stops = report.stops + 1 end
		s.check_id = serial
	end
	if not append then s.ability, s.next_ability = ability, nil
	elseif ability then s.next_ability = ability end
	s.stop_at = stop and now or (append and s.stop_at or nil)
	s.manual_at, s.queued = now, queued
	s.sent_at, s.target = nil, nil
end

local function in_phase(ability, unit)
	return ability and Entity.IsEntity(ability) and Entity.IsAbility(ability)
		and Ability.GetOwner(ability) == unit and Ability.IsInAbilityPhase(ability)
end

function M.dodger_exception(enabled, urgent, id)
	return enabled == true and urgent and id == "x6_dodger"
end

function M.blocked(key, unit, now, pause_ms, stop_ms, allow_dodger)
	local s = states[key]
	if not s or s.unit ~= unit or not s.manual_at then return false end
	if now >= s.manual_at then
		if now < s.manual_at + pause_ms * 0.001 then
			if allow_dodger and not (s.stop_at or s.ability or s.queued) then return false end
			return true
		end
		if s.stop_at and stop_ms and now < s.stop_at + stop_ms * 0.001 then return true end
		if (s.ability or s.queued) and Entity.IsEntity(unit) and Entity.IsNPC(unit) then
			if NPC.IsChannellingAbility(unit) then return true end
			if in_phase(s.ability, unit) or in_phase(s.next_ability, unit) then return true end
		end
	end
	s.manual_at, s.ability, s.next_ability, s.stop_at, s.queued, s.check_id = nil, nil, nil, nil, nil, nil
	return false
end

function M.clear_repeat(key)
	local s = states[key]
	if s then s.sent_at, s.target = nil, nil end
end

function M.coalesce(key, unit, now, window_ms, priority, kind, target, x, y)
	local s = state_for(key, unit)
	if s.sent_at and now >= s.sent_at and now < s.sent_at + window_ms * 0.001
		and s.priority == priority and s.kind == kind and s.target == target then
		local same = target ~= nil
		if not same then
			local dx, dy = x - s.x, y - s.y
			same = dx * dx + dy * dy <= 32 * 32
		end
		if same then
			if M.checking then report.repeats = report.repeats + 1 end
			return true
		end
	end
	s.sent_at, s.priority, s.kind = now, priority, kind
	s.target, s.x, s.y = target, x, y
	return false
end

local function is_action(o)
	local O = Enum.UnitOrder
	return o == O.DOTA_UNIT_ORDER_MOVE_TO_POSITION or o == O.DOTA_UNIT_ORDER_MOVE_TO_TARGET
		or o == O.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION or o == O.DOTA_UNIT_ORDER_MOVE_RELATIVE
		or o == O.DOTA_UNIT_ORDER_ATTACK_MOVE or o == O.DOTA_UNIT_ORDER_ATTACK_TARGET
		or o == O.DOTA_UNIT_ORDER_STOP or o == O.DOTA_UNIT_ORDER_HOLD_POSITION
		or o == O.DOTA_UNIT_ORDER_PATROL or o == O.DOTA_UNIT_ORDER_PICKUP_ITEM
		or o == O.DOTA_UNIT_ORDER_DROP_ITEM or o == O.DOTA_UNIT_ORDER_GIVE_ITEM
		or o == O.DOTA_UNIT_ORDER_PICKUP_RUNE or o == O.DOTA_UNIT_ORDER_CAST_POSITION
		or o == O.DOTA_UNIT_ORDER_CAST_TARGET or o == O.DOTA_UNIT_ORDER_CAST_TARGET_TREE
		or o == O.DOTA_UNIT_ORDER_CAST_NO_TARGET or o == O.DOTA_UNIT_ORDER_CAST_TOGGLE
		or o == O.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION or o == O.DOTA_UNIT_ORDER_VECTOR_TARGET_CANCELED
end

function M.outside_selection(unit, selected)
	if not unit or not selected or #selected == 0 then return false end
	for i = 1, #selected do
		if selected[i] == unit then return false end
	end
	return true
end

local function take_control(unit, ctx, data, cancel)
	if unit == nil or not Entity.IsEntity(unit) or not Entity.IsNPC(unit) then return end
	local key = Entity.GetIndex(unit)
	local stop = data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_STOP or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION
	M.hold(key, unit, ctx.now, data.ability, stop, data.queue == true)
	cancel(key, unit)
end

function M.on_order(data, ctx, cancel)
	if not ctx.in_game or not ctx.me or not M.is_untagged(data, ctx.me_player) or not is_action(data.order) then return end
	local issuer, I = data.orderIssuer, Enum.PlayerOrderIssuer
	if issuer == I.DOTA_ORDER_ISSUER_HERO_ONLY then
		take_control(ctx.me, ctx, data, cancel)
	elseif issuer == I.DOTA_ORDER_ISSUER_SELECTED_UNITS and ctx.me_player then
		local selected = Player.GetSelectedUnits(ctx.me_player)
		if selected and #selected > 0 then
			for i = 1, #selected do take_control(selected[i], ctx, data, cancel) end
		else
			take_control(data.npc, ctx, data, cancel)
		end
	elseif data.npc then
		if issuer == I.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY and ctx.me_player
			and data.order ~= Enum.UnitOrder.DOTA_UNIT_ORDER_STOP and data.order ~= Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION
			and M.outside_selection(data.npc, Player.GetSelectedUnits(ctx.me_player)) then
			if M.checking then report.ignored = report.ignored + 1 end
			return
		end
		take_control(data.npc, ctx, data, cancel)
	elseif ctx.me_player and issuer ~= I.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY then
		local selected = Player.GetSelectedUnits(ctx.me_player)
		if selected then take_control(selected[1], ctx, data, cancel) end
	end
end

return M
