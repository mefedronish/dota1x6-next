local cfg = use("core.cfg")
local combat = use("heroes.combat_core")

local M = {}

local K = {
	AB_BEH = Enum.AbilityBehavior,
	MOD_ST = Enum.ModifierState,
	DMG_MAG = Enum.DamageTypes.DAMAGE_TYPE_MAGICAL,
	SKIP_EXACT = {
		custom_ability_observer = true,
		custom_ability_sentry = true,
		custom_ability_smoke = true,
		custom_ability_dust = true,
		mid_teleport = true,
		ability_capture = true,
		high_five = true,
		high_five_custom = true,
		donate_pet_ability = true,
		custom_bkb_effects = true,
		custom_general_talents = true,
		generic_aoe_damage = true,
		twin_gate_portal_warp = true,
		abyssal_underlord_portal_warp = true,
		ability_lamp_use = true,
		ability_pluck_famango = true,
		generic_hidden = true,
	},
	SKIP_PATTERNS = {
		"custom_ability_",
		"tpscroll",
		"twin_gate",
		"portal",
		"special_bonus",
		"attribute_bonus",
	},
}

local ST = {
	target = nil,
	spells = {},
	next_scan_t = 0,
	last_me = nil,
}

local function should_skip_name(name)
	if K.SKIP_EXACT[name] then return true end
	for i = 1, #K.SKIP_PATTERNS do
		if name:find(K.SKIP_PATTERNS[i], 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function scan_spells(me, now)
	if me == ST.last_me and now < ST.next_scan_t then return ST.spells end
	ST.last_me = me
	ST.next_scan_t = now + 0.25

	local list = ST.spells
	local n = 0
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(me, i)
		if ab ~= nil and Ability.GetLevel(ab) > 0 and not Ability.IsHidden(ab) and not Ability.IsPassive(ab, false) then
			local beh = Ability.GetBehavior(ab, false) or 0
			if (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_TOGGLE) == 0
				and (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_CHANNELLED) == 0 then
				local name = Ability.GetName(ab) or ""
				if not should_skip_name(name) then
					n = n + 1
					list[n] = ab
				end
			end
		end
	end
	for i = n + 1, #list do list[i] = nil end
	return list
end

function M.on_update(ctx)
	if not ctx.in_game or not ctx.me_alive or ctx.me == nil then
		ST.target = nil
		return
	end

	local hcfg = cfg.v.heroes.universal
	if not combat.is_key_down(hcfg) then
		if ST.target ~= nil then
			combat.release_target("uni")
			ST.target = nil
		end
		return
	end

	local me = ctx.me
	combat.mark_combo_active(ctx.now)
	local target = combat.acquire_target(me, ctx, hcfg, "uni")
	ST.target = target
	if target == nil then return end
	if combat.is_unit_busy(me) then return end

	if combat.use_items(me, target, ctx, hcfg, { magic_hero = false }) then
		return
	end

	if hcfg.use_spells and combat.can_cast_spells(me) then
		local mana = NPC.GetMana(me) or 0
		local bonus = NPC.GetCastRangeBonus(me) or 0
		local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
		local dist = combat.unit_dist(me, target)
		local bkb_on = combat.is_bkb(target)
		local untargetable = NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE)
			or NPC.HasState(target, K.MOD_ST.MODIFIER_STATE_UNTARGETABLE_ENEMY)
		local linken_ready, block_rem, has_reflect = combat.spell_defense(target, ctx.now)
		local list = scan_spells(me, ctx.now)
		if not untargetable and linken_ready and not has_reflect and combat.try_break_linken(me, target, ctx, hcfg, nil, list) then return end

		for i = 1, #list do
			local ab = list[i]
			if combat.ability_ready(me, ab, mana) and not combat.is_guarded(me, ab, ctx.now) then
				local skip = false
				if hcfg.skip_ult and Ability.IsUltimate(ab) then skip = true end
				if bkb_on and Ability.GetDamageType(ab) == K.DMG_MAG then skip = true end
				local name = Ability.GetName(ab) or ""
				if not combat.is_ability_enabled(hcfg, name) then skip = true end
				if name:find("blink", 1, true) ~= nil and dist < 450 then skip = true end

				if not skip then
					local beh = Ability.GetBehavior(ab, false) or 0
					local is_unit = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) ~= 0
					local is_point = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_POINT) ~= 0
					local is_no_tgt = (beh & K.AB_BEH.DOTA_ABILITY_BEHAVIOR_NO_TARGET) ~= 0
					local cr = Ability.GetCastRange(ab) or 0
					local eff_r = is_no_tgt and (cr > 0 and cr or 450) or (cr + bonus + hull)

					if dist <= eff_r then
						if is_unit and not is_point and untargetable then skip = true end
						if is_unit and (has_reflect or block_rem > 0 or (linken_ready and hcfg.break_linken)) then skip = true end
						if not skip then
							local cp = Ability.GetCastPoint(ab, true) or 0
							local pred = combat.predict_pos(target, math.min(0.5, cp + (ctx.ping or 0)))
							if combat.cast_auto(me, ab, target, pred, ctx) then
								combat.guard_cast(me, ab, ctx.now, 0.25)
								return
							end
						end
					end
				end
			end
		end
	end

	combat.orbwalk(me, target, ctx, hcfg)
end

function M.on_draw(ctx)
	if not ctx.in_game or ST.target == nil then return end
	local hcfg = cfg.v.heroes.universal
	if not hcfg.draw_target then return end
	combat.draw_target(ctx.me, ST.target, hcfg, "Combo")
end

function M.on_deactivate()
	combat.release_target("uni")
	ST.target = nil
	ST.spells = {}
	ST.last_me = nil
end

function M.on_game_end()
	M.on_deactivate()
end

return M
