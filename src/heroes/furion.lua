local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local orders = use("core.orders")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "furion_sprout_custom",
	Q_LEG = "furion_sprout_custom_legendary",
	W = "furion_teleportation_custom",
	E = "furion_force_of_nature_custom",
	INNATE = "furion_innate_custom",
	R = "furion_blooming_flare_custom",
	SCEPTER = "furion_wrath_of_nature_custom",
	MOD_E_LEG = "modifier_furion_force_of_nature_custom_legendary",
	MOD_INNATE_DMG = "modifier_furion_innate_custom_damage",
	MOD_TP_LEG = "modifier_furion_teleportation_custom_legendary",
	MOD_TAL_W7 = "modifier_furion_teleport_7",
	MOD_TAL_H6 = "modifier_furion_hero_6",
	MOD_TREANT_AUTO = "modifier_furion_force_of_nature_custom_treant_auto",
	TREE_EYE_NAME = "npc_dota_treant_eyes_custom",
	TREANT_NAME = "npc_dota_furion_treant_custom",
	AB_NO_TARGET = Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_NO_TARGET,
	MOD_ROOTED = Enum.ModifierState.MODIFIER_STATE_ROOTED,
}

local ST = {
	target = nil,
	next_treant_t = 0,
	next_swap_t = 0,
	e7_stacks = 0,
	e7_mod_t = 0,
}

local function can_use_pair_ab(ab, mana)
	if ab == nil or Ability.GetLevel(ab) <= 0 then return false end
	if not Ability.IsReady(ab) or not Ability.IsActivated(ab) then return false end
	return Ability.IsCastable(ab, mana)
end

local function collect_eye_positions(me)
	local eyes = {}
	local n = 0
	local npcs = NPCs.GetAll()
	for i = 1, #npcs do
		local u = npcs[i]
		if u ~= nil and Entity.IsAlive(u) and Entity.IsSameTeam(u, me) and NPC.GetUnitName(u) == K.TREE_EYE_NAME then
			local x, y = Entity.GetAbsOriginXYZ(u)
			n = n + 1
			eyes[n] = { x = x, y = y }
		end
	end
	return eyes
end

local function near_any_eye(px, py, eyes, min_dist)
	for i = 1, #eyes do
		local e = eyes[i]
		if combat.dist2d(px, py, e.x, e.y) < min_dist then
			return true
		end
	end
	return false
end

local function find_innate_tree(me, ab_inn, bonus, eyes)
	local hero_pos = Entity.GetAbsOrigin(me)
	local inn_rng = combat.cast_range(ab_inn, 800) + bonus
	local trees = Trees.InRadius(hero_pos, inn_rng, true)
	local best_tr, best_d = nil, 99999
	for i = 1, #trees do
		local tr = trees[i]
		if tr ~= nil and Tree.IsActive(tr) then
			local p = Entity.GetAbsOrigin(tr)
			if not near_any_eye(p.x, p.y, eyes, 60) then
				local d = combat.dist2d(hero_pos.x, hero_pos.y, p.x, p.y)
				if d < best_d then
					best_d = d
					best_tr = tr
				end
			end
		end
	end
	return best_tr
end

local function find_treant_point(me, target, eyes)
	local hero_pos = Entity.GetAbsOrigin(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local trees = Trees.InRadius(hero_pos, 750, true)
	local best_pos, best_d = nil, 99999
	for i = 1, #trees do
		local tr = trees[i]
		if tr ~= nil and Tree.IsActive(tr) then
			local p = Entity.GetAbsOrigin(tr)
			if not near_any_eye(p.x, p.y, eyes, 320) then
				local d_tgt = combat.dist2d(p.x, p.y, tx, ty)
				if d_tgt > 220 and d_tgt < best_d then
					best_d = d_tgt
					best_pos = p
				end
			end
		end
	end
	if best_pos ~= nil then return best_pos end

	if combat.is_disabled(target) then
		local t_pos = Entity.GetAbsOrigin(target)
		local temp = TempTrees.InRadius(t_pos, 320)
		for i = 1, #temp do
			local tr = temp[i]
			if tr ~= nil then
				local p = Entity.GetAbsOrigin(tr)
				if not near_any_eye(p.x, p.y, eyes, 320) then
					return p
				end
			end
		end
	end
	return nil
end

local function collect_treants(me, player)
	local out = {}
	local n = 0
	local npcs = NPCs.GetAll()
	for i = 1, #npcs do
		local u = npcs[i]
		if u ~= nil and u ~= me and Entity.IsAlive(u) and Entity.IsSameTeam(u, me)
			and NPC.GetUnitName(u) == K.TREANT_NAME and not NPC.HasModifier(u, K.MOD_TREANT_AUTO) then
			local owner = Entity.GetOwner(u)
			if owner == me or owner == player then
				n = n + 1
				out[n] = u
			end
		end
	end
	return out, n
end

function M.on_projectile(data)
	if data == nil or data.isAttack ~= true then return end
	local me = ctx_mod.me
	if me == nil or data.source ~= me then return end
	local tgt = data.target
	if tgt == nil or not Entity.IsHero(tgt) or Entity.IsSameTeam(tgt, me) then return end
	if NPC.HasModifier(me, K.MOD_E_LEG) then
		ST.e7_stacks = math.min(12, ST.e7_stacks + 1)
	end
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.e7_stacks = 0
		ST.e7_mod_t = 0
		return
	end

	local me = ctx.me
	local hcfg = cfg.v.heroes.furion

	local m_e7 = NPC.GetModifier(me, K.MOD_E_LEG)
	if m_e7 == nil then
		ST.e7_stacks = 0
		ST.e7_mod_t = 0
	else
		local ct = Modifier.GetCreationTime(m_e7) or 0
		if ct ~= ST.e7_mod_t then
			ST.e7_mod_t = ct
			ST.e7_stacks = 0
		end
		if hcfg.enabled and ST.e7_stacks >= 1 and combat.is_ability_enabled(hcfg, K.E)
			and combat.can_cast_spells(me) and not combat.is_unit_busy(me) then
			local ab_e = NPC.GetAbility(me, K.E)
			local mana = NPC.GetMana(me) or 0
			if ab_e ~= nil and ((Ability.GetBehavior(ab_e, false) or 0) & K.AB_NO_TARGET) ~= 0
				and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, ctx.now) then
				local rem = (Modifier.GetDieTime(m_e7) or 0) - ctx.now
				if ST.e7_stacks >= 12 or (rem > 0 and rem <= 1.1) then
					local cp = Ability.GetCastPoint(ab_e, true) or 0.3
					if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_e7_auto") then
						combat.guard_cast(me, ab_e, ctx.now, 0.35)
						return
					end
				end
			end
		end
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("np")
			ST.target = nil
		end
		if hcfg.enabled and ctx.now >= ST.next_treant_t then
			local want_farm = hcfg.treant_farm
			local want_hud = cfg.v.overlay.enabled and cfg.v.overlay.farm_hud
			if want_farm or want_hud then
				ST.next_treant_t = ctx.now + 0.22
				local list, n = collect_treants(me, ctx.me_player)
				if want_farm and n > 0 then
					farm_core.run_summons(me, list, ctx, {
						key = "np_treants",
						mode = hcfg.treant_farm_mode or 0,
						max_dist = hcfg.treant_farm_range or 3500,
						tiers = hcfg.treant_farm_tiers,
						dodge_stomp = true,
						pull_low_hp = false,
					})
				elseif want_hud then
					farm_core.update_idle_summary("np_treants", list, ctx.now, hcfg.treant_farm_mode or 0)
				end
			end
		end
		return
	end

	combat.mark_combo_active(ctx.now)
	local target = combat.acquire_target(me, ctx, hcfg, "np")
	ST.target = target
	if ctx.now >= ST.next_treant_t and ctx.me_player ~= nil then
		ST.next_treant_t = ctx.now + 0.22
		local list, n = collect_treants(me, ctx.me_player)
		farm_core.on_combo_active("np_treants", list, ctx.now)
		if target ~= nil and hcfg.micro_treants then
			for i = 1, n do
				orders.attack(ctx.me_player, list[i], target, orders.PRIO.COMBO, 0.12, 0.20, false, "x6_np_tr")
			end
		end
	end
	if target == nil then return end

	if combat.is_unit_busy(me) then return end

	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
	local tx, ty, tz = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
	local atk_r = (NPC.GetAttackRange(me) or 620) + (NPC.GetAttackRangeBonus(me) or 0)
	local can_spell = combat.can_cast_spells(me)

	local has_w7 = combat.has_talent(me, K.MOD_TAL_W7)
	if can_spell and combat.is_ability_enabled(hcfg, K.W) and not NPC.HasState(me, K.MOD_ROOTED) and not NPC.HasModifier(me, K.MOD_TP_LEG) then
		local ab_w = NPC.GetAbility(me, K.W)
		if combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, ctx.now) then
			local fast_r = combat.cast_range(ab_w, 0) + bonus
			if fast_r < 300 then fast_r = 800 + bonus end
			local max_tp = math.max(260, fast_r - 30)
			if has_w7 then
				local cur = Input.GetWorldCursorPos()
				if cur ~= nil then
					local tp_pos = combat.clamp_pos(ux, uy, uz, cur.x, cur.y, cur.z, math.max(260, fast_r - 20))
					if combat.dist2d(ux, uy, tp_pos.x, tp_pos.y) >= 120 then
						local cp = Ability.GetCastPoint(ab_w, true) or 0.8
						if orders.cast_position(me, ab_w, tp_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.05, 0.10, false, "x6_np_tp") then
							combat.guard_cast(me, ab_w, ctx.now, 0.35)
							return
						end
					end
				end
			elseif hcfg.use_tp and dist > atk_r + hull + 220 and dist <= fast_r then
				local tp_pos = combat.offset_pos(ux, uy, uz, tx, ty, tz, 300, max_tp)
				local cp = Ability.GetCastPoint(ab_w, true) or 0.8
				if orders.cast_position(me, ab_w, tp_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.05, 0.10, false, "x6_np_tp") then
					combat.guard_cast(me, ab_w, ctx.now, 0.35)
					return
				end
			end
		end
	end

	if combat.use_items(me, target, ctx, hcfg, { magic_hero = false }) then
		return
	end

	if can_spell then
		local bkb_on = combat.is_bkb(target)
		local eyes = collect_eye_positions(me)

		local ab_inn = NPC.GetAbility(me, K.INNATE)
		local ab_scp = NPC.GetAbility(me, K.SCEPTER)

		if combat.is_ability_enabled(hcfg, K.INNATE) and not NPC.HasModifier(me, K.MOD_INNATE_DMG) then
			if can_use_pair_ab(ab_inn, mana) and not combat.is_guarded(me, ab_inn, ctx.now) then
				local tr = find_innate_tree(me, ab_inn, bonus, eyes)
				if tr ~= nil then
					if Ability.IsHidden(ab_inn) and ab_scp ~= nil and not Ability.IsHidden(ab_scp) then
						if ctx.now >= ST.next_swap_t and orders.toggle_auto(me, ab_scp, orders.PRIO.COMBO, 0.12, 0.08, "x6_np_swap_inn") then
							ST.next_swap_t = ctx.now + 0.35
							return
						end
					elseif orders.cast_tree(ctx.me_player, me, ab_inn, tr, orders.PRIO.COMBO, 0.12, 0.10) then
						combat.guard_cast(me, ab_inn, ctx.now, 0.35)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on then
			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, ctx.now) then
				local q_rng = combat.cast_range(ab_q, 700) + bonus + hull
				if dist <= q_rng then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.25
					local pred = combat.predict_pos(target, cp + (ctx.ping or 0))
					local q_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, q_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_q") then
						combat.guard_cast(me, ab_q, ctx.now, 0.25)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on then
			local ab_ql = NPC.GetAbility(me, K.Q_LEG)
			if combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, ctx.now) then
				local ql_rng = combat.cast_range(ab_ql, 400) + bonus + hull
				if dist <= ql_rng + 260 then
					local cp = Ability.GetCastPoint(ab_ql, true) or 0.35
					local pred = combat.predict_pos(target, cp + (ctx.ping or 0))
					local ql_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, ql_rng)
					if orders.cast_position(me, ab_ql, ql_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_ql") then
						combat.guard_cast(me, ab_ql, ctx.now, 0.30)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.E) then
			local ab_e = NPC.GetAbility(me, K.E)
			if combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, ctx.now) then
				local beh = Ability.GetBehavior(ab_e, false) or 0
				local cp = Ability.GetCastPoint(ab_e, true) or 0.3
				if (beh & K.AB_NO_TARGET) ~= 0 then
					if m_e7 ~= nil then
						local rem = (Modifier.GetDieTime(m_e7) or 0) - ctx.now
						local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100
						if ST.e7_stacks >= 12 or (rem > 0 and rem <= 1.1) or (ST.e7_stacks >= 4 and tgt_hp_pct < 45) then
							if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_e") then
								combat.guard_cast(me, ab_e, ctx.now, 0.25)
								return
							end
						end
					end
				elseif combat.has_talent(me, K.MOD_TAL_H6) then
					local e_rng = combat.cast_range(ab_e, 750) + bonus
					if dist <= e_rng then
						local e_pos = combat.clamp_pos(ux, uy, uz, tx, ty, tz, e_rng)
						if orders.cast_position(me, ab_e, e_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_e") then
							combat.guard_cast(me, ab_e, ctx.now, 0.25)
							return
						end
					end
				else
					local tr_pos = find_treant_point(me, target, eyes)
					if tr_pos ~= nil then
						if orders.cast_position(me, ab_e, tr_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_e") then
							combat.guard_cast(me, ab_e, ctx.now, 0.25)
							return
						end
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on then
			local ab_r = NPC.GetAbility(me, K.R)
			if combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, ctx.now) then
				local r_rng = combat.cast_range(ab_r, 1200) + bonus
				if dist <= r_rng then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.15
					local turn = NPC.GetTimeToFace(me, target) or 0
					local delay = math.min(0.65, cp + turn + (ctx.ping or 0) + dist / 2300)
					local pred = combat.predict_pos(target, delay)
					local r_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
					if orders.cast_position(me, ab_r, r_pos, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_r") then
						combat.guard_cast(me, ab_r, ctx.now, 0.25)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.SCEPTER) and not bkb_on then
			if can_use_pair_ab(ab_scp, mana) and not combat.is_guarded(me, ab_scp, ctx.now) then
				if Ability.IsHidden(ab_scp) and ab_inn ~= nil and not Ability.IsHidden(ab_inn) then
					if ctx.now >= ST.next_swap_t and orders.toggle_auto(me, ab_inn, orders.PRIO.COMBO, 0.12, 0.08, "x6_np_swap_scp") then
						ST.next_swap_t = ctx.now + 0.35
						return
					end
				elseif not Ability.IsHidden(ab_scp) then
					local cp = Ability.GetCastPoint(ab_scp, true) or 0.3
					if orders.cast_position(me, ab_scp, Vector(tx, ty, tz), orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_np_scp") then
						combat.guard_cast(me, ab_scp, ctx.now, 0.30)
						return
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_order(data)
	if data ~= nil and data.identifier ~= nil and data.identifier ~= "" then return true end
	if data ~= nil and data.npc ~= nil and NPC.GetUnitName(data.npc) == K.TREANT_NAME then
		farm_core.pause_unit(data.npc, ctx_mod.now + 2.5)
	end
	return true
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.furion
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "NP")
end

function M.on_deactivate()
	combat.release_target("np")
	ST.target = nil
	ST.next_treant_t = 0
	ST.next_swap_t = 0
	ST.e7_stacks = 0
	ST.e7_mod_t = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
