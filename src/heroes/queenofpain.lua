local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_queenofpain_shadow_strike",
	W = "custom_queenofpain_blink",
	E = "custom_queenofpain_scream_of_pain",
	PACT = "custom_queenofpain_blood_pact",
	R = "custom_queenofpain_sonic_wave",
	SCEPTER = "custom_queenofpain_scepter",
	MOD_SHARD = "modifier_item_aghanims_shard",
	MOD_ROOTED = Enum.ModifierState.MODIFIER_STATE_ROOTED,
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.queenofpain
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("qop")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	combat.mark_combo_active(ctx.now)
	local target = combat.acquire_target(me, ctx, hcfg, "qop")
	ST.target = target
	if target == nil then return end
	if combat.is_unit_busy(me) then return end

	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
	local tx, ty, tz = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
	local can_spell = combat.can_cast_spells(me)
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100

	local ab_q = NPC.GetAbility(me, K.Q)
	local ab_w = NPC.GetAbility(me, K.W)
	local ab_e = NPC.GetAbility(me, K.E)
	local ab_pact = NPC.GetAbility(me, K.PACT)
	local ab_r = NPC.GetAbility(me, K.R)
	local ab_scp = NPC.GetAbility(me, K.SCEPTER)

	if can_spell and combat.is_ability_enabled(hcfg, K.PACT)
		and not NPC.HasModifier(me, "modifier_queenofpain_blood_pact")
		and not combat.is_guarded(me, ab_pact, ctx.now)
		and combat.ability_ready(me, ab_pact, mana) and hp_pct >= 35 and dist <= 950 then
		if orders.cast_no_target(me, ab_pact, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_qop_pact") then
			combat.guard_cast(me, ab_pact, ctx.now, 0.35)
			return
		end
	end

	local w_ready = can_spell and combat.is_ability_enabled(hcfg, K.W) and not NPC.HasState(me, K.MOD_ROOTED) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, ctx.now)
	if w_ready then
		local b_rng = combat.special(ab_w, "blink_range", 1000) + bonus
		if dist > (hcfg.blink_min_dist or 420) and dist <= b_rng + 220 then
			local off = NPC.HasModifier(me, K.MOD_SHARD) and 170 or 300
			local b_pos = combat.offset_pos(ux, uy, uz, tx, ty, tz, off, b_rng)
			local cp = Ability.GetCastPoint(ab_w, true) or 0.33
			local turn = NPC.GetTimeToFacePosition(me, b_pos) or 0
			if orders.cast_position(me, ab_w, b_pos, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.08, false, "x6_qop_w") then
				combat.guard_cast(me, ab_w, ctx.now, 0.35)
				return
			end
		end
	end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		skip_blink = w_ready,
		blink_min = hcfg.blink_min_dist or 420,
		blink_offset = 300,
	}) then
		return
	end

	if can_spell then
		if combat.is_ability_enabled(hcfg, K.SCEPTER) and not combat.is_guarded(me, ab_scp, ctx.now)
			and not NPC.HasModifier(me, "modifier_queenofpain_scepter_custom")
			and combat.ability_ready(me, ab_scp, mana)
			and hp_pct <= (hcfg.scepter_max_hp or 50) and dist <= 900 then
			if orders.cast_no_target(me, ab_scp, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_qop_scp") then
				combat.guard_cast(me, ab_scp, ctx.now, 0.35)
				return
			end
		end

		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, ctx.now)

		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, ctx.now) then
			local q_rng = combat.cast_range(ab_q, 500) + bonus + hull
			if dist <= q_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.3
					local turn = NPC.GetTimeToFace(me, target) or 0
					if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.08, false, "x6_qop_q") then
						combat.guard_cast(me, ab_q, ctx.now, 0.30)
						return
					end
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.E) and not bkb_on
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, ctx.now) then
			local e_rad = combat.special(ab_e, "radius", 600)
			if dist <= e_rad - 20 then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_qop_e") then
					combat.guard_cast(me, ab_e, ctx.now, 0.25)
					return
				end
			end
		end

		local r_pierces = combat.has_talent(me, "modifier_queen_sonic_4") or combat.has_talent(me, "modifier_queen_blink_7")
		if combat.is_ability_enabled(hcfg, K.R) and (not bkb_on or r_pierces)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, ctx.now) then
			local r_dist = combat.special(ab_r, "distance", 900) + bonus
			if dist <= r_dist - 30 then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.452
				local turn = NPC.GetTimeToFace(me, target) or 0
				local delay = math.min(0.95, cp + turn + (ctx.ping or 0) + dist / 900)
				local pred = combat.predict_pos(target, delay)
				local r_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, combat.cast_range(ab_r, 700) + bonus)
				if orders.cast_position(me, ab_r, r_pos, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.05, 0.08, false, "x6_qop_r") then
					combat.guard_cast(me, ab_r, ctx.now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.queenofpain
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "QoP")
end

function M.on_deactivate()
	combat.release_target("qop")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
