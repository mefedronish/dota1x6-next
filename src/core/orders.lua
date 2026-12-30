local ctx = use("core.ctx")
local log = use("core.log")
local core = use("core.cfg").v.core
local humanizer = use("core.humanizer")

local M = {
	PRIO = {
		DODGE = 100,
		CHAIN = 80,
		COMBO = 60,
		UTILITY = 40,
		FARM = 20,
	},
}

local locks = {}
local observer = nil
local cast_pos_hook = nil
local pre_cast = nil
local waiting_click = nil
local pending_vec = nil
local pending_casts = {}
local last_cast = {}
local next_invalid = 0
local last_hero, last_tick, next_human_log

local function unit_key(unit)
	if unit == nil then return 0 end
	return Entity.GetIndex(unit)
end

local function report_skip(key, reason)
	if not core.debug or (next_human_log and ctx.now < next_human_log) then return end
	next_human_log = ctx.now + 1
	log.info("humanizer 1x6", { unit = key, reason = reason })
end

local function cancel_staged(key, unit)
	local pc = pending_casts[key]
	if pc and pc.unit == unit then
		pending_casts[key] = nil
		if humanizer.checking then humanizer.note_pause(key) end
		report_skip(key, "cancel staged cast")
	end
	if pending_vec and pending_vec.unit == unit then
		pending_vec = nil
		if humanizer.checking then humanizer.note_pause(key) end
		report_skip(key, "cancel vector cast")
	end
end

function M.on_manual_order(data)
	if core.humanizer then humanizer.on_order(data, ctx, cancel_staged) end
end

local function repeated(unit, prio, queue, kind, target, pos)
	local key = unit_key(unit)
	local O = Enum.UnitOrder
	local targeted = (kind == O.DOTA_UNIT_ORDER_ATTACK_TARGET or kind == O.DOTA_UNIT_ORDER_MOVE_TO_TARGET) and target ~= nil
	local move = pos and (kind == O.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == O.DOTA_UNIT_ORDER_ATTACK_MOVE)
	if queue or prio >= M.PRIO.DODGE or core.humanizer_repeat_ms <= 0 or not (targeted or move) then
		humanizer.clear_repeat(key)
		return false
	end
	local skip = humanizer.coalesce(key, unit, ctx.now, core.humanizer_repeat_ms, prio, kind,
		targeted and target or nil, move and pos.x, move and pos.y)
	if skip then report_skip(key, "repeat") end
	return skip
end

local function fast_order(prio, queue, cast)
	return not humanizer.use_standard(core, cast, prio >= M.PRIO.CHAIN, queue == true)
end

local function fast_prepared(prio, queue, kind)
	local O = Enum.UnitOrder
	if kind == O.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == O.DOTA_UNIT_ORDER_MOVE_TO_TARGET
		or kind == O.DOTA_UNIT_ORDER_ATTACK_TARGET or kind == O.DOTA_UNIT_ORDER_ATTACK_MOVE then
		return fast_order(prio, queue, false)
	end
	if kind == O.DOTA_UNIT_ORDER_CAST_POSITION or kind == O.DOTA_UNIT_ORDER_CAST_NO_TARGET
		or kind == O.DOTA_UNIT_ORDER_CAST_TARGET or kind == O.DOTA_UNIT_ORDER_CAST_TARGET_TREE
		or kind == O.DOTA_UNIT_ORDER_CAST_TOGGLE or kind == O.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO then
		return fast_order(prio, queue, true)
	end
	return true
end

local function sent_category(kind, ability)
	local O = Enum.UnitOrder
	if kind == O.DOTA_UNIT_ORDER_ATTACK_TARGET or kind == O.DOTA_UNIT_ORDER_ATTACK_MOVE then return "attacks" end
	if kind == O.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == O.DOTA_UNIT_ORDER_MOVE_TO_TARGET
		or kind == O.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION or kind == O.DOTA_UNIT_ORDER_MOVE_RELATIVE
		or kind == O.DOTA_UNIT_ORDER_PATROL then return "moves" end
	if ability and Entity.IsEntity(ability) and Entity.IsAbility(ability) then
		return humanizer.cast_category(Ability.GetName(ability))
	end
	return "other"
end

local function notify(unit, kind, ability, target, id, fast)
	if humanizer.checking then humanizer.note_sent(ctx.now, sent_category(kind, ability), fast) end
	if unit ~= nil and ability ~= nil then
		local k = unit_key(unit)
		local lc = last_cast[k]
		if lc == nil then
			lc = { unit = unit, t = ctx.now, ab = ability }
			last_cast[k] = lc
		else
			lc.unit, lc.t = unit, ctx.now
			lc.ab = ability
		end
	end
	if observer ~= nil then
		observer(unit, kind, ability, target, id)
	end
end

local function notify_cast_pos(unit, order_type, ability, pos)
	if cast_pos_hook ~= nil
		and order_type == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION
		and ability ~= nil
		and pos ~= nil then
		cast_pos_hook(unit, ability, pos)
	end
end

local function clone_cast_ok(unit, ab, kind, target, tag)
	if unit == ctx.me or ctx.me_name ~= "npc_dota_hero_arc_warden" or not Entity.IsHero(unit) then
		return true
	end
	if not Entity.IsAbility(ab) or Ability.GetOwner(ab) ~= unit then
		return false
	end
	local beh = Ability.GetBehavior(ab, false) or 0
	local B, O = Enum.AbilityBehavior, Enum.UnitOrder
	local aname = Ability.GetName(ab)
	local is_leg_flux = (aname == "arc_warden_flux_custom")
		and (((beh & B.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0)
			or (ctx.me ~= nil and NPC.HasModifier(ctx.me, "modifier_arc_warden_flux_7"))
			or NPC.HasModifier(unit, "modifier_arc_warden_flux_7"))
	local valid = true
	if kind == O.DOTA_UNIT_ORDER_CAST_TARGET then
		if not target or not Entity.IsEntity(target) or not Entity.IsAlive(target) or Entity.IsDormant(target) then
			return false
		end
		local friendly = Entity.IsSameTeam(unit, target)
		if is_leg_flux then
			valid = friendly and Entity.IsHero(target) and not NPC.HasModifier(target, "modifier_arc_warden_flux_custom_legendary")
		else
			local team = Ability.GetTargetTeam(ab, false) or 0
			local types = Ability.GetTargetType(ab, false) or 0
			local mask = friendly and Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_FRIENDLY or Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_ENEMY
			local target_type = Entity.IsHero(target) and Enum.TargetType.DOTA_UNIT_TARGET_HERO or Enum.TargetType.DOTA_UNIT_TARGET_CREEP
			if target == unit then
				target_type = target_type | Enum.TargetType.DOTA_UNIT_TARGET_SELF
			end
			valid = (beh & B.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0
				and (team == 0 or (team & mask) ~= 0)
				and (types == 0 or (types & target_type) ~= 0)
		end
	elseif kind == O.DOTA_UNIT_ORDER_CAST_POSITION then
		valid = (beh & B.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0 or is_leg_flux
	elseif kind == O.DOTA_UNIT_ORDER_CAST_NO_TARGET then
		valid = (beh & B.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0
	end
	if not valid and ctx.now >= next_invalid then
		next_invalid = ctx.now + 1.0
		log.info("clone cast rejected", {
			ability = aname,
			order = kind,
			tag = tag,
			behavior = beh,
			target = target and NPC.GetUnitName(target) or nil,
		})
	end
	return valid
end

local function exec_pending_cast(pc, t)
	if pc.unit == nil or not Entity.IsEntity(pc.unit) or not Entity.IsAlive(pc.unit) or pc.ability == nil or not Entity.IsAbility(pc.ability) then
		return
	end
	if pc.target ~= nil then
		if not Entity.IsEntity(pc.target) then return end
		if pc.order_type ~= Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET_TREE and not Entity.IsAlive(pc.target) then
			return
		end
	end
	local tag = pc.id or "x6_next"
	local fast = pc.use_prepare and fast_prepared(pc.prio, pc.queue, pc.order_type) or fast_order(pc.prio, pc.queue, true)
	if pc.use_prepare then
		if not clone_cast_ok(pc.unit, pc.ability, pc.order_type, pc.target, tag) then return end
		if pc.player == nil then return end
		Player.PrepareUnitOrders(
			pc.player,
			pc.order_type,
			pc.target,
			pc.pos or Vector(0, 0, 0),
			pc.ability,
			Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
			pc.unit,
			pc.queue == true,
			false,
			false,
			fast,
			tag,
			true
		)
	elseif pc.order_type == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET then
		Ability.CastNoTarget(pc.ability, pc.queue == true, false, fast, tag)
	elseif pc.order_type == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET then
		Ability.CastTarget(pc.ability, pc.target, pc.queue == true, false, fast, tag)
	elseif pc.order_type == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION then
		Ability.CastPosition(pc.ability, pc.pos, pc.queue == true, false, fast, tag, true)
	else
		return
	end
	M.mark(pc.unit, pc.prio, t, pc.lock_dur, false)
	notify(pc.unit, pc.order_type, pc.ability, pc.target, pc.id, fast)
	notify_cast_pos(pc.unit, pc.order_type, pc.ability, pc.pos)
end

function M.tick(now)
	local t = now or ctx.now
	if last_hero ~= ctx.me then M.reset("hero_changed")
	elseif last_tick and t < last_tick then M.reset("clock_reset") end
	last_hero, last_tick = ctx.me, t
	if not ctx.in_game or not ctx.me then return end
	if humanizer.checking then humanizer.tick_check(t) end
	for k, pc in pairs(pending_casts) do
		local expired = humanizer.expired(t, pc.fire_at)
		if core.humanizer and expired then
			pending_casts[k] = nil
			report_skip(k, "expired staged cast")
		elseif t >= pc.fire_at and (expired or not waiting_click or not Entity.IsEntity(pc.unit) or not waiting_click(pc.unit)) then
			pending_casts[k] = nil
			exec_pending_cast(pc, t)
		end
	end
	if pending_vec == nil then return end
	if t < pending_vec.fire_at then return end
	local pv = pending_vec
	pending_vec = nil
	if core.humanizer and humanizer.expired(t, pv.fire_at) then
		report_skip(pv.key, "expired vector cast")
		return
	end
	if pv.target and (not Entity.IsEntity(pv.target)
		or (pv.order_type ~= Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET_TREE and not Entity.IsAlive(pv.target))) then return end
	if pv.unit ~= nil and Entity.IsEntity(pv.unit) and Entity.IsAlive(pv.unit) and pv.ability ~= nil and Entity.IsAbility(pv.ability) and pv.player ~= nil then
		Player.PrepareUnitOrders(pv.player, pv.order_type, pv.target, pv.pos, pv.ability, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, pv.unit, pv.queue, false, false, true, pv.tag, false)
		M.mark(pv.unit, pv.prio, t, pv.lock_dur, false)
		notify(pv.unit, pv.order_type, pv.ability, pv.target, pv.tag)
		notify_cast_pos(pv.unit, pv.order_type, pv.ability, pv.pos)
	end
end

function M.set_observer(fn)
	observer = type(fn) == "function" and fn or nil
end

function M.set_cast_pos_hook(fn)
	cast_pos_hook = type(fn) == "function" and fn or nil
end

function M.set_pre_cast(fn, pending_fn)
	waiting_click = type(pending_fn) == "function" and pending_fn or nil
	pre_cast = type(fn) == "function" and fn or nil
end

function M.cancel_pending_cast(unit)
	if unit == nil then return false end
	local k = unit_key(unit)
	if not pending_casts[k] or pending_casts[k].unit ~= unit then return false end
	pending_casts[k] = nil
	return true
end

function M.has_pending(unit)
	if unit == nil then return false end
	local pc = pending_casts[unit_key(unit)]
	return pc ~= nil and pc.unit == unit
end

function M.has_pending_vec()
	return pending_vec ~= nil
end

function M.get_last_cast(unit)
	if unit == nil then return 0, nil end
	local lc = last_cast[unit_key(unit)]
	if lc == nil or lc.unit ~= unit then return 0, nil end
	return lc.t, lc.ab
end

function M.can_issue(unit, prio, now, min_gap, is_cast, id)
	if unit == nil then return false end
	local t = now or ctx.now
	local k = unit_key(unit)
	local pc = pending_casts[k]
	if pc and pc.unit == unit and prio <= pc.prio then return false end
	local st = locks[k]
	if st and st.unit == unit then
		if t < st.until_t and prio < st.prio then return false end
		local eff_gap = min_gap or 0
		if eff_gap > 0.02 and (prio > st.prio or (is_cast and st.is_move_atk)) then
			eff_gap = 0.02
		end
		if eff_gap > 0 and t - st.last_t < eff_gap then return false end
	end
	if core.humanizer and humanizer.blocked(k, unit, t, core.humanizer_pause_ms, core.humanizer_stop_ms,
		humanizer.dodger_exception(core.humanizer_allow_dodger, prio == M.PRIO.DODGE, id), ctx.ping) then
		if humanizer.checking and is_cast ~= nil then humanizer.note_pause(k) end
		report_skip(k, "manual priority")
		return false
	end
	return true
end

function M.mark(unit, prio, now, lock_dur, is_move_atk)
	if unit == nil then return end
	local t = now or ctx.now
	local k = unit_key(unit)
	if core.humanizer and not is_move_atk then humanizer.clear_repeat(k) end
	local st = locks[k]
	if st == nil then
		st = { until_t = 0, prio = 0, last_t = 0, is_move_atk = false }
		locks[k] = st
	end
	st.unit, st.prio = unit, prio
	st.last_t = t
	st.until_t = t + (lock_dur or 0.08)
	st.is_move_atk = is_move_atk == true
end

function M.lock_soft(unit, prio, now, lock_dur)
	if unit == nil then return end
	local t = now or ctx.now
	local k = unit_key(unit)
	local st = locks[k]
	local until_t = t + (lock_dur or 0.04)
	if st == nil or st.unit ~= unit then
		locks[k] = { unit = unit, until_t = until_t, prio = prio, last_t = t, is_move_atk = false }
		return
	end
	if prio >= st.prio or t >= st.until_t then
		st.prio = prio
		st.last_t = t
		if until_t > st.until_t then st.until_t = until_t end
		st.is_move_atk = false
	end
end

local function stage_pre_cast(unit, ability, prio, lock_dur, order_type, target, pos, queue, id, use_prepare, player)
	local k = unit_key(unit)
	if pending_casts[k] ~= nil then
		pending_casts[k] = nil
	end
	if queue == true or pre_cast == nil or prio >= M.PRIO.DODGE then
		return false
	end
	local clicks = pre_cast(unit, ability) or 0
	if clicks <= 0 then
		return false
	end
	local delay = clicks >= 2 and 0.068 or 0.034
	pending_casts[k] = {
		fire_at = ctx.now + delay,
		unit = unit,
		ability = ability,
		prio = prio,
		lock_dur = lock_dur,
		order_type = order_type,
		target = target,
		pos = pos,
		queue = queue == true,
		id = id,
		use_prepare = use_prepare == true,
		player = player,
	}
	M.mark(unit, prio, ctx.now, math.max(lock_dur or 0.08, delay + 0.05), false)
	return true
end

function M.cast_no_target(unit, ability, prio, lock_dur, min_gap, queue, id)
	if ability == nil then return false end
	if unit ~= nil and unit ~= ctx.me and ctx.me_player ~= nil then
		return M.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, Vector(0, 0, 0), ability, unit, prio, lock_dur, min_gap, queue, id)
	end
	if not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	if stage_pre_cast(unit, ability, prio, lock_dur, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, nil, queue, id, false, nil) then
		return true
	end
	local fast = fast_order(prio, queue, true)
	Ability.CastNoTarget(ability, queue == true, false, fast, id or "x6_next")
	M.mark(unit, prio, ctx.now, lock_dur, false)
	notify(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, ability, nil, id, fast)
	return true
end

function M.cast_target(unit, ability, target, prio, lock_dur, min_gap, queue, id)
	if ability == nil or target == nil then return false end
	if unit ~= nil and unit ~= ctx.me and ctx.me_player ~= nil then
		return M.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, target, Vector(0, 0, 0), ability, unit, prio, lock_dur, min_gap, queue, id)
	end
	if not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	if stage_pre_cast(unit, ability, prio, lock_dur, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, target, nil, queue, id, false, nil) then
		return true
	end
	local fast = fast_order(prio, queue, true)
	Ability.CastTarget(ability, target, queue == true, false, fast, id or "x6_next")
	M.mark(unit, prio, ctx.now, lock_dur, false)
	notify(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, ability, target, id, fast)
	return true
end

function M.cast_position(unit, ability, pos, prio, lock_dur, min_gap, queue, id)
	if ability == nil or pos == nil then return false end
	if unit ~= nil and unit ~= ctx.me and ctx.me_player ~= nil then
		return M.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, pos, ability, unit, prio, lock_dur, min_gap, queue, id)
	end
	if not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	if stage_pre_cast(unit, ability, prio, lock_dur, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, pos, queue, id, false, nil) then
		return true
	end
	local fast = fast_order(prio, queue, true)
	Ability.CastPosition(ability, pos, queue == true, false, fast, id or "x6_next", true)
	M.mark(unit, prio, ctx.now, lock_dur, false)
	notify(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, ability, nil, id, fast)
	notify_cast_pos(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, ability, pos)
	return true
end

function M.attack(player, unit, target, prio, lock_dur, min_gap, queue, id)
	if player == nil or unit == nil or target == nil or not M.can_issue(unit, prio, ctx.now, min_gap, false, id) then return false end
	if core.humanizer and repeated(unit, prio, queue, Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET, target) then return false end
	local fast = fast_order(prio, queue, false)
	Player.AttackTarget(player, unit, target, queue == true, false, fast, id or "x6_next", true)
	M.mark(unit, prio, ctx.now, lock_dur, true)
	notify(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET, nil, target, id, fast)
	return true
end

function M.move(unit, pos, prio, lock_dur, min_gap, queue, id)
	if unit == nil or pos == nil then return false end
	if unit ~= ctx.me and ctx.me_player ~= nil then
		return M.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, pos, nil, unit, prio, lock_dur, min_gap, queue, id)
	end
	if not M.can_issue(unit, prio, ctx.now, min_gap, false, id) then return false end
	if core.humanizer and repeated(unit, prio, queue, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, pos) then return false end
	local fast = fast_order(prio, queue, false)
	NPC.MoveTo(unit, pos, queue == true, false, false, fast, id or "x6_next", true)
	M.mark(unit, prio, ctx.now, lock_dur, true)
	notify(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, nil, id, fast)
	return true
end

function M.toggle(unit, ability, prio, lock_dur, min_gap, queue, id)
	if ability == nil or not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	local fast = fast_order(prio, queue, true)
	Ability.Toggle(ability, queue == true, false, fast, id or "x6_next")
	M.mark(unit, prio, ctx.now, lock_dur, false)
	notify(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE, ability, nil, id, fast)
	return true
end

function M.toggle_mod(unit, ability, prio, lock_dur, min_gap, queue, id)
	if ability == nil or not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	local fast = fast_order(prio, queue, true)
	Ability.ToggleMod(ability, queue == true, false, fast, id or "x6_next")
	M.mark(unit, prio, ctx.now, lock_dur, false)
	notify(unit, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO, ability, nil, id, fast)
	return true
end

function M.cast_vector_target(player, unit, ability, target, dir_pos, prio, lock_dur, min_gap, queue, id)
	if pending_vec ~= nil then return false end
	if player == nil or unit == nil or ability == nil or target == nil or dir_pos == nil or not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	local tag = id or "x6_next"
	if pre_cast ~= nil then pre_cast(unit, ability) end
	Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION, nil, dir_pos, ability, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, unit, queue == true, false, false, true, tag, false)
	pending_vec = {
		fire_at = ctx.now + 0.03,
		key = unit_key(unit),
		player = player,
		unit = unit,
		order_type = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET,
		target = target,
		pos = Vector(0, 0, 0),
		ability = ability,
		prio = prio,
		lock_dur = lock_dur or 0.10,
		queue = queue == true,
		tag = tag,
	}
	M.mark(unit, prio, ctx.now, math.max(lock_dur or 0.10, 0.08), false)
	return true
end

function M.cast_vector_pos(player, unit, ability, start_pos, dir_pos, prio, lock_dur, min_gap, queue, id)
	if pending_vec ~= nil then return false end
	if player == nil or unit == nil or ability == nil or start_pos == nil or dir_pos == nil or not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	local tag = id or "x6_next"
	if pre_cast ~= nil then pre_cast(unit, ability) end
	Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION, nil, dir_pos, ability, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, unit, queue == true, false, false, true, tag, false)
	pending_vec = {
		fire_at = ctx.now + 0.03,
		key = unit_key(unit),
		player = player,
		unit = unit,
		order_type = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION,
		target = nil,
		pos = start_pos,
		ability = ability,
		prio = prio,
		lock_dur = lock_dur or 0.10,
		queue = queue == true,
		tag = tag,
	}
	M.mark(unit, prio, ctx.now, math.max(lock_dur or 0.10, 0.08), false)
	return true
end

function M.cast_vector_tree(player, unit, ability, tree, dir_pos, prio, lock_dur, min_gap, queue, id)
	if pending_vec ~= nil then return false end
	if player == nil or unit == nil or ability == nil or tree == nil or dir_pos == nil or not M.can_issue(unit, prio, ctx.now, min_gap, true, id) then return false end
	local tag = id or "x6_next"
	if pre_cast ~= nil then pre_cast(unit, ability) end
	Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION, nil, dir_pos, ability, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, unit, queue == true, false, false, true, tag, false)
	pending_vec = {
		fire_at = ctx.now + 0.03,
		key = unit_key(unit),
		player = player,
		unit = unit,
		order_type = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET_TREE,
		target = tree,
		pos = Vector(0, 0, 0),
		ability = ability,
		prio = prio,
		lock_dur = lock_dur or 0.10,
		queue = queue == true,
		tag = tag,
	}
	M.mark(unit, prio, ctx.now, math.max(lock_dur or 0.10, 0.08), false)
	return true
end

function M.prepare(player, order_type, target, pos, ability, unit, prio, lock_dur, min_gap, queue, id)
	local is_cast = ability ~= nil
	if player == nil or unit == nil or not M.can_issue(unit, prio, ctx.now, min_gap, is_cast, id) then return false end
	if core.humanizer and not is_cast and repeated(unit, prio, queue, order_type, target, pos) then return false end
	if is_cast and order_type ~= Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO then
		if not clone_cast_ok(unit, ability, order_type, target, id) then return false end
		if stage_pre_cast(unit, ability, prio, lock_dur, order_type, target, pos, queue, id, true, player) then
			return true
		end
	end
	local fast = fast_prepared(prio, queue, order_type)
	Player.PrepareUnitOrders(player, order_type, target, pos or Vector(0, 0, 0), ability, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, unit, queue == true, false, false, fast, id or "x6_next", true)
	M.mark(unit, prio, ctx.now, lock_dur, not is_cast)
	notify(unit, order_type, ability, target, id, fast)
	notify_cast_pos(unit, order_type, ability, pos)
	return true
end

function M.cast_tree(player, unit, ability, tree, prio, lock_dur, min_gap)
	if ability == nil or tree == nil then return false end
	return M.prepare(player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET_TREE, tree, Vector(0, 0, 0), ability, unit, prio, lock_dur, min_gap, false, "x6_cast_tree")
end

function M.toggle_auto(unit, ability, prio, lock_dur, min_gap, id)
	if ability == nil or unit == nil or ctx.me_player == nil then return false end
	return M.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO, nil, Vector(0, 0, 0), ability, unit, prio, lock_dur, min_gap, false, id or "x6_toggle_auto")
end

function M.reset(reason)
	last_hero, last_tick, next_human_log = nil, nil, nil
	humanizer.reset(reason)
	next_invalid = 0
	locks = {}
	pending_vec = nil
	pending_casts = {}
	last_cast = {}
end

return M
