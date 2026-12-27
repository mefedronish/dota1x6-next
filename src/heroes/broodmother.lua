local cfg = use("core.cfg")
local ctx_mod = use("core.ctx")
local orders = use("core.orders")
local farm_core = use("core.farm_core")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	Q = "broodmother_insatiable_hunger_custom",
	W = "broodmother_spin_web_custom",
	W_LEG = "broodmother_spin_web_custom_legendary",
	R = "broodmother_spawn_spiderlings_custom",
	SHARD = "broodmother_shard_ability_custom",
	MOD_HUNG = "modifier_broodmother_insatiable_hunger_custom",
	MOD_WEB = "modifier_broodmother_spin_web_custom_buff",
	SPIDER_CUSTOM = "npc_dota_broodmother_spiderling_custom",
	SPIDER_VANILLA = "npc_dota_broodmother_spiderling",
}

local ST = {
	target = nil,
	next_sp_t = 0,
}

local function collect_spiders(me, player)
	local out = {}
	local n = 0
	local npcs = NPCs.GetAll()
	for i = 1, #npcs do
		local u = npcs[i]
		if u ~= nil and u ~= me and Entity.IsAlive(u) and Entity.IsSameTeam(u, me) then
			local uname = NPC.GetUnitName(u)
			if uname == K.SPIDER_CUSTOM or uname == K.SPIDER_VANILLA then
				local owner = Entity.GetOwner(u)
				if owner == me or owner == player then
					n = n + 1
					out[n] = u
				end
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

	local hcfg = cfg.v.heroes.broodmother
	local me = ctx.me
	local now = ctx.now
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("brood")
			ST.target = nil
		end
		if hcfg.enabled and now >= ST.next_sp_t then
			local want_farm = hcfg.spider_farm
			local want_hud = cfg.v.overlay.enabled and cfg.v.overlay.farm_hud
			if want_farm or want_hud then
				ST.next_sp_t = now + 0.22
				local list, n = collect_spiders(me, ctx.me_player)
				if want_farm and n > 0 then
					farm_core.run_summons(me, list, ctx, {
						key = "bm_spiders",
						mode = hcfg.spider_farm_mode or 0,
						max_dist = hcfg.spider_farm_range or 3000,
						tiers = hcfg.spider_farm_tiers,
						dodge_stomp = true,
						pull_low_hp = false,
					})
				elseif want_hud then
					farm_core.update_idle_summary("bm_spiders", list, now, hcfg.spider_farm_mode or 0)
				end
			end
		end
		return
	end

	combat.mark_combo_active(now)
	local target = combat.acquire_target(me, ctx, hcfg, "brood")
	ST.target = target
	if now >= ST.next_sp_t and ctx.me_player ~= nil then
		ST.next_sp_t = now + 0.22
		local list, n = collect_spiders(me, ctx.me_player)
		farm_core.on_combo_active("bm_spiders", list, now)
		if target ~= nil and hcfg.micro_spiders then
			for i = 1, n do
				orders.attack(ctx.me_player, list[i], target, orders.PRIO.COMBO, 0.12, 0.20, false, "x6_bm_sp")
			end
		end
	end
	if combat.is_unit_busy(me) then return end
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = false,
		use_eblade = false,
		blink_offset = 150,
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

		local ab_q = NPC.GetAbility(me, K.Q)
		if combat.is_ability_enabled(hcfg, K.Q) and not NPC.HasModifier(me, K.MOD_HUNG)
			and combat.ability_ready(me, ab_q, mana) and not combat.is_guarded(me, ab_q, now) and dist <= 750 then
			local cp = Ability.GetCastPoint(ab_q, true) or 0.2
			if orders.cast_no_target(me, ab_q, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bm_q") then
				combat.guard_cast(me, ab_q, now, 0.35)
				return
			end
		end

		local ab_w = NPC.GetAbility(me, K.W)
		if combat.is_ability_enabled(hcfg, K.W) and not NPC.HasModifier(me, K.MOD_WEB)
			and combat.ability_ready(me, ab_w, mana) and not combat.is_guarded(me, ab_w, now) and dist <= 1150 then
			local cp = Ability.GetCastPoint(ab_w, true) or 0.4
			local pos = combat.clamp_pos(ux, uy, uz, tx, ty, uz, 1150 + bonus)
			if orders.cast_position(me, ab_w, pos, orders.PRIO.COMBO, cp + ping + 0.04, 0.12, false, "x6_bm_w") then
				combat.guard_cast(me, ab_w, now, 0.60)
				return
			end
		end

		local ab_sh = NPC.GetAbility(me, K.SHARD)
		if combat.is_ability_enabled(hcfg, K.SHARD) and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_sh, mana) and not combat.is_guarded(me, ab_sh, now) then
			local sh_rng = combat.cast_range(ab_sh, 850) + bonus + hull
			if dist <= sh_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_sh) then return end
				elseif not linken_ready then
					if orders.cast_vector_target(ctx.me_player, me, ab_sh, target, Vector(ux, uy, uz), orders.PRIO.COMBO, 0.14 + ping, 0.08, false, "x6_bm_sh") then
						combat.guard_cast(me, ab_sh, now, 0.35)
						return
					end
				end
			end
		end

		local ab_r = NPC.GetAbility(me, K.R)
		if combat.is_ability_enabled(hcfg, K.R) and not bkb_on and not untargetable and not has_reflect and block_rem <= 0
			and combat.ability_ready(me, ab_r, mana) and not combat.is_guarded(me, ab_r, now) then
			local r_rng = combat.cast_range(ab_r, 900) + bonus + hull
			if dist <= r_rng then
				if linken_ready and hcfg.break_linken then
					if combat.try_break_linken(me, target, ctx, hcfg, ab_r) then return end
				elseif not linken_ready then
					local cp = Ability.GetCastPoint(ab_r, true) or 0.2
					if orders.cast_target(me, ab_r, target, orders.PRIO.COMBO, cp + ping + 0.04, 0.08, false, "x6_bm_r") then
						combat.guard_cast(me, ab_r, now, 0.35)
						return
					end
				end
			end
		end

		local ab_wl = NPC.GetAbility(me, K.W_LEG)
		if combat.is_ability_enabled(hcfg, K.W_LEG) and not bkb_on
			and combat.ability_ready(me, ab_wl, mana) and not combat.is_guarded(me, ab_wl, now) and dist <= 750 then
			if orders.cast_position(me, ab_wl, Entity.GetAbsOrigin(target), orders.PRIO.COMBO, 0.20 + ping, 0.08, false, "x6_bm_wl") then
				combat.guard_cast(me, ab_wl, now, 0.35)
				return
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_order(data)
	if data ~= nil and data.identifier ~= nil and data.identifier ~= "" then return true end
	if data ~= nil and data.npc ~= nil then
		local uname = NPC.GetUnitName(data.npc)
		if uname == K.SPIDER_CUSTOM or uname == K.SPIDER_VANILLA then
			farm_core.pause_unit(data.npc, ctx_mod.now + 2.5)
		end
	end
	return true
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.broodmother
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Broodmother")
end

function M.on_deactivate()
	combat.release_target("brood")
	ST.target = nil
	ST.next_sp_t = 0
end

function M.on_game_end()
	M.on_deactivate()
end

return M
