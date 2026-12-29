local cfg = use("core.cfg")
local net = use("core.net")
local combat = use("heroes.combat_core")

local M = {}

local ITEM_PFX = "it" .. "em_"

local K = {
	ZUUS_RANGE_KEY = "damage_range",
	EB_CUSTOM = ITEM_PFX .. "ethereal_blade_custom",
	EB_VANILLA = ITEM_PFX .. "ethereal_blade",
	VEIL_CUSTOM = ITEM_PFX .. "veil_of_discord_custom",
	VEIL_VANILLA = ITEM_PFX .. "veil_of_discord",
	MOD_SPELL_AMP = Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
	MOD_SPELL_AMP_UNIQ = Enum.ModifierFunction.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE_UNIQUE,
	MOD_INC_DMG = Enum.ModifierFunction.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
	MOD_INC_PHYS = Enum.ModifierFunction.MODIFIER_PROPERTY_INCOMING_PHYSICAL_DAMAGE_PERCENTAGE,
	MOD_OUT_DMG = Enum.ModifierFunction.MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE,
	MOD_INC_SPELL_CONST = Enum.ModifierFunction.MODIFIER_PROPERTY_INCOMING_SPELL_DAMAGE_CONSTANT,
	MOD_INC_DMG_CONST = Enum.ModifierFunction.MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT,
	MOD_INVIS = Enum.ModifierState.MODIFIER_STATE_INVISIBLE,
	DMG_PURE = Enum.DamageTypes.DAMAGE_TYPE_PURE,
	ZUUS_R1 = { 0.12, 0.18, 0.24 },
	LINA_R1 = { 0.04, 0.06, 0.08 },
	SNIPER_R2 = { 0.80, 1.20, 1.60 },
	UNKILLABLE_MODS = {
		modifier_dazzle_shallow_grave_custom = true,
		modifier_dazzle_shallow_grave = true,
		modifier_abaddon_borrowed_time_custom = true,
		modifier_abaddon_borrowed_time = true,
		modifier_oracle_false_promise_timer = true,
		modifier_troll_warlord_battle_trance_custom = true,
		modifier_troll_warlord_battle_trance = true,
		[ITEM_PFX .. "aeon_disk_custom_proc"] = true,
		["modifier_" .. ITEM_PFX .. "aeon_disk_buff"] = true,
	},
	BIG_HEAL_MODS = {
		["modifier_" .. ITEM_PFX .. "satanic_unholy"] = true,
		["modifier_" .. ITEM_PFX .. "satanic_custom_active"] = true,
		["modifier_" .. ITEM_PFX .. "alchemist_gold_satanic_active"] = true,
		["modifier_" .. ITEM_PFX .. "bloodstone_active"] = true,
		["modifier_" .. ITEM_PFX .. "bloodstone_custom_buff"] = true,
		modifier_alchemist_chemical_rage_custom = true,
	},
}

local C = {
	BG_DARK = Color(14, 16, 22, 220),
	BG_KILL = Color(72, 16, 20, 232),
	BD_KILL = Color(255, 78, 86, 240),
	TX_KILL = Color(255, 225, 225, 255),
	BG_WARN = Color(62, 42, 12, 220),
	BD_WARN = Color(250, 190, 68, 230),
	TX_WARN = Color(255, 232, 165, 255),
	BG_CYAN = Color(12, 44, 58, 225),
	BD_CYAN = Color(78, 214, 245, 235),
	TX_CYAN = Color(210, 248, 255, 255),
	BAR_OK = Color(76, 214, 122, 245),
	BAR_MID = Color(245, 196, 66, 245),
	BAR_HOT = Color(255, 72, 72, 245),
	TX_WHITE = Color(248, 250, 255, 255),
}

local ST = {
	font = nil,
	last_hero_name = nil,
	handler = nil,
	txt_sz = {},
	txt_sz_n = 0,
}

local function ensure_font()
	if ST.font == nil then
		ST.font = Render.LoadFont("Segoe UI", Enum.FontCreate.FONTFLAG_ANTIALIAS | Enum.FontCreate.FONTFLAG_DROPSHADOW, Enum.FontWeight.BOLD)
	end
	return ST.font
end

local function draw_badge(x, y, txt, bg, bd, tx, font_sz)
	local sz = font_sz or 10
	local font = ensure_font()
	local bucket = ST.txt_sz[sz]
	if bucket == nil then
		bucket = {}
		ST.txt_sz[sz] = bucket
	end
	local ts = bucket[txt]
	if ts == nil then
		if ST.txt_sz_n >= 128 then
			ST.txt_sz = {}
			ST.txt_sz_n = 0
			bucket = {}
			ST.txt_sz[sz] = bucket
		end
		ts = Render.TextSize(font, sz, txt)
		bucket[txt] = ts
		ST.txt_sz_n = ST.txt_sz_n + 1
	end
	local pw = ts.x + 10
	local ph = ts.y + 4
	local x0 = math.floor(x - pw * 0.5)
	local y0 = math.floor(y - ph)
	local p0 = Vec2(x0, y0)
	local p1 = Vec2(x0 + pw, y0 + ph)
	Render.FilledRect(p0, p1, bg, 3, Enum.DrawFlags.RoundCornersAll)
	Render.Rect(p0, p1, bd, 3, Enum.DrawFlags.RoundCornersAll, 1)
	Render.Text(font, sz, txt, Vec2(x0 + 5, y0 + 2), tx)
end

local function project_above(unit, extra_z)
	local x, y, z = Entity.GetAbsOriginXYZ(unit)
	local h_off = NPC.GetHealthBarOffset(unit, true) or 140
	local scr, vis = Render.WorldToScreen(Vector(x, y, z + h_off + (extra_z or 26)))
	if not vis then return nil end
	return scr
end

local function ab_ready_learned(me, name, fallback)
	local ab = NPC.GetAbility(me, name)
	if ab == nil and fallback ~= nil then
		ab = NPC.GetAbility(me, fallback)
	end
	if ab == nil or Ability.GetLevel(ab) <= 0 or not Ability.IsReady(ab) then
		return nil
	end
	return ab
end

local function spell_amp_mult(me)
	local b = NPC.GetBaseSpellAmp(me) or 0
	if b > 1 then b = b * 0.01 end
	local add = NPC.GetModifierProperty(me, K.MOD_SPELL_AMP) or 0
	local uniq = NPC.GetModifierPropertyHighest(me, K.MOD_SPELL_AMP_UNIQ) or 0
	return 1 + b + (add + uniq) * 0.01
end

local function incoming_mult(me, target, is_phys)
	local inc = NPC.GetModifierProperty(target, K.MOD_INC_DMG) or 0
	local inc_p = is_phys and (NPC.GetModifierProperty(target, K.MOD_INC_PHYS) or 0) or 0
	local out = NPC.GetModifierProperty(me, K.MOD_OUT_DMG) or 0
	local m = (1 + (inc + inc_p) * 0.01) * (1 + out * 0.01)
	return m > 0.05 and m or 0.05
end

local function flat_reduction(target, is_spell)
	local r = 0
	local c1 = NPC.GetModifierProperty(target, K.MOD_INC_DMG_CONST) or 0
	if c1 < 0 then r = r - c1 end
	if is_spell then
		local c2 = NPC.GetModifierProperty(target, K.MOD_INC_SPELL_CONST) or 0
		if c2 < 0 then r = r - c2 end
	end
	return r
end

local function get_barrier(target, kind)
	local b = NPC.GetBarriers(target)
	if type(b) ~= "table" then return 0 end
	local all = (b.all and b.all.current) or 0
	if kind == "magic" then
		return ((b.magic and b.magic.current) or 0) + all
	end
	if kind == "phys" then
		return ((b.physical and b.physical.current) or 0) + all
	end
	return all
end

local function regen_and_heal_buf(target, delay, for_ks)
	local buf = math.max(0, NPC.GetHealthRegen(target) or 0) * delay
	if for_ks then
		if NPC.IsAttacking(target) then
			buf = buf + math.min(180, (NPC.GetTrueMaximumDamage(target) or 0) * 0.25)
		end
		if NPC.HasAnyModifier(target, K.BIG_HEAL_MODS) then
			buf = buf + 220
		end
	end
	return buf
end

local function avg_true_atk(me)
	local mn = NPC.GetTrueDamage(me) or 0
	local mx = NPC.GetTrueMaximumDamage(me) or 0
	if mn + mx > 0 then
		return (mn + mx) * 0.5
	end
	return mn > 0 and mn or 100
end

local function upgrade_level(me, mod_name)
	local lp = net.data.local_player_id
	if lp == nil or lp < 0 then
		local p = Players.GetLocal()
		lp = p and Player.GetPlayerID(p) or -1
	end
	if lp >= 0 then
		local entry = net.data.upgrades[tostring(lp)]
		local map = type(entry) == "table" and type(entry.upgrades) == "table" and entry.upgrades or nil
		if map ~= nil then
			local v = tonumber(map[mod_name]) or 0
			if v > 0 then return math.floor(v) end
		end
	end
	if NPC.HasModifier(me, mod_name) then return 1 end
	return 0
end

local function est_eblade_dmg(me, target, eb_ab)
	local base = combat.special(eb_ab, "blast_damage_base", 60)
	local mult = combat.special(eb_ab, "blast_stat_multiplier", 80) * 0.01
	local stats = (Hero.GetStrengthTotal(me) or 0) + (Hero.GetAgilityTotal(me) or 0) + (Hero.GetIntellectTotal(me) or 0)
	local raw = (base + mult * stats) * spell_amp_mult(me)
	local eth_k = combat.is_ethereal(target) and 1.0 or 1.20
	local d = raw * (NPC.GetMagicalArmorDamageMultiplier(target) or 0.75) * eth_k * incoming_mult(me, target, false)
	return math.max(0, d - flat_reduction(target, true))
end

function M.calc_ult_damage(me, target, hero_name, ab, opts)
	if me == nil or target == nil or ab == nil then return nil, nil, false end
	if not Entity.IsAlive(target) or Entity.IsDormant(target) or (NPC.IsIllusion(target) and not NPC.HasModifier(target, "modifier_test_hero_custom")) then
		return nil, nil, false
	end

	local for_ks = opts ~= nil and opts.for_ks == true
	local ping = (opts and opts.ping) or 0
	local extra_amp = (opts and opts.extra_magic_amp) or 0
	local force_eth = opts ~= nil and opts.force_ethereal == true
	local extra_dmg = (opts and opts.extra_magic_dmg) or 0
	local eth_mult = (force_eth and not combat.is_ethereal(target)) and 1.20 or 1.0
	local amp_k = (1 + extra_amp) * eth_mult

	if hero_name == "npc_dota_hero_axe" then
		if NPC.HasModifier(target, "modifier_tormentor_custom") or NPC.HasModifier(target, "modifier_bane_nightmare_custom_legendary") then
			return nil, nil, false
		end
		local thresh = combat.special(ab, "damage", 175 + (Ability.GetLevel(ab) or 1) * 100)
		local m_stk = NPC.GetModifier(target, "modifier_axe_culling_blade_custom_attack_stack")
		if m_stk ~= nil then
			local lvl = upgrade_level(me, "modifier_axe_culling_3")
			local k = (lvl >= 2) and 0.20 or 0.12
			thresh = thresh + (Modifier.GetStackCount(m_stk) or 0) * k * avg_true_atk(me)
		end
		local delay = (Ability.GetCastPoint(ab, true) or 0.3) + ping + 0.08
		local hp = (Entity.GetHealth(target) or 99999) + regen_and_heal_buf(target, delay, for_ks)
		return thresh, hp, hp <= thresh
	end

	if NPC.HasAnyModifier(target, K.UNKILLABLE_MODS) then
		return nil, nil, false
	end

	if hero_name == "npc_dota_hero_antimage" then
		if combat.is_bkb(target) then return nil, nil, false end
		local max_m = NPC.GetMaxMana(target) or 0
		local cur_m = NPC.GetMana(target) or 0
		local miss = (max_m <= 0) and 500 or math.max(0, max_m - cur_m)
		local mult = combat.special(ab, "mana_void_damage_per_mana", 0.85)
		local raw = miss * mult * spell_amp_mult(me) * incoming_mult(me, target, false) * amp_k
		local dmg = math.max(0, raw * (NPC.GetMagicalArmorDamageMultiplier(target) or 0.75) - flat_reduction(target, true)) + extra_dmg
		local delay = (Ability.GetCastPoint(ab, true) or 0.3) + ping + 0.08
		local eff_hp = (Entity.GetHealth(target) or 99999) + get_barrier(target, "magic") + regen_and_heal_buf(target, delay, for_ks)
		return dmg, eff_hp, dmg >= eff_hp
	end

	if hero_name == "npc_dota_hero_zuus" then
		if combat.is_bkb(target) or NPC.HasState(target, K.MOD_INVIS) then
			return nil, nil, false
		end
		local base = combat.special(ab, "damage", 150)
		local hp_pct_k = combat.special(ab, "health_damage", 12) * 0.01
		local max_rng = combat.special(ab, K.ZUUS_RANGE_KEY, 2500)
		local far_mult = combat.special(ab, "damage_reduction", 60) * 0.01
		local lvl = upgrade_level(me, "modifier_zuus_wrath_1")
		local t_mult = 1 + (K.ZUUS_R1[lvl] or 0)
		local hp = Entity.GetHealth(target) or 99999
		local max_hp = Entity.GetMaxHealth(target) or hp
		local raw = (base + math.max(0, max_hp - hp) * hp_pct_k) * t_mult * spell_amp_mult(me) * incoming_mult(me, target, false) * amp_k
		if combat.unit_dist(me, target) > max_rng then
			raw = raw * far_mult
		end
		local dmg = math.max(0, raw * (NPC.GetMagicalArmorDamageMultiplier(target) or 0.75) - flat_reduction(target, true)) + extra_dmg
		local delay = (Ability.GetCastPoint(ab, true) or 0.4) + ping + 0.08
		local eff_hp = hp + get_barrier(target, "magic") + regen_and_heal_buf(target, delay, for_ks)
		return dmg, eff_hp, dmg >= eff_hp
	end

	if hero_name == "npc_dota_hero_lina" then
		local is_pure = (Ability.GetDamageType(ab) or 0) == K.DMG_PURE
		if not is_pure and combat.is_bkb(target) then
			return nil, nil, false
		end
		local base = combat.special(ab, "damage", 250)
		local lvl = upgrade_level(me, "modifier_lina_laguna_1")
		base = base + (Entity.GetMaxHealth(target) or 0) * (K.LINA_R1[lvl] or 0)
		local m_leg = NPC.GetModifier(me, "modifier_lina_laguna_blade_custom_legendary_stack")
		local stk = m_leg and (Modifier.GetStackCount(m_leg) or 0) or 0
		if stk > 0 then
			base = base * (1 + stk * 0.20)
		end
		local raw = base * spell_amp_mult(me) * incoming_mult(me, target, false)
		local dmg
		if is_pure then
			dmg = math.max(0, raw - flat_reduction(target, true)) + extra_dmg
		else
			dmg = math.max(0, raw * amp_k * (NPC.GetMagicalArmorDamageMultiplier(target) or 0.75) - flat_reduction(target, true)) + extra_dmg
		end
		local delay = (Ability.GetCastPoint(ab, true) or 0.3) + ping + 0.28
		local eff_hp = (Entity.GetHealth(target) or 99999) + get_barrier(target, is_pure and "pure" or "magic") + regen_and_heal_buf(target, delay, for_ks)
		return dmg, eff_hp, dmg >= eff_hp
	end

	if hero_name == "npc_dota_hero_sniper" then
		if combat.is_bkb(target) then return nil, nil, false end
		local base = combat.special(ab, "damage", 300)
		local atk = avg_true_atk(me)
		local lvl = upgrade_level(me, "modifier_sniper_assassinate_2")
		local r2_pct = K.SNIPER_R2[lvl] or 0
		local spell_raw = base + r2_pct * atk
		local m_leg = NPC.GetModifier(target, "modifier_sniper_assassinate_custom_legendary_stack")
		local stk = m_leg and (Modifier.GetStackCount(m_leg) or 0) or 0
		local spell_dmg = spell_raw * (1 + stk * 0.50) * spell_amp_mult(me) * incoming_mult(me, target, false) * amp_k * (NPC.GetMagicalArmorDamageMultiplier(target) or 0.75)
		spell_dmg = math.max(0, spell_dmg - flat_reduction(target, true)) + extra_dmg
		local phys_dmg = 0
		if not force_eth and not combat.is_ethereal(target) then
			local atk_f = combat.special(ab, "attack_factor", 100) * 0.01
			phys_dmg = (1 + stk) * atk * atk_f * (NPC.GetArmorDamageMultiplier(target) or 0.70) * incoming_mult(me, target, true)
			phys_dmg = math.max(0, phys_dmg - flat_reduction(target, false))
		end
		local hp = Entity.GetHealth(target) or 99999
		local b = NPC.GetBarriers(target)
		local b_mag = (type(b) == "table" and b.magic and b.magic.current) or 0
		local b_phy = (type(b) == "table" and b.physical and b.physical.current) or 0
		local b_all = (type(b) == "table" and b.all and b.all.current) or 0
		local net_dmg = math.max(0, spell_dmg - b_mag) + math.max(0, phys_dmg - b_phy)
		local travel = combat.unit_dist(me, target) / 2500
		local delay = (Ability.GetCastPoint(ab, true) or 1.0) + ping + travel + 0.08
		local eff_hp = hp + b_all + regen_and_heal_buf(target, delay, for_ks)
		return net_dmg, eff_hp, net_dmg >= eff_hp
	end

	return nil, nil, false
end

function M.find_ks_amp_item(me, target, hero_name, ab, ctx, hcfg)
	if hero_name == "npc_dota_hero_axe" then return nil, nil end
	if not hcfg or not hcfg.use_items or not combat.can_cast_items(me) then return nil, nil end
	if combat.is_bkb(target) then return nil, nil end
	local now = ctx.now
	local dist = combat.unit_dist(me, target)
	local bonus = NPC.GetCastRangeBonus(me) or 0
	local hull = (NPC.GetHullRadius(me) or 24) + (NPC.GetHullRadius(target) or 24)
	local untarg = NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE)
		or NPC.HasState(target, Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE_ENEMY)
	local linken_ready, block_rem, has_reflect = combat.spell_defense(target, now)
	if has_reflect then return nil, nil end

	local it_eb = NPC.GetItem(me, K.EB_CUSTOM, true) or NPC.GetItem(me, K.EB_VANILLA, true)
	if it_eb ~= nil and not untarg and not linken_ready and block_rem <= 0 and not combat.is_ethereal(target)
		and combat.is_item_enabled("ethereal_blade", false) and Item.IsItemEnabled(it_eb)
		and Ability.IsReady(it_eb) and Ability.IsActivated(it_eb) and not combat.is_guarded(me, it_eb, now)
		and dist <= 800 + bonus + hull then
		local eb_dmg = est_eblade_dmg(me, target, it_eb)
		local net_dmg, eff_hp, kills = M.calc_ult_damage(me, target, hero_name, ab, {
			for_ks = true,
			ping = ctx.ping,
			force_ethereal = true,
			extra_magic_dmg = eb_dmg,
		})
		if kills and net_dmg >= eff_hp + 10 then
			return it_eb, "eblade"
		end
	end

	local it_veil = NPC.GetItem(me, K.VEIL_CUSTOM, true) or NPC.GetItem(me, K.VEIL_VANILLA, true)
	if it_veil ~= nil and combat.is_item_enabled("veil_of_discord", false) and Item.IsItemEnabled(it_veil)
		and Ability.IsReady(it_veil) and Ability.IsActivated(it_veil) and not combat.is_guarded(me, it_veil, now)
		and dist <= 850 + bonus then
		local net_dmg, eff_hp, kills = M.calc_ult_damage(me, target, hero_name, ab, {
			for_ks = true,
			ping = ctx.ping,
			extra_magic_amp = 0.18,
		})
		if kills and net_dmg >= eff_hp + 10 then
			return it_veil, "veil"
		end
	end

	return nil, nil
end

local function draw_ult_badges(me, c, hero_name, ab, kill_txt, max_r, count_banner)
	local kill_cnt = 0
	local eb_ab = nil
	local eb_max = 0
	if hero_name ~= "npc_dota_hero_axe" and not combat.is_guarded(me, ab, c.now) then
		local cand = NPC.GetItem(me, K.EB_CUSTOM, true) or NPC.GetItem(me, K.EB_VANILLA, true)
		if cand ~= nil and Item.IsItemEnabled(cand) and Ability.IsReady(cand) and Ability.IsActivated(cand) then
			eb_ab = cand
			eb_max = 800 + (NPC.GetCastRangeBonus(me) or 0) + (NPC.GetHullRadius(me) or 24)
		end
	end

	local enemies = c.enemies
	for i = 1, #enemies do
		local e = enemies[i]
		if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) then
			local d = combat.unit_dist(me, e)
			if max_r == nil or d <= max_r then
				local net_dmg, eff_hp, is_kill = M.calc_ult_damage(me, e, hero_name, ab, { ping = c.ping })
				if net_dmg ~= nil then
					if is_kill then
						kill_cnt = kill_cnt + 1
						local scr = project_above(e, 26)
						if scr ~= nil then
							draw_badge(scr.x, scr.y, kill_txt, C.BG_KILL, C.BD_KILL, C.TX_KILL, 10)
						end
					elseif eb_ab ~= nil and not combat.is_ethereal(e) and d <= eb_max + (NPC.GetHullRadius(e) or 24) then
						local eb_dmg = est_eblade_dmg(me, e, eb_ab)
						local _, _, eb_kills = M.calc_ult_damage(me, e, hero_name, ab, {
							ping = c.ping,
							force_ethereal = true,
							extra_magic_dmg = eb_dmg,
						})
						if eb_kills then
							local scr = project_above(e, 26)
							if scr ~= nil then
								draw_badge(scr.x, scr.y, "E+KILL", C.BG_CYAN, C.BD_CYAN, C.TX_CYAN, 10)
							end
						else
							local rem = eff_hp - net_dmg
							if rem > 0 and rem <= 500 then
								local scr = project_above(e, 26)
								if scr ~= nil then
									draw_badge(scr.x, scr.y, string.format("-%d", math.ceil(rem)), C.BG_WARN, C.BD_WARN, C.TX_WARN, 10)
								end
							end
						end
					else
						local rem = eff_hp - net_dmg
						if rem > 0 and rem <= 500 then
							local scr = project_above(e, 26)
							if scr ~= nil then
								draw_badge(scr.x, scr.y, string.format("-%d", math.ceil(rem)), C.BG_WARN, C.BD_WARN, C.TX_WARN, 10)
							end
						end
					end
				end
			end
		end
	end
	if count_banner and kill_cnt > 0 then
		local sw = Render.ScreenSize()
		draw_badge(sw.x * 0.5, 68, string.format("WRATH KILL: %d", kill_cnt), C.BG_KILL, C.BD_KILL, C.TX_KILL, 12)
	end
end

local HERO_HANDLERS = {
	npc_dota_hero_axe = function(me, c)
		local ab = ab_ready_learned(me, "axe_culling_blade_custom", "axe_culling_blade")
		if ab == nil then return end
		draw_ult_badges(me, c, "npc_dota_hero_axe", ab, "KILL", nil, false)
	end,

	npc_dota_hero_antimage = function(me, c)
		local ab = ab_ready_learned(me, "antimage_mana_void_custom", "antimage_mana_void")
		if ab == nil then return end
		draw_ult_badges(me, c, "npc_dota_hero_antimage", ab, "KILL", nil, false)
	end,

	npc_dota_hero_zuus = function(me, c)
		local ab = ab_ready_learned(me, "zuus_thundergods_wrath_custom", "zuus_thundergods_wrath")
		if ab == nil then return end
		draw_ult_badges(me, c, "npc_dota_hero_zuus", ab, "ULT KILL", nil, true)
	end,

	npc_dota_hero_lina = function(me, c)
		local ab = ab_ready_learned(me, "lina_laguna_blade_custom", "lina_laguna_blade")
		if ab == nil then return end
		draw_ult_badges(me, c, "npc_dota_hero_lina", ab, "KILL", nil, false)
	end,

	npc_dota_hero_sniper = function(me, c)
		local ab = ab_ready_learned(me, "sniper_assassinate_custom", "sniper_assassinate")
		if ab == nil then return end
		local max_r = combat.cast_range(ab, 3000) + (NPC.GetCastRangeBonus(me) or 0) + 200
		draw_ult_badges(me, c, "npc_dota_hero_sniper", ab, "SNIPE", max_r, false)
	end,

	npc_dota_hero_alchemist = function(me, c)
		local mod = NPC.GetModifier(me, "modifier_alchemist_unstable_concoction_custom")
		if mod == nil then return end
		local rem = math.max(0, (Modifier.GetDieTime(mod) or 0) - c.now)
		local dur = math.max(0.5, Modifier.GetDuration(mod) or 5.5)
		local pct = math.max(0, math.min(1, 1 - rem / dur))
		local h_off = NPC.GetHealthBarOffset(me, true) or 140
		local scr, vis = Render.WorldToScreen(Vector(c.me_x, c.me_y, c.me_z + h_off + 28))
		if not vis then return end
		local bw = 76
		local bh = 12
		local x0 = math.floor(scr.x - bw * 0.5)
		local y0 = math.floor(scr.y - bh)
		local col = C.BAR_OK
		if rem <= 1.3 then
			col = C.BAR_HOT
		elseif rem <= 2.2 then
			col = C.BAR_MID
		end
		Render.FilledRect(Vec2(x0, y0), Vec2(x0 + bw, y0 + bh), C.BG_DARK, 3, Enum.DrawFlags.RoundCornersAll)
		local fw = math.floor((bw - 2) * pct)
		if fw > 0 then
			Render.FilledRect(Vec2(x0 + 1, y0 + 1), Vec2(x0 + 1 + fw, y0 + bh - 1), col, 2, Enum.DrawFlags.RoundCornersAll)
		end
		Render.Rect(Vec2(x0, y0), Vec2(x0 + bw, y0 + bh), col, 3, Enum.DrawFlags.RoundCornersAll, 1)
		local font = ensure_font()
		local txt = string.format("%.1fs", rem)
		local ts = Render.TextSize(font, 10, txt)
		Render.Text(font, 10, txt, Vec2(math.floor(scr.x - ts.x * 0.5), math.floor(y0 + (bh - ts.y) * 0.5)), C.TX_WHITE)
	end,

	npc_dota_hero_terrorblade = function(me, c)
		local ab = ab_ready_learned(me, "custom_terrorblade_sunder", "terrorblade_sunder")
		if ab == nil then return end
		local me_pct = (Entity.GetHealth(me) or 1) * 100 / math.max(1, Entity.GetMaxHealth(me) or 1)
		if me_pct > 45 then return end
		local max_r = combat.cast_range(ab, 475) + (NPC.GetCastRangeBonus(me) or 0) + 450
		local enemies = c.enemies
		for i = 1, #enemies do
			local e = enemies[i]
			if e ~= nil and Entity.IsAlive(e) and not Entity.IsDormant(e) and not combat.is_bkb(e) and combat.unit_dist(me, e) <= max_r then
				local e_pct = (Entity.GetHealth(e) or 0) * 100 / math.max(1, Entity.GetMaxHealth(e) or 1)
				if e_pct >= me_pct + 20 then
					local scr = project_above(e, 26)
					if scr ~= nil then
						draw_badge(scr.x, scr.y, string.format("SUNDER +%d%%", math.floor(e_pct - me_pct)), C.BG_CYAN, C.BD_CYAN, C.TX_CYAN, 10)
					end
				end
			end
		end
	end,
}

function M.on_draw(c)
	if not cfg.v.overlay.enabled or not cfg.v.overlay.lethal_hud then return end
	if not c.in_game or not c.me_alive or c.me == nil then return end
	if c.me_name ~= ST.last_hero_name then
		ST.last_hero_name = c.me_name
		ST.handler = c.me_name and HERO_HANDLERS[c.me_name] or nil
	end
	if ST.handler == nil then return end
	ST.handler(c.me, c)
end

function M.on_game_end()
	ST.last_hero_name = nil
	ST.handler = nil
	ST.txt_sz = {}
	ST.txt_sz_n = 0
end

return M
