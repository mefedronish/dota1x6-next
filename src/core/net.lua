local cfg = use("core.cfg")
local log = use("core.log")

local ok_json, JSON = pcall(require, "assets.JSON")
if not ok_json or type(JSON) ~= "table" then
	JSON = nil
end

local ATTR_DATA = "x6_net_v4"
local ATTR_VER = "x6_net_ver"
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

local INIT_JS = [=[
(function(){
	var root = $.GetContextPanel();
	if (!root || typeof CustomNetTables === "undefined") return;
	var G = (typeof GameUI !== "undefined" && GameUI.CustomUIConfig) ? GameUI.CustomUIConfig() : root;
	if (!G._x6_v4) {
		G._x6_v4 = {
			host: root,
			inMatch: false,
			lp: -1,
			lt: -1,
			ver: 0,
			ph_cached: false,
			nt_hooked: false,
			ev_hooked: false,
			seq: 0,
			dirty: {},
			cache: {
				upgrades: {},
				networth: {},
				glyph: {},
				players_heroes: {},
				spectator_points: {},
				voice_radius: {},
				pstats: {},
				kunkka: null,
				tooltip: {},
				choise: null,
				custom_pick: {},
				server_data: {},
				sub_data: {},
				player_heroes: {}
			}
		};
	}
	var B = G._x6_v4;
	B.host = root;
	function bumpVer() {
		B.ver++;
		try {
			if (B.host && B.host.IsValid()) {
				B.host.SetAttributeString("x6_net_ver", String(B.ver));
			}
		} catch (e) {}
	}
	function mark(sec) {
		B.dirty[sec] = true;
		bumpVer();
	}
	function packNetworth(v) {
		if (!v) return null;
		var e = {};
		if (v.place !== undefined) e.place = v.place;
		if (v.hero_name !== undefined) e.hero_name = v.hero_name;
		if (v.legendary !== undefined) e.legendary = v.legendary;
		if (v.legendary_talent !== undefined) e.legendary_talent = v.legendary_talent;
		return e;
	}
	function packSubData(v) {
		if (!v) return null;
		var hd = {};
		if (v.heroes_data) {
			for (var hk in v.heroes_data) {
				var hv = v.heroes_data[hk];
				if (hv) {
					var lv = Number(hv.level || 0);
					var ex = Number(hv.exp || 0);
					if (lv > 1 || ex > 0) hd[hk] = { l: lv, e: ex };
				}
			}
		}
		return { hide_tier: v.hide_tier || 0, heroes_data: hd };
	}
	function readIds(tbl, maxId) {
		var res = {};
		for (var i = 0; i < maxId; i++) {
			var v = CustomNetTables.GetTableValue(tbl, String(i));
			if (v) res[String(i)] = v;
		}
		return res;
	}
	function readNetworth(maxId) {
		var res = {};
		for (var i = 0; i < maxId; i++) {
			var v = CustomNetTables.GetTableValue("networth_players", String(i));
			if (v) res[String(i)] = packNetworth(v);
		}
		return res;
	}
	function readSubData(maxId) {
		var res = {};
		for (var i = 0; i < maxId; i++) {
			var v = CustomNetTables.GetTableValue("sub_data", String(i));
			if (v) res[String(i)] = packSubData(v);
		}
		return res;
	}
	function getLocalIds() {
		var lp = (typeof Game !== "undefined" && Game.GetLocalPlayerID) ? Game.GetLocalPlayerID() : -1;
		if (lp < 0 && typeof Players !== "undefined" && Players.GetLocalPlayer) lp = Players.GetLocalPlayer();
		var lt = (lp >= 0 && typeof Players !== "undefined" && Players.GetTeam) ? Players.GetTeam(lp) : -1;
		return { lp: lp, lt: lt };
	}
	if (!B.nt_hooked && typeof CustomNetTables.SubscribeNetTableListener === "function") {
		B.nt_hooked = true;
		CustomNetTables.SubscribeNetTableListener("upgrades_player", function(tbl, key, val) {
			var sk = String(key);
			if (val) B.cache.upgrades[sk] = val; else delete B.cache.upgrades[sk];
			mark("upgrades");
		});
		CustomNetTables.SubscribeNetTableListener("networth_players", function(tbl, key, val) {
			var sk = String(key);
			if (val) B.cache.networth[sk] = packNetworth(val); else delete B.cache.networth[sk];
			mark("networth");
		});
		CustomNetTables.SubscribeNetTableListener("glyph", function(tbl, key, val) {
			var sk = String(key);
			if (val) B.cache.glyph[sk] = val; else delete B.cache.glyph[sk];
			mark("glyph");
		});
		CustomNetTables.SubscribeNetTableListener("players_heroes", function(tbl, key, val) {
			var sk = String(key);
			if (val) B.cache.players_heroes[sk] = val; else delete B.cache.players_heroes[sk];
			mark("players_heroes");
		});
		CustomNetTables.SubscribeNetTableListener("spectator_points", function(tbl, key, val) {
			var sk = String(key);
			if (val) B.cache.spectator_points[sk] = val; else delete B.cache.spectator_points[sk];
			mark("spectator_points");
		});
		CustomNetTables.SubscribeNetTableListener("voice_radius", function(tbl, key, val) {
			var sk = String(key);
			if (sk === "config") {
				if (val) B.cache.voice_radius.config = val; else delete B.cache.voice_radius.config;
				mark("voice_radius");
			} else if (B.lp >= 0 && sk === String(B.lp)) {
				if (val) B.cache.voice_radius.me = val; else delete B.cache.voice_radius.me;
				mark("voice_radius");
			}
		});
		CustomNetTables.SubscribeNetTableListener("custom_pick", function(tbl, key, val) {
			if (B.inMatch) return;
			var sk = String(key);
			if (val) B.cache.custom_pick[sk] = val; else delete B.cache.custom_pick[sk];
			mark("custom_pick");
		});
		CustomNetTables.SubscribeNetTableListener("server_data", function(tbl, key, val) {
			if (B.inMatch) return;
			var sk = String(key);
			if (val) B.cache.server_data[sk] = val; else delete B.cache.server_data[sk];
			mark("server_data");
		});
		CustomNetTables.SubscribeNetTableListener("sub_data", function(tbl, key, val) {
			if (B.inMatch) return;
			var sk = String(key);
			if (val) B.cache.sub_data[sk] = packSubData(val); else delete B.cache.sub_data[sk];
			mark("sub_data");
		});
	}
	if (!B.ev_hooked && typeof GameEvents !== "undefined") {
		var sub = GameEvents.Subscribe_custom || GameEvents.Subscribe;
		if (sub) {
			B.ev_hooked = true;
			sub("update_player_stats", function(d) {
				if (!d || d.id === undefined) return;
				B.cache.pstats[String(d.id)] = {
					id: d.id,
					str: d.str || 0,
					agi: d.agi || 0,
					int: d.int || 0,
					cast_range: d.cast_range || 0,
					cdr: d.cdr !== undefined ? d.cdr : 1
				};
				mark("pstats");
			});
			sub("UpdateKunkkaPanel", function(d) {
				if (!d) return;
				B.seq++;
				B.cache.kunkka = {
					angle: d.angle || 0,
					distance: d.distance || 0,
					empty: d.empty || 0,
					timer: d.timer || 0,
					seq: B.seq
				};
				mark("kunkka");
			});
			sub("stats_tooltip_data", function(d) {
				if (!d) return;
				B.seq++;
				B.cache.tooltip[String(d.request || 0)] = {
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
					seq: B.seq
				};
				mark("tooltip");
			});
			sub("mm_1x6_player_heroes", function(d) {
				if (B.inMatch || !d) return;
				var acc = String(d.account || "");
				if (!acc) return;
				if (d.error) {
					B.cache.player_heroes[acc] = { err: 1, rows: [] };
					mark("player_heroes");
					return;
				}
				var part = Number(d.part || 1);
				if (part <= 1 || !B.cache.player_heroes[acc] || !B.cache.player_heroes[acc].rows) {
					B.cache.player_heroes[acc] = { err: 0, rows: [] };
				}
				var dst = B.cache.player_heroes[acc].rows;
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
				mark("player_heroes");
			});
			sub("show_choise", function(d) {
				if (!d) return;
				B.seq++;
				var arr = [];
				if (d.choise) {
					for (var k in d.choise) {
						var c = d.choise[k];
						if (c && c.name) arr.push({ idx: Number(k), name: c.name, sn: c.skill_number || 0 });
					}
				}
				B.cache.choise = { rarity: d.rarity || "", after_legen: d.after_legen || 0, refresh: d.refresh || 0, choise: arr, seq: B.seq };
				mark("choise");
			});
			sub("end_choise", function() {
				B.seq++;
				B.cache.choise = false;
				mark("choise");
			});
		}
	}
	B.full = function(targetPanel, inMatch) {
		B.host = targetPanel;
		B.inMatch = inMatch;
		var ids = getLocalIds();
		B.lp = ids.lp;
		B.lt = ids.lt;
		var maxId = 14;
		var glyph = {};
		var ginfo = CustomNetTables.GetTableValue("glyph", "info");
		if (ginfo) glyph["info"] = ginfo;
		for (var t = 0; t <= 15; t++) {
			var gv = CustomNetTables.GetTableValue("glyph", String(t));
			if (gv) glyph[String(t)] = gv;
		}
		var vr = {};
		var vcfg = CustomNetTables.GetTableValue("voice_radius", "config");
		if (vcfg) vr.config = vcfg;
		if (B.lp >= 0) {
			var vme = CustomNetTables.GetTableValue("voice_radius", String(B.lp));
			if (vme) vr.me = vme;
		}
		var ph;
		if (inMatch && B.ph_cached) {
			ph = B.cache.players_heroes;
		} else {
			ph = readIds("players_heroes", maxId);
			if (inMatch) {
				for (var pk in ph) { B.ph_cached = true; break; }
			}
		}
		B.cache.upgrades = readIds("upgrades_player", maxId);
		B.cache.networth = readNetworth(maxId);
		B.cache.glyph = glyph;
		B.cache.players_heroes = ph;
		B.cache.spectator_points = readIds("spectator_points", maxId);
		B.cache.voice_radius = vr;
		var payload = {
			lp: B.lp,
			lt: B.lt,
			upgrades: B.cache.upgrades,
			networth: B.cache.networth,
			glyph: B.cache.glyph,
			players_heroes: B.cache.players_heroes,
			spectator_points: B.cache.spectator_points,
			voice_radius: B.cache.voice_radius,
			pstats: B.cache.pstats,
			tooltip: B.cache.tooltip
		};
		if (B.cache.kunkka) payload.kunkka = B.cache.kunkka;
		if (B.cache.choise) payload.choise = B.cache.choise;
		if (!inMatch) {
			var cpick = {};
			var cpKeys = ["pick_state", "banned_heroes", "game_mode", "hero_list_extra", "active_player", "player_lobby", "player_list", "lp_offers"];
			for (var j = 0; j < cpKeys.length; j++) {
				var cv = CustomNetTables.GetTableValue("custom_pick", cpKeys[j]);
				if (cv) cpick[cpKeys[j]] = cv;
			}
			B.cache.custom_pick = cpick;
			B.cache.server_data = readIds("server_data", maxId);
			B.cache.sub_data = readSubData(maxId);
			payload.custom_pick = B.cache.custom_pick;
			payload.server_data = B.cache.server_data;
			payload.sub_data = B.cache.sub_data;
			payload.player_heroes = B.cache.player_heroes;
		}
		B.dirty = {};
		B.ver++;
		targetPanel.SetAttributeString("x6_net_v4", JSON.stringify(payload));
		targetPanel.SetAttributeString("x6_net_ver", String(B.ver));
	};
	B.flush = function(targetPanel, inMatch) {
		B.host = targetPanel;
		B.inMatch = inMatch;
		var ids = getLocalIds();
		var patch = {};
		var hasAny = false;
		if (ids.lp !== B.lp) { B.lp = ids.lp; patch.lp = ids.lp; hasAny = true; }
		if (ids.lt !== B.lt) { B.lt = ids.lt; patch.lt = ids.lt; hasAny = true; }
		for (var sec in B.dirty) {
			if (B.dirty[sec]) {
				patch[sec] = B.cache[sec];
				hasAny = true;
			}
		}
		B.dirty = {};
		if (hasAny) {
			targetPanel.SetAttributeString("x6_net_v4", JSON.stringify(patch));
		} else {
			targetPanel.SetAttributeString("x6_net_v4", "");
		}
		targetPanel.SetAttributeString("x6_net_ver", String(B.ver));
	};
	B.reset = function() {
		B.ph_cached = false;
		B.lp = -1;
		B.lt = -1;
		B.seq = 0;
		B.dirty = {};
		B.cache.upgrades = {};
		B.cache.networth = {};
		B.cache.glyph = {};
		B.cache.players_heroes = {};
		B.cache.spectator_points = {};
		B.cache.voice_radius = {};
		B.cache.pstats = {};
		B.cache.kunkka = null;
		B.cache.tooltip = {};
		B.cache.choise = null;
		B.cache.custom_pick = {};
		B.cache.server_data = {};
		B.cache.sub_data = {};
		B.cache.player_heroes = {};
		bumpVer();
	};
})();
]=]

local CALL_FULL_MATCH_JS = "(function(){var G=(typeof GameUI!=='undefined'&&GameUI.CustomUIConfig)?GameUI.CustomUIConfig():$.GetContextPanel();if(G&&G._x6_v4&&G._x6_v4.full)G._x6_v4.full($.GetContextPanel(),true);})();"
local CALL_FULL_PICK_JS = "(function(){var G=(typeof GameUI!=='undefined'&&GameUI.CustomUIConfig)?GameUI.CustomUIConfig():$.GetContextPanel();if(G&&G._x6_v4&&G._x6_v4.full)G._x6_v4.full($.GetContextPanel(),false);})();"
local CALL_FLUSH_MATCH_JS = "(function(){var G=(typeof GameUI!=='undefined'&&GameUI.CustomUIConfig)?GameUI.CustomUIConfig():$.GetContextPanel();if(G&&G._x6_v4&&G._x6_v4.flush)G._x6_v4.flush($.GetContextPanel(),true);})();"
local CALL_FLUSH_PICK_JS = "(function(){var G=(typeof GameUI!=='undefined'&&GameUI.CustomUIConfig)?GameUI.CustomUIConfig():$.GetContextPanel();if(G&&G._x6_v4&&G._x6_v4.flush)G._x6_v4.flush($.GetContextPanel(),false);})();"
local CALL_RESET_JS = "(function(){var G=(typeof GameUI!=='undefined'&&GameUI.CustomUIConfig)?GameUI.CustomUIConfig():$.GetContextPanel();if(G&&G._x6_v4&&G._x6_v4.reset)G._x6_v4.reset();})();"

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
	},
	version = 0,
}

local bridge_panel = nil
local bridge_id = nil
local bridge_js_ready = false
local last_ver = ""
local last_in_match = nil
local last_full_t = 0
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

local function read_attr(panel, key)
	local ok, val = pcall(panel.GetAttribute, panel, key, "")
	if ok and type(val) == "string" then
		return val
	end
	return ""
end

local function run_full_on_panel(panel, in_match)
	if not is_panel_valid(panel) then return nil, "" end
	if not bridge_js_ready then
		local ok_init = pcall(Engine.RunScript, INIT_JS, panel)
		if not ok_init then return nil, "" end
		bridge_js_ready = true
	end
	local ok_run = pcall(Engine.RunScript, in_match and CALL_FULL_MATCH_JS or CALL_FULL_PICK_JS, panel)
	if not ok_run then return nil, "" end
	local raw = read_attr(panel, ATTR_DATA)
	if raw ~= "" then
		return raw, read_attr(panel, ATTR_VER)
	end
	return nil, ""
end

local function count_keys(tbl)
	if type(tbl) ~= "table" then return 0 end
	local n = 0
	for _ in pairs(tbl) do
		n = n + 1
	end
	return n
end

local function apply_decoded(decoded, is_full)
	local d = M.data
	if is_full or decoded.lp ~= nil then
		d.local_player_id = tonumber(decoded.lp) or -1
	end
	if is_full or decoded.lt ~= nil then
		d.local_team = tonumber(decoded.lt) or -1
	end
	if is_full or decoded.upgrades ~= nil then
		d.upgrades = type(decoded.upgrades) == "table" and decoded.upgrades or {}
	end
	if is_full or decoded.networth ~= nil then
		d.networth = type(decoded.networth) == "table" and decoded.networth or {}
	end
	if is_full or decoded.glyph ~= nil then
		d.glyph = type(decoded.glyph) == "table" and decoded.glyph or {}
	end
	if is_full or decoded.custom_pick ~= nil then
		d.custom_pick = type(decoded.custom_pick) == "table" and decoded.custom_pick or {}
	end
	if is_full or decoded.players_heroes ~= nil then
		d.players_heroes = type(decoded.players_heroes) == "table" and decoded.players_heroes or {}
	end
	if is_full or decoded.spectator_points ~= nil then
		d.spectator_points = type(decoded.spectator_points) == "table" and decoded.spectator_points or {}
	end
	if is_full or decoded.server_data ~= nil then
		d.server_data = type(decoded.server_data) == "table" and decoded.server_data or {}
	end
	if is_full or decoded.sub_data ~= nil then
		d.sub_data = type(decoded.sub_data) == "table" and decoded.sub_data or {}
	end
	if is_full or decoded.voice_radius ~= nil then
		d.voice_radius = type(decoded.voice_radius) == "table" and decoded.voice_radius or {}
	end
	if is_full or decoded.pstats ~= nil then
		d.player_stats = type(decoded.pstats) == "table" and decoded.pstats or {}
	end
	if is_full then
		d.kunkka = type(decoded.kunkka) == "table" and decoded.kunkka or nil
	elseif decoded.kunkka ~= nil then
		d.kunkka = type(decoded.kunkka) == "table" and decoded.kunkka or nil
	end
	if is_full or decoded.tooltip ~= nil then
		d.tooltip = type(decoded.tooltip) == "table" and decoded.tooltip or {}
	end
	if is_full or decoded.player_heroes ~= nil then
		d.player_heroes = type(decoded.player_heroes) == "table" and decoded.player_heroes or {}
	end
	if is_full then
		d.choise = type(decoded.choise) == "table" and decoded.choise or nil
	elseif decoded.choise ~= nil then
		d.choise = type(decoded.choise) == "table" and decoded.choise or nil
	end
	M.version = M.version + 1

	local gcount = count_keys(d.glyph)
	if M.version == 1 or gcount ~= last_glyph_cnt then
		last_glyph_cnt = gcount
		log.info("net sync", { ver = M.version, panel = bridge_id or "?", glyph_keys = gcount })
	end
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

	local in_match = Engine.IsInGame() and Heroes.GetLocal() ~= nil
	if bridge_panel ~= nil and bridge_js_ready and in_match == last_in_match then
		if not is_panel_valid(bridge_panel) then
			bridge_panel = nil
			bridge_id = nil
			bridge_js_ready = false
		else
			local ver_str = read_attr(bridge_panel, ATTR_VER)
			if ver_str ~= "" then
				if ver_str == last_ver and (t - last_full_t) < 20.0 then
					return
				end
				if ver_str ~= last_ver then
					local ok_flush = pcall(Engine.RunScript, in_match and CALL_FLUSH_MATCH_JS or CALL_FLUSH_PICK_JS, bridge_panel)
					if ok_flush then
						local patch_raw = read_attr(bridge_panel, ATTR_DATA)
						last_ver = ver_str
						if patch_raw ~= "" then
							local ok_dec, decoded = pcall(JSON.decode, JSON, patch_raw)
							if ok_dec and type(decoded) == "table" then
								apply_decoded(decoded, false)
							end
						end
						return
					end
					bridge_panel = nil
					bridge_id = nil
					bridge_js_ready = false
				end
			end
		end
	end

	local raw, ver_str = nil, ""
	if bridge_panel ~= nil then
		raw, ver_str = run_full_on_panel(bridge_panel, in_match)
		if raw == nil then
			bridge_panel = nil
			bridge_id = nil
			bridge_js_ready = false
		end
	end

	if bridge_panel == nil then
		for i = 1, #PANEL_CANDIDATES do
			local name = PANEL_CANDIDATES[i]
			local ok_p, p = pcall(Panorama.GetPanelByName, name, false)
			if ok_p and p ~= nil then
				bridge_js_ready = false
				local res, rver = run_full_on_panel(p, in_match)
				if res ~= nil then
					bridge_panel = p
					bridge_id = name
					raw = res
					ver_str = rver
					log.info("net bridge ready", { panel = name })
					break
				end
			end
		end
	end

	if raw == nil or raw == "" then return end
	local ok_dec, decoded = pcall(JSON.decode, JSON, raw)
	if not ok_dec or type(decoded) ~= "table" then return end

	last_ver = ver_str
	last_in_match = in_match
	last_full_t = t
	apply_decoded(decoded, true)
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
		pcall(Engine.RunScript, CALL_RESET_JS, bridge_panel)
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
	M.version = 0
	last_ver = ""
	last_in_match = nil
	last_full_t = 0
	next_sync_at = 0
	last_glyph_cnt = -1
	bridge_panel = nil
	bridge_id = nil
	bridge_js_ready = false
end

return M
