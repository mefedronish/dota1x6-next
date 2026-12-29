local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local orders = use("core.orders")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "enigma_malefice_custom",
	W = "enigma_demonic_conversion_custom",
	W_LEG = "enigma_demonic_conversion_custom_legendary",
	E = "enigma_midnight_pulse_custom",
	R = "enigma_black_hole_custom",
	R_LEG = "enigma_black_hole_custom_legendary",
	MOD_Q_LEG_ACTIVE = "modifier_enigma_malefice_custom_legendary",
	MOD_Q_DEBUFF = "modifier_enigma_malefice_custom",
	MOD_WL_CASTER = "modifier_enigma_demonic_conversion_custom_legendary_caster",
	MOD_WL_DELAY = "modifier_enigma_demonic_conversion_custom_legendary_delay",
	MOD_E_LEG = "modifier_enigma_midnight_7",
	MOD_E_CAN_PULL = "modifier_enigma_midnight_pulse_custom_can_channel",
	MOD_RL_ACTIVE = "modifier_enigma_black_hole_custom_legendary_active",
	EIDOLON_NAME = "npc_dota_lesser_eidolon_custom",
}

local ST = {
	target = nil,
	next_eid_t = 0,
	rl_sx = 0,
	rl_sy = 0,
	rl_dx = 0,
	rl_dy = 0,
	rl_t0 = 0,
	rl_max = 1500,
}

local function collect_eidolons(me, player)
	local out = {}
	local n = 0
	local npcs = NPCs.GetAll()
	for i = 1, #npcs do
		local u = npcs[i]
		if u ~= nil and u ~= me and Entity.IsAlive(u) and Entity.IsSameTeam(u, me)
			and NPC.GetUnitName(u) == K.EIDOLON_NAME then
			local owner = Entity.GetOwner(u)
			if owner == me or owner == player then
				n = n + 1
				out[n] = u
			end
		end
	end
	return out, n
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local me = ctx.me
	local hcfg = cfg.v.heroes.enigma
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("enigma")
			ST.target = nil
		end
		if hcfg.enabled and ctx.now >= ST.next_eid_t then
			local want_farm = hcfg.eidolon_farm
			local want_hud = cfg.v.overlay.enabled and cfg.v.overlay.farm_hud
			if want_farm or want_hud then
				ST.next_eid_t = ctx.now + 0.22
				local list, n = collect_eidolons(me, ctx.me_player)
				if want_farm and n > 0 then
					farm_core.run_summons(me, list, ctx, {
						key = "en_eidolons",
						mode = hcfg.eidolon_farm_mode or 0,
						max_dist = hcfg.eidolon_farm_range or 3000,
						tiers = hcfg.eidolon_farm_tiers,
						dodge_stomp = true,
						pull_low_hp = hcfg.eidolon_kiting ~= false,
					})
				elseif want_hud then
					farm_core.update_idle_summary("en_eidolons", list, ctx.now, hcfg.eidolon_farm_mode or 0)
				end
			end
		end
		return
	end

	local now = ctx.now
	combat.mark_combo_active(now)
	local target = combat.acquire_target(me, ctx, hcfg, "enigma")
	ST.target = target
	if now >= ST.next_eid_t and ctx.me_player ~= nil then
		ST.next_eid_t = now + 0.22
		local list, n = collect_eidolons(me, ctx.me_player)
		farm_core.on_combo_active("en_eidolons", list, now)
		if target ~= nil and hcfg.micro_eidolons then
			for i = 1, n do
				orders.attack(ctx.me_player, list[i], target, orders.PRIO.COMBO, 0.12, 0.20, false, "x6_en_eid")
			end
		end
	end
	if NPC.IsChannellingAbility(me) or combat.is_unit_busy(me) then return end

	if target == nil then return end

	local ab_rl = NPC.GetAbility(me, K.R_LEG)
	local mod_rl = NPC.GetModifier(me, K.MOD_RL_ACTIVE)
	if mod_rl ~= nil and ab_rl ~= nil and combat.is_ability_enabled(hcfg, K.R_LEG)
		and Ability.IsReady(ab_rl) and not combat.is_guarded(me, ab_rl, now) then
		if ST.rl_dx ~= 0 or ST.rl_dy ~= 0 then
			local t_start = Modifier.GetCreationTime(mod_rl) or 0
			if t_start <= 0 then t_start = ST.rl_t0 end
			local elapsed = math.max(0, now - t_start)
			local speed = 1200
			local rad = 250
			local traveled = speed * (elapsed + (ctx.ping or 0) * 0.5)
			local tx, ty = Entity.GetAbsOriginXYZ(target)
			local rx, ry = tx - ST.rl_sx, ty - ST.rl_sy
			local along = rx * ST.rl_dx + ry * ST.rl_dy
			local perp = math.abs(rx * ST.rl_dy - ry * ST.rl_dx)
			local ox = ST.rl_sx + ST.rl_dx * traveled
			local oy = ST.rl_sy + ST.rl_dy * traveled
			local d_orb = combat.dist2d(ox, oy, tx, ty)
			if (d_orb <= rad * 0.85 and traveled >= along - 40)
				or (perp <= rad * 0.90 and traveled >= along - 25 and along > 0)
				or (traveled >= ST.rl_max - 60 and d_orb <= rad + 80) then
				if orders.cast_no_target(me, ab_rl, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_en_rl_det") then
					combat.guard_cast(me, ab_rl, now, 0.25)
					return
				end
			end
		end
	end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = false,
		blink_offset = 180,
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
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
		local ping = ctx.ping or 0

		local ab_e = NPC.GetAbility(me, K.E)
		if combat.is_ability_enabled(hcfg, K.E) and not bkb_on and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local can_pull = NPC.HasModifier(me, K.MOD_E_CAN_PULL)
			local has_e_leg = combat.has_talent(me, K.MOD_E_LEG)
			local e_rad = combat.special(ab_e, "radius", 550)
			local cp = Ability.GetCastPoint(ab_e, true) or 0.1
			if can_pull then
				if dist >= e_rad - 110 and dist <= e_rad + 25 then
					if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, cp + ping + 0.04, 0.06, false, "x6_en_e_pull") then
						combat.guard_cast(me, ab_e, now, 0.35)
						return
					end
				end
			elseif has_e_leg then
				if dist <= e_rad + 50 then
					if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_en_e") then
						combat.guard_cast(me, ab_e, now, 0.35)
						return
					end
				end
			else
				local e_rng = combat.cast_range(ab_e, 700) + bonus
				if dist <= e_rng then
					local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.20)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, e_rng)
					if orders.cast_position(me, ab_e, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_en_e") then
						combat.guard_cast(me, ab_e, now, 0.35)
						return
					end
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 350) + bonus
			if dist <= r_rng + 200 then
				local cp = Ability.GetCastPoint(ab_r, true) or 0.3
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.18)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
				if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.10, false, "x6_en_r") then
					combat.guard_cast(me, ab_r, now, 0.60)
					return
				end
			end
		end

		if mod_rl == nil and combat.is_ability_enabled(hcfg, K.R_LEG) and combat.ability_ready(me, ab_rl, mana) and not combat.is_guarded(me, ab_rl, now) then
			local rl_rng = combat.cast_range(ab_rl, 1500) + bonus
			if dist <= rl_rng then
				local cp = Ability.GetCastPoint(ab_rl, true) or 0.1
				local speed = 1200
				local lead = combat.is_disabled(target) and 0.04 or math.min(0.90, cp + ping + dist / speed)
				local pred = combat.predict_pos(target, lead)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, rl_rng)
				local vx, vy = pos.x - ux, pos.y - uy
				local vlen = math.sqrt(vx * vx + vy * vy)
				if vlen < 1 then
					vx, vy = tx - ux, ty - uy
					vlen = math.sqrt(vx * vx + vy * vy)
				end
				if vlen >= 1 then
					local dx, dy = vx / vlen, vy / vlen
					if orders.cast_position(me, ab_rl, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.06, false, "x6_en_rl") then
						ST.rl_sx, ST.rl_sy, ST.rl_dx, ST.rl_dy, ST.rl_t0, ST.rl_max = ux, uy, dx, dy, now + cp, rl_rng
						combat.guard_cast(me, ab_rl, now, cp + 0.06)
						return
					end
				end
			end
		end

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not combat.is_guarded(me, ab_q, now) then
			if NPC.HasModifier(me, K.MOD_Q_LEG_ACTIVE) then
				if ab_q ~= nil and Ability.IsReady(ab_q) then
					local q_mod = NPC.GetModifier(target, K.MOD_Q_DEBUFF)
					if q_mod ~= nil then
						local stacks = Modifier.GetStackCount(q_mod) or 0
						local die_t = Modifier.GetDieTime(q_mod) or 0
						local rem = die_t > 0 and (die_t - now) or 0
						local need = hcfg.q_leg_stacks or 12
						if stacks >= need or (stacks >= 1 and rem > 0 and rem <= 0.35) then
							if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, 0.14, 0.08, false, "x6_en_q_det") then
								combat.guard_cast(me, ab_q, now, 0.35)
								return
							end
						end
					end
				end
			elseif not bkb_on and not untargetable and not has_reflect and block_rem <= 0
				and combat.ability_ready(me, ab_q, mana) then
				local q_rng = combat.cast_range(ab_q, 550) + bonus + hull
				if dist <= q_rng then
					if linken_ready and hcfg.break_linken then
						if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
					elseif not linken_ready then
						local cp = Ability.GetCastPoint(ab_q, true) or 0.3
						if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_en_q") then
							combat.guard_cast(me, ab_q, now, 0.35)
							return
						end
					end
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		local w_ready = ab_w ~= nil and combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana)
		if w_ready and not combat.is_guarded(me, ab_w, now) and dist <= 950 then
			local w_rng = combat.cast_range(ab_w, 400) + bonus
			local cp = Ability.GetCastPoint(ab_w, true) or 0.3
			local pos = combat.clamp_pos(ux, uy, uz, tx, ty, uz, w_rng)
			if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_en_w") then
				combat.guard_cast(me, ab_w, now, 0.45)
				return
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not w_ready and not bkb_on
			and not NPC.HasModifier(me, K.MOD_WL_CASTER) and not NPC.HasModifier(me, K.MOD_WL_DELAY)
			and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) and dist <= 750 then
			local cp = Ability.GetCastPoint(ab_wl, true) or 0.3
			if orders.cast_no_target(me, ab_wl, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_en_wl") then
				combat.guard_cast(me, ab_wl, now, 0.40)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_order(data)
	if data ~= nil and data.identifier ~= nil and data.identifier ~= "" then return true end
	if data ~= nil and data.npc ~= nil and NPC.GetUnitName(data.npc) == K.EIDOLON_NAME then
		farm_core.pause_unit(data.npc, ctx_mod.now + 2.5)
	end
	return true
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.enigma
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Enigma")
end

function M.on_deactivate()
	combat.release_target("enigma")
	ST.target = nil
	ST.next_eid_t = 0
	ST.rl_sx, ST.rl_sy, ST.rl_dx, ST.rl_dy, ST.rl_t0, ST.rl_max = 0, 0, 0, 0, 0, 1500
end

function M.on_game_end()
	M.on_deactivate()
end

return M
