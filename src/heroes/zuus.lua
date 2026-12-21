local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")
local lethal_hud = use("features.lethal_hud")

local M = {}

local K = {
	Q = "zuus_arc_lightning_custom",
	W = "zuus_lightning_bolt_custom",
	W_LEG = "zuus_stormkeeper_custom",
	E = "zuus_heavenly_jump_custom",
	R = "zuus_thundergods_wrath_custom",
	R_LEG = "zuus_thundergods_wrath_custom_legendary",
	CLOUD = "zuus_cloud_custom",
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

	local hcfg = cfg.v.heroes.zuus
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local ping = ctx.ping or 0

	if hcfg.enabled and hcfg.auto_ks_ult and combat.can_cast_spells(me) and not combat.is_unit_busy(me)
		and combat.is_ability_enabled(hcfg, K.R) then
		local ab_r = NPC.GetAbility(me, K.R)
		if combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local enemies = ctx.enemies
			for i = 1, #enemies do
				local e = enemies[i]
				if combat.is_valid_target(e) then
					local dmg, eff_hp, kills = lethal_hud.calc_ult_damage(me, e, "npc_dota_hero_zuus", ab_r, { for_ks = true, ping = ping })
					if kills and dmg >= eff_hp + 8 then
						local cp = Ability.GetCastPoint(ab_r, true) or 0.4
						if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_zu_rks") then
							combat.guard_cast(me, ab_r, now, 0.50)
							return
						end
					else
						local amp_it, amp_kind = lethal_hud.find_ks_amp_item(me, e, "npc_dota_hero_zuus", ab_r, ctx, hcfg)
						if amp_it ~= nil then
							if amp_kind == "eblade" and orders.cast_target(me, amp_it, e, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_ks_eb") then
								combat.guard_cast(me, amp_it, now, 0.30)
								return
							elseif amp_kind == "veil" and combat.cast_auto(me, amp_it, e, Entity.GetAbsOrigin(e), ctx, { id = "x6_ks_veil" }) then
								combat.guard_cast(me, amp_it, now, 0.30)
								return
							end
						end
					end
				end
			end
		end
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("zuus")
			ST.target = nil
		end
		return
	end
	combat.mark_combo_active(ctx.now)
	local target = combat.acquire_target(me, ctx, hcfg, "zuus")
	ST.target = target
	if target == nil then return end
	if combat.is_unit_busy(me) then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 450,
	}) then
		return
	end

	if combat.can_cast_spells(me) then
		local now = ctx.now
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local mana = NPC.GetMana(me) or 0
		local bonus = NPC.GetCastRangeBonus(me) or 0
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100

		if not bkb_on then
			local ab_cl = NPC.GetAbility(me, K.CLOUD)
			if combat.is_ability_enabled(hcfg, K.CLOUD) and combat.ability_ready(me, ab_cl, mana) and not combat.is_guarded(me, ab_cl, now) then
				local cl_rng = combat.cast_range(ab_cl, 1000) + bonus
				if dist <= cl_rng then
					local pred = combat.predict_pos(target, 0.30 + (ctx.ping or 0))
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, cl_rng)
					if orders.cast_position(me, ab_cl, pos, orders.PRIO.COMBO, 0.24 + (ctx.ping or 0), 0.06, false, "x6_zu_cl") then
						combat.guard_cast(me, ab_cl, now, 0.30)
						return
					end
				end
			end

			local ab_w = NPC.GetAbility(me, K.W)
			if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
				local w_rng = combat.cast_range(ab_w, 750) + bonus
				local cp = Ability.GetCastPoint(ab_w, true) or 0.3
				local turn = NPC.GetTimeToFace(me, target) or 0
				if linken_ready or has_reflect or untargetable or block_rem > 0 then
					if dist <= w_rng + 120 then
						local pred = combat.predict_pos(target, cp + (ctx.ping or 0))
						local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
						if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.06, false, "x6_zu_wp") then
							combat.guard_cast(me, ab_w, now, 0.25)
							return
						end
					end
				elseif dist <= w_rng + hull then
					if orders.cast_target(me, ab_w, target, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.06, false, "x6_zu_w") then
						combat.guard_cast(me, ab_w, now, 0.25)
						return
					end
				end
			end

			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.is_ability_enabled(hcfg, K.Q) and not untargetable and not has_reflect and block_rem <= 0
				and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rng = combat.cast_range(ab_q, 850) + bonus + hull
				if dist <= q_rng then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
					elseif not linken_ready then
						local cp = Ability.GetCastPoint(ab_q, true) or 0.2
						local turn = NPC.GetTimeToFace(me, target) or 0
						if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.06, false, "x6_zu_q") then
							combat.guard_cast(me, ab_q, now, 0.22)
							return
						end
					end
				end
			end

			local ab_wl = NPC.GetAbility(me, K.W_LEG)
			if combat.is_ability_enabled(hcfg, K.W_LEG) and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) then
				local wl_rng = combat.cast_range(ab_wl, 1000) + bonus
				if dist <= wl_rng and (combat.is_disabled(target) or dist <= 750) then
					local pred = combat.predict_pos(target, 0.25 + (ctx.ping or 0))
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, wl_rng)
					if orders.cast_position(me, ab_wl, pos, orders.PRIO.COMBO, 0.14 + (ctx.ping or 0), 0.08, false, "x6_zu_wl") then
						combat.guard_cast(me, ab_wl, now, 0.35)
						return
					end
				end
			end

			local ab_e = NPC.GetAbility(me, K.E)
			if combat.is_ability_enabled(hcfg, K.E) and not NPC.HasState(me, K.MOD_ROOTED)
				and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now)
				and dist <= (hcfg.jump_max_dist or 480) then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.06, false, "x6_zu_e") then
					combat.guard_cast(me, ab_e, now, 0.30)
					return
				end
			end

			local ab_r = NPC.GetAbility(me, K.R)
			if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now)
				and dist <= 2450 and tgt_hp_pct <= (hcfg.wrath_max_hp or 65) then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.4
				if orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.08, false, "x6_zu_r") then
					combat.guard_cast(me, ab_r, now, 0.40)
					return
				end
			end

			local ab_rl = NPC.GetAbility(me, K.R_LEG)
			if combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now)
				and dist <= 1200 + bonus then
				local pred = combat.predict_pos(target, 0.40 + (ctx.ping or 0))
				if orders.cast_position(me, ab_rl, pred, orders.PRIO.COMBO, 0.24 + (ctx.ping or 0), 0.08, false, "x6_zu_rl") then
					combat.guard_cast(me, ab_rl, now, 0.35)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.zuus
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Zeus")
end

function M.on_deactivate()
	combat.release_target("zuus")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
