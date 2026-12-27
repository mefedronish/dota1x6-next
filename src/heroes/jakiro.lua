local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "jakiro_dual_breath_custom",
	W = "jakiro_ice_path_custom",
	E = "jakiro_liquid_fire_custom",
	E_LEG = "jakiro_liquid_fire_custom_legendary",
	R = "jakiro_macropyre_custom",
	INNATE = "jakiro_innate_custom",
	MOD_FROST = "modifier_jakiro_innate_custom_active_frost",
	MOD_BOTH = "modifier_jakiro_liquid_fire_custom_legendary_acitve",
	MOD_SHARD = "modifier_item_aghanims_shard",
}

local ST = {
	target = nil,
	liquid_auto_on = false,
	last_elem = nil,
}

local function current_elem(me)
	return NPC.HasModifier(me, K.MOD_FROST) and 2 or 1
end

local function resolve_stance(mode, me)
	if mode == 1 or mode == 2 then
		return mode
	end
	if mode == 3 then
		if ST.last_elem == 1 then return 2 end
		if ST.last_elem == 2 then return 1 end
		return current_elem(me)
	end
	return 0
end

local function ensure_stance(me, hcfg, mode, now, ping)
	if not hcfg.auto_switch or not combat.is_ability_enabled(hcfg, K.INNATE) then
		return true
	end
	local want = resolve_stance(mode, me)
	if want == 0 then return true end
	if NPC.HasModifier(me, K.MOD_BOTH) then return true end
	if current_elem(me) == want then return true end
	local ab_in = NPC.GetAbility(me, K.INNATE)
	if ab_in == nil or not combat.ability_ready(me, ab_in, 0) then
		return true
	end
	if combat.is_guarded(me, ab_in, now) then
		return false
	end
	if orders.cast_no_target(me, ab_in, orders.PRIO.COMBO, 0.03, 0.05, false, "x6_jk_sw") then
		combat.guard_cast(me, ab_in, now, math.max(0.16, (ping or 0) + 0.08))
	end
	return false
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.liquid_auto_on = false
		ST.last_elem = nil
		return
	end

	local hcfg = cfg.v.heroes.jakiro
	local me = ctx.me
	local now = ctx.now
	local ab_e = NPC.GetAbility(me, K.E)

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("jakiro")
			ST.target = nil
		end
		if hcfg.enabled and hcfg.auto_liquid and ST.liquid_auto_on and ab_e ~= nil then
			if not Ability.GetAutoCastState(ab_e) then
				ST.liquid_auto_on = false
			elseif not combat.is_guarded(me, ab_e, now) then
				if orders.toggle_mod(me, ab_e, orders.PRIO.UTILITY, 0.04, 0.25, false, "x6_jk_e_off") then
					combat.guard_cast(me, ab_e, now, 0.50)
					ST.liquid_auto_on = false
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0

	if can_spell and combat.is_ability_enabled(hcfg, K.W) then
		local ab_w = NPC.GetAbility(me, K.W)
		if combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 1100) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, w_rng)
			if b_tgt ~= nil then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.65
				local p_delay = combat.special(ab_w, "path_delay", 0.2)
				local total_d = cp + p_delay + ping
				if b_rem <= total_d + 0.30 and b_rem >= total_d - 0.35 then
					if not ensure_stance(me, hcfg, hcfg.w_stance, now, ping) then
						return
					end
					if b_rem <= total_d + 0.08 then
						if orders.cast_position(me, ab_w, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_jk_wb") then
							combat.guard_cast(me, ab_w, now, 0.40)
							ST.last_elem = current_elem(me)
							return
						end
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "jakiro")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 400,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local bkb_on = combat.is_bkb(target)
		local has_shard = NPC.HasModifier(me, K.MOD_SHARD) or NPC.HasShard(me)
		local disabled = combat.is_disabled(target)

		local ab_el = NPC.GetAbility(me, K.E_LEG)
		if combat.is_ability_enabled(hcfg, K.E_LEG) and combat.ability_ready(me, ab_el, mana)
			and not combat.is_guarded(me, ab_el, now) and dist <= 800 then
			if orders.cast_no_target(me, ab_el, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_jk_el") then
				combat.guard_cast(me, ab_el, now, 0.35)
				return
			end
		end

		if hcfg.auto_liquid and combat.is_ability_enabled(hcfg, K.E) and ab_e ~= nil and Ability.GetLevel(ab_e) > 0
			and not Ability.GetAutoCastState(ab_e) and not combat.is_guarded(me, ab_e, now) then
			if orders.toggle_mod(me, ab_e, orders.PRIO.COMBO, 0.04, 0.25, false, "x6_jk_e_on") then
				combat.guard_cast(me, ab_e, now, 0.50)
				ST.liquid_auto_on = true
				return
			end
		end

		if not bkb_on or has_shard then
			local ab_w = NPC.GetAbility(me, K.W)
			if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
				local w_rng = combat.cast_range(ab_w, 1100) + bonus
				if dist <= w_rng then
					if not ensure_stance(me, hcfg, hcfg.w_stance, now, ping) then
						return
					end
					local cp = Ability.GetCastPoint(ab_w, true) or 0.65
					local p_delay = combat.special(ab_w, "path_delay", 0.2)
					local lead = disabled and 0.04 or math.min(0.85, cp + p_delay + ping)
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
					if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_jk_w") then
						combat.guard_cast(me, ab_w, now, 0.40)
						ST.last_elem = current_elem(me)
						return
					end
				end
			end
		end

		if not bkb_on then
			local ab_r = NPC.GetAbility(me, K.R)
			if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
				local r_rng = combat.cast_range(ab_r, 1400) + bonus
				if dist <= r_rng and (not hcfg.ult_only_cc or disabled or dist <= 750) then
					if not ensure_stance(me, hcfg, hcfg.r_stance, now, ping) then
						return
					end
					local cp = Ability.GetCastPoint(ab_r, true) or 0.4
					local pred = combat.predict_pos(target, disabled and 0.04 or 0.35)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
					if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_jk_r") then
						combat.guard_cast(me, ab_r, now, 0.45)
						ST.last_elem = current_elem(me)
						return
					end
				end
			end

			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rng = combat.cast_range(ab_q, 850) + bonus
				if dist <= q_rng then
					if not ensure_stance(me, hcfg, hcfg.q_stance, now, ping) then
						return
					end
					local cp = Ability.GetCastPoint(ab_q, true) or 0.25
					local lead = disabled and 0.04 or math.min(0.55, cp + (dist / 1050) + ping)
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_jk_q") then
						combat.guard_cast(me, ab_q, now, 0.35)
						ST.last_elem = current_elem(me)
						return
					end
				end
			end
		end

		if hcfg.auto_liquid and combat.is_ability_enabled(hcfg, K.E) and ab_e ~= nil
			and combat.ability_ready(me, ab_e, mana) and dist <= (NPC.GetAttackRange(me) or 500) + 250 then
			if not ensure_stance(me, hcfg, hcfg.e_stance, now, ping) then
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.jakiro
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Jakiro")
end

function M.on_deactivate()
	combat.release_target("jakiro")
	ST.target = nil
	ST.liquid_auto_on = false
	ST.last_elem = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
