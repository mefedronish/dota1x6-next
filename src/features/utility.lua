local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local loc = use("core.loc")
local log = use("core.log")
local net = use("core.net")
local orders = use("core.orders")
local store = use("core.store")
local ddb = use("features.dodger_db")
local purple_db = use("features.purple_db")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")

local M = {
	DRAFT_ITEMS = {},
}

do
	local list = {}
	for i = 1, #ddb.HEROES do
		local h = ddb.HEROES[i]
		if h.unit ~= nil then
			list[#list + 1] = h
		end
	end
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	for i = 1, #list do
		local u = list[i].unit
		M.DRAFT_ITEMS[i] = { u, "panorama/images/heroes/icons/" .. u .. "_png.vtex_c", false }
	end
end

local ITEM_PFX = "it" .. "em_"

local K = {
	MIDAS_CUSTOM = ITEM_PFX .. "hand_of_midas_custom",
	MIDAS_VANILLA = ITEM_PFX .. "hand_of_midas",
	MIDAS_PATROL = ITEM_PFX .. "patrol_midas",
	BOSS_MOD = "modifier_waveupgrade_boss",
	DUST_ITEM = ITEM_PFX .. "dust",
	DUST_ABILITY = "custom_ability_dust",
	DUST_CHARGES_MOD = "modifier_item_custom_dust_charges",
	DUST_CD_MOD = "modifier_item_custom_dust_cd",
	DUST_DEBUFF_MOD = "modifier_item_dustofappearance",
	END_CHOISE_MOD = "modifier_end_choise",
	SHOVEL_ITEM = ITEM_PFX .. "muerta_shovel_custom",
	MUERTA_BOUNTY_MOD = "modifier_muerta_innate_custom_dig_bounty",
	COUR_BURST = "courier_burst",
	INVIS_ITEMS = {
		[ITEM_PFX .. "invis_sword_custom"] = true,
		[ITEM_PFX .. "silver_edge_custom"] = true,
		[ITEM_PFX .. "glimmer_cape_custom"] = true,
		[ITEM_PFX .. "trickster_cloak"] = true,
		[ITEM_PFX .. "ninja_gear"] = true,
		[ITEM_PFX .. "shadow_amulet"] = true,
		[ITEM_PFX .. "invis_sword"] = true,
		[ITEM_PFX .. "silver_edge"] = true,
		[ITEM_PFX .. "glimmer_cape"] = true,
	},
	ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	GRAY_IDS = {
		"modifier_up_damage",
		"modifier_up_health",
		"modifier_up_mana",
		"modifier_up_armor",
		"modifier_up_stats",
		"modifier_up_spelldamage",
		"modifier_up_movespeed",
		"modifier_up_lifesteal",
		"modifier_up_speed",
		"modifier_up_income",
		"modifier_up_magicresist",
		"modifier_up_aoe_damage",
		"modifier_up_javelin",
		"modifier_up_spell_proc",
		"modifier_up_control_shield",
	},
	TEAM_CUSTOM_5 = 10,
	PATROL_CREEPS = {
		patrol_melee_good = true,
		patrol_range_good = true,
		patrol_melee_bad = true,
		patrol_range_bad = true,
	},
	CREEP_BLUE = {
		npc_muerta_ursa = 50,
		npc_muerta_satyr = 50,
		npc_muerta_centaur = 50,
		npc_muerta_ogre = 50,
		npc_dota_neutral_satyr_hellcaller = 15,
		npc_dota_neutral_centaur_khan = 13,
		npc_dota_neutral_enraged_wildkin = 13,
		npc_dota_neutral_dark_troll_warlord = 13,
		npc_dota_neutral_grown_frog_mage = 13,
		npc_dota_neutral_polar_furbolg_ursa_warrior = 12,
		npc_dota_neutral_eimermole_foreman = 12,
		npc_dota_neutral_warpine_raider = 11.5,
		npc_dota_neutral_polar_furbolg_champion = 11,
		npc_dota_neutral_eimermole = 11,
		npc_dota_neutral_alpha_wolf = 8,
		npc_dota_neutral_radigull = 8,
		npc_dota_neutral_odobenus_frostmage = 8,
		npc_dota_neutral_froglet_mage = 8,
		npc_dota_neutral_ogre_magi = 6,
		npc_dota_neutral_ogre_mauler = 5,
		npc_dota_neutral_centaur_outrunner = 5,
		npc_dota_neutral_wildkin = 5,
		npc_dota_neutral_dark_troll = 5,
		npc_dota_neutral_grown_frog = 5,
		npc_dota_neutral_kobold_taskmaster = 4,
		npc_dota_neutral_forest_troll_berserker = 4,
		npc_dota_neutral_forest_troll_high_priest = 4,
		npc_dota_neutral_harpy_scout = 4,
		npc_dota_neutral_harpy_storm = 4,
		npc_dota_neutral_gnoll_assassin = 4,
		npc_dota_neutral_ghost = 4,
		npc_dota_neutral_fel_beast = 4,
		npc_dota_neutral_giant_wolf = 4,
		npc_dota_neutral_odobenus_footman = 4,
		npc_dota_neutral_satyr_soulstealer = 4,
		npc_dota_neutral_satyr_trickster = 4,
		npc_dota_neutral_mud_golem = 4,
		npc_dota_neutral_tadpole = 4,
		npc_dota_neutral_froglet = 4,
		npc_dota_neutral_kobold = 3,
		npc_dota_neutral_kobold_tunneler = 2,
		npc_dota_neutral_mud_golem_split = 2,
	},
	INVIS_HEROES = {
		npc_dota_hero_invoker = true,
		npc_dota_hero_nyx_assassin = true,
		npc_dota_hero_templar_assassin = true,
		npc_dota_hero_hoodwink = true,
		npc_dota_hero_furion = true,
		npc_dota_hero_sniper = true,
		npc_dota_hero_sand_king = true,
	},
	INVIS_MODS = {
		modifier_invoker_ghost_walk_custom = true,
		modifier_nyx_assassin_vendetta_custom = true,
		modifier_templar_assassin_meld_custom = true,
		modifier_templar_assassin_meld_custom_buff = true,
		modifier_hoodwink_bushwhack_custom_legendary_invis = true,
		modifier_sniper_headshot_custom_invis = true,
		modifier_furion_innate_custom_tree = true,
		modifier_sandking_sand_storm_custom_fade = true,
		[ITEM_PFX .. "invis_sword_custom_surge"] = true,
		[ITEM_PFX .. "silver_edge_custom_surge"] = true,
		["modifier_" .. ITEM_PFX .. "glimmer_cape_custom_active"] = true,
		modifier_invisible = true,
		modifier_rune_invis = true,
	},
	SELF_FADE_MODS = {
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
	TP_MODS = {
		modifier_teleporting = true,
		modifier_custom_ability_teleport = true,
		modifier_mid_teleport_cast = true,
		modifier_furion_teleportation_custom = true,
		modifier_furion_teleportation_custom_tele = true,
	},
	ORB_PRIO = {
		[ITEM_PFX .. "legendary_upgrade"] = 5,
		[ITEM_PFX .. "purple_upgrade"] = 4,
		[ITEM_PFX .. "purple_upgrade_shop"] = 4,
		[ITEM_PFX .. "alchemist_recipe"] = 4,
		[ITEM_PFX .. "blue_upgrade"] = 3,
		[ITEM_PFX .. "gray_upgrade"] = 2,
	},
	SKILL_TAG = {
		[0] = "H",
		[1] = "Q",
		[2] = "W",
		[3] = "E",
		[4] = "R",
	},
	WIN_W = 410,
	HDR_H = 32,
	ROW_H = 26,
	ROW_GAP = 3,
	MAX_LIST_H = 340,
	FTR_H = 40,
	PAD = 10,
	CFG_FILE = "x6_next_util",
}

local C = {
	BG = Color(16, 18, 23, 240),
	HDR = Color(24, 27, 35, 248),
	PANE = Color(12, 14, 18, 220),
	ROW = Color(26, 29, 38, 235),
	ROW_ON = Color(72, 42, 108, 230),
	ROW_LOCK = Color(20, 22, 28, 170),
	BORDER = Color(255, 255, 255, 34),
	BORDER_ON = Color(175, 95, 235, 225),
	BTN_CLEAR = Color(48, 52, 66, 235),
	BTN_GO = Color(140, 62, 210, 240),
	BTN_OFF = Color(45, 42, 54, 200),
	BTN_CLOSE = Color(180, 60, 60, 220),
	TEXT = Color(240, 242, 247, 255),
	MUTED = Color(148, 155, 168, 220),
	GREEN = Color(102, 214, 118, 255),
	GOLD = Color(240, 195, 80, 255),
	PURPLE = Color(195, 120, 255, 255),
	RED = Color(235, 95, 95, 255),
}

local ST = {
	next_midas_check = 0,
	next_dust_check = 0,
	next_dust_cast = 0,
	next_orb_check = 0,
	next_orb_cast = 0,
	next_deliver_cast = 0,
	orb_seen = {},
	cour_target_idx = 0,
	cour_order_at = 0,
	cour_pause = 0,
	delivery_attempts = 0,
	cargo = nil,
	cargo_since = 0,
	picked_by_script = false,
	native_pickup = false,
	pickup_idx = nil,
	pickup_seen = nil,
	pickup_attempts = 0,
	pickup_dist = math.huge,
	next_orb_dbg = 0,
	gadget = nil,
	orb_alive = {},
	orb_eligible = {},
	courier = nil,
	next_courier_npc_scan = 0,
	next_burst_check = 0,
	native_pickup_until = 0,
	midas_cache = {},
	seen = {},
	seen_ver = 0,
	next_draft_check = 0,
	draft_turn_at = 0,
	draft_next_try = 0,
	draft_tries = 0,
	draft_last_hero = nil,
	next_sniper_check = 0,
	next_purples_load = 0,
	purples_hero = nil,
	purples = {},
	wanted = {},
	last_net_ver = -1,
	refresh_open = false,
	dismissed_refresh = false,
	reroll_cd_until = 0,
	ui_manual_open = false,
	muerta_target = nil,
	next_treas_scan = 0,
	next_dig_cast = 0,
	kunkka_pos = nil,
	kunkka_seq = 0,
	last_choise_seq = 0,
	gray_seq_tries = 0,
	gray_cd_until = 0,
	pos_loaded = false,
	x = -1,
	y = -1,
	drag = false,
	dx = 0,
	dy = 0,
	scroll = 0,
	max_scroll = 0,
	fonts_ok = false,
	f_bold = 0,
	f_reg = 0,
	rects = {
		win = { 0, 0, 0, 0 },
		hdr = { 0, 0, 0, 0 },
		close = { 0, 0, 0, 0 },
		list = { 0, 0, 0, 0 },
		clear = { 0, 0, 0, 0 },
		reroll = { 0, 0, 0, 0 },
		branches = {},
		rows = {},
	},
}

local F = {}

function F.ensure_fonts()
	if ST.fonts_ok then return end
	ST.fonts_ok = true
	ST.f_bold = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD)
	ST.f_reg = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL)
end

function F.set_rect(r, x, y, w, h)
	r[1], r[2], r[3], r[4] = x, y, w, h
end

function F.in_rect(mx, my, r)
	return mx >= r[1] and mx <= (r[1] + r[3]) and my >= r[2] and my <= (r[2] + r[4])
end

function F.dist2d(x1, y1, x2, y2)
	local dx = x1 - x2
	local dy = y1 - y2
	return math.sqrt(dx * dx + dy * dy)
end

function F.unit_disabled_basic(u)
	return NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_STUNNED)
		or NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_HEXED)
		or NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_NIGHTMARED)
		or NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_FEARED)
		or NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_TAUNTED)
		or NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
		or NPC.HasState(u, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
end

function F.panel_visible_refresh(p)
	if p == nil then return false end
	if not p:IsVisible() then return false end
	if p:HasClass("ButtonStyle_refresh") then return true end
	local sp = net.find_panel("ChoiseSmallPanel")
	if sp and sp:IsVisible() then
		return true
	end
	return false
end

function F.try_midas_for(unit, ctx)
	local u = cfg.v.utility
	if unit == nil or not Entity.IsAlive(unit) or ctx.me_player == nil then return end
	if u.midas_keep_invis and (NPC.HasState(unit, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) or NPC.HasAnyModifier(unit, K.SELF_FADE_MODS)) then return end
	if NPC.IsChannellingAbility(unit) or NPC.HasState(unit, Enum.ModifierState.MODIFIER_STATE_MUTED) or F.unit_disabled_basic(unit) then return end

	local uid = Entity.GetIndex(unit)
	local mc = ST.midas_cache[uid]
	if mc == nil then
		mc = { item = nil, is_patrol = false, next_t = 0 }
		ST.midas_cache[uid] = mc
	end
	if mc.item ~= nil and not Entity.IsAbility(mc.item) then
		mc.item = nil
		mc.next_t = 0
	end
	if ctx.now >= mc.next_t then
		local midas = NPC.GetItem(unit, K.MIDAS_CUSTOM, true) or NPC.GetItem(unit, K.MIDAS_VANILLA, true)
		local is_patrol = false
		if midas == nil then
			local pm = NPC.GetItem(unit, K.MIDAS_PATROL, true)
			if pm ~= nil and (Item.GetCurrentCharges(pm) or 0) > 0 then
				midas = pm
				is_patrol = true
			end
		end
		mc.item = midas
		mc.is_patrol = is_patrol
		mc.next_t = ctx.now + (midas ~= nil and 0.60 or 0.80)
	end
	local midas = mc.item
	local is_patrol = mc.is_patrol
	if midas == nil then return end
	if not Item.IsItemEnabled(midas) or not Ability.IsReady(midas) or not Ability.IsCastable(midas, NPC.GetMana(unit)) then return end

	local base_rng = combat.cast_range(midas, 600)
	local range = base_rng + (NPC.GetCastRangeBonus(unit) or 0)
	local ux, uy, uz = Entity.GetAbsOriginXYZ(unit)
	local units = NPCs.InRadius(Vector(ux, uy, uz), range, ctx.me_team, Enum.TeamType.TEAM_ENEMY, true, true)
	if units == nil or #units == 0 then return end

	local min_blue = u.midas_min_blue or 6
	local best = nil
	local best_blue = -1
	local best_hp = -1

	for i = 1, #units do
		local c = units[i]
		if c ~= nil and Entity.IsAlive(c) and not Entity.IsDormant(c)
			and NPC.IsCreep(c) and not NPC.IsHero(c) and not NPC.IsIllusion(c)
			and not NPC.IsAncient(c) and not NPC.IsCourier(c) and not NPC.IsWard(c) and not NPC.IsStructure(c)
			and Entity.GetTeamNum(c) ~= K.TEAM_CUSTOM_5
			and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
			and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE)
			and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_DEBUFF_IMMUNE)
			and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
			and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			and not NPC.HasState(c, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY) then
			local uname = NPC.GetUnitName(c)
			if uname ~= nil and not K.PATROL_CREEPS[uname]
				and (not is_patrol or (uname ~= "npc_roshan_custom" and not NPC.HasModifier(c, K.BOSS_MOD))) then
				local blue = K.CREEP_BLUE[uname] or 0
				if blue >= min_blue then
					local max_hp = Entity.GetMaxHealth(c) or 0
					if blue > best_blue or (blue == best_blue and max_hp > best_hp) then
						best = c
						best_blue = blue
						best_hp = max_hp
					end
				end
			end
		end
	end

	if best ~= nil then
		if orders.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, best, nil, midas, unit, orders.PRIO.UTILITY, 0.15, 0.25, false, "x6_midas") then
			log.info("auto midas", { unit = NPC.GetUnitName(unit), creep = NPC.GetUnitName(best), blue = best_blue })
		end
	end
end

function F.tick_midas(ctx)
	local u = cfg.v.utility
	if not u.midas or ctx.me_player == nil then return end
	if ctx.now < ST.next_midas_check then return end
	ST.next_midas_check = ctx.now + 0.15

	if ctx.me_alive then
		F.try_midas_for(ctx.me, ctx)
	end

	if ctx.me_name == "npc_dota_hero_arc_warden" then
		local allies = ctx.allies
		for i = 1, #allies do
			local h = allies[i]
			if h ~= nil and h ~= ctx.me and Entity.IsAlive(h) and not Entity.IsDormant(h)
				and (NPC.HasModifier(h, "modifier_arc_warden_tempest_double_custom") or NPC.HasModifier(h, "modifier_arc_warden_tempest_double")) then
				F.try_midas_for(h, ctx)
			end
		end
	end
end

function F.find_dust(me)
	local dust_ab = NPC.GetAbility(me, K.DUST_ABILITY)
	if dust_ab ~= nil then
		if not Ability.IsReady(dust_ab) or NPC.HasModifier(me, K.DUST_CD_MOD) then return nil, 0 end
		local cm = NPC.GetModifier(me, K.DUST_CHARGES_MOD)
		if cm == nil or (Modifier.GetStackCount(cm) or 0) <= 0 then return nil, 0 end
		local rad = Ability.GetLevelSpecialValueFor(dust_ab, "radius")
		if rad <= 0 then rad = 1050 end
		return dust_ab, rad
	end
	if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then return nil, 0 end
	local dust_it = NPC.GetItem(me, K.DUST_ITEM, true)
	if dust_it == nil or not Item.IsItemEnabled(dust_it) or not Ability.IsReady(dust_it) then return nil, 0 end
	if (Item.GetCurrentCharges(dust_it) or 0) <= 0 then return nil, 0 end
	local rad = Ability.GetLevelSpecialValueFor(dust_it, "radius")
	if rad <= 0 then rad = 1050 end
	return dust_it, rad
end

function F.enemy_is_invis(e)
	if NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) then
		return true
	end
	return NPC.HasAnyModifier(e, K.INVIS_MODS)
end

function F.tick_dust(ctx)
	local u = cfg.v.utility
	if not u.dust or not ctx.me_alive then return end
	if ctx.now < ST.next_dust_check or ctx.now < ST.next_dust_cast then return end
	ST.next_dust_check = ctx.now + 0.08

	local me = ctx.me
	if me == nil then return end
	if u.dust_keep_invis and (NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) or NPC.HasAnyModifier(me, K.SELF_FADE_MODS)) then return end
	if F.unit_disabled_basic(me) then return end

	local dust, rad = F.find_dust(me)
	if dust == nil then return end

	ST.seen_ver = ST.seen_ver + 1
	local ver = ST.seen_ver
	local enemies = ctx.enemies
	local trigger_reason = nil
	local trigger_name = nil

	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil then
			local idx = Entity.GetIndex(e)
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			local dusted = NPC.HasModifier(e, K.DUST_DEBUFF_MOD)
			local is_tp = NPC.HasAnyModifier(e, K.TP_MODS)
			local uname = NPC.GetUnitName(e)
			local rec = ST.seen[idx]
			local has_invis_item = rec ~= nil and rec.has_invis_item or false
			if rec == nil or ctx.now >= (rec.invis_scan_t or 0) then
				has_invis_item = false
				for s = 1, #K.ITEM_SLOTS do
					local it = NPC.GetItemByIndex(e, K.ITEM_SLOTS[s])
					if it ~= nil then
						local iname = Ability.GetName(it)
						if iname ~= nil and K.INVIS_ITEMS[iname] then
							has_invis_item = true
							break
						end
					end
				end
			end
			local can_invis = (uname ~= nil and K.INVIS_HEROES[uname] == true) or has_invis_item
			if rec == nil then
				rec = {
					h = e,
					x = ex,
					y = ey,
					t = ctx.now,
					dusted = dusted,
					tp_until = is_tp and (ctx.now + 1.0) or 0,
					has_invis_item = has_invis_item,
					invis_scan_t = ctx.now + 0.60,
					can_invis = can_invis,
					name = uname or "?",
					seen_ver = ver,
				}
				ST.seen[idx] = rec
			else
				rec.h = e
				rec.x = ex
				rec.y = ey
				rec.t = ctx.now
				rec.dusted = dusted
				rec.has_invis_item = has_invis_item
				if ctx.now >= (rec.invis_scan_t or 0) then
					rec.invis_scan_t = ctx.now + 0.60
				end
				rec.can_invis = can_invis
				if is_tp then
					rec.tp_until = ctx.now + 1.0
				end
				rec.seen_ver = ver
			end

			if trigger_reason == nil and not dusted and not NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_TRUESIGHT_IMMUNE) then
				local dist = F.dist2d(ctx.me_x, ctx.me_y, ex, ey)
				if dist <= (rad - 50) and F.enemy_is_invis(e) then
					trigger_reason = "invis"
					trigger_name = rec.name
				end
			end
		end
	end

	local vanish_rad = math.min(720, rad - 80)
	for idx, rec in pairs(ST.seen) do
		if rec.seen_ver ~= ver then
			local age = ctx.now - rec.t
			if age > 1.5 then
				ST.seen[idx] = nil
			elseif trigger_reason == nil and u.dust_on_vanish and age <= 0.35 and rec.can_invis and not rec.dusted and ctx.now > (rec.tp_until or 0) then
				local h = rec.h
				if h ~= nil and Entity.IsAlive(h) and Entity.IsDormant(h) then
					if F.dist2d(ctx.me_x, ctx.me_y, rec.x, rec.y) <= vanish_rad then
						trigger_reason = "vanish"
						trigger_name = rec.name
					end
				end
			end
		end
	end

	if trigger_reason ~= nil then
		if orders.cast_no_target(me, dust, orders.PRIO.UTILITY, 0.12, 0.25, false, "x6_dust") then
			ST.next_dust_cast = ctx.now + 2.0
			log.info("auto dust", { reason = trigger_reason, target = trigger_name })
		end
	end
end

function F.courier_has_free_slot(cour)
	for slot = 0, 8 do
		if NPC.GetItemByIndex(cour, slot) == nil then
			return true
		end
	end
	return false
end

function F.courier_orb(cour)
	for slot = 0, 8 do
		local it = NPC.GetItemByIndex(cour, slot)
		if it ~= nil then
			local iname = Ability.GetName(it)
			if iname and K.ORB_PRIO[iname] ~= nil then
				return iname
			end
		end
	end
	return nil
end

function F.find_local_courier(ctx, my_pid)
	local cached = ST.courier
	if cached ~= nil and Entity.IsEntity(cached) and Entity.IsAlive(cached)
		and not Entity.IsDormant(cached) and Entity.GetTeamNum(cached) == ctx.me_team then
		return cached
	end
	local c = Couriers.GetLocal()
	if c ~= nil and Entity.IsAlive(c) then
		ST.courier = c
		return c
	end
	local has_pid = my_pid ~= nil and my_pid >= 0
	local all_c = Couriers.GetAll()
	if all_c ~= nil then
		for i = 1, #all_c do
			local cc = all_c[i]
			if cc ~= nil and Entity.IsAlive(cc) then
				if has_pid then
					if Courier.GetPlayerID(cc) == my_pid then ST.courier = cc; return cc end
				elseif Entity.GetTeamNum(cc) == ctx.me_team then
					ST.courier = cc
					return cc
				end
			end
		end
	end
	if ctx.now >= ST.next_courier_npc_scan then
		ST.next_courier_npc_scan = ctx.now + 2.0
		local all_npcs = NPCs.GetAll()
		if all_npcs ~= nil then
			for i = 1, #all_npcs do
				local u = all_npcs[i]
				if u ~= nil and Entity.IsAlive(u) and NPC.IsCourier(u) then
					if has_pid then
						if NPC.IsControllableByPlayer(u, my_pid) then ST.courier = u; return u end
					elseif Entity.GetTeamNum(u) == ctx.me_team then
						ST.courier = u
						return u
					end
				end
			end
		end
	end
	ST.courier = nil
	return nil
end

local function dbg_orb_skip(now, reason, extra)
	if not cfg.v.core.debug or now < ST.next_orb_dbg then return end
	ST.next_orb_dbg = now + 3.0
	local info = extra or {}
	info.reason = reason
	log.info("courier orb skip", info)
end

function F.tick_orbs(ctx)
	local u = cfg.v.utility
	if not u.orbs or ctx.me_player == nil then
		ST.cargo = nil
		ST.cour_target_idx = 0
		ST.picked_by_script = false
		ST.native_pickup = false
		return
	end
	if ctx.now < ST.next_orb_check then return end
	ST.next_orb_check = ctx.now + 0.25

	local me = ctx.me
	if me == nil then return end
	local phys_list = PhysicalItems.Count() > 0 and PhysicalItems.GetAll() or nil
	if ctx.now < ST.cour_pause then
		if phys_list ~= nil then
			dbg_orb_skip(ctx.now, "cour_pause", { left = math.floor((ST.cour_pause - ctx.now) * 10) / 10, phys_n = #phys_list })
		end
		return
	end

	if not phys_list and not u.orbs_deliver and not next(ST.orb_seen) and ST.cour_target_idx == 0 and not ST.cargo then
		return
	end
	local my_pid = ctx.me_pid
	if my_pid == nil or my_pid < 0 then
		my_pid = Player.GetPlayerID(ctx.me_player)
	end

	local alive_map = ST.orb_alive
	for k in pairs(alive_map) do alive_map[k] = nil end
	local delay = u.orbs_delay or 2
	local eligible = ST.orb_eligible
	for i = 1, #eligible do eligible[i] = nil end
	local en = 0
	local dbg_first_item, dbg_owner_id = nil, nil

	if phys_list ~= nil then
		for i = 1, #phys_list do
			local phys = phys_list[i]
			if phys ~= nil then
				local it = PhysicalItem.GetItem(phys)
				if it ~= nil then
					local iname = Ability.GetName(it)
					local prio = iname and K.ORB_PRIO[iname] or nil
					local owner_id = Item.GetPlayerOwnerID(it)
					if dbg_first_item == nil then
						dbg_first_item = iname
						dbg_owner_id = owner_id
					end
					if prio ~= nil then
						if owner_id == nil or owner_id < 0 or my_pid == nil or my_pid < 0 or owner_id == my_pid then
							local pidx = Entity.GetIndex(phys)
							alive_map[pidx] = true
							local seen_at = ST.orb_seen[pidx]
							if seen_at == nil then
								seen_at = ctx.now
								ST.orb_seen[pidx] = seen_at
							end
							if (ctx.now - seen_at) >= delay then
								local px, py = Entity.GetAbsOriginXYZ(phys)
								en = en + 1
								eligible[en] = {
									phys = phys,
									idx = pidx,
									prio = prio,
									x = px,
									y = py,
									name = iname,
								}
							end
						end
					end
				end
			end
		end
	end

	for pidx in pairs(ST.orb_seen) do
		if not alive_map[pidx] then
			ST.orb_seen[pidx] = nil
		end
	end

	local cour = F.find_local_courier(ctx, my_pid)
	if cour == nil then
		if #eligible > 0 and not ST.logged_no_courier then
			ST.logged_no_courier = true
			log.info("courier not found for orbs", { count = #eligible, team = ctx.me_team })
		end
		return
	end
	ST.logged_no_courier = false

	local st = Courier.GetCourierState(cour)
	local cargo = F.courier_orb(cour)
	local just_delivered = false
	if cargo ~= ST.cargo then
		if cargo ~= nil then
			ST.cargo_since = ctx.now
			log.info("courier orb inventory", { orb = cargo, deliver = u.orbs_deliver, state = st })
		elseif ST.cargo ~= nil then
			log.info("courier orb left inventory", {
				orb = ST.cargo,
				attempts = ST.delivery_attempts,
				state = st,
				hero_has_orb = NPC.GetItem(me, ST.cargo, true) ~= nil,
			})
			just_delivered = ST.picked_by_script
			ST.picked_by_script = false
		end
		ST.cargo = cargo
		ST.delivery_attempts = 0
		ST.next_deliver_cast = 0
	end
	if st == Enum.CourierState.COURIER_STATE_DELIVERING_ITEMS
		or st == Enum.CourierState.COURIER_STATE_GOING_TO_SECRET_SHOP then
		if #eligible > 0 then
			dbg_orb_skip(ctx.now, "state_busy", { state = st, eligible = #eligible, cargo = cargo })
		end
		ST.native_pickup = false
		ST.cour_target_idx = 0
		return
	end
	if ST.native_pickup then
		if st == Enum.CourierState.COURIER_STATE_MOVING and ctx.now < ST.native_pickup_until then
			ST.cour_pause = ctx.now + 1.0
			return
		end
		ST.native_pickup = false
	end
	if st ~= Enum.CourierState.COURIER_STATE_MOVING then
		ST.cour_target_idx = 0
	end

	if just_delivered and #eligible == 0 then
		local ret = NPC.GetAbility(cour, "courier_return_to_base")
		if ret ~= nil and Ability.IsReady(ret) then
			orders.cast_no_target(cour, ret, orders.PRIO.UTILITY, 0.25, 0.20, false, "x6_orb_ret")
			log.info("courier return to base", { state = st })
		end
		return
	end

	local has_free = F.courier_has_free_slot(cour)
	local can_pick_more = #eligible > 0 and has_free and not NPC.HasModifier(me, K.END_CHOISE_MOD)
	if cargo ~= nil and u.orbs_deliver and ctx.me_alive
		and (not can_pick_more or (ST.delivery_attempts > 0 and ST.delivery_attempts < 2) or (ctx.now - ST.cargo_since) >= 6.0)
		and not (ST.delivery_attempts >= 2 and can_pick_more) then
		if ctx.now < ST.next_deliver_cast then return end
		if st == Enum.CourierState.COURIER_STATE_IDLE
			or st == Enum.CourierState.COURIER_STATE_AT_BASE
			or st == Enum.CourierState.COURIER_STATE_RETURNING_TO_BASE
			or (st == Enum.CourierState.COURIER_STATE_MOVING and (ST.cour_target_idx ~= 0 or ST.picked_by_script)) then
			local transfer = NPC.GetAbility(cour, "courier_transfer_items")
			local ready = transfer ~= nil and Ability.IsReady(transfer)
			local sent = ready and orders.cast_no_target(cour, transfer, orders.PRIO.UTILITY, 0.25, 0.20, false, "x6_orb_deliver") or false
			if sent then
				ST.delivery_attempts = ST.delivery_attempts + 1
				ST.next_deliver_cast = ctx.now + math.min(4.0, 1.5 * ST.delivery_attempts)
			else
				ST.next_deliver_cast = ctx.now + 0.5
			end
			log.info("courier orb delivery", { orb = cargo, attempt = ST.delivery_attempts, state = st, ready = ready, sent = sent })
		end
		return
	end

	if #eligible == 0 then
		if phys_list ~= nil then
			dbg_orb_skip(ctx.now, "no_eligible_orb", { state = st, phys_n = #phys_list, has_free = has_free, cargo = cargo, my_pid = my_pid, owner_id = dbg_owner_id, first_item = dbg_first_item })
		end
		return
	end
	if ctx.now < ST.next_orb_cast then return end
	if NPC.HasModifier(me, K.END_CHOISE_MOD) then
		dbg_orb_skip(ctx.now, "end_choise", { state = st, eligible = #eligible, cargo = cargo })
		return
	end
	if not has_free then
		dbg_orb_skip(ctx.now, "no_free_slot", { state = st, eligible = #eligible, cargo = cargo })
		return
	end

	local cx, cy = Entity.GetAbsOriginXYZ(cour)
	local best = nil
	local best_dist = 999999
	for i = 1, #eligible do
		local o = eligible[i]
		local d = F.dist2d(cx, cy, o.x, o.y)
		if best == nil or o.prio > best.prio or (o.prio == best.prio and d < best_dist) then
			best = o
			best_dist = d
		end
	end

	if best == nil then return end
	if ST.pickup_idx ~= best.idx or ST.pickup_seen ~= ST.orb_seen[best.idx] then
		ST.pickup_idx = best.idx
		ST.pickup_seen = ST.orb_seen[best.idx]
		ST.pickup_attempts = 0
		ST.pickup_dist = math.huge
	end
	if best_dist < ST.pickup_dist - 40 then
		ST.pickup_dist = best_dist
		ST.pickup_attempts = 0
		if ST.cour_target_idx == best.idx then
			ST.cour_order_at = ctx.now
		end
	end
	if ST.cour_target_idx == best.idx and st == Enum.CourierState.COURIER_STATE_MOVING and (ctx.now - ST.cour_order_at) < 2.0 then
		return
	end
	if ST.pickup_attempts >= 3 then
		log.info("courier orb stalled", { orb = best.name, dist = math.floor(best_dist), state = st })
		ST.next_orb_cast = ctx.now + 10.0
		ST.pickup_attempts = 0
		return
	end

	if orders.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_PICKUP_ITEM, best.phys, nil, nil, cour, orders.PRIO.UTILITY, 0.25, 0.30, false, "x6_orb_cour") then
		ST.cour_target_idx = best.idx
		ST.picked_by_script = true
		ST.pickup_attempts = ST.pickup_attempts + 1
		ST.cour_order_at = ctx.now
		ST.next_orb_cast = ctx.now + 1.0
		log.info("courier orb pickup", { orb = best.name, dist = math.floor(best_dist), age = math.floor(ctx.now - (ST.orb_seen[best.idx] or ctx.now)), deliver = u.orbs_deliver })
	else
		dbg_orb_skip(ctx.now, "orders_blocked", { state = st, eligible = #eligible, cargo = cargo, orb = best.name })
	end
end

function F.value_in_table(tbl, val)
	if type(tbl) ~= "table" then return false end
	for _, v in pairs(tbl) do
		if v == val then return true end
	end
	return false
end

function F.tick_draft(now)
	local u = cfg.v.utility
	local in_game = Engine.IsInGame()
	local in_session = in_game or Engine.GetUIState() == Enum.UIState.DOTA_GAME_UI_DOTA_INGAME
	if not u.enabled or not u.draft or not in_session then
		ST.draft_turn_at = 0
		ST.draft_tries = 0
		ST.draft_last_hero = nil
		return
	end
	if in_game and Heroes.GetLocal() ~= nil then
		ST.draft_turn_at = 0
		ST.draft_tries = 0
		ST.draft_last_hero = nil
		return
	end
	if now < ST.next_draft_check then return end
	ST.next_draft_check = now + 0.25

	local cp = net.data.custom_pick
	if type(cp) ~= "table" then return end
	if type(cp.pick_state) == "table" and cp.pick_state.in_progress == false then
		ST.draft_turn_at = 0
		return
	end

	local lp = net.data.local_player_id
	local lt = net.data.local_team
	if lp == nil or lp < 0 or lt == nil or lt < 0 then return end

	local active = cp.active_player
	if type(active) ~= "table" or tonumber(active.current_team) ~= lt then
		ST.draft_turn_at = 0
		ST.draft_tries = 0
		ST.draft_last_hero = nil
		return
	end

	local lobby = cp.player_lobby
	local lp_map = type(lobby) == "table" and lobby.lobby_players or nil
	local me_lobby = type(lp_map) == "table" and lp_map[tostring(lp)] or nil
	if type(me_lobby) ~= "table" or me_lobby.picked_hero ~= nil then
		ST.draft_turn_at = 0
		ST.draft_tries = 0
		ST.draft_last_hero = nil
		return
	end

	if ST.draft_turn_at == 0 then
		ST.draft_turn_at = now
	end
	if (now - ST.draft_turn_at) < (u.draft_delay or 0.6) or now < ST.draft_next_try then
		return
	end

	local same_heroes = type(cp.game_mode) == "table" and (cp.game_mode.same_heroes == 1 or cp.game_mode.same_heroes == true)
	local picked = type(cp.player_list) == "table" and cp.player_list.picked_heroes or nil
	local banned = cp.banned_heroes

	local list = u.draft_heroes
	local pick_unit = nil
	if type(list) == "table" then
		for i = 1, #list do
			local cand = list[i]
			if type(cand) == "string" and cand ~= "" and not F.value_in_table(banned, cand) and (same_heroes or not F.value_in_table(picked, cand)) then
				pick_unit = cand
				break
			end
		end
	end

	if pick_unit ~= nil then
		if pick_unit ~= ST.draft_last_hero then
			ST.draft_last_hero = pick_unit
			ST.draft_tries = 0
		end
		if ST.draft_tries >= 3 then return end
		ST.draft_tries = ST.draft_tries + 1
		ST.draft_next_try = now + 1.5
		if net.send_custom("chose_hero", { hero = pick_unit }) then
			log.info("auto draft pick", { hero = pick_unit, try = ST.draft_tries })
		end
	end
end

function F.save_wanted()
	if type(ST.purples_hero) ~= "string" or ST.purples_hero == "" then return end
	local list = {}
	for k, v in pairs(ST.wanted) do
		if v == true then list[#list + 1] = k end
	end
	table.sort(list)
	store.write_str(K.CFG_FILE, "sniper_" .. ST.purples_hero, table.concat(list, ";"))
end

function F.load_saved_wanted(hero_name)
	for k in pairs(ST.wanted) do ST.wanted[k] = nil end
	local raw = store.read_str(K.CFG_FILE, "sniper_" .. hero_name, "")
	if type(raw) ~= "string" or raw == "" then return end
	for name in raw:gmatch("[^;]+") do
		if name ~= "" then ST.wanted[name] = true end
	end
end

function F.load_purples(hero_name)
	if type(hero_name) ~= "string" or hero_name == "" then return false end
	local src = purple_db[hero_name]
	if type(src) ~= "table" or #src == 0 then return false end

	local list = {}
	for i = 1, #src do
		local e = src[i]
		list[i] = {
			name = e.name,
			sn = e.sn,
			main = e.main,
			ml = e.ml,
			en = e.en,
			ru = e.ru,
			lvl = 0,
			maxed = false,
			locked = false,
		}
	end

	ST.purples = list
	ST.purples_hero = hero_name
	ST.last_net_ver = -1
	ST.scroll = 0
	F.load_saved_wanted(hero_name)
	F.sync_purple_levels()
	return true
end

function F.sync_purple_levels()
	local lp = net.data.local_player_id
	local entry = (lp ~= nil and lp >= 0) and net.data.upgrades[tostring(lp)] or nil
	local upg = type(entry) == "table" and type(entry.upgrades) == "table" and entry.upgrades or nil

	local list = ST.purples
	for i = 1, #list do
		local t = list[i]
		local lvl = upg and tonumber(upg[t.name]) or 0
		t.lvl = lvl or 0
		t.maxed = t.lvl >= t.ml
		t.locked = false
	end

	for i = 1, #list do
		local t = list[i]
		if t.main == 1 and t.lvl == 1 and not t.maxed then
			local blocked = false
			for j = 1, #list do
				local o = list[j]
				if o.sn == t.sn and o.ml == 1 and o.lvl == 0 then
					blocked = true
					break
				end
			end
			t.locked = blocked
		end
	end
end

function F.tick_sniper(ctx)
	local u = cfg.v.utility
	if not u.reroll then
		ST.refresh_open = false
		return
	end

	if ctx.me_name ~= nil and ctx.me_name ~= ST.purples_hero and ctx.now >= ST.next_purples_load then
		ST.next_purples_load = ctx.now + 1.0
		if F.load_purples(ctx.me_name) then
			log.info("loaded purple talents", { hero = ctx.me_name, count = #ST.purples })
		end
	end

	if #ST.purples > 0 and net.version ~= ST.last_net_ver then
		ST.last_net_ver = net.version
		F.sync_purple_levels()
	end

	if ctx.now >= ST.next_sniper_check then
		if net.data.choise ~= nil or ST.refresh_open or ST.ui_manual_open then
			ST.next_sniper_check = ctx.now + 0.25
			local rp = net.find_panel("refresh")
			local is_open = rp ~= nil and F.panel_visible_refresh(rp)
			if is_open and not ST.refresh_open then
				ST.dismissed_refresh = false
			end
			ST.refresh_open = is_open
		else
			ST.refresh_open = false
			ST.next_sniper_check = ctx.now + 0.50
		end
	end
end

function F.count_wanted()
	local ab, hero = 0, 0
	for i = 1, #ST.purples do
		local t = ST.purples[i]
		if ST.wanted[t.name] and not t.maxed and not t.locked then
			if t.sn == 0 then
				hero = hero + 1
			else
				ab = ab + 1
			end
		end
	end
	return ab, hero
end

function F.detect_chosen_skill(hero_name)
	local lp = net.data.local_player_id
	if lp == nil or lp < 0 then return 0 end
	local pkey = tostring(lp)
	local upg_entry = net.data.upgrades[pkey]
	if type(upg_entry) == "table" then
		local cs = tonumber(upg_entry.chosen_skill)
		if cs ~= nil and cs >= 1 and cs <= 4 then
			return cs
		end
	end
	if type(hero_name) ~= "string" or hero_name == "" then return 0 end
	local DB = use("features.meta_db")
	local hid = DB.hero_idx and DB.hero_idx[hero_name] or nil
	local hdata = hid and DB.heroes[hid] or nil
	if hdata == nil or type(hdata.tal) ~= "table" then return 0 end
	local nw_me = net.data.networth[pkey]
	local leg_icon = type(nw_me) == "table" and type(nw_me.legendary) == "string" and nw_me.legendary:lower() or nil
	local leg_mod = type(nw_me) == "table" and type(nw_me.legendary_talent) == "string" and nw_me.legendary_talent or nil
	local upg_map = type(upg_entry) == "table" and type(upg_entry.upgrades) == "table" and upg_entry.upgrades or nil
	local me = ctx_mod.me
	for i = 1, #hdata.tal do
		local t = hdata.tal[i]
		if (leg_icon ~= nil and type(t.k) == "string" and t.k:lower() == leg_icon)
			or (leg_mod ~= nil and type(t.mod) == "string" and t.mod ~= "" and t.mod == leg_mod)
			or (upg_map ~= nil and type(t.mod) == "string" and t.mod ~= "" and upg_map[t.mod] ~= nil)
			or (me ~= nil and type(t.mod) == "string" and t.mod ~= "" and NPC.HasModifier(me, t.mod)) then
			return tonumber(t.s) or 0
		end
	end
	return 0
end

function F.execute_reroll(now)
	if not ST.refresh_open or now < ST.reroll_cd_until then return false end
	local want_ab, want_hero = F.count_wanted()
	if (want_ab + want_hero) <= 0 then return false end

	local global_choise = {}
	local chosen_skill = cfg.v.utility.reroll_smart_legen and F.detect_chosen_skill(ST.purples_hero) or 0
	local after_legen = 0
	for i = 1, #ST.purples do
		local t = ST.purples[i]
		local ban = false
		if t.sn == 0 then
			if want_hero > 0 and not ST.wanted[t.name] then
				ban = true
			end
		else
			if want_ab > 0 and not ST.wanted[t.name] then
				ban = true
			elseif ST.wanted[t.name] and not t.maxed and not t.locked and chosen_skill >= 1 and t.sn == chosen_skill then
				after_legen = 1
			end
		end
		if ban then
			global_choise[#global_choise + 1] = { name = t.name }
		end
	end

	local rp = net.find_panel("refresh") or net.find_panel("Cards")
	if net.send_custom("refresh_sphere", { global_choise = global_choise, after_legen = after_legen }, rp) then
		ST.reroll_cd_until = now + 1.2
		ST.refresh_open = false
		log.info("sniper reroll sent", { want_ab = want_ab, want_hero = want_hero, banned = #global_choise, after_legen = after_legen })
		return true
	end
	return false
end

function F.has_enemy_near(ctx, radius)
	local r_sq = radius * radius
	local enemies = ctx.enemies
	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil and Entity.IsAlive(e) then
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			local dx = ex - ctx.me_x
			local dy = ey - ctx.me_y
			if (dx * dx + dy * dy) <= r_sq then
				return true
			end
		end
	end
	return false
end

function F.tick_treasure(ctx)
	local u = cfg.v.utility
	if not u.treasure then
		ST.muerta_target = nil
		ST.kunkka_pos = nil
		return
	end

	if ctx.me_name == "npc_dota_hero_muerta" then
		ST.kunkka_pos = nil
		local tgt = ST.muerta_target
		if tgt ~= nil then
			if not Entity.IsEntity(tgt) or not Entity.IsAlive(tgt) or not NPC.HasModifier(tgt, K.MUERTA_BOUNTY_MOD) then
				ST.muerta_target = nil
				tgt = nil
			end
		end
		if tgt == nil and ctx.now >= ST.next_treas_scan then
			ST.next_treas_scan = ctx.now + 0.50
			local npcs = NPCs.GetAll()
			for i = 1, #npcs do
				local n = npcs[i]
				if n ~= nil and Entity.IsAlive(n) and Entity.GetTeamNum(n) == ctx.me_team and NPC.HasModifier(n, K.MUERTA_BOUNTY_MOD) then
					ST.muerta_target = n
					tgt = n
					break
				end
			end
		end
		if tgt ~= nil and u.treasure_autodig and ctx.me_alive and ctx.now >= ST.next_dig_cast and not NPC.IsChannellingAbility(ctx.me) then
			if not F.has_enemy_near(ctx, 900) then
				local tx, ty = Entity.GetAbsOriginXYZ(tgt)
				if F.dist2d(ctx.me_x, ctx.me_y, tx, ty) <= 240 then
					local shv = NPC.GetItem(ctx.me, K.SHOVEL_ITEM, true)
					if shv ~= nil and Ability.IsReady(shv) and Ability.IsCastable(shv, NPC.GetMana(ctx.me)) then
						if orders.cast_position(ctx.me, shv, Entity.GetAbsOrigin(tgt), orders.PRIO.UTILITY, 0.35, 1.0, false, "x6_muerta_dig") then
							ST.next_dig_cast = ctx.now + 1.5
						end
					end
				end
			end
		end
	elseif ctx.me_name == "npc_dota_hero_kunkka" then
		ST.muerta_target = nil
		local kk = net.data.kunkka
		if type(kk) == "table" then
			if tonumber(kk.empty) == 1 then
				ST.kunkka_pos = nil
				ST.kunkka_seq = tonumber(kk.seq) or ST.kunkka_seq
			elseif tonumber(kk.seq) ~= ST.kunkka_seq and kk.distance ~= nil and kk.angle ~= nil then
				local dist = tonumber(kk.distance) or 0
				local ang = math.rad(tonumber(kk.angle) or 0)
				local x = ctx.me_x + dist * math.cos(ang)
				local y = ctx.me_y + dist * math.sin(ang)
				local z = World.GetGroundZ(x, y)
				ST.kunkka_pos = Vector(x, y, z)
				ST.kunkka_seq = tonumber(kk.seq) or ST.kunkka_seq
			end
		end
	else
		ST.muerta_target = nil
		ST.kunkka_pos = nil
	end
end

function F.draw_treasure(ctx)
	local pos = nil
	if ctx.me_name == "npc_dota_hero_muerta" and ST.muerta_target ~= nil and Entity.IsEntity(ST.muerta_target) then
		pos = Entity.GetAbsOrigin(ST.muerta_target)
	elseif ctx.me_name == "npc_dota_hero_kunkka" and ST.kunkka_pos ~= nil then
		pos = ST.kunkka_pos
	end
	if pos == nil then return end

	MiniMap.DrawCircle(pos, 245, 200, 65, 255, 950)
	local sp, vis = Render.WorldToScreen(pos)
	if not vis then return end

	F.ensure_fonts()
	local sx = math.floor(sp.x + 0.5)
	local sy = math.floor(sp.y + 0.5)
	Render.Circle(Vec2(sx, sy), 14, C.GOLD, 2.0, 0, 1.0, false, 20)
	Render.Line(Vec2(sx - 6, sy - 6), Vec2(sx + 6, sy + 6), C.GOLD, 2.0)
	Render.Line(Vec2(sx - 6, sy + 6), Vec2(sx + 6, sy - 6), C.GOLD, 2.0)

	local dist = math.floor(F.dist2d(ctx.me_x, ctx.me_y, pos.x, pos.y))
	local txt = loc.t("x6_ut_treasure_lbl") .. " " .. tostring(dist)
	local tsz = Render.TextSize(ST.f_bold, 11, txt)
	local bx = math.floor(sx - (tsz.x + 12) * 0.5)
	local by = sy - 34
	Render.FilledRect(Vec2(bx, by), Vec2(bx + tsz.x + 12, by + 18), C.BG, 5, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(bx, by), Vec2(bx + tsz.x + 12, by + 18), C.GOLD, 5, Enum.DrawFlags.RoundCornersAll, 1)
	Render.Text(ST.f_bold, 11, txt, Vec2(bx + 6, by + 3), C.GOLD)
end

function F.tick_gray_prio(ctx)
	local u = cfg.v.utility
	if not u.gray_autopick then return end
	if ctx.now < ST.gray_cd_until then return end
	local want_cfg = (u.gray_prio ~= nil and u.gray_prio > 0) and K.GRAY_IDS[u.gray_prio] or nil

	local ch = net.data.choise
	if type(ch) ~= "table" or ch.rarity ~= "gray" or type(ch.choise) ~= "table" or #ch.choise == 0 then
		return
	end
	if ch.seq ~= ST.last_choise_seq then
		ST.last_choise_seq = ch.seq
		ST.gray_seq_tries = 0
	end
	if ST.gray_seq_tries >= 3 then return end

	local lp = net.data.local_player_id
	local upg_entry = (lp ~= nil and lp >= 0) and net.data.upgrades[tostring(lp)] or nil
	local raw_prio = type(upg_entry) == "table" and upg_entry.priority or nil
	local pinned = (type(raw_prio) == "string" and raw_prio ~= "") and raw_prio or nil

	local want_id, send_prio
	if pinned ~= nil then
		want_id = pinned
		send_prio = 0
	else
		if want_cfg == nil then return end
		want_id = want_cfg
		send_prio = 1
	end
	if F.has_enemy_near(ctx, 800) then return end

	local match_idx = nil
	for i = 1, #ch.choise do
		local c = ch.choise[i]
		if type(c) == "table" and c.name == want_id then
			match_idx = tonumber(c.idx)
			break
		end
	end
	if match_idx == nil then return end

	local pnl = net.find_panel("Cards") or net.find_panel("ChoiseSmallPanel")
	ST.gray_seq_tries = ST.gray_seq_tries + 1
	if net.send_custom("activate_choise", { chosen = match_idx, priority = send_prio }, pnl) then
		ST.gray_cd_until = ctx.now + 1.2
		log.info("gray priority sent", { talent = want_id, chosen = match_idx, priority = send_prio, try = ST.gray_seq_tries })
	else
		ST.gray_cd_until = ctx.now + 0.5
		log.info("gray priority send failed", { talent = want_id, chosen = match_idx, try = ST.gray_seq_tries })
	end
end

function F.draw_sniper_ui()
	F.ensure_fonts()
	local screen = Render.ScreenSize()
	if not ST.pos_loaded then
		ST.pos_loaded = true
		ST.x = store.read_int(K.CFG_FILE, "sniper_x", math.floor(screen.x * 0.5 - K.WIN_W * 0.5))
		ST.y = store.read_int(K.CFG_FILE, "sniper_y", 72)
	end
	if ST.drag and Menu.Opened() then ST.drag = false end
	if ST.drag then
		local mx, my = Input.GetCursorPos()
		ST.x = mx - ST.dx
		ST.y = my - ST.dy
	end
	ST.x = math.max(8, math.min(screen.x - K.WIN_W - 8, ST.x))
	ST.y = math.max(8, math.min(screen.y - 140, ST.y))

	local count = #ST.purples
	local content_h = count > 0 and (count * (K.ROW_H + K.ROW_GAP) - K.ROW_GAP) or 46
	local list_h = math.min(K.MAX_LIST_H, math.max(46, content_h))
	ST.max_scroll = math.max(0, content_h - list_h)
	if ST.scroll > ST.max_scroll then ST.scroll = ST.max_scroll end

	local branch_h = 24
	local win_h = K.HDR_H + K.PAD + branch_h + 6 + list_h + K.PAD + K.FTR_H
	local x, y, w = ST.x, ST.y, K.WIN_W
	F.set_rect(ST.rects.win, x, y, w, win_h)
	F.set_rect(ST.rects.hdr, x, y, w, K.HDR_H)

	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + win_h), C.BG, 8, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(Vec2(x, y), Vec2(x + w, y + win_h), C.BORDER, 8, Enum.DrawFlags.RoundCornersAll, 1)
	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + K.HDR_H), C.HDR, 8, Enum.DrawFlags.RoundCornersTop)

	Render.Text(ST.f_bold, 13, loc.t("x6_ut_sniper_title"), Vec2(x + 12, y + 8), C.PURPLE)

	local badge = loc.t(ST.refresh_open and "x6_ut_sniper_ready" or "x6_ut_sniper_waiting")
	local badge_c = ST.refresh_open and C.GREEN or C.MUTED
	local bsz = Render.TextSize(ST.f_bold, 11, badge)
	Render.Text(ST.f_bold, 11, badge, Vec2(x + w - bsz.x - 42, y + 10), badge_c)

	local cx, cy, cw, ch = x + w - 28, y + 6, 20, 20
	F.set_rect(ST.rects.close, cx, cy, cw, ch)
	Render.FilledRect(Vec2(cx, cy), Vec2(cx + cw, cy + ch), C.BTN_CLOSE, 4, Enum.DrawFlags.RoundCornersAll)
	Render.Text(ST.f_bold, 12, "X", Vec2(cx + 6, cy + 3), C.TEXT)

	local lx = x + K.PAD
	local by = y + K.HDR_H + K.PAD
	local lw = w - K.PAD * 2
	local brects = ST.rects.branches
	local br_order = { 1, 2, 3, 4, 0 }
	local br_gap = 6
	local br_w = math.floor((lw - br_gap * 4) / 5)
	for bi = 1, 5 do
		local sn = br_order[bi]
		local bx = lx + (bi - 1) * (br_w + br_gap)
		local avail, sel = 0, 0
		for ti = 1, count do
			local pt = ST.purples[ti]
			if pt.sn == sn and not pt.maxed and not pt.locked then
				avail = avail + 1
				if ST.wanted[pt.name] == true then sel = sel + 1 end
			end
		end
		local active = avail > 0 and sel == avail
		local bg = avail == 0 and C.ROW_LOCK or (active and C.ROW_ON or C.BTN_CLEAR)
		local brd = active and C.BORDER_ON or C.BORDER
		Render.FilledRect(Vec2(bx, by), Vec2(bx + br_w, by + branch_h), bg, 4, Enum.DrawFlags.RoundCornersAll)
		Render.Rect(Vec2(bx, by), Vec2(bx + br_w, by + branch_h), brd, 4, Enum.DrawFlags.RoundCornersAll, 1)
		local btxt = (K.SKILL_TAG[sn] or "?") .. " " .. tostring(sel) .. "/" .. tostring(avail)
		local btsz = Render.TextSize(ST.f_bold, 11, btxt)
		Render.Text(ST.f_bold, 11, btxt, Vec2(bx + (br_w - btsz.x) * 0.5, by + 5), avail == 0 and C.MUTED or (active and C.PURPLE or C.TEXT))
		local br = brects[bi]
		if br == nil then br = {}; brects[bi] = br end
		F.set_rect(br, bx, by, br_w, branch_h)
		br.sn = sn
	end

	local ly = by + branch_h + 6
	F.set_rect(ST.rects.list, lx, ly, lw, list_h)
	Render.FilledRect(Vec2(lx, ly), Vec2(lx + lw, ly + list_h), C.PANE, 6, Enum.DrawFlags.RoundCornersAll)

	local rrects = ST.rects.rows
	local rn = 0
	Render.PushClip(Vec2(lx, ly), Vec2(lx + lw, ly + list_h), true)
	if count == 0 then
		Render.Text(ST.f_reg, 12, loc.t("x6_ut_sniper_empty"), Vec2(lx + 10, ly + 14), C.MUTED)
	else
		local ry = ly - ST.scroll
		for i = 1, count do
			local t = ST.purples[i]
			if (ry + K.ROW_H) >= ly and ry <= (ly + list_h) then
				local on = ST.wanted[t.name] == true
				local dis = t.maxed or t.locked
				local active_on = on and not dis
				local bg = dis and C.ROW_LOCK or (active_on and C.ROW_ON or C.ROW)
				local brd = active_on and C.BORDER_ON or C.BORDER
				Render.FilledRect(Vec2(lx + 2, ry), Vec2(lx + lw - 2, ry + K.ROW_H), bg, 4, Enum.DrawFlags.RoundCornersAll)
				if active_on then
					Render.Rect(Vec2(lx + 2, ry), Vec2(lx + lw - 2, ry + K.ROW_H), brd, 4, Enum.DrawFlags.RoundCornersAll, 1)
				end

				local cbx, cby = lx + 8, ry + 6
				Render.Rect(Vec2(cbx, cby), Vec2(cbx + 14, cby + 14), active_on and C.PURPLE or C.MUTED, 3, Enum.DrawFlags.RoundCornersAll, 1)
				if active_on then
					Render.FilledRect(Vec2(cbx + 3, cby + 3), Vec2(cbx + 11, cby + 11), C.PURPLE, 2, Enum.DrawFlags.RoundCornersAll)
				elseif t.locked and on then
					Render.FilledRect(Vec2(cbx + 3, cby + 3), Vec2(cbx + 11, cby + 11), C.MUTED, 2, Enum.DrawFlags.RoundCornersAll)
				end

				local tag = "[" .. (K.SKILL_TAG[t.sn] or "?") .. "]"
				Render.Text(ST.f_bold, 11, tag, Vec2(lx + 28, ry + 7), t.main == 1 and C.GOLD or C.MUTED)

				local status = t.maxed and loc.t("x6_ut_sniper_max") or (t.locked and loc.t("x6_ut_sniper_req") or (tostring(t.lvl) .. "/" .. tostring(t.ml)))
				local st_c = t.maxed and C.MUTED or (t.locked and C.RED or (on and C.GREEN or C.MUTED))
				local ssz = Render.TextSize(ST.f_bold, 11, status)
				local st_x = lx + lw - ssz.x - 10
				Render.Text(ST.f_bold, 11, status, Vec2(st_x, ry + 7), st_c)

				local txt_x = lx + 56
				local txt_w = math.max(40, st_x - txt_x - 6)
				local label_txt = (loc.lang() == "ru") and t.ru or t.en
				Render.PushClip(Vec2(txt_x, ry), Vec2(txt_x + txt_w, ry + K.ROW_H), true)
				Render.Text(ST.f_reg, 12, label_txt, Vec2(txt_x, ry + 6), dis and C.MUTED or C.TEXT)
				Render.PopClip()

				if not dis then
					rn = rn + 1
					local rr = rrects[rn]
					if rr == nil then rr = {}; rrects[rn] = rr end
					F.set_rect(rr, lx + 2, math.max(ly, ry), lw - 4, math.min(ly + list_h, ry + K.ROW_H) - math.max(ly, ry))
					rr.name = t.name
				end
			end
			ry = ry + K.ROW_H + K.ROW_GAP
		end
	end
	Render.PopClip()
	for i = rn + 1, #rrects do rrects[i] = nil end

	local fy = ly + list_h + K.PAD
	local clr_w = 78
	F.set_rect(ST.rects.clear, lx, fy, clr_w, 28)
	Render.FilledRect(Vec2(lx, fy), Vec2(lx + clr_w, fy + 28), C.BTN_CLEAR, 5, Enum.DrawFlags.RoundCornersAll)
	local cl_txt = loc.t("x6_ut_sniper_clear")
	local cl_sz = Render.TextSize(ST.f_reg, 12, cl_txt)
	Render.Text(ST.f_reg, 12, cl_txt, Vec2(lx + (clr_w - cl_sz.x) * 0.5, fy + 7), C.TEXT)

	local want_ab, want_hero = F.count_wanted()
	local total_want = want_ab + want_hero
	local can_go = ST.refresh_open and total_want > 0
	local go_x = lx + clr_w + 8
	local go_w = lw - clr_w - 8
	F.set_rect(ST.rects.reroll, go_x, fy, go_w, 28)
	Render.FilledRect(Vec2(go_x, fy), Vec2(go_x + go_w, fy + 28), can_go and C.BTN_GO or C.BTN_OFF, 5, Enum.DrawFlags.RoundCornersAll)
	local go_txt = total_want > 0 and (loc.t("x6_ut_sniper_btn") .. " (" .. tostring(total_want) .. ")") or loc.t("x6_ut_sniper_hint")
	local go_sz = Render.TextSize(ST.f_bold, 12, go_txt)
	Render.Text(ST.f_bold, 12, go_txt, Vec2(go_x + (go_w - go_sz.x) * 0.5, fy + 7), can_go and C.TEXT or C.MUTED)
end

function M.toggle_sniper_ui()
	ST.ui_manual_open = not ST.ui_manual_open
	if ST.ui_manual_open then
		ST.dismissed_refresh = false
	end
end

function M.on_modifier_create(entity, modifier)
	if not cfg.v.utility.enabled or not cfg.v.utility.treasure then return end
	if entity == nil or modifier == nil then return end
	if not ctx_mod.in_game or ctx_mod.me_name ~= "npc_dota_hero_muerta" then return end
	if Entity.GetTeamNum(entity) ~= ctx_mod.me_team then return end
	if Modifier.GetName(modifier) == K.MUERTA_BOUNTY_MOD then
		ST.muerta_target = entity
	end
end

local GADGET_NAME = ITEM_PFX .. "patrol_razor"
local TOWER_AURA = "modifier_razor_tower_custom_aura"
local TOWER_TIMER = "modifier_razor_tower_custom_timer"
local TOWER_FRIENDLY_AURA = "modifier_razor_tower_custom_friendly_aura"

local function find_gadget_tower(units, me, start_t)
	if units == nil then return nil, nil end
	for i = 1, #units do
		local tower = units[i]
		if tower ~= nil and NPC.IsStructure(tower) and Entity.IsAlive(tower) then
			local aura = NPC.GetModifier(tower, TOWER_AURA)
			if aura ~= nil and Modifier.GetCaster(aura) == me and (Modifier.GetCreationTime(aura) or 0) >= start_t - 0.15 then
				return tower, Entity.GetTeamNum(tower)
			end
		end
	end
	return nil, nil
end

function F.tick_courier_burst(ctx)
	if not cfg.v.utility.courier_burst or ctx.me_player == nil or ctx.now < ST.next_burst_check then return end
	ST.next_burst_check = ctx.now + 0.25
	local my_pid = ctx.me_pid
	if my_pid == nil or my_pid < 0 then
		my_pid = Player.GetPlayerID(ctx.me_player)
	end
	local cour = F.find_local_courier(ctx, my_pid)
	if cour == nil or not NPC.IsRunning(cour) then return end
	local ab_burst = NPC.GetAbility(cour, K.COUR_BURST)
	if ab_burst == nil or Ability.GetLevel(ab_burst) <= 0 or not Ability.IsReady(ab_burst) then return end
	local want_burst = (ST.cour_target_idx ~= 0 or ST.cargo ~= nil or ST.native_pickup)
	if not want_burst and ctx.me ~= nil then
		local cx, cy = Entity.GetAbsOriginXYZ(cour)
		local has_item = false
		for slot = 0, 8 do
			if NPC.GetItemByIndex(cour, slot) ~= nil then
				has_item = true
				break
			end
		end
		if has_item and F.dist2d(cx, cy, ctx.me_x, ctx.me_y) > 750 then
			want_burst = true
		elseif ctx.enemies ~= nil then
			for i = 1, #ctx.enemies do
				local e = ctx.enemies[i]
				if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) then
					local ex, ey = Entity.GetAbsOriginXYZ(e)
					if F.dist2d(cx, cy, ex, ey) <= 950 then
						want_burst = true
						break
					end
				end
			end
		end
	end
	if want_burst then
		orders.prepare(ctx.me_player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, nil, ab_burst, cour, orders.PRIO.UTILITY, 0.10, 0.40, false, "x6_cour_burst")
	end
end

function M.on_order(data)
	if data == nil or data.npc == nil then return true end
	local is_manual = (data.identifier == nil or data.identifier == "")
	if is_manual and ctx_mod.me ~= nil and data.npc ~= ctx_mod.me and NPC.IsIllusion(data.npc)
		and Entity.IsSameTeam(data.npc, ctx_mod.me) then
		farm_core.pause_unit(data.npc, ctx_mod.now + 2.5)
	end
	if not cfg.v.utility.enabled then return true end
	if is_manual and data.npc ~= ctx_mod.me and cfg.v.utility.orbs
		and (data.npc == ST.courier or data.npc == Couriers.GetLocal()) then
		local ab_name = data.ability ~= nil and Ability.GetName(data.ability) or nil
		if ab_name ~= "courier_burst" then
			ST.native_pickup = (ab_name == "courier_shield")
			ST.native_pickup_until = ST.native_pickup and (ctx_mod.now + 4.0) or 0
			ST.cour_pause = ctx_mod.now + 4.0
			ST.cour_target_idx = 0
			ST.picked_by_script = false
			ST.delivery_attempts = 0
			log.info("courier orb paused", { order = data.order, ability = ab_name })
		end
	end
	if data.npc == ctx_mod.me and cfg.v.utility.gadget_refresh
		and data.identifier ~= "x6_gadget_refresh"
		and data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION
		and data.ability ~= nil and data.position ~= nil
		and Ability.GetName(data.ability) == GADGET_NAME then
		local p = data.position
		ST.gadget = {
			pos = Vector(p.x, p.y, p.z),
			start = ctx_mod.now,
			check = ctx_mod.now + 0.10,
			entered = false,
		}
	end
	return true
end

function F.tick_gadget(ctx)
	local g = ST.gadget
	if g == nil then return end
	local now, me = ctx.now, ctx.me
	if not cfg.v.utility.gadget_refresh or not ctx.me_alive or me == nil or now < g.start
		or cfg.v.core.disabled_items.patrol_razor then
		ST.gadget = nil
		return
	end
	if now < g.check then return end
	if g.tower == nil then
		g.check = now + 0.15
		if now - g.start > 2.5 then
			ST.gadget = nil
			return
		end
		local tower, team = find_gadget_tower(NPCs.InRadius(g.pos, 2200, ctx.me_team, Enum.TeamType.TEAM_ENEMY, true, false), me, g.start)
		if tower == nil then
			tower, team = find_gadget_tower(NPCs.InRadius(Entity.GetAbsOrigin(me), 2000, ctx.me_team, Enum.TeamType.TEAM_ENEMY, true, false), me, g.start)
		end
		if tower ~= nil then
			g.tower = tower
			g.team = team
			log.info("gadget tower locked", { team = team })
		else
			return
		end
	end
	local tower = g.tower
	if not Entity.IsEntity(tower) or not Entity.IsAlive(tower) or Entity.IsDormant(tower)
		or Entity.GetTeamNum(tower) ~= g.team or g.team == ctx.me_team then
		ST.gadget = nil
		return
	end
	local aura = NPC.GetModifier(tower, TOWER_AURA)
	if aura == nil or Modifier.GetCaster(aura) ~= me or NPC.HasModifier(tower, TOWER_FRIENDLY_AURA) then
		ST.gadget = nil
		return
	end
	local die = Modifier.GetDieTime(aura) or 0
	if die <= 0 then
		local tmod = NPC.GetModifier(tower, TOWER_TIMER)
		if tmod ~= nil then die = Modifier.GetDieTime(tmod) or 0 end
	end
	if die <= now then
		ST.gadget = nil
		return
	end
	local rem = die - now
	g.check = now + (rem <= 2.2 and 0.08 or 0.20)
	if g.sent ~= nil then
		if die <= g.sent + 0.15 then return end
		log.info("gadget refresh confirmed", { team = g.team, extended = die - g.sent })
		g.sent = nil
	end
	local pos = Entity.GetAbsOrigin(tower)
	local dist = F.dist2d(ctx.me_x, ctx.me_y, pos.x, pos.y)
	if dist <= 1450 then
		g.entered = true
	elseif g.entered and dist > 1650 then
		ST.gadget = nil
		return
	end
	if not g.entered or dist > 1450 then return end
	if rem > math.min(1.10, 0.55 + (ctx.ping or 0) * 2)
		or F.unit_disabled_basic(me)
		or NPC.IsChannellingAbility(me)
		or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE)
		or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
		or orders.has_pending(me) then
		return
	end
	local it = NPC.GetItem(me, GADGET_NAME, true)
	if it == nil or not Item.IsItemEnabled(it) or not Ability.IsReady(it) or not Ability.IsActivated(it)
		or ((Item.GetCurrentCharges(it) or 0) <= 0 and (Ability.GetCurrentCharges(it) or 0) <= 0)
		or not Ability.IsCastable(it, NPC.GetMana(me)) then
		return
	end
	if orders.cast_position(me, it, pos, orders.PRIO.UTILITY, 0.10, 0.10, false, "x6_gadget_refresh") then
		g.sent = die
		log.info("gadget refresh order", { team = g.team, remaining = rem })
	end
end

function M.on_update(ctx)
	if not cfg.v.utility.enabled then
		ST.gadget = nil
		ST.cargo = nil
		ST.cour_target_idx = 0
		ST.picked_by_script = false
		ST.native_pickup = false
		return
	end
	F.tick_gadget(ctx)
	F.tick_midas(ctx)
	F.tick_dust(ctx)
	F.tick_orbs(ctx)
	F.tick_courier_burst(ctx)
	F.tick_treasure(ctx)
	F.tick_sniper(ctx)
	F.tick_gray_prio(ctx)
	farm_core.tick_illusions(ctx)
end

function M.on_update_ex(now)
	F.tick_draft(now)
end

function M.on_draw(ctx)
	local u = cfg.v.utility
	if not u.enabled then return end
	if u.treasure and ctx.in_game then
		F.draw_treasure(ctx)
	end
	if not u.reroll then return end
	if not ST.ui_manual_open and (not ST.refresh_open or ST.dismissed_refresh) then return end
	F.draw_sniper_ui()
end

function M.on_key(data)
	if data == nil then return true end
	if Menu.Opened() then ST.drag = false; return true end
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then return true end
	local u = cfg.v.utility
	if not u.enabled or not u.reroll then return true end
	if not ST.ui_manual_open and (not ST.refresh_open or ST.dismissed_refresh) then return true end

	local mx, my = Input.GetCursorPos()
	local in_win = F.in_rect(mx, my, ST.rects.win)

	if data.event == Enum.EKeyEvent.EKeyEvent_SCROLL_UP or data.event == Enum.EKeyEvent.EKeyEvent_SCROLL_DOWN then
		if in_win and F.in_rect(mx, my, ST.rects.list) then
			local step = (data.event == Enum.EKeyEvent.EKeyEvent_SCROLL_DOWN) and 28 or -28
			ST.scroll = math.max(0, math.min(ST.max_scroll, ST.scroll + step))
			return false
		end
		return true
	end

	if data.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end

	if data.event == Enum.EKeyEvent.EKeyEvent_KEY_UP and ST.drag then
		ST.drag = false
		store.write_int(K.CFG_FILE, "sniper_x", ST.x)
		store.write_int(K.CFG_FILE, "sniper_y", ST.y)
		return false
	end

	if data.event ~= Enum.EKeyEvent.EKeyEvent_KEY_DOWN or not in_win then
		return true
	end

	if F.in_rect(mx, my, ST.rects.close) then
		ST.ui_manual_open = false
		ST.dismissed_refresh = true
		return false
	end

	if F.in_rect(mx, my, ST.rects.hdr) then
		ST.drag = true
		ST.dx = mx - ST.x
		ST.dy = my - ST.y
		return false
	end

	if F.in_rect(mx, my, ST.rects.clear) then
		for k in pairs(ST.wanted) do ST.wanted[k] = nil end
		F.save_wanted()
		return false
	end

	local brects = ST.rects.branches
	for i = 1, #brects do
		local br = brects[i]
		if F.in_rect(mx, my, br) then
			local sn = br.sn
			local avail, sel = 0, 0
			for j = 1, #ST.purples do
				local pt = ST.purples[j]
				if pt.sn == sn and not pt.maxed and not pt.locked then
					avail = avail + 1
					if ST.wanted[pt.name] == true then sel = sel + 1 end
				end
			end
			if avail > 0 then
				local target_val = (sel < avail) and true or nil
				for j = 1, #ST.purples do
					local pt = ST.purples[j]
					if pt.sn == sn and not pt.maxed and not pt.locked then
						ST.wanted[pt.name] = target_val
					end
				end
				F.save_wanted()
			end
			return false
		end
	end

	if F.in_rect(mx, my, ST.rects.reroll) then
		F.execute_reroll(GameRules.GetGameTime())
		return false
	end

	local rrects = ST.rects.rows
	for i = 1, #rrects do
		local rr = rrects[i]
		if F.in_rect(mx, my, rr) then
			ST.wanted[rr.name] = not ST.wanted[rr.name] or nil
			F.save_wanted()
			return false
		end
	end

	return false
end

function M.on_game_end()
	ST.next_midas_check = 0
	ST.next_dust_check = 0
	ST.next_dust_cast = 0
	ST.next_orb_check = 0
	ST.next_orb_cast = 0
	ST.next_deliver_cast = 0
	ST.orb_seen = {}
	ST.orb_alive = {}
	ST.orb_eligible = {}
	ST.courier = nil
	ST.next_courier_npc_scan = 0
	ST.next_burst_check = 0
	ST.native_pickup_until = 0
	ST.midas_cache = {}
	ST.cour_target_idx = 0
	ST.cour_order_at = 0
	ST.cour_pause = 0
	ST.delivery_attempts = 0
	ST.cargo = nil
	ST.cargo_since = 0
	ST.picked_by_script = false
	ST.native_pickup = false
	ST.pickup_idx = nil
	ST.pickup_seen = nil
	ST.pickup_attempts = 0
	ST.pickup_dist = math.huge
	ST.next_orb_dbg = 0
	ST.gadget = nil
	ST.logged_no_courier = false
	ST.seen = {}
	ST.seen_ver = 0
	ST.next_draft_check = 0
	ST.draft_turn_at = 0
	ST.draft_next_try = 0
	ST.draft_tries = 0
	ST.draft_last_hero = nil
	ST.next_sniper_check = 0
	ST.next_purples_load = 0
	ST.purples_hero = nil
	ST.purples = {}
	ST.wanted = {}
	ST.last_net_ver = -1
	ST.refresh_open = false
	ST.dismissed_refresh = false
	ST.reroll_cd_until = 0
	ST.ui_manual_open = false
	ST.muerta_target = nil
	ST.next_treas_scan = 0
	ST.next_dig_cast = 0
	ST.kunkka_pos = nil
	ST.kunkka_seq = 0
	ST.last_choise_seq = 0
	ST.gray_seq_tries = 0
	ST.gray_cd_until = 0
	ST.drag = false
	ST.scroll = 0
end

return M
