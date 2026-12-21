local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "kunkka_torrent_custom",
	W = "kunkka_tidebringer_custom",
	E = "kunkka_x_marks_the_spot_custom",
	R = "kunkka_ghostship_custom",
	WAVE = "kunkka_tidal_wave_custom",
	CANNON = "kunkka_cannon_custom",
	MOD_X_CASTER = "modifier_kunkka_xmark_custom_caster",
}

local ST = {
	target = nil,
	x_pos = nil,
	x_tgt = nil,
	x_t = 0,
	ship_hit_t = 0,
	torrent_hit_t = 0,
}

local function clear_x()
	ST.x_pos = nil
	ST.x_tgt = nil
	ST.x_t = 0
	ST.ship_hit_t = 0
	ST.torrent_hit_t = 0
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		clear_x()
		return
	end

	local hcfg = cfg.v.heroes.kunkka
	local me = ctx.me
	local now = ctx.now
	local has_x = NPC.HasModifier(me, K.MOD_X_CASTER)
	if not has_x and (now - ST.x_t) > 0.6 then
		clear_x()
	end

	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("kunkka")
			ST.target = nil
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0
	local ux, uy, uz = Entity.GetAbsOriginXYZ(me)

	if can_spell and combat.is_ability_enabled(hcfg, K.Q) then
		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 1300) + bonus
			local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, q_rng)
			if b_tgt ~= nil then
				local cp = Ability.GetCastPoint(ab_q, true) or 0.4
				local delay = combat.special(ab_q, "delay", 1.6)
				local total_d = cp + delay + ping
				if b_rem <= total_d + 0.08 and b_rem >= total_d - 0.35 then
					if orders.cast_position(me, ab_q, Entity.GetAbsOrigin(b_tgt), orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_kk_qb") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end
		end
	end

	if hcfg.x_combo and can_spell and has_x and ST.x_pos ~= nil then
		local x_dist = combat.dist2d(ux, uy, ST.x_pos.x, ST.x_pos.y)
		local ab_e = NPC.GetAbility(me, K.E)
		local ab_r = NPC.GetAbility(me, K.R)
		local ab_q = NPC.GetAbility(me, K.Q)

		local hit_t = nil
		if ST.torrent_hit_t > (now - 0.08) then
			hit_t = ST.torrent_hit_t
		end
		if ST.ship_hit_t > (now - 0.08) and (hit_t == nil or ST.ship_hit_t < hit_t) then
			hit_t = ST.ship_hit_t
		end
		if hit_t ~= nil and ab_e ~= nil and not combat.is_guarded(me, ab_e, now) then
			local x_mod = NPC.GetModifier(me, K.MOD_X_CASTER)
			local x_rem = x_mod ~= nil and ((Modifier.GetDieTime(x_mod) or 0) - now) or 0
			if (hit_t - now) <= (0.24 + ping) or (x_rem > 0 and x_rem <= (0.22 + ping)) then
				if orders.cast_no_target(me, ab_e, orders.PRIO.COMBO, 0.06, 0.08, false, "x6_kk_er") then
					combat.guard_cast(me, ab_e, now, 0.35)
					ST.ship_hit_t = 0
					ST.torrent_hit_t = 0
					return
				end
			end
		end

		if ST.ship_hit_t <= now and combat.is_ability_enabled(hcfg, K.R)
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 1000) + bonus
			if x_dist <= r_rng then
				local cp_r = Ability.GetCastPoint(ab_r, true) or 0.3
				local ship_delay = combat.special(ab_r, "tooltip_delay", 3.1)
				if orders.cast_position(me, ab_r, ST.x_pos, orders.PRIO.COMBO, cp_r + ping + 0.04, 0.08, false, "x6_kk_rx") then
					combat.guard_cast(me, ab_r, now, 0.40)
					ST.ship_hit_t = now + cp_r + ship_delay
					return
				end
			end
		end

		if ST.torrent_hit_t <= now and combat.is_ability_enabled(hcfg, K.Q)
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
			local q_rng = combat.cast_range(ab_q, 1300) + bonus
			if x_dist <= q_rng then
				local cp_q = Ability.GetCastPoint(ab_q, true) or 0.4
				local q_delay = combat.special(ab_q, "delay", 1.6)
				if ST.ship_hit_t <= now or (ST.ship_hit_t - now) <= (cp_q + q_delay + 0.40) then
					if orders.cast_position(me, ab_q, ST.x_pos, orders.PRIO.COMBO, cp_q + ping + 0.04, 0.08, false, "x6_kk_qx") then
						combat.guard_cast(me, ab_q, now, 0.40)
						ST.torrent_hit_t = now + cp_q + q_delay
						return
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "kunkka")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 170,
	}) then
		return
	end

	if can_spell then
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		local ab_e = NPC.GetAbility(me, K.E)
		if not has_x and combat.is_ability_enabled(hcfg, K.E) and not bkb_on
			and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_e, mana) and not combat.is_guarded(me, ab_e, now) then
			local e_rng = combat.cast_range(ab_e, 700) + bonus + hull
			if dist <= e_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_e) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_e, true) or 0.2
					if orders.cast_target(me, ab_e, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_kk_e") then
						combat.guard_cast(me, ab_e, now, 0.35)
						ST.x_pos = Entity.GetAbsOrigin(target)
						ST.x_tgt = target
						ST.x_t = now
						ST.ship_hit_t = 0
						ST.torrent_hit_t = 0
						return
					end
				end
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) then
			local w_rng = combat.cast_range(ab_w, 350) + bonus + 150
			if dist <= w_rng then
				local cp = Ability.GetCastPoint(ab_w, true) or 0.1
				local pred = combat.predict_pos(target, 0.08)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, w_rng)
				if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.06, false, "x6_kk_w") then
					combat.guard_cast(me, ab_w, now, 0.25)
					return
				end
			end
		end

		local ab_wv = NPC.GetAbility(me, K.WAVE)
		if combat.is_ability_enabled(hcfg, K.WAVE) and not bkb_on and combat.ability_ready(me, ab_wv, mana) and not combat.is_guarded(me, ab_wv, now) then
			if dist <= 1100 then
				local cp = Ability.GetCastPoint(ab_wv, true) or 0.15
				local pred = combat.predict_pos(target, combat.is_disabled(target) and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 1100)
				if orders.cast_position(me, ab_wv, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_kk_wv") then
					combat.guard_cast(me, ab_wv, now, 0.35)
					return
				end
			end
		end

		local ab_cn = NPC.GetAbility(me, K.CANNON)
		if combat.is_ability_enabled(hcfg, K.CANNON) and not bkb_on and combat.ability_ready(me, ab_cn, mana) and not combat.is_guarded(me, ab_cn, now) then
			if dist <= 900 then
				if orders.cast_no_target(me, ab_cn, orders.PRIO.COMBO, 0.04, 0.08, false, "x6_kk_cn") then
					combat.guard_cast(me, ab_cn, now, 0.35)
					return
				end
			end
		end

		if not has_x and not bkb_on then
			local ab_q = NPC.GetAbility(me, K.Q)
			if combat.is_ability_enabled(hcfg, K.Q) and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) then
				local q_rng = combat.cast_range(ab_q, 1300) + bonus
				if dist <= q_rng then
					local cp = Ability.GetCastPoint(ab_q, true) or 0.4
					local lead = combat.is_disabled(target) and 0.05 or 0.90
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, q_rng)
					if orders.cast_position(me, ab_q, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_kk_q") then
						combat.guard_cast(me, ab_q, now, 0.40)
						return
					end
				end
			end

			local ab_r = NPC.GetAbility(me, K.R)
			if combat.is_ability_enabled(hcfg, K.R) and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
				local r_rng = combat.cast_range(ab_r, 1000) + bonus
				if dist <= r_rng and (combat.is_disabled(target) or dist <= 750) then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.3
					local lead = combat.is_disabled(target) and 0.15 or 1.20
					local pred = combat.predict_pos(target, lead)
					local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, r_rng)
					if orders.cast_position(me, ab_r, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_kk_r") then
						combat.guard_cast(me, ab_r, now, 0.45)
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
	local hcfg = cfg.v.heroes.kunkka
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Kunkka")
end

function M.on_deactivate()
	combat.release_target("kunkka")
	ST.target = nil
	clear_x()
end

function M.on_game_end()
	M.on_deactivate()
end

return M
