local orders = use("core.orders")
local menu = use("ui.menu")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	ITEM_PFX = "it" .. "em_",
	HERO_NAME = "npc_dota_hero_arc_warden",
	Q = "arc_warden_flux_custom",
	W = "arc_warden_magnetic_field_custom",
	W_LEG = "arc_warden_magnetic_field_custom_legendary",
	E = "arc_warden_spark_wraith_custom",
	REUNION = "arc_warden_tempest_double_custom_reunion",
	MOD_FIELD = "modifier_arc_warden_magnetic_field_custom_speed",
	MOD_FIELD_THINKER = "modifier_arc_warden_magnetic_field_custom_thinker_speed",
	MOD_OCT_ACTIVE = "modifier_item_octarine_core_custom_active",
	MOD_GOLD_OCT_ACTIVE = "modifier_item_alchemist_gold_octarine_active",
	AB_NO_TARGET = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_NO_TARGET,
	AB_POINT = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_POINT,
	AB_UNIT = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET,
	RUNE_BOUNTY = Enum.RuneType.DOTA_RUNE_BOUNTY,
	ORDER_PICKUP_RUNE = Enum.UnitOrder.DOTA_UNIT_ORDER_PICKUP_RUNE,
	ORDER_MOVE = Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,
	SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	TICK_GAP = 0.08,
	ORDER_GAP = 0.40,
	CAST_GAP = 0.15,
	BLINK_MIN = 900,
	BLINK_SHORT = 300,
	RUNE_REACH = 2000,
	RUNE_TIMEOUT = 10,
	RUNE_SKIP = 30,
	AVOID_FOR = 10,
	AVOID_R = 1800,
	STACK_LATEST = 57,
	RESTACK_WIN = 3,
	RESTACK_GAP = 1.5,
	DAGON_RADIUS = 300,
	HIGH_GROUND = 100,
	RANGE_EDGE = 30,
	FOLLOW_GAP = 400,
	MANTA_REACH = 1500,
	FLICKER_LAST = 0.6,
	CREEP_SEARCH_PAD = 450,
	CLEAR_DIST_PAD = 250,
	CLEAR_DIST_MIN = 700,
	CLEAR_GRACE = 0.45,
	LAUNCH_GRACE = 0.35,
	TARGET_KEEP_R = 1100,
	STATE_INVULN = Enum.ModifierState.MODIFIER_STATE_INVULNERABLE,
}

local ILL_TIERS = { easy = true, medium = true, hard = false, ancient = false }

local OFF_DEF_ITEMS = { "sheepstick", "cyclone", "wind_waker" }
local SELF_DEF_ITEMS = { "ghost", "ethereal_blade", "glimmer_cape", "black_king_bar" }
local BLINK_KEYS = { "blink", "arcane_blink", "swift_blink", "overwhelming_blink" }
local MIDAS_NAMES = { "it" .. "em_hand_of_midas_custom", "it" .. "em_hand_of_midas" }
local MIDAS_PATROL = "it" .. "em_patrol_midas"
local DAGON_FRAGS = { "dagon" }
local OCT_FRAGS = { "octarine_core", "alchemist_gold_octarine" }
local MANTA_FRAGS = { "manta" }
local SELF_FARM_KEYS = { "mjollnir", "shivas_guard", "alchemist_gold_shiva", "mask_of_madness" }
local PT_FARM_KEYS = { "gungir", "starforge_seal", "alchemist_gold_khanda", "meteor_hammer" }

local ITEM_CFG_KEY = {
	mjollnir = "mjollnir",
	shivas_guard = "shivas",
	alchemist_gold_shiva = "shivas",
	mask_of_madness = "mom",
	gungir = "gungir",
	starforge_seal = "starforge",
	alchemist_gold_khanda = "starforge",
	meteor_hammer = "meteor",
}

local function farm_item_on(hcfg, cfg_key)
	if not hcfg.clone_farm_items then return false end
	local list = hcfg.clone_farm_item_list
	return list == nil or list[cfg_key] ~= false
end

local ST = {
	toggled_on = true,
	prev_key = false,
	next_tick = 0,
	order_t = 0,
	cast_t = 0,
	attack_t = -10,
	launch_t = -10,
	manual_until = 0,
	enemy_threat = nil,
	avoid_pos = nil,
	avoid_until = 0,
	camp_idx = nil,
	target = nil,
	phase = "idle",
	stacked_min = -1,
	pull_at = 0,
	away_pos = nil,
	wait_min = -1,
	wait_until = 0,
	rune = nil,
	rune_at = 0,
	rune_skip = {},
	stomp_t = 0,
	ill_claims = {},
	ill_count = 0,
	ill_tick = 0,
	channel_until = 0,
	empty_since = 0,
}

local hud_state = {
	farm_on = false,
	phase = "idle",
	threat_name = nil,
	ill_count = 0,
}

function M.on_combo_active(hcfg)
	if hcfg ~= nil and M.is_active(hcfg) then
		local kc = hcfg.clone_farm_key_code
		if kc ~= nil and kc ~= Enum.ButtonCode.KEY_NONE then
			ST.toggled_on = false
		else
			menu.disable_aw_clone_farm()
		end
	end
	ST.camp_idx = nil
	ST.phase = "idle"
	ST.target = nil
	ST.away_pos = nil
	ST.rune = nil
	ST.fight = nil
	ST.anchor = nil
	ST.empty_since = 0
end

function M.get_hud_state(hcfg, now)
	hud_state.farm_on = M.is_active(hcfg)
	hud_state.threat_name = nil
	hud_state.ill_count = ST.ill_count
	local th = ST.enemy_threat
	if ST.fight ~= nil and Entity.IsEntity(ST.fight) then
		hud_state.phase = "attack"
		local nm = NPC.GetUnitName(ST.fight)
		if nm ~= nil then
			hud_state.threat_name = nm:gsub("^npc_dota_hero_", ""):gsub("_", " ")
		end
	elseif th ~= nil and now <= th.until_t then
		hud_state.phase = "attack"
		if th.enemy ~= nil and Entity.IsEntity(th.enemy) then
			local nm = NPC.GetUnitName(th.enemy)
			if nm ~= nil then
				hud_state.threat_name = nm:gsub("^npc_dota_hero_", ""):gsub("_", " ")
			end
		end
	elseif combat.is_combo_active(now) then
		hud_state.phase = "combo"
	elseif now < ST.channel_until then
		hud_state.phase = "reunion"
	elseif now < ST.manual_until then
		hud_state.phase = "manual"
	elseif ST.phase == "pull" or ST.phase == "away" then
		hud_state.phase = "stack"
	elseif ST.phase == "respawn" then
		hud_state.phase = "respawn"
	elseif ST.rune ~= nil then
		hud_state.phase = "rune"
	elseif ST.phase == "fight" or ST.phase == "kite" then
		hud_state.phase = "fight"
	elseif ST.camp_idx ~= nil then
		hud_state.phase = "travel"
	else
		hud_state.phase = "idle"
	end
	return hud_state
end

function M.poll_toggle(hcfg)
	local kc = hcfg.clone_farm_key_code
	if kc == nil or kc == Enum.ButtonCode.KEY_NONE then
		ST.prev_key = false
		return
	end
	local down = combat.key_down(kc, hcfg.clone_farm_key_code_alt)
	if down and not ST.prev_key then
		ST.toggled_on = not ST.toggled_on
		ST.camp_idx = nil
		ST.target = nil
		ST.phase = "idle"
		ST.empty_since = 0
	end
	ST.prev_key = down
end

function M.is_active(hcfg)
	if not hcfg.use_clone or not hcfg.clone_farm then return false end
	local kc = hcfg.clone_farm_key_code
	if kc == nil or kc == Enum.ButtonCode.KEY_NONE then
		return true
	end
	return ST.toggled_on
end

function M.on_projectile(clone, data, now)
	if clone == nil or data == nil then return end
	if data.isAttack == true and data.source == clone then
		ST.launch_t = now
		return
	end
	if data.target == clone and data.source ~= nil and Entity.IsEntity(data.source)
		and Entity.IsHero(data.source) and not Entity.IsSameTeam(data.source, clone)
		and not NPC.IsIllusion(data.source) then
		ST.enemy_threat = { enemy = data.source, until_t = now + 3.0 }
	end
end

function M.on_clone_hurt(clone, data, now)
	if clone == nil or data == nil or data.target ~= clone then return end
	local src = data.source
	if src ~= nil and Entity.IsEntity(src) and Entity.IsHero(src)
		and not Entity.IsSameTeam(src, clone) and not NPC.IsIllusion(src) then
		ST.enemy_threat = { enemy = src, until_t = now + 3.0 }
	end
end

function M.on_manual_order(now)
	ST.fight = nil
	ST.anchor = nil
	ST.camp_idx = nil
	ST.target = nil
	ST.phase = "idle"
	ST.empty_since = 0
	ST.manual_until = now + 1.5
end

local function item_ready(unit, it, mana)
	return it ~= nil and combat.ability_ready(unit, it, mana)
end

local function find_item_frag(unit, frags, mana)
	for s = 1, #K.SLOTS do
		local it = NPC.GetItemByIndex(unit, K.SLOTS[s])
		if it ~= nil then
			local name = Ability.GetName(it)
			if name ~= nil then
				for i = 1, #frags do
					if name:find(frags[i], 1, true) ~= nil and item_ready(unit, it, mana) then
						return it
					end
				end
			end
		end
	end
	return nil
end

local function find_item_exact(unit, names, mana)
	for i = 1, #names do
		local it = NPC.GetItem(unit, names[i], true)
		if item_ready(unit, it, mana) then
			return it
		end
	end
	return nil
end

local function find_item_single_key(unit, want_key, mana)
	for s = 1, #K.SLOTS do
		local it = NPC.GetItemByIndex(unit, K.SLOTS[s])
		if it ~= nil then
			local name = Ability.GetName(it)
			if name ~= nil and combat.normalize_name(name) == want_key and item_ready(unit, it, mana) then
				return it
			end
		end
	end
	return nil
end

local function find_item_key(unit, keys, mana, hcfg)
	for s = 1, #K.SLOTS do
		local it = NPC.GetItemByIndex(unit, K.SLOTS[s])
		if it ~= nil then
			local name = Ability.GetName(it)
			if name ~= nil then
				local norm = combat.normalize_name(name)
				for i = 1, #keys do
					local k = keys[i]
					if norm == k then
						local ck = ITEM_CFG_KEY[k]
						if (hcfg == nil or ck == nil or farm_item_on(hcfg, ck)) and item_ready(unit, it, mana) then
							return it, k
						end
					end
				end
			end
		end
	end
	return nil, nil
end

local function mark_cast(now, cp)
	local dur = cp or 0
	ST.cast_t = now + dur + K.CAST_GAP
	ST.order_t = now + dur + 0.06
	ST.target = nil
end

local function cast_item_self_or_no(clone, it, now, tag, prio)
	local beh = Ability.GetBehavior(it, false) or 0
	local cp = Ability.GetCastPoint(it, true) or 0
	local ok
	if (beh & K.AB_UNIT) ~= 0 and ((Ability.GetTargetTeam(it, false) or 0) & Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_FRIENDLY) ~= 0 then
		ok = orders.cast_target(clone, it, clone, prio, cp + 0.08, 0.08, false, tag)
	elseif (beh & K.AB_NO_TARGET) ~= 0 then
		ok = orders.cast_no_target(clone, it, prio, cp + 0.08, 0.08, false, tag)
	end
	if ok then
		mark_cast(now, cp)
		return true
	end
	return false
end

local function try_octarine_first(clone, now, mana, hcfg)
	if not farm_item_on(hcfg, "octarine") then return false end
	if NPC.HasModifier(clone, K.MOD_OCT_ACTIVE) or NPC.HasModifier(clone, K.MOD_GOLD_OCT_ACTIVE) then return false end
	local oct = find_item_frag(clone, OCT_FRAGS, mana)
	if oct == nil then return false end
	return cast_item_self_or_no(clone, oct, now, "x6_awf_oct", orders.PRIO.FARM)
end

local function try_defense_and_reunion(clone, ctx, hcfg)
	if not hcfg.clone_farm_defense then return false end
	local th = ST.enemy_threat
	if th == nil then return false end
	local now = ctx.now
	if now > th.until_t then
		ST.enemy_threat = nil
		return false
	end

	local enemy = th.enemy
	local mana = NPC.GetMana(clone) or 0
	local bonus = NPC.GetCastRangeBonus(clone) or 0
	if enemy ~= nil and Entity.IsEntity(enemy) and Entity.IsAlive(enemy)
		and NPC.IsVisible(enemy) and not combat.is_bkb(enemy) then
		local linken_ready, block_rem, has_reflect = combat.spell_defense(enemy, now)
		if not has_reflect and block_rem <= 0 and not linken_ready then
			local dist = combat.unit_dist(clone, enemy)
			for i = 1, #OFF_DEF_ITEMS do
				local it = find_item_single_key(clone, OFF_DEF_ITEMS[i], mana)
				if it ~= nil then
					local rng = combat.cast_range(it, 600) + bonus + 60
					if dist <= rng and orders.cast_target(clone, it, enemy, orders.PRIO.UTILITY, 0.16, 0.08, false, "x6_awf_def") then
						ST.cast_t = now + 0.25
						return true
					end
				end
			end
		end
	end

	for i = 1, #SELF_DEF_ITEMS do
		local it = find_item_single_key(clone, SELF_DEF_ITEMS[i], mana)
		if it ~= nil and cast_item_self_or_no(clone, it, now, "x6_awf_sdef", orders.PRIO.UTILITY) then
			return true
		end
	end

	local ab_re = NPC.GetAbility(clone, K.REUNION)
	if combat.ability_ready(clone, ab_re, mana) and not combat.is_guarded(clone, ab_re, now) then
		local ch = combat.special(ab_re, "channel_time", 1.5)
		local wait = ch + (ctx.ping or 0) + 0.1
		if orders.cast_no_target(clone, ab_re, orders.PRIO.UTILITY, wait, 0.1, false, "x6_awf_reunion") then
			combat.guard_cast(clone, ab_re, now, wait)
			if enemy ~= nil and Entity.IsEntity(enemy) then
				ST.avoid_pos = Entity.GetAbsOrigin(enemy)
				ST.avoid_until = now + K.AVOID_FOR
			end
			ST.camp_idx = nil
			ST.target = nil
			ST.phase = "idle"
			ST.empty_since = 0
			ST.enemy_threat = nil
			ST.channel_until = now + wait
			return true
		end
	end
	return false
end

local function collect_illusions(me, clone, ctx)
	local out = {}
	local n = 0
	local ills = ctx.my_illusions
	for i = 1, #ills do
		local u = ills[i]
		if u ~= nil and u ~= me and u ~= clone and Entity.IsAlive(u)
			and NPC.GetUnitName(u) == K.HERO_NAME and NPC.IsIllusion(u) then
			n = n + 1
			out[n] = u
		end
	end
	return out, n
end

local function try_travel_blink(clone, pos, now, mana, hcfg)
	if not farm_item_on(hcfg, "blink") then return false end
	local origin = Entity.GetAbsOrigin(clone)
	local dist = combat.dist2d(origin.x, origin.y, pos.x, pos.y)
	if dist <= K.BLINK_MIN then return false end
	local it = find_item_key(clone, BLINK_KEYS, mana)
	if it == nil then return false end
	local rng = combat.cast_range(it, 1200)
	local jump = math.min(rng, dist - K.BLINK_SHORT)
	if jump < K.BLINK_MIN - K.BLINK_SHORT then return false end
	local dx, dy = pos.x - origin.x, pos.y - origin.y
	local dest = Vector(origin.x + dx / dist * jump, origin.y + dy / dist * jump, origin.z)
	if orders.cast_position(clone, it, dest, orders.PRIO.FARM, 0.16, 0.12, false, "x6_awf_blink") then
		ST.order_t = now + 0.08
		ST.target = nil
		return true
	end
	return false
end

local function try_bounty_rune(clone, ctx, hcfg, mana)
	if not hcfg.clone_farm_bounty then return false end
	local idle = ST.camp_idx == nil or ST.phase == "travel"
	if not idle then return false end
	if Runes.Count() == 0 then
		ST.rune = nil
		return false
	end
	local runes = Runes.GetAll()
	if runes == nil then return false end
	local now = ctx.now
	local origin = Entity.GetAbsOrigin(clone)
	local best, best_d = nil, K.RUNE_REACH
	for i = 1, #runes do
		local r = runes[i]
		if r ~= nil and Runes.Contains(r) and not Entity.IsDormant(r)
			and Rune.GetRuneType(r) == K.RUNE_BOUNTY and now >= (ST.rune_skip[r] or 0) then
			local rp = Entity.GetAbsOrigin(r)
			local d = combat.dist2d(origin.x, origin.y, rp.x, rp.y)
			if d < best_d then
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
	if best_d > K.BLINK_MIN and try_travel_blink(clone, rpos, now, mana, hcfg) then
		return true
	end
	if now >= ST.order_t and ctx.me_player ~= nil then
		ST.order_t = now + K.ORDER_GAP
		orders.prepare(ctx.me_player, K.ORDER_PICKUP_RUNE, best, rpos, nil, clone, orders.PRIO.FARM, 0.22, 0.15, false, "x6_awf_rune")
	end
	return true
end

local function is_valid_creep_target(c)
	return c ~= nil and Entity.IsEntity(c) and Entity.IsAlive(c) and not Entity.IsDormant(c)
		and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
		and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
		and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE)
end

local function is_legendary_flux(me, clone, ab_q)
	local beh = Ability.GetBehavior(ab_q, false) or 0
	if (beh & K.AB_POINT) ~= 0 then return true end
	if me ~= nil and combat.has_talent(me, "modifier_arc_warden_flux_7") then return true end
	if clone ~= nil and combat.has_talent(clone, "modifier_arc_warden_flux_7") then return true end
	return false
end

local function try_camp_items(clone, creeps, center, fattest, ctx, hcfg, mana)
	if not hcfg.clone_farm_items or #creeps == 0 or not combat.can_cast_items(clone) then return false end
	local now = ctx.now
	if now < ST.cast_t then return false end
	local origin = Entity.GetAbsOrigin(clone)
	local bonus = NPC.GetCastRangeBonus(clone) or 0

	local midas = farm_item_on(hcfg, "midas") and find_item_exact(clone, MIDAS_NAMES, mana) or nil
	if midas == nil and farm_item_on(hcfg, "midas") then
		local pm = NPC.GetItem(clone, MIDAS_PATROL, true)
		if pm ~= nil and (Item.GetCurrentCharges(pm) or 0) > 0 and item_ready(clone, pm, mana) then
			midas = pm
		end
	end
	if midas ~= nil then
		local m_rng = combat.cast_range(midas, 600) + bonus + 60
		local m_tgt, m_hp = nil, -1
		for i = 1, #creeps do
			local c = creeps[i]
			if is_valid_creep_target(c) and not NPC.IsAncient(c) and not NPC.IsRoshan(c)
				and not NPC.HasModifier(c, "modifier_waveupgrade_boss") and combat.unit_dist(clone, c) <= m_rng then
				local hp = Entity.GetMaxHealth(c) or 0
				if hp > m_hp then
					m_tgt, m_hp = c, hp
				end
			end
		end
		if m_tgt ~= nil then
			if try_octarine_first(clone, now, mana, hcfg) then return true end
			if orders.cast_target(clone, midas, m_tgt, orders.PRIO.FARM, 0.16, 0.10, false, "x6_awf_midas") then
				mark_cast(now, 0)
				return true
			end
		end
	end

	local dagon = farm_item_on(hcfg, "dagon") and find_item_frag(clone, DAGON_FRAGS, mana) or nil
	if dagon ~= nil and (#creeps >= 2 or (Entity.GetHealth(fattest) or 0) > 500) then
		local d_rng = combat.cast_range(dagon, 700) + bonus + 50
		local best, best_n = nil, 0
		for i = 1, #creeps do
			local c = creeps[i]
			if is_valid_creep_target(c) then
				local cp = Entity.GetAbsOrigin(c)
				if combat.dist2d(origin.x, origin.y, cp.x, cp.y) <= d_rng then
					local cnt = 0
					for j = 1, #creeps do
						local op = Entity.GetAbsOrigin(creeps[j])
						if combat.dist2d(cp.x, cp.y, op.x, op.y) <= K.DAGON_RADIUS then
							cnt = cnt + 1
						end
					end
					if cnt > best_n then
						best, best_n = c, cnt
					end
				end
			end
		end
		if best ~= nil then
			if try_octarine_first(clone, now, mana, hcfg) then return true end
			if orders.cast_target(clone, dagon, best, orders.PRIO.FARM, 0.16, 0.10, false, "x6_awf_dagon") then
				mark_cast(now, 0)
				return true
			end
		end
	end

	local self_it, self_key = find_item_key(clone, SELF_FARM_KEYS, mana, hcfg)
	if self_it ~= nil then
		if self_key == "shivas_guard" or self_key == "alchemist_gold_shiva" then
			if combat.dist2d(origin.x, origin.y, center.x, center.y) <= 750 and cast_item_self_or_no(clone, self_it, now, "x6_awf_it", orders.PRIO.FARM) then
				return true
			end
		elseif cast_item_self_or_no(clone, self_it, now, "x6_awf_it", orders.PRIO.FARM) then
			return true
		end
	end

	local pt_it, pt_key = find_item_key(clone, PT_FARM_KEYS, mana, hcfg)
	if pt_it ~= nil and ((Ability.GetBehavior(pt_it, false) or 0) & K.AB_POINT) ~= 0 then
		local rng = combat.cast_range(pt_it, 600) + bonus
		if combat.dist2d(origin.x, origin.y, center.x, center.y) <= rng then
			if orders.cast_position(clone, pt_it, center, orders.PRIO.FARM, 0.18, 0.10, false, "x6_awf_pit") then
				local cp = Ability.GetCastPoint(pt_it, true) or 0
				mark_cast(now, cp)
				if pt_key == "meteor_hammer" then
					ST.channel_until = ST.cast_t + 1.4
				end
				return true
			end
		end
	end
	return false
end

local function try_camp_spells(me, clone, creeps, center, fattest, near_dist, ctx, hcfg, mana)
	if not hcfg.clone_farm_spells or #creeps == 0 or not combat.can_cast_spells(clone) then return false end
	local now = ctx.now
	if now < ST.cast_t then return false end
	local origin = Entity.GetAbsOrigin(clone)
	local bonus = NPC.GetCastRangeBonus(clone) or 0

	local ab_e = NPC.GetAbility(clone, K.E)
	if combat.ability_ready(clone, ab_e, mana) and not combat.is_guarded(clone, ab_e, now) then
		local e_rng = combat.cast_range(ab_e, 2000) + bonus
		if combat.dist2d(origin.x, origin.y, center.x, center.y) <= e_rng then
			local cp = Ability.GetCastPoint(ab_e, true) or 0.3
			if orders.cast_position(clone, ab_e, center, orders.PRIO.FARM, cp + 0.08, 0.08, false, "x6_awf_e") then
				combat.guard_cast(clone, ab_e, now, 0.25)
				mark_cast(now, cp)
				return true
			end
		end
	end

	local atk_r = (NPC.GetAttackRange(clone) or 625) + (NPC.GetAttackRangeBonus(clone) or 0)
	local ab_w = NPC.GetAbility(clone, K.W)
	if near_dist <= atk_r + 100 and not NPC.HasModifier(clone, K.MOD_FIELD)
		and combat.ability_ready(clone, ab_w, mana) and not combat.is_guarded(clone, ab_w, now) then
		local beh = Ability.GetBehavior(ab_w, false) or 0
		local cp = Ability.GetCastPoint(ab_w, true) or 0.3
		local ok
		if (beh & K.AB_POINT) ~= 0 then
			local radius = combat.special(ab_w, "radius", 300)
			local dx, dy = origin.x - center.x, origin.y - center.y
			local len = math.sqrt(dx * dx + dy * dy)
			local pos = origin
			if len >= 1 then
				local k = math.max(0, radius - 70)
				pos = Vector(origin.x + dx / len * k, origin.y + dy / len * k, origin.z)
			end
			ok = orders.cast_position(clone, ab_w, pos, orders.PRIO.FARM, cp + 0.08, 0.08, false, "x6_awf_w")
		else
			ok = orders.cast_no_target(clone, ab_w, orders.PRIO.FARM, cp + 0.08, 0.08, false, "x6_awf_w")
		end
		if ok then
			combat.guard_cast(clone, ab_w, now, 0.25)
			mark_cast(now, cp)
			return true
		end
	end

	local ab_q = NPC.GetAbility(clone, K.Q)
	if fattest ~= nil and combat.ability_ready(clone, ab_q, mana) and not combat.is_guarded(clone, ab_q, now) then
		local beh = Ability.GetBehavior(ab_q, false) or 0
		local q_rng = combat.cast_range(ab_q, 600) + bonus + 50
		local cp = Ability.GetCastPoint(ab_q, true) or 0.3
		local ok = false
		if is_legendary_flux(me, clone, ab_q) then
			if combat.dist2d(origin.x, origin.y, center.x, center.y) <= q_rng - 40 then
				ok = orders.cast_position(clone, ab_q, center, orders.PRIO.FARM, cp + 0.08, 0.08, false, "x6_awf_q")
			end
		elseif (beh & K.AB_UNIT) ~= 0 and is_valid_creep_target(fattest) and combat.unit_dist(clone, fattest) <= q_rng
			and not NPC.HasModifier(fattest, "modifier_arc_warden_flux_custom_legendary") then
			ok = orders.cast_target(clone, ab_q, fattest, orders.PRIO.FARM, cp + 0.08, 0.08, false, "x6_awf_q")
		end
		if ok then
			combat.guard_cast(clone, ab_q, now, 0.25)
			mark_cast(now, cp)
			return true
		end
	end
	return false
end

local function estimate_clear_time(clone, creeps)
	local total_hp = 0
	for i = 1, #creeps do
		total_hp = total_hp + (Entity.GetHealth(creeps[i]) or 0)
	end
	local spa = math.max(0.2, NPC.GetSecondsPerAttack(clone, false) or 1.5)
	local dmg = math.max(1, NPC.GetTrueDamage(clone) or 60)
	return total_hp / (dmg / spa)
end

local function try_stack_or_refarm(clone, camp, creeps, ctx, hcfg, sec, minute)
	local now = ctx.now
	local origin = Entity.GetAbsOrigin(clone)
	if ST.phase == "pull" then
		if now - ST.pull_at >= 0.45 then
			ST.away_pos = farm_core.away_point(camp, origin)
			ST.phase = "away"
			ST.order_t = 0
		end
		return true
	end
	if ST.phase == "away" then
		if (minute ~= nil and minute > ST.stacked_min and sec ~= nil and sec >= 0.8) or now - ST.pull_at > 12 then
			ST.phase = "fight"
			ST.order_t = 0
			ST.target = nil
		elseif now >= ST.order_t and ST.away_pos ~= nil and ctx.me_player ~= nil then
			ST.order_t = now + K.ORDER_GAP
			orders.prepare(ctx.me_player, K.ORDER_MOVE, nil, ST.away_pos, nil, clone, orders.PRIO.FARM, 0.20, 0.12, false, "x6_awf_away")
		end
		return true
	end
	if not hcfg.clone_farm_stack or sec == nil or minute == nil or ST.stacked_min >= minute or #creeps == 0 then
		return false
	end
	local s_sec = hcfg.clone_farm_stack_sec or 53
	if sec < s_sec or sec >= math.max(s_sec + 2, K.STACK_LATEST) then
		return false
	end
	if sec + estimate_clear_time(clone, creeps) + K.RESTACK_GAP <= 60 then
		ST.stacked_min = minute
		return false
	end
	local nearest, best_d = nil, math.huge
	for i = 1, #creeps do
		local d = combat.unit_dist(clone, creeps[i])
		if d < best_d then
			nearest, best_d = creeps[i], d
		end
	end
	if nearest ~= nil and ctx.me_player ~= nil then
		ST.stacked_min = minute
		ST.phase = "pull"
		ST.pull_at = now
		ST.order_t = now + K.ORDER_GAP
		orders.attack(ctx.me_player, clone, nearest, orders.PRIO.FARM, 0.20, 0.12, false, "x6_awf_pull")
		return true
	end
	return false
end

local function step_attack_kite(me, clone, creeps, ctx, hcfg)
	local now = ctx.now
	local origin = Entity.GetAbsOrigin(clone)
	local target, best_d = nil, math.huge
	for i = 1, #creeps do
		local d = combat.unit_dist(clone, creeps[i])
		if d < best_d then
			target, best_d = creeps[i], d
		end
	end
	if target == nil or ctx.me_player == nil then return end

	local atk_r = (NPC.GetAttackRange(clone) or 625) + (NPC.GetAttackRangeBonus(clone) or 0)
		+ (NPC.GetHullRadius(clone) or 24) + (NPC.GetHullRadius(target) or 24)
	local anim_pt = NPC.GetAttackAnimPoint(clone) or 0.3
	local spa = math.max(0.2, NPC.GetSecondsPerAttack(clone, false) or 1.5)
	local ready_at = ST.launch_t + spa - anim_pt - (ctx.ping or 0.04)

	if ST.launch_t > ST.attack_t and now < ready_at and best_d <= atk_r + 60 then
		if ST.phase ~= "kite" then
			local excl = ST.camp_idx ~= nil and { [ST.camp_idx] = true } or nil
			local _, next_camp = farm_core.pick_camp(origin, now, {
				tiers = hcfg.clone_farm_tiers,
				avoid_pos = ST.avoid_pos,
				avoid_until = ST.avoid_until,
				avoid_r = K.AVOID_R,
				claims = ST.ill_claims,
				exclude = excl,
			})
			if next_camp ~= nil then
				local tpos = Entity.GetAbsOrigin(target)
				if tpos.z - origin.z <= K.HIGH_GROUND then
					local dx, dy = next_camp.x - origin.x, next_camp.y - origin.y
					local len = math.max(1, math.sqrt(dx * dx + dy * dy))
					local ms = NPC.GetMoveSpeed(clone) or 350
					local step = math.min(len, math.max(0, ready_at - now) * ms)
					local limit = (NPC.GetAttackRange(clone) or 625) + (NPC.GetAttackRangeBonus(clone) or 0)
						+ (NPC.GetHullRadius(clone) or 24) + (NPC.GetHullRadius(target) or 24) - K.RANGE_EDGE
					for _ = 1, 6 do
						local px = origin.x + dx / len * step
						local py = origin.y + dy / len * step
						if combat.dist2d(px, py, tpos.x, tpos.y) <= limit then break end
						step = step * 0.6
					end
					if step >= 40 then
						local dest = Vector(origin.x + dx / len * step, origin.y + dy / len * step, origin.z)
						ST.phase = "kite"
						ST.order_t = now + 0.25
						orders.prepare(ctx.me_player, K.ORDER_MOVE, nil, dest, nil, clone, orders.PRIO.FARM, 0.14, 0.08, false, "x6_awf_kite")
						return
					end
				end
			end
			ST.phase = "kite"
		end
		return
	end

	if ST.phase == "kite" or target ~= ST.target or now - ST.attack_t > 0.90 then
		if now >= ST.order_t or ST.phase == "kite" or target ~= ST.target then
			ST.phase = "fight"
			ST.target = target
			ST.attack_t = now
			ST.order_t = now + K.ORDER_GAP
			orders.attack(ctx.me_player, clone, target, orders.PRIO.FARM, 0.18, 0.10, false, "x6_awf_atk")
		end
	end
end

local function collect_camp_creeps(clone, camp)
	local creeps = farm_core.visible_neutrals(clone, camp.pos, camp.radius + K.CREEP_SEARCH_PAD)
	local tgt = ST.target
	if tgt ~= nil and Entity.IsEntity(tgt) and Entity.IsAlive(tgt) and not Entity.IsDormant(tgt)
		and NPC.IsNeutral(tgt) and NPC.IsVisible(tgt) and not NPC.HasState(tgt, K.STATE_INVULN)
		and combat.unit_dist(clone, tgt) <= K.TARGET_KEEP_R then
		local found = false
		for i = 1, #creeps do
			if creeps[i] == tgt then
				found = true
				break
			end
		end
		if not found then
			creeps[#creeps + 1] = tgt
		end
	end
	return creeps
end

function M.sync_clone(clone, now)
	if clone == nil then
		ST.owner = nil
		ST.camp_idx = nil
		ST.target = nil
		ST.phase = "idle"
		ST.away_pos = nil
		ST.rune = nil
		ST.fight = nil
		ST.anchor = nil
		ST.last_pos = nil
		ST.recheck_camp_t = 0
		return
	end
	if ST.owner ~= clone then
		local down = ST.prev_key
		local av_pos, av_until = ST.avoid_pos, ST.avoid_until
		M.reset()
		ST.owner = clone
		ST.prev_key = down
		if av_pos ~= nil and av_until ~= nil and (now or 0) < av_until then
			ST.avoid_pos = av_pos
			ST.avoid_until = av_until
		end
		ST.last_pos = Entity.GetAbsOrigin(clone)
		return
	end
	local origin = Entity.GetAbsOrigin(clone)
	if ST.last_pos ~= nil and combat.dist2d(origin.x, origin.y, ST.last_pos.x, ST.last_pos.y) > 900 then
		ST.camp_idx = nil
		ST.target = nil
		ST.phase = "idle"
		ST.away_pos = nil
		ST.recheck_camp_t = 0
	end
	ST.last_pos = origin
end

function M.fight_target(clone, ctx, hcfg)
	if not hcfg.clone_farm_fight then
		if ST.fight ~= nil then
			ST.fight = nil
			ST.anchor = nil
		end
		return nil
	end
	local now = ctx.now
	if now < ST.manual_until or now < ST.channel_until then return nil end
	local allowed = hcfg.clone_farm_enemies
	if now >= (ST.next_enemy or 0) or (ST.fight ~= nil and (not Entity.IsEntity(ST.fight)
		or (allowed ~= nil and allowed[NPC.GetUnitName(ST.fight)] == false)
		or not NPC.IsVisible(ST.fight) or not combat.is_valid_target(ST.fight))) then
		local best, best_d = nil, 900
		for i = 1, #ctx.enemies do
			local enemy = ctx.enemies[i]
			local uname = NPC.GetUnitName(enemy)
			if (allowed == nil or allowed[uname] ~= false)
				and NPC.IsVisible(enemy) and combat.is_valid_target(enemy)
				and not NPC.HasState(enemy, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
				and not NPC.HasState(enemy, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY) then
				local ex, ey = Entity.GetAbsOriginXYZ(enemy)
				local dist = combat.unit_dist(clone, enemy)
				if dist <= best_d and (ST.anchor == nil or combat.dist2d(ST.anchor.x, ST.anchor.y, ex, ey) <= 1200) then
					best = enemy
					best_d = dist
					if best == ST.fight then break end
				end
			end
		end
		local ended = (ST.fight ~= nil and best == nil)
		if (best ~= nil and ST.fight == nil) or ended then
			if ended then orders.cancel_pending_cast(clone) end
			ST.target = nil
			ST.camp_idx = nil
			ST.rune = nil
			ST.away_pos = nil
			ST.phase = "idle"
			ST.empty_since = 0
			ST.enemy_threat = nil
			ST.ill_tick = 0
			ST.wait_until = 0
			ST.pull_at = 0
		end
		if best ~= nil then ST.enemy_threat = nil end
		ST.fight = best
		ST.anchor = best ~= nil and (ST.anchor or Entity.GetAbsOrigin(clone)) or nil
		ST.next_enemy = now + (ended and 1.0 or 0.15)
	end
	return ST.fight
end

function M.tick(me, clone, ctx, hcfg)
	if clone == nil or me == nil then return false end
	local now = ctx.now
	if combat.is_combo_active(now) then
		return false
	end

	local ill_n = ST.ill_count
	if now >= ST.ill_tick then
		ST.ill_tick = now + K.TICK_GAP
		local ill_list
		ill_list, ill_n = collect_illusions(me, clone, ctx)
		ST.ill_count = ill_n
		local claims = {}
		if ST.camp_idx ~= nil then claims[ST.camp_idx] = true end
		if ill_n > 0 then
			farm_core.run_summons(clone, ill_list, ctx, {
				key = "aw_ills",
				mode = 1,
				max_dist = 2500,
				tiers = ILL_TIERS,
				claims = claims,
				dodge_stomp = false,
				pull_low_hp = false,
			})
		end
		ST.ill_claims = claims
	end

	if now < ST.manual_until or now < ST.channel_until then return false end
	if NPC.IsChannellingAbility(clone) or combat.is_unit_busy(clone) or orders.has_pending(clone) then return false end
	if now < ST.next_tick then return false end
	ST.next_tick = now + K.TICK_GAP

	if try_defense_and_reunion(clone, ctx, hcfg) then
		return true
	end
	if farm_core.dodge_centaur_stomp(clone, ctx, ST) then
		return false
	end

	local mana = NPC.GetMana(clone) or 0
	local claims = ST.ill_claims

	if ill_n == 0 and ST.camp_idx ~= nil and now >= ST.cast_t then
		local want_manta = farm_item_on(hcfg, "manta")
		local want_flicker = hcfg.clone_farm_spells == true
		if want_manta or want_flicker then
			local origin = Entity.GetAbsOrigin(clone)
			local sc_idx = farm_core.pick_camp(origin, now, {
				max_dist = K.MANTA_REACH,
				tiers = ILL_TIERS,
				claims = claims,
			})
			if sc_idx ~= nil then
				if want_manta then
					local manta = find_item_frag(clone, MANTA_FRAGS, mana)
					if manta ~= nil and cast_item_self_or_no(clone, manta, now, "x6_awf_manta", orders.PRIO.FARM) then
						return false
					end
				end
				if want_flicker then
					local ab_wl = NPC.GetAbility(clone, K.W_LEG)
					local w_mod = NPC.GetModifier(clone, K.MOD_FIELD_THINKER)
					if ab_wl ~= nil and not Ability.IsHidden(ab_wl) and combat.ability_ready(clone, ab_wl, mana)
						and w_mod ~= nil and ((Modifier.GetDieTime(w_mod) or 0) - now) <= K.FLICKER_LAST + (ctx.ping or 0.04) then
						local beh = Ability.GetBehavior(ab_wl, false) or 0
						local ok
						if (beh & K.AB_POINT) ~= 0 then
							ok = orders.cast_position(clone, ab_wl, Vector(origin.x + 1, origin.y, origin.z), orders.PRIO.FARM, 0.20, 0.10, false, "x6_awf_flicker")
						else
							ok = orders.cast_no_target(clone, ab_wl, orders.PRIO.FARM, 0.20, 0.10, false, "x6_awf_flicker")
						end
						if ok then
							mark_cast(now, 0.55)
							return false
						end
					end
				end
			end
		end
	end

	if try_bounty_rune(clone, ctx, hcfg, mana) then
		return false
	end

	local camps = farm_core.get_camps()
	if #camps == 0 then return false end
	local origin = Entity.GetAbsOrigin(clone)

	if ST.camp_idx == nil or not farm_core.is_camp_open(ST.camp_idx, now, hcfg.clone_farm_tiers, ST.avoid_pos, ST.avoid_until, K.AVOID_R, nil, nil) then
		ST.camp_idx = farm_core.pick_camp(origin, now, {
			tiers = hcfg.clone_farm_tiers,
			avoid_pos = ST.avoid_pos,
			avoid_until = ST.avoid_until,
			avoid_r = K.AVOID_R,
			claims = ST.ill_claims,
		})
		ST.phase = ST.camp_idx ~= nil and "travel" or "idle"
		ST.target = nil
		ST.empty_since = 0
		ST.recheck_camp_t = now + 1.0
	elseif ST.phase == "travel" and now >= (ST.recheck_camp_t or 0) then
		ST.recheck_camp_t = now + 1.0
		local cur_camp = camps[ST.camp_idx]
		local best_idx, _, best_d = farm_core.pick_camp(origin, now, {
			tiers = hcfg.clone_farm_tiers,
			avoid_pos = ST.avoid_pos,
			avoid_until = ST.avoid_until,
			avoid_r = K.AVOID_R,
			claims = ST.ill_claims,
		})
		if best_idx ~= nil and best_idx ~= ST.camp_idx and cur_camp ~= nil
			and best_d + 350 < combat.dist2d(origin.x, origin.y, cur_camp.x, cur_camp.y) then
			ST.camp_idx = best_idx
			ST.target = nil
			ST.empty_since = 0
		end
	end

	if ST.camp_idx == nil then
		local hpos = Entity.GetAbsOrigin(me)
		if combat.dist2d(origin.x, origin.y, hpos.x, hpos.y) > K.FOLLOW_GAP and now >= ST.order_t and ctx.me_player ~= nil then
			ST.order_t = now + K.ORDER_GAP
			orders.prepare(ctx.me_player, K.ORDER_MOVE, nil, hpos, nil, clone, orders.PRIO.FARM, 0.20, 0.15, false, "x6_awf_follow")
		end
		return false
	end

	local camp = camps[ST.camp_idx]
	local sec, minute = farm_core.get_clock()

	if ST.phase == "respawn" then
		if minute == nil or sec == nil or (minute > ST.wait_min and sec >= 0.5) or now > ST.wait_until then
			ST.phase = "travel"
			ST.order_t = 0
		elseif now >= ST.order_t and ctx.me_player ~= nil then
			local dx, dy = origin.x - camp.x, origin.y - camp.y
			local len = math.max(1, math.sqrt(dx * dx + dy * dy))
			local r = camp.radius + 60
			local wait_pos = Vector(camp.x + dx / len * r, camp.y + dy / len * r, camp.z)
			ST.order_t = now + K.ORDER_GAP
			orders.prepare(ctx.me_player, K.ORDER_MOVE, nil, wait_pos, nil, clone, orders.PRIO.FARM, 0.20, 0.12, false, "x6_awf_wait")
		end
		return false
	end

	local creeps = collect_camp_creeps(clone, camp)
	if #creeps > 0 then
		ST.empty_since = 0
	else
		local near_camp = combat.dist2d(origin.x, origin.y, camp.x, camp.y) <= math.max(camp.radius + K.CLEAR_DIST_PAD, K.CLEAR_DIST_MIN)
		if near_camp and FogOfWar.IsPointVisible(camp.pos) then
			if ST.phase == "fight" or ST.phase == "kite" then
				if (now - ST.launch_t) < K.LAUNCH_GRACE then
					return false
				end
				if ST.empty_since == 0 then
					ST.empty_since = now
					return false
				end
				if (now - ST.empty_since) < K.CLEAR_GRACE then
					return false
				end
			end
			ST.empty_since = 0
			if hcfg.clone_farm_stack and sec ~= nil and minute ~= nil and (60 - sec) <= K.RESTACK_WIN and ST.phase ~= "travel" then
				ST.phase = "respawn"
				ST.wait_min = minute
				ST.wait_until = now + K.RESTACK_WIN + 2.0
				ST.order_t = 0
				return false
			end
			farm_core.mark_cleared(ST.camp_idx, farm_core.next_spawn(now))
			ST.camp_idx = nil
			ST.target = nil
			ST.phase = "idle"
			return false
		end
		ST.empty_since = 0
		if try_travel_blink(clone, camp.pos, now, mana, hcfg) then return false end
		if hcfg.clone_farm_spells and now >= ST.cast_t then
			local ab_e = NPC.GetAbility(clone, K.E)
			if combat.ability_ready(clone, ab_e, mana) and not combat.is_guarded(clone, ab_e, now) then
				local e_rng = combat.cast_range(ab_e, 2000) + (NPC.GetCastRangeBonus(clone) or 0)
				local camp_d = combat.dist2d(origin.x, origin.y, camp.x, camp.y)
				local atk_r = (NPC.GetAttackRange(clone) or 625) + 100
				if camp_d <= e_rng and camp_d > atk_r then
					local cp = Ability.GetCastPoint(ab_e, true) or 0.3
					if orders.cast_position(clone, ab_e, camp.pos, orders.PRIO.FARM, cp + 0.08, 0.08, false, "x6_awf_te") then
						combat.guard_cast(clone, ab_e, now, 0.60)
						mark_cast(now, cp)
						return false
					end
				end
			end
		end
		if now >= ST.order_t and ctx.me_player ~= nil then
			ST.order_t = now + K.ORDER_GAP
			orders.prepare(ctx.me_player, K.ORDER_MOVE, nil, camp.pos, nil, clone, orders.PRIO.FARM, 0.20, 0.15, false, "x6_awf_mv")
		end
		return false
	end

	if ST.phase == "travel" then
		ST.phase = "fight"
	end

	if try_stack_or_refarm(clone, camp, creeps, ctx, hcfg, sec, minute) then
		return false
	end

	local center = farm_core.centroid(creeps, camp.pos)
	local fattest = farm_core.fattest(creeps)
	local near_dist = math.huge
	for i = 1, #creeps do
		local d = combat.unit_dist(clone, creeps[i])
		if d < near_dist then near_dist = d end
	end

	if try_camp_items(clone, creeps, center, fattest, ctx, hcfg, mana) then return false end
	if try_camp_spells(me, clone, creeps, center, fattest, near_dist, ctx, hcfg, mana) then return false end
	step_attack_kite(me, clone, creeps, ctx, hcfg)
	return false
end

function M.reset()
	ST.owner = nil
	ST.fight = nil
	ST.anchor = nil
	ST.next_enemy = 0
	ST.last_pos = nil
	ST.recheck_camp_t = 0
	ST.prev_key = false
	ST.next_tick = 0
	ST.order_t = 0
	ST.cast_t = 0
	ST.attack_t = -10
	ST.launch_t = -10
	ST.manual_until = 0
	ST.enemy_threat = nil
	ST.avoid_pos = nil
	ST.avoid_until = 0
	ST.camp_idx = nil
	ST.target = nil
	ST.phase = "idle"
	ST.stacked_min = -1
	ST.pull_at = 0
	ST.away_pos = nil
	ST.wait_min = -1
	ST.wait_until = 0
	ST.rune = nil
	ST.rune_at = 0
	ST.rune_skip = {}
	ST.stomp_t = 0
	ST.ill_claims = {}
	ST.ill_count = 0
	ST.ill_tick = 0
	ST.channel_until = 0
	ST.empty_since = 0
end

return M
