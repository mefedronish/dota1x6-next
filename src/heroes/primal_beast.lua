local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "primal_beast_onslaught_custom",
	W = "primal_beast_trample_custom",
	E = "primal_beast_uproar_custom",
	R = "primal_beast_pulverize_custom",
	SHARD = "primal_beast_rock_throw_custom",
	MOD_ONS_CAST = "modifier_primal_beast_onslaught_custom_cast",
	MOD_ONS_MOVE = "modifier_primal_beast_onslaught_custom_move",
	MOD_TRAMPLE = "modifier_primal_beast_trample_custom",
	MOD_UPROAR = "modifier_primal_beast_uproar_custom",
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.primal_beast
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("pb")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	combat.mark_combo_active(now)

	if NPC.HasModifier(me, K.MOD_ONS_CAST) or NPC.HasModifier(me, K.MOD_ONS_MOVE) then
		return
	end

	if NPC.IsChannellingAbility(me) then
		local ch_tgt = ST.target or combat.acquire_target(me, ctx, hcfg, "pb")
		if ch_tgt ~= nil and Entity.IsAlive(ch_tgt) then
			local d = combat.unit_dist(me, ch_tgt)
			local ab_e = NPC.GetAbility(me, K.E)
			if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana)
				and not combat.is_guarded(me, ab_e, now) and d <= 750 then
				local u_mod = NPC.GetModifier(me, K.MOD_UPROAR)
				local stacks = u_mod ~= nil and (Modifier.GetStackCount(u_mod) or 0) or 0
				if stacks >= (hcfg.uproar_stacks or 3) then
					if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pb_ech") then
						combat.guard_cast(me, ab_e, now, 0.35)
						return
					end
				end
			end
			local ab_w = NPC.GetAbility(me, K.W)
			if combat.is_ability_enabled(hcfg, K.W) and not combat.is_bkb(ch_tgt)
				and not NPC.HasModifier(me, K.MOD_TRAMPLE)
				and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) and d <= 420 then
				if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pb_wch") then
					combat.guard_cast(me, ab_w, now, 0.35)
					return
				end
			end
		end
		return
	end

	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "pb")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 140,
	}) then
		return
	end

	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local trample_on = NPC.HasModifier(me, K.MOD_TRAMPLE)
	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
	local tx, ty = Entity.GetAbsOriginXYZ(target)
	local dist = combat.dist2d(ux, uy, tx, ty)
	local bkb_on = combat.is_bkb(target)

	if can_spell then
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana)
			and not combat.is_guarded(me, ab_e, now) and dist <= 750 then
			local u_mod = NPC.GetModifier(me, K.MOD_UPROAR)
			local stacks = u_mod ~= nil and (Modifier.GetStackCount(u_mod) or 0) or 0
			if stacks >= (hcfg.uproar_stacks or 3) then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pb_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 250) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.25
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_pb_r") then
						combat.guard_cast(me, ab_r, now, 0.50)
						return
					end
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and not trample_on
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) and dist <= 420 then
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pb_w") then
				combat.guard_cast(me, ab_w, now, 0.35)
				return
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and not bkb_on
			and combat.ability_ready(me, ab_sh, mana) and not combat.is_guarded(me, ab_sh, now) then
			if dist >= 220 and dist <= 1400 then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.45)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 1400 + bonus)
				if orders.cast_position(me, ab_sh, pos, orders.PRIO.COMBO, 0.12, 0.08, false, "x6_pb_sh") then
					combat.guard_cast(me, ab_sh, now, 0.40)
					return
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on and not rooted and not trample_on
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			if dist >= 420 and dist <= 1450 then
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.45)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 1450 + bonus)
				if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, 0.12, 0.10, false, "x6_pb_q") then
					combat.guard_cast(me, ab_q, now, 0.60)
					return
				end
			end
		end
	end

	if trample_on and not bkb_on then
		local pred = combat.predict_pos(target, 0.20)
		local pd = combat.dist2d(ux, uy, pred.x, pred.y)
		local mx, my = pred.x, pred.y
		if pd > 1 then
			local inv = 1 / pd
			mx = pred.x + (pred.x - ux) * inv * 120
			my = pred.y + (pred.y - uy) * inv * 120
		end
		orders.move(me, Vector(mx, my, pred.z), orders.PRIO.COMBO, 0.05, 0.06, false, "x6_pb_tr")
		return
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.primal_beast
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Primal Beast")
end

function M.on_deactivate()
	combat.release_target("pb")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
