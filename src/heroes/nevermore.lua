local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local ITEM_PFX = "it" .. "em_"

local K = {
	Q = "custom_nevermore_shadowraze_close",
	W = "custom_nevermore_shadowraze_medium",
	E = "custom_nevermore_shadowraze_far",
	FRENZY = "nevermore_frenzy_custom",
	DARK_LORD = "custom_nevermore_dark_lord",
	R = "custom_nevermore_requiem",
	MOD_FRENZY = "modifier_nevermore_frenzy_custom",
	MOD_DARK_LEG = "modifier_custom_dark_lord_legendary",
	ITEM_EUL_C = ITEM_PFX .. "cyclone_custom",
	ITEM_EUL = ITEM_PFX .. "cyclone",
	ITEM_WW_C = ITEM_PFX .. "wind_waker_custom",
	ITEM_WW = ITEM_PFX .. "wind_waker",
}

local RAZES = {
	{ name = K.Q, def_rng = 200 },
	{ name = K.W, def_rng = 450 },
	{ name = K.E, def_rng = 700 },
}

local ST = {
	target = nil,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.nevermore
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("sf")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	local now = ctx.now
	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0
	local ab_r = NPC.GetAbility(me, K.R)

	if hcfg.requiem_banish and can_spell and combat.is_ability_enabled(hcfg, K.R)
		and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
		local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, 900)
		if b_tgt ~= nil then
			local b_pos = Entity.GetAbsOrigin(b_tgt)
			local bd = combat.unit_dist(me, b_tgt)
			local cp = Ability.GetCastPoint(ab_r, true) or 1.67
			if bd > 125 and b_rem > (cp - 0.1) then
				if orders.move(me, b_pos, orders.PRIO.COMBO, 0.05, 0.05, false, "x6_sf_walk") then
					return
				end
			elseif bd <= 155 and b_rem > (cp + ping + 0.08) then
				return
			elseif bd <= 155 and b_rem <= (cp + ping + 0.08) and b_rem >= (cp - 0.30) then
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + ping + 0.06, 0.15, false, "x6_sf_rb") then
					combat.guard_cast(me, ab_r, now, 0.60)
					return
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "sf")
	ST.target = target
	if target == nil then return end

	if hcfg.eul_requiem and hcfg.use_items and can_spell and combat.is_ability_enabled(hcfg, K.R)
		and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now)
		and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED)
		and not combat.is_bkb(target) and not combat.is_banished(target) then
		local untarg = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		if not untarg then
			local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
			if not has_reflect and block_rem <= 0 then
				local eul = nil
				local eul_key = nil
				if combat.is_item_enabled("wind_waker") then
					local ww = NPC.GetItem(me, K.ITEM_WW_C, true) or NPC.GetItem(me, K.ITEM_WW, true)
					if ww ~= nil and Item.IsItemEnabled(ww) and Ability.IsReady(ww) then
						eul = ww
						eul_key = "wind_waker"
					end
				end
				if eul == nil and combat.is_item_enabled("cyclone") then
					local cy = NPC.GetItem(me, K.ITEM_EUL_C, true) or NPC.GetItem(me, K.ITEM_EUL, true)
					if cy ~= nil and Item.IsItemEnabled(cy) and Ability.IsReady(cy) then
						eul = cy
						eul_key = "cyclone"
					end
				end
				if eul ~= nil and not combat.is_guarded(me, eul, now) then
					local need_mana = (Ability.GetManaCost(eul) or 0) + (Ability.GetManaCost(ab_r) or 0)
					if mana >= need_mana then
						local ux, uy = Entity.GetAbsOriginXYZ(me)
						local tx, ty = Entity.GetAbsOriginXYZ(target)
						local dist = combat.dist2d(ux, uy, tx, ty)
						local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
						local e_rng = combat.cast_range(eul, 550) + (NPC.GetCastRangeBonus(me) or 0) + hull
						local cp = Ability.GetCastPoint(ab_r, true) or 1.67
						local dur = combat.special(eul, "cyclone_duration", 2.5)
						local ms = math.max(250, NPC.GetMoveSpeed(me) or 320)
						local walk_t = math.max(0, dist - 115) / ms
						if dist <= e_rng and walk_t <= (dur - cp - ping + 0.12) then
							if linken_ready and hcfg.break_linken then
								if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
							elseif not linken_ready then
								if orders.cast_target(me, eul, target, orders.PRIO.COMBO, 0.12 + ping, 0.10, false, "x6_sf_eul") then
									combat.guard_cast(me, eul, now, 0.45)
									return
								end
							end
						end
					end
				end
			end
		end
	end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = true,
		blink_offset = 450,
	}) then
		return
	end

	if can_spell then
		local ux, uy = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local bkb_on = combat.is_bkb(target)

		local ab_fr = NPC.GetAbility(me, K.FRENZY)
		if combat.is_ability_enabled(hcfg, K.FRENZY) and combat.ability_ready(me, ab_fr, mana) and not combat.is_guarded(me, ab_fr, now) then
			if not NPC.HasModifier(me, K.MOD_FRENZY) and dist <= 800 then
				if orders.cast_no_target(me, ab_fr, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sf_fr") then
					combat.guard_cast(me, ab_fr, now, 0.35)
					return
				end
			end
		end

		local ab_dl = NPC.GetAbility(me, K.DARK_LORD)
		if hcfg.use_dark_lord and combat.is_ability_enabled(hcfg, K.DARK_LORD)
			and combat.ability_ready(me, ab_dl, mana) and not combat.is_guarded(me, ab_dl, now) then
			local m_dl = NPC.GetModifier(me, K.MOD_DARK_LEG)
			if m_dl == nil then
				if dist <= 650 and orders.cast_no_target(me, ab_dl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sf_dl") then
					combat.guard_cast(me, ab_dl, now, 0.35)
					return
				end
			elseif dist <= 550 and not bkb_on and not combat.is_disabled(target) then
				local rem_dl = (Modifier.GetDieTime(m_dl) or 0) - now
				if (Modifier.GetStackCount(m_dl) or 0) >= 1 or rem_dl <= 0.6 then
					if orders.cast_no_target(me, ab_dl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_sf_dl2") then
						combat.guard_cast(me, ab_dl, now, 0.35)
						return
					end
				end
			end
		end

		if hcfg.requiem_on_cc and not bkb_on and combat.is_ability_enabled(hcfg, K.R)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			if dist <= 280 and combat.is_disabled(target) then
				local cp = Ability.GetCastPoint(ab_r, true) or 1.67
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + ping + 0.06, 0.15, false, "x6_sf_r") then
					combat.guard_cast(me, ab_r, now, 0.60)
					return
				end
			end
		end

		if not bkb_on then
			local chosen_ab = nil
			local chosen_pred = nil
			local chosen_cp = 0.55
			local best_diff = 99999
			local disabled = combat.is_disabled(target)
			for i = 1, #RAZES do
				local spec = RAZES[i]
				if combat.is_ability_enabled(hcfg, spec.name) then
					local ab = NPC.GetAbility(me, spec.name)
					if combat.ability_ready(me, ab, mana) and not combat.is_guarded(me, ab, now) then
						local cp = Ability.GetCastPoint(ab, true) or 0.55
						local rng = combat.special(ab, "shadowraze_range", spec.def_rng)
						local rad = combat.special(ab, "shadowraze_radius", 250)
						local lead = disabled and 0.04 or math.min(0.45, cp + ping)
						local pred = combat.predict_pos(target, lead)
						local pd = combat.dist2d(ux, uy, pred.x, pred.y)
						local diff = math.abs(pd - rng)
						if diff <= (rad - 25) and diff < best_diff then
							best_diff = diff
							chosen_ab = ab
							chosen_pred = pred
							chosen_cp = cp
						end
					end
				end
			end
			if chosen_ab ~= nil and chosen_pred ~= nil then
				local t_face = NPC.GetTimeToFacePosition(me, chosen_pred) or 1.0
				if t_face <= 0.045 then
					if orders.cast_no_target(me, chosen_ab, orders.PRIO.COMBO, chosen_cp + ping + 0.04, 0.08, false, "x6_sf_rz") then
						combat.guard_cast(me, chosen_ab, now, 0.35)
						return
					end
				elseif hcfg.raze_turn then
					if orders.move(me, chosen_pred, orders.PRIO.COMBO, 0.05, 0.05, false, "x6_sf_turn") then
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
	local hcfg = cfg.v.heroes.nevermore
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Shadow Fiend")
end

function M.on_deactivate()
	combat.release_target("sf")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
