local cfg = use("core.cfg")
local log = use("core.log")
local updater = use("core.updater")
local umbrella = use("core.umbrella")
local ctx = use("core.ctx")
local orders = use("core.orders")
local net = use("core.net")
local router = use("core.router")
local recorder = use("core.recorder")
local update_banner = use("ui.update_banner")
local hud_toggles = use("ui.hud_toggles")
local target_indicator = use("ui.target_indicator")
local menu = use("ui.menu")
local overlay = use("features.overlay")
local lethal_hud = use("features.lethal_hud")
local pve_combo = use("features.pve_combo")
local afk_farm = use("features.afk_farm")
local farm_hud = use("features.farm_hud")
local dodger_db = use("features.dodger_db")
local dodger_ui = use("features.dodger_ui")
local dodger = use("features.dodger")
local chain_control = use("features.chain_control")
local utility = use("features.utility")
local armlet = use("features.armlet")
local treads = use("features.treads")
local autosave = use("features.autosave")
local fow_radar = use("features.fow_radar")
local meta_advisor = use("features.meta_advisor")
local combat_core = use("heroes.combat_core")
local farm_core = use("core.farm_core")
local hero_universal = use("heroes.universal")
local hero_qop = use("heroes.queenofpain")
local hero_aw = use("heroes.arc_warden")
local hero_furion = use("heroes.furion")
local hero_razor = use("heroes.razor")
local hero_tinker = use("heroes.tinker")
local hero_zuus = use("heroes.zuus")
local hero_lina = use("heroes.lina")
local hero_sky = use("heroes.skywrath_mage")
local hero_lesh = use("heroes.leshrac")
local hero_mk = use("heroes.monkey_king")
local hero_pa = use("heroes.phantom_assassin")
local hero_drow = use("heroes.drow_ranger")
local hero_slark = use("heroes.slark")
local hero_bs = use("heroes.bloodseeker")
local hero_pudge = use("heroes.pudge")
local hero_lc = use("heroes.legion_commander")
local hero_kunkka = use("heroes.kunkka")
local hero_muerta = use("heroes.muerta")
local hero_hw = use("heroes.hoodwink")
local hero_ember = use("heroes.ember_spirit")
local hero_puck = use("heroes.puck")
local hero_sf = use("heroes.nevermore")
local hero_morph = use("heroes.morphling")
local hero_invoker = use("heroes.invoker")
local hero_am = use("heroes.antimage")
local hero_jugg = use("heroes.juggernaut")
local hero_pb = use("heroes.primal_beast")
local hero_cm = use("heroes.crystal_maiden")
local hero_nyx = use("heroes.nyx_assassin")
local hero_huskar = use("heroes.huskar")
local hero_marci = use("heroes.marci")
local hero_mars = use("heroes.mars")
local hero_vs = use("heroes.void_spirit")
local hero_alch = use("heroes.alchemist")
local hero_ls = use("heroes.life_stealer")
local hero_wk = use("heroes.skeleton_king")
local hero_pango = use("heroes.pangolier")
local hero_ogre = use("heroes.ogre_magi")
local hero_ns = use("heroes.night_stalker")
local hero_aba = use("heroes.abaddon")
local hero_jakiro = use("heroes.jakiro")
local hero_centaur = use("heroes.centaur")
local hero_bane = use("heroes.bane")
local hero_bb = use("heroes.bristleback")
local hero_sniper = use("heroes.sniper")
local hero_troll = use("heroes.troll_warlord")
local hero_axe = use("heroes.axe")
local hero_enigma = use("heroes.enigma")
local hero_wd = use("heroes.witch_doctor")
local hero_sven = use("heroes.sven")
local hero_tb = use("heroes.terrorblade")
local hero_brood = use("heroes.broodmother")
local hero_snap = use("heroes.snapfire")
local hero_sk = use("heroes.sand_king")
local hero_ta = use("heroes.templar_assassin")

local script = {}
local LOCAL_VER = tostring(use("core.ver") or "0.4.95"):gsub("^v", "")
local INSTANCE_ID = tostring({}) .. "_" .. tostring(os.clock())
local initialized = false
local active_instance = false

local function is_active_instance()
	return active_instance
end

function script.OnScriptsLoaded()
	if initialized then
		log.info("duplicate load ignored", { version = LOCAL_VER })
		return
	end
	if (type(_G) == "table" and _G["__X6_NEXT_ACTIVE"] ~= nil and _G["__X6_NEXT_ACTIVE"] ~= INSTANCE_ID)
		or Menu.Find("Scripts", "1x6 Next", "Core") ~= nil then
		log.info("duplicate script instance ignored", { skipped = LOCAL_VER })
		return
	end
	if type(_G) == "table" then
		_G["__X6_NEXT_ACTIVE"] = INSTANCE_ID
	end
	active_instance = true
	initialized = true
	dodger_db.init()
	hud_toggles.init()
	treads.init()
	updater.init()
	menu.init()
	router.add_feature(overlay, "overlay")
	router.add_feature(lethal_hud, "lethal_hud")
	router.add_feature(pve_combo, "pve_combo")
	router.add_feature(afk_farm, "afk_farm")
	router.add_feature(farm_hud, "farm_hud")
	router.add_feature(dodger, "dodger")
	router.add_feature(dodger_ui, "dodger_ui")
	router.add_feature(chain_control, "chain_control")
	router.add_feature(utility, "utility")
	router.add_feature(armlet, "armlet")
	router.add_feature(treads, "treads")
	router.add_feature(autosave, "autosave")
	router.add_feature(fow_radar, "fow_radar")
	router.add_feature(meta_advisor, "meta_advisor")
	router.add_feature(hud_toggles, "hud_toggles")
	router.add_feature(recorder, "recorder")
	router.set_universal(hero_universal)
	router.add_hero("npc_dota_hero_queenofpain", hero_qop)
	router.add_hero("npc_dota_hero_arc_warden", hero_aw)
	router.add_hero("npc_dota_hero_furion", hero_furion)
	router.add_hero("npc_dota_hero_razor", hero_razor)
	router.add_hero("npc_dota_hero_tinker", hero_tinker)
	router.add_hero("npc_dota_hero_zuus", hero_zuus)
	router.add_hero("npc_dota_hero_lina", hero_lina)
	router.add_hero("npc_dota_hero_skywrath_mage", hero_sky)
	router.add_hero("npc_dota_hero_leshrac", hero_lesh)
	router.add_hero("npc_dota_hero_monkey_king", hero_mk)
	router.add_hero("npc_dota_hero_phantom_assassin", hero_pa)
	router.add_hero("npc_dota_hero_drow_ranger", hero_drow)
	router.add_hero("npc_dota_hero_slark", hero_slark)
	router.add_hero("npc_dota_hero_bloodseeker", hero_bs)
	router.add_hero("npc_dota_hero_pudge", hero_pudge)
	router.add_hero("npc_dota_hero_legion_commander", hero_lc)
	router.add_hero("npc_dota_hero_kunkka", hero_kunkka)
	router.add_hero("npc_dota_hero_muerta", hero_muerta)
	router.add_hero("npc_dota_hero_hoodwink", hero_hw)
	router.add_hero("npc_dota_hero_ember_spirit", hero_ember)
	router.add_hero("npc_dota_hero_puck", hero_puck)
	router.add_hero("npc_dota_hero_nevermore", hero_sf)
	router.add_hero("npc_dota_hero_morphling", hero_morph)
	router.add_hero("npc_dota_hero_invoker", hero_invoker)
	router.add_hero("npc_dota_hero_antimage", hero_am)
	router.add_hero("npc_dota_hero_juggernaut", hero_jugg)
	router.add_hero("npc_dota_hero_primal_beast", hero_pb)
	router.add_hero("npc_dota_hero_crystal_maiden", hero_cm)
	router.add_hero("npc_dota_hero_nyx_assassin", hero_nyx)
	router.add_hero("npc_dota_hero_huskar", hero_huskar)
	router.add_hero("npc_dota_hero_marci", hero_marci)
	router.add_hero("npc_dota_hero_mars", hero_mars)
	router.add_hero("npc_dota_hero_void_spirit", hero_vs)
	router.add_hero("npc_dota_hero_alchemist", hero_alch)
	router.add_hero("npc_dota_hero_life_stealer", hero_ls)
	router.add_hero("npc_dota_hero_skeleton_king", hero_wk)
	router.add_hero("npc_dota_hero_pangolier", hero_pango)
	router.add_hero("npc_dota_hero_ogre_magi", hero_ogre)
	router.add_hero("npc_dota_hero_night_stalker", hero_ns)
	router.add_hero("npc_dota_hero_abaddon", hero_aba)
	router.add_hero("npc_dota_hero_jakiro", hero_jakiro)
	router.add_hero("npc_dota_hero_centaur", hero_centaur)
	router.add_hero("npc_dota_hero_bane", hero_bane)
	router.add_hero("npc_dota_hero_bristleback", hero_bb)
	router.add_hero("npc_dota_hero_sniper", hero_sniper)
	router.add_hero("npc_dota_hero_troll_warlord", hero_troll)
	router.add_hero("npc_dota_hero_axe", hero_axe)
	router.add_hero("npc_dota_hero_enigma", hero_enigma)
	router.add_hero("npc_dota_hero_witch_doctor", hero_wd)
	router.add_hero("npc_dota_hero_sven", hero_sven)
	router.add_hero("npc_dota_hero_terrorblade", hero_tb)
	router.add_hero("npc_dota_hero_broodmother", hero_brood)
	router.add_hero("npc_dota_hero_snapfire", hero_snap)
	router.add_hero("npc_dota_hero_sand_king", hero_sk)
	router.add_hero("npc_dota_hero_templar_assassin", hero_ta)
	if type(ai_bridge) == "table" and type(ai_bridge.tool) == "function" then
		pcall(ai_bridge.tool, "x6_next_status", "Returns Dota 1x6 Next core status, active hero module, and profiler metrics.", {}, function()
			return {
				in_game = ctx.in_game,
				me_name = ctx.me_name,
				net_version = net.version,
				router = router.status(),
				stats = log.stats,
			}
		end)
	end
	local status = router.status()
	status.version = LOCAL_VER
	log.info("loaded", status)
end

function script.OnPreReload()
	if active_instance then
		target_indicator.reset()
		use("core.humanizer").stop_check("reload")
		umbrella.on_game_end()
	end
	if active_instance and type(_G) == "table" and _G["__X6_NEXT_ACTIVE"] == INSTANCE_ID then
		_G["__X6_NEXT_ACTIVE"] = nil
	end
	active_instance = false
end

function script.OnUpdate()
	if not is_active_instance() or not cfg.v.core.enabled then return end
	local prof_on = cfg.v.core.profiler
	local t0 = prof_on and log.now() or 0

	if ctx.update() then
		if router.sync_hero(ctx.me_name) then
			umbrella.on_hero(ctx.me_name)
			menu.sync_hero(ctx.me_name)
		end
	end
	orders.tick(ctx.now)
	if prof_on then
		router.dispatch_profiled("on_update", ctx)
		log.prof_sample("update", log.now() - t0)
	else
		router.dispatch("on_update", ctx)
	end
end

function script.OnUpdateEx()
	if not is_active_instance() then return end
	updater.tick()
	if not cfg.v.core.enabled then return end
	local prof_on = cfg.v.core.profiler
	local now = log.now()
	if umbrella.verify_at and now >= umbrella.verify_at then umbrella.recheck() end
	if prof_on then
		local t_net = now
		net.tick(now)
		log.prof_mod("net", log.now() - t_net)
		router.dispatch_profiled("on_update_ex", now)
		log.prof_sample("update_ex", log.now() - now)
	else
		net.tick(now)
		router.dispatch("on_update_ex", now)
	end
end

function script.OnDraw()
	if not is_active_instance() then return end
	update_banner.on_draw()
	if not cfg.v.core.enabled then
		target_indicator.reset()
		return
	end
	if Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then
		target_indicator.reset()
		return
	end
	target_indicator.begin_frame()
	local prof_on = cfg.v.core.profiler
	if prof_on then
		local t0 = log.now()
		router.dispatch_profiled("on_draw", ctx)
		target_indicator.end_frame()
		local now = log.now()
		log.prof_sample("draw", now - t0)
		log.prof_snapshot(now)
		log.prof_draw()
	else
		router.dispatch("on_draw", ctx)
		target_indicator.end_frame()
	end
end

function script.OnFrame()
	if not is_active_instance() or not cfg.v.core.enabled then return end
	if #router.hooks.on_frame == 0 and router.active_hero == nil then return end
	local prof_on = cfg.v.core.profiler
	if prof_on then
		local t0 = log.now()
		router.dispatch_profiled("on_frame", ctx)
		log.prof_sample("frame", log.now() - t0)
	else
		router.dispatch("on_frame", ctx)
	end
end

function script.OnPrepareUnitOrders(data)
	if not is_active_instance() or not cfg.v.core.enabled then return true end
	if not router.dispatch_blockable("on_order", data) then return false end
	orders.on_manual_order(data)
	return true
end

function script.OnModifierCreate(entity, modifier)
	if not is_active_instance() or not cfg.v.core.enabled then return end
	if #router.hooks.on_modifier_create == 0 and router.active_hero == nil then return end
	router.dispatch("on_modifier_create", entity, modifier)
end

function script.OnProjectile(data)
	if not is_active_instance() or not cfg.v.core.enabled then return end
	combat_core.on_projectile(data)
	if #router.hooks.on_projectile == 0 and router.active_hero == nil then return end
	router.dispatch("on_projectile", data)
end

function script.OnLinearProjectileCreate(data)
	if not is_active_instance() or not cfg.v.core.enabled then return end
	if #router.hooks.on_linear_projectile_create == 0 and router.active_hero == nil then return end
	router.dispatch("on_linear_projectile_create", data)
end

function script.OnLinearProjectileDestroy(data)
	if not is_active_instance() or not cfg.v.core.enabled then return end
	if #router.hooks.on_linear_projectile_destroy == 0 and router.active_hero == nil then return end
	router.dispatch("on_linear_projectile_destroy", data)
end

function script.OnParticleCreate(data)
	if not is_active_instance() or not cfg.v.core.enabled then return end
	if #router.hooks.on_particle_create == 0 and router.active_hero == nil then return end
	router.dispatch("on_particle_create", data)
end

function script.OnParticleUpdate(data)
	if not is_active_instance() then return end
	if not dodger.watching_particles and not fow_radar.watching_particles and not chain_control.watching_particles then return end
	if not cfg.v.core.enabled then return end
	if dodger.watching_particles then dodger.on_particle_update(data) end
	if fow_radar.watching_particles then fow_radar.on_particle_update(data) end
	if chain_control.watching_particles then chain_control.on_particle_update(data) end
end

function script.OnParticleUpdateEntity(data)
	if not is_active_instance() then return end
	if not fow_radar.watching_entity_particles or not cfg.v.core.enabled then return end
	fow_radar.on_particle_update_entity(data)
end

function script.OnParticleDestroy(data)
	if not is_active_instance() then return end
	if not fow_radar.watching_destroy or not cfg.v.core.enabled then return end
	fow_radar.on_particle_destroy(data)
end

function script.OnEntityHurt(data)
	if not is_active_instance() or not cfg.v.core.enabled or data == nil then return end
	if data.target == ctx.me then
		if #router.hooks.on_entity_hurt == 0 and router.active_hero == nil then return end
		router.dispatch("on_entity_hurt", data)
	elseif router.active_hero ~= nil and router.active_hero.on_clone_hurt ~= nil then
		router.active_hero.on_clone_hurt(data)
	end
end

function script.OnUnitAnimation(data)
	if not is_active_instance() then return end
	if not armlet.watching_anim or not cfg.v.core.enabled then return end
	armlet.on_unit_animation(data)
end

function script.OnUnitAnimationEnd(data)
	if not is_active_instance() then return end
	if not armlet.watching_anim or not cfg.v.core.enabled then return end
	armlet.on_unit_animation_end(data)
end

function script.OnKeyEvent(data)
	if not is_active_instance() then return true end
	if not update_banner.on_key(data) then return false end
	if not cfg.v.core.enabled then return true end
	return router.dispatch_blockable("on_key", data)
end

function script.OnGameEnd()
	if not is_active_instance() then return end
	umbrella.on_game_end()
	menu.on_game_end()
	router.reset()
	combat_core.reset()
	farm_core.reset()
	orders.reset("game_end")
	net.reset()
	ctx.reset()
end

return script
