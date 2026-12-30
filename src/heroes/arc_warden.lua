local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local orders = use("core.orders")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")
local aw_farm = use("heroes.arc_warden_farm")

local M = {}

local K = {
	HERO_NAME = "npc_dota_hero_arc_warden",
	Q = "arc_warden_flux_custom",
	W = "arc_warden_magnetic_field_custom",
	W_LEG = "arc_warden_magnetic_field_custom_legendary",
	E = "arc_warden_spark_wraith_custom",
	E_LEG = "arc_warden_spark_wraith_custom_legendary",
	R = "arc_warden_tempest_double_custom",
	REUNION = "arc_warden_tempest_double_custom_reunion",
	R_LEG = "arc_warden_tempest_double_custom_legendary",
	MOD_CLONE = "modifier_arc_warden_tempest_double",
	MOD_CLONE_CUSTOM = "modifier_arc_warden_tempest_double_custom",
	MOD_FIELD = "modifier_arc_warden_magnetic_field_custom_speed",
	MOD_FLUX_LEG = "modifier_arc_warden_flux_custom_legendary",
	MOD_TAL_W7 = "modifier_arc_warden_field_7",
	MOD_CASCADE = "modifier_arc_warden_spark_wraith_custom_legendary_stack",
	MOD_EMPOWER = "modifier_arc_warden_tempest_double_custom_legendary_caster",
	AB_NO_TARGET = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_NO_TARGET,
	AB_POINT = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_POINT,
	MOD_ROOTED = Enum.ModifierState.MODIFIER_STATE_ROOTED,
	MOD_DISARMED = Enum.ModifierState.MODIFIER_STATE_DISARMED,
}

local ST = {
	target = nil,
	clone_target = nil,
	clone = nil,
	next_clone_scan = 0,
	reunion_until = 0,
}

local clone_t_opts = { target_mode = 0, range = 1400 }
local orb_opts = { is_clone = false, orbwalk = true, approach_range = 0 }

local function acquire_clone_target(clone, ctx, hcfg)
	clone_t_opts.target_mode = hcfg.clone_target_mode or 0
	clone_t_opts.range = hcfg.clone_range or 1400
	return combat.acquire_target(clone, ctx, hcfg, "aw_clone", clone_t_opts)
end

local function is_clone_unit(u, me)
	if u == nil or u == me or not Entity.IsAlive(u) or not Entity.IsSameTeam(u, me) then return false end
	if NPC.GetUnitName(u) ~= K.HERO_NAME then return false end
	if Entity.GetOwner(u) == me then
		return NPC.HasModifier(u, K.MOD_CLONE) or NPC.HasModifier(u, K.MOD_CLONE_CUSTOM)
	end
	local mod = NPC.GetModifier(u, K.MOD_CLONE_CUSTOM) or NPC.GetModifier(u, K.MOD_CLONE)
	return mod ~= nil and Modifier.GetCaster(mod) == me
end

local function find_clone(me, ctx)
	if ST.clone ~= nil and Entity.IsEntity(ST.clone) and is_clone_unit(ST.clone, me) then
		return ST.clone
	end
	ST.clone = nil
	if ctx.now < ST.next_clone_scan then return nil end
	ST.next_clone_scan = ctx.now + 0.20

	local allies = ctx.allies
	for i = 1, #allies do
		if is_clone_unit(allies[i], me) then
			ST.clone = allies[i]
			return ST.clone
		end
	end

	local npcs = NPCs.GetAll()
	for i = 1, #npcs do
		if is_clone_unit(npcs[i], me) then
			ST.clone = npcs[i]
			return ST.clone
		end
	end
	return nil
end

local reach_spells = { K.Q, K.E, K.E_LEG }

local function can_reach(unit, target, ctx, hcfg, is_clone)
	local dist = combat.unit_dist(unit, target)
	local hull = (NPC.GetHullRadius(unit) or 24) + (NPC.GetHullRadius(target) or 24)
	local attack_range = (NPC.GetAttackRange(unit) or 625) + (NPC.GetAttackRangeBonus(unit) or 0) + hull
	if dist <= attack_range then return true end
	local bonus = NPC.GetCastRangeBonus(unit) or 0
	local bkb = combat.is_bkb(target)
	if not bkb and combat.can_cast_spells(unit) then
		local mana = NPC.GetMana(unit) or 0
		for i = 1, #reach_spells do
			local name = reach_spells[i]
			local ab = NPC.GetAbility(unit, name)
			if combat.is_ability_enabled(hcfg, name, is_clone) and combat.ability_ready(unit, ab, mana)
				and dist <= combat.cast_range(ab, 0) + bonus + hull then return true end
		end
	end
	if hcfg.use_items and combat.can_cast_items(unit) then
		local items, n = combat.scan_unit_items(unit, ctx.now)
		for i = 1, n do
			local e = items[i]
			if combat.is_item_enabled(e.key, is_clone) then
				if (e.spec.cat == "off" or e.spec.cat == "cc") and (not bkb or e.spec.bkb)
					and dist <= e.range + bonus + hull then return true end
				if e.spec.cat == "blink" and hcfg.use_blink and not NPC.HasState(unit, K.MOD_ROOTED)
					and dist <= (e.key == "fallen_sky" and (e.range + bonus) or e.range) + 220 then return true end
			end
		end
	end
	return false
end

local function try_reunion(clone, me, target, ctx, hcfg)
	if not hcfg.clone_reunion or combat.is_unit_busy(clone) or not combat.can_cast_spells(clone)
		or NPC.HasState(clone, K.MOD_ROOTED) then return false end
	local ab = NPC.GetAbility(clone, K.REUNION)
	if not combat.ability_ready(clone, ab) or combat.is_guarded(clone, ab, ctx.now) then return false end
	if combat.unit_dist(clone, target) <= combat.unit_dist(me, target) + 350
		or can_reach(clone, target, ctx, hcfg, true) or not can_reach(me, target, ctx, hcfg, false) then return false end
	local channel = combat.special(ab, "channel_time", 1.5)
	local wait = channel + (ctx.ping or 0) + 0.1
	if orders.cast_no_target(clone, ab, orders.PRIO.COMBO, wait, 0.1, false, "x6_aw_reunion") then
		ST.reunion_until = ctx.now + wait
		combat.guard_cast(clone, ab, ctx.now, wait)
		return true
	end
	return false
end

local function run_unit(unit, is_clone, target, ctx, hcfg, main_hero)
	if unit == nil or target == nil or combat.is_unit_busy(unit) then return end
	if is_clone and ctx.now < ST.reunion_until then return end

	if not is_clone and NPC.HasModifier(unit, K.MOD_EMPOWER) then
		combat.use_items(unit, target, ctx, hcfg, {
			magic_hero = false,
			use_eblade = true,
			stagger_cc = true,
			allow_mom = false,
			id = "x6_aw_emp_it",
		})
		return
	end

	local now = ctx.now
	local ux, uy, uz = Entity.GetAbsOriginXYZ(unit)
	local tx, ty, tz = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local mana = NPC.GetMana(unit) or 0
	local bonus = NPC.GetCastRangeBonus(unit) or 0
	local hull = (NPC.GetHullRadius(unit) or 24) + (NPC.GetHullRadius(target) or 24)
	local can_spell = combat.can_cast_spells(unit)

	if not is_clone and can_spell then
		if combat.is_ability_enabled(hcfg, K.R) and ST.clone == nil then
			local ab_r = NPC.GetAbility(unit, K.R)
			if combat.ability_ready(unit, ab_r, mana) and not combat.is_guarded(unit, ab_r, now) and dist <= (hcfg.range or 1400) then
				local r_rng = combat.cast_range(ab_r, 700) + bonus
				local smode = hcfg.clone_spawn_mode or 1
				local r_pos
				if smode == 0 then
					local dx, dy = tx - ux, ty - uy
					local d = math.max(1, math.sqrt(dx * dx + dy * dy))
					r_pos = Vector(ux + dx / d * 120, uy + dy / d * 120, uz)
				elseif smode == 2 then
					local cur = Input.GetWorldCursorPos()
					if cur ~= nil then
						r_pos = combat.clamp_pos(ux, uy, uz, cur.x, cur.y, cur.z, r_rng)
					else
						r_pos = combat.offset_pos(ux, uy, uz, tx, ty, tz, 280, r_rng)
					end
				else
					r_pos = combat.offset_pos(ux, uy, uz, tx, ty, tz, 280, r_rng)
				end
				local cp = Ability.GetCastPoint(ab_r, true) or 0.15
				if orders.cast_position(unit, ab_r, r_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_aw_r") then
					combat.guard_cast(unit, ab_r, now, 0.30)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.R_LEG) and ST.clone ~= nil and combat.unit_dist(unit, ST.clone) <= 1800 then
			local ab_rl = NPC.GetAbility(unit, K.R_LEG)
			if combat.ability_ready(unit, ab_rl, mana) and not combat.is_guarded(unit, ab_rl, now) then
				if orders.cast_no_target(unit, ab_rl, orders.PRIO.COMBO, 0.06, 0.08, false, "x6_aw_rl") then
					combat.guard_cast(unit, ab_rl, now, 0.30)
					return
				end
			end
		end
	end

	if combat.use_items(unit, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = true,
		stagger_cc = true,
		allow_mom = false,
		is_clone = is_clone,
		id = is_clone and "x6_awc_it" or "x6_aw_it",
	}) then
		return
	end

	if combat.is_winding_up(unit, now) then return end

	local app_range = 0
	if can_spell then
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		if combat.is_ability_enabled(hcfg, K.Q, is_clone) then
			local ab_q = NPC.GetAbility(unit, K.Q)
			if combat.ability_ready(unit, ab_q, mana) and not combat.is_guarded(unit, ab_q, now) then
				local q_beh = Ability.GetBehavior(ab_q, false) or 0
				local q_rng = combat.cast_range(ab_q, 600) + bonus + hull
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				if (q_beh & K.AB_POINT) ~= 0 or combat.has_talent(main_hero, "modifier_arc_warden_flux_7") or combat.has_talent(unit, "modifier_arc_warden_flux_7") then
					local q_mode = hcfg.flux_leg_mode or 0
					local want_self = (q_mode == 2) or (q_mode == 0 and dist <= 450)
					if want_self and not NPC.HasModifier(unit, K.MOD_FLUX_LEG) then
						if dist <= 750 and orders.cast_target(unit, ab_q, unit, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_q") then
							combat.guard_cast(unit, ab_q, now, 0.25)
							return
						end
					elseif not bkb_on and dist <= q_rng + 200 then
						local pred = combat.predict_pos(target, cp + (ctx.ping or 0))
						local q_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
						if orders.cast_position(unit, ab_q, q_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_q") then
							combat.guard_cast(unit, ab_q, now, 0.25)
							return
						end
					end
				elseif not bkb_on and not untargetable and not has_reflect and block_rem <= 0 then
					if dist <= q_rng then
						if linken_ready and hcfg.break_linken then
							if combat.try_break_linken(unit, target, ctx, hcfg, ab_q) then return end
						elseif not linken_ready then
							local turn = NPC.GetTimeToFace(unit, target) or 0
							if orders.cast_target(unit, ab_q, target, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_q") then
								combat.guard_cast(unit, ab_q, now, 0.25)
								return
							end
						end
					elseif dist <= q_rng + 300 and not linken_ready then
						app_range = q_rng
					end
				end
			end
		end

		local w_mod = NPC.GetModifier(unit, K.MOD_FIELD)
		local has_w7 = combat.has_talent(unit, K.MOD_TAL_W7)
		local atk_r = (NPC.GetAttackRange(unit) or 625) + (NPC.GetAttackRangeBonus(unit) or 0)
		local can_atk_now = dist <= atk_r + hull
			and not NPC.HasState(unit, K.MOD_DISARMED)
			and not combat.is_ethereal(target)

		if combat.is_ability_enabled(hcfg, K.W, is_clone) and (has_w7 or w_mod == nil) and can_atk_now then
			local ab_w = NPC.GetAbility(unit, K.W)
			if combat.ability_ready(unit, ab_w, mana) and not combat.is_guarded(unit, ab_w, now) then
				local beh = Ability.GetBehavior(ab_w, false) or 0
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				if (beh & K.AB_NO_TARGET) ~= 0 then
					if orders.cast_no_target(unit, ab_w, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_w") then
						combat.guard_cast(unit, ab_w, now, 0.25)
						return
					end
				else
					if orders.cast_position(unit, ab_w, Vector(ux, uy, uz), orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_w") then
						combat.guard_cast(unit, ab_w, now, 0.25)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.W_LEG, is_clone) then
			local ab_wl = NPC.GetAbility(unit, K.W_LEG)
			if combat.ability_ready(unit, ab_wl, mana) and not combat.is_guarded(unit, ab_wl, now) then
				local rem = w_mod ~= nil and ((Modifier.GetDieTime(w_mod) or 0) - now) or 0
				local hp_pct = ((Entity.GetHealth(unit) or 1) / math.max(1, Entity.GetMaxHealth(unit) or 1)) * 100
				if dist < 320 or hp_pct < 40 or (w_mod ~= nil and rem < 1.2) or dist <= atk_r + hull + 180 then
					local wl_beh = Ability.GetBehavior(ab_wl, false) or 0
					if (wl_beh & K.AB_POINT) ~= 0 then
						if not NPC.HasState(unit, K.MOD_ROOTED) then
							local w4_rng = combat.cast_range(ab_wl, 0) + bonus
							if w4_rng < 150 then w4_rng = 450 + bonus end
							local k_pos
							if dist < 320 then
								local dx, dy = ux - tx, uy - ty
								local d = math.max(1, math.sqrt(dx * dx + dy * dy))
								local step = math.min(w4_rng, math.max(250, atk_r * 0.80 - dist))
								k_pos = Vector(ux + dx / d * step, uy + dy / d * step, uz)
							elseif dist > atk_r * 0.95 then
								k_pos = combat.offset_pos(ux, uy, uz, tx, ty, tz, atk_r * 0.78, w4_rng)
							else
								local dx, dy = tx - ux, ty - uy
								local d = math.max(1, math.sqrt(dx * dx + dy * dy))
								local step = math.min(220, w4_rng)
								k_pos = Vector(ux - dy / d * step, uy + dx / d * step, uz)
							end
							if orders.cast_position(unit, ab_wl, k_pos, orders.PRIO.COMBO, 0.04, 0.06, false, "x6_aw_wl") then
								combat.guard_cast(unit, ab_wl, now, 0.25)
								return
							end
						end
					else
						if orders.cast_no_target(unit, ab_wl, orders.PRIO.COMBO, 0.04, 0.06, false, "x6_aw_wl") then
							combat.guard_cast(unit, ab_wl, now, 0.25)
							return
						end
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.E_LEG, is_clone) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready then
			local ab_cas = NPC.GetAbility(unit, K.E_LEG)
			if combat.ability_ready(unit, ab_cas, mana) and not combat.is_guarded(unit, ab_cas, now) then
				local owner = main_hero or unit
				local m_st = NPC.GetModifier(owner, K.MOD_CASCADE)
				local stacks = m_st and (Modifier.GetStackCount(m_st) or 0) or 0
				local c_rng = combat.cast_range(ab_cas, 1000) + bonus + hull
				if stacks >= (hcfg.cascade_min_stacks or 6) and dist <= c_rng then
					local cp = Ability.GetCastPoint(ab_cas, true) or 0.3
					if orders.cast_target(unit, ab_cas, target, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.15, 0.10, false, "x6_aw_cas") then
						combat.guard_cast(unit, ab_cas, now, 0.25)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.E, is_clone) and not bkb_on then
			local ab_e = NPC.GetAbility(unit, K.E)
			if combat.ability_ready(unit, ab_e, mana) and not combat.is_guarded(unit, ab_e, now) then
				local e_rng = combat.cast_range(ab_e, 2000) + bonus
				if dist <= e_rng then
					local act_delay = combat.special(ab_e, "base_activation_delay", 1.5)
					local cp = Ability.GetCastPoint(ab_e, true) or 0.3
					local lead = combat.is_disabled(target) and 0.10 or math.min(1.10, cp + act_delay * 0.65)
					local pred = combat.predict_pos(target, lead)
					local e_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, e_rng)
					if orders.cast_position(unit, ab_e, e_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_e") then
						combat.guard_cast(unit, ab_e, now, 0.22)
						return
					end
				end
			end
		end
	end

	local use_orb = is_clone and (hcfg.clone_orbwalk == true) or (not is_clone and (hcfg.orbwalk == true))
	orb_opts.is_clone = is_clone
	orb_opts.orbwalk = use_orb
	orb_opts.approach_range = use_orb and app_range or 0
	combat.orbwalk(unit, target, ctx, hcfg, orb_opts)
end

local function pick_cursor_banish(unit, target, ctx, hcfg, range, t_mode, lock_key)
	local locked = lock_key and combat.get_locked_target(lock_key) or nil
	if locked ~= nil and Entity.IsAlive(locked) and not Entity.IsDormant(locked) then
		local rem = combat.banish_remaining(locked, ctx.now)
		if rem > 0.05 and combat.unit_dist(unit, locked) <= (range or 1400) + 150 then
			combat.predict_banish_pos(locked, 0, ctx.now)
			return locked, rem
		end
	end
	if target ~= nil then return nil, 0 end
	return combat.find_banished_enemy(unit, ctx, range, hcfg)
end

local function run_unit_banished(unit, is_clone, b_tgt, b_rem, ctx, hcfg, main_hero)
	if unit == nil or b_tgt == nil or b_rem <= 0.05 or combat.is_unit_busy(unit) then return end
	if is_clone and ctx.now < ST.reunion_until then return end

	local now = ctx.now
	local is_ww = combat.is_wind_waker(b_tgt)
	combat.predict_banish_pos(b_tgt, 0, now)
	local ux, uy, uz = Entity.GetAbsOriginXYZ(unit)
	local bx, by, bz = Entity.GetAbsOriginXYZ(b_tgt)
	local dist = combat.dist2d(ux, uy, bx, by)
	local mana = NPC.GetMana(unit) or 0
	local bonus = NPC.GetCastRangeBonus(unit) or 0
	local hull = (NPC.GetHullRadius(unit) or 24) + (NPC.GetHullRadius(b_tgt) or 24)
	local can_spell = combat.can_cast_spells(unit)
	local bkb_on = combat.is_bkb(b_tgt)
	local atk_r = (NPC.GetAttackRange(unit) or 625) + (NPC.GetAttackRangeBonus(unit) or 0)

	if can_spell then
		if not is_clone then
			if combat.is_ability_enabled(hcfg, K.R) and ST.clone == nil then
				local ab_r = NPC.GetAbility(unit, K.R)
				if combat.ability_ready(unit, ab_r, mana) and not combat.is_guarded(unit, ab_r, now) and dist <= (hcfg.range or 1400) then
					local r_rng = combat.cast_range(ab_r, 700) + bonus
					local land = combat.predict_banish_pos(b_tgt, math.min(b_rem, 0.6), now)
					local smode = hcfg.clone_spawn_mode or 1
					local r_pos
					if smode == 0 then
						local dx, dy = land.x - ux, land.y - uy
						local d = math.max(1, math.sqrt(dx * dx + dy * dy))
						r_pos = Vector(ux + dx / d * 120, uy + dy / d * 120, uz)
					elseif smode == 2 then
						local cur = Input.GetWorldCursorPos()
						if cur ~= nil then
							r_pos = combat.clamp_pos(ux, uy, uz, cur.x, cur.y, cur.z, r_rng)
						else
							r_pos = combat.offset_pos(ux, uy, uz, land.x, land.y, land.z, 280, r_rng)
						end
					else
						r_pos = combat.offset_pos(ux, uy, uz, land.x, land.y, land.z, 280, r_rng)
					end
					local cp = Ability.GetCastPoint(ab_r, true) or 0.15
					if orders.cast_position(unit, ab_r, r_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_aw_r") then
						combat.guard_cast(unit, ab_r, now, 0.30)
						return
					end
				end
			end

			if combat.is_ability_enabled(hcfg, K.R_LEG) and ST.clone ~= nil and b_rem <= 1.2 and combat.unit_dist(unit, ST.clone) <= 1800 then
				local ab_rl = NPC.GetAbility(unit, K.R_LEG)
				if combat.ability_ready(unit, ab_rl, mana) and not combat.is_guarded(unit, ab_rl, now) then
					if orders.cast_no_target(unit, ab_rl, orders.PRIO.COMBO, 0.06, 0.08, false, "x6_aw_rl") then
						combat.guard_cast(unit, ab_rl, now, 0.30)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.E, is_clone) and not bkb_on then
			local ab_e = NPC.GetAbility(unit, K.E)
			if combat.ability_ready(unit, ab_e, mana) and not combat.is_guarded(unit, ab_e, now) then
				local e_rng = combat.cast_range(ab_e, 2000) + bonus
				if dist <= e_rng then
					local act_delay = combat.special(ab_e, "base_activation_delay", 1.5)
					local cp = Ability.GetCastPoint(ab_e, true) or 0.3
					local total_d = cp + act_delay + (ctx.ping or 0)
					if (is_ww and b_rem <= total_d + 0.15) or (not is_ww and b_rem <= total_d + 0.85) then
						local e_tgt_pos = is_ww and combat.predict_banish_pos(b_tgt, math.min(b_rem, 0.85), now) or Vector(bx, by, bz)
						local e_pos = combat.clamp_pos(ux, uy, uz, e_tgt_pos.x, e_tgt_pos.y, e_tgt_pos.z, e_rng)
						if orders.cast_position(unit, ab_e, e_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_eb") then
							combat.guard_cast(unit, ab_e, now, math.max(0.35, math.min(b_rem, 1.5)))
							return
						end
					end
				end
			end
		end

		local w_mod = NPC.GetModifier(unit, K.MOD_FIELD)
		local has_w7 = combat.has_talent(unit, K.MOD_TAL_W7)
		if combat.is_ability_enabled(hcfg, K.W, is_clone) and (has_w7 or w_mod == nil) and b_rem <= 1.0
			and dist <= atk_r + hull + 150 and not NPC.HasState(unit, K.MOD_DISARMED) then
			local ab_w = NPC.GetAbility(unit, K.W)
			if combat.ability_ready(unit, ab_w, mana) and not combat.is_guarded(unit, ab_w, now) then
				local beh = Ability.GetBehavior(ab_w, false) or 0
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				if (beh & K.AB_NO_TARGET) ~= 0 then
					if orders.cast_no_target(unit, ab_w, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_wb") then
						combat.guard_cast(unit, ab_w, now, 0.35)
						return
					end
				else
					if orders.cast_position(unit, ab_w, Vector(ux, uy, uz), orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_wb") then
						combat.guard_cast(unit, ab_w, now, 0.35)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q, is_clone) then
			local ab_q = NPC.GetAbility(unit, K.Q)
			if combat.ability_ready(unit, ab_q, mana) and not combat.is_guarded(unit, ab_q, now) then
				local q_beh = Ability.GetBehavior(ab_q, false) or 0
				if (q_beh & K.AB_POINT) ~= 0 or combat.has_talent(main_hero, "modifier_arc_warden_flux_7") or combat.has_talent(unit, "modifier_arc_warden_flux_7") then
					local q_rng = combat.cast_range(ab_q, 600) + bonus + hull
					local cp = Ability.GetCastPoint(ab_q, true) or 0.3
					local q_mode = hcfg.flux_leg_mode or 0
					local want_self = (q_mode == 2) or (q_mode == 0 and dist <= 450)
					if want_self and not NPC.HasModifier(unit, K.MOD_FLUX_LEG) and b_rem <= 1.2 and dist <= 750 then
						if orders.cast_target(unit, ab_q, unit, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_qb") then
							combat.guard_cast(unit, ab_q, now, 0.30)
							return
						end
					elseif not bkb_on and b_rem <= cp + (ctx.ping or 0) + 0.08 and dist <= q_rng + 200 then
						local pred = combat.predict_banish_pos(b_tgt, b_rem, now)
						local q_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
						if orders.cast_position(unit, ab_q, q_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_aw_qb") then
							combat.guard_cast(unit, ab_q, now, 0.30)
							return
						end
					end
				end
			end
		end
	end

	local fpos = combat.predict_banish_pos(b_tgt, math.min(b_rem, 0.5), now)
	local fdist = combat.dist2d(ux, uy, fpos.x, fpos.y)
	if fdist > atk_r + hull + 40 then
		local stand_pos = combat.offset_pos(ux, uy, uz, fpos.x, fpos.y, fpos.z, math.max(280, atk_r - 60), 0)
		orders.move(unit, stand_pos, orders.PRIO.COMBO, 0.06, 0.14, false, "x6_aw_bchase")
	end
end

function M.on_update(ctx)
	local hcfg = cfg.v.heroes.arc_warden
	if not hcfg.enabled or not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		if ST.clone ~= nil or ST.target ~= nil or ST.clone_target ~= nil then M.on_deactivate() end
		aw_farm.sync_clone(nil, ctx.now)
		return
	end

	local me = ctx.me
	local use_clone = hcfg.use_clone == true
	if not use_clone and ST.clone_target ~= nil then
		ST.clone_target = nil
		combat.release_target("aw_clone")
	end
	aw_farm.poll_toggle(hcfg)
	local farm_active = aw_farm.is_active(hcfg)
	local main_down = combat.is_key_down(hcfg)
	local clone_only_down = use_clone and combat.key_down(hcfg.clone_key_code, hcfg.clone_key_code_alt)
	local want_hud = cfg.v.overlay.enabled and cfg.v.overlay.farm_hud
	local clone = (use_clone and (main_down or clone_only_down or (hcfg.clone_cast_mode == 0) or farm_active or want_hud)) and find_clone(me, ctx) or nil
	farm_core.set_clone(clone)
	aw_farm.sync_clone(farm_active and clone or nil, ctx.now)

	if main_down or clone_only_down then
		combat.mark_combo_active(ctx.now)
		if clone ~= nil then
			aw_farm.on_combo_active(hcfg)
		end
	end

	if main_down then
		local target = combat.acquire_target(me, ctx, hcfg, "aw")
		local b_tgt, b_rem = pick_cursor_banish(me, target, ctx, hcfg, hcfg.range or 1400, hcfg.target_mode or 0, "aw")
		if b_tgt ~= nil then
			ST.target = b_tgt
			run_unit_banished(me, false, b_tgt, b_rem, ctx, hcfg, me)
			if hcfg.use_clone and clone ~= nil then
				ST.clone_target = b_tgt
				if not try_reunion(clone, me, b_tgt, ctx, hcfg) then
					run_unit_banished(clone, true, b_tgt, b_rem, ctx, hcfg, me)
				end
			else
				ST.clone_target = nil
				combat.release_target("aw_clone")
			end
			return
		end
		ST.target = target
		if target ~= nil then
			run_unit(me, false, target, ctx, hcfg, me)
			if hcfg.use_clone and clone ~= nil then
				ST.clone_target = target
				if not try_reunion(clone, me, target, ctx, hcfg) then
					run_unit(clone, true, target, ctx, hcfg, me)
				end
			else
				ST.clone_target = nil
				combat.release_target("aw_clone")
			end
			combat.micro_illusions(me, target, ctx)
			return
		end
		if hcfg.use_clone and clone ~= nil then
			local c_tgt = acquire_clone_target(clone, ctx, hcfg)
			local cb_tgt, cb_rem = pick_cursor_banish(clone, c_tgt, ctx, hcfg, hcfg.clone_range or 1400, hcfg.clone_target_mode or 0, "aw_clone")
			if cb_tgt ~= nil then
				ST.clone_target = cb_tgt
				run_unit_banished(clone, true, cb_tgt, cb_rem, ctx, hcfg, me)
				return
			end
			ST.clone_target = c_tgt
			if c_tgt ~= nil then
				run_unit(clone, true, c_tgt, ctx, hcfg, me)
				combat.micro_illusions(me, c_tgt, ctx)
			end
		else
			ST.clone_target = nil
			combat.release_target("aw_clone")
		end
		return
	end

	if ST.target ~= nil then
		combat.release_target("aw")
		ST.target = nil
	end

	if clone_only_down then
		if clone ~= nil then
			local c_tgt = acquire_clone_target(clone, ctx, hcfg)
			local cb_tgt, cb_rem = pick_cursor_banish(clone, c_tgt, ctx, hcfg, hcfg.clone_range or 1400, hcfg.clone_target_mode or 0, "aw_clone")
			if cb_tgt ~= nil then
				ST.clone_target = cb_tgt
				if not try_reunion(clone, me, cb_tgt, ctx, hcfg) then run_unit_banished(clone, true, cb_tgt, cb_rem, ctx, hcfg, me) end
				return
			end
			if c_tgt == nil and hcfg.clone_reunion then
				local main_target = combat.acquire_target(me, ctx, hcfg, "aw")
				if main_target ~= nil and try_reunion(clone, me, main_target, ctx, hcfg) then return end
			end
			ST.clone_target = c_tgt
			if c_tgt ~= nil then
				if not try_reunion(clone, me, c_tgt, ctx, hcfg) then run_unit(clone, true, c_tgt, ctx, hcfg, me) end
				combat.micro_illusions(me, c_tgt, ctx)
			end
		else
			ST.clone_target = nil
		end
		return
	end

	if farm_active and clone ~= nil then
		local enemy = aw_farm.fight_target(clone, ctx, hcfg)
		if enemy ~= nil then
			ST.clone_target = enemy
			if NPC.IsVisible(enemy) and not orders.has_pending(clone) and not NPC.IsChannellingAbility(clone) then
				run_unit(clone, true, enemy, ctx, hcfg, me)
				combat.micro_illusions(clone, enemy, ctx)
			end
			return
		end
		ST.clone_target = nil
		aw_farm.tick(me, clone, ctx, hcfg)
		return
	end

	if use_clone and hcfg.clone_cast_mode == 0 and clone ~= nil then
		local c_tgt = acquire_clone_target(clone, ctx, hcfg)
		local cb_tgt, cb_rem = pick_cursor_banish(clone, c_tgt, ctx, hcfg, hcfg.clone_range or 1400, hcfg.clone_target_mode or 0)
		if cb_tgt ~= nil then
			ST.clone_target = cb_tgt
			aw_farm.on_combo_active(hcfg)
			run_unit_banished(clone, true, cb_tgt, cb_rem, ctx, hcfg, me)
			return
		end
		ST.clone_target = c_tgt
		if c_tgt ~= nil then
			aw_farm.on_combo_active(hcfg)
			run_unit(clone, true, c_tgt, ctx, hcfg, me)
			return
		end
	else
		ST.clone_target = nil
		combat.release_target("aw_clone")
	end
end

function M.on_projectile(data)
	if ST.clone ~= nil then
		aw_farm.on_projectile(ST.clone, data, ctx_mod.now)
	end
end

function M.on_clone_hurt(data)
	if ST.clone ~= nil then
		aw_farm.on_clone_hurt(ST.clone, data, ctx_mod.now)
	end
end

function M.on_order(data)
	if not cfg.v.heroes.arc_warden.enabled or not cfg.v.heroes.arc_warden.use_clone or ST.clone == nil or data == nil or data.npc ~= ST.clone then return true end
	if data.identifier ~= nil and data.identifier ~= "" then return true end
	aw_farm.on_manual_order(ctx_mod.now)
	return true
end

function M.on_draw(ctx)
	if not ctx.in_game then return end
	local hcfg = cfg.v.heroes.arc_warden
	if not hcfg.enabled then return end
	local draw_main = hcfg.draw_target and ST.target ~= nil
	local draw_clone = hcfg.use_clone and hcfg.clone_draw_target and ST.clone_target ~= nil and ST.clone ~= nil
		and Entity.IsEntity(ST.clone) and Entity.IsAlive(ST.clone)
	local shared = draw_main and draw_clone and ST.target == ST.clone_target
	if draw_main then
		combat.draw_target(ctx.me, ST.target, hcfg, "Arc", true, shared and ST.clone or nil)
	end
	if draw_clone and not shared then
		combat.draw_target(ST.clone, ST.clone_target, hcfg, "Clone", true)
	end
end

function M.on_deactivate()
	combat.release_target("aw")
	combat.release_target("aw_clone")
	ST.target = nil
	ST.clone_target = nil
	ST.clone = nil
	ST.next_clone_scan = 0
	ST.reunion_until = 0
	farm_core.set_clone(nil)
	aw_farm.reset()
end

function M.on_game_end()
	M.on_deactivate()
end

return M
