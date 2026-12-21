local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_pudge_meat_hook",
	W = "custom_pudge_rot",
	W_LEG = "custom_pudge_rot_legendary",
	E = "custom_pudge_flesh_heap",
	R = "custom_pudge_dismember",
	R_LEG = "custom_pudge_dismember_legendary",
	MOD_ROT = "modifier_custom_pudge_rot",
	MOD_HEAP = "modifier_custom_pudge_flesh_heap",
	MOD_DISM = "modifier_custom_pudge_dismember",
}

local ST = {
	target = nil,
	rot_auto_on = false,
}

local function check_block_list(list, me, target, ux, uy, dx, dy, len2, width)
	for i = 1, #list do
		local u = list[i]
		if u ~= nil and u ~= me and u ~= target and Entity.IsAlive(u) and not Entity.IsDormant(u) and not NPC.IsWard(u) then
			local ex, ey = Entity.GetAbsOriginXYZ(u)
			local t = ((ex - ux) * dx + (ey - uy) * dy) / len2
			if t > 0.02 and t < 0.96 then
				local cx = ux + dx * t
				local cy = uy + dy * t
				local d = combat.dist2d(ex, ey, cx, cy)
				if d <= width + (NPC.GetHullRadius(u) or 24) then
					return true
				end
			end
		end
	end
	return false
end

local function is_hook_blocked(me, target, ctx, ux, uy, px, py, width)
	local dx = px - ux
	local dy = py - uy
	local len2 = dx * dx + dy * dy
	if len2 < 1 then return false end
	local mid = Vector((ux + px) * 0.5, (uy + py) * 0.5, 0)
	local half = math.sqrt(len2) * 0.5 + width + 80
	local nearby = NPCs.InRadius(mid, half, ctx.me_team, Enum.TeamType.TEAM_BOTH, false, true)
	if check_block_list(nearby, me, target, ux, uy, dx, dy, len2, width) then return true end
	return false
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.rot_auto_on = false
		return
	end

	local hcfg = cfg.v.heroes.pudge
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
	local ab_w = NPC.GetAbility(me, K.W)
	local rot_rad = ab_w ~= nil and combat.special(ab_w, "rot_radius", 300) or 300

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("pudge")
			ST.target = nil
		end
		if hcfg.enabled and hcfg.auto_rot_off and ST.rot_auto_on and ab_w ~= nil then
			local rot_on = Ability.GetToggleState(ab_w) or NPC.HasModifier(me, K.MOD_ROT)
			if not rot_on then
				ST.rot_auto_on = false
			else
				local any_near = false
				local check_r = rot_rad + 160
				local enemies = ctx.enemies
				for i = 1, #enemies do
					local e = enemies[i]
					if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not combat.is_bkb(e)
						and combat.unit_dist(me, e) <= check_r then
						any_near = true
						break
					end
				end
				if (not any_near or hp_pct < (hcfg.rot_min_hp or 15)) and not combat.is_guarded(me, ab_w, now) then
					if orders.toggle(me, ab_w, orders.PRIO.UTILITY, 0.08, 0.25, false, "x6_pd_w_off") then
						combat.guard_cast(me, ab_w, now, 0.35)
						ST.rot_auto_on = false
					end
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)

	if ST.rot_auto_on and ab_w ~= nil and hp_pct < (hcfg.rot_min_hp or 15) then
		local rot_on = Ability.GetToggleState(ab_w) or NPC.HasModifier(me, K.MOD_ROT)
		if rot_on and not combat.is_guarded(me, ab_w, now) then
			if orders.toggle(me, ab_w, orders.PRIO.COMBO, 0.04, 0.10, false, "x6_pd_w_low") then
				combat.guard_cast(me, ab_w, now, 0.35)
				ST.rot_auto_on = false
				return
			end
		end
	end

	if NPC.IsChannellingAbility(me) then
		local ch_tgt = ST.target or combat.acquire_target(me, ctx, hcfg, "pudge")
		if ch_tgt ~= nil and Entity.IsAlive(ch_tgt) then
			local d = combat.unit_dist(me, ch_tgt)
			local ab_e = NPC.GetAbility(me, K.E)
			if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now)
				and not NPC.HasModifier(me, K.MOD_HEAP) and d <= 650 then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pd_ech") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
			if combat.is_ability_enabled(hcfg, K.W) and not combat.is_bkb(ch_tgt) and ab_w ~= nil
				and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now)
				and hp_pct >= (hcfg.rot_min_hp or 15) and d <= rot_rad + 80 then
				local rot_on = Ability.GetToggleState(ab_w) or NPC.HasModifier(me, K.MOD_ROT)
				if not rot_on then
					if orders.toggle(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pd_wch") then
						combat.guard_cast(me, ab_w, now, 0.30)
						ST.rot_auto_on = true
						return
					end
				end
			end
			local ab_wl = NPC.GetAbility(me, K.W_LEG)
			if combat.is_ability_enabled(hcfg, K.W_LEG) and not combat.is_bkb(ch_tgt) and combat.ability_ready(me, ab_wl, mana)
				and not combat.is_guarded(me, ab_wl, now) and d <= 500 then
				if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pd_wlch") then
					combat.guard_cast(me, ab_wl, now, 0.35)
					return
				end
			end
		end
		return
	end

	if combat.is_unit_busy(me) then return end

	local target = combat.acquire_target(me, ctx, hcfg, "pudge")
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

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			if not NPC.HasModifier(me, K.MOD_HEAP) and dist <= 650 then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pd_e") then
					combat.guard_cast(me, ab_e, now, 0.35)
					return
				end
			end
		end

		if combat.is_ability_enabled(hcfg, K.W) and not bkb_on and ab_w ~= nil
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now)
			and hp_pct >= (hcfg.rot_min_hp or 15) then
			local rot_on = Ability.GetToggleState(ab_w) or NPC.HasModifier(me, K.MOD_ROT)
			if not rot_on and dist <= rot_rad + 70 then
				if orders.toggle(me, ab_w, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pd_w_on") then
					combat.guard_cast(me, ab_w, now, 0.30)
					ST.rot_auto_on = true
					return
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 275) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.3
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_pd_r") then
						combat.guard_cast(me, ab_r, now, 0.50)
						return
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.special(ab_q, "hook_distance", combat.cast_range(ab_q, 1400)) + bonus
			local q_spd = combat.special(ab_q, "hook_speed", 1600)
			local q_w = combat.special(ab_q, "hook_width", 100)
			if dist <= q_rng and dist >= 220 then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.95, cp + (dist / math.max(500, q_spd)) + ping)
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
				if not hcfg.hook_check_block or not is_hook_blocked(me, target, ctx, ux, uy, pos.x, pos.y, q_w) then
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_pd_q") then
						combat.guard_cast(me, ab_q, now, 0.45)
						return
					end
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) then
			if dist <= 500 then
				if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_pd_wl") then
					combat.guard_cast(me, ab_wl, now, 0.35)
					return
				end
			end
		end

		local ab_rl = NPC.GetAbility(me, K.R_LEG)
		if combat.is_ability_enabled(hcfg, K.R_LEG) and not bkb_on and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local rl_rng = combat.cast_range(ab_rl, 600) + bonus
			if dist <= rl_rng then
				local lead = combat.is_disabled(target) and 0.04 or 0.25
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, rl_rng)
				if orders.cast_position(me, ab_rl, pos, orders.PRIO.COMBO, 0.20, 0.08, false, "x6_pd_rl") then
					combat.guard_cast(me, ab_rl, now, 0.45)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.pudge
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Pudge")
end

function M.on_deactivate()
	combat.release_target("pudge")
	ST.target = nil
	ST.rot_auto_on = false
end

function M.on_game_end()
	M.on_deactivate()
end

return M
