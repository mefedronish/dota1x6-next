local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local ITEM_PFX = "it" .. "em_"

local K = {
	ITEM_PHASE_CUSTOM = ITEM_PFX .. "phase_boots_custom",
	ITEM_PHASE = ITEM_PFX .. "phase_boots",
	ITEM_BOTTLE_CUSTOM = ITEM_PFX .. "bottle_custom",
	ITEM_BOTTLE_VANILLA = ITEM_PFX .. "bottle",
	MOD_BOTTLE_CUSTOM = "modifier_" .. ITEM_PFX .. "bottle_custom_regen",
	MOD_BOTTLE_VANILLA = "modifier_bottle_regeneration",
	MOD_FOUNTAIN = "modifier_fountain_aura_buff",
	TREE_CUTTERS = {
		ITEM_PFX .. "bfury_custom",
		ITEM_PFX .. "bfury",
		ITEM_PFX .. "quelling_blade",
		ITEM_PFX .. "tango",
		ITEM_PFX .. "tango_single",
	},
	SLOT_LOOT = {
		[ITEM_PFX .. "aegis"] = true,
		[ITEM_PFX .. "cheese"] = true,
		[ITEM_PFX .. "refresher_shard"] = true,
		[ITEM_PFX .. "rapier_custom"] = true,
		[ITEM_PFX .. "rapier"] = true,
		[ITEM_PFX .. "gem_custom"] = true,
		[ITEM_PFX .. "gem"] = true,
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
	phase_it = nil,
	bottle_c = nil,
	bottle_v = nil,
	last_me = nil,
	next_phase_scan = 0,
	next_bottle_scan = 0,
	next_snatch_t = 0,
	next_sprout_t = 0,
	next_bottle_t = 0,
}

local function is_blocked(me)
	if me == nil or not Entity.IsAlive(me) then return true end
	if NPC.IsChannellingAbility(me) or NPC.HasAnyModifier(me, K.FADE_MODS) then
		return true
	end
	local states = K.BLOCK_STATES
	for i = 1, #states do
		if NPC.HasState(me, states[i]) then return true end
	end
	return false
end

local function has_free_slot(me)
	for i = 0, 5 do
		if NPC.GetItemByIndex(me, i) == nil then
			return true
		end
	end
	return false
end

local function try_phase_boots(me, c, icfg)
	if not icfg.phase_en or not NPC.IsRunning(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED) then
		return false
	end
	if me ~= ST.last_me or c.now >= ST.next_phase_scan or (ST.phase_it ~= nil and not Entity.IsAbility(ST.phase_it)) then
		ST.last_me = me
		ST.next_phase_scan = c.now + 0.40
		ST.phase_it = NPC.GetItem(me, K.ITEM_PHASE_CUSTOM, true) or NPC.GetItem(me, K.ITEM_PHASE, true)
	end
	local pb = ST.phase_it
	if pb ~= nil and Entity.IsAbility(pb) and Item.IsItemEnabled(pb) and Ability.IsReady(pb) then
		return orders.cast_no_target(me, pb, orders.PRIO.UTILITY, 0.03, 0.20, false, "x6_phase")
	end
	return false
end

local function try_snatch(me, c)
	if not cfg.v.utility.enabled or not cfg.v.utility.snatch or c.now < ST.next_snatch_t or combat.is_combo_active(c.now) then
		return false
	end
	ST.next_snatch_t = c.now + 0.12

	if Runes.Count() > 0 then
		local runes = Runes.GetAll()
		for i = 1, #runes do
			local r = runes[i]
			if r ~= nil and Entity.IsEntity(r) then
				local rx, ry = Entity.GetAbsOriginXYZ(r)
				if combat.dist2d(c.me_x, c.me_y, rx, ry) <= 240 then
					return orders.prepare(c.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_PICKUP_RUNE, r, nil, nil, me, orders.PRIO.UTILITY, 0.06, 0.14, false, "x6_snatch_rune")
				end
			end
		end
	end

	if PhysicalItems.Count() > 0 then
		local phys_list = PhysicalItems.GetAll()
		for i = 1, #phys_list do
			local phys = phys_list[i]
			if phys ~= nil and Entity.IsEntity(phys) then
				local px, py = Entity.GetAbsOriginXYZ(phys)
				if combat.dist2d(c.me_x, c.me_y, px, py) <= 240 then
					local it = PhysicalItem.GetItem(phys)
					local iname = it ~= nil and Ability.GetName(it) or ""
					if K.SLOT_LOOT[iname] and has_free_slot(me) then
						return orders.prepare(c.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_PICKUP_ITEM, phys, nil, nil, me, orders.PRIO.UTILITY, 0.06, 0.14, false, "x6_snatch_item")
					end
				end
			end
		end
	end
	return false
end

local function try_sprout_escape(me, c)
	if not cfg.v.utility.enabled or not cfg.v.utility.sprout_escape or c.now < ST.next_sprout_t then
		return false
	end
	if c.me_name == "npc_dota_hero_furion" or TempTrees.Count() == 0 then
		return false
	end
	local trees = TempTrees.InRadius(Vector(c.me_x, c.me_y, c.me_z), 265)
	local active_n = 0
	for i = 1, #trees do
		local t = trees[i]
		if t ~= nil and Tree.IsActive(t) then
			active_n = active_n + 1
		end
	end
	if active_n < 4 then return false end

	local cutter = nil
	local cutters = K.TREE_CUTTERS
	for i = 1, #cutters do
		local it = NPC.GetItem(me, cutters[i], true)
		if it ~= nil and Entity.IsAbility(it) and Item.IsItemEnabled(it) and Ability.IsReady(it) then
			cutter = it
			break
		end
	end
	if cutter == nil then return false end

	local cur = Input.GetWorldCursorPos()
	local ref_x = cur ~= nil and cur.x or c.me_x
	local ref_y = cur ~= nil and cur.y or c.me_y
	local best_tree, best_d = nil, math.huge
	for i = 1, #trees do
		local t = trees[i]
		if t ~= nil and Tree.IsActive(t) then
			local tx, ty = Entity.GetAbsOriginXYZ(t)
			if combat.dist2d(c.me_x, c.me_y, tx, ty) <= 360 then
				local d = combat.dist2d(ref_x, ref_y, tx, ty)
				if d < best_d then
					best_d = d
					best_tree = t
				end
			end
		end
	end
	if best_tree ~= nil and orders.cast_tree(c.me_player, me, cutter, best_tree, orders.PRIO.DODGE, 0.06, 0.20) then
		ST.next_sprout_t = c.now + 0.45
		return true
	end
	return false
end

local function ensure_bottles(me, now)
	if me ~= ST.last_me then
		ST.last_me = me
		ST.next_phase_scan = 0
		ST.next_bottle_scan = 0
		ST.phase_it = nil
		ST.bottle_c = nil
		ST.bottle_v = nil
	end
	if now >= ST.next_bottle_scan
		or (ST.bottle_c ~= nil and not Entity.IsAbility(ST.bottle_c))
		or (ST.bottle_v ~= nil and not Entity.IsAbility(ST.bottle_v)) then
		ST.bottle_c = NPC.GetItem(me, K.ITEM_BOTTLE_CUSTOM, true)
		ST.bottle_v = NPC.GetItem(me, K.ITEM_BOTTLE_VANILLA, true)
		ST.next_bottle_scan = now + ((ST.bottle_c ~= nil or ST.bottle_v ~= nil) and 0.50 or 0.75)
	end
end

local function try_bottle(me, c, icfg)
	if not icfg.bottle_en or c.now < ST.next_bottle_t then return false end
	ensure_bottles(me, c.now)
	if ST.bottle_c == nil and ST.bottle_v == nil then return false end
	if NPC.HasModifier(me, K.MOD_BOTTLE_CUSTOM) or NPC.HasModifier(me, K.MOD_BOTTLE_VANILLA) then
		return false
	end
	local hp = Entity.GetHealth(me) or 1
	local max_hp = math.max(1, Entity.GetMaxHealth(me) or 1)
	local mana = NPC.GetMana(me) or 0
	local max_mana = math.max(1, NPC.GetMaxMana(me) or 1)
	local hp_pct = hp * 100 / max_hp
	local mana_pct = mana * 100 / max_mana
	local th = icfg.bottle_pct or 70

	local bt_c = ST.bottle_c
	if bt_c ~= nil and Entity.IsAbility(bt_c) and Item.IsItemEnabled(bt_c) and Ability.IsReady(bt_c)
		and (hp_pct <= th or mana_pct <= th) then
		if orders.cast_no_target(me, bt_c, orders.PRIO.UTILITY, 0.03, 0.25, false, "x6_bottle") then
			ST.next_bottle_t = c.now + 0.6
			return true
		end
	end
	local bt_v = ST.bottle_v
	if bt_v ~= nil and Entity.IsAbility(bt_v) and Item.IsItemEnabled(bt_v) and Ability.IsReady(bt_v)
		and (Ability.GetCurrentCharges(bt_v) or 0) > 0 and NPC.HasModifier(me, K.MOD_FOUNTAIN)
		and (hp_pct < 94 or mana_pct < 94) then
		if orders.cast_no_target(me, bt_v, orders.PRIO.UTILITY, 0.03, 0.25, false, "x6_bottle") then
			ST.next_bottle_t = c.now + 0.6
			return true
		end
	end
	return false
end

function M.on_update(c)
	if not c.in_game or not c.me_alive or c.me == nil then return end
	local icfg = cfg.v.items
	local ucfg = cfg.v.utility
	local now = c.now
	local need_sprout = ucfg.enabled and ucfg.sprout_escape and now >= ST.next_sprout_t and c.me_name ~= "npc_dota_hero_furion" and TempTrees.Count() > 0
	local need_snatch = ucfg.enabled and ucfg.snatch and now >= ST.next_snatch_t and (Runes.Count() > 0 or PhysicalItems.Count() > 0)
	local need_bottle = icfg.bottle_en and now >= ST.next_bottle_t and (c.me ~= ST.last_me or now >= ST.next_bottle_scan or ST.bottle_c ~= nil or ST.bottle_v ~= nil)
	local need_phase = icfg.phase_en and NPC.IsRunning(c.me)
	if not need_sprout and not need_snatch and not need_bottle and not need_phase then
		return
	end
	if is_blocked(c.me) then return end
	if need_sprout and try_sprout_escape(c.me, c) then return end
	if need_snatch and try_snatch(c.me, c) then return end
	if need_bottle and try_bottle(c.me, c, icfg) then return end
	if need_phase then
		try_phase_boots(c.me, c, icfg)
	end
end

function M.on_game_end()
	ST.phase_it = nil
	ST.bottle_c = nil
	ST.bottle_v = nil
	ST.last_me = nil
	ST.next_phase_scan = 0
	ST.next_bottle_scan = 0
	ST.next_snatch_t = 0
	ST.next_sprout_t = 0
	ST.next_bottle_t = 0
end

return M
