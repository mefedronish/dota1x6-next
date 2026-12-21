local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "snapfire_scatterblast_custom",
	W = "snapfire_firesnap_cookie_custom",
	W2 = "snapfire_firesnap_cookie_custom_2",
	E = "snapfire_lil_shredder_custom",
	R = "snapfire_mortimer_kisses_custom",
	R_LEG = "snapfire_mortimer_kisses_custom_legendary",
	MOD_SHRED = "modifier_snapfire_lil_shredder_custom",
	MOD_KISSES = "modifier_snapfire_mortimer_kisses_custom",
}

local COOKIE_VARIANTS = { K.W, K.W2 }

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.snapfire
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("snap")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)

	if NPC.HasModifier(me, K.MOD_KISSES) then
		local k_tgt = combat.acquire_target(me, ctx, hcfg, "snap")
		ST.target = k_tgt
		if k_tgt ~= nil and combat.unit_dist(me, k_tgt) >= 300 then
			orders.move(me, combat.predict_pos(k_tgt, 0.70), orders.PRIO.COMBO, 0.06, 0.12, false, "x6_snf_aim")
		end
		return
	end

	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "snap")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = false,
		blink_offset = 420,
	}) then
		return
	end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local bkb_on = combat.is_bkb(target)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local disabled = combat.is_disabled(target)
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not NPC.HasModifier(me, K.MOD_SHRED)
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) and dist <= 950 then
			if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_snf_e") then
				combat.guard_cast(me, ab_e, now, 0.35)
				return
			end
		end

		if not bkb_on then
			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rng = combat.cast_range(ab_q, 800) + bonus
				if dist <= q_rng - 20 then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.4
					local pred = combat.predict_pos(target, disabled and 0.04 or 0.25)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_snf_q") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end

			if combat.is_ability_enabled(hcfg, K.W) and not rooted then
				for i = 1, #COOKIE_VARIANTS do
					local ab_w = NPC.GetAbility(me, COOKIE_VARIANTS[i])
					if ab_w ~= nil and not Ability.IsHidden(ab_w) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
						local w_rng = combat.cast_range(ab_w, 400) + bonus
						if dist <= w_rng + 100 then
							local cp = Ability.GetCastPoint(ab_w, true) or 0.3
							local pred = combat.predict_pos(target, disabled and 0.04 or 0.20)
							local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
							if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_snf_w") then
								combat.guard_cast(me, ab_w, now, 0.40)
								return
							end
						end
						break
					end
				end
			end

			local ab_rl = NPC.GetAbility(me, K.R_LEG)
			if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
				local rl_rng = combat.cast_range(ab_rl, 600) + bonus
				if dist <= rl_rng + 50 then
					local pred = combat.predict_pos(target, disabled and 0.04 or 0.25)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, rl_rng)
					if orders.cast_position(me, ab_rl, pos, orders.PRIO.COMBO, 0.20 + ping, 0.08, false, "x6_snf_rl") then
						combat.guard_cast(me, ab_rl, now, 0.35)
						return
					end
				end
			end

			local ab_r = NPC.GetAbility(me, K.R)
			if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
				if dist >= 350 and dist <= 2200 and (not hcfg.ult_only_cc or disabled or dist >= 850) then
					local pred = combat.predict_pos(target, disabled and 0.04 or 0.65)
					if orders.cast_position(me, ab_r, pred, orders.PRIO.COMBO, 0.50 + ping, 0.12, false, "x6_snf_r") then
						combat.guard_cast(me, ab_r, now, 0.60)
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
	local hcfg = cfg.v.heroes.snapfire
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Snapfire")
end

function M.on_deactivate()
	combat.release_target("snap")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
