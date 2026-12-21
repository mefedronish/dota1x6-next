local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "slark_dark_pact_custom",
	W = "slark_pounce_custom",
	W_LEG = "slark_pounce_custom_legendary",
	R = "slark_shadow_dance_custom",
	MOD_PACT_DELAY = "modifier_slark_dark_pact_custom_delay",
	MOD_PACT = "modifier_slark_dark_pact_custom",
	MOD_LEASH = "modifier_slark_pounce_custom_leash",
	MOD_ARC = "modifier_slark_pounce_custom_arc",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.slark
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("slark")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "slark")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 160,
	}) then
		return
	end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell and not NPC.HasModifier(me, K.MOD_ARC) then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local ping = ctx.ping or 0

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if hp_pct <= (hcfg.ult_hp or 40) and dist <= 800 then
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sl_r") then
					combat.guard_cast(me, ab_r, now, 0.40)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			if not NPC.HasModifier(me, K.MOD_PACT_DELAY) and not NPC.HasModifier(me, K.MOD_PACT) and dist <= 520 then
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sl_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) then
			local wl_rng = combat.cast_range(ab_wl, 600) + bonus
			if dist <= 650 then
				local lead = combat.is_disabled(target) and 0.04 or 0.25
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, math.max(100, wl_rng))
				if orders.cast_position(me, ab_wl, pos, orders.PRIO.COMBO, 0.25, 0.08, false, "x6_sl_wl") then
					combat.guard_cast(me, ab_wl, now, 0.35)
					return
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not rooted and not NPC.HasModifier(target, K.MOD_LEASH)
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local p_dist = combat.special(ab_w, "pounce_distance", 700)
			local p_spd = combat.special(ab_w, "pounce_speed", 933.33)
			if dist <= p_dist + 40 and dist >= 110 then
				local lead = combat.is_disabled(target) and 0.03 or math.min(0.65, (dist / math.max(300, p_spd)) + ping)
				local pred = combat.predict_pos(target, lead)
				local t_face = NPC.GetTimeToFacePosition(me, pred) or 1.0
				if t_face <= 0.045 then
					if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.10, 0.12, false, "x6_sl_w") then
						combat.guard_cast(me, ab_w, now, 0.45)
						return
					end
				elseif hcfg.pounce_turn then
					if orders.move(me, pred, orders.PRIO.COMBO, 0.05, 0.05, false, "x6_sl_turn") then
						return
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.slark
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Slark")
end

function M.on_deactivate()
	combat.release_target("slark")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
