local cfg = use("core.cfg")
local log = use("core.log")
local net = use("core.net")
local orders = use("core.orders")
local ddb = use("features.dodger_db")
local combat = use("heroes.combat_core")

local M = {
	watching_particles = false,
}

local K = {
	ITEM_PFX = "it" .. "em_",
	ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	MAX_PROJS = 24,
	MAX_LINS = 24,
	MAX_AOES = 24,
	MAX_WINDUPS = 16,
	SEG_STEPS = 20,
	TWO_PI = math.pi * 2,
	BLINK_ANGLES = { 0, 0.61, -0.61, 1.22, -1.22, 1.83, -1.83, 2.53, -2.53, math.pi },
	SAFE_STATES = {
		[Enum.ModifierState.MODIFIER_STATE_INVULNERABLE] = true,
		[Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME] = true,
		[Enum.ModifierState.MODIFIER_STATE_NIGHTMARED] = true,
	},
	REFLECT_MODS = {
		modifier_antimage_counterspell = true,
		modifier_antimage_counterspell_custom_active = true,
	},
	ITEM_REFLECT_MODS = {
		modifier_item_lotus_orb_active = true,
		modifier_item_lotus_orb_custom_reflect = true,
		modifier_alchemist_gold_shiva_custom_reflect = true,
	},
	NO_THINK_STATES = {
		[Enum.ModifierState.MODIFIER_STATE_STUNNED] = true,
		[Enum.ModifierState.MODIFIER_STATE_HEXED] = true,
		[Enum.ModifierState.MODIFIER_STATE_NIGHTMARED] = true,
		[Enum.ModifierState.MODIFIER_STATE_FEARED] = true,
		[Enum.ModifierState.MODIFIER_STATE_TAUNTED] = true,
		[Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME] = true,
		[Enum.ModifierState.MODIFIER_STATE_FROZEN] = true,
	},
	DISPEL = Enum.DispellableTypes,
	UNDISPELLABLE_MODS = {
		modifier_item_gungir_custom_leash = true,
		modifier_item_alchemist_gold_khanda_break = true,
		modifier_item_skypiercer_custom_steal_target = true,
	},
	FORCE_PURGABLE_MODS = {
		modifier_item_alchemist_gold_khanda_root = true,
	},
	CREEP_AOES = {
		neutral_centaur_stun = { key = "aoe", def = 250 },
		neutral_ursa_clap = { key = "aoe", def = 250 },
		neutral_prawler_clap = { key = "aoe", def = 350 },
		neutral_frostgolem_root = { key = "radius", def = 250 },
		neutral_eimermole_slam = { key = "radius", def = 275 },
		neutral_ogre_seal_flop = { key = "radius", def = 275 },
	},
}

local modifier_state = Enum.ModifierState
local behavior = Enum.AbilityBehavior
local channel_safe = behavior.DOTA_ABILITY_BEHAVIOR_IGNORE_CHANNEL | behavior.DOTA_ABILITY_BEHAVIOR_DONT_CANCEL_CHANNEL
do
	local mask = 0
	local names = {
		"MODIFIER_STATE_SILENCED",
		"MODIFIER_STATE_ROOTED",
		"MODIFIER_STATE_DISARMED",
		"MODIFIER_STATE_TETHERED",
		"MODIFIER_STATE_MUTED",
		"MODIFIER_STATE_STUNNED",
		"MODIFIER_STATE_HEXED",
		"MODIFIER_STATE_FEARED",
		"MODIFIER_STATE_NIGHTMARED",
		"MODIFIER_STATE_FROZEN",
		"MODIFIER_STATE_TAUNTED",
	}
	for i = 1, #names do
		local v = modifier_state[names[i]]
		if type(v) == "number" and v >= 0 and v < 64 then
			mask = mask | (1 << v)
		end
	end
	K.DISPEL_STATES = mask
end

local C = {
	AOE_FILL = Color(235, 85, 75, 220),
	LINE_WARN = Color(255, 165, 65, 220),
	PROJ_WARN = Color(255, 95, 95, 230),
	TEXT = Color(245, 245, 245, 255),
}

local ST = {
	projs = {},
	lins = {},
	aoes = {},
	creep_aoes = {},
	windups = {},
	delayed = {},
	threats = {},
	threat_count = 0,
	phase_map = {},
	handled = {},
	handled_spell = {},
	local_cd = {},
	watch_particles = {},
	watch_count = 0,
	my_casts = {},
	enemy_talents = {},
	enemy_phase_cache = {},
	my_tools = {},
	last_net_ver = -1,
	next_tools_scan = 0,
	next_prune_t = 0,
	post_cast_until = 0,
	pending_cast = {},
	tool_state = {},
	last_step_t = 0,
	last_dispel_t = 0,
	dispel_tried = {},
	dispel_watch = {},
	ally_history = {},
	dispel_basic_keys = {},
	dispel_basic_n = 0,
	dispel_strong_keys = {},
	dispel_strong_n = 0,
	dispel_dirty = false,
	next_dispel_scan = 0,
	tick_id = 0,
	cast_seq = 0,
	proj_seq = 0,
	windup_seq = 0,
	enemy_pos = {},
	anti_init_cd = {},
	font = nil,
}

local F = {}

function F.add_threat(tti)
	local index = ST.threat_count + 1
	local threat = ST.threats[index]
	if threat == nil then
		threat = {}
		ST.threats[index] = threat
	end
	ST.threat_count = index
	threat.tti = tti
	threat.phase_no_iframe = false
	threat.cone_cos = nil
	return threat
end

function F.spell_key(source, id)
	if source == nil or not Entity.IsEntity(source) then return nil end
	return tostring(Entity.GetIndex(source)) .. ":" .. id
end

function F.is_allowed_source(src)
	if src == nil then return true end
	if not Entity.IsEntity(src) then return true end
	if Entity.IsHero(src) then
		return ddb.ALLOWED_UNITS[NPC.GetUnitName(src)] == true
	end
	return false
end

function F.unit_facing_dot(caster, tx, ty)
	local cx, cy = Entity.GetAbsOriginXYZ(caster)
	local dx = tx - cx
	local dy = ty - cy
	local d = math.sqrt(dx * dx + dy * dy)
	if d < 1 then return 1.0, 0 end
	local rot = Entity.GetRotation(caster)
	local fwd = rot:GetForward()
	local fx, fy = fwd.x, fwd.y
	local fl = math.sqrt(fx * fx + fy * fy)
	if fl < 0.001 then return 1.0, d end
	return (dx / d) * (fx / fl) + (dy / d) * (fy / fl), d
end

function F.sync_enemy_talents()
	if net.version == ST.last_net_ver then return end
	ST.last_net_ver = net.version
	local upg_all = net.data.upgrades
	if type(upg_all) ~= "table" then return end
	for k, entry in pairs(upg_all) do
		local pid = tonumber(k)
		if pid ~= nil and type(entry) == "table" and type(entry.upgrades) == "table" then
			local rec = ST.enemy_talents[pid]
			if rec == nil then
				rec = { pierce = {}, cc = {}, fast = {} }
				ST.enemy_talents[pid] = rec
			else
				for pk in pairs(rec.pierce) do rec.pierce[pk] = nil end
				for ck in pairs(rec.cc) do rec.cc[ck] = nil end
				for fk in pairs(rec.fast) do rec.fast[fk] = nil end
			end
			for tname, lvl in pairs(entry.upgrades) do
				if (tonumber(lvl) or 0) > 0 then
					local pa = ddb.TALENT_PIERCE[tname]
					if pa ~= nil then
						for sid in pairs(pa) do rec.pierce[sid] = true end
					end
					local ca = ddb.TALENT_CC[tname]
					if ca ~= nil then
						for sid in pairs(ca) do rec.cc[sid] = true end
					end
					local fa = ddb.TALENT_FAST[tname]
					if fa ~= nil then
						for sid in pairs(fa) do rec.fast[sid] = true end
					end
				end
			end
		end
	end
end

function F.source_pierces_bkb(source, sp_id, base_bkb)
	if not base_bkb then return true end
	if source == nil or not Entity.IsEntity(source) or not Entity.IsHero(source) then return false end
	local pid = Hero.GetPlayerID(source)
	if pid == nil or pid < 0 then return false end
	local rec = ST.enemy_talents[pid]
	return rec ~= nil and rec.pierce[sp_id] == true
end

function F.source_adds_cc(source, sp_id)
	if source == nil or not Entity.IsEntity(source) or not Entity.IsHero(source) then return false end
	local pid = Hero.GetPlayerID(source)
	if pid == nil or pid < 0 then return false end
	local rec = ST.enemy_talents[pid]
	return rec ~= nil and rec.cc[sp_id] == true
end

function F.source_fast_cast(source, sp_id)
	if source == nil or not Entity.IsEntity(source) or not Entity.IsHero(source) then return false end
	local pid = Hero.GetPlayerID(source)
	if pid == nil or pid < 0 then return false end
	local rec = ST.enemy_talents[pid]
	return rec ~= nil and rec.fast[sp_id] == true
end

function F.prune_handled(now)
	if now < ST.next_prune_t then return end
	ST.next_prune_t = now + 1.0
	for k, exp in pairs(ST.handled) do
		if now >= exp then ST.handled[k] = nil end
	end
	for k, exp in pairs(ST.handled_spell) do
		if now >= exp then ST.handled_spell[k] = nil end
	end
	for k, exp in pairs(ST.local_cd) do
		if now >= exp then ST.local_cd[k] = nil end
	end
	for k, exp in pairs(ST.dispel_tried) do
		if now >= exp then ST.dispel_tried[k] = nil end
	end
	if ST.watch_count > 0 then
		local cnt = 0
		for k, rec in pairs(ST.watch_particles) do
			if now > rec.start_t + 1.5 then
				ST.watch_particles[k] = nil
			else
				cnt = cnt + 1
			end
		end
		ST.watch_count = cnt
		M.watching_particles = cnt > 0
	end
end

function F.scan_my_tools(me, now)
	if now < ST.next_tools_scan then return end
	ST.next_tools_scan = now + 0.10
	local tools = ST.my_tools
	local n = 0

	for i = 1, #K.ITEM_SLOTS do
		local it = NPC.GetItemByIndex(me, K.ITEM_SLOTS[i])
		if it ~= nil then
			local key = ddb.normalize_name(Ability.GetName(it))
			local spec = ddb.TOOLS_ITEM[key]
			if spec ~= nil then
				n = n + 1
				local slot = tools[n]
				if slot == nil then slot = {}; tools[n] = slot end
				slot.ab = it
				slot.ab_idx = Entity.GetIndex(it)
				slot.slot_index = K.ITEM_SLOTS[i]
				slot.name = key
				slot.is_item = true
				slot.spec = spec
			end
		end
	end

	for idx = 0, 23 do
		local ab = NPC.GetAbilityByIndex(me, idx)
		if ab ~= nil and Ability.GetLevel(ab) > 0 then
			local raw = Ability.GetName(ab)
			local spec = ddb.TOOLS_SPELL[raw]
			local key = raw
			if spec == nil and raw and not raw:match("_legendary$") then
				key = ddb.normalize_name(raw)
				spec = ddb.TOOLS_SPELL[key]
			end
			if spec ~= nil then
				n = n + 1
				local slot = tools[n]
				if slot == nil then slot = {}; tools[n] = slot end
				slot.ab = ab
				slot.ab_idx = Entity.GetIndex(ab)
				slot.slot_index = idx
				slot.name = key
				slot.is_item = false
				slot.spec = spec
			end
		end
	end

	for i = n + 1, #tools do
		tools[i] = nil
	end
end

function F.is_me_already_safe(me, threat)
	for st_id in pairs(K.SAFE_STATES) do
		if NPC.HasState(me, st_id) then return true end
	end
	if threat.bkb and not threat.pierces then
		if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_DEBUFF_IMMUNE) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE) then
			return true
		end
	end
	if threat.reflect then
		if NPC.IsLinkensProtected(me) or NPC.IsMirrorProtected(me) or NPC.HasAnyModifier(me, K.REFLECT_MODS) then
			return true
		end
		if NPC.HasModifier(me, K.ITEM_PFX .. "sphere_custom_block") or NPC.HasModifier(me, "modifier_" .. K.ITEM_PFX .. "mirror_shield_custom_block") then
			return true
		end
		local it_sph = NPC.GetItem(me, K.ITEM_PFX .. "sphere_custom", true)
		if it_sph ~= nil and Item.IsItemEnabled(it_sph) and Ability.IsReady(it_sph) then
			return true
		end
		local it_mir = NPC.GetItem(me, K.ITEM_PFX .. "mirror_shield_custom", true)
		if it_mir ~= nil and Item.IsItemEnabled(it_mir) and Ability.IsReady(it_mir) then
			return true
		end
	end
	return false
end

function F.is_point_safe_from_threat(px, py, threat, hull)
	if threat.kind == "aoe" or threat.kind == "windup" then
		local r = (threat.r or 300) + hull + 90
		local dx = px - threat.src_x
		local dy = py - threat.src_y
		if (dx * dx + dy * dy) <= (r * r) then return false end
	elseif threat.kind == "linear" and threat.dx ~= nil then
		local rx = px - threat.hx
		local ry = py - threat.hy
		local proj = rx * threat.dx + ry * threat.dy
		if proj >= -80 and proj <= (threat.max_dist or 1600) then
			local cx = threat.hx + threat.dx * proj
			local cy = threat.hy + threat.dy * proj
			local ex = px - cx
			local ey = py - cy
			local r = (threat.r or 140) + hull + 100
			if (ex * ex + ey * ey) <= (r * r) then return false end
		end
	elseif threat.kind == "phase" then
		local dx, dy = px - threat.src_x, py - threat.src_y
		if threat.sp_r then
			if dx * dx + dy * dy <= (threat.sp_r + hull + 60)^2 then return false end
		elseif threat.cone_cos then
			local dist = math.sqrt(dx * dx + dy * dy)
			if dist <= threat.cone_range + hull and dx * threat.fx + dy * threat.fy >= dist * threat.cone_cos - hull then return false end
		else
			return false
		end
	end

	local aoes = ST.aoes
	for i = 1, #aoes do
		local a = aoes[i]
		local acfg = ddb.get_cfg(a.id)
		if cfg.v.dodger.dodge_aoe and acfg ~= nil and acfg.en then
			local r = (a.r or 300) + hull + 50
			local dx = px - a.x
			local dy = py - a.y
			if (dx * dx + dy * dy) <= (r * r) then return false end
		end
	end
	return true
end

function F.get_forward_xy(me)
	local rot = Entity.GetRotation(me)
	local fwd = rot:GetForward()
	local fx, fy = fwd.x, fwd.y
	local l = math.sqrt(fx * fx + fy * fy)
	if l < 0.001 then return 1.0, 0.0 end
	return fx / l, fy / l
end

function F.choose_blink_pos(ctx, tool, threat, available)
	local me = ctx.me
	local fx, fy = F.get_forward_xy(me)
	local dist = math.min(tool.range, 950)
	if dist <= 0 then return nil end
	local hull = NPC.GetPaddedCollisionRadius(me) or 27
	local count = tool.mode == "point" and #K.BLINK_ANGLES or 1
	for i = 1, count do
		local ang = K.BLINK_ANGLES[i]
		local ca, sa = math.cos(ang), math.sin(ang)
		local dx, dy = fx * ca - fy * sa, fx * sa + fy * ca
		local px, py = ctx.me_x + dx * dist, ctx.me_y + dy * dist
		if F.is_point_safe_from_threat(px, py, threat, hull) then
			local pos = Vector(px, py, World.GetGroundZ(px, py) or ctx.me_z)
			local turn = i == 1 and 0 or (NPC.GetTimeToFacePosition(me, pos) or 0)
			local travel = tool.speed and math.min(dist, (available - turn) * tool.speed) or dist
			if turn < available and GridNav.IsTraversable(pos) and (travel == dist or
				F.is_point_safe_from_threat(ctx.me_x + dx * travel, ctx.me_y + dy * travel, threat, hull)) then
				return pos, turn
			end
		end
	end
	return nil
end

function F.find_enemy_in_range(ctx, rng)
	local best = nil
	local best_d = rng * rng
	local mx, my = ctx.me_x, ctx.me_y
	local enemies = ctx.enemies
	for i = 1, #enemies do
		local e = enemies[i]
		local ex, ey = Entity.GetAbsOriginXYZ(e)
		local d2 = (ex - mx) * (ex - mx) + (ey - my) * (ey - my)
		if d2 <= best_d and not NPC.HasState(e, modifier_state.MODIFIER_STATE_INVULNERABLE) and not NPC.HasState(e, modifier_state.MODIFIER_STATE_OUT_OF_GAME) then
			best_d = d2
			best = e
		end
	end
	return best
end

function F.execute_tool(ctx, tool, pos, lock)
	local me, ab, prio = ctx.me, tool.ab, orders.PRIO.DODGE
	if tool.mode == "none" then
		return orders.cast_no_target(me, ab, prio, lock, 0, false, "x6_dodger")
	elseif tool.mode == "self" then
		return orders.cast_target(me, ab, me, prio, lock, 0, false, "x6_dodger")
	elseif tool.mode == "self_pos" then
		pos = Vector(ctx.me_x, ctx.me_y, ctx.me_z)
	end
	return pos ~= nil and orders.cast_position(me, ab, pos, prio, lock, 0, false, "x6_dodger")
end

function F.tool_allowed_by_spell(spec, scfg, threat)
	if threat ~= nil and threat.kind == "delayed" and spec.dispel and scfg.dispel then
		return true
	end
	if threat ~= nil and threat.reflect and spec.reflect and scfg.reflect then
		return true
	end
	local cat = spec.cat
	if cat == "blink" then return scfg.blink == true end
	if cat == "reflect" then return scfg.reflect == true end
	if cat == "invuln" then return scfg.invuln == true end
	if cat == "banish" then return scfg.banish == true end
	if cat == "bkb" then return scfg.bkb == true end
	if cat == "dispel" then return scfg.dispel == true end
	return true
end

function F.get_tool_state(ctx)
	local st = ST.tool_state
	local me = ctx.me
	if st.now == ctx.now and st.unit == me then return st end
	st.now, st.unit = ctx.now, me
	st.mana = NPC.GetMana(me) or 0
	st.stunned = false
	for sid in pairs(K.NO_THINK_STATES) do
		if NPC.HasState(me, sid) then st.stunned = true; break end
	end
	st.silenced = NPC.HasState(me, modifier_state.MODIFIER_STATE_SILENCED)
	st.muted = NPC.HasState(me, modifier_state.MODIFIER_STATE_MUTED)
	st.rooted = NPC.HasState(me, modifier_state.MODIFIER_STATE_ROOTED)
	st.leashed = NPC.HasState(me, modifier_state.MODIFIER_STATE_TETHERED)
	st.broken_blink = NPC.HasModifier(me, "modifier_blink_break_custom")
	st.channel = NPC.IsChannellingAbility(me) and not NPC.HasState(me, modifier_state.MODIFIER_STATE_CASTS_IGNORE_CHANNELING)
	st.disarmed = NPC.HasState(me, modifier_state.MODIFIER_STATE_DISARMED)
	return st
end

function F.cast_mode(s, beh)
	local cast = s.cast
	if (beh & behavior.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING) ~= 0 then return nil end
	if (cast == "self_target" or cast == "self_or_no") and (beh & behavior.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0 then return "self" end
	if (cast == "no_target" or cast == "self_or_no" or cast == "auto") and (beh & behavior.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0 then return "none" end
	if (beh & behavior.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0 then
		if cast == "self_or_no" then return "self_pos" end
		if cast == "point" or cast == "auto" or cast == "enemy_aoe" then return "point" end
	end
end

function F.tool_usable(t, dg, st)
	local s, ab, me = t.spec, t.ab, st.unit
	if (ST.local_cd[t.ab_idx] or 0) > st.now or (s.bkb and not dg.use_bkb) or ((s.blink or s.dash) and not dg.use_blink) then return false end
	if t.is_item then
		if not dg.items or st.stunned or NPC.GetItemByIndex(me, t.slot_index) ~= ab or not Item.IsItemEnabled(ab) then return false end
	else
		if not dg.spells or NPC.GetAbilityByIndex(me, t.slot_index) ~= ab or Ability.IsHidden(ab) or Ability.IsPassive(ab) then return false end
	end
	local beh = Ability.GetBehavior(ab, false) or 0
	if st.channel and (beh & channel_safe) == 0 then return false end
	if t.is_item then
		if st.muted and s.mute_dis and (beh & behavior.DOTA_ABILITY_BEHAVIOR_IGNORE_MUTED) == 0 then return false end
	else
		if st.stunned and not s.usable_stunned and (beh & behavior.DOTA_ABILITY_BEHAVIOR_IGNORE_PSEUDO_QUEUE) == 0 then return false end
		if st.silenced and s.sil_dis and (beh & behavior.DOTA_ABILITY_BEHAVIOR_IGNORE_SILENCE) == 0 then return false end
	end
	if (st.rooted or st.leashed) and (s.root_dis or (beh & behavior.DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES) ~= 0) then return false end
	if not Ability.IsReady(ab) or not Ability.IsActivated(ab) or not Ability.IsCastable(ab, st.mana) or Ability.IsInAbilityPhase(ab) then return false end
	t.mode = F.cast_mode(s, beh)
	if not t.mode then return false end
	if t.name == "witch_doctor_voodoo_switcheroo" and Ability.GetName(ab) == "witch_doctor_voodoo_switcheroo_custom" then
		local ward = NPC.GetAbility(me, "witch_doctor_death_ward_custom")
		if not ward or Ability.GetLevel(ward) <= 0 then return false end
	end
	if t.name == "templar_assassin_meld" and (beh & behavior.DOTA_ABILITY_BEHAVIOR_AUTOCAST) == 0 then return false end
	if t.name == "monkey_king_innate" and NPC.HasModifier(me, "modifier_monkey_king_innate_custom") then return false end
	t.cast_point = math.max(0, Ability.GetCastPoint(ab, true) or 0)
	t.disjoint = s.disjoint and not (s.dagger and st.broken_blink)
	t.invul = s.invul
	t.speed = nil
	if t.name == "razor_unstable_current" then
		if combat.has_talent(me, "modifier_razor_current_7") then
			t.range = 1400
			t.speed = 3500
		else
			t.range = combat.special(ab, "dash_range", 350) + (combat.has_talent(me, "modifier_razor_hero_4") and 100 or 0)
			t.speed = combat.special(ab, "dash_speed", 2000)
		end
	elseif s.dagger then
		t.range = combat.special(ab, st.broken_blink and "break_range" or "blink_range", combat.cast_range(ab, 0))
	elseif s.push then
		t.range = combat.special(ab, "push_length", 600)
		t.speed = t.range / combat.special(ab, "push_time", 0.5)
	elseif t.name == "slark_pounce" then
		t.range = combat.special(ab, "pounce_distance", 700)
		t.speed = combat.special(ab, "pounce_speed", 933.33)
	elseif t.name == "zuus_heavenly_jump" then
		t.range = combat.special(ab, "hop_distance", 375)
		if t.mode == "point" then
			t.range = math.max(t.range, combat.cast_range(ab, 0))
			t.disjoint, t.invul = true, true
		else
			t.speed = t.range / combat.special(ab, "hop_duration", 0.5)
		end
	else
		t.range = combat.cast_range(ab, 0)
	end
	return true
end

function F.cast_response(ctx, tool, threat, blink_pos)
	local ab = tool.ab
	local charges = Ability.GetCurrentCharges(ab) or 0
	local turn = blink_pos ~= nil and (NPC.GetTimeToFacePosition(ctx.me, blink_pos) or 0) or 0
	local lock = math.max(0.18, tool.cast_point + turn + (ctx.ping or 0) + 0.06)
	if not F.execute_tool(ctx, tool, blink_pos, lock) then return false end
	local now = ctx.now
	local ping = ctx.ping or 0
	local pending = ST.pending_cast
	pending.ab = ab
	pending.slot_index = tool.slot_index
	pending.is_item = tool.is_item
	pending.charges = charges
	pending.strong = tool.spec.strong_dispel
	pending.threat_key = threat.key
	pending.spell_key = threat.spell_key
	pending.check_at = now + ping + math.max(0.10, tool.cast_point + turn + 0.06)
	ST.post_cast_until = now + ping + 0.09
	ST.local_cd[tool.ab_idx] = now + math.max(0.25, ping + 0.18)
	ST.next_tools_scan = 0
	return true
end

function F.check_pending_cast(ctx)
	local pending = ST.pending_cast
	local ab = pending.ab
	if ab == nil then return true end
	if ctx.now < pending.check_at then return false end
	pending.ab = nil
	local live_ab
	if pending.is_item then live_ab = NPC.GetItemByIndex(ctx.me, pending.slot_index)
	else live_ab = NPC.GetAbilityByIndex(ctx.me, pending.slot_index) end
	if live_ab == ab and (not Ability.IsReady(ab) or Ability.IsInAbilityPhase(ab)
		or (Ability.GetCurrentCharges(ab) or 0) < pending.charges) then return true end
	if pending.threat_key then
		ST.handled[pending.threat_key] = nil
	else
		for i = 1, ST.dispel_basic_n do ST.dispel_tried[ST.dispel_basic_keys[i]] = nil end
		if pending.strong then
			for i = 1, ST.dispel_strong_n do ST.dispel_tried[ST.dispel_strong_keys[i]] = nil end
		end
		ST.dispel_dirty = true
		ST.last_dispel_t = ctx.now - 0.25
	end
	if pending.spell_key then ST.handled_spell[pending.spell_key] = nil end
	log.info("dodger cast unconfirmed", { threat = pending.threat_key or "dispel" })
	return true
end

function F.counters(t, threat, is_zone, me)
	local s = t.spec
	if t.invul or (s.bkb and threat.bkb and not threat.pierces) then return true end
	if threat.kind == "delayed" then
		return s.auto_dispel and threat.can_dispel and threat.scfg.dispel and cfg.v.dodger.auto_dispel
	end
	if s.reflect and threat.reflect then
		if t.is_item and me ~= nil and NPC.HasAnyModifier(me, K.ITEM_REFLECT_MODS) then
			return false
		end
		return true
	end
	if s.dmg and not threat.cc then return not t.is_item or threat.phys end
	if s.phys and threat.phys and not threat.cc then return true end
	if threat.kind == "proj" then return t.disjoint and threat.dodgeable end
	if not (s.blink or s.dash) then return false end
	return is_zone or (threat.kind == "phase" and not threat.reflect and (threat.cone_cos or (threat.sp_r and threat.sp_r < 5000)))
end

function F.response_position(ctx, t, threat, available)
	if t.spec.cast == "enemy_aoe" then
		local target = F.find_enemy_in_range(ctx, t.range + (NPC.GetCastRangeBonus(ctx.me) or 0))
		if target == nil then return nil end
		local pos = Entity.GetAbsOrigin(target)
		return pos, NPC.GetTimeToFacePosition(ctx.me, pos) or 0
	end
	if t.mode == "point" or t.spec.fwd_dash then
		return F.choose_blink_pos(ctx, t, threat, available)
	end
	return nil, 0
end

function F.pick_best_tool(ctx, dg, threat, lead)
	local st = F.get_tool_state(ctx)
	local best, best_pos, best_cost = nil, nil, math.huge
	local is_zone = threat.kind == "aoe" or threat.kind == "linear" or threat.kind == "windup"
	local ping = ctx.ping or 0
	for i = 1, #ST.my_tools do
		local t = ST.my_tools[i]
		local s = t.spec
		if s.cost < best_cost and F.tool_allowed_by_spell(s, threat.scfg, threat) and F.tool_usable(t, dg, st) and F.counters(t, threat, is_zone, ctx.me) then
			local remaining = threat.tti - t.cast_point - ping
			local disjoint = threat.kind == "proj" and threat.dodgeable and t.disjoint
			local win = (disjoint and s.disjoint_win) or (is_zone and s.aoe_win) or s.win
			local max_time = win + lead - ping
			if s.iframe_dur and not disjoint then
				max_time = threat.phase_no_iframe and 0 or (0.033 + s.iframe_dur * 0.55)
			end
			if remaining > 0.005 and max_time > 0 and (remaining <= max_time or t.mode == "point") then
				local pos, turn = F.response_position(ctx, t, threat, remaining - 0.005)
				if turn and remaining > turn + 0.005 and remaining <= max_time + turn then
					best_cost, best, best_pos = s.cost, t, pos
				end
			end
		end
	end
	return best, best_pos
end

function F.try_sidestep(ctx, dg, threat, lead)
	if not dg.use_sidestep or not threat.scfg.sidestep then return false end
	if (ctx.now - ST.last_step_t) < 0.10 and ST.step_key ~= threat.key then return false end
	if threat.esc_x == nil or threat.esc_y == nil then return false end
	local me = ctx.me
	if NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED) or NPC.IsChannellingAbility(me) then return false end
	for sid in pairs(K.NO_THINK_STATES) do
		if NPC.HasState(me, sid) then return false end
	end
	local ms = NPC.GetMoveSpeed(me) or 0
	if ms < 50 then return false end
	local dx = threat.esc_x - ctx.me_x
	local dy = threat.esc_y - ctx.me_y
	local walk_d = math.sqrt(dx * dx + dy * dy)
	local walk_t = walk_d / ms
	if walk_t + lead <= threat.tti then
		if ST.step_key == threat.key then
			if ctx.now - ST.last_step_t < 0.10 then return true end
			if (ST.step_x - threat.esc_x)^2 + (ST.step_y - threat.esc_y)^2 < 32^2
				and NPC.IsRunning(me) and F.unit_facing_dot(me, threat.esc_x, threat.esc_y) > 0.94 then
				if ST.step_distance - walk_d > 5 then
					ST.step_distance, ST.step_progress = walk_d, ctx.now
				end
				if ctx.now - ST.step_progress < 0.14 then
					orders.lock_soft(me, orders.PRIO.DODGE, ctx.now, 0.08)
					return true
				end
			end
		end
		local pos = Vector(threat.esc_x, threat.esc_y, World.GetGroundZ(threat.esc_x, threat.esc_y) or ctx.me_z)
		local turn = NPC.GetTimeToFacePosition(me, pos) or 0
		if walk_t + lead + turn > threat.tti or not GridNav.IsTraversable(pos)
			or not GridNav.IsTraversableFromTo(Vector(ctx.me_x, ctx.me_y, ctx.me_z), pos) then return false end
		for i = 1, #ST.aoes do
			local a = ST.aoes[i]
			local acfg = ddb.get_cfg(a.id)
			if dg.dodge_aoe and acfg and acfg.en and a.key ~= threat.key and a.hit_t >= ctx.now
				and (pos.x - a.x)^2 + (pos.y - a.y)^2 <= (a.r + 50)^2 then return false end
		end
		if orders.move(me, pos, orders.PRIO.DODGE, 0.12, 0.06, false, "x6_dodger") then
			ST.last_step_t = ctx.now
			ST.step_key = threat.key
			ST.step_x, ST.step_y = threat.esc_x, threat.esc_y
			ST.step_progress, ST.step_distance = ctx.now, walk_d
			log.info("dodge", { kind = threat.kind, spell = threat.id, tool = "sidestep", tti = string.format("%.2f", threat.tti) })
			return true
		end
	end
	return false
end

function F.update_projectiles(ctx)
	local projs = ST.projs
	local now = ctx.now
	local mx, my = ctx.me_x, ctx.me_y
	local i = 1
	while i <= #projs do
		local p = projs[i]
		if now > p.expire_t then
			projs[i] = projs[#projs]
			projs[#projs] = nil
		else
			local dx = mx - p.x
			local dy = my - p.y
			local d = math.sqrt(dx * dx + dy * dy)
			local step = p.speed * math.max(0, now - p.last_t)
			p.last_t = now
			if d <= step + 28 then
				projs[i] = projs[#projs]
				projs[#projs] = nil
			else
				p.x = p.x + (dx / d) * step
				p.y = p.y + (dy / d) * step
				local h_until = ST.handled[p.key]
				if h_until == nil or now >= h_until then
					local scfg = ddb.get_cfg(p.id)
					if scfg ~= nil and scfg.en then
						local tti = (d - step) / p.speed
						local candidate = F.add_threat(tti)
						candidate.kind = "proj"
						candidate.key = p.key
						candidate.id = p.id
						candidate.spell_key = nil
						candidate.scfg = scfg
						candidate.bkb = p.bkb
						candidate.pierces = p.pierces
						candidate.reflect = p.reflect
						candidate.phase_no_iframe = false
						candidate.dodgeable = p.dodgeable
						candidate.phys = p.phys
						candidate.cc = p.cc
						candidate.src_x = p.x
						candidate.src_y = p.y
						candidate.sp_r = nil
						candidate.r = nil
						candidate.hx = nil
						candidate.hy = nil
						candidate.dx = nil
						candidate.dy = nil
						candidate.max_dist = nil
						candidate.esc_x = nil
						candidate.esc_y = nil
					end
				end
				i = i + 1
			end
		end
	end
end

function F.update_linear(ctx, dg)
	local lins = ST.lins
	local now = ctx.now
	local mx, my = ctx.me_x, ctx.me_y
	local hull = NPC.GetPaddedCollisionRadius(ctx.me) or 27
	local i = 1
	while i <= #lins do
		local lp = lins[i]
		if now > lp.expire_t then
			lins[i] = lins[#lins]
			lins[#lins] = nil
		else
			local elapsed = now - lp.start_t
			local hx = lp.ox + lp.vx * elapsed
			local hy = lp.oy + lp.vy * elapsed
			lp.hx = hx
			lp.hy = hy
			local rx = mx - hx
			local ry = my - hy
			local proj = rx * lp.dx + ry * lp.dy
			local rem_dist = lp.max_dist - lp.speed * elapsed
			if dg.dodge_linear and proj >= -lp.r and proj <= rem_dist + lp.r then
				local cx = hx + lp.dx * proj
				local cy = hy + lp.dy * proj
				local px = mx - cx
				local py = my - cy
				local perp_d = math.sqrt(px * px + py * py)
				local hit_r = lp.r + hull
				lp.threat = perp_d <= hit_r and proj > 0 and rem_dist >= 0 and (proj <= rem_dist or (proj - rem_dist)^2 + perp_d^2 <= hit_r^2)
				if lp.threat then
					local h_until = ST.handled[lp.key]
					if h_until == nil or now >= h_until then
						local scfg = ddb.get_cfg(lp.id)
						if scfg ~= nil and scfg.en then
							local contact = math.sqrt(math.max(0, hit_r * hit_r - perp_d * perp_d))
							local tti = (proj - contact) / lp.speed
							local candidate = F.add_threat(tti)
							local nx, ny
							if perp_d > 1 then
								nx = px / perp_d
								ny = py / perp_d
							else
								nx = -lp.dy
								ny = lp.dx
							end
							local need = (hit_r - perp_d) + 85
							candidate.kind = "linear"
							candidate.key = lp.key
							candidate.id = lp.id
							candidate.spell_key = nil
							candidate.scfg = scfg
							candidate.bkb = lp.bkb
							candidate.pierces = lp.pierces
							candidate.reflect = false
							candidate.dodgeable = false
							candidate.phys = lp.phys
							candidate.cc = lp.cc
							candidate.src_x = hx
							candidate.src_y = hy
							candidate.sp_r = nil
							candidate.r = lp.r
							candidate.hx = hx
							candidate.hy = hy
							candidate.dx = lp.dx
							candidate.dy = lp.dy
							candidate.max_dist = rem_dist
							candidate.esc_x = mx + nx * need
							candidate.esc_y = my + ny * need
						end
					end
				end
			else
				lp.threat = false
			end
			i = i + 1
		end
	end
end

function F.update_aoes(ctx, dg)
	local aoes = ST.aoes
	local now = ctx.now
	local mx, my = ctx.me_x, ctx.me_y
	local hull = NPC.GetPaddedCollisionRadius(ctx.me) or 27
	local i = 1
	while i <= #aoes do
		local a = aoes[i]
		local alive_ent = (a.ent == nil) or Entity.IsEntity(a.ent)
		if now > a.hit_t + 0.06 or not alive_ent then
			aoes[i] = aoes[#aoes]
			aoes[#aoes] = nil
		else
			if dg.dodge_aoe then
				local h_until = ST.handled[a.key]
				local hs_until = a.spell_key and ST.handled_spell[a.spell_key]
				if (h_until == nil or now >= h_until) and (hs_until == nil or now >= hs_until) then
					local scfg = ddb.get_cfg(a.id)
					if scfg ~= nil and scfg.en then
						local dx = mx - a.x
						local dy = my - a.y
						local d = math.sqrt(dx * dx + dy * dy)
						local hit_r = a.r + hull
						if d <= hit_r then
							local tti = a.hit_t - now
							local candidate = F.add_threat(tti)
							local nx, ny
							if d > 1 then
								nx = dx / d
								ny = dy / d
							else
								nx, ny = 1, 0
							end
							local need = (hit_r - d) + 75
							candidate.kind = "aoe"
							candidate.key = a.key
							candidate.id = a.id
							candidate.spell_key = a.spell_key
							candidate.scfg = scfg
							candidate.bkb = a.bkb
							candidate.pierces = a.pierces
							candidate.reflect = false
							candidate.dodgeable = false
							candidate.phys = false
							candidate.cc = a.cc
							candidate.src_x = a.x
							candidate.src_y = a.y
							candidate.sp_r = nil
							candidate.r = a.r
							candidate.hx = nil
							candidate.hy = nil
							candidate.dx = nil
							candidate.dy = nil
							candidate.max_dist = nil
							candidate.esc_x = mx + nx * need
							candidate.esc_y = my + ny * need
						end
					end
				end
			end
			i = i + 1
		end
	end
end

function F.update_windups(ctx, dg)
	local list = ST.windups
	local now = ctx.now
	local mx, my = ctx.me_x, ctx.me_y
	local hull = NPC.GetPaddedCollisionRadius(ctx.me) or 27
	local i = 1
	while i <= #list do
		local w = list[i]
		if now > w.hit_t + 0.06 or w.ent == nil or not Entity.IsEntity(w.ent) or not Entity.IsAlive(w.ent) or not NPC.HasModifier(w.ent, w.mname) then
			list[i] = list[#list]
			list[#list] = nil
		else
			local h_until = ST.handled[w.key]
			local hs_until = w.spell_key and ST.handled_spell[w.spell_key]
			if dg.dodge_aoe and (h_until == nil or now >= h_until) and (hs_until == nil or now >= hs_until) then
				local scfg = ddb.get_cfg(w.id)
				if scfg ~= nil and scfg.en then
					local wx, wy = Entity.GetAbsOriginXYZ(w.ent)
					local dx = mx - wx
					local dy = my - wy
					local d = math.sqrt(dx * dx + dy * dy)
					local hit_r = w.r + hull
					if d <= hit_r then
						local tti = w.hit_t - now
						local candidate = F.add_threat(tti)
						local nx, ny
						if d > 1 then
							nx = dx / d
							ny = dy / d
						else
							nx, ny = 1, 0
						end
						local need = (hit_r - d) + 75
						candidate.kind = "windup"
						candidate.key = w.key
						candidate.id = w.id
						candidate.spell_key = w.spell_key
						candidate.scfg = scfg
						candidate.bkb = w.bkb
						candidate.pierces = w.pierces
						candidate.reflect = false
						candidate.dodgeable = false
						candidate.phys = false
						candidate.cc = w.cc
						candidate.src_x = wx
						candidate.src_y = wy
						candidate.sp_r = nil
						candidate.r = w.r
						candidate.hx = nil
						candidate.hy = nil
						candidate.dx = nil
						candidate.dy = nil
						candidate.max_dist = nil
						candidate.esc_x = mx + nx * need
						candidate.esc_y = my + ny * need
					end
				end
			end
			i = i + 1
		end
	end
end

F.global_casters = {}
for _, sp in ipairs(ddb.SPELLS) do
	if sp.kind == "phase" and sp.r and sp.r >= 5000 then
		F.global_casters[ddb.HERO_BY_ID[sp.hero].unit] = true
	end
end

function F.scan_cast_phases(ctx, dg)
	ST.tick_id = ST.tick_id + 1
	local tick = ST.tick_id
	local enemies = ctx.enemies
	local now = ctx.now
	local mx, my = ctx.me_x, ctx.me_y

	for i = 1, #enemies do
		local e = enemies[i]
		if ddb.ALLOWED_UNITS[NPC.GetUnitName(e)] then
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			local d2 = (ex - mx) * (ex - mx) + (ey - my) * (ey - my)
			if d2 <= 3240000 or F.global_casters[NPC.GetUnitName(e)] then
				local ent_idx = Entity.GetIndex(e)
				local ce = ST.enemy_phase_cache[ent_idx]
				if ce == nil then
					ce = { next_t = 0, list = {}, count = 0 }
					ST.enemy_phase_cache[ent_idx] = ce
				end
				if now >= ce.next_t then
					ce.next_t = now + 1.5
					local ln = 0
					local list = ce.list
					for idx = 0, 23 do
						local ab = NPC.GetAbilityByIndex(e, idx)
						if ab ~= nil then
							local raw = Ability.GetName(ab)
							local sp = ddb.BY_PHASE[raw] or ddb.BY_PHASE[ddb.normalize_name(raw)]
							if sp ~= nil then
								ln = ln + 1
								local rec_c = list[ln]
								if rec_c == nil then
									list[ln] = { ab = ab, sp = sp }
								else
									rec_c.ab = ab
									rec_c.sp = sp
								end
							end
						end
					end
					for j = ln + 1, #list do list[j] = nil end
					ce.count = ln
				end
				for ci = 1, ce.count do
					local entry_c = ce.list[ci]
					local ab = entry_c.ab
					if ab ~= nil and Entity.IsEntity(ab) and Entity.IsAbility(ab) and Ability.IsInAbilityPhase(ab) then
						local sp = entry_c.sp
						if sp ~= nil and (dg.dodge_aoe or sp.reflect or (sp.kind ~= "aoe" and sp.r == nil)) then
							local ab_idx = Entity.GetIndex(ab)
							local rec = ST.phase_map[ab_idx]
							if rec == nil then
								ST.cast_seq = ST.cast_seq + 1
								rec = { key = "c:" .. tostring(ST.cast_seq), spell_key = F.spell_key(e, sp.id), start_t = now, seen_tick = tick }
								ST.phase_map[ab_idx] = rec
							else
								rec.seen_tick = tick
							end

							local tkey = rec.key
							local h_until = ST.handled[tkey]
							local hs_until = rec.spell_key and ST.handled_spell[rec.spell_key]
							if (h_until == nil or now >= h_until) and (hs_until == nil or now >= hs_until) then
								local scfg = ddb.get_cfg(sp.id)
								if scfg ~= nil and scfg.en then
									local in_danger = false
									if sp.r ~= nil and (sp.kind == "phase" or not sp.rng) then
										in_danger = d2 <= (sp.r * sp.r)
									elseif sp.rng ~= nil then
										local dot, dist = F.unit_facing_dot(e, mx, my)
										if dist <= sp.rng and dot >= math.cos(sp.cone or 0.5) then
											in_danger = true
										end
									end
									if in_danger then
										local cst = Ability.GetCastStartTime(ab)
										local tti
										if cst ~= nil and cst > now and cst <= (now + 3.0) then
											tti = cst - now
										else
											local cp = Ability.GetCastPoint(ab, true) or 0.30
											if F.source_fast_cast(e, sp.id) then
												cp = math.min(cp, 0.15)
											end
											local start_t = (cst ~= nil and cst > 0 and cst <= now and cst >= rec.start_t - cp) and cst or rec.start_t
											tti = (start_t + cp) - now
										end
										tti = tti + (sp.extra_delay or 0)
										local candidate = F.add_threat(tti)
										local cc = sp.cc or F.source_adds_cc(e, sp.id)
										candidate.kind = "phase"
										candidate.key = tkey
										candidate.id = sp.id
										candidate.spell_key = rec.spell_key
										candidate.scfg = scfg
										candidate.bkb = sp.bkb
										candidate.pierces = F.source_pierces_bkb(e, sp.id, sp.bkb)
										candidate.reflect = sp.reflect
										candidate.phase_no_iframe = sp.phase_no_iframe == true
										candidate.dodgeable = false
										candidate.phys = sp.phys
										candidate.cc = cc
										candidate.src_x = ex
										candidate.src_y = ey
										candidate.sp_r = (sp.kind == "phase" or not sp.rng) and sp.r or nil
										candidate.cone_cos = nil
										if sp.rng and not sp.reflect and not candidate.sp_r then
											candidate.fx, candidate.fy = F.get_forward_xy(e)
											candidate.cone_cos = math.cos(sp.cone or 0.5)
											candidate.cone_range = sp.rng
										end
										candidate.r = nil
										candidate.hx = nil
										candidate.hy = nil
										candidate.dx = nil
										candidate.dy = nil
										candidate.max_dist = nil
										candidate.esc_x = nil
										candidate.esc_y = nil
									end
								end
							end
						end
					end
				end
			end
		end
	end

	for k, rec in pairs(ST.phase_map) do
		if rec.seen_tick ~= tick then
			ST.phase_map[k] = nil
		end
	end
end

function F.update_delayed_debuffs(ctx)
	local list = ST.delayed
	local now = ctx.now
	local me = ctx.me
	local i = 1
	while i <= #list do
		local d = list[i]
		local mod = NPC.GetModifier(me, d.mname)
		local expiry = mod and Modifier.GetDieTime(mod)
		if expiry and expiry > 0 then d.die_t = expiry end
		if not mod or now >= d.die_t then
			list[i] = list[#list]
			list[#list] = nil
		else
			local h_until = ST.handled[d.key]
			if h_until == nil or now >= h_until then
				local scfg = ddb.get_cfg(d.id)
				if scfg ~= nil and scfg.en then
					local rem = d.die_t - now
					if rem > 0 and rem <= (d.lead + 0.12) then
						local best = F.add_threat(math.max(0.01, rem))
						best.kind = "delayed"
						best.key = d.key
						best.id = d.id
						best.spell_key = nil
						best.scfg = scfg
						best.bkb = d.bkb
						best.pierces = (d.pierces == true)
						best.can_dispel = (d.can_dispel ~= false)
						best.reflect = false
						best.phase_no_iframe = false
						best.dodgeable = false
						best.phys = false
						best.cc = true
						best.src_x = ctx.me_x
						best.src_y = ctx.me_y
						best.sp_r = nil
						best.r = nil
						best.hx = nil
						best.hy = nil
						best.dx = nil
						best.dy = nil
						best.max_dist = nil
						best.esc_x = nil
						best.esc_y = nil
					end
				end
			end
			i = i + 1
		end
	end
end

local function dispel_source_ok(caster, ab, me, known)
	if caster ~= nil and Entity.IsEntity(caster) then
		if Entity.IsSameTeam(caster, me) then return false end
		if Entity.IsHero(caster) then return true end
		if NPC.IsCreep(caster) or NPC.IsNeutral(caster) then
			return cfg.v.dodger.creep_dispel == true
		end
		return known or cfg.v.dodger.creep_dispel == true
	end
	if ab ~= nil and Entity.IsAbility(ab) then
		local aname = Ability.GetName(ab) or ""
		if aname:sub(1, 8) == "neutral_" or aname:sub(1, 7) == "patrol_" then
			return cfg.v.dodger.creep_dispel == true
		end
	end
	return known
end

function F.dispel_targets(me, now)
	local basic, strong = nil, nil
	local bn, sn = 0, 0
	local bkeys = ST.dispel_basic_keys
	local skeys = ST.dispel_strong_keys
	for name in pairs(ST.dispel_watch) do
		local mod = NPC.GetModifier(me, name)
		if mod == nil or K.UNDISPELLABLE_MODS[name] then
			ST.dispel_watch[name] = nil
		else
			local sp = ddb.BY_DEBUFF[name]
			local scfg = sp and ddb.get_cfg(sp.id)
			if (scfg and scfg.en and scfg.dispel) or (not sp and Modifier.IsDebuff(mod)) then
				local mkey = name .. ":" .. tostring(math.floor((Modifier.GetCreationTime(mod) or 0) * 10))
				if (ST.dispel_tried[mkey] or 0) <= now then
					local caster = Modifier.GetCaster(mod)
					local die = Modifier.GetDieTime(mod) or -1
					local ab = Modifier.GetAbility(mod)
					if dispel_source_ok(caster, ab, me, sp ~= nil or K.FORCE_PURGABLE_MODS[name] == true)
						and (die < 0 or die > now + 0.18) then
						local forced = (K.FORCE_PURGABLE_MODS[name] == true)
						local dispel = K.DISPEL.SPELL_DISPELLABLE_NONE
						if ab ~= nil and Entity.IsAbility(ab) then
							dispel = Ability.GetDispellableType(ab, false) or K.DISPEL.SPELL_DISPELLABLE_NONE
							if dispel == K.DISPEL.SPELL_DISPELLABLE_NONE then
								dispel = Ability.GetDispellableType(ab, true) or K.DISPEL.SPELL_DISPELLABLE_NONE
							end
						end
						local halberd = name == "modifier_item_heavens_halberd_custom_disarm"
						local skypiercer = halberd and ab and Entity.IsAbility(ab) and ddb.normalize_name(Ability.GetName(ab)) == "skypiercer"
						if not skypiercer and (dispel ~= K.DISPEL.SPELL_DISPELLABLE_NO or forced or halberd) then
							local state = Modifier.GetState(mod) or 0
							if sp ~= nil or forced or (state & K.DISPEL_STATES) ~= 0 then
								if not forced and (halberd or dispel == K.DISPEL.SPELL_DISPELLABLE_YES_STRONG or (sp and sp.id == "it_sheepstick")) then
									strong = name
									sn = sn + 1
									skeys[sn] = mkey
								elseif forced or dispel == K.DISPEL.SPELL_DISPELLABLE_YES or (sp and dispel == K.DISPEL.SPELL_DISPELLABLE_NONE) then
									basic = name
									bn = bn + 1
									bkeys[bn] = mkey
								end
							end
						end
					end
				end
			end
		end
	end
	ST.dispel_basic_n = bn
	ST.dispel_strong_n = sn
	return basic, strong
end

function F.try_auto_dispel(ctx, dg)
	local now = ctx.now
	if not dg.auto_dispel or (not ST.dispel_dirty and now < ST.next_dispel_scan) or now - ST.last_dispel_t < 0.25 then return end
	ST.dispel_dirty = false
	if not next(ST.dispel_watch) then
		ST.next_dispel_scan = now + 0.40
		return
	end
	local me = ctx.me
	ST.next_dispel_scan = now + 0.10
	local basic, strong = F.dispel_targets(me, now)
	if basic == nil and strong == nil then
		ST.next_dispel_scan = now + 0.40
		return
	end
	local st = F.get_tool_state(ctx)
	local in_combo = combat.is_combo_active(now)

	local best = nil
	local best_cost = 999999
	local tools = ST.my_tools
	for t_idx = 1, #tools do
		local t = tools[t_idx]
		local s = t.spec
		local reserve_disperser = t.name == "disperser" and in_combo and not (st.silenced or st.rooted or st.disarmed)
		local ok_kind = (basic ~= nil and s.auto_dispel == true) or (strong ~= nil and s.strong_dispel and s.auto_dispel == true)
		if ok_kind and not reserve_disperser and F.tool_usable(t, dg, st) then
			local cost = s.cost - (strong ~= nil and s.strong_dispel and 60 or 0)
			if cost < best_cost then
				best_cost = cost
				best = t
			end
		end
	end

	if best ~= nil and F.cast_response(ctx, best, { src_x = ctx.me_x, src_y = ctx.me_y }, nil) then
		ST.last_dispel_t = now
		for i = 1, ST.dispel_basic_n do
			ST.dispel_tried[ST.dispel_basic_keys[i]] = now + 1.5
		end
		if best.spec.strong_dispel then
			for i = 1, ST.dispel_strong_n do
				ST.dispel_tried[ST.dispel_strong_keys[i]] = now + 1.5
			end
		end
		log.info("dispel", { debuff = (best.spec.strong_dispel and strong) or basic, tool = best.name })
	end
end

function F.match_particle(index, pname, full)
	local name = type(pname) == "string" and pname or ""
	local path = type(full) == "string" and full or ""
	local sp = index[name] or index[path] or index[path:match("([^/\\]+)%.vpcf$")]
	if sp or (name == "" and path == "") then return sp end
	local longest = 0
	for k, v in pairs(index) do
		if #k > longest and (name:find(k, 1, true) or path:find(k, 1, true)) then
			sp, longest = v, #k
		end
	end
	return sp
end

function M.on_projectile(data)
	local dg = cfg.v.dodger
	if not dg.enabled or data == nil or data.target == nil then return end
	local me = Heroes.GetLocal()
	if me == nil or data.target ~= me or data.isAttack then return end
	if data.source ~= nil and (not Entity.IsEntity(data.source) or Entity.IsSameTeam(data.source, me)) then return end

	local sp = nil
	if data.ability ~= nil and Entity.IsAbility(data.ability) then
		local raw = Ability.GetName(data.ability)
		if raw ~= nil and raw ~= "" then
			sp = ddb.BY_PROJ[raw] or ddb.BY_PROJ[ddb.normalize_name(raw)]
		end
	end
	if sp == nil then
		sp = F.match_particle(ddb.BY_PROJ_PARTICLE, data.name, data.fullName)
	end
	if sp == nil then return end
	if not sp.is_item and not F.is_allowed_source(data.source) then return end

	if not data.source then return end
	local sx, sy = Entity.GetAbsOriginXYZ(data.source)

	local now = GameRules.GetGameTime()
	local speed = data.moveSpeed or 0
	if speed <= 0 then speed = data.original_move_speed or 0 end
	if speed <= 0 then return end
	local exp = (data.expireTime and data.expireTime > now) and data.expireTime or (now + 6.0)
	local h = data.handle
	if h == nil or h == 0 then
		ST.proj_seq = ST.proj_seq + 1
		h = "local:" .. tostring(ST.proj_seq)
	end

	if #ST.projs >= K.MAX_PROJS then
		table.remove(ST.projs, 1)
	end
	ST.projs[#ST.projs + 1] = {
		key = "p:" .. tostring(h) .. ":" .. tostring(now),
		id = sp.id,
		x = sx,
		y = sy,
		speed = speed,
		last_t = now,
		dodgeable = data.dodgeable == true and not sp.undodgeable,
		expire_t = exp,
		bkb = sp.bkb,
		pierces = F.source_pierces_bkb(data.source, sp.id, sp.bkb),
		reflect = sp.reflect,
		phys = sp.phys,
		cc = sp.cc or F.source_adds_cc(data.source, sp.id),
	}
end

local function is_own_aoe_pos(px, py, now)
	local casts = ST.my_casts
	for i = #casts, 1, -1 do
		local c = casts[i]
		if now - c.t > 3.0 then
			table.remove(casts, i)
		else
			local dx = px - c.x
			local dy = py - c.y
			if (dx * dx + dy * dy) <= 48400 then
				return true
			end
		end
	end
	return false
end

local function record_own_aoe(px, py, now)
	local casts = ST.my_casts
	if #casts >= 12 then table.remove(casts, 1) end
	casts[#casts + 1] = { x = px, y = py, t = now }
end

local function purge_own_pt_aoe(px, py, id)
	local aoes = ST.aoes
	for i = #aoes, 1, -1 do
		local cur = aoes[i]
		if cur.ent == nil and (id == nil or cur.id == id) then
			local dx = px - cur.x
			local dy = py - cur.y
			if (dx * dx + dy * dy) <= 48400 then
				aoes[i] = aoes[#aoes]
				aoes[#aoes] = nil
			end
		end
	end
end

local function is_tracked_own_aoe_ability(ability)
	local aname = Ability.GetName(ability) or ""
	return aname:find("meteor_hammer", 1, true) ~= nil
		or aname:find("starforge", 1, true) ~= nil
		or aname:find("gold_khanda", 1, true) ~= nil
		or aname:find("chaos_meteor", 1, true) ~= nil
end

function M.on_order(data)
	local dg = cfg.v.dodger
	if not dg.enabled or not dg.dodge_aoe or data == nil or data.ability == nil then return true end
	if data.order ~= Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION or data.position == nil then return true end
	local me = Heroes.GetLocal()
	if me == nil then return true end
	if data.npc ~= nil and data.npc ~= me and not Entity.IsSameTeam(data.npc, me) then return true end
	if is_tracked_own_aoe_ability(data.ability) then
		record_own_aoe(data.position.x, data.position.y, GameRules.GetGameTime())
	end
	return true
end

orders.set_cast_pos_hook(function(unit, ability, pos)
	local dg = cfg.v.dodger
	if not dg.enabled or not dg.dodge_aoe or ability == nil or pos == nil then return end
	if is_tracked_own_aoe_ability(ability) then
		local now = GameRules.GetGameTime()
		record_own_aoe(pos.x, pos.y, now)
		purge_own_pt_aoe(pos.x, pos.y, nil)
	end
end)

function F.track_allies(ctx)
	local tick = math.floor(ctx.now * 10)
	local history = ST.ally_history
	local i = tick % 9 + 1
	local frame = history[i]
	if frame and frame.tick == tick then return end
	if not frame then frame = {}; history[i] = frame end
	frame.tick, frame.time = tick, ctx.now
	frame[1], frame[2] = ctx.me_x, ctx.me_y
	frame.n = 2 + #ctx.allies * 2
	for j = 1, #ctx.allies do
		frame[2*j + 1], frame[2*j + 2] = Entity.GetAbsOriginXYZ(ctx.allies[j])
	end
end

function F.near_ally(pos, now)
	for _, frame in pairs(ST.ally_history) do
		if now - frame.time <= 0.8 then
			for i = 1, frame.n, 2 do
				if (pos.x - frame[i])^2 + (pos.y - frame[i + 1])^2 <= 120^2 then return true end
			end
		end
	end
	return false
end

function M.on_linear_projectile_create(data)
	local dg = cfg.v.dodger
	if not dg.enabled or not dg.dodge_linear or data == nil then return end
	local me = Heroes.GetLocal()
	if me == nil then return end
	if data.source ~= nil and (not Entity.IsEntity(data.source) or Entity.IsSameTeam(data.source, me)) then return end
	if not F.is_allowed_source(data.source) then return end
	if data.origin == nil or data.velocity == nil then return end
	if data.source == nil then
		local now = GameRules.GetGameTime()
		if F.near_ally(data.origin, now) or is_own_aoe_pos(data.origin.x, data.origin.y, now) then return end
	end

	local vx, vy = data.velocity.x, data.velocity.y
	local speed = math.sqrt(vx * vx + vy * vy)
	if speed < 50 then return end

	local sp = F.match_particle(ddb.BY_LINEAR, data.name, data.fullName)
	if sp == nil then return end

	local max_dist = (data.distance and data.distance > 0) and data.distance or 1600
	local now = GameRules.GetGameTime()
	local dur = math.min(6.0, max_dist / speed + 0.15)
	local h = data.handle
	if h == nil or h == 0 then
		ST.proj_seq = ST.proj_seq + 1
		h = "local:" .. tostring(ST.proj_seq)
	end

	if #ST.lins >= K.MAX_LINS then
		table.remove(ST.lins, 1)
	end
	ST.lins[#ST.lins + 1] = {
		handle = h,
		key = "l:" .. tostring(h) .. ":" .. tostring(now),
		id = sp.id,
		ox = data.origin.x,
		oy = data.origin.y,
		hx = data.origin.x,
		hy = data.origin.y,
		vx = vx,
		vy = vy,
		dx = vx / speed,
		dy = vy / speed,
		speed = speed,
		max_dist = max_dist,
		r = sp.r or 140,
		bkb = sp.bkb,
		pierces = F.source_pierces_bkb(data.source, sp.id, sp.bkb),
		phys = sp.phys,
		cc = sp.cc or F.source_adds_cc(data.source, sp.id),
		start_t = now,
		expire_t = now + dur,
		threat = false,
	}
end

function M.on_linear_projectile_destroy(data)
	if data == nil or data.handle == nil then return end
	local lins = ST.lins
	for i = 1, #lins do
		if lins[i].handle == data.handle then
			lins[i] = lins[#lins]
			lins[#lins] = nil
			return
		end
	end
end

function F.resolve_die_t(modifier, now)
	local die_t = Modifier.GetDieTime(modifier)
	if die_t == nil or die_t <= now + 0.03 then
		local ct = Modifier.GetCreationTime(modifier)
		local dur = Modifier.GetDuration(modifier)
		if ct ~= nil and dur ~= nil and ct > 0 and dur > 0.03 and dur <= 8.0 then
			die_t = ct + dur
		end
	end
	return die_t
end

function M.on_modifier_create(entity, modifier)
	local dg = cfg.v.dodger
	if not dg.enabled or entity == nil or modifier == nil then return end
	local me = Heroes.GetLocal()
	if me == nil then return end

	local mname = Modifier.GetName(modifier)
	if mname == nil or mname == "" then return end

	if entity == me then
		if ddb.BY_DEBUFF[mname] ~= nil or Modifier.IsDebuff(modifier) then
			ST.dispel_watch[mname] = true
			ST.dispel_dirty = true
		end
		local caster = Modifier.GetCaster(modifier)
		local sp_del = ddb.BY_DELAYED[mname]
		if sp_del ~= nil then
			if caster ~= nil and Entity.IsEntity(caster) and Entity.IsSameTeam(caster, me) then return end
			if not sp_del.is_item and not F.is_allowed_source(caster) then return end
			local now = GameRules.GetGameTime()
			local die_t = F.resolve_die_t(modifier, now)
			if die_t ~= nil and die_t > now + 0.03 then
				for i = #ST.delayed, 1, -1 do
					if ST.delayed[i].mname == mname then table.remove(ST.delayed, i) end
				end
				ST.delayed[#ST.delayed + 1] = {
					key = "d:" .. mname .. ":" .. tostring(math.floor(die_t * 10)),
					id = sp_del.id,
					mname = mname,
					die_t = die_t,
					bkb = sp_del.bkb,
					pierces = F.source_pierces_bkb(caster, sp_del.id, sp_del.bkb),
					can_dispel = (sp_del.dispel ~= false),
					lead = sp_del.lead or 0.25,
				}
				if cfg.v.core.debug then
					Log.Write(string.format("[X6Dodger] delay_add %s rem=%.3f", sp_del.id, die_t - now))
				end
			end
			return
		end
		return
	end

	if Entity.IsSameTeam(entity, me) then
		if dg.dodge_aoe and not Entity.IsHero(entity) then
			local sp_own = ddb.BY_THINKER[mname]
			if sp_own ~= nil and (sp_own.id == "it_starforge" or sp_own.id == "it_meteor" or sp_own.id == "invoker_meteor") then
				local ax, ay = Entity.GetAbsOriginXYZ(entity)
				local now = GameRules.GetGameTime()
				record_own_aoe(ax, ay, now)
				purge_own_pt_aoe(ax, ay, sp_own.id)
			end
		end
		return
	end

	if mname == "modifier_neutral_cast" and dg.creep_dodge and dg.use_sidestep
		and (NPC.IsNeutral(entity) or NPC.IsCreep(entity)) then
		local ab = Modifier.GetAbility(modifier)
		local die = Modifier.GetDieTime(modifier)
		if ab ~= nil and Entity.IsAbility(ab) and die ~= nil and die > 0 then
			local aname = Ability.GetName(ab)
			local cspec = K.CREEP_AOES[aname]
			if cspec ~= nil then
				local idx = Entity.GetIndex(entity)
				ST.creep_aoes[idx] = {
					source = entity,
					hit = die,
					kind = "creep",
					id = aname,
					key = "creep_" .. tostring(idx) .. "_" .. tostring(math.floor(die * 10)),
					scfg = { sidestep = true },
					radius = combat.special(ab, cspec.key, cspec.def),
				}
			end
		end
		return
	end

	if Entity.IsHero(entity) then
		if not dg.dodge_aoe then return end
		local sp_wu = ddb.BY_WINDUP[mname]
		if sp_wu ~= nil and F.is_allowed_source(entity) then
			local now = GameRules.GetGameTime()
			local die_t = Modifier.GetDieTime(modifier)
			local hit_t = (die_t ~= nil and die_t > now + 0.05 and die_t < now + 3.0) and die_t or (now + (sp_wu.delay or 0.50))
			ST.windup_seq = ST.windup_seq + 1
			if #ST.windups >= K.MAX_WINDUPS then
				table.remove(ST.windups, 1)
			end
			ST.windups[#ST.windups + 1] = {
				key = "w:" .. tostring(ST.windup_seq),
				ent = entity,
				id = sp_wu.id,
				spell_key = F.spell_key(entity, sp_wu.id),
				mname = mname,
				r = sp_wu.r or 350,
				bkb = sp_wu.bkb,
				pierces = F.source_pierces_bkb(entity, sp_wu.id, sp_wu.bkb),
				cc = sp_wu.cc or F.source_adds_cc(entity, sp_wu.id),
				hit_t = hit_t,
			}
		end
		return
	end

	if not dg.dodge_aoe then return end
	local sp = ddb.BY_THINKER[mname]
	if sp == nil then return end
	local caster = Modifier.GetCaster(modifier)
	if caster ~= nil and Entity.IsSameTeam(caster, me) then return end
	if not sp.is_item and not F.is_allowed_source(caster) then return end

	local ax, ay, az = Entity.GetAbsOriginXYZ(entity)
	local now = GameRules.GetGameTime()
	local die_t = F.resolve_die_t(modifier, now)
	local def_delay = sp.delay or 0.45
	local hit_t
	if sp.use_die_t then
		hit_t = (die_t ~= nil and die_t > now + 0.03 and die_t <= now + 8.0) and die_t or (now + def_delay)
	else
		hit_t = now + def_delay
	end
	local ent_idx = Entity.GetIndex(entity)
	local akey = "a:" .. tostring(ent_idx) .. ":" .. mname

	for i = 1, #ST.aoes do
		local cur = ST.aoes[i]
		local dx = cur.x - ax
		local dy = cur.y - ay
		if cur.key == akey or (cur.id == sp.id and (dx * dx + dy * dy) <= 900) then
			cur.ent = entity
			cur.spell_key = F.spell_key(caster, sp.id)
			cur.x = ax
			cur.y = ay
			cur.z = az
			cur.r = sp.r or cur.r
			cur.pierces = F.source_pierces_bkb(caster, sp.id, sp.bkb)
			cur.cc = sp.cc or F.source_adds_cc(caster, sp.id)
			cur.hit_t = hit_t
			return
		end
	end

	if #ST.aoes >= K.MAX_AOES then
		table.remove(ST.aoes, 1)
	end
	ST.aoes[#ST.aoes + 1] = {
		key = akey,
		ent = entity,
		id = sp.id,
		spell_key = F.spell_key(caster, sp.id),
		x = ax,
		y = ay,
		z = az,
		r = sp.r or 300,
		bkb = sp.bkb,
		pierces = F.source_pierces_bkb(caster, sp.id, sp.bkb),
		cc = sp.cc or F.source_adds_cc(caster, sp.id),
		hit_t = hit_t,
	}
	if cfg.v.core.debug then
		Log.Write(string.format("[X6Dodger] aoe_add %s rem=%.3f def=%.2f die=%s", sp.id, hit_t - now, def_delay, tostring(sp.use_die_t)))
	end
end

local PT_CACHE = {}
local PT_CACHE_N = 0

function M.on_particle_create(data)
	local dg = cfg.v.dodger
	if not dg.enabled or not dg.dodge_aoe or data == nil or data.index == nil then return end
	local pname = data.name
	local full = data.fullName
	local key = (type(full) == "string" and full ~= "") and full or pname
	if key == nil then return end
	local kind = PT_CACHE[key]
	if kind == false then return end
	if kind == nil then
		local is_meteor = (pname == "meteor_hammer_spell") or (type(full) == "string" and full:find("meteor_hammer_spell", 1, true) ~= nil)
		local is_starforge = false
		if not is_meteor then
			if pname == "starforge_aoe" or pname == "gold_khanda_aoe" then
				is_starforge = true
			elseif type(full) == "string" then
				is_starforge = (full:find("starforge_aoe", 1, true) ~= nil)
					or (full:find("effect_starforge", 1, true) ~= nil
						and full:find("blast", 1, true) == nil
						and full:find("impact", 1, true) == nil
						and full:find("spell", 1, true) == nil
						and full:find("cast", 1, true) == nil
						and full:find("debuff", 1, true) == nil)
					or (full:find("gold_khanda_aoe", 1, true) ~= nil)
			end
		end
		if PT_CACHE_N > 1024 then
			PT_CACHE = {}
			PT_CACHE_N = 0
		end
		PT_CACHE_N = PT_CACHE_N + 1
		if is_meteor then
			kind = "meteor"
		elseif is_starforge then
			kind = "starforge"
		else
			PT_CACHE[key] = false
			return
		end
		PT_CACHE[key] = kind
	end
	local is_meteor = (kind == "meteor")
	local me = Heroes.GetLocal()
	if me == nil then return end
	if data.entity ~= nil and Entity.IsEntity(data.entity) and Entity.IsSameTeam(data.entity, me) then return end
	if data.entityForModifiers ~= nil and Entity.IsEntity(data.entityForModifiers) and Entity.IsSameTeam(data.entityForModifiers, me) then return end

	if ST.watch_particles[data.index] == nil then
		ST.watch_count = ST.watch_count + 1
	end
	if is_meteor then
		ST.watch_particles[data.index] = {
			mode = "meteor",
			id = "it_meteor",
			start_t = GameRules.GetGameTime(),
			delay = 0.50,
			r = 400,
			ent = data.entity,
		}
	else
		ST.watch_particles[data.index] = {
			mode = "aoe_cp",
			id = "it_starforge",
			start_t = GameRules.GetGameTime(),
			delay = 1.40,
			r = 400,
			has_pos = false,
			x = 0,
			y = 0,
			z = 0,
			ent = data.entity,
		}
	end
	M.watching_particles = true
end

function M.on_particle_update(data)
	if ST.watch_count == 0 or data == nil then return end
	local rec = ST.watch_particles[data.index]
	if rec == nil then return end
	local cp = data.controlPoint
	local pos = data.position
	if pos == nil then return end

	if rec.mode == "aoe_cp" then
		if cp == 0 then
			if rec.aoe_ref == nil and is_own_aoe_pos(pos.x, pos.y, rec.start_t) then
				ST.watch_particles[data.index] = nil
				ST.watch_count = math.max(0, ST.watch_count - 1)
				M.watching_particles = ST.watch_count > 0
				return
			end
			rec.x = pos.x
			rec.y = pos.y
			rec.z = pos.z
			rec.has_pos = true
			if rec.aoe_ref ~= nil then
				rec.aoe_ref.x = pos.x
				rec.aoe_ref.y = pos.y
				rec.aoe_ref.z = pos.z
			end
		elseif cp == 1 and pos.x > 50 and pos.x <= 1500 then
			rec.r = pos.x
			if rec.aoe_ref ~= nil then
				rec.aoe_ref.r = pos.x
			end
		elseif cp == 2 and pos.x > 0.15 and pos.x <= 5.0 then
			rec.delay = math.max(0.05, pos.x - 0.1)
			if rec.aoe_ref ~= nil then
				rec.aoe_ref.hit_t = rec.start_t + rec.delay
			end
		end

		if rec.has_pos and rec.aoe_ref == nil then
			local hit_t = rec.start_t + rec.delay
			for i = 1, #ST.aoes do
				local cur = ST.aoes[i]
				local dx = cur.x - rec.x
				local dy = cur.y - rec.y
				if cur.id == rec.id and (dx * dx + dy * dy) <= 900 then
					cur.r = rec.r
					cur.hit_t = hit_t
					rec.aoe_ref = cur
					return
				end
			end
			if #ST.aoes >= K.MAX_AOES then
				table.remove(ST.aoes, 1)
			end
			local entry = {
				key = "pt:" .. tostring(data.index),
				ent = nil,
				id = rec.id,
				x = rec.x,
				y = rec.y,
				z = rec.z,
				r = rec.r,
				bkb = true,
				pierces = false,
				cc = true,
				hit_t = hit_t,
			}
			ST.aoes[#ST.aoes + 1] = entry
			rec.aoe_ref = entry
			if cfg.v.core.debug then
				Log.Write(string.format("[X6Dodger] starforge_pt_add rem=%.3f r=%.0f", rec.delay, rec.r))
			end
		end
		return
	end

	if cp == 2 and pos.x > 0.05 and pos.x <= 3.0 then
		rec.delay = pos.x
		if rec.aoe_ref ~= nil then
			rec.aoe_ref.hit_t = rec.start_t + rec.delay
		end
	elseif cp == 1 then
		if rec.aoe_ref == nil and is_own_aoe_pos(pos.x, pos.y, rec.start_t) then
			ST.watch_particles[data.index] = nil
			ST.watch_count = math.max(0, ST.watch_count - 1)
			M.watching_particles = ST.watch_count > 0
			return
		end
		local hit_t = rec.start_t + rec.delay
		if rec.aoe_ref ~= nil then
			rec.aoe_ref.x = pos.x
			rec.aoe_ref.y = pos.y
			rec.aoe_ref.z = pos.z
			rec.aoe_ref.hit_t = hit_t
		else
			if #ST.aoes >= K.MAX_AOES then
				table.remove(ST.aoes, 1)
			end
			local entry = {
				key = "pt:" .. tostring(data.index),
				ent = nil,
				id = rec.id,
				x = pos.x,
				y = pos.y,
				z = pos.z,
				r = rec.r,
				bkb = true,
				pierces = false,
				cc = true,
				hit_t = hit_t,
			}
			ST.aoes[#ST.aoes + 1] = entry
			rec.aoe_ref = entry
			if cfg.v.core.debug then
				Log.Write(string.format("[X6Dodger] meteor_add rem=%.3f r=%.0f", rec.delay, rec.r))
			end
		end
	end
end

local function threat_order(a, b)
	if a.tti ~= b.tti then return a.tti < b.tti end
	if a.cc ~= b.cc then return a.cc == true end
	return a.key < b.key
end

local function step_creep_aoes(ctx, dg)
	if not dg.creep_dodge or not dg.use_sidestep then
		if next(ST.creep_aoes) ~= nil then ST.creep_aoes = {} end
		return false
	end
	local now = ctx.now
	local hull = NPC.GetHullRadius(ctx.me) or 0
	local best = nil
	for idx, s in pairs(ST.creep_aoes) do
		local src = s.source
		if now >= s.hit or src == nil or not Entity.IsEntity(src)
			or not Entity.IsAlive(src) or Entity.IsDormant(src)
			or not NPC.HasModifier(src, "modifier_neutral_cast") then
			ST.creep_aoes[idx] = nil
		else
			local sx, sy = Entity.GetAbsOriginXYZ(src)
			local dx, dy = ctx.me_x - sx, ctx.me_y - sy
			local d = math.sqrt(dx * dx + dy * dy)
			local r = s.radius + hull
			if d > 1 and d <= r and not F.is_me_already_safe(ctx.me, s) then
				s.sx, s.sy, s.d, s.r, s.dx, s.dy = sx, sy, d, r, dx, dy
				if best == nil or s.hit < best.hit then
					best = s
				end
			end
		end
	end
	if best == nil then return false end
	best.esc_x = best.sx + best.dx * (best.r + 25) / best.d
	best.esc_y = best.sy + best.dy * (best.r + 25) / best.d
	best.tti = best.hit - now
	return F.try_sidestep(ctx, dg, best, (ctx.ping or 0) + 0.07)
end

function F.enemy_has_init_threat(e)
	local emana = NPC.GetMana(e) or 0
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(e, i)
		if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsPassive(ab, false)
			and Ability.GetLevel(ab) > 0 and Ability.IsReady(ab) and Ability.IsCastable(ab, emana) then
			return true
		end
	end
	for i = 1, #K.ITEM_SLOTS do
		local it = NPC.GetItemByIndex(e, K.ITEM_SLOTS[i])
		if it ~= nil and Ability.IsReady(it) then
			local key = ddb.normalize_name(Ability.GetName(it))
			if ddb.INIT_THREAT_ITEMS[key] then
				return true
			end
		end
	end
	return false
end

function F.enemy_recently_blinked(e)
	for i = 1, #K.ITEM_SLOTS do
		local it = NPC.GetItemByIndex(e, K.ITEM_SLOTS[i])
		if it ~= nil then
			local key = ddb.normalize_name(Ability.GetName(it))
			if ddb.BLINK_ITEMS[key] then
				local el = Ability.SecondsSinceLastUse(it)
				if el ~= nil and el >= 0 and el <= 0.45 then
					return true
				end
			end
		end
	end
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(e, i)
		if ab ~= nil and Ability.GetLevel(ab) > 0 then
			local key = ddb.normalize_name(Ability.GetName(ab))
			if ddb.BLINK_SPELLS[key] then
				local el = Ability.SecondsSinceLastUse(ab)
				if el ~= nil and el >= 0 and el <= 0.45 then
					return true
				end
			end
		end
	end
	return false
end

function F.try_anti_init(ctx, dg, can_fire)
	if not dg.anti_init then return false end
	local now = ctx.now
	local enemies = ctx.enemies
	local mx, my = ctx.me_x, ctx.me_y
	local range_limit = dg.anti_init_range or 650
	local epos_map = ST.enemy_pos
	local trigger_e = nil
	local trigger_idx = -1
	local trigger_d = 99999

	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not NPC.IsIllusion(e) then
			local idx = Entity.GetIndex(e)
			local ex, ey = Entity.GetAbsOriginXYZ(e)
			local dx = ex - mx
			local dy = ey - my
			local cur_d = math.sqrt(dx * dx + dy * dy)
			local prev = epos_map[idx]
			local jump_d = 0
			local dt = 99
			local prev_dist = 0
			if prev ~= nil then
				local jx = ex - prev.x
				local jy = ey - prev.y
				jump_d = math.sqrt(jx * jx + jy * jy)
				dt = now - prev.t
				prev_dist = prev.dist
				prev.x = ex
				prev.y = ey
				prev.t = now
				prev.dist = cur_d
			else
				epos_map[idx] = { x = ex, y = ey, t = now, dist = cur_d }
			end

			if can_fire and trigger_e == nil and cur_d <= range_limit and now >= (ST.anti_init_cd[idx] or 0) then
				local jumped_in = prev ~= nil and dt <= 0.18 and jump_d >= 280 and prev_dist > 320
				local blinked_fow = (prev == nil or dt > 0.35) and F.enemy_recently_blinked(e)
				if (jumped_in or blinked_fow) and not combat.is_disabled(e)
					and not NPC.HasState(e, modifier_state.MODIFIER_STATE_INVULNERABLE)
					and not NPC.HasState(e, modifier_state.MODIFIER_STATE_OUT_OF_GAME)
					and not NPC.HasState(e, modifier_state.MODIFIER_STATE_UNTARGETABLE)
					and not NPC.HasState(e, modifier_state.MODIFIER_STATE_UNTARGETABLE_ENEMY)
					and (F.enemy_has_init_threat(e) or cur_d <= 550) then
					trigger_e = e
					trigger_idx = idx
					trigger_d = cur_d
				end
			end
		end
	end

	if trigger_e == nil then return false end

	local me = ctx.me
	local st = F.get_tool_state(ctx)
	if st.stunned or st.channel or NPC.HasState(me, modifier_state.MODIFIER_STATE_INVISIBLE) then
		return false
	end
	if st.silenced and st.muted then return false end

	local bkb_on = combat.is_bkb(trigger_e)
	local linken_ready, block_rem, has_reflect = combat.spell_defense(trigger_e, now)
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local me_hull = NPC.GetHullRadius(me) or 24
	local en_hull = NPC.GetHullRadius(trigger_e) or 24
	local best_ab, best_spec, best_name, best_prio = nil, nil, nil, -1

	if dg.items and not st.muted then
		for i = 1, #K.ITEM_SLOTS do
			local it = NPC.GetItemByIndex(me, K.ITEM_SLOTS[i])
			if it ~= nil and Item.IsItemEnabled(it) and Ability.IsReady(it) and Ability.IsActivated(it)
				and Ability.IsCastable(it, st.mana) and not Ability.IsInAbilityPhase(it) then
				local key = ddb.normalize_name(Ability.GetName(it))
				local spec = ddb.ANTI_INIT_ITEMS[key]
				if spec ~= nil and spec.prio > best_prio and combat.is_item_enabled(key)
					and (not bkb_on or spec.pierces_bkb)
					and not (spec.cast == "target" and (has_reflect or (spec.linken and (linken_ready or block_rem > 0)))) then
					local eff_r = combat.cast_range(it, 600) + bonus + me_hull + en_hull
					if trigger_d <= eff_r then
						best_ab, best_spec, best_name, best_prio = it, spec, key, spec.prio
					end
				end
			end
		end
	end

	if dg.spells and not st.silenced then
		local hkey = ctx.me_name ~= nil and ctx.me_name:sub(15) or nil
		local hcfg = (hkey and cfg.v.heroes[hkey]) or cfg.v.heroes.universal
		for i = 0, 15 do
			local ab = NPC.GetAbilityByIndex(me, i)
			if ab ~= nil and not Ability.IsHidden(ab) and not Ability.IsPassive(ab, false)
				and Ability.GetLevel(ab) > 0 and Ability.IsReady(ab) and Ability.IsActivated(ab)
				and Ability.IsCastable(ab, st.mana) and not Ability.IsInAbilityPhase(ab) then
				local raw = Ability.GetName(ab)
				local key = ddb.normalize_name(raw)
				local spec = ddb.ANTI_INIT_SPELLS[key]
				if spec ~= nil and spec.prio > best_prio and (hcfg == nil or combat.is_ability_enabled(hcfg, raw))
					and (not bkb_on or spec.pierces_bkb)
					and not (spec.cast == "target" and (has_reflect or (spec.linken and (linken_ready or block_rem > 0)))) then
					local eff_r
					if spec.cast == "no_target" or spec.cast == "self_pos" then
						eff_r = (spec.radius or 350) + en_hull - 15
					else
						eff_r = combat.cast_range(ab, 600) + bonus + me_hull + en_hull
					end
					if trigger_d <= eff_r then
						best_ab, best_spec, best_name, best_prio = ab, spec, key, spec.prio
					end
				end
			end
		end
	end

	if best_ab == nil then return false end

	local ok
	if best_spec.cast == "target" then
		ok = orders.cast_target(me, best_ab, trigger_e, orders.PRIO.DODGE, 0.14, 0, false, "x6_anti_init")
	elseif best_spec.cast == "self_pos" then
		ok = orders.cast_position(me, best_ab, Vector(ctx.me_x, ctx.me_y, ctx.me_z), orders.PRIO.DODGE, 0.14, 0, false, "x6_anti_init")
	else
		ok = orders.cast_no_target(me, best_ab, orders.PRIO.DODGE, 0.14, 0, false, "x6_anti_init")
	end
	if ok then
		ST.anti_init_cd[trigger_idx] = now + 2.5
		ST.post_cast_until = now + (ctx.ping or 0) + 0.08
		log.info("anti_init", { enemy = NPC.GetUnitName(trigger_e), tool = best_name })
		return true
	end
	return false
end

function M.on_update(ctx)
	local dg = cfg.v.dodger
	if not dg.enabled or not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		if ST.hero or M.watching_particles or #ST.projs > 0 or #ST.lins > 0 or #ST.aoes > 0
			or #ST.windups > 0 or #ST.delayed > 0 or next(ST.dispel_watch) then M.on_game_end() end
		return
	end
	if ST.hero ~= ctx.me then
		if ST.hero then M.on_game_end() end
		ST.hero = ctx.me
		for name in pairs(ddb.BY_DEBUFF) do
			if NPC.HasModifier(ctx.me, name) then ST.dispel_watch[name] = true end
		end
		ST.dispel_dirty = true
	end

	local now = ctx.now
	if dg.dodge_linear then F.track_allies(ctx) end
	F.sync_enemy_talents()
	F.prune_handled(now)
	local allow_order = F.check_pending_cast(ctx) and now >= ST.post_cast_until

	ST.threat_count = 0
	F.update_projectiles(ctx)
	F.update_linear(ctx, dg)
	F.update_aoes(ctx, dg)
	F.update_windups(ctx, dg)
	F.scan_cast_phases(ctx, dg)
	F.update_delayed_debuffs(ctx)

	if not allow_order then
		if dg.anti_init then F.try_anti_init(ctx, dg, false) end
		return
	end
	if ST.threat_count == 0 and dg.anti_init and F.try_anti_init(ctx, dg, true) then return end
	if ST.threat_count > 0 and dg.anti_init then F.try_anti_init(ctx, dg, false) end
	if ST.threat_count == 0 and next(ST.creep_aoes) ~= nil and step_creep_aoes(ctx, dg) then return end
	if ST.threat_count == 0 and (not dg.auto_dispel or not next(ST.dispel_watch)
		or (not ST.dispel_dirty and now < ST.next_dispel_scan)) then return end
	F.scan_my_tools(ctx.me, now)

	local threats = ST.threats
	for i = ST.threat_count + 1, #threats do threats[i] = nil end
	if ST.threat_count > 1 then table.sort(threats, threat_order) end
	local lead = (ctx.ping or 0) + 0.07
	for i = 1, ST.threat_count do
		local threat = threats[i]
		if threat.tti > (ctx.ping or 0) + 0.005 and not F.is_me_already_safe(ctx.me, threat) then
			if threat.esc_x ~= nil and F.try_sidestep(ctx, dg, threat, lead) then
				return
			end
			local tool, blink_pos = F.pick_best_tool(ctx, dg, threat, lead)
			if tool ~= nil and F.cast_response(ctx, tool, threat, blink_pos) then
				ST.handled[threat.key] = now + math.max(0.60, threat.tti + 0.45)
				if threat.spell_key then ST.handled_spell[threat.spell_key] = now + 0.55 end
				log.info("dodge", { kind = threat.kind, spell = threat.id, tool = tool.name, tti = string.format("%.2f", threat.tti) })
				if cfg.v.core.debug then
					Log.Write(string.format("[X6Dodger] %s %s tool=%s tti=%.3f ping=%.3f", threat.kind, threat.id, tool.name, threat.tti, ctx.ping or 0))
				end
				return
			end
		end
	end

	F.try_auto_dispel(ctx, dg)
end

local poly_pts = {}

local function draw_world_circle(x, y, z, r, col)
	local step = K.TWO_PI / K.SEG_STEPS
	local count = 0
	for i = 0, K.SEG_STEPS - 1 do
		local a = i * step
		local sp, vis = Render.WorldToScreen(Vector(x + math.cos(a) * r, y + math.sin(a) * r, z))
		if vis then
			count = count + 1
			poly_pts[count] = sp
		end
	end
	if count >= 3 then
		for i = count + 1, #poly_pts do poly_pts[i] = nil end
		Render.PolyLine(poly_pts, col, 2.0)
	end
end

function M.on_draw(ctx)
	local dg = cfg.v.dodger
	if not dg.enabled or not dg.draw_debug or not ctx.in_game then return end
	if #ST.aoes == 0 and #ST.windups == 0 and #ST.lins == 0 and #ST.projs == 0 then return end

	if ST.font == nil then
		ST.font = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS | Enum.FontCreate.FONTFLAG_DROPSHADOW, Enum.FontWeight.BOLD)
	end

	local now = ctx.now
	for i = 1, #ST.aoes do
		local a = ST.aoes[i]
		local scfg = ddb.get_cfg(a.id)
		if scfg and scfg.en then
			draw_world_circle(a.x, a.y, a.z, a.r, C.AOE_FILL)
			local sp, vis = Render.WorldToScreen(Vector(a.x, a.y, a.z))
			if vis then
				local rem = math.max(0, a.hit_t - now)
				Render.Text(ST.font, 12, string.format("%.1fs", rem), Vec2(sp.x - 10, sp.y - 6), C.TEXT)
			end
		end
	end

	for i = 1, #ST.windups do
		local w = ST.windups[i]
		if w.ent ~= nil and Entity.IsEntity(w.ent) then
			local wx, wy, wz = Entity.GetAbsOriginXYZ(w.ent)
			draw_world_circle(wx, wy, wz, w.r, C.AOE_FILL)
		end
	end

	for i = 1, #ST.lins do
		local lp = ST.lins[i]
		if lp.threat then
			local p0, v0 = Render.WorldToScreen(Vector(lp.hx, lp.hy, ctx.me_z))
			local ex = lp.ox + lp.dx * lp.max_dist
			local ey = lp.oy + lp.dy * lp.max_dist
			local p1, v1 = Render.WorldToScreen(Vector(ex, ey, ctx.me_z))
			if v0 and v1 then
				Render.Line(p0, p1, C.LINE_WARN, 2.0)
			end
		end
	end

	if ctx.me_alive then
		local mp, mv = Render.WorldToScreen(Vector(ctx.me_x, ctx.me_y, ctx.me_z))
		if mv then
			for i = 1, #ST.projs do
				local p = ST.projs[i]
				local pp, pv = Render.WorldToScreen(Vector(p.x, p.y, ctx.me_z))
				if pv then
					Render.Line(pp, mp, C.PROJ_WARN, 1.5)
				end
			end
		end
	end
end

function M.collect_armlet_threats(now, out)
	local me = ST.hero
	if me == nil or not Entity.IsEntity(me) or not Entity.IsAlive(me) then return 0 end
	local mx, my = Entity.GetAbsOriginXYZ(me)
	local hull = NPC.GetPaddedCollisionRadius(me) or 27
	local phys_m = NPC.GetArmorDamageMultiplier(me) or 0.70
	local mag_m = NPC.GetMagicalArmorDamageMultiplier(me) or 0.75
	local n = 0
	local function push(eta, phys)
		if eta == nil or eta < 0 or eta > 1.2 then return end
		n = n + 1
		local slot = out[n]
		if slot == nil then
			slot = {}
			out[n] = slot
		end
		slot.eta = eta
		slot.dmg = 180 * (phys and phys_m or mag_m)
		slot.kind = phys and "phys" or "magic"
	end

	local projs = ST.projs
	for i = 1, #projs do
		local p = projs[i]
		if now <= p.expire_t and p.speed ~= nil and p.speed > 0 then
			local dx = mx - p.x
			local dy = my - p.y
			local d = math.sqrt(dx * dx + dy * dy)
			push(d / p.speed, p.phys)
		end
	end
	local lins = ST.lins
	for i = 1, #lins do
		local lp = lins[i]
		if now <= lp.expire_t and lp.threat and lp.speed ~= nil and lp.speed > 0 then
			local elapsed = now - lp.start_t
			local hx = lp.ox + lp.vx * elapsed
			local hy = lp.oy + lp.vy * elapsed
			local proj = (mx - hx) * lp.dx + (my - hy) * lp.dy
			if proj >= -lp.r then
				push(math.max(0, proj / lp.speed), lp.phys)
			end
		end
	end
	local aoes = ST.aoes
	for i = 1, #aoes do
		local a = aoes[i]
		if now <= a.hit_t + 0.06 then
			local dx = mx - a.x
			local dy = my - a.y
			local hit_r = a.r + hull
			if dx * dx + dy * dy <= hit_r * hit_r then
				push(a.hit_t - now, false)
			end
		end
	end
	local windups = ST.windups
	for i = 1, #windups do
		local w = windups[i]
		if now <= w.hit_t + 0.06 and w.ent ~= nil and Entity.IsEntity(w.ent) and Entity.IsAlive(w.ent) then
			local wx, wy = Entity.GetAbsOriginXYZ(w.ent)
			local dx = mx - wx
			local dy = my - wy
			local hit_r = w.r + hull
			if dx * dx + dy * dy <= hit_r * hit_r then
				push(w.hit_t - now, false)
			end
		end
	end
	local delayed = ST.delayed
	for i = 1, #delayed do
		local d = delayed[i]
		if d.die_t ~= nil and now < d.die_t then
			push(d.die_t - now, false)
		end
	end
	return n
end

function M.on_game_end()
	ST.projs = {}
	ST.lins = {}
	ST.aoes = {}
	ST.creep_aoes = {}
	ST.windups = {}
	ST.delayed = {}
	ST.threats = {}
	ST.threat_count = 0
	ST.phase_map = {}
	ST.handled = {}
	ST.handled_spell = {}
	ST.local_cd = {}
	ST.watch_particles = {}
	ST.watch_count = 0
	ST.my_casts = {}
	M.watching_particles = false
	ST.enemy_talents = {}
	ST.enemy_phase_cache = {}
	ST.my_tools = {}
	ST.last_net_ver = -1
	ST.next_tools_scan = 0
	ST.next_prune_t = 0
	ST.post_cast_until = 0
	ST.pending_cast = {}
	ST.tool_state = {}
	ST.last_step_t = 0
	ST.last_dispel_t = 0
	ST.dispel_tried = {}
	ST.dispel_watch = {}
	ST.ally_history = {}
	ST.hero = nil
	ST.step_key = nil
	ST.dispel_dirty = false
	ST.next_dispel_scan = 0
	ST.tick_id = 0
	ST.cast_seq = 0
	ST.proj_seq = 0
	ST.windup_seq = 0
	ST.enemy_pos = {}
	ST.anti_init_cd = {}
	PT_CACHE = {}
	PT_CACHE_N = 0
end

return M
