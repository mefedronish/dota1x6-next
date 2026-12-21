local cfg = use("core.cfg")
local orders = use("core.orders")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	ORB_Q = "invoker_quas_custom",
	ORB_W = "invoker_wex_custom",
	ORB_E = "invoker_exort_custom",
	INVOKE = "invoker_invoke_custom",
	MOD_Q = "modifier_invoker_quas_custom",
	MOD_W = "modifier_invoker_wex_custom",
	MOD_E = "modifier_invoker_exort_custom",
	MOD_ALAC = "modifier_invoker_alacrity_custom",
	MOD_GHOST = "modifier_invoker_ghost_walk_custom",
	TORNADO = "invoker_tornado_custom",
	EMP = "invoker_emp_custom",
	METEOR = "invoker_chaos_meteor_custom",
	SUN = "invoker_sun_strike_custom",
	BLAST = "invoker_deafening_blast_custom",
	SNAP = "invoker_cold_snap_custom",
	ALAC = "invoker_alacrity_custom",
	FORGE = "invoker_forge_spirit_custom",
	WALL = "invoker_ice_wall_custom",
	LEG_BOOK = "it" .. "em_invoker_custom_legendary",
	MOD_LEG_BOOK = "modifier_invoker_invoke_custom_legendary",
	MOD_LEG_Q = "modifier_invoker_quas_7",
	MOD_LEG_W = "modifier_invoker_wex_7",
	MOD_LEG_E = "modifier_invoker_exort_7",
}

local REC = {
	TORNADO = { q = 1, w = 2, e = 0 },
	EMP = { q = 0, w = 3, e = 0 },
	METEOR = { q = 0, w = 1, e = 2 },
	SUN = { q = 0, w = 0, e = 3 },
	BLAST = { q = 1, w = 1, e = 1 },
	SNAP = { q = 3, w = 0, e = 0 },
	ALAC = { q = 0, w = 2, e = 1 },
	FORGE = { q = 1, w = 0, e = 2 },
	WALL = { q = 2, w = 0, e = 1 },
}

local ST = {
	target = nil,
	orb_next_t = 0,
	orb_cd_until = 0,
	last_atk_t = 0,
	combo_end_t = 0,
	recent_cast = {},
	book_active_until = 0,
	book_cd_until = 0,
	was_book_on = false,
}

local function find_leg_book(me)
	local book = NPC.GetItem(me, K.LEG_BOOK, true)
	if book ~= nil then return book end
	local neut = NPC.GetItemByIndex(me, 16)
	if neut ~= nil and Ability.GetName(neut) == K.LEG_BOOK then
		return neut
	end
	return nil
end

local function count_orbs(me)
	local cq, cw, ce = 0, 0, 0
	local mods = NPC.GetModifiers(me)
	if mods == nil then return 0, 0, 0 end
	for i = 1, #mods do
		local name = Modifier.GetName(mods[i])
		if name == K.MOD_Q then
			cq = cq + 1
		elseif name == K.MOD_W then
			cw = cw + 1
		elseif name == K.MOD_E then
			ce = ce + 1
		end
	end
	return cq, cw, ce
end

local function can_invoke_recipe(me, recipe, mana, ab_inv, ab_target)
	if ab_target == nil or ab_inv == nil then return false end
	if (Ability.GetCooldown(ab_target) or 0) > 0.1 then return false end
	if not combat.ability_ready(me, ab_inv, mana) then return false end
	if recipe.q > 0 then
		local oq = NPC.GetAbility(me, K.ORB_Q)
		if oq == nil or Ability.GetLevel(oq) <= 0 then return false end
	end
	if recipe.w > 0 then
		local ow = NPC.GetAbility(me, K.ORB_W)
		if ow == nil or Ability.GetLevel(ow) <= 0 then return false end
	end
	if recipe.e > 0 then
		local oe = NPC.GetAbility(me, K.ORB_E)
		if oe == nil or Ability.GetLevel(oe) <= 0 then return false end
	end
	local total_mana = (Ability.GetManaCost(ab_inv) or 0) + (Ability.GetManaCost(ab_target) or 0)
	return mana >= total_mana
end

local function is_invoked_ready(me, ab_name, mana, now)
	local ab = NPC.GetAbility(me, ab_name)
	if ab == nil or Ability.IsHidden(ab) or not Ability.IsActivated(ab) then return nil end
	if (Ability.GetCooldown(ab) or 0) > 0.05 then return nil end
	if now < (ST.recent_cast[ab_name] or 0) then return nil end
	if combat.is_guarded(me, ab, now) then return nil end
	if not combat.ability_ready(me, ab, mana) then return nil end
	return ab
end

local function can_invoke_spell(me, ab_name, recipe, mana, ab_inv, now)
	local ab = NPC.GetAbility(me, ab_name)
	if ab == nil or not Ability.IsHidden(ab) then return false end
	if (Ability.GetCooldown(ab) or 0) > 0.1 then return false end
	if now < (ST.recent_cast[ab_name] or 0) then return false end
	if combat.is_guarded(me, ab_inv, now) then return false end
	return can_invoke_recipe(me, recipe, mana, ab_inv, ab)
end

local function step_invoke(me, recipe, ab_inv, now, ping, book_on)
	local cq, cw, ce = count_orbs(me)
	if cq == recipe.q and cw == recipe.w and ce == recipe.e then
		if orders.cast_no_target(me, ab_inv, orders.PRIO.COMBO, 0.04, 0.05, false, "x6_inv_r") then
			combat.guard_cast(me, ab_inv, now, (book_on and 0.10 or 0.22) + ping)
			ST.orb_cd_until = now + (book_on and 0.04 or 0.08) + ping
			return true
		end
		return false
	end
	if now < ST.orb_cd_until then return true end
	local orb_name = nil
	if cq < recipe.q then
		orb_name = K.ORB_Q
	elseif cw < recipe.w then
		orb_name = K.ORB_W
	elseif ce < recipe.e then
		orb_name = K.ORB_E
	end
	if orb_name == nil then
		if recipe.q > 0 then
			orb_name = K.ORB_Q
		elseif recipe.w > 0 then
			orb_name = K.ORB_W
		else
			orb_name = K.ORB_E
		end
	end
	local orb_ab = NPC.GetAbility(me, orb_name)
	if orb_ab ~= nil and Ability.GetLevel(orb_ab) > 0 then
		if orders.cast_no_target(me, orb_ab, orders.PRIO.COMBO, 0.02, 0.04, false, "x6_inv_orb") then
			ST.orb_cd_until = now + (book_on and 0.035 or 0.06) + ping
			return true
		end
	end
	return false
end

local function run_auto_orbs(me, hcfg, now)
	if not hcfg.auto_orbs or now < ST.orb_next_t then return end
	if combat.is_combo_active(now) or (now - ST.combo_end_t) < 0.45 then return end
	if combat.is_unit_busy(me) or NPC.IsChannellingAbility(me) then return end
	if NPC.HasModifier(me, K.MOD_GHOST) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_INVISIBLE) then return end
	if not combat.can_cast_spells(me) then return end

	local attacking = NPC.IsAttacking(me)
	if attacking then ST.last_atk_t = now end

	local cq, cw, ce = count_orbs(me)
	local hp = Entity.GetHealth(me) or 1
	local max_hp = math.max(1, Entity.GetMaxHealth(me) or 1)
	local hp_pct = (hp / max_hp) * 100

	local ab_q = NPC.GetAbility(me, K.ORB_Q)
	local ab_w = NPC.GetAbility(me, K.ORB_W)
	local ab_e = NPC.GetAbility(me, K.ORB_E)

	local want_ab, cur_cnt = nil, 3
	if hp_pct <= (hcfg.orb_quas_hp or 60) and ab_q ~= nil and Ability.GetLevel(ab_q) > 0 then
		want_ab, cur_cnt = ab_q, cq
	elseif (attacking or (now - ST.last_atk_t) <= 0.45) and ab_e ~= nil and Ability.GetLevel(ab_e) > 0 then
		want_ab, cur_cnt = ab_e, ce
	elseif NPC.IsRunning(me) and ab_w ~= nil and Ability.GetLevel(ab_w) > 0 then
		want_ab, cur_cnt = ab_w, cw
	end

	if want_ab ~= nil and cur_cnt < 3 then
		if orders.cast_no_target(me, want_ab, orders.PRIO.UTILITY, 0.03, 0.08, false, "x6_inv_orb") then
			ST.orb_next_t = now + 0.12
		end
	end
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		ST.orb_next_t = 0
		ST.orb_cd_until = 0
		ST.last_atk_t = 0
		ST.combo_end_t = 0
		ST.recent_cast = {}
		ST.book_active_until = 0
		ST.book_cd_until = 0
		ST.was_book_on = false
		return
	end

	local hcfg = cfg.v.heroes.invoker
	local me = ctx.me
	local now = ctx.now
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("inv")
			ST.target = nil
			ST.combo_end_t = now
		end
		if hcfg.enabled then
			run_auto_orbs(me, hcfg, now)
		end
		return
	end

	combat.mark_combo_active(now)
	if combat.is_unit_busy(me) then return end

	local mana = NPC.GetMana(me) or 0
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local can_spell = combat.can_cast_spells(me)
	local ping = ctx.ping or 0
	local ab_inv = NPC.GetAbility(me, K.INVOKE)
	local book_on = NPC.HasModifier(me, K.MOD_LEG_BOOK) or (now < ST.book_active_until)
	if ST.was_book_on and not book_on then
		ST.recent_cast = {}
	end
	ST.was_book_on = book_on

	if can_spell then
		local b_tgt, b_rem = combat.find_banished_enemy(me, ctx, 1250)
		if b_tgt ~= nil then
			local b_pos = Entity.GetAbsOrigin(b_tgt)
			local bd = combat.unit_dist(me, b_tgt)
			local b_cands = {}
			if bd <= 950 + bonus and b_rem <= 2.15 + ping and b_rem >= 0.80 and combat.is_ability_enabled(hcfg, K.EMP) then
				b_cands[#b_cands + 1] = { name = K.EMP, rec = REC.EMP, fire = b_rem <= 2.08 + ping, pos = b_pos, tag = "x6_inv_empb" }
			end
			if b_rem <= 1.85 + ping and b_rem >= 1.05 and combat.is_ability_enabled(hcfg, K.SUN) then
				b_cands[#b_cands + 1] = { name = K.SUN, rec = REC.SUN, fire = b_rem <= 1.76 + ping, pos = b_pos, tag = "x6_inv_sunb" }
			end
			if bd <= 750 + bonus and b_rem <= 1.48 + ping and b_rem >= 0.75 and combat.is_ability_enabled(hcfg, K.METEOR) then
				b_cands[#b_cands + 1] = { name = K.METEOR, rec = REC.METEOR, fire = b_rem <= 1.38 + ping, pos = b_pos, tag = "x6_inv_metb" }
			end
			for i = 1, #b_cands do
				local c = b_cands[i]
				local ab = is_invoked_ready(me, c.name, mana, now)
				if ab ~= nil and c.fire then
					if orders.cast_position(me, ab, c.pos, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, c.tag) then
						combat.guard_cast(me, ab, now, 0.35)
						ST.recent_cast[c.name] = now + 0.65
						return
					end
				end
			end
			if hcfg.auto_invoke and ab_inv ~= nil then
				for i = 1, #b_cands do
					local c = b_cands[i]
					if can_invoke_spell(me, c.name, c.rec, mana, ab_inv, now) then
						if step_invoke(me, c.rec, ab_inv, now, ping, book_on) then return end
					end
				end
			end
		end
	end

	local target = combat.acquire_target(me, ctx, hcfg, "inv")
	ST.target = target
	if target == nil then return end

	if combat.use_items(me, target, ctx, hcfg, {
		magic_hero = true,
		use_eblade = true,
		blink_offset = 580,
	}) then
		return
	end

	if can_spell then
		local ux, uy, uz = Entity.GetAbsOriginXYZ(me)
		local tx, ty = Entity.GetAbsOriginXYZ(target)
		local dist = combat.dist2d(ux, uy, tx, ty)
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local bkb_on = combat.is_bkb(target)
		local disabled = combat.is_disabled(target)
		local untargetable = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)

		if hcfg.use_leg_book and dist <= 1000 and now >= ST.book_cd_until and not NPC.HasModifier(me, K.MOD_LEG_BOOK) then
			local book = find_leg_book(me)
			if book ~= nil and Ability.IsActivated(book) and combat.ability_ready(me, book, mana) and not combat.is_guarded(me, book, now) then
				if orders.cast_no_target(me, book, orders.PRIO.COMBO, 0.03, 0.06, false, "x6_inv_book") then
					combat.guard_cast(me, book, now, 0.50)
					ST.book_active_until = now + 10.0
					ST.book_cd_until = now + 11.0
					return
				end
			end
		end

		local has_q7 = NPC.HasModifier(me, K.MOD_LEG_Q)
		local has_w7 = NPC.HasModifier(me, K.MOD_LEG_W)
		local has_e7 = NPC.HasModifier(me, K.MOD_LEG_E)

		local cands = {}
		local function add_c(name, rec, fn)
			if combat.is_ability_enabled(hcfg, name) then
				cands[#cands + 1] = { name = name, rec = rec, fn = fn }
			end
		end

		if has_e7 and not bkb_on and dist <= 750 + bonus then
			add_c(K.METEOR, REC.METEOR, function(ab)
				local pred = combat.predict_pos(target, disabled and 0.04 or 0.35)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 700 + bonus)
				return orders.cast_position(me, ab, pos, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_met")
			end)
		end

		if has_w7 and not bkb_on and dist <= 950 + bonus then
			add_c(K.EMP, REC.EMP, function(ab)
				local pred = combat.predict_pos(target, disabled and 0.04 or 0.25)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 950 + bonus)
				return orders.cast_position(me, ab, pos, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_emp")
			end)
		end

		if not NPC.HasModifier(me, K.MOD_ALAC) and dist <= 850 then
			add_c(K.ALAC, REC.ALAC, function(ab)
				return orders.cast_target(me, ab, me, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_alac")
			end)
		end

		if dist <= 900 then
			add_c(K.FORGE, REC.FORGE, function(ab)
				return orders.cast_no_target(me, ab, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_frg")
			end)
		end

		if hcfg.tornado_open and not bkb_on and not disabled and dist <= 1300 and (has_q7 or not has_e7) then
			add_c(K.TORNADO, REC.TORNADO, function(ab)
				local pred = combat.predict_pos(target, math.min(0.65, 0.10 + (dist / 1000) + ping))
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 2000 + bonus)
				return orders.cast_position(me, ab, pos, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_torn")
			end)
		end

		if not bkb_on and not untargetable and not has_reflect and block_rem <= 0 and dist <= 1000 + bonus + hull then
			add_c(K.SNAP, REC.SNAP, function(ab)
				if linken_ready and hcfg.break_linken then
					return combat.try_break_linken(me, target, ctx, hcfg, ab)
				elseif not linken_ready then
					return orders.cast_target(me, ab, target, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_snap")
				end
				return false
			end)
		end

		if not has_e7 and not bkb_on and dist <= 750 + bonus and (disabled or has_q7 or dist <= 650) then
			add_c(K.METEOR, REC.METEOR, function(ab)
				local pred = combat.predict_pos(target, disabled and 0.04 or 0.45)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 700 + bonus)
				return orders.cast_position(me, ab, pos, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_met")
			end)
		end

		if not has_w7 and not bkb_on and dist <= 950 + bonus and (disabled or dist <= 750) then
			add_c(K.EMP, REC.EMP, function(ab)
				local pred = combat.predict_pos(target, disabled and 0.04 or 0.55)
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 950 + bonus)
				return orders.cast_position(me, ab, pos, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_emp")
			end)
		end

		if not bkb_on and dist <= 1000 + bonus then
			add_c(K.BLAST, REC.BLAST, function(ab)
				local pred = combat.predict_pos(target, disabled and 0.04 or math.min(0.45, 0.08 + (dist / 1100) + ping))
				local pos = combat.clamp_pos(ux, uy, uz, pred.x, pred.y, pred.z, 1000 + bonus)
				return orders.cast_position(me, ab, pos, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_blst")
			end)
		end

		if disabled and dist <= 1400 then
			add_c(K.SUN, REC.SUN, function(ab)
				return orders.cast_position(me, ab, Entity.GetAbsOrigin(target), orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_sun")
			end)
		end

		if not bkb_on and dist <= 380 and (NPC.GetTimeToFacePosition(me, Entity.GetAbsOrigin(target)) or 1.0) <= 0.12 then
			add_c(K.WALL, REC.WALL, function(ab)
				return orders.cast_no_target(me, ab, orders.PRIO.COMBO, 0.09 + ping, 0.06, false, "x6_inv_wall")
			end)
		end

		for i = 1, #cands do
			local c = cands[i]
			local ab = is_invoked_ready(me, c.name, mana, now)
			if ab ~= nil and c.fn(ab) then
				combat.guard_cast(me, ab, now, 0.40)
				ST.recent_cast[c.name] = now + 0.85
				return
			end
		end

		if hcfg.auto_invoke and ab_inv ~= nil then
			for i = 1, #cands do
				local c = cands[i]
				if can_invoke_spell(me, c.name, c.rec, mana, ab_inv, now) then
					if step_invoke(me, c.rec, ab_inv, now, ping, book_on) then return end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg, { skip_extra = true })
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.invoker
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Invoker")
end

function M.on_deactivate()
	combat.release_target("inv")
	ST.target = nil
	ST.orb_next_t = 0
	ST.orb_cd_until = 0
	ST.last_atk_t = 0
	ST.combo_end_t = 0
	ST.recent_cast = {}
	ST.book_active_until = 0
	ST.book_cd_until = 0
	ST.was_book_on = false
end

function M.on_game_end()
	M.on_deactivate()
end

return M
