local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local orders = use("core.orders")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "custom_terrorblade_reflection",
	W = "custom_terrorblade_conjure_image",
	E = "custom_terrorblade_metamorphosis",
	R = "custom_terrorblade_sunder",
	WAVE = "custom_terrorblade_terror_wave",
	ZEAL = "terrorblade_demon_zeal_custom",
	MOD_META = "modifier_custom_terrorblade_metamorphosis",
}

local ST = {
	target = nil,
	next_illu_t = 0,
}

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.terrorblade
	local me = ctx.me
	local now = ctx.now
	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local ping = ctx.ping or 0
	local can_spell = combat.can_cast_spells(me)
	local hp_pct = ((Entity.GetHealth(me) or 1) / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100

	if hcfg.enabled and hcfg.auto_sunder_save and can_spell and not combat.is_unit_busy(me)
		and hp_pct <= (hcfg.sunder_hp or 28) and combat.is_ability_enabled(hcfg, K.R) then
		local ab_r = NPC.GetAbility(me, K.R)
		if combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local base_rng = combat.cast_range(ab_r, 475) + bonus
			local me_hull = NPC.GetHullRadius(me) or 24
			local best_e = nil
			local best_pct = hp_pct + 22
			local enemies = ctx.enemies
			for i = 1, #enemies do
				local e = enemies[i]
				if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not combat.is_bkb(e) then
					local untarg = NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
						or NPC.HasState(e, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
					if not untarg then
						local r_rng = base_rng + me_hull + (NPC.GetHullRadius(e) or 24)
						if combat.unit_dist(me, e) <= r_rng then
							local e_pct = ((Entity.GetHealth(e) or 1) / math.max(1, Entity.GetMaxHealth(e) or 1)) * 100
							if e_pct >= best_pct then
								local linken_ready, block_rem, has_reflect = combat.spell_defense(e, now)
								if not linken_ready and not has_reflect and block_rem <= 0 then
									best_pct = e_pct
									best_e = e
								end
							end
						end
					end
				end
			end
			if best_e ~= nil then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.35
				if orders.cast_target(me, ab_r, best_e, orders.PRIO.DODGE, cp + ping + 0.04, 0.08, false, "x6_tb_rsave") then
					combat.guard_cast(me, ab_r, now, 0.45)
					return
				end
			end
		end
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("tb")
			ST.target = nil
		end
		if hcfg.enabled and ctx.now >= ST.next_illu_t then
			local want_farm = hcfg.illusion_farm
			local want_hud = cfg.v.overlay.enabled and cfg.v.overlay.farm_hud and (want_farm or not cfg.v.utility.illusion_farm)
			if want_farm or want_hud then
				ST.next_illu_t = ctx.now + 0.22
				local list = farm_core.collect_farm_illusions(ctx)
				if want_farm and #list > 0 then
					farm_core.run_summons(me, list, ctx, {
						key = "tb_illusions",
						mode = hcfg.illusion_farm_mode or 1,
						max_dist = hcfg.illusion_farm_range or 3500,
						tiers = hcfg.illusion_farm_tiers,
						dodge_stomp = true,
						pull_low_hp = false,
					})
				elseif want_hud then
					farm_core.update_idle_summary("tb_illusions", list, ctx.now, hcfg.illusion_farm_mode or 1)
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)
	local target = combat.acquire_target(me, ctx, hcfg, "tb")
	ST.target = target
	if now >= ST.next_illu_t and ctx.me_player ~= nil then
		ST.next_illu_t = now + 0.22
		local list = farm_core.collect_farm_illusions(ctx)
		farm_core.on_combo_active("tb_illusions", list, now)
		if target ~= nil and hcfg.micro_illusions then
			for i = 1, #list do
				orders.attack(ctx.me_player, list[i], target, orders.PRIO.COMBO, 0.12, 0.20, false, "x6_tb_illu")
			end
		end
	end
	if combat.is_unit_busy(me) then return end
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 420,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local tgt_hp_pct = ((Entity.GetHealth(target) or 1) / math.max(1, Entity.GetMaxHealth(target) or 1)) * 100
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local rooted = NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_ROOTED)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and hp_pct <= (hcfg.sunder_hp or 28) and tgt_hp_pct >= (hp_pct + 22)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 475) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.35
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_tb_r") then
						combat.guard_cast(me, ab_r, now, 0.45)
						return
					end
				end
			end
		end

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not NPC.HasModifier(me, K.MOD_META)
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) and dist <= 950 then
			if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_tb_e") then
				combat.guard_cast(me, ab_e, now, 0.35)
				return
			end
		end

		local ab_zl = NPC.GetAbility(me, K.ZEAL)
		if combat.is_ability_enabled(hcfg, K.ZEAL) and hp_pct >= 35
			and combat.ability_ready(me, ab_zl, mana) and not combat.is_guarded(me, ab_zl, now) and dist <= 750 then
			if orders.cast_no_target(me, ab_zl, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_tb_zl") then
				combat.guard_cast(me, ab_zl, now, 0.35)
				return
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana)
			and not combat.is_guarded(me, ab_w, now) and dist <= 900 then
			local cp = Ability.GetCastPoint(ab_w, true) or 0.15
			if orders.cast_no_target(me, ab_w, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_tb_w") then
				combat.guard_cast(me, ab_w, now, 0.35)
				return
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not bkb_on
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 700) + bonus
			if dist <= q_rng + 150 then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.3
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
				if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_tb_q") then
					combat.guard_cast(me, ab_q, now, 0.35)
					return
				end
			end
		end

		local ab_wv = NPC.GetAbility(me, K.WAVE)
		if combat.is_ability_enabled(hcfg, K.WAVE) and not rooted and not bkb_on
			and combat.ability_ready(me, ab_wv, mana) and not combat.is_guarded(me, ab_wv, now) then
			if dist <= 950 + bonus then
				local cp = Ability.GetCastPoint(ab_wv, true) or 0.3
				local pos = combat.clamp_pos(ux, uy, uz, tx, ty, uz, 950 + bonus)
				if orders.cast_position(me, ab_wv, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_tb_wv") then
					combat.guard_cast(me, ab_wv, now, 0.40)
					return
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_order(data)
	if data ~= nil and data.identifier ~= nil and data.identifier ~= "" then return true end
	if data ~= nil and data.npc ~= nil and NPC.IsIllusion(data.npc) and ctx_mod.me ~= nil and Entity.IsSameTeam(data.npc, ctx_mod.me) then
		farm_core.pause_unit(data.npc, ctx_mod.now + 2.5)
	end
	return true
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.terrorblade
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Terrorblade")
end

function M.on_deactivate()
	combat.release_target("tb")
	ST.target = nil
	ST.next_illu_t = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
