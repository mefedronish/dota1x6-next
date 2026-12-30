local h = dofile("src/core/humanizer.lua")
local checks = 0

local function check(value, name)
	assert(value, name)
	checks = checks + 1
end

check(not h.is_untagged(nil, 7), "missing order")
check(not h.is_untagged({}, 7), "missing action")
check(h.is_untagged({order = 1, player = 7}, 7), "local input")
check(h.is_untagged({order = 1, identifier = ""}, 7), "empty identifier")
check(not h.is_untagged({order = 1, player = 8}, 7), "foreign player")
check(not h.is_untagged({order = 1, identifier = "x6_next"}, 7), "own tag")
check(not h.is_untagged({order = 1, identifier = "other"}, 7), "another script")
check(h.outside_selection(3, {1, 2}), "explicit nonselected unit")
check(not h.outside_selection(2, {1, 2}), "second selected unit")
check(not h.outside_selection(1, {}), "empty selection is inconclusive")
check(not h.outside_selection(1, nil), "missing selection is inconclusive")
check(not h.dodger_exception(false, true, "x6_dodger"), "default pause for Dodger")
check(not h.dodger_exception(true, true, "x6_anti_init"), "no exception for anti-initiation")
check(not h.dodger_exception(true, true, nil), "no exception for priority alone")
check(not h.dodger_exception(true, false, "x6_dodger"), "urgent orders only")
check(h.dodger_exception(true, true, "x6_dodger"), "explicit emergency exception")
h.hold(1, "hero", 0)
check(not h.blocked(1, "hero", 0.1, 250, 750, true), "Dodger during manual movement")
check(h.blocked(1, "hero", 0.2, 250, 750), "Dodger preserves pause for combo")
h.hold(1, "hero", 1, nil, true)
check(h.blocked(1, "hero", 1.1, 250, 0, true), "Stop retains base pause")
check(h.blocked(1, "hero", 1.6, 250, 750, true), "Dodger respects extended Stop")
h.hold(1, "hero", 2, "ability")
check(h.blocked(1, "hero", 2.1, 250, 750, true), "Dodger respects manual cast")
h.hold(1, "hero", 3, nil, false, true)
check(h.blocked(1, "hero", 3.1, 250, 750, true), "Dodger respects queued input")
h.reset()

for _, enabled in ipairs({false, true}) do
	for mode = 0, 1 do
		local settings = {humanizer = enabled, humanizer_queue = mode}
		for _, cast in ipairs({false, true}) do
			local expected_normal = true
			local expected_urgent = mode == 0
			check(h.use_standard(settings, cast, false, false) == expected_normal, "standard queue selection normal")
			check(h.use_standard(settings, cast, true, false) == expected_urgent, "standard queue selection urgent")
			check(not h.use_standard(settings, cast, false, true), "explicit queue")
			check(not h.use_standard(settings, cast, true, true), "explicit queue urgent")
		end
	end
end
do
	local prev_entity = Entity
	Entity = { IsEntity = function() return false end, IsNPC = function() return false end }
	h.hold(1, "hero", 0, "ability")
	check(h.blocked(1, "hero", 0.19, 50, 750, false, 0.12), "ping window keeps manual cast protected")
	check(not h.blocked(1, "hero", 0.21, 50, 750, false, 0.12), "ping window expires")
	Entity = prev_entity
end
do
	local prev_entity, prev_ability, prev_npc = Entity, Ability, NPC
	local ready = true
	Entity = {
		IsEntity = function() return true end,
		IsNPC = function(v) return v == "hero" end,
		IsAbility = function(v) return v == "ab" end,
		IsAlive = function() return true end,
	}
	Ability = {
		GetOwner = function() return "hero" end,
		IsInAbilityPhase = function() return false end,
		IsReady = function() return ready end,
	}
	local running = true
	NPC = {
		IsChannellingAbility = function() return false end,
		IsRunning = function() return running end,
	}
	h.hold(1, "hero", 0, "ab", false, false, 1.0, "tgt")
	check(h.blocked(1, "hero", 0.5, 250, 750, false), "walk-to-cast blocks combo")
	check(not h.blocked(1, "hero", 0.5, 250, 750, true), "walk-to-cast allows dodger")
	check(h.blocked(1, "hero", 0.5, 250, 750, false), "dodger check preserves walk-to-cast")
	ready = false
	check(not h.blocked(1, "hero", 0.5, 250, 750, false), "walk-to-cast ends when ability not ready")
	ready, running = true, false
	h.hold(1, "hero", 0, "ab", false, false, 1.0, "tgt")
	check(h.blocked(1, "hero", 0.35, 250, 750, false), "walk-to-cast turn grace keeps combo blocked")
	check(h.blocked(1, "hero", 0.50, 250, 750, false), "walk-to-cast idle debounce starts")
	check(not h.blocked(1, "hero", 0.76, 250, 750, false), "walk-to-cast expires after idle debounce")
	Entity, Ability, NPC = prev_entity, prev_ability, prev_npc
end
h.reset()
check(not h.expired(1.149, 1), "staged action in time")
check(not h.expired(1.150, 1), "staged action on deadline")
check(h.expired(1.151, 1), "staged action expired")

h.hold(1, "hero", 0, nil, true)
check(h.blocked(1, "hero", 0.749, 250, 750), "stop lasts beyond regular pause")
check(not h.blocked(1, "hero", 0.750, 250, 750), "stop deadline")
h.hold(1, "hero", 1, nil, true)
check(h.blocked(1, "hero", 1.4, 500, 300), "stop cannot shorten regular pause")
check(not h.blocked(1, "hero", 1.5, 500, 300), "regular deadline after stop")
h.hold(1, "hero", 2, nil, true)
check(not h.blocked(1, "hero", 2.26, 250, 0), "stop extension disabled")
h.hold(1, "hero", 3, nil, true)
h.hold(1, "hero", 3.1, nil, false, true)
check(h.blocked(1, "hero", 3.4, 250, 750), "queued order keeps stop")
h.hold(1, "hero", 3.41, nil, false, false)
check(not h.blocked(1, "hero", 3.7, 250, 750), "direct order replaces stop")
h.hold(1, "hero", 4, nil, true)
h.hold(1, "hero", 4.5, nil, true)
check(h.blocked(1, "hero", 5.2, 250, 750), "second stop restarts the extension")
check(not h.blocked(1, "hero", 5.25, 250, 750), "second stop deadline")
h.hold(1, "hero", 6, nil, true)
check(not h.blocked(1, "hero", 0.1, 250, 750), "clock reset during stop")
h.reset()

h.hold(1, "hero", 0)
check(h.blocked(1, "hero", 0, 250), "first tick")
check(not h.blocked(2, "clone", 0.1, 250), "other unit")
check(not h.blocked(1, "replacement", 0.1, 250), "reused entity index")
check(h.blocked(1, "hero", 0.249, 250), "before deadline")
check(not h.blocked(1, "hero", 0.25, 250), "deadline")
h.hold(1, "hero", 2)
h.hold(1, "hero", 2.2)
check(h.blocked(1, "hero", 2.26, 250), "renewed pause")
check(not h.blocked(1, "hero", 2.46, 250), "renewed deadline")
h.hold(1, "hero", 5)
check(not h.blocked(1, "hero", 1, 250), "clock reset")

local function move(t, x, y)
	return h.coalesce(1, "hero", t, 120, 60, "move", nil, x, y)
end
local function attack(t, target, priority)
	return h.coalesce(1, "hero", t, 120, priority or 60, "attack", target)
end

check(not move(0, 0, 0), "first move")
check(move(0.08, 32, 0), "nearby move")
check(not move(0.12, 0, 0), "rejected move does not extend window")
check(not move(0.15, 25, 25), "new destination")
check(not attack(0.16, "a"), "change action")
check(attack(0.17, "a"), "repeated attack")
check(not attack(0.18, "b"), "different target")
check(not attack(0.19, "b", 80), "different priority")
h.clear_repeat(1)
check(not attack(0.20, "b", 80), "intervening cast")
h.hold(1, "hero", 0.21)
check(not h.blocked(1, "hero", 0.27, 50), "short pause expired")
check(not attack(0.27, "b", 80), "manual input clears repeat filter")
check(not h.coalesce(1, "hero", 0.28, 0, 80, "attack", "b"), "filter disabled")
check(not h.coalesce(2, "clone", 0.28, 120, 80, "attack", "b"), "independent repeat state")
h.hold(1, "hero", 0.3)
h.reset()
check(not h.blocked(1, "hero", 0.31, 250), "clear pause on reset")
check(not h.coalesce(2, "clone", 0.31, 120, 80, "attack", "b"), "clear repeats on reset")

h.reset()
h.start_check(nil)
check(not h.checking and not h.report.remaining, "cannot start outside a match")
check(h.report.last_line:find("no_match", 1, true), "log outside a match")
h.start_check(0, {debug=false, humanizer_queue=1, humanizer_pause_ms=250, humanizer_stop_ms=750, humanizer_repeat_ms=120})
check(h.report.last_line:find("[X6Humanizer]", 1, true) and h.report.last_line:find("start t=0", 1, true), "log starts without debug")
check(h.report.last_line:find("mode=1 pause_ms=250 stop_ms=750 repeat_ms=120", 1, true), "log settings")
check(h.checking and h.report.remaining == 15, "check starts at game time zero")
h.hold(1, "hero", 0.01, nil, true)
check(h.report.inputs == 1 and h.report.pauses == 0, "input alone is not a pause")
check(h.blocked(1, "hero", 0.3, 250, 750), "stop active during check")
check(h.report.pauses == 0, "query does not increment pauses")
h.note_pause(1)
h.note_pause(1)
check(h.report.pauses == 1, "only one pause per unit and order")
h.hold(2, "clone", 0.4)
h.note_pause(2)
check(h.report.inputs == 2 and h.report.pauses == 2, "independent unit pauses")
check(not move(1, 200, 200) and move(1.05, 201, 202), "repeated move in check")
check(h.report.repeats == 1, "count only filtered orders")
h.note_sent(2, "moves", false)
h.note_sent(2.1, "attacks", true)
h.note_sent(2.2, h.cast_category("item_blink"), true)
h.note_sent(2.3, h.cast_category("lina_dragon_slave"), nil)
h.note_sent(2.4, h.cast_category(nil), true)
check(h.report.moves == 1 and h.report.attacks == 1 and h.report.items == 1 and h.report.spells == 1 and h.report.other == 1, "dispatch breakdown")
check(not h.pack_result(h.report), "active report is not saved")
check(h.report.standard == 1 and h.report.unavailable and not h.report.seen, "standalone Lua has no Umbrella queue")
h.tick_check(5.1)
check(h.report.last_line:find("progress t=5", 1, true), "first checkpoint")
h.tick_check(10.2)
check(h.report.last_line:find("progress t=10", 1, true), "second checkpoint")
h.tick_check(14.99)
check(h.checking and h.report.remaining == 1, "last second")
h.tick_check(15)
check(not h.checking and h.report.remaining == 0, "check ends on deadline")
local finished = h.report.last_line
check(finished:find("moves=1 attacks=1 spells=1 items=1 other=1 ignored=0", 1, true), "log categories")
check(h.last == h.report and h.report.unsaved and finished:find("saved=0", 1, true), "no storage reported honestly")
local packed = h.pack_result(h.report)
local restored = h.unpack_result(packed)
check(restored and h.pack_result(restored) == packed and restored.unavailable and restored.remaining == 0, "round trip")
check(restored.inputs == 2 and restored.moves == 1 and restored.attacks == 1 and restored.items == 1 and restored.spells == 1, "restored counters")
check(not h.unpack_result(nil) and not h.unpack_result(""), "missing saved result")
check(not h.unpack_result(packed:sub(1, -3)), "truncated saved result")
check(not h.unpack_result(packed .. ",1"), "extra fields")
check(not h.unpack_result(packed:gsub("^v1", "v2")), "unknown version")
check(not h.unpack_result(packed:gsub(",", ",,")), "invalid delimiters")
check(not h.unpack_result(packed:gsub("^v1,2,2,", "v1,2,0,")), "invalid pause count")
restored.unavailable, restored.seen, restored.samples = false, true, 1
check(h.unpack_result(h.pack_result(restored)).seen, "queue observation restored")
check(finished:find("result t=15 inputs=2 stop_hold=1 pauses=2 standard=1 repeats=1 queue=unavailable samples=0", 1, true), "complete summary")
h.stop_check("reload")
check(h.report.last_line == finished, "preserve completed result")
h.note_standard(15.1)
h.hold(1, "hero", 15.2)
h.note_pause(1)
check(h.report.inputs == 2 and h.report.pauses == 2 and h.report.standard == 1, "results frozen")
h.start_check(15.25)
check(h.report.inputs == 0 and h.report.standard == 0 and h.report.repeats == 0, "rerun clears counters")
check(h.blocked(1, "hero", 15.3, 250), "rerun preserves existing manual control")
h.note_pause(1)
check(h.report.pauses == 0, "rerun ignores earlier inputs")
h.hold(1, "hero", 15.4)
local previous = h.report
h.start_check(15.5)
check(previous.last_line:find("interrupted=restart t=0 inputs=1", 1, true), "save previous run on restart")
h.note_pause(1)
check(h.report.pauses == 0, "restart during active check")
previous = h.report
h.reset("game_end")
check(previous.last_line:find("interrupted=game_end", 1, true), "save partial result before reset")
check(not h.checking and not h.report, "game reset stops check")
check(h.pack_result(h.last) == packed, "partial check preserves last completed report")
h.start_check(nil)
check(h.pack_result(h.last) == packed, "no match preserves last completed report")
print("Humanizer: " .. checks .. " checks passed")
