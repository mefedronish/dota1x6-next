local M = {}

local ITEM_PFX = "it" .. "em_"

local EXACT_PATH = {
	alchemist_gold_cuirass = "panorama/images/custom_game/icons/items/gold_assault_png.vtex_c",
	alchemist_gold_daedalus = "panorama/images/custom_game/icons/items/gold_crit_png.vtex_c",
	alchemist_gold_heart = "panorama/images/custom_game/icons/items/gold_heart_png.vtex_c",
	alchemist_gold_khanda = "panorama/images/custom_game/icons/items/gold_seal_png.vtex_c",
	alchemist_gold_octarine = "panorama/images/custom_game/icons/items/gold_octarine_png.vtex_c",
	alchemist_gold_satanic = "panorama/images/custom_game/icons/items/gold_satanic_png.vtex_c",
	alchemist_gold_shiva = "panorama/images/custom_game/icons/items/gold_shiva_png.vtex_c",
	alchemist_gold_skadi = "panorama/images/custom_game/icons/items/gold_skadi_png.vtex_c",
	celestial_spear = "panorama/images/items/celestial_spear_custom_png.vtex_c",
	starforge_seal = "panorama/images/items/starforge_png.vtex_c",
	spell_breaker = "panorama/images/items/spell_breaker_png.vtex_c",
	wraith_aura = "panorama/images/items/wraith_pact_png.vtex_c",
	mystic_spark = "panorama/images/items/whisper_of_the_dread_png.vtex_c",
	soulguard = "panorama/images/items/craggy_coat_png.vtex_c",
	ristuls_devotion = "panorama/images/items/dagger_of_ristul_png.vtex_c",
	muerta_shovel = "panorama/images/items/trusty_shovel_png.vtex_c",
	muerta_mercy = "panorama/images/custom_game/icons/mini/npc_dota_hero_muerta/mercy_png.vtex_c",
	muerta_mercy_and_grace = "panorama/images/items/muertas_gun_png.vtex_c",
	muerta_mercy_and_grace_full = "panorama/images/custom_game/icons/mini/npc_dota_hero_muerta/mercy_and_grace_png.vtex_c",
	enhancement_universal = "panorama/images/items/enhancement_keen_eyed_png.vtex_c",
	patrol_midas = "panorama/images/custom_game/icons/items/patrol_midas_png.vtex_c",
	patrol_fortifier = "panorama/images/custom_game/icons/items/patrol_fortifier_png.vtex_c",
	patrol_empower = "panorama/images/custom_game/icons/items/patrol_empower_png.vtex_c",
	patrol_shield = "panorama/images/custom_game/icons/items/patrol_shield_png.vtex_c",
	patrol_warp_amulet = "panorama/images/custom_game/icons/items/warp_amulet_png.vtex_c",
	patrol_restrained_orb = "panorama/images/custom_game/icons/items/restrained_orb_png.vtex_c",
	patrol_razor = "panorama/images/custom_game/icons/items/patrol_razor_png.vtex_c",
	patrol_necro = "panorama/images/custom_game/icons/items/patrol_necro_png.vtex_c",
	patrol_trap = "panorama/images/custom_game/icons/skills/item_trap_png.vtex_c",
	roshan_meteor = "panorama/images/items/roshan_meteor_png.vtex_c",
	contract = "panorama/images/custom_game/icons/items/contract_png.vtex_c",
	gray_upgrade = "panorama/images/custom_game/icons/items/gray_png.vtex_c",
	blue_upgrade = "panorama/images/custom_game/icons/items/blue_png.vtex_c",
	purple_upgrade = "panorama/images/custom_game/icons/items/purple_png.vtex_c",
	purple_upgrade_shop = "panorama/images/custom_game/icons/items/purple_png.vtex_c",
	legendary_upgrade = "panorama/images/custom_game/icons/items/orange_png.vtex_c",
	alchemist_recipe = "panorama/images/items/recipe_png.vtex_c",
	adaptive_boots = "resource/flash3/images/items/items/adaptive_boots.png",
	adaptive_boots_agi = "resource/flash3/images/items/items/adaptive_boots_agi.png",
	adaptive_boots_int = "resource/flash3/images/items/items/adaptive_boots_int.png",
	adaptive_boots_str = "resource/flash3/images/items/items/adaptive_boots_str.png",
	invoker_custom_legendary = "resource/flash3/images/items/items/invoker_book.png",
	khanda = "panorama/images/items/angels_demise_png.vtex_c",
	gungnir = "panorama/images/items/gungir_png.vtex_c",
	desolator_2 = "panorama/images/items/stygian_desolator_png.vtex_c",
}

local FALLBACK_PATH = {
	adaptive_boots = "panorama/images/items/power_treads_png.vtex_c",
	adaptive_boots_agi = "panorama/images/items/power_treads_png.vtex_c",
	adaptive_boots_int = "panorama/images/items/power_treads_png.vtex_c",
	adaptive_boots_str = "panorama/images/items/power_treads_png.vtex_c",
	invoker_custom_legendary = "panorama/images/items/tome_of_knowledge_png.vtex_c",
	patrol_razor = "panorama/images/items/ex_machina_png.vtex_c",
	patrol_necro = "panorama/images/items/necronomicon_3_png.vtex_c",
}

local cache = {}

local function normalize(s)
	if type(s) ~= "string" or s == "" then return "" end
	if s:sub(1, 6) == "items/" then
		s = s:sub(7)
	end
	if s:sub(1, #ITEM_PFX) == ITEM_PFX then
		s = s:sub(#ITEM_PFX + 1)
	end
	return (s:gsub("_custom%d*$", ""))
end

local function load_valid(path)
	local h = Render.LoadImage(path)
	if h ~= nil and h > 0 then
		local sz = Render.ImageSize(h)
		if sz ~= nil and sz.x > 0 then
			return h
		end
	end
	return 0
end

function M.get(item_name, tex_hint)
	if type(item_name) ~= "string" or item_name == "" then return 0 end
	local key = (type(tex_hint) == "string" and tex_hint ~= "") and (item_name .. "|" .. tex_hint) or item_name
	local cached = cache[key]
	if cached ~= nil then return cached end

	local base = normalize(item_name)
	local h = 0
	local exact = EXACT_PATH[base]
	if exact ~= nil then
		h = load_valid(exact)
	end
	if h == 0 then
		local fb = FALLBACK_PATH[base]
		if fb ~= nil then
			h = load_valid(fb)
		end
	end
	if h == 0 and base ~= "" then
		h = load_valid("panorama/images/items/" .. base .. "_png.vtex_c")
	end
	if h == 0 and type(tex_hint) == "string" and tex_hint ~= "" then
		local tbase = normalize(tex_hint)
		local texact = EXACT_PATH[tbase]
		if texact ~= nil then
			h = load_valid(texact)
		end
		if h == 0 and tbase ~= "" then
			h = load_valid("panorama/images/items/" .. tbase .. "_png.vtex_c")
		end
	end

	cache[key] = h
	return h
end

function M.clear()
	cache = {}
end

return M
