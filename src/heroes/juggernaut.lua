local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_juggernaut_blade_fury",
	Q_LEG = "custom_juggernaut_whirling_blade_custom",
	W = "custom_juggernaut_healing_ward",
	R = "custom_juggernaut_omnislash",
	SWIFT = "custom_juggernaut_swift_slash",
	MOD_FURY = "modifier_custom_juggernaut_blade_fury",
	MOD_OMNI = "modifier_custom_juggernaut_omnislash",
	MOD_W_LEG = "modifier_juggernaut_healingward_7",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.juggernaut
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("jugg")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)

	if NPC.HasModifier(me, K.MOD_OMNI) then
		local o_tgt = combat.acquire_target(me, ctx, hcfg, "jugg")
		ST.target = o_tgt
		if o_tgt ~= nil then
			combat.use_items(me, o_tgt, ctx, hcfg, {
				magic_hero = false,
				use_eblade = false,
				blink_offset = 160,
			})
		end
		return
	end

	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "jugg")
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
	local fury_on = NPC.HasModifier(me, K.MOD_FURY)

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
		local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			if combat.has_talent(me, K.MOD_W_LEG) then
				local w_rng = combat.cast_range(ab_w, 350) + bonus
				local w_rad = combat.special(ab_w, "radius", 450)
				if dist <= w_rng + w_rad * 0.75 then
					local cp = Ability.GetCastPoint(ab_w, true) or 0.15
					local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or (cp + ping))
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
					if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_jg_w") then
						combat.guard_cast(me, ab_w, now, 0.40)
						return
					end
				end
			elseif hp_pct <= (hcfg.ward_hp or 70) and dist <= 950 then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.15
				if orders.cast_position(me, ab_w, Entity.GetAbsOrigin(me), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_jg_w") then
					combat.guard_cast(me, ab_w, now, 0.40)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not fury_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 600) + bonus + hull
			if dist <= r_rng and tgt_hp_pct >= (hcfg.ult_min_hp or 15) then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.3
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_jg_r") then
						combat.guard_cast(me, ab_r, now, 0.50)
						return
					end
				end
			end
		end

		local ab_sw = NPC.GetAbility(me, K.SWIFT)
		if combat.is_ability_enabled(hcfg, K.SWIFT) and not rooted and not bkb_on
			and combat.ability_ready(me, ab_sw, mana) and not combat.is_guarded(me, ab_sw, now) then
			local sw_rng = combat.cast_range(ab_sw, 700) + bonus
			if dist <= sw_rng then
				local cp = Ability.GetCastPoint(ab_sw, true) or 0.3
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, sw_rng)
				if orders.cast_position(me, ab_sw, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_jg_sw") then
					combat.guard_cast(me, ab_sw, now, 0.40)
					return
				end
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not bkb_on
			and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) then
			local ql_rng = combat.cast_range(ab_ql, 1200) + bonus
			if dist <= ql_rng then
				local cp = Ability.GetCastPoint(ab_ql, true) or 0.2
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, ql_rng)
				if orders.cast_position(me, ab_ql, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_jg_ql") then
					combat.guard_cast(me, ab_ql, now, 0.35)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not fury_on
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			if dist <= 320 and (not hcfg.fury_defensive or hp_pct <= 55) then
				if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_jg_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end
	end

	if fury_on and not combat.is_bkb(target) then
		orders.move(me, Entity.GetAbsOrigin(target), orders.PRIO.COMBO, 0.05, 0.06, false, "x6_jg_spin")
		return
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.juggernaut
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Juggernaut")
end

function M.on_deactivate()
	combat.release_target("jugg")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
