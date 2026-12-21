local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "alchemist_acid_spray_custom",
	Q_RED = "alchemist_acid_spray_red_custom",
	Q_PURP = "alchemist_acid_spray_purple_custom",
	Q_MIX = "alchemist_acid_spray_mixing",
	W = "alchemist_unstable_concoction_custom",
	R = "alchemist_chemical_rage_custom",
	POT = "alchemist_enrage_potion",
	MOD_BREW = "modifier_alchemist_unstable_concoction_custom",
	MOD_RAGE = "modifier_alchemist_chemical_rage_custom",
}

local ACID_VARIANTS = { K.Q, K.Q_RED, K.Q_PURP }

local ST = {
	target = nil,
}

local function find_safe_throw_target(me, ctx, throw_rng)
	local best = nil
	local best_d = 99999
	local enemies = ctx.enemies
	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not combat.is_bkb(e) then
			local untarg = NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
				or NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
			if not untarg then
				local d = combat.unit_dist(me, e)
				if d <= throw_rng and d < best_d then
					local _, block_rem, has_reflect = combat.spell_defense(e, ctx.now)
					if not has_reflect and block_rem <= 0 then
						best_d = d
						best = e
					end
				end
			end
		end
	end
	if best ~= nil then return best end
	local creeps = NPCs.InRadius(Entity.GetAbsOrigin(me), throw_rng, ctx.me_team, Enum.TeamType.TEAM_ENEMY, false, true)
	for i = 1, #creeps do
		local c = creeps[i]
		if c ~= nil and c ~= me and not NPC.IsHero(c) and Entity.IsAlive(c) and not Entity.IsDormant(c) and not NPC.IsWard(c) and not NPC.IsStructure(c) then
			local d = combat.unit_dist(me, c)
			if d <= throw_rng and d < best_d then
				best_d = d
				best = c
			end
		end
	end
	return best
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.alchemist
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local ping = ctx.ping or 0
	local can_spell = combat.can_cast_spells(me)
	local brew_mod = NPC.GetModifier(me, K.MOD_BREW)
	local ab_w = NPC.GetAbility(me, K.W)

	if hcfg.enabled and hcfg.auto_throw_concoction and brew_mod ~= nil and ab_w ~= nil and can_spell
		and not combat.is_guarded(me, ab_w, now) then
		local rem = (Modifier.GetDieTime(brew_mod) or 0) - now
		if rem > 0 and rem <= 0.72 then
			local throw_rng = combat.cast_range(ab_w, 775) + bonus + 48
			local best_u = find_safe_throw_target(me, ctx, throw_rng)
			if best_u ~= nil then
				if orders.cast_target(me, ab_w, best_u, orders.PRIO.DODGE, 0.14 + ping, 0.08, false, "x6_al_wsafe") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("alch")
			ST.target = nil
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "alch")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 160,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not NPC.HasModifier(me, K.MOD_RAGE)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) and dist <= 900 then
			if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_al_r") then
				combat.guard_cast(me, ab_r, now, 0.35)
				return
			end
		end

		local ab_pot = NPC.GetAbility(me, K.POT)
		if combat.is_ability_enabled(hcfg, K.POT) and combat.ability_ready(me, ab_pot, mana)
			and not combat.is_guarded(me, ab_pot, now) and dist <= 850 then
			if orders.cast_no_target(me, ab_pot, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_al_pot") then
				combat.guard_cast(me, ab_pot, now, 0.35)
				return
			end
		end

		if ab_w ~= nil and combat.is_ability_enabled(hcfg, K.W) and not combat.is_guarded(me, ab_w, now) then
			if brew_mod ~= nil then
				local throw_rng = combat.cast_range(ab_w, 775) + bonus + hull
				if not bkb_on and not untargetable and not has_reflect and block_rem <= 0 and dist <= throw_rng then
					local rem = (Modifier.GetDieTime(brew_mod) or 0) - now
					if rem <= (hcfg.brew_throw_rem or 1.4) or dist >= (throw_rng - 110) then
						if linken_ready and hcfg.break_linken then
							if combat.try_break_linken(me, target, ctx, hcfg, ab_w) then return end
						elseif not linken_ready then
							if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, 0.14 + ping, 0.08, false, "x6_al_wt") then
								combat.guard_cast(me, ab_w, now, 0.35)
								return
							end
						end
					end
				end
			elseif not bkb_on and combat.ability_ready(me, ab_w, mana) and dist <= 950 then
				if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.10, false, "x6_al_wb") then
					combat.guard_cast(me, ab_w, now, 0.40)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.Q) then
			for i = 1, #ACID_VARIANTS do
				local ab_q = NPC.GetAbility(me, ACID_VARIANTS[i])
				if ab_q ~= nil and not Ability.IsHidden(ab_q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
					local q_rng = combat.cast_range(ab_q, 900) + bonus
					if dist <= q_rng + 150 then
						local cp = Ability.GetCastPoint(ab_q, true) or 0.1
						local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
						local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
						if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_al_q") then
							combat.guard_cast(me, ab_q, now, 0.35)
							return
						end
					end
					break
				end
			end
		end

		local ab_qm = NPC.GetAbility(me, K.Q_MIX)
		if combat.is_ability_enabled(hcfg, K.Q_MIX) and combat.ability_ready(me, ab_qm, mana)
			and not combat.is_guarded(me, ab_qm, now) and dist <= 800 then
			if orders.cast_no_target(me, ab_qm, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_al_qm") then
				combat.guard_cast(me, ab_qm, now, 0.35)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.alchemist
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Alchemist")
end

function M.on_deactivate()
	combat.release_target("alch")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
