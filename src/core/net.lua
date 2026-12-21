local cfg = use("core.cfg")
local log = use("core.log")

local ok_json, JSON = pcall(require, "assets.JSON")
if not ok_json or type(JSON) ~= "table" then
	JSON = nil
end

local ATTR_KEY = "x6_net_v3"
local PANEL_CANDIDATES = {
	"Upgrades_Button",
	"LoadAfterPick",
	"Dota1x6",
	"TopBarScoreboard",
	"AllTimer",
	"hero_pick",
	"lobby_players",
	"Hud",
}

local SYNC_JS = [=[
(function(){
	var root = $.GetContextPanel();
	if (!root || typeof CustomNetTables === "undefined") return;
	var G = (typeof GameUI !== "undefined" && GameUI.CustomUIConfig) ? GameUI.CustomUIConfig() : root;
	if (!G._x6s) {
		G._x6s = { pstats: {}, kunkka: null, tooltip: {}, heroes: {}, choise: null, timer_prog: null, seq: 0 };
	}
	var S = G._x6s;
	if (!G._x6_ev_hooked && typeof GameEvents !== "undefined") {
		var sub = GameEvents.Subscribe_custom || GameEvents.Subscribe;
		if (sub) {
			G._x6_ev_hooked = true;
			sub("update_player_stats", function(d) {
				var S = G._x6s;
				if (!S || !d || d.id === undefined) return;
				S.pstats[String(d.id)] = {
					id: d.id,
					str: d.str || 0,
					agi: d.agi || 0,
					int: d.int || 0,
					cast_range: d.cast_range || 0,
					cdr: d.cdr !== undefined ? d.cdr : 1
				};
			});
			sub("UpdateKunkkaPanel", function(d) {
				var S = G._x6s;
				if (!S || !d) return;
				S.seq++;
				S.kunkka = {
					angle: d.angle || 0,
					distance: d.distance || 0,
					empty: d.empty || 0,
					timer: d.timer || 0,
					seq: S.seq
				};
			});
			sub("stats_tooltip_data", function(d) {
				var S = G._x6s;
				if (!S || !d) return;
				S.seq++;
				S.tooltip[String(d.request || 0)] = {
					cooldown: d.cooldown || 0,
					health: d.health || 0,
					health_bonus: d.health_bonus || 0,
					mana: d.mana || 0,
					mana_bonus: d.mana_bonus || 0,
					attack_speed_bonus: d.attack_speed_bonus || 0,
					cast_range: d.cast_range || 0,
					item_damage: d.item_damage || 0,
					attack_lifesteal: d.attack_lifesteal || 0,
					spell_lifesteal: d.spell_lifesteal || 0,
					heal: d.heal || 0,
					crits: d.crits || [],
					accuracy: d.accuracy || 0,
					seq: S.seq
				};
			});
			sub("mm_1x6_player_heroes", function(d) {
				var S = G._x6s;
				if (!S || !d) return;
				var acc = String(d.account || "");
				if (!acc) return;
				if (d.error) {
					S.heroes[acc] = { err: 1, rows: [] };
					return;
				}
				var part = Number(d.part || 1);
				if (part <= 1 || !S.heroes[acc] || !S.heroes[acc].rows) {
					S.heroes[acc] = { err: 0, rows: [] };
				}
				var dst = S.heroes[acc].rows;
				var rows = d.rows;
				if (rows) {
					for (var rkey in rows) {
						var r = rows[rkey];
						if (r && r.hero) {
							var tals = [];
							if (r.talents) {
								for (var tkey in r.talents) {
									var t = r.talents[tkey];
									if (t) tals.push({ skill: t.skill, games: t.games || 0, place: t.place || 0 });
								}
							}
							dst.push({ hero: r.hero, mode: r.mode, games: r.games || 0, place: r.place || 0, rating: r.rating || 0, talents: tals });
						}
					}
				}
			});
			sub("show_choise", function(d) {
				var S = G._x6s;
				if (!S || !d) return;
				S.seq++;
				var arr = [];
				if (d.choise) {
					for (var k in d.choise) {
						var c = d.choise[k];
						if (c && c.name) {
							arr.push({ idx: Number(k), name: c.name, sn: c.skill_number || 0 });
						}
					}
				}
				S.choise = { rarity: d.rarity || "", after_legen: d.after_legen || 0, refresh: d.refresh || 0, choise: arr, seq: S.seq };
			});
			sub("end_choise", function() {
				var S = G._x6s;
				if (!S) return;
				S.seq++;
				S.choise = null;
			});
			sub("timer_progress", function(d) {
				var S = G._x6s;
				if (!S || !d) return;
				if (!S.timer_prog) S.timer_prog = {};
				var tp = S.timer_prog;
				tp.day = d.day || tp.day || "";
				tp.day_time = (d.day_time !== undefined) ? d.day_time : (tp.day_time !== undefined ? tp.day_time : -1);
				tp.patrol_timer = (d.patrol_timer !== undefined) ? d.patrol_timer : -1;
				tp.patrol_count = (d.patrol_count !== undefined) ? d.patrol_count : 0;
				tp.patrol_type = (d.patrol_type !== undefined) ? d.patrol_type : 0;
				tp.patrol_wait = (d.patrol_wait !== undefined) ? d.patrol_wait : 0;
				tp.units = (d.units !== undefined) ? d.units : -1;
				if (d.mode !== undefined) tp.mode = d.mode;
				if (d.number !== undefined) tp.number = d.number;
				if (d.mkb !== undefined) tp.mkb = d.mkb;
				if (d.reward !== undefined) tp.reward = d.reward;
			});
		}
	}
	function readIds(tbl, maxId) {
		var res = {};
		for (var i = 0; i < maxId; i++) {
			var v = CustomNetTables.GetTableValue(tbl, String(i));
			if (v) res[String(i)] = v;
		}
		return res;
	}
	function readSubData(maxId) {
		var res = {};
		for (var i = 0; i < maxId; i++) {
			var v = CustomNetTables.GetTableValue("sub_data", String(i));
			if (v) {
				var hd = {};
				if (v.heroes_data) {
					for (var hk in v.heroes_data) {
						var hv = v.heroes_data[hk];
						if (hv) {
							var lv = Number(hv.level || 0);
							var ex = Number(hv.exp || 0);
							if (lv > 1 || ex > 0) {
								hd[hk] = { l: lv, e: ex };
							}
						}
					}
				}
				res[String(i)] = { hide_tier: v.hide_tier || 0, heroes_data: hd };
			}
		}
		return res;
	}
	var glyph = {};
	var ginfo = CustomNetTables.GetTableValue("glyph", "info");
	if (ginfo) glyph["info"] = ginfo;
	for (var t = 0; t <= 15; t++) {
		var gv = CustomNetTables.GetTableValue("glyph", String(t));
		if (gv) glyph[String(t)] = gv;
	}
	var cpick = {};
	var cpKeys = ["pick_state", "banned_heroes", "game_mode", "hero_list_extra", "active_player", "player_lobby", "player_list", "lp_offers"];
	for (var j = 0; j < cpKeys.length; j++) {
		var cv = CustomNetTables.GetTableValue("custom_pick", cpKeys[j]);
		if (cv) cpick[cpKeys[j]] = cv;
	}
	var lp = (typeof Game !== "undefined" && Game.GetLocalPlayerID) ? Game.GetLocalPlayerID() : -1;
	if (lp < 0 && typeof Players !== "undefined" && Players.GetLocalPlayer) lp = Players.GetLocalPlayer();
	var lt = (lp >= 0 && typeof Players !== "undefined" && Players.GetTeam) ? Players.GetTeam(lp) : -1;
	var vr = {};
	var vcfg = CustomNetTables.GetTableValue("voice_radius", "config");
	if (vcfg) vr.config = vcfg;
	if (lp >= 0) {
		var vme = CustomNetTables.GetTableValue("voice_radius", String(lp));
		if (vme) vr.me = vme;
	}
	root.SetAttributeString("x6_net_v3", JSON.stringify({
		lp: lp,
		lt: lt,
		upgrades: readIds("upgrades_player", 24),
		networth: readIds("networth_players", 24),
		glyph: glyph,
		custom_pick: cpick,
		players_heroes: readIds("players_heroes", 24),
		spectator_points: readIds("spectator_points", 24),
		server_data: readIds("server_data", 24),
		sub_data: readSubData(24),
		voice_radius: vr,
		pstats: S.pstats,
		kunkka: S.kunkka,
		tooltip: S.tooltip,
		player_heroes: S.heroes,
		choise: S.choise,
		timer_prog: S.timer_prog
	}));
})();
]=]

local M = {
	data = {
		local_player_id = -1,
		local_team = -1,
		upgrades = {},
		networth = {},
		glyph = {},
		custom_pick = {},
		players_heroes = {},
		spectator_points = {},
		server_data = {},
		sub_data = {},
		voice_radius = {},
		player_stats = {},
		kunkka = nil,
		tooltip = {},
		player_heroes = {},
		choise = nil,
		timer_prog = nil,
	},
	version = 0,
}

local bridge_panel = nil
local bridge_id = nil
local last_raw = ""
local next_sync_at = 0
local last_glyph_cnt = -1
local subscribers = 0

function M.subscribe(active)
	subscribers = subscribers + (active and 1 or -1)
	if subscribers < 0 then subscribers = 0 end
end

local function is_panel_valid(panel)
	if panel == nil then return false end
	local ok, valid = pcall(panel.IsValid, panel)
	return ok and valid
end

local function probe_panel(panel)
	if not is_panel_valid(panel) then return nil end
	local ok_run = pcall(Engine.RunScript, SYNC_JS, panel)
	if not ok_run then return nil end
	local ok, raw = pcall(panel.GetAttribute, panel, ATTR_KEY, "")
	if ok and type(raw) == "string" and raw ~= "" then
		return raw
	end
	return nil
end

local function count_keys(tbl)
	if type(tbl) ~= "table" then return 0 end
	local n = 0
	for _ in pairs(tbl) do
		n = n + 1
	end
	return n
end

function M.tick(now)
	if JSON == nil then return end
	local in_match_ui = Engine.IsInGame() or Engine.GetUIState() == Enum.UIState.DOTA_GAME_UI_DOTA_INGAME
	if not in_match_ui then
		if bridge_panel ~= nil or M.version > 0 then
			M.reset()
		end
		return
	end
	local t = now or log.now()
	if t < next_sync_at then return end
	next_sync_at = t + (cfg.v.core.net_interval or 0.5)

	local raw = nil
	if bridge_panel ~= nil then
		raw = probe_panel(bridge_panel)
		if raw == nil then
			bridge_panel = nil
			bridge_id = nil
		end
	end

	if bridge_panel == nil then
		for i = 1, #PANEL_CANDIDATES do
			local name = PANEL_CANDIDATES[i]
			local ok_p, p = pcall(Panorama.GetPanelByName, name, false)
			if ok_p and p ~= nil then
				local res = probe_panel(p)
				if res ~= nil then
					bridge_panel = p
					bridge_id = name
					raw = res
					log.info("net bridge ready", { panel = name })
					break
				end
			end
		end
	end

	if raw == nil or raw == "" or raw == last_raw then return end

	local ok_dec, decoded = pcall(JSON.decode, JSON, raw)
	if not ok_dec or type(decoded) ~= "table" then return end

	last_raw = raw
	M.data.local_player_id = tonumber(decoded.lp) or -1
	M.data.local_team = tonumber(decoded.lt) or -1
	M.data.upgrades = type(decoded.upgrades) == "table" and decoded.upgrades or {}
	M.data.networth = type(decoded.networth) == "table" and decoded.networth or {}
	M.data.glyph = type(decoded.glyph) == "table" and decoded.glyph or {}
	M.data.custom_pick = type(decoded.custom_pick) == "table" and decoded.custom_pick or {}
	M.data.players_heroes = type(decoded.players_heroes) == "table" and decoded.players_heroes or {}
	M.data.spectator_points = type(decoded.spectator_points) == "table" and decoded.spectator_points or {}
	M.data.server_data = type(decoded.server_data) == "table" and decoded.server_data or {}
	M.data.sub_data = type(decoded.sub_data) == "table" and decoded.sub_data or {}
	M.data.voice_radius = type(decoded.voice_radius) == "table" and decoded.voice_radius or {}
	M.data.player_stats = type(decoded.pstats) == "table" and decoded.pstats or {}
	M.data.kunkka = type(decoded.kunkka) == "table" and decoded.kunkka or nil
	M.data.tooltip = type(decoded.tooltip) == "table" and decoded.tooltip or {}
	M.data.player_heroes = type(decoded.player_heroes) == "table" and decoded.player_heroes or {}
	M.data.choise = type(decoded.choise) == "table" and decoded.choise or nil
	M.data.timer_prog = type(decoded.timer_prog) == "table" and decoded.timer_prog or nil
	M.version = M.version + 1

	local gcount = count_keys(M.data.glyph)
	if M.version == 1 or gcount ~= last_glyph_cnt then
		last_glyph_cnt = gcount
		log.info("net sync", { ver = M.version, panel = bridge_id or "?", glyph_keys = gcount })
	end
end

function M.send_custom(event_name, payload, panel_override)
	if JSON == nil or type(event_name) ~= "string" then return false end
	if not Engine.IsInGame() and Engine.GetUIState() ~= Enum.UIState.DOTA_GAME_UI_DOTA_INGAME then return false end
	local ok_enc, encoded = pcall(JSON.encode, JSON, payload or {})
	if not ok_enc or type(encoded) ~= "string" then return false end
	local js = string.format(
		"(function(){ let fn = GameEvents.SendCustomGameEventToServer_custom || GameEvents.SendCustomGameEventToServer; if (fn) fn(%q, %s); })();",
		event_name,
		encoded
	)
	local ctx_panel = nil
	if is_panel_valid(panel_override) then
		ctx_panel = panel_override
	else
		local p1 = Panorama.GetPanelByName("LoadAfterPick", false)
		if is_panel_valid(p1) then
			ctx_panel = p1
		elseif is_panel_valid(bridge_panel) then
			ctx_panel = bridge_panel
		else
			local p2 = Panorama.GetPanelByName("Upgrades_Button", false)
			if is_panel_valid(p2) then
				ctx_panel = p2
			else
				local p3 = Panorama.GetPanelByName("hero_pick", false)
				if is_panel_valid(p3) then ctx_panel = p3 end
			end
		end
	end
	if ctx_panel == nil then return false end
	return Engine.RunScript(js, ctx_panel) == true
end

function M.reset()
	if is_panel_valid(bridge_panel) then
		pcall(Engine.RunScript, "(function(){ var G = (typeof GameUI !== 'undefined' && GameUI.CustomUIConfig) ? GameUI.CustomUIConfig() : $.GetContextPanel(); if (G && G._x6s) { G._x6s.pstats = {}; G._x6s.kunkka = null; G._x6s.tooltip = {}; G._x6s.heroes = {}; G._x6s.choise = null; G._x6s.timer_prog = null; G._x6s.seq = 0; } })();", bridge_panel)
	end
	M.data.local_player_id = -1
	M.data.local_team = -1
	M.data.upgrades = {}
	M.data.networth = {}
	M.data.glyph = {}
	M.data.custom_pick = {}
	M.data.players_heroes = {}
	M.data.spectator_points = {}
	M.data.server_data = {}
	M.data.sub_data = {}
	M.data.voice_radius = {}
	M.data.player_stats = {}
	M.data.kunkka = nil
	M.data.tooltip = {}
	M.data.player_heroes = {}
	M.data.choise = nil
	M.data.timer_prog = nil
	M.version = 0
	last_raw = ""
	next_sync_at = 0
	last_glyph_cnt = -1
	bridge_panel = nil
	bridge_id = nil
end

return M
