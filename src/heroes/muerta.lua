local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "muerta_dead_shot_custom",
	W = "muerta_the_calling_custom",
	W_SHARD = "muerta_the_calling_custom_shard",
	R = "muerta_pierce_the_veil_custom",
	MOD_ULT = "modifier_muerta_pierce_the_veil_custom",
}

local ST = {
	target = nil,
}

local function find_ricochet(me, target, ctx, q_rng, ric_rng, q_spd, cp)
	local ux, uy = Entity.GetAbsOriginXYZ(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local ping = ctx.ping or 0
	local best, is_tree, best_dir, best_score = nil, false, nil, 99999
	local max_ric = math.max(400, ric_rng - 120)
	local disabled = combat.is_disabled(target)

	local function consider(obj, tree_flag)
		if tree_flag and not Tree.IsActive(obj) then return end
		local ox, oy = Entity.GetAbsOriginXYZ(obj)
		local d_ma = combat.dist2d(ux, uy, ox, oy)
		if d_ma < 40 or d_ma > q_rng - 25 then return end
		local d_at = combat.dist2d(ox, oy, tx, ty)
		if d_at < 60 or d_at > max_ric then return end
		local lead = disabled and 0.04 or math.min(0.42, ((d_ma + d_at) / q_spd + cp + ping) * 0.52)
		local pred = combat.predict_pos(target, lead)
		local pd_at = combat.dist2d(ox, oy, pred.x, pred.y)
		if pd_at < 50 or pd_at > max_ric then return end
		local score = d_ma + pd_at + (tree_flag and -40 or 0)
		if score < best_score then
			best_score = score
			best = obj
			is_tree = tree_flag
			best_dir = pred
		end
	end

	local trees = Entity.GetTreesInRadius(me, q_rng, true)
	if trees ~= nil then
		for i = 1, #trees do
			consider(trees[i], true)
		end
	end
	local ttrees = Entity.GetTempTreesInRadius(me, q_rng)
	if ttrees ~= nil then
		for i = 1, #ttrees do
			consider(ttrees[i], true)
		end
	end
	local units = NPCs.InRadius(Vector(ux, uy, 0), q_rng, ctx.me_team, Enum.TeamType.TEAM_ENEMY, false, true)
	for i = 1, #units do
		local u = units[i]
		if u ~= nil and u ~= me and u ~= target and Entity.IsAlive(u) and not Entity.IsDormant(u)
			and not NPC.IsWard(u) and not NPC.IsCourier(u) then
			-- Skip Linken/Mirror first target for ricochet (yadobivayu, ulib/muerta_shot.lua)
			if not Entity.IsHero(u) then
				consider(u, false)
			else
				local lr, br = combat.spell_defense(u, ctx.now)
				if not lr and br <= 0 then
					consider(u, false)
				end
			end
		end
	end
	return best, is_tree, best_dir
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.muerta
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("muerta")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0

	if can_spell and combat.is_ability_enabled(hcfg, K.W) then
		local ab_w = NPC.GetAbility(me, K.W)
		if combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 600) + bonus + 150
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, w_rng)
			if b_tgt ~= nil and b_rem <= 0.45 then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.1
				if orders.cast_position(me, ab_w, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mu_wb") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "muerta")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 450,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if not NPC.HasModifier(me, K.MOD_ULT) and hp_pct <= (hcfg.ult_hp or 100) and dist <= 850 then
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_mu_r") then
					combat.guard_cast(me, ab_r, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 600) + bonus + 150
			if dist <= w_rng then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.1
				local lead = combat.is_disabled(target) and 0.04 or 0.30
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
				if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mu_w") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end

		local ab_ws = NPC.GetAbility(me, K.W_SHARD)
		if combat.is_ability_enabled(hcfg, K.W_SHARD) and combat.ability_ready(me, ab_ws, mana) and not combat.is_guarded(me, ab_ws, now) then
			if dist <= 800 then
				if orders.cast_no_target(me, ab_ws, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_mu_ws") then
					combat.guard_cast(me, ab_ws, now, 0.35)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 1000) + bonus
			local ric_rng = combat.special(ab_q, "range", 1500)
			local q_spd = combat.special(ab_q, "speed", 2000)
			local cp = Ability.GetCastPoint(ab_q, true) or 0.15
			local anchor, is_tree, dir_pos = find_ricochet(me, target, ctx, q_rng, ric_rng, q_spd, cp)
			if anchor ~= nil and dir_pos ~= nil then
				local ok
				if is_tree then
					ok = orders.cast_vector_tree(ctx.me_player, me, ab_q, anchor, dir_pos, orders.PRIO.COMBO, cp + ping + 0.12, 0.10, false, "x6_mu_qt")
				else
					ok = orders.cast_vector_target(ctx.me_player, me, ab_q, anchor, dir_pos, orders.PRIO.COMBO, cp + ping + 0.12, 0.10, false, "x6_mu_qu")
				end
				if ok then
					combat.guard_cast(me, ab_q, now, 0.45)
					return
				end
			elseif not untargetable and not has_reflect and block_rem <= 0 and dist <= q_rng + hull then
				local dmg_est = combat.special(ab_q, "damage", 250) * (1 - (NPC.GetMagicalArmorValue(target) or 0.25))
				if (Entity.GetHealth(target) or 99999) <= dmg_est then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
					elseif not linken_ready then
						if orders.cast_vector_target(ctx.me_player, me, ab_q, target, Vector(ux, uy, uz), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_mu_q") then
							combat.guard_cast(me, ab_q, now, 0.35)
							return
						end
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.muerta
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Muerta")
end

function M.on_deactivate()
	combat.release_target("muerta")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
