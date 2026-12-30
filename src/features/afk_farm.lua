local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local net = use("core.net")
local orders = use("core.orders")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")
local pve_combo = use("features.pve_combo")

local M = {}

local ITEM_PFX = "it" .. "em_"

local K = {
	TICK_GAP = 0.12,
	ORDER_GAP = 0.42,
	TOWER_SCAN_GAP = 1.0,
	BASE_RADIUS = 2200,
	BASE_WAIT_R = 520,
	BASE_DEF_R = 1400,
	TP_MIN_DIST = 2200,
	BLINK_MIN_DIST = 1100,
	RUNE_REACH = 1400,
	RUNE_TIMEOUT = 10,
	RUNE_SKIP = 30,
	AVOID_DUR = 15.0,
	AVOID_R = 1600,
	TP_CUSTOM = ITEM_PFX .. "tpscroll_custom",
	TP_VANILLA = ITEM_PFX .. "tpscroll",
	MOD_TOWER_RES = "modifier_towerresist",
	MOD_TOWER_LVL = "modifier_tower_level",
	MOD_DUEL = "modifier_duel_hero_thinker",
	MOD_DUEL_START = "modifier_duel_hero_start",
	MOD_DUEL_RET = "modifier_duel_hero_return",
	MOD_BLINK_BREAK = "modifier_blink_break_custom",
	PULSE_CUSTOM = "leshrac_pulse_nova_custom",
	PULSE_VANILLA = "leshrac_pulse_nova",
	BLINK_KEYS = { "blink", "arcane_blink", "swift_blink", "overwhelming_blink", "fallen_sky" },
	AB_BEH = Enum.AbilityBehavior,
	MOD_ST = Enum.ModifierState,
	RUNE_BOUNTY = Enum.RuneType.DOTA_RUNE_BOUNTY,
	ORDER_PICKUP_RUNE = Enum.UnitOrder.DOTA_UNIT_ORDER_PICKUP_RUNE,
	ORDER_STOP = Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,
	ORDER_HOLD = Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,
	ORDER_MOVE = Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,
	ORDER_MOVE_T = Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_TARGET,
	ORDER_ATK = Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,
	ORDER_ATK_M = Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE,
	ORDER_CAST_P = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION,
	ORDER_CAST_T = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET,
	ORDER_CAST_N = Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET,
}

local ST = {
	toggled_on = true,
	prev_key = false,
	next_tick = 0,
	order_t = 0,
	manual_until = 0,
	tower = nil,
	base_pos = nil,
	fallback_base = nil,
	next_tower_t = 0,
	portal_until = 0,
	wave_dir = nil,
	camp_idx = nil,
	empty_since = 0,
	healing = false,
	avoid_pos = nil,
	avoid_until = 0,
	rune = nil,
	rune_at = 0,
	rune_skip = {},
	stomp_t = 0,
	phase = "off",
	wave_rem = math.huge,
	wave_units = 0,
	wave_units_max = 0,
}

local hud_state = {
	phase = "off",
	wave_rem = math.huge,
	wave_units = 0,
	wave_units_max = 0,
}

local safe_tiers = { easy = true, medium = true, hard = true, ancient = false }

local function get_active_hcfg(me_name)
	if me_name ~= nil and me_name:sub(1, 14) == "npc_dota_hero_" then
		local id = me_name:sub(15)
		local tbl = cfg.v.heroes[id]
		if tbl ~= nil then return tbl end
	end
	return cfg.v.heroes.universal
end

local function is_main_tower_name(name)
	if name == nil then return false end
	return name == "npc_towerradiant" or name == "npc_towerdire"
		or name:sub(1, 23) == "npc_dota_goodguys_tower"
		or name:sub(1, 22) == "npc_dota_badguys_tower"
end

function M.is_active()
	local fcfg = cfg.v.farm
	if not fcfg.afk_enabled then return false end
	local kc = fcfg.afk_key_code
	if kc == nil or kc == Enum.ButtonCode.KEY_NONE then
		return true
	end
	return ST.toggled_on
end

function M.set_enabled(on)
	if on then
		ST.toggled_on = true
		ST.camp_idx = nil
		ST.empty_since = 0
		ST.healing = false
	else
		ST.phase = "off"
		ST.camp_idx = nil
		ST.fallback_base = nil
	end
end

function M.get_hud_state()
	hud_state.phase = ST.phase
	hud_state.wave_rem = ST.wave_rem
	hud_state.wave_units = ST.wave_units
	hud_state.wave_units_max = ST.wave_units_max
	return hud_state
end

local function poll_toggle()
	local fcfg = cfg.v.farm
	if not fcfg.afk_enabled then
		ST.prev_key = false
		return
	end
	local kc = fcfg.afk_key_code
	if kc == nil or kc == Enum.ButtonCode.KEY_NONE then
		ST.prev_key = false
		return
	end
	local down = combat.key_down(kc, fcfg.afk_key_code_alt)
	if down and not ST.prev_key then
		ST.toggled_on = not ST.toggled_on
		ST.camp_idx = nil
		ST.empty_since = 0
		ST.healing = false
		if not ST.toggled_on then ST.phase = "off" end
	end
	ST.prev_key = down
end

local function find_own_tower(ctx)
	if ST.tower ~= nil and Entity.IsEntity(ST.tower) and Entity.IsAlive(ST.tower) and ctx.now < ST.next_tower_t then
		return ST.base_pos
	end
	ST.next_tower_t = ctx.now + K.TOWER_SCAN_GAP
	local raw = Towers.GetAll()
	local best, best_score = nil, -1
	if raw ~= nil then
		for i = 1, #raw do
			local t = raw[i]
			if t ~= nil and Entity.IsAlive(t) and Entity.GetTeamNum(t) == ctx.me_team then
				local un = NPC.GetUnitName(t)
				local sc = 0
				if is_main_tower_name(un) then sc = sc + 10 end
				if NPC.HasModifier(t, K.MOD_TOWER_RES) or NPC.HasModifier(t, K.MOD_TOWER_LVL) then sc = sc + 5 end
				if sc > best_score then
					best = t
					best_score = sc
				end
			end
		end
	end
	if best ~= nil then
		ST.tower = best
		ST.base_pos = Entity.GetAbsOrigin(best)
		return ST.base_pos
	end
	ST.tower = nil
	if ST.fallback_base == nil and ctx.me ~= nil then
		ST.fallback_base = Vector(ctx.me_x, ctx.me_y, ctx.me_z)
	end
	ST.base_pos = ST.fallback_base
	return ST.base_pos
end

local function get_wave_info(now)
	local w = net.data.wave
	local nc = net.data.necro
	local wave_active = false
	local wave_rem = math.huge
	local units = 0
	local units_max = 0

	if w ~= nil and w.mode ~= "duel" and w.mode ~= "final" then
		units = w.units or 0
		units_max = w.units_max or 0
		if units > 0 then
			wave_active = true
		elseif (w.max or 0) > 0 and (w.time or -1) >= 0 then
			local dt = math.max(0, math.min(3.0, now - (w.gt or now)))
			wave_rem = math.max(0, (w.max - w.time) - dt)
		end
	end

	local necro_rem = math.huge
	if nc ~= nil and (nc.time or -1) >= 0 and (now - (nc.gt or 0)) < 4.5 then
		local dt = math.max(0, now - (nc.gt or 0))
		necro_rem = math.max(0, nc.time - dt)
	end

	local portal_rem = math.huge
	if now < ST.portal_until then
		portal_rem = ST.portal_until - now
	end

	local eff = math.min(wave_rem, necro_rem, portal_rem)
	ST.wave_rem = eff
	ST.wave_units = units
	ST.wave_units_max = units_max
	return wave_active, eff
end

local function get_tp_item(me)
	return NPC.GetItem(me, K.TP_CUSTOM, true) or NPC.GetItemByIndex(me, 15) or NPC.GetItem(me, K.TP_VANILLA, true)
end

local function is_tp_ready(me)
	local tp = get_tp_item(me)
	if tp == nil then return false, nil end
	local mana = NPC.GetMana(me) or 0
	if not combat.ability_ready(me, tp, mana) then return false, tp end
	if NPC.HasState(me, K.MOD_ST.MODIFIER_STATE_ROOTED) then return false, tp end
	return true, tp
end

local function enemy_near_pos(ctx, pos, range)
	local enemies = ctx.enemies
	local best, best_d = nil, range
	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and NPC.IsVisible(e) then
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			local d = combat.dist2d(pos.x, pos.y, ex, ey)
			if d <= best_d then
				best = e
				best_d = d
			end
		end
	end
	return best, best_d
end

local function try_tp_home(me, base_pos, ctx)
	local ok, tp = is_tp_ready(me)
	if not ok or tp == nil or base_pos == nil then return false end
	if enemy_near_pos(ctx, Vector(ctx.me_x, ctx.me_y, ctx.me_z), 850) ~= nil then
		return false
	end
	local beh = Ability.GetBehavior(tp, false) or 0
	local sent = false
	if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0 then
		sent = orders.cast_no_target(me, tp, orders.PRIO.FARM, 0.25, 0.20, false, "x6_afk_tp")
	elseif (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0 then
		sent = orders.cast_target(me, tp, me, orders.PRIO.FARM, 0.25, 0.20, false, "x6_afk_tp")
	elseif (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0 then
		sent = orders.cast_position(me, tp, base_pos, orders.PRIO.FARM, 0.25, 0.20, false, "x6_afk_tp")
	end
	if sent then
		ST.order_t = ctx.now + 0.5
		return true
	end
	return false
end

local function try_travel_blink(me, dest, ctx)
	if not cfg.v.farm.afk_items or dest == nil then return false end
	if NPC.HasState(me, K.MOD_ST.MODIFIER_STATE_ROOTED) or NPC.HasModifier(me, K.MOD_BLINK_BREAK) then
		return false
	end
	local ox, oy, oz = ctx.me_x, ctx.me_y, ctx.me_z
	local dist = combat.dist2d(ox, oy, dest.x, dest.y)
	if dist <= K.BLINK_MIN_DIST then return false end
	local list, n = combat.scan_unit_items(me, ctx.now)
	for i = 1, n do
		local e = list[i]
		if e.spec.cat == "blink" and combat.is_item_enabled(e.key, false)
			and Ability.IsReady(e.ab) and not combat.is_guarded(me, e.ab, ctx.now) then
			local rng = e.range > 0 and e.range or combat.cast_range(e.ab, 1200)
			local jump = math.min(rng, dist - 220)
			if jump >= 450 then
				local pos = combat.clamp_pos(ox, oy, oz, dest.x, dest.y, dest.z, jump)
				if orders.cast_position(me, e.ab, pos, orders.PRIO.FARM, 0.16, 0.12, false, "x6_afk_blink") then
					combat.guard_cast(me, e.ab, ctx.now, 0.25)
					ST.order_t = ctx.now + 0.15
					return true
				end
			end
			break
		end
	end
	return false
end

local function move_to(me, dest, now, dist_stop)
	if dest == nil then return false end
	local mx, my = Entity.GetAbsOriginXYZ(me)
	local d = combat.dist2d(mx, my, dest.x, dest.y)
	if d <= (dist_stop or 160) then return false end
	if now < ST.order_t then return true end
	if orders.move(me, dest, orders.PRIO.FARM, 0.20, 0.16, false, "x6_afk_mv") then
		ST.order_t = now + K.ORDER_GAP
		return true
	end
	return false
end

local function disable_pulse_nova(me, now)
	local ab = NPC.GetAbility(me, K.PULSE_CUSTOM) or NPC.GetAbility(me, K.PULSE_VANILLA)
	if ab ~= nil and Ability.GetToggleState(ab) and not combat.is_guarded(me, ab, now) then
		if orders.toggle(me, ab, orders.PRIO.FARM, 0.10, 0.12, false, "x6_afk_nova_off") then
			combat.guard_cast(me, ab, now, 0.40)
		end
	end
end

local function try_bounty_rune(me, ctx, eff_rem, lead)
	if not cfg.v.farm.afk_bounty or eff_rem <= lead + 6 then return false end
	if Runes.Count() == 0 then
		ST.rune = nil
		return false
	end
	local runes = Runes.GetAll()
	if runes == nil then return false end
	local now = ctx.now
	local best, best_d = nil, K.RUNE_REACH
	for i = 1, #runes do
		local r = runes[i]
		if r ~= nil and Runes.Contains(r) and not Entity.IsDormant(r)
			and Rune.GetRuneType(r) == K.RUNE_BOUNTY and now >= (ST.rune_skip[r] or 0) then
			local rp = Entity.GetAbsOrigin(r)
			local d = combat.dist2d(ctx.me_x, ctx.me_y, rp.x, rp.y)
			if d < best_d and enemy_near_pos(ctx, rp, 1000) == nil then
				best, best_d = r, d
			end
		end
	end
	if best == nil then
		ST.rune = nil
		return false
	end
	if ST.rune ~= best then
		ST.rune = best
		ST.rune_at = now
	end
	if now - ST.rune_at > K.RUNE_TIMEOUT then
		ST.rune_skip[best] = now + K.RUNE_SKIP
		ST.rune = nil
		return false
	end
	local rpos = Entity.GetAbsOrigin(best)
	if best_d > K.BLINK_MIN_DIST and try_travel_blink(me, rpos, ctx) then
		return true
	end
	if now >= ST.order_t and ctx.me_player ~= nil then
		ST.order_t = now + K.ORDER_GAP
		orders.prepare(ctx.me_player, K.ORDER_PICKUP_RUNE, best, rpos, nil, me, orders.PRIO.FARM, 0.22, 0.16, false, "x6_afk_rune")
	end
	return true
end

function M.on_particle_create(data)
	if data == nil or not M.is_active() then return end
	local pname = data.name
	if type(pname) ~= "string" or pname:find("portal_ground_spawn_endpoint", 1, true) == nil then
		return
	end
	if ST.base_pos == nil then return end
	local pos = nil
	if data.entity ~= nil and Entity.IsEntity(data.entity) then
		pos = Entity.GetAbsOrigin(data.entity)
	elseif data.position ~= nil then
		pos = data.position
	end
	if pos ~= nil and combat.dist2d(pos.x, pos.y, ST.base_pos.x, ST.base_pos.y) <= 2200 then
		ST.portal_until = ctx_mod.now + 5.5
		local dx = pos.x - ST.base_pos.x
		local dy = pos.y - ST.base_pos.y
		local len = math.sqrt(dx * dx + dy * dy)
		if len >= 150 then
			ST.wave_dir = { x = dx / len, y = dy / len }
		end
	end
end

local function order_hits_me(data, me)
	if data.npc == me then return true end
	local issuer, I = data.orderIssuer, Enum.PlayerOrderIssuer
	if issuer == I.DOTA_ORDER_ISSUER_HERO_ONLY then return true end
	if issuer == I.DOTA_ORDER_ISSUER_SELECTED_UNITS and ctx_mod.me_player ~= nil then
		local sel = Player.GetSelectedUnits(ctx_mod.me_player)
		if sel ~= nil then
			for i = 1, #sel do
				if sel[i] == me then return true end
			end
		end
	end
	return false
end

function M.on_order(data)
	if not M.is_active() or data == nil or ctx_mod.me == nil then return true end
	if data.identifier ~= nil and data.identifier ~= "" then return true end
	if not order_hits_me(data, ctx_mod.me) then return true end
	local o = data.order
	if o == K.ORDER_MOVE or o == K.ORDER_MOVE_T or o == K.ORDER_ATK or o == K.ORDER_ATK_M
		or o == K.ORDER_CAST_P or o == K.ORDER_CAST_T or o == K.ORDER_CAST_N
		or o == K.ORDER_STOP or o == K.ORDER_HOLD then
		ST.manual_until = ctx_mod.now + 2.5
		ST.camp_idx = nil
	end
	return true
end

function M.on_update(ctx)
	poll_toggle()
	if not M.is_active() then
		ST.phase = "off"
		return
	end
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.phase = "idle"
		return
	end
	local now = ctx.now
	if now < ST.next_tick then return end
	ST.next_tick = now + K.TICK_GAP

	local me = ctx.me
	local hcfg = get_active_hcfg(ctx.me_name)
	if combat.is_combo_active(now) or combat.is_key_down(hcfg) then
		ST.phase = "combo"
		return
	end
	if now < ST.manual_until then
		ST.phase = "paused"
		return
	end
	if NPC.IsChannellingAbility(me) or combat.is_unit_busy(me) then
		return
	end

	local fcfg = cfg.v.farm
	local base_pos = find_own_tower(ctx)
	local d_base = base_pos ~= nil and combat.dist2d(ctx.me_x, ctx.me_y, base_pos.x, base_pos.y) or math.huge
	local wave_active, eff_rem = get_wave_info(now)
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
	local mana_pct = ((NPC.GetMana(me) or 0) / math.max(1, NPC.GetMaxMana(me) or 1)) * 100

	-- Priority 1: Duel active
	if NPC.HasModifier(me, K.MOD_DUEL) or NPC.HasModifier(me, K.MOD_DUEL_START) or NPC.HasModifier(me, K.MOD_DUEL_RET) then
		ST.phase = "duel"
		if NPC.HasModifier(me, K.MOD_DUEL_START) then return end
		if fcfg.afk_fight_duel then
			local enemy = enemy_near_pos(ctx, Vector(ctx.me_x, ctx.me_y, ctx.me_z), 1800)
			if enemy ~= nil and combat.is_valid_target(enemy) then
				if combat.use_items(me, enemy, ctx, hcfg, { magic_hero = false }) then return end
				local info = {
					mode = "boss",
					pack = { enemy },
					targeted_tgt = enemy,
					atk_tgt = enemy,
					aoe_pos = Entity.GetAbsOrigin(enemy),
				}
				if pve_combo.cast_pve_spells(me, info, ctx, hcfg, { use_spells = fcfg.afk_spells, ult_mode = 2, prio = orders.PRIO.FARM }) then
					return
				end
				combat.orbwalk(me, enemy, ctx, hcfg, { skip_extra = true, orbwalk = false })
				return
			end
		end
		disable_pulse_nova(me, now)
		return
	end

	-- Priority 2: Active base defense
	local low_hp_def = hp_pct < math.max(50, (fcfg.afk_heal_hp or 35) + 15)
	local base_pack = base_pos ~= nil and pve_combo.collect_pack(me, base_pos, 2400, false, false) or {}
	if #base_pack > 0 and base_pos ~= nil then
		local wx, wy = Entity.GetAbsOriginXYZ(base_pack[1])
		local dx = wx - base_pos.x
		local dy = wy - base_pos.y
		local len = math.sqrt(dx * dx + dy * dy)
		if len >= 150 then
			ST.wave_dir = { x = dx / len, y = dy / len }
		end
	end
	local meet_pos = base_pos
	if not low_hp_def and base_pos ~= nil and ST.wave_dir ~= nil then
		meet_pos = Vector(base_pos.x + ST.wave_dir.x * 850, base_pos.y + ST.wave_dir.y * 850, base_pos.z)
	end
	if #base_pack > 0 or wave_active then
		ST.phase = "defend"
		ST.camp_idx = nil
		ST.healing = false
		if #base_pack > 0 and (d_base <= 2400 or not low_hp_def and d_base <= 2600) then
			pve_combo.run_pve_pack(me, base_pack, ctx, hcfg, {
				allow_auto_single = true,
				use_items = fcfg.afk_items,
				use_spells = fcfg.afk_spells,
				ult_mode = fcfg.afk_ult_boss and 0 or 1,
				use_bkb = false,
				use_blink = false,
				orbwalk = false,
				prio = orders.PRIO.FARM,
				micro = cfg.v.core.auto_micro,
			})
			return
		end
		if d_base > 2400 then
			disable_pulse_nova(me, now)
			if fcfg.afk_use_tp and try_tp_home(me, base_pos, ctx) then return end
			if try_travel_blink(me, meet_pos, ctx) then return end
			move_to(me, meet_pos, now, 320)
			return
		end
		disable_pulse_nova(me, now)
		move_to(me, meet_pos, now, 280)
		return
	end

	-- Priority 3: Wave incoming soon - meet forward when healthy, hug tower when low HP
	local lead = fcfg.afk_base_lead or 10
	local ms = math.max(250, NPC.GetMoveSpeed(me) or 320)
	local walk_t = math.max(0, (d_base - 650) / ms)
	local tp_ok = fcfg.afk_use_tp and is_tp_ready(me)
	local need_t = (d_base <= 950) and lead or (tp_ok and lead or math.max(lead, math.min(lead + 12, walk_t + 2.5)))
	if base_pos ~= nil and eff_rem <= need_t then
		ST.phase = "base_wait"
		ST.camp_idx = nil
		disable_pulse_nova(me, now)
		local target_pos = low_hp_def and base_pos or meet_pos
		local d_tgt = combat.dist2d(ctx.me_x, ctx.me_y, target_pos.x, target_pos.y)
		if d_tgt > (low_hp_def and 380 or 260) then
			if tp_ok and d_base >= 2400 and eff_rem <= lead and try_tp_home(me, base_pos, ctx) then return end
			if try_travel_blink(me, target_pos, ctx) then return end
			move_to(me, target_pos, now, low_hp_def and 360 or 240)
		end
		return
	end

	-- Priority 4: Enemy hero danger retreat
	local near_enemy, near_d = enemy_near_pos(ctx, Vector(ctx.me_x, ctx.me_y, ctx.me_z), fcfg.afk_danger_range or 1100)
	if near_enemy ~= nil and d_base > 750 then
		ST.avoid_pos = Entity.GetAbsOrigin(near_enemy)
		ST.avoid_until = now + K.AVOID_DUR
		ST.camp_idx = nil
		if hp_pct < 50 or near_d < 800 then
			ST.phase = "retreat"
			disable_pulse_nova(me, now)
			if base_pos ~= nil then
				if try_travel_blink(me, base_pos, ctx) then return end
				move_to(me, base_pos, now, 380)
			else
				local ex, ey = Entity.GetAbsOriginXYZ(near_enemy)
				local dx, dy = ctx.me_x - ex, ctx.me_y - ey
				local len = math.max(1, math.sqrt(dx * dx + dy * dy))
				move_to(me, Vector(ctx.me_x + dx / len * 650, ctx.me_y + dy / len * 650, ctx.me_z), now, 80)
			end
			return
		end
	end

	-- Priority 5: Low HP tower regen
	if base_pos ~= nil then
		if hp_pct < (fcfg.afk_heal_hp or 35) then ST.healing = true end
		if ST.healing and hp_pct >= 80 then ST.healing = false end
		if ST.healing then
			ST.phase = "heal"
			ST.camp_idx = nil
			disable_pulse_nova(me, now)
			move_to(me, base_pos, now, 420)
			return
		end
	end

	-- Priority 6: Safe nearby Bounty rune
	if try_bounty_rune(me, ctx, eff_rem, lead) then
		ST.phase = "rune"
		disable_pulse_nova(me, now)
		return
	end

	-- Priority 7: Neutral camp auto-farm
	local tiers = fcfg.afk_tiers
	if (NPC.GetCurrentLevel(me) or 1) < 6 or hp_pct < 55 then
		safe_tiers.easy = tiers == nil or tiers.easy ~= false
		safe_tiers.medium = tiers == nil or tiers.medium ~= false
		safe_tiers.hard = tiers == nil or tiers.hard ~= false
		safe_tiers.ancient = false
		tiers = safe_tiers
	end

	local anchor = base_pos or Vector(ctx.me_x, ctx.me_y, ctx.me_z)
	local camps = farm_core.get_camps()
	if ST.camp_idx ~= nil and not farm_core.is_camp_open(ST.camp_idx, now, tiers, ST.avoid_pos, ST.avoid_until, K.AVOID_R) then
		ST.camp_idx = nil
		ST.empty_since = 0
	end
	if ST.camp_idx == nil then
		ST.camp_idx = farm_core.pick_camp(Vector(ctx.me_x, ctx.me_y, ctx.me_z), now, {
			max_dist = fcfg.afk_max_range or 3200,
			anchor_pos = anchor,
			tiers = tiers,
			avoid_pos = ST.avoid_pos,
			avoid_until = ST.avoid_until,
			avoid_r = K.AVOID_R,
		})
	end

	if ST.camp_idx == nil then
		disable_pulse_nova(me, now)
		if base_pos ~= nil and (hp_pct < 60 or mana_pct < 50 or eff_rem <= lead + 6) then
			ST.phase = "base_wait"
			local wait_pos = (low_hp_def or ST.wave_dir == nil) and base_pos or meet_pos
			move_to(me, wait_pos, now, low_hp_def and 380 or 260)
		else
			ST.phase = "idle"
			if #camps > 0 then
				local _, near_c = farm_core.pick_camp(Vector(ctx.me_x, ctx.me_y, ctx.me_z), now + 999, { max_dist = 99999 })
				if near_c == nil then near_c = camps[1] end
				if near_c ~= nil and combat.dist2d(ctx.me_x, ctx.me_y, near_c.x, near_c.y) <= near_c.radius + 100 then
					local pt = farm_core.away_point(near_c, Vector(ctx.me_x, ctx.me_y, ctx.me_z), 700)
					move_to(me, pt, now, 100)
				end
			end
		end
		return
	end

	local camp = camps[ST.camp_idx]
	local creeps = farm_core.visible_neutrals(me, camp.pos, camp.radius + 350)
	if #creeps == 0 then
		disable_pulse_nova(me, now)
		local cd = combat.dist2d(ctx.me_x, ctx.me_y, camp.x, camp.y)
		if cd <= camp.radius + 250 and FogOfWar.IsPointVisible(camp.pos) then
			if ST.empty_since == 0 then
				ST.empty_since = now
			elseif now - ST.empty_since >= 0.35 then
				farm_core.mark_cleared(ST.camp_idx, farm_core.next_spawn(now))
				ST.camp_idx = nil
				ST.empty_since = 0
			end
		else
			ST.empty_since = 0
			ST.phase = "travel"
			if try_travel_blink(me, camp.pos, ctx) then return end
			move_to(me, camp.pos, now, 180)
		end
		return
	end

	ST.empty_since = 0
	ST.phase = "farm"
	if farm_core.dodge_centaur_stomp(me, ctx, ST) then return end
	pve_combo.run_pve_pack(me, creeps, ctx, hcfg, {
		allow_auto_single = true,
		use_items = fcfg.afk_items,
		use_spells = fcfg.afk_spells and mana_pct >= (fcfg.afk_min_mana or 30),
		ult_mode = 1,
		use_bkb = false,
		use_blink = false,
		orbwalk = false,
		prio = orders.PRIO.FARM,
		is_neutral_farm = true,
		micro = cfg.v.core.auto_micro,
	})
end

function M.on_game_end()
	ST.prev_key = false
	ST.next_tick = 0
	ST.order_t = 0
	ST.manual_until = 0
	ST.tower = nil
	ST.base_pos = nil
	ST.fallback_base = nil
	ST.next_tower_t = 0
	ST.portal_until = 0
	ST.wave_dir = nil
	ST.camp_idx = nil
	ST.empty_since = 0
	ST.healing = false
	ST.avoid_pos = nil
	ST.avoid_until = 0
	ST.rune = nil
	ST.rune_at = 0
	ST.rune_skip = {}
	ST.stomp_t = 0
	ST.phase = "off"
	ST.wave_rem = math.huge
	ST.wave_units = 0
	ST.wave_units_max = 0
end

return M
