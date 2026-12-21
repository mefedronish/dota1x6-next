local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "sandking_burrowstrike_custom",
	Q_REV = "sandking_burrowstrike_custom_reverse",
	Q_LEG = "sandking_burrowstrike_custom_legendary",
	W = "sandking_sand_storm_custom",
	W_LEG = "sandking_sand_storm_custom_legendary",
	E = "sandking_scorpion_strike_custom",
	R = "sandking_epicenter_custom",
	R_LEG = "sandking_epicenter_custom_legendary",
	MOD_STORM = "modifier_sandking_sand_storm_custom_caster",
}

local Q_VARIANTS = { K.Q, K.Q_REV }

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.sand_king
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("sk")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if NPC.IsChannellingAbility(me) or combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
	local ping = ctx.ping or 0

	if can_spell and not rooted and combat.is_ability_enabled(hcfg, K.Q) then
		for i = 1, #Q_VARIANTS do
			local ab_q = NPC.GetAbility(me, Q_VARIANTS[i])
			if ab_q ~= nil and not Ability.IsHidden(ab_q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rng = combat.cast_range(ab_q, 650) + bonus
				local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, q_rng)
				if b_tgt ~= nil and b_rem <= 0.16 + ping then
					if orders.cast_position(me, ab_q, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, 0.08 + ping, 0.08, false, "x6_sk_qb") then
						combat.guard_cast(me, ab_q, now, 0.35)
						return
					end
				end
				break
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "sk")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 160,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local bkb_on = combat.is_bkb(target)
		local disabled = combat.is_disabled(target)

		if not bkb_on and not rooted and combat.is_ability_enabled(hcfg, K.Q) then
			for i = 1, #Q_VARIANTS do
				local ab_q = NPC.GetAbility(me, Q_VARIANTS[i])
				if ab_q ~= nil and not Ability.IsHidden(ab_q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
					local q_rng = combat.cast_range(ab_q, 650) + bonus
					if dist <= q_rng then
						local pred = combat.predict_pos(target, disabled and 0.04 or 0.12)
						local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
						if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, 0.08 + ping, 0.08, false, "x6_sk_q") then
							combat.guard_cast(me, ab_q, now, 0.35)
							return
						end
					end
					break
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not NPC.HasModifier(me, K.MOD_STORM)
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) and dist <= 550 then
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sk_w") then
				combat.guard_cast(me, ab_w, now, 0.35)
				return
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana)
			and not combat.is_guarded(me, ab_e, now) and dist <= 400 + bonus then
			local pred = combat.predict_pos(target, disabled and 0.04 or 0.25)
			local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 350 + bonus)
			if orders.cast_position(me, ab_e, pos, orders.PRIO.COMBO, 0.40 + ping, 0.08, false, "x6_sk_e") then
				combat.guard_cast(me, ab_e, now, 0.40)
				return
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and not bkb_on
			and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) and dist <= 580 then
			if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, 0.35 + ping, 0.08, false, "x6_sk_rl") then
				combat.guard_cast(me, ab_rl, now, 0.40)
				return
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now)
			and dist <= 650 and (not hcfg.ult_only_cc or disabled) then
			if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.30 + ping, 0.12, false, "x6_sk_r") then
				combat.guard_cast(me, ab_r, now, 0.60)
				return
			end
		end

		local ab_ql = NPC.GetAbility(me, K.Q_LEG)
		if combat.is_ability_enabled(hcfg, K.Q_LEG) and not rooted
			and combat.ability_ready(me, ab_ql, mana) and not combat.is_guarded(me, ab_ql, now) and dist <= 550 then
			if orders.cast_no_target(me, ab_ql, orders.PRIO.COMBO, 0.30 + ping, 0.08, false, "x6_sk_ql") then
				combat.guard_cast(me, ab_ql, now, 0.40)
				return
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on
			and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) and dist <= 500 then
			if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, 0.10 + ping, 0.10, false, "x6_sk_wl") then
				combat.guard_cast(me, ab_wl, now, 0.50)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.sand_king
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Sand King")
end

function M.on_deactivate()
	combat.release_target("sk")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
