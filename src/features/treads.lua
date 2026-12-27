local cfg = use("core.cfg")
local umbrella = use("core.umbrella")
local ctx = use("core.ctx")
local log = use("core.log")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local ITEM_PFX = "it" .. "em_"

local K = {
	ITEM_CUSTOM_PT = ITEM_PFX .. "power_treads_custom",
	ITEM_ADAPTIVE = ITEM_PFX .. "adaptive_boots_custom",
	ITEM_VANILLA = ITEM_PFX .. "power_treads",
	MOD_CUSTOM_PT = "modifier_" .. ITEM_PFX .. "power_treads_custom",
	MOD_ADAPTIVE = "modifier_" .. ITEM_PFX .. "adaptive_boots_custom",
	MOD_CLONE = "modifier_arc_warden_tempest_double",
	MOD_CLONE_CUSTOM = "modifier_arc_warden_tempest_double_custom",
	M_STR = 0,
	M_INT = 1,
	M_AGI = 2,
	ATTR_TO_MODE = {
		[0] = 0,
		[1] = 2,
		[2] = 1,
	},
	HEAL_ITEMS = {
		magic_stick = true,
		magic_wand = true,
		holy_locket = true,
		bottle = true,
		mekansm = true,
		guardian_greaves = true,
		faerie_fire = true,
		arcane_boots = true,
		mana_draught = true,
		essence_ring = true,
	},
	CAST_ORDERS = {
		[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION] = true,
		[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET] = true,
		[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET_TREE] = true,
		[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET] = true,
		[Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE] = true,
	},
	BLOCK_STATES = {
		Enum.ModifierState.MODIFIER_STATE_STUNNED,
		Enum.ModifierState.MODIFIER_STATE_HEXED,
		Enum.ModifierState.MODIFIER_STATE_NIGHTMARED,
		Enum.ModifierState.MODIFIER_STATE_FEARED,
		Enum.ModifierState.MODIFIER_STATE_TAUNTED,
		Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME,
		Enum.ModifierState.MODIFIER_STATE_INVULNERABLE,
		Enum.ModifierState.MODIFIER_STATE_MUTED,
		Enum.ModifierState.MODIFIER_STATE_FROZEN,
		Enum.ModifierState.MODIFIER_STATE_INVISIBLE,
	},
	SKIP_CAST_KEYS = {
		invis_sword = true,
		silver_edge = true,
		glimmer_cape = true,
		shadow_amulet = true,
		nyx_assassin_vendetta = true,
		templar_assassin_meld = true,
		sandking_sand_storm = true,
		phantom_assassin_blur = true,
		invoker_ghost_walk = true,
		slark_shadow_dance = true,
		hoodwink_decoy = true,
		tpscroll = true,
		travel_boots = true,
		travel_boots_2 = true,
	},
	FADE_MODS = {
		["modifier_" .. ITEM_PFX .. "invisibility_edge_windwalk"] = true,
		["modifier_" .. ITEM_PFX .. "silver_edge_windwalk"] = true,
		["modifier_" .. ITEM_PFX .. "glimmer_cape_fade"] = true,
		["modifier_" .. ITEM_PFX .. "glimmer_cape_custom_active"] = true,
		["modifier_" .. ITEM_PFX .. "shadow_amulet_fade"] = true,
		[ITEM_PFX .. "invis_sword_custom_surge"] = true,
		[ITEM_PFX .. "silver_edge_custom_surge"] = true,
		[ITEM_PFX .. "silver_edge_custom_blur"] = true,
		modifier_invoker_ghost_walk_custom = true,
		modifier_slark_shadow_dance_custom = true,
		modifier_sniper_headshot_custom_invis = true,
		modifier_hoodwink_bushwhack_custom_legendary_invis = true,
		modifier_sandking_sand_storm_custom_fade = true,
		modifier_furion_innate_custom_tree = true,
		modifier_nyx_assassin_vendetta_custom = true,
		modifier_phantom_assassin_phantom_blur = true,
		modifier_templar_assassin_meld_custom_buff = true,
	},
}

local ST = {
	units = {},
}

local function reset_unit_state(u)
	u.last_cast_ab = nil
	u.last_cast_t = 0
	u.deferred = nil
	u.restore_at = 0
	u.max_restore_at = 0
	u.cast_ab = nil
	u.saved_stat = nil
	u.expected_stat = nil
	u.expected_until = 0
	u.click2_at = 0
	u.click2_pt = nil
	u.verify_stat = nil
	u.verify_at = 0
	u.verify_left = 0
end

local function get_unit_state(unit)
	local idx = Entity.GetIndex(unit)
	local u = ST.units[idx]
	if u == nil or u.unit ~= unit then
		u = {
			unit = unit,
			item = nil,
			kind = nil,
			next_scan_t = 0,
			restore_at = 0,
			max_restore_at = 0,
			cast_ab = nil,
			saved_stat = nil,
			expected_stat = nil,
			expected_until = 0,
			click2_at = 0,
			click2_pt = nil,
			verify_stat = nil,
			verify_at = 0,
			verify_left = 0,
			last_cast_ab = nil,
			last_cast_t = 0,
		}
		ST.units[idx] = u
	end
	return u
end

local function is_my_treads_unit(unit, me)
	if unit == nil or me == nil then return false end
	if unit == me then return true end
	if not Entity.IsEntity(unit) or not Entity.IsAlive(unit) or not Entity.IsSameTeam(unit, me) then
		return false
	end
	local mod = NPC.GetModifier(unit, K.MOD_CLONE_CUSTOM) or NPC.GetModifier(unit, K.MOD_CLONE)
	if mod ~= nil and (Entity.GetOwner(unit) == me or Modifier.GetCaster(mod) == me) then
		return true
	end
	if NPC.IsHero(unit) and not NPC.IsIllusion(unit) then
		if Entity.GetOwner(unit) == me then return true end
		if ctx.me_pid ~= nil and Hero.GetPlayerID(unit) == ctx.me_pid then return true end
	end
	return false
end

local function safe_to_toggle(u, unit)
	if unit == nil or not Entity.IsAlive(unit) then
		return false
	end
	if NPC.HasState(unit, Enum.ModifierState.MODIFIER_STATE_INVISIBLE)
		or NPC.HasAnyModifier(unit, K.FADE_MODS) then
		u.restore_at = 0
		u.click2_at = 0
		u.click2_pt = nil
		u.expected_stat = nil
		u.deferred = nil
		return false
	end
	if NPC.IsChannellingAbility(unit) then
		if u.restore_at > 0 and not u.deferred then
			u.deferred = true
			log.info("treads deferred", { unit = unit == ctx.me and "me" or "clone", saved = u.saved_stat })
		end
		if u.click2_at > 0 then
			u.click2_at = 0
			u.click2_pt = nil
			u.expected_stat = nil
		end
		return false
	end
	local states = K.BLOCK_STATES
	for i = 1, #states do
		if NPC.HasState(unit, states[i]) then return false end
	end
	return true
end

local function find_treads(u, unit, now, force)
	if u.item ~= nil and (not Entity.IsAbility(u.item) or Ability.GetOwner(u.item) ~= unit or not Item.IsItemEnabled(u.item)) then
		u.item = nil
		u.kind = nil
		u.next_scan_t = 0
		reset_unit_state(u)
	end
	if (u.item ~= nil or not force) and now < u.next_scan_t then
		return u.item
	end
	u.next_scan_t = now + 0.25

	local prev = u.item
	local found, kind = nil, nil
	local pt_c = NPC.GetItem(unit, K.ITEM_CUSTOM_PT, true)
	if pt_c ~= nil then
		found = pt_c
		kind = "custom_pt"
	else
		local ad = NPC.GetItem(unit, K.ITEM_ADAPTIVE, true)
		if ad ~= nil then
			found = ad
			kind = "adaptive"
		else
			local pt_v = NPC.GetItem(unit, K.ITEM_VANILLA, true)
			if pt_v ~= nil then
				found = pt_v
				kind = "vanilla"
			end
		end
	end

	u.item = found
	u.kind = kind
	if found ~= prev then
		reset_unit_state(u)
	end
	return found
end

local function vanilla_switcher_on(u)
	return u.kind == "vanilla" and umbrella.pt
end

local function read_real_stat(u, unit, pt)
	if u.kind == "custom_pt" then
		local m = NPC.GetModifier(unit, K.MOD_CUSTOM_PT)
		if m == nil then return nil end
		local sc = Modifier.GetStackCount(m)
		if sc == 0 or sc == 1 or sc == 2 then return sc end
		return nil
	end
	if u.kind == "adaptive" then
		local m = NPC.GetModifier(unit, K.MOD_ADAPTIVE)
		if m == nil then return nil end
		local sc = Modifier.GetStackCount(m)
		if sc == 0 or sc == 1 or sc == 2 then return sc end
		return nil
	end
	if u.kind == "vanilla" then
		local s = PowerTreads.GetStats(pt)
		return s ~= nil and K.ATTR_TO_MODE[s] or nil
	end
	return nil
end

local function effective_stat(u, unit, pt, now)
	if u.expected_stat ~= nil and now < u.expected_until then
		return u.expected_stat
	end
	return read_real_stat(u, unit, pt)
end

local function issue_click(unit, pt)
	local pl = ctx.me_player
	if pl ~= nil then
		Player.PrepareUnitOrders(
			pl,
			Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET,
			nil,
			Vector(0, 0, 0),
			pt,
			Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
			unit,
			false,
			false,
			false,
			true,
			"x6_treads",
			false
		)
	elseif unit == ctx.me then
		Ability.CastNoTarget(pt, false, false, true, "x6_treads")
	end
end

local function switch_now(u, unit, pt, want, now)
	if want == nil or want < 0 or want > 2 then return false, nil, 0 end
	local cur = effective_stat(u, unit, pt, now)
	if cur == nil or cur == want then return false, cur, 0 end
	local clicks = (want - cur) % 3
	if clicks == 0 then return false, cur, 0 end

	u.click2_at = 0
	u.click2_pt = nil
	issue_click(unit, pt)
	if clicks == 2 then
		u.click2_at = now + 0.034
		u.click2_pt = pt
	end

	u.expected_stat = want
	u.expected_until = now + math.max(clicks == 2 and 0.30 or 0.22, (ctx.ping or 0) * 2 + 0.10)
	return true, cur, clicks
end

local function choose_want(u, unit, icfg, key, ab, cur)
	if u.kind == "adaptive" then
		if icfg.treads_heal and key == "soul_ring" then
			return cur ~= K.M_STR and K.M_STR or nil
		end
		if icfg.treads_heal and K.HEAL_ITEMS[key] then
			if cur ~= K.M_INT then return nil end
			local hp = Entity.GetHealth(unit) or 1
			local max_hp = math.max(1, Entity.GetMaxHealth(unit) or 1)
			local mp = NPC.GetMana(unit) or 0
			local max_mp = math.max(1, NPC.GetMaxMana(unit) or 1)
			if (hp / max_hp) >= 0.98 and (mp / max_mp) >= 0.98 then return nil end
			return K.M_AGI
		end
		if icfg.treads_cast and (Ability.GetManaCost(ab) or 0) >= 15 then
			return cur == K.M_AGI and K.M_STR or nil
		end
		return nil
	end

	if icfg.treads_heal and key == "soul_ring" then
		return K.M_STR
	end
	if icfg.treads_heal and K.HEAL_ITEMS[key] then
		local hp = Entity.GetHealth(unit) or 1
		local max_hp = math.max(1, Entity.GetMaxHealth(unit) or 1)
		local mp = NPC.GetMana(unit) or 0
		local max_mp = math.max(1, NPC.GetMaxMana(unit) or 1)
		if (hp / max_hp) >= 0.98 and (mp / max_mp) >= 0.98 then return nil end
		return K.M_AGI
	end
	if icfg.treads_cast and (Ability.GetManaCost(ab) or 0) >= 15 then
		return K.M_INT
	end
	return nil
end

local function handle_ability(unit, ab, now, is_staged)
	local icfg = cfg.v.items
	if not icfg.treads_en or ab == nil or not is_my_treads_unit(unit, ctx.me) then return 0 end
	local u = get_unit_state(unit)
	if u.last_cast_ab == ab and (now - u.last_cast_t) < 0.24 then return 0 end
	local pt = find_treads(u, unit, now, true)
	if pt == nil or ab == pt or vanilla_switcher_on(u) then return 0 end
	if not Entity.IsAbility(pt) or not Item.IsItemEnabled(pt) or not safe_to_toggle(u, unit) then return 0 end

	u.last_cast_ab = ab
	u.last_cast_t = now

	local key = combat.normalize_name(Ability.GetName(ab))
	if K.SKIP_CAST_KEYS[key] then return 0 end
	if Ability.IsPassive(ab, false) or (Ability.GetCooldown(ab) or 0) > 0 then return 0 end

	local cur = effective_stat(u, unit, pt, now)
	if cur == nil then return 0 end
	local want = choose_want(u, unit, icfg, key, ab, cur)
	if want == nil then return 0 end

	local cp = math.min(0.55, Ability.GetCastPoint(ab, true) or 0)
	local ping = ctx.ping or 0

	if cur == want then
		if u.restore_at > 0 then
			u.restore_at = math.max(u.restore_at, now + cp + ping + 0.16)
			u.max_restore_at = math.max(u.max_restore_at, now + cp + ping + 0.85)
			u.cast_ab = ab
		end
		return (is_staged and u.click2_at > 0) and 1 or 0
	end

	if u.restore_at == 0 then
		u.saved_stat = u.verify_stat or cur
	end
	if u.click2_at > 0 and u.click2_pt == pt and u.expected_stat ~= nil then
		u.expected_stat = (u.expected_stat + 2) % 3
		u.click2_at = 0
		u.click2_pt = nil
		if u.expected_stat == want then
			u.cast_ab = ab
			u.verify_stat = nil
			u.restore_at = now + cp + ping + 0.16
			u.max_restore_at = now + cp + ping + 0.85
			return 0
		end
	end
	local ok, from_stat, clicks = switch_now(u, unit, pt, want, now)
	if ok then
		local stage_pad = is_staged and (clicks >= 2 and 0.07 or 0.035) or 0
		u.cast_ab = ab
		u.restore_at = now + stage_pad + cp + ping + 0.16
		u.max_restore_at = now + stage_pad + cp + ping + 0.85
		u.verify_stat = nil
		log.info("treads switch", {
			unit = (unit == ctx.me) and "me" or "clone",
			kind = u.kind,
			ab = key,
			from = from_stat,
			to = want,
			clicks = clicks,
			saved = u.saved_stat,
		})
		return clicks
	end
	return 0
end

function M.before_cast(unit, ab)
	if not cfg.v.items.treads_en or unit == nil then return 0 end
	return handle_ability(unit, ab, ctx.now, true)
end

function M.on_order(data)
	if not cfg.v.items.treads_en or data == nil then return true end
	if data.queue or data.identifier == "x6_treads" then return true end
	if not K.CAST_ORDERS[data.order] then
		if data.npc and (data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_STOP or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION)
			and (not data.identifier or data.identifier == "") and orders.cancel_pending_cast(data.npc) then
			log.info("treads staged cast cancelled", { unit = data.npc == ctx.me and "me" or "clone" })
		end
		return true
	end
	local unit = data.npc or ctx.me
	if not is_my_treads_unit(unit, ctx.me) then return true end
	local u = get_unit_state(unit)
	local ab = data.ability
	if ab ~= nil and ab == u.item then
		reset_unit_state(u)
		return true
	end
	if ab ~= nil and (data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION
		or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET
		or data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET_TREE) then
		local base_rng = combat.cast_range(ab, 0)
		if base_rng > 0 then
			local max_rng = base_rng + (NPC.GetCastRangeBonus(unit) or 0) + 120
			local ux, uy = Entity.GetAbsOriginXYZ(unit)
			if data.target ~= nil and Entity.IsEntity(data.target) then
				local tx, ty = Entity.GetAbsOriginXYZ(data.target)
				if combat.dist2d(ux, uy, tx, ty) > max_rng then return true end
			elseif data.position ~= nil then
				if combat.dist2d(ux, uy, data.position.x, data.position.y) > max_rng then return true end
			end
		end
	end
	handle_ability(unit, ab, ctx.now)
	return true
end

local function tick_unit(u, unit, c, icfg)
	local now = c.now
	local pt = find_treads(u, unit, now)
	if pt == nil or vanilla_switcher_on(u) or not Item.IsItemEnabled(pt) or not safe_to_toggle(u, unit) then return end

	if u.click2_at > 0 then
		if now < u.click2_at then return end
		if now > u.click2_at + 0.22 then
			u.click2_at = 0
			u.click2_pt = nil
			u.expected_stat = nil
			log.info("treads expired second click", { kind = u.kind, saved = u.saved_stat })
			return
		end
		local target_pt = u.click2_pt
		u.click2_at = 0
		u.click2_pt = nil
		if target_pt == pt and Entity.IsAbility(pt) then
			issue_click(unit, pt)
			orders.lock_soft(unit, orders.PRIO.COMBO, now, 0.04)
		end
		return
	end

	if orders.has_pending(unit) then return end
	u.deferred = nil

	local low_hp = icfg.treads_low_hp or 30
	if low_hp > 0 then
		local hp = Entity.GetHealth(unit) or 1
		local max_hp = math.max(1, Entity.GetMaxHealth(unit) or 1)
		if (hp * 100 / max_hp) <= low_hp then
			local enemies = c.enemies
			for i = 1, #enemies do
				local e = enemies[i]
				if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and combat.unit_dist(unit, e) <= 1000 then
					local cur = effective_stat(u, unit, pt, now)
					if cur ~= nil and cur ~= K.M_STR then
						if switch_now(u, unit, pt, K.M_STR, now) then
							orders.lock_soft(unit, orders.PRIO.COMBO, now, 0.04)
						end
					end
					u.restore_at = 0
					u.cast_ab = nil
					u.verify_stat = nil
					return
				end
			end
		end
	end

	if u.restore_at > 0 then
		local ab_cd = (u.cast_ab ~= nil and Entity.IsAbility(u.cast_ab)) and (Ability.GetCooldown(u.cast_ab) or 0) or 0
		if u.cast_ab ~= nil and Entity.IsAbility(u.cast_ab) and Ability.IsInAbilityPhase(u.cast_ab) then
			return
		end
		local cast_done = ab_cd > 0 and now >= u.expected_until
		if cast_done or (now >= u.restore_at and now >= u.expected_until) then
			local real = read_real_stat(u, unit, pt)
			if real == nil then
				if now < u.max_restore_at + 1.0 then return end
				log.info("treads restore unavailable", { kind = u.kind, saved = u.saved_stat })
				reset_unit_state(u)
				return
			end
			u.restore_at = 0
			u.max_restore_at = 0
			u.cast_ab = nil
			local mode = icfg.treads_default
			if mode == nil then mode = 1 end
			local want = nil
			if mode == 0 then
				if u.kind == "adaptive" then
					want = u.saved_stat
				else
					local pa = Hero.GetPrimaryAttribute(unit)
					want = (pa ~= nil and K.ATTR_TO_MODE[pa]) or u.saved_stat or K.M_STR
				end
			elseif mode == 1 then
				want = u.saved_stat
			elseif mode == 2 then
				want = K.M_STR
			elseif mode == 3 then
				want = K.M_AGI
			elseif mode == 4 then
				want = K.M_INT
			end
			if want ~= nil then
				local ok = switch_now(u, unit, pt, want, now)
				if ok then
					orders.lock_soft(unit, orders.PRIO.COMBO, now, 0.04)
					u.verify_stat = want
					u.verify_at = now + (c.ping or 0) + 0.22
					u.verify_left = 2
					log.info("treads restore", {
						unit = (unit == c.me) and "me" or "clone",
						kind = u.kind,
						to = want,
						mode = mode,
					})
				end
			end
		end
	end

	if u.verify_stat ~= nil and u.click2_at == 0 and now >= u.verify_at and now >= u.expected_until then
		local real = read_real_stat(u, unit, pt)
		if real ~= nil and real ~= u.verify_stat and u.verify_left > 0 then
			u.verify_left = u.verify_left - 1
			if switch_now(u, unit, pt, u.verify_stat, now) then
				orders.lock_soft(unit, orders.PRIO.COMBO, now, 0.04)
			end
			u.verify_at = now + (c.ping or 0) + 0.22
		else
			u.verify_stat = nil
		end
	end
end

function M.on_update(c)
	local icfg = cfg.v.items
	if not icfg.treads_en or not c.in_game or c.me == nil then
		if next(ST.units) then ST.units = {} end
		return
	end

	local me = c.me
	if c.me_alive then get_unit_state(me) end

	local allies = c.allies
	if allies ~= nil then
		for i = 1, #allies do
			local a = allies[i]
			if a ~= nil and a ~= me and is_my_treads_unit(a, me) then
				get_unit_state(a)
			end
		end
	end

	for idx, u in pairs(ST.units) do
		local unit = u.unit
		if unit == nil or not Entity.IsEntity(unit) or not Entity.IsAlive(unit) then
			ST.units[idx] = nil
		else
			tick_unit(u, unit, c, icfg)
		end
	end
end

local function waiting_click(unit)
	local u = ST.units[Entity.GetIndex(unit)]
	return u ~= nil and u.unit == unit and u.click2_at > 0
end

function M.init()
	orders.set_pre_cast(M.before_cast, waiting_click)
end

function M.on_game_end()
	ST.units = {}
end

return M
