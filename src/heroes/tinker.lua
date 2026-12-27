local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local ITEM_PFX = "it" .. "em_"

local K = {
	Q = "tinker_laser_custom",
	W = "tinker_march_of_the_machines_custom",
	E = "tinker_deploy_turrets_custom",
	R = "tinker_rearm_custom",
	MISSILES = "tinker_heat_seeking_missile_custom",
	SHARD = "tinker_warp_grenade_custom",
	MOD_REARM = "modifier_tinker_rearm_custom",
	MOD_W7_STACK = "modifier_tinker_march_of_the_machines_custom_legendary_stack",
	MOD_W7_CD = "modifier_tinker_march_of_the_machines_custom_legendary_cd",
	SOUL_RING_C = ITEM_PFX .. "soul_ring_custom",
	SOUL_RING = ITEM_PFX .. "soul_ring",
	ITEM_SLOTS = { 0, 1, 2, 3, 4, 5, 16 },
	REARM_ITEMS = {
		sheepstick = true,
		dagon = true,
		ethereal_blade = true,
		shivas_guard = true,
		alchemist_gold_shiva = true,
		starforge_seal = true,
		alchemist_gold_khanda = true,
		gungir = true,
		rod_of_atos = true,
		orchid = true,
		bloodthorn = true,
		blink = true,
		arcane_blink = true,
		overwhelming_blink = true,
		swift_blink = true,
	},
}

local ST = {
	target = nil,
}

local function has_item_on_cd(me)
	for i = 1, #K.ITEM_SLOTS do
		local it = NPC.GetItemByIndex(me, K.ITEM_SLOTS[i])
		if it ~= nil and Item.IsItemEnabled(it) then
			local key = combat.normalize_name(Ability.GetName(it))
			if K.REARM_ITEMS[key] and (Ability.GetCooldown(it) or 0) > 0.6 then
				return true
			end
		end
	end
	return false
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.tinker
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("tk")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	combat.mark_combo_active(ctx.now)
	local target = combat.acquire_target(me, ctx, hcfg, "tk")
	ST.target = target
	if target == nil then return end
	if NPC.HasModifier(me, K.MOD_REARM) or combat.is_unit_busy(me) or orders.has_pending_vec() then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		stagger_cc = true,
		blink_offset = 420,
	}) then
		return
	end

	if combat.can_cast_spells(me) then
		local now = ctx.now
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty, tz = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local mana = NPC.GetMana(me) or 0
		local max_mana = math.max(1, NPC.GetMaxMana(me) or 1)
		local mana_pct = (mana / max_mana) * 100
		local bonus = NPC.GetCastRangeBonus(me) or 0
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_q = NPC.GetAbility(me, K.Q)
		local ab_w = NPC.GetAbility(me, K.W)
		local ab_e = NPC.GetAbility(me, K.E)
		local ab_r = NPC.GetAbility(me, K.R)
		local ab_m = NPC.GetAbility(me, K.MISSILES)
		local ab_sh = NPC.GetAbility(me, K.SHARD)

		local w_beh = ab_w ~= nil and (Ability.GetBehavior(ab_w, false) or 0) or 0
		local is_w7 = ab_w ~= nil and (combat.has_talent(me, "modifier_tinker_march_7")
			or (w_beh & Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING) ~= 0)
		local m_w7 = is_w7 and NPC.GetModifier(me, K.MOD_W7_STACK) or nil
		local w7_charged = is_w7 and m_w7 ~= nil and (Modifier.GetStackCount(m_w7) or 0) >= 5
			and not NPC.HasModifier(me, K.MOD_W7_CD)

		local function cast_tinker_w()
			if bkb_on or not combat.is_ability_enabled(hcfg, K.W)
				or not combat.ability_ready(me, ab_w, mana) or combat.is_guarded(me, ab_w, now) then
				return false
			end
			local cp = Ability.GetCastPoint(ab_w, true) or 0.3
			if is_w7 then
				local w_rng = combat.cast_range(ab_w, 900) + bonus
				local pred = combat.predict_pos(target, 0.35 + (ctx.ping or 0))
				if combat.dist2d(ux, uy, pred.x, pred.y) > w_rng + 150 then
					return false
				end
				local start_pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
				local dx, dy
				if NPC.IsRunning(target) and not combat.is_disabled(target) then
					local _, yaw = Entity.GetRotationPYR(target)
					local rad = math.rad(yaw or 0)
					dx, dy = math.cos(rad), math.sin(rad)
				else
					dx, dy = pred.x - ux, pred.y - uy
					local len = math.max(1, math.sqrt(dx * dx + dy * dy))
					dx, dy = dx / len, dy / len
				end
				local dir_pos = Vector(start_pos.x + dx * 260, start_pos.y + dy * 260, start_pos.z)
				if orders.cast_vector_pos(ctx.me_player, me, ab_w, start_pos, dir_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.10, 0.12, false, "x6_tk_w7") then
					combat.guard_cast(me, ab_w, now, 0.40)
					return true
				end
				return false
			end
			if dist <= 1050 then
				local dx, dy = tx - ux, ty - uy
				local d = math.max(1, math.sqrt(dx * dx + dy * dy))
				local w_pos = Vector(ux + dx / d * 200, uy + dy / d * 200, tz)
				if orders.cast_position(me, ab_w, w_pos, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_tk_w") then
					combat.guard_cast(me, ab_w, now, 0.30)
					return true
				end
			end
			return false
		end

		if w7_charged and cast_tinker_w() then
			return
		end

		if not bkb_on and combat.is_ability_enabled(hcfg, K.MISSILES)
			and combat.ability_ready(me, ab_m, mana) and not combat.is_guarded(me, ab_m, now)
			and dist <= 1500 + bonus then
			if orders.cast_no_target(me, ab_m, orders.PRIO.COMBO, 0.04, 0.04, false, "x6_tk_m") then
				combat.guard_cast(me, ab_m, now, 0.25)
				return
			end
		end

		if not bkb_on and combat.is_ability_enabled(hcfg, K.Q)
			and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 700) + bonus + hull
			if dist <= q_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_q) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.4
					local turn = NPC.GetTimeToFace(me, target) or 0
					if orders.cast_target(me, ab_q, target, orders.PRIO.COMBO, cp + turn + (ctx.ping or 0) + 0.04, 0.06, false, "x6_tk_q") then
						combat.guard_cast(me, ab_q, now, 0.30)
						return
					end
				end
			end
		end

		if not bkb_on and combat.is_ability_enabled(hcfg, K.E)
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local e_rng = combat.cast_range(ab_e, 800) + bonus
			if dist <= e_rng then
				local pred = combat.predict_pos(target, 0.20 + (ctx.ping or 0))
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, e_rng)
				if orders.cast_position(me, ab_e, pos, orders.PRIO.COMBO, 0.16 + (ctx.ping or 0), 0.06, false, "x6_tk_e") then
					combat.guard_cast(me, ab_e, now, 0.25)
					return
				end
			end
		end

		if cast_tinker_w() then
			return
		end

		if not bkb_on and combat.is_ability_enabled(hcfg, K.SHARD)
			and not untargetable and not has_reflect and block_rem <= 0 and not linken_ready
			and combat.ability_ready(me, ab_sh, mana) and not combat.is_guarded(me, ab_sh, now) then
			local sh_rng = combat.cast_range(ab_sh, 700) + bonus + hull
			if dist <= sh_rng and (dist <= 500 or not combat.is_disabled(target)) then
				local cp = Ability.GetCastPoint(ab_sh, true) or 0.2
				if orders.cast_target(me, ab_sh, target, orders.PRIO.COMBO, cp + (ctx.ping or 0) + 0.04, 0.06, false, "x6_tk_sh") then
					combat.guard_cast(me, ab_sh, now, 0.25)
					return
				end
			end
		end

		if ab_r ~= nil and combat.is_ability_enabled(hcfg, K.R) and not combat.is_guarded(me, ab_r, now)
			and Ability.GetLevel(ab_r) > 0 and Ability.IsReady(ab_r) and Ability.IsActivated(ab_r)
			and mana_pct >= (hcfg.rearm_mana_pct or 18) then
			local safe_ok = not hcfg.safe_rearm
				or dist >= 320
				or combat.is_disabled(target)
				or combat.is_bkb(me)
				or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_SILENCED)
				or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_DISARMED)
			if safe_ok then
				local need_rearm = (ab_q ~= nil and (Ability.GetCooldown(ab_q) or 0) > 0.6)
					or (ab_w ~= nil and (Ability.GetCooldown(ab_w) or 0) > 0.6)
					or (ab_m ~= nil and (Ability.GetCooldown(ab_m) or 0) > 0.6)
					or (ab_e ~= nil and (Ability.GetCooldown(ab_e) or 0) > 0.6)
					or has_item_on_cd(me)
				if need_rearm then
					local r_castable = Ability.IsCastable(ab_r, mana)
					if hcfg.use_items and combat.is_item_enabled("soul_ring") and (mana_pct < 92 or not r_castable)
						and not NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_MUTED) then
						local hp = Entity.GetHealth(me) or 0
						local hp_pct = (hp / math.max(1, Entity.GetMaxHealth(me) or 1)) * 100
						if hp_pct >= 35 and hp > 250 then
							local sr = NPC.GetItem(me, K.SOUL_RING_C, true) or NPC.GetItem(me, K.SOUL_RING, true)
							if sr ~= nil and Item.IsItemEnabled(sr) and Ability.IsReady(sr) and not combat.is_guarded(me, sr, now) then
								if orders.cast_no_target(me, sr, orders.PRIO.COMBO, 0.03, 0.04, false, "x6_tk_sr") then
									combat.guard_cast(me, sr, now, 0.40)
									return
								end
							end
						end
					end
					if r_castable and orders.cast_no_target(me, ab_r, orders.PRIO.COMBO, 0.25, 0.15, false, "x6_tk_r") then
						combat.guard_cast(me, ab_r, now, 0.55)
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
	local hcfg = cfg.v.heroes.tinker
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Tinker")
end

function M.on_deactivate()
	combat.release_target("tk")
	ST.target = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
