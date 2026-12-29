local cfg = use("core.cfg")
local umbrella = use("core.umbrella")
local log = use("core.log")
local combat = use("heroes.combat_core")
local dodger = use("features.dodger")

local M = {
	watching_anim = false,
}

local ITEM_PFX = "it" .. "em_"

local K = {
	SABATONS_CUSTOM = ITEM_PFX .. "berserkers_sabatons_custom",
	SABATONS_VANILLA = ITEM_PFX .. "berserkers_sabatons",
	ARMLET_CUSTOM = ITEM_PFX .. "armlet_custom",
	ARMLET_VANILLA = ITEM_PFX .. "armlet",
	MOD_SAB = "modifier_" .. ITEM_PFX .. "berserkers_sabatons_custom_unholy_strength",
	MOD_ARM = "modifier_" .. ITEM_PFX .. "armlet_custom_unholy_strength",
	MOD_ARM_V = "modifier_" .. ITEM_PFX .. "armlet_unholy_strength",
	MOD_SAB_V = "modifier_" .. ITEM_PFX .. "berserkers_sabatons_active",
	NO_TOGGLE_MODS = {
		modifier_ice_blast = true,
		modifier_ancient_apparition_ice_blast = true,
		modifier_doom_bringer_doom = true,
	},
	ATK_ACTS = {
		[Enum.GameActivity.ACT_DOTA_ATTACK] = true,
		[Enum.GameActivity.ACT_DOTA_ATTACK2] = true,
		[Enum.GameActivity.ACT_DOTA_ATTACK_EVENT] = true,
		[Enum.GameActivity.ACT_DOTA_ATTACK_SPECIAL] = true,
	},
	MAX_PROJS = 20,
	TEAM_ENEMY = Enum.TeamType.TEAM_ENEMY,
	DMG_PHYS = Enum.DamageTypes.DAMAGE_TYPE_PHYSICAL,
	DMG_PURE = Enum.DamageTypes.DAMAGE_TYPE_PURE,
	MOD_DISARM = Enum.ModifierState.MODIFIER_STATE_DISARMED,
	MOD_STUN = Enum.ModifierState.MODIFIER_STATE_STUNNED,
	MOD_HEX = Enum.ModifierState.MODIFIER_STATE_HEXED,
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
	},
	-- Admiral's Rum & self-HP-cost ticks adapted from yadobivayu (armlet_abuse_1x6.lua)
	RUM_MOD = "modifier_kunkka_innate_custom_damage",
	RUM_TICKS = 6,
	PAY_TICKS = {
		{ mod = "modifier_custom_huskar_inner_fire_legendary", part = 0.08, dt = 1.0 },
		{ mod = "modifier_lina_fiery_soul_custom_heal", part = 0.08, dt = 1.0 },
		{ mod = "modifier_troll_warlord_battle_trance_custom_legendary", part = 0.04, dt = 1.0, first = 0.15 },
		{ mod = "modifier_axe_berserkers_call_custom_legendary", part = 0.04, dt = 1.0 },
		{ mod = "modifier_bloodseeker_bloodrage_custom", part = 0.02, dt = 0.5 },
	},
}

local DP_OPTS = { predict_count = 2 }

local ST = {
	item = nil,
	is_sabatons = false,
	is_vanilla = false,
	next_scan_t = 0,
	last_me = nil,
	last_on_t = 0,
	ramp_until = 0,
	watchdog_start = 0,
	watchdog_until = 0,
	next_toggle_t = 0,
	next_save_t = 0,
	last_combat_t = 0,
	last_hurt_t = 0,
	dp_probed = false,
	prev_hp = nil,
	prev_on = nil,
	prev_max_hp = nil,
	last_dmg_t = 0,
	last_dmg_amt = 0,
	obs_period = 0,
	obs_dmg = 0,
	projs = {},
	swings = {},
	recent_atk = {},
	unit_dmg = {},
	events = {},
	dots = {},
	last_hit_by_key = {},
	spell_casts = {},
	dg_threats = {},
}

local function call_dp_predict(dp, me)
	return dp:predict(me, DP_OPTS)
end

local function raw_toggle(it, tag)
	Ability.Toggle(it, false, false, false, tag)
end

local function find_armlet(me, now)
	if me == ST.last_me and now < ST.next_scan_t and (ST.item == nil or Entity.IsAbility(ST.item)) then
		return ST.item
	end
	ST.last_me = me
	ST.next_scan_t = now + 0.45

	local sab = NPC.GetItem(me, K.SABATONS_CUSTOM, true)
	if sab ~= nil then
		ST.item = sab
		ST.is_sabatons = true
		ST.is_vanilla = false
		return sab
	end
	local arm_c = NPC.GetItem(me, K.ARMLET_CUSTOM, true)
	if arm_c ~= nil then
		ST.item = arm_c
		ST.is_sabatons = false
		ST.is_vanilla = false
		return arm_c
	end
	local sab_v = NPC.GetItem(me, K.SABATONS_VANILLA, true)
	if sab_v ~= nil then
		ST.item = sab_v
		ST.is_sabatons = true
		ST.is_vanilla = true
		return sab_v
	end
	local arm_v = NPC.GetItem(me, K.ARMLET_VANILLA, true)
	ST.item = arm_v
	ST.is_sabatons = false
	ST.is_vanilla = arm_v ~= nil
	return arm_v
end

local function is_blocked(me)
	local states = K.BLOCK_STATES
	for i = 1, #states do
		if NPC.HasState(me, states[i]) then return true end
	end
	return false
end

local function is_unit_disabled(u)
	return NPC.HasState(u, K.MOD_DISARM) or NPC.HasState(u, K.MOD_STUN) or NPC.HasState(u, K.MOD_HEX)
end

local function est_spell_dmg(ab, me)
	local d = math.max(Ability.GetDamage(ab) or 0, combat.special(ab, "damage", 0))
	if d <= 0 then d = 160 end
	local dt = Ability.GetDamageType(ab) or 0
	if dt == K.DMG_PURE then
		return d, "pure"
	end
	if dt == K.DMG_PHYS then
		return d * (NPC.GetArmorDamageMultiplier(me) or 0.70), "phys"
	end
	return d * (NPC.GetMagicalArmorDamageMultiplier(me) or 0.75), "magic"
end

local function event_eta(ev, now)
	local ttd = ev.time_to_damage
	if type(ttd) == "number" then
		return ttd
	end
	local t = ev.time
	if type(t) == "number" then
		return t > 100 and (t - now) or t
	end
	local ht = ev.hit_time or ev.impact_time or ev.end_time
	if type(ht) == "number" then
		return ht - now
	end
	return nil
end

function M.on_unit_animation(data)
	if not M.watching_anim or ST.last_me == nil or data == nil or data.unit == nil then return end
	local me = ST.last_me
	local u = data.unit
	if u == me or not Entity.IsEntity(u) or not Entity.IsAlive(u) or Entity.IsDormant(u) or Entity.IsSameTeam(u, me) then
		return
	end
	local is_atk = data.type == 1 or K.ATK_ACTS[data.activity] == true
	if not is_atk and type(data.sequenceName) == "string" then
		is_atk = data.sequenceName:lower():find("attack", 1, true) ~= nil
	end
	if not is_atk then
		-- Incoming enemy spell cast detection adapted from yadobivayu (armlet_abuse_1x6.lua)
		if Entity.IsHero(u) and data.activity ~= nil and not is_unit_disabled(u) then
			local ab = NPC.GetAbilityByActivity(u, data.activity)
			if ab ~= nil and not Ability.IsPassive(ab, false) then
				local d = combat.unit_dist(u, me)
				local rng = math.max(combat.cast_range(ab, 600), 400) + (NPC.GetCastRangeBonus(u) or 0)
				if d <= rng + 450 then
					local ttf = NPC.GetTimeToFace(u, me) or 1
					if d <= 550 or ttf <= 0.18 then
						local now = GameRules.GetGameTime()
						local cp = tonumber(data.castpoint) or (Ability.GetCastPoint(ab, true) or 0.25)
						if cp < 0.02 or cp > 2.5 then cp = 0.25 end
						local travel = math.min(0.60, d / 1400)
						local dmg, kind = est_spell_dmg(ab, me)
						ST.spell_casts[Entity.GetIndex(u)] = {
							unit = u,
							hit_t = now + cp + travel,
							dmg = dmg,
							kind = kind,
						}
					end
				end
			end
		end
		return
	end
	if is_unit_disabled(u) then return end

	local d = combat.unit_dist(u, me)
	local atk_rng = (NPC.GetAttackRange(u) or 150) + (NPC.GetAttackRangeBonus(u) or 0) + (NPC.GetHullRadius(u) or 24) + (NPC.GetHullRadius(me) or 24)
	if d > atk_rng + 110 then return end
	local ttf = NPC.GetTimeToFace(u, me) or 1
	if ttf > 0.16 and NPC.FindFacingNPC(u, nil, K.TEAM_ENEMY, 45, atk_rng + 140) ~= me then
		return
	end

	local now = GameRules.GetGameTime()
	local idx = Entity.GetIndex(u)
	local cp = tonumber(data.castpoint) or 0
	local windup = (cp > 0.02 and cp < 1.5) and cp or ((NPC.GetAttackTime(u) or 1.0) * (NPC.GetAttackAnimPoint(u) or 0.35))
	local is_ranged = NPC.IsRanged(u)
	local mult = NPC.IsIllusion(u) and 0.65 or 1.0
	local est_dmg = (NPC.GetTrueMaximumDamage(u) or 60) * mult * (NPC.GetArmorDamageMultiplier(me) or 0.70)
	local ud = ST.unit_dmg[idx]
	local dmg = (ud ~= nil and (now - ud.last_t) <= 6.0) and math.max(ud.dmg, est_dmg * 0.85) or est_dmg
	local atk_p = 1 / math.max(0.2, NPC.GetAttacksPerSecond(u) or 1)
	local period = (ud ~= nil and ud.period > 0 and (now - ud.last_t) <= 6.0) and math.min(ud.period, atk_p * 1.05) or atk_p
	local flight = is_ranged and (d / math.max(350, NPC.GetAttackProjectileSpeed(u) or 900)) or 0

	ST.swings[idx] = {
		unit = u,
		start_t = now,
		windup = windup,
		hit_t = now + windup + flight,
		dmg = dmg,
		is_ranged = is_ranged,
		period = period,
	}
end

function M.on_unit_animation_end(data)
	if not M.watching_anim or data == nil or data.unit == nil then return end
	local idx = Entity.GetIndex(data.unit)
	local sc = ST.spell_casts[idx]
	if sc ~= nil and (GameRules.GetGameTime() + 0.08) < sc.hit_t then
		ST.spell_casts[idx] = nil
	end
	local sw = ST.swings[idx]
	if sw == nil then return end
	ST.swings[idx] = nil
	local now = GameRules.GetGameTime()
	if not sw.is_ranged and (now - sw.start_t) >= sw.windup * 0.70 then
		local next_t = sw.hit_t + sw.period
		if next_t < now + 0.14 then
			next_t = now + math.max(0.14, sw.period - math.max(0, now - sw.hit_t))
		end
		local prev_ra = ST.recent_atk[idx]
		if prev_ra == nil or prev_ra.next_hit_t > next_t + 0.04 or now > prev_ra.expires then
			ST.recent_atk[idx] = {
				unit = sw.unit,
				next_hit_t = next_t,
				dmg = sw.dmg,
				period = sw.period,
				expires = next_t + 0.50,
			}
		end
	end
end

function M.on_entity_hurt(data)
	if not cfg.v.items.armlet_en or ST.item == nil or data == nil then return end
	local me = ST.last_me
	if me == nil or data.target ~= me then return end
	local dmg = tonumber(data.damage) or 0
	if dmg <= 0 then return end
	local now = GameRules.GetGameTime()
	ST.last_hurt_t = now

	local src = data.source
	local src_ok = src ~= nil and Entity.IsEntity(src)
	local src_idx = src_ok and Entity.GetIndex(src) or 0
	local ab_idx = (data.ability ~= nil and Entity.IsAbility(data.ability)) and Entity.GetIndex(data.ability) or 0
	if ab_idx > 0 then
		local key = src_idx * 65536 + ab_idx
		local prev = ST.last_hit_by_key[key]
		if prev ~= nil then
			local dt = now - prev.t
			if dt >= 0.08 and dt <= 1.25 then
				local dot = ST.dots[key]
				if dot == nil then
					ST.dots[key] = { period = dt, dmg = dmg, last_t = now, expires = now + dt + 0.35 }
				else
					dot.period = dot.period * 0.5 + dt * 0.5
					dot.dmg = dmg
					dot.last_t = now
					dot.expires = now + dot.period + 0.35
				end
			end
			prev.t = now
		else
			ST.last_hit_by_key[key] = { t = now }
		end
	elseif src_idx > 0 and src ~= me and not Entity.IsSameTeam(src, me) then
		local ud = ST.unit_dmg[src_idx]
		if ud == nil then
			ud = { dmg = dmg, last_t = now, period = 0 }
			ST.unit_dmg[src_idx] = ud
		else
			local dt = now - ud.last_t
			if dt >= 0.14 and dt <= 2.4 then
				ud.period = ud.period > 0 and (ud.period * 0.5 + dt * 0.5) or dt
			end
			ud.dmg = math.max(dmg, ud.dmg * 0.65 + dmg * 0.35)
			ud.last_t = now
		end
		local sw = ST.swings[src_idx]
		if sw ~= nil and sw.hit_t <= now + 0.08 then
			ST.swings[src_idx] = nil
		end
		if Entity.IsAlive(src) then
			local atk_p = 1 / math.max(0.2, NPC.GetAttacksPerSecond(src) or 1)
			local eff_p = ud.period > 0 and math.min(ud.period, atk_p * 1.05) or atk_p
			ST.recent_atk[src_idx] = {
				unit = src,
				next_hit_t = now + math.max(0.14, eff_p),
				dmg = ud.dmg,
				period = eff_p,
				expires = now + eff_p + 0.55,
			}
		end
	end
end

function M.on_projectile(data)
	if not cfg.v.items.armlet_en or ST.item == nil or data == nil then return end
	local me = ST.last_me
	if me == nil or data.target ~= me then return end
	local is_atk = data.isAttack == true
	local ab = (not is_atk and data.ability ~= nil and Entity.IsAbility(data.ability)) and data.ability or nil
	if not is_atk and ab == nil then return end
	local src = data.source
	if src ~= nil and Entity.IsEntity(src) and Entity.IsSameTeam(src, me) then return end

	local now = GameRules.GetGameTime()
	local dist = (src ~= nil and Entity.IsEntity(src)) and combat.unit_dist(src, me) or 400
	local spd = math.max(350, data.moveSpeed or (src ~= nil and NPC.GetAttackProjectileSpeed(src)) or 900)
	local dmg, kind
	if is_atk then
		local mult = (src ~= nil and NPC.IsIllusion(src)) and 0.65 or 1.0
		local raw = (src ~= nil and (NPC.GetTrueMaximumDamage(src) or 80)) or 80
		local est = raw * mult * (NPC.GetArmorDamageMultiplier(me) or 0.70) * 1.08
		local src_idx = (src ~= nil and Entity.IsEntity(src)) and Entity.GetIndex(src) or 0
		local ud = src_idx > 0 and ST.unit_dmg[src_idx] or nil
		dmg = (ud ~= nil and (now - ud.last_t) <= 6.0) and math.max(ud.dmg, est * 0.85) or est
		kind = "phys"
		if src_idx > 0 then
			ST.swings[src_idx] = nil
			local atk_p = 1 / math.max(0.2, NPC.GetAttacksPerSecond(src) or 1)
			local period = (ud ~= nil and ud.period > 0 and (now - ud.last_t) <= 6.0) and math.min(ud.period, atk_p * 1.05) or atk_p
			local flight = dist / spd
			ST.recent_atk[src_idx] = {
				unit = src,
				next_hit_t = now + math.max(0.18, period + flight),
				dmg = dmg,
				period = period,
				expires = now + period + flight + 0.50,
			}
		end
	else
		dmg, kind = est_spell_dmg(ab, me)
	end

	local projs = ST.projs
	if #projs >= K.MAX_PROJS then
		table.remove(projs, 1)
	end
	projs[#projs + 1] = {
		dmg = dmg,
		kind = kind,
		is_atk = is_atk,
		hit_t = now + dist / spd,
	}
end

local function collect_threats(me, ctx, hp, horizon, imm_win)
	local now = ctx.now
	local tot_dmg = 0
	local imm_dmg = 0
	local min_eta = nil
	local first_hit_dmg = 0
	local lethal_eta = nil
	local has_threat = false
	local dp_hits = 0
	local dp_active = false
	local events = ST.events
	local ev_n = 0

	local function add_ev(dmg, eta)
		if dmg <= 0 or eta == nil or eta < -0.02 or eta > horizon then return end
		if eta < 0 then eta = 0 end
		has_threat = true
		tot_dmg = tot_dmg + dmg
		if eta <= imm_win then
			imm_dmg = imm_dmg + dmg
		end
		if min_eta == nil or eta < min_eta - 0.06 then
			min_eta = eta
			first_hit_dmg = dmg
		elseif eta <= min_eta + 0.06 then
			if eta < min_eta then min_eta = eta end
			first_hit_dmg = first_hit_dmg + dmg
		end
		ev_n = ev_n + 1
		local slot = events[ev_n]
		if slot == nil then
			events[ev_n] = { eta = eta, dmg = dmg }
		else
			slot.eta = eta
			slot.dmg = dmg
		end
	end

	local dp = (type(_G) == "table") and _G["LIB_DAMAGE_PREDICTION"] or nil
	local dp_type = type(dp)
	if dp_type == "table" or dp_type == "userdata" then
		local ok, fc = pcall(call_dp_predict, dp, me)
		if cfg.v.core.debug and not ST.dp_probed then
			ST.dp_probed = true
			local atk_n = (ok and type(fc) == "table" and type(fc.attacks) == "table") and #fc.attacks or -1
			local lct = (ok and type(fc) == "table") and fc.lethal_curtime or nil
			log.info("armlet dp probe", {
				exists = true,
				dtype = dp_type,
				ok = ok,
				fc_type = type(fc),
				attacks_n = atk_n,
				lethal = lct,
				err = (not ok) and tostring(fc) or nil,
			})
		end
		if ok and type(fc) == "table" then
			if type(fc.lethal_curtime) == "number" and fc.lethal_curtime > 0 then
				lethal_eta = math.max(0, fc.lethal_curtime - now)
				has_threat = true
			end
			local attacks = fc.attacks
			if type(attacks) == "table" then
				for i = 1, #attacks do
					local ev = attacks[i]
					if type(ev) == "table" and not ev.is_dead and not ev.dead then
						local dmg = ev.max_damage or ev.damage or ev.dmg or 0
						if type(dmg) == "number" and dmg > 0 then
							local eta = event_eta(ev, now)
							if eta ~= nil and eta >= -0.02 and eta <= horizon then
								dp_hits = dp_hits + 1
								add_ev(dmg, eta)
							end
						end
					end
				end
			end
			if dp_hits == 0 and type(fc.hp) == "number" and fc.hp < hp - 5 then
				local loss = hp - fc.hp
				dp_hits = 1
				tot_dmg = loss
				has_threat = true
				if lethal_eta ~= nil then
					min_eta = lethal_eta
					first_hit_dmg = loss
				end
			end
		end
	elseif cfg.v.core.debug and not ST.dp_probed then
		ST.dp_probed = true
		log.info("armlet dp probe", { exists = false, dtype = dp_type })
	end
	dp_active = (dp_hits > 0 or lethal_eta ~= nil)

	local p_phys, p_mag, p_pure = 0, 0, 0
	local projs = ST.projs
	local pn = #projs
	local i = 1
	while i <= pn do
		local p = projs[i]
		local eta = p.hit_t - now
		if eta < -0.06 then
			projs[i] = projs[pn]
			projs[pn] = nil
			pn = pn - 1
		else
			if eta >= 0 and eta <= horizon and (not p.is_atk or not dp_active) then
				if p.kind == "phys" then p_phys = p_phys + p.dmg
				elseif p.kind == "magic" then p_mag = p_mag + p.dmg
				else p_pure = p_pure + p.dmg end
				add_ev(p.dmg, eta)
			end
			i = i + 1
		end
	end

	for idx, sw in pairs(ST.swings) do
		local u = sw.unit
		local eta = sw.hit_t - now
		if u == nil or not Entity.IsEntity(u) or not Entity.IsAlive(u) or is_unit_disabled(u) or eta < -0.10 then
			ST.swings[idx] = nil
			if u ~= nil and Entity.IsEntity(u) and Entity.IsAlive(u) and not sw.is_ranged and eta < 0 then
				local next_t = math.max(now + 0.14, sw.hit_t + sw.period)
				ST.recent_atk[idx] = {
					unit = u,
					next_hit_t = next_t,
					dmg = sw.dmg,
					period = sw.period,
					expires = next_t + 0.50,
				}
			end
		elseif not dp_active and eta <= horizon then
			p_phys = p_phys + sw.dmg
			add_ev(sw.dmg, eta)
			local p = sw.period or 0
			if p >= 0.15 and eta + p <= horizon then
				p_phys = p_phys + sw.dmg
				add_ev(sw.dmg, eta + p)
			end
		end
	end

	for idx, ra in pairs(ST.recent_atk) do
		local u = ra.unit
		if u == nil or not Entity.IsEntity(u) or not Entity.IsAlive(u) or is_unit_disabled(u) or now > ra.expires then
			ST.recent_atk[idx] = nil
		elseif not dp_active and ST.swings[idx] == nil then
			local eta = ra.next_hit_t - now
			if eta >= 0 and eta <= math.max(horizon, 0.95) then
				has_threat = true
				if min_eta == nil or eta < min_eta then
					min_eta = eta
				end
				if eta <= horizon then
					p_phys = p_phys + ra.dmg
					add_ev(ra.dmg, eta)
					local p = ra.period or 0
					if p >= 0.15 and eta + p <= horizon then
						p_phys = p_phys + ra.dmg
						add_ev(ra.dmg, eta + p)
					end
				end
			end
		end
	end

	for idx, sc in pairs(ST.spell_casts) do
		local u = sc.unit
		local eta = sc.hit_t - now
		if u == nil or not Entity.IsEntity(u) or not Entity.IsAlive(u) or is_unit_disabled(u) or eta < -0.05 then
			ST.spell_casts[idx] = nil
		elseif eta <= horizon then
			if sc.kind == "phys" then p_phys = p_phys + sc.dmg
			elseif sc.kind == "magic" then p_mag = p_mag + sc.dmg
			else p_pure = p_pure + sc.dmg end
			add_ev(sc.dmg, eta)
		end
	end

	local dg_n = dodger.collect_armlet_threats(now, ST.dg_threats)
	for j = 1, dg_n do
		local dt = ST.dg_threats[j]
		if dt.eta <= horizon then
			local dup = false
			for k = 1, #projs do
				local p = projs[k]
				if not p.is_atk and math.abs((p.hit_t - now) - dt.eta) <= 0.08 then
					dup = true
					break
				end
			end
			if not dup then
				if dt.kind == "phys" then p_phys = p_phys + dt.dmg
				else p_mag = p_mag + dt.dmg end
				add_ev(dt.dmg, dt.eta)
			end
		end
	end

	local dot_found = false
	for k, dot in pairs(ST.dots) do
		if now > dot.expires then
			ST.dots[k] = nil
		else
			dot_found = true
			if (not dp_active) or tot_dmg < dot.dmg * 0.7 then
				local since = now - dot.last_t
				local eta = dot.period - (since % dot.period)
				if eta < 0.01 then eta = dot.period end
				local hits = 0
				while eta <= horizon and hits < 6 do
					p_pure = p_pure + dot.dmg
					add_ev(dot.dmg, eta)
					eta = eta + dot.period
					hits = hits + 1
				end
			end
		end
	end

	-- Admiral's Rum & self-HP-cost ticks adapted from yadobivayu (armlet_abuse_1x6.lua)
	local m_rum = NPC.GetModifier(me, K.RUM_MOD)
	if m_rum ~= nil then
		local rem = (Modifier.GetDieTime(m_rum) or 0) - now
		local dur = Modifier.GetDuration(m_rum) or 0
		local stacks = Modifier.GetStackCount(m_rum) or 0
		if rem > 0 and dur > 0 and stacks > 0 then
			local step = dur / K.RUM_TICKS
			local n_left = math.max(1, math.ceil(rem / step))
			local tick_dmg = stacks / n_left
			local eta = rem - math.floor(rem / step) * step
			if eta < 0.02 then eta = step end
			local hits = 0
			while eta <= horizon and eta <= rem + 0.02 and hits < 6 do
				p_pure = p_pure + tick_dmg
				add_ev(tick_dmg, eta)
				dot_found = true
				eta = eta + step
				hits = hits + 1
			end
		end
	end

	local max_hp = Entity.GetMaxHealth(me) or 0
	if max_hp > 0 then
		for j = 1, #K.PAY_TICKS do
			local pt = K.PAY_TICKS[j]
			local m_pt = NPC.GetModifier(me, pt.mod)
			if m_pt ~= nil then
				local ct = Modifier.GetCreationTime(m_pt)
				local elapsed = (ct ~= nil and ct > 0) and math.max(0, now - ct) or 0
				local first = pt.first or pt.dt
				local eta = (elapsed < first) and (first - elapsed) or (pt.dt - ((elapsed - first) % pt.dt))
				if eta < 0.01 then eta = pt.dt end
				local hits = 0
				while eta <= horizon and hits < 4 do
					local pdmg = max_hp * pt.part
					p_pure = p_pure + pdmg
					add_ev(pdmg, eta)
					dot_found = true
					eta = eta + pt.dt
					hits = hits + 1
				end
			end
		end
	end

	-- Huskar Burning Spear DoT tick check
	local m_bs = NPC.GetModifier(me, "modifier_custom_huskar_burning_spear_counter")
		or NPC.GetModifier(me, "modifier_huskar_burning_spear_counter")
	if m_bs ~= nil then
		local bs_stk = Modifier.GetStackCount(m_bs) or 0
		if bs_stk > 0 then
			local bs_dmg = bs_stk * 16 * (NPC.GetMagicalArmorDamageMultiplier(me) or 0.75)
			local bs_ct = Modifier.GetCreationTime(m_bs)
			local elapsed = (bs_ct ~= nil and bs_ct > 0) and math.max(0, now - bs_ct) or 0
			local eta = 1.0 - (elapsed % 1.0)
			if eta < 0.02 then eta = 1.0 end
			local covered = false
			for j = 1, ev_n do
				local ev = events[j]
				if math.abs(ev.eta - eta) <= 0.12 and ev.dmg >= bs_dmg * 0.65 then
					covered = true
					break
				end
			end
			if not covered then
				local hits = 0
				while eta <= horizon and hits < 2 do
					p_mag = p_mag + bs_dmg
					add_ev(bs_dmg, eta)
					dot_found = true
					eta = eta + 1.0
					hits = hits + 1
				end
			end
		end
	end

	local enemy_near = false
	local enemies = ctx.enemies
	for j = 1, #enemies do
		local e = enemies[j]
		if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and combat.unit_dist(me, e) <= 950 then
			enemy_near = true
			break
		end
	end

	if (not enemy_near) and (now - ST.last_dmg_t) <= 1.35 then
		local units = NPCs.InRadius(Vector(ctx.me_x, ctx.me_y, ctx.me_z), 950, ctx.me_team, K.TEAM_ENEMY, false, true)
		if units ~= nil then
			for j = 1, #units do
				local u = units[j]
				if u ~= nil and Entity.IsAlive(u) and not Entity.IsDormant(u) then
					enemy_near = true
					break
				end
			end
		end
	end

	if tot_dmg <= 0 and enemy_near and ST.last_dmg_t > 0 and (now - ST.last_dmg_t) <= 1.35 then
		local est_d = ST.obs_dmg > 0 and ST.obs_dmg or ST.last_dmg_amt
		local next_eta = ST.obs_period > 0 and math.max(0.02, ST.obs_period - (now - ST.last_dmg_t)) or 0.45
		p_phys = p_phys + est_d
		add_ev(est_d, math.min(next_eta, horizon))
		has_threat = true
		if min_eta == nil then min_eta = next_eta end
	end

	for j = 2, ev_n do
		local cur = events[j]
		local k = j - 1
		while k >= 1 and events[k].eta > cur.eta do
			events[k + 1] = events[k]
			k = k - 1
		end
		events[k + 1] = cur
	end

	if p_phys + p_mag + p_pure > 0 then
		local b = NPC.GetBarriers(me)
		local b_phys = (type(b) == "table" and b.physical and b.physical.current) or 0
		local b_mag = (type(b) == "table" and b.magic and b.magic.current) or 0
		local b_all = (type(b) == "table" and b.all and b.all.current) or 0
		local blocked = math.min(p_phys, b_phys) + math.min(p_mag, b_mag)
		local rem = math.max(0, (p_phys + p_mag + p_pure) - blocked)
		local absorbed = math.min(rem, b_all)
		local reduce = blocked + absorbed
		if reduce > 0 then
			tot_dmg = math.max(0, tot_dmg - reduce)
			imm_dmg = math.max(0, imm_dmg - reduce)
			first_hit_dmg = math.max(0, first_hit_dmg - reduce)
			local rem_red = reduce
			for j = 1, ev_n do
				if rem_red <= 0 then break end
				local take = math.min(events[j].dmg, rem_red)
				events[j].dmg = events[j].dmg - take
				rem_red = rem_red - take
			end
			if tot_dmg <= 0 and lethal_eta == nil and not dot_found then
				has_threat = false
			end
		end
	end

	return tot_dmg, imm_dmg, min_eta, first_hit_dmg, lethal_eta, has_threat, dp_active, enemy_near, ev_n
end

function M.on_update(ctx)
	local icfg = cfg.v.items
	if not icfg.armlet_en or not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		M.watching_anim = false
		return
	end

	local me = ctx.me
	local now = ctx.now
	local it = find_armlet(me, now)
	if it == nil then
		M.watching_anim = false
		return
	end
	M.watching_anim = true
	if not Item.IsItemEnabled(it) or is_blocked(me) or NPC.HasAnyModifier(me, K.NO_TOGGLE_MODS) then return end

	if ST.is_vanilla and umbrella.armlet then return end

	local ping = ctx.ping or 0
	local unholy_mod = NPC.GetModifier(me, K.MOD_SAB) or NPC.GetModifier(me, K.MOD_ARM)
	local is_on = Ability.GetToggleState(it)
		or unholy_mod ~= nil
		or NPC.HasModifier(me, K.MOD_ARM_V)
		or NPC.HasModifier(me, K.MOD_SAB_V)
	local stacks = (unholy_mod ~= nil) and (Modifier.GetStackCount(unholy_mod) or 6) or (is_on and 6 or 0)
	local ramp_done = (unholy_mod ~= nil and stacks >= 6 and (now - ST.last_on_t) >= 0.58)
	local ramping = (not ramp_done) and ((now < ST.ramp_until)
		or (unholy_mod ~= nil and stacks < 6 and (now - ST.last_on_t) < 0.78))

	local hp = Entity.GetHealth(me) or 1
	local max_hp = math.max(1, Entity.GetMaxHealth(me) or 1)
	if ST.prev_hp ~= nil and ST.prev_on == is_on and ST.prev_max_hp == max_hp then
		local drop = ST.prev_hp - hp
		if drop >= 18 then
			if ST.last_dmg_t > 0 then
				local dt = now - ST.last_dmg_t
				if dt >= 0.14 and dt <= 1.6 then
					ST.obs_period = ST.obs_period > 0 and (ST.obs_period * 0.5 + dt * 0.5) or dt
					ST.obs_dmg = math.max(drop, ST.obs_dmg * 0.6 + drop * 0.4)
				end
			else
				ST.obs_dmg = drop
			end
			ST.last_dmg_t = now
			ST.last_dmg_amt = drop
			ST.last_combat_t = now
		end
	end
	ST.prev_hp = hp
	ST.prev_on = is_on
	ST.prev_max_hp = max_hp

	if ST.watchdog_until > 0 then
		if now > ST.watchdog_until then
			ST.watchdog_until = 0
			ST.watchdog_start = 0
		elseif now >= ST.watchdog_start and not is_on then
			raw_toggle(it, "x6_armlet_on")
			ST.last_on_t = now
			ST.ramp_until = now + 0.68 + ping
			ST.watchdog_until = 0
			ST.watchdog_start = 0
			ST.next_toggle_t = now + 0.72 + ping
			log.info("armlet watchdog re-on", { hp = hp })
			return
		end
	end

	local hp_pct = (hp / max_hp) * 100
	local in_combo = combat.is_combo_active(now)
	local horizon = 0.70 + ping
	local imm_win = ping + 0.12

	local tot_dmg, imm_dmg, min_eta, first_hit_dmg, lethal_eta, has_threat, dp_active, enemy_near, ev_n =
		collect_threats(me, ctx, hp, horizon, imm_win)
	if enemy_near or in_combo or has_threat then
		ST.last_combat_t = now
	end

	local margin = icfg.armlet_margin or 95
	local bonus_str = combat.special(it, "unholy_bonus_strength", 25)
	local full_gain = bonus_str * 22
	local cur_gain = math.floor(full_gain * math.min(6, math.max(0, stacks)) / 6)
	local max_useful_hp = math.min(max_hp * 0.70, math.max(220, full_gain - 120))
	local base_th = math.min(max_useful_hp, icfg.armlet_hp or 320)
	local eff_th = math.min(max_useful_hp, math.max(base_th, first_hit_dmg + margin))

	if is_on then
		local cd_ok = ramp_done or now >= ST.next_toggle_t
		local emerg_ramp = ramping and stacks >= 3 and (now - ST.last_on_t) >= 0.32
		local want_check = has_threat and (not ramping or emerg_ramp) and (cd_ok or emerg_ramp) and hp <= max_useful_hp
			and ((lethal_eta ~= nil and lethal_eta <= 0.85 + ping) or (hp <= eff_th and tot_dmg > 0))
		if want_check then
			local hp_base = math.max(1, hp - cur_gain)
			local t_off = ping + 0.035
			local tick_gain = (full_gain / 6) - 4.5
			local events = ST.events

			local h_stay = hp
			local die_stay_t = lethal_eta
			for j = 1, ev_n do
				local ev = events[j]
				if ev.dmg > 0 then
					h_stay = h_stay - ev.dmg
					if h_stay <= 0 and (die_stay_t == nil or ev.eta < die_stay_t) then
						die_stay_t = ev.eta
					end
				end
			end

			local h_tog = hp_base
			local h_tog_first = hp_base
			local prev_ticks = 0
			local min_hp_tog = hp_base
			local tog_dies = false
			local first_ok = true
			local seen_first = false
			for j = 1, ev_n do
				local ev = events[j]
				if ev.dmg > 0 and ev.eta <= 0.65 + ping then
					local ticks = 0
					if ev.eta >= t_off then
						ticks = math.min(6, math.max(0, math.floor((ev.eta - t_off) / 0.10)))
					end
					if ticks > prev_ticks then
						h_tog = h_tog + (ticks - prev_ticks) * tick_gain
						prev_ticks = ticks
					end
					local mult = seen_first and 1.08 or 1.02
					h_tog = h_tog - ev.dmg * mult
					if h_tog < min_hp_tog then min_hp_tog = h_tog end
					if not seen_first then
						seen_first = true
						h_tog_first = h_tog
						if h_tog <= 10 then first_ok = false end
					end
					if h_tog <= 15 then tog_dies = true end
				end
			end
			local end_hp_tog = h_tog + (6 - prev_ticks) * tick_gain

			local safe_off = (min_eta == nil or min_eta >= t_off) or (imm_dmg * 1.10 + 15 < hp_base)
			local must_save_now = (die_stay_t ~= nil and min_eta ~= nil and die_stay_t <= min_eta + 0.08)
				or (hp <= first_hit_dmg + 18)
			local do_toggle = false
			if emerg_ramp then
				if must_save_now and safe_off and (first_ok or h_tog_first > 0) then
					do_toggle = true
				end
			elseif safe_off and not tog_dies then
				if die_stay_t ~= nil or end_hp_tog >= hp + 55 or hp <= math.min(eff_th, 170) then
					do_toggle = true
				end
			elseif must_save_now and safe_off and (first_ok or h_tog_first > 0) then
				do_toggle = true
			end

			if do_toggle then
				raw_toggle(it, "x6_armlet_off")
				raw_toggle(it, "x6_armlet_on")
				ST.last_on_t = now
				ST.ramp_until = now + 0.62 + ping
				ST.next_toggle_t = now + 0.62 + ping
				ST.watchdog_start = now + 0.18 + ping
				ST.watchdog_until = now + 0.45 + ping
				log.info("armlet toggle", {
					hp = hp,
					eff_th = eff_th,
					dmg = math.floor(tot_dmg),
					eta = min_eta,
					ev_n = ev_n,
					min_tog = math.floor(min_hp_tog),
					end_tog = math.floor(end_hp_tog),
					dp = dp_active,
				})
				return
			end
		elseif icfg.armlet_safe_off and hp_pct < 50 and not in_combo and not enemy_near and not has_threat
			and (now - ST.last_combat_t) >= 2.5 and (now - ST.last_hurt_t) >= 2.5 and (now - ST.last_dmg_t) >= 2.5
			and now >= ST.next_toggle_t then
			raw_toggle(it, "x6_armlet_safe_off")
			ST.next_toggle_t = now + 1.0
		end
	else
		if now >= ST.next_save_t
			and ((lethal_eta ~= nil and lethal_eta <= 0.75 + ping) or (has_threat and (imm_dmg >= hp - margin or hp <= eff_th))) then
			raw_toggle(it, "x6_armlet_save")
			ST.last_on_t = now
			ST.ramp_until = now + 0.62 + ping
			ST.next_save_t = now + 0.25
			ST.next_toggle_t = now + 0.62 + ping
			return
		elseif icfg.armlet_combo and in_combo and hp > base_th + 100 and now >= ST.next_toggle_t then
			raw_toggle(it, "x6_armlet_combo")
			ST.last_on_t = now
			ST.ramp_until = now + 0.62 + ping
			ST.next_toggle_t = now + 0.62 + ping
			return
		end
	end
end

function M.on_game_end()
	M.watching_anim = false
	ST.item = nil
	ST.is_sabatons = false
	ST.is_vanilla = false
	ST.next_scan_t = 0
	ST.last_me = nil
	ST.last_on_t = 0
	ST.ramp_until = 0
	ST.watchdog_start = 0
	ST.watchdog_until = 0
	ST.next_toggle_t = 0
	ST.next_save_t = 0
	ST.last_combat_t = 0
	ST.last_hurt_t = 0
	ST.dp_probed = false
	ST.prev_hp = nil
	ST.prev_on = nil
	ST.prev_max_hp = nil
	ST.last_dmg_t = 0
	ST.last_dmg_amt = 0
	ST.obs_period = 0
	ST.obs_dmg = 0
	for i = 1, #ST.projs do ST.projs[i] = nil end
	ST.swings = {}
	ST.recent_atk = {}
	ST.unit_dmg = {}
	for i = 1, #ST.events do ST.events[i] = nil end
	ST.dots = {}
	ST.last_hit_by_key = {}
	ST.spell_casts = {}
	for i = 1, #ST.dg_threats do ST.dg_threats[i] = nil end
end

return M
