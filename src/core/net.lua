local cfg = use("core.cfg")
local ctx = use("core.ctx")
local log = use("core.log")

local ok_json, JSON = pcall(require, "assets.JSON")
if not ok_json or type(JSON) ~= "table" then
	JSON = nil
end

local ATTR_KEY = "x6_net_v5"
local ATTR_ERR = "x6_net_err"
local ATTR_ACK = "x6_net_ack"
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

local SYNC_BODY_JS = [=[
	var root = $.GetContextPanel();
	if (!root) return;
	try {
		if (typeof CustomNetTables === "undefined") throw Error("no CustomNetTables");
		var ginfo = safeGet("glyph", "info");
		if (!ginfo && !safeGet("custom_pick", "game_mode") && !safeGet("players_heroes", "0"))
			throw Error("tables not ready");
		var G = (typeof GameUI !== "undefined" && GameUI.CustomUIConfig) ? GameUI.CustomUIConfig() : root;
		if (!G._x6s6) {
			G._x6s6 = {
				pstats: {},
				kunkka: null,
				tooltip: {},
				heroes: {},
				choise: null,
				wave: null,
				necro: null,
				seq: 0
			};
		}
		var S = G._x6s6;
		var hooks = root._x6_event_hooks;
		if (!hooks || hooks.state !== S) {
			hooks = {state: S};
			root._x6_event_hooks = hooks;
		}
		S.panel = root;
		function subEv(sub, ev, fn) {
			if (hooks[ev]) return;
			try {
				sub.call(GameEvents, ev, function(d) {
					if (G._x6s6 === S && S.panel === root) fn(d);
				});
				hooks[ev] = true;
			} catch (e) {}
		}
		if (typeof GameEvents !== "undefined" && !hooks.ready) {
			var sub = GameEvents.Subscribe_custom || GameEvents.Subscribe;
			if (sub) {
				subEv(sub, "update_player_stats", function(d) {
					var St = G._x6s6;
					if (!St || !d || d.id === undefined) return;
					St.pstats[String(d.id)] = {
						id: d.id,
						str: d.str || 0,
						agi: d.agi || 0,
						int: d.int || 0,
						cast_range: d.cast_range || 0,
						cdr: d.cdr !== undefined ? d.cdr : 1
					};
				});
				subEv(sub, "UpdateKunkkaPanel", function(d) {
					var St = G._x6s6;
					if (!St || !d) return;
					St.seq++;
					St.kunkka = {
						angle: d.angle || 0,
						distance: d.distance || 0,
						empty: d.empty || 0,
						timer: d.timer || 0,
						seq: St.seq
					};
				});
				subEv(sub, "stats_tooltip_data", function(d) {
					var St = G._x6s6;
					if (!St || !d) return;
					St.seq++;
					St.tooltip[String(d.request || 0)] = {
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
						seq: St.seq
					};
				});
				subEv(sub, "mm_1x6_player_heroes", function(d) {
					var St = G._x6s6;
					if (!St || !d) return;
					var acc = String(d.account || "");
					if (!acc) return;
					if (d.error) {
						St.heroes[acc] = { err: 1, rows: [] };
						return;
					}
					var part = Number(d.part || 1);
					if (part <= 1 || !St.heroes[acc] || !St.heroes[acc].rows) {
						St.heroes[acc] = { err: 0, rows: [] };
					}
					var dst = St.heroes[acc].rows;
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
				subEv(sub, "show_choise", function(d) {
					var St = G._x6s6;
					if (!St || !d) return;
					St.seq++;
					var arr = [];
					if (d.choise) {
						for (var k in d.choise) {
							var c = d.choise[k];
							if (c && c.name) arr.push({ idx: Number(k), name: c.name, sn: c.skill_number || 0 });
						}
					}
					St.choise = { rarity: d.rarity || "", after_legen: d.after_legen || 0, refresh: d.refresh || 0, choise: arr, seq: St.seq };
				});
				subEv(sub, "end_choise", function() {
					var St = G._x6s6;
					if (!St) return;
					St.seq++;
					St.choise = null;
				});
				subEv(sub, "timer_progress", function(d) {
					var St = G._x6s6;
					if (!St || !d) return;
					var w = St.wave;
					if (!w) { w = {}; St.wave = w; }
					if (d.time !== undefined) w.time = Number(d.time);
					if (d.max !== undefined) w.max = Number(d.max);
					if (d.units !== undefined) w.units = Number(d.units);
					if (d.units_max !== undefined) w.units_max = Number(d.units_max);
					if (d.mode !== undefined) w.mode = String(d.mode);
					if (d.stage !== undefined) w.stage = Number(d.stage);
					if (d.name !== undefined) w.name = String(d.name);
					if (d.number !== undefined) w.number = Number(d.number);
					if (d.started !== undefined) w.started = Number(d.started);
					w.gt = (typeof Game !== "undefined" && Game.GetGameTime) ? Game.GetGameTime() : 0;
				});
				subEv(sub, "NecroWave_think", function(d) {
					var St = G._x6s6;
					if (!St || !d) return;
					St.necro = {
						time: Number(d.time || 0),
						max: Number(d.max || 0),
						gt: (typeof Game !== "undefined" && Game.GetGameTime) ? Game.GetGameTime() : 0
					};
				});
				subEv(sub, "NecroWave_hide", function() {
					var St = G._x6s6;
					if (!St) return;
					St.necro = null;
				});
				hooks.ready = hooks.update_player_stats && hooks.UpdateKunkkaPanel && hooks.stats_tooltip_data &&
					hooks.mm_1x6_player_heroes && hooks.show_choise && hooks.end_choise &&
					hooks.timer_progress && hooks.NecroWave_think && hooks.NecroWave_hide;
			}
		}
		function safeGet(tbl, key) {
			try {
				return CustomNetTables.GetTableValue(tbl, key);
			} catch (e) {
				return null;
			}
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
				var v = safeGet(tbl, String(i));
				if (v) res[String(i)] = v;
			}
			return res;
		}
		function readNetworth(maxId) {
			var res = {};
			for (var i = 0; i < maxId; i++) {
				var v = safeGet("networth_players", String(i));
				if (v) res[String(i)] = packNetworth(v);
			}
			return res;
		}
		function readSubData(maxId) {
			var res = {};
			for (var i = 0; i < maxId; i++) {
				var v = safeGet("sub_data", String(i));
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
		var maxId = 14;
		var ids = getLocalIds();
		var lp = ids.lp;
		var lt = ids.lt;
		var glyph = {};
		if (ginfo) glyph["info"] = ginfo;
		for (var t = 0; t <= 15; t++) {
			var gv = safeGet("glyph", String(t));
			if (gv) glyph[String(t)] = gv;
		}
		var vr = {};
		var vcfg = safeGet("voice_radius", "config");
		if (vcfg) vr.config = vcfg;
		if (lp >= 0) {
			var vme = safeGet("voice_radius", String(lp));
			if (vme) vr.me = vme;
		}
		var inventory = {};
		if (units && units.length) {
			try {
				for (var u = 0; u < units.length; u++) {
					var unit = units[u];
					if (!Entities.IsValidEntity(unit)) continue;
					var items = [];
					for (var n = 0; n < 7; n++) {
						var slot = n === 6 ? 16 : n;
						var it = Entities.GetItemInSlot(unit, slot);
						if (it < 0 || !Entities.IsValidEntity(it)) continue;
						var name = Abilities.GetAbilityName(it);
						if (!name || name.indexOf("item_recipe") === 0) continue;
						items.push({slot: slot, name: name, cd: Abilities.GetCooldownTimeRemaining(it)});
					}
					if (items.length) inventory[String(unit)] = items;
				}
			} catch (e) {}
		}
		var payload = {
			lp: lp,
			lt: lt,
			upgrades: readIds("upgrades_player", maxId),
			networth: readNetworth(maxId),
			glyph: glyph,
			players_heroes: readIds("players_heroes", maxId),
			inventory: inventory,
			spectator_points: readIds("spectator_points", maxId),
			voice_radius: vr,
			pstats: S.pstats,
			tooltip: S.tooltip
		};
		if (S.kunkka) payload.kunkka = S.kunkka;
		if (S.choise) payload.choise = S.choise;
		if (S.wave) payload.wave = S.wave;
		if (S.necro) payload.necro = S.necro;
		if (!inMatch) {
			var cpick = {};
			var cpKeys = ["pick_state", "banned_heroes", "game_mode", "hero_list_extra", "active_player", "player_lobby", "player_list", "lp_offers"];
			for (var j = 0; j < cpKeys.length; j++) {
				var cv = safeGet("custom_pick", cpKeys[j]);
				if (cv) cpick[cpKeys[j]] = cv;
			}
			payload.custom_pick = cpick;
			payload.server_data = readIds("server_data", maxId);
			payload.sub_data = readSubData(maxId);
			payload.player_heroes = S.heroes;
		}
		root.SetAttributeString("x6_net_v5", JSON.stringify(payload));
		root.SetAttributeString("x6_net_err", "");
		S.tick = (S.tick || 0) + 1;
		root.SetAttributeString("x6_net_ack", String(S.tick));
	} catch (e) {
		try { root.SetAttributeString("x6_net_err", String(e)); } catch (_) {}
	}
})(
]=]

local SYNC_MATCH_JS = "(function(units){var inMatch = true;\n" .. SYNC_BODY_JS
local SYNC_PICK_JS = "(function(units){var inMatch = false;\n" .. SYNC_BODY_JS .. ");"
local SYNC_DEFAULT_JS = SYNC_MATCH_JS .. ");"
local RESET_JS = "(function(){var G=(typeof GameUI!=='undefined'&&GameUI.CustomUIConfig)?GameUI.CustomUIConfig():$.GetContextPanel();if(G&&G._x6s6){G._x6s6.pstats={};G._x6s6.kunkka=null;G._x6s6.choise=null;G._x6s6.tooltip={};G._x6s6.heroes={};G._x6s6.wave=null;G._x6s6.necro=null;}})();"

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
		inventory = {},
		kunkka = nil,
		tooltip = {},
		player_heroes = {},
		choise = nil,
		wave = nil,
		necro = nil,
	},
	version = 0,
}

local bridge_panel = nil
local bridge_id = nil
local last_raw = ""
local last_in_match = nil
local next_sync_at = 0
local last_glyph_cnt = -1
local next_warn_at = 0
local stats_seen = false
local stats_attempts = 0
local next_stats_at = 0
local bridge_by_name = false
local subscribers = 0
local missing_inventory = {}
local inventory_units = {}

-- Only ask Panorama for visible units whose native inventory was completely empty.
function M.request_inventory(index)
	missing_inventory[index] = true
end

local function sync_script(in_match)
	if not in_match then return SYNC_PICK_JS end
	if not next(missing_inventory) then return SYNC_DEFAULT_JS end
	local n = 0
	if cfg.v.overlay.enabled and cfg.v.overlay.items then
		for i = 1, #ctx.enemies do
			local h = ctx.enemies[i]
			local index = Entity.GetIndex(h)
			if missing_inventory[index] and NPC.IsVisible(h) then
				n = n + 1
				inventory_units[n] = index
			end
		end
	end
	for k in pairs(missing_inventory) do missing_inventory[k] = nil end
	if n == 0 then return SYNC_DEFAULT_JS end
	return SYNC_MATCH_JS .. "[" .. table.concat(inventory_units, ",", 1, n) .. "]);"
end

function M.subscribe(active)
	subscribers = subscribers + (active and 1 or -1)
	if subscribers < 0 then subscribers = 0 end
end

local function panel_valid(panel)
	return panel:IsValid()
end

local function is_panel_valid(panel)
	if panel == nil then return false end
	local ok, value = pcall(panel_valid, panel)
	return ok and (value == true or value == 1), value, ok
end
M.is_panel_valid = is_panel_valid

local function panel_id(panel)
	return panel:GetID()
end

-- A freshly resolved panel can still be usable when IsValid disagrees.
function M.find_panel(name)
	local ok, panel = pcall(Panorama.GetPanelByName, name, false)
	if not ok or panel == nil then return nil end
	if is_panel_valid(panel) then return panel end
	local got_id, id = pcall(panel_id, panel)
	if got_id and id == name then return panel end
	return nil
end

local function get_attr(panel, key)
	return panel:GetAttribute(key, "")
end

local function read_attr(panel, key)
	local ok, value = pcall(get_attr, panel, key)
	if not ok then return "", tostring(value):sub(1, 100) end
	return type(value) == "string" and value or ""
end

local function probe_panel(panel, name, in_match, by_name, js)
	local valid, value, checked = is_panel_valid(panel)
	local before = read_attr(panel, ATTR_ACK)
	local via_name = by_name or not valid
	local ok, result = pcall(Engine.RunScript, js, via_name and name or panel)
	local ack, err = read_attr(panel, ATTR_ACK)
	if (ack == "" or ack == before) and not via_name then
		via_name = true
		ok, result = pcall(Engine.RunScript, js, name)
		ack, err = read_attr(panel, ATTR_ACK)
	end
	local why = err
	if ack ~= "" and ack ~= before then
		local raw, read_err = read_attr(panel, ATTR_KEY)
		if raw ~= "" then
			if raw == last_raw and last_in_match == in_match then return raw, nil, via_name end
			local decoded_ok, data = pcall(JSON.decode, JSON, raw)
			if decoded_ok and type(data) == "table" and type(data.glyph) == "table" then
				return raw, data, via_name
			end
			why = "decode/" .. tostring(#raw)
		else
			why = read_err or "empty"
		end
	end
	local js_err = read_attr(panel, ATTR_ERR)
	local status = checked and type(value) or "error"
	return nil, string.format("%s:valid=%s/%s,run=%s/%s,%s", name, status,
		tostring(value):sub(1, 80), tostring(ok), tostring(result):sub(1, 80),
		why or (js_err ~= "" and js_err:sub(1, 100) or "no ack"))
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
	d.inventory = type(decoded.inventory) == "table" and decoded.inventory or {}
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
		d.wave = type(decoded.wave) == "table" and decoded.wave or nil
		d.necro = type(decoded.necro) == "table" and decoded.necro or nil
	else
		if decoded.choise ~= nil then
			d.choise = type(decoded.choise) == "table" and decoded.choise or nil
		end
		if decoded.wave ~= nil then
			d.wave = type(decoded.wave) == "table" and decoded.wave or nil
		end
		if decoded.necro ~= nil then
			d.necro = type(decoded.necro) == "table" and decoded.necro or nil
		end
	end
	M.version = M.version + 1

	local gcount = count_keys(d.glyph)
	if M.version == 1 or gcount ~= last_glyph_cnt or (not stats_seen and next(d.player_stats)) then
		stats_seen = next(d.player_stats) ~= nil
		last_glyph_cnt = gcount
		log.info("net sync", { ver = M.version, panel = bridge_id or "?", glyph_keys = gcount,
			orbs = count_keys(d.spectator_points), stats = count_keys(d.player_stats) })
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

	local in_match = ctx.in_game and ctx.me ~= nil
	local raw, data, by_name
	local js = sync_script(in_match)
	if bridge_panel ~= nil and last_in_match == in_match then
		local p = bridge_panel
		if bridge_by_name or not is_panel_valid(p) then
			local ok, fresh = pcall(Panorama.GetPanelByName, bridge_id, false)
			p = ok and fresh or nil
		end
		if p ~= nil then
			raw, data, by_name = probe_panel(p, bridge_id, in_match, bridge_by_name, js)
			bridge_panel, bridge_by_name = p, by_name
		end
	end
	if not raw then
		bridge_panel, bridge_id, bridge_by_name = nil, nil, false
		local diag = cfg.v.core.debug and t >= next_warn_at and {} or nil
		for i = 1, #PANEL_CANDIDATES do
			local name = PANEL_CANDIDATES[i]
			local ok, p = pcall(Panorama.GetPanelByName, name, false)
			if ok and p ~= nil then
				raw, data, by_name = probe_panel(p, name, in_match, false, js)
				if raw then
					bridge_panel, bridge_id, bridge_by_name = p, name, by_name
					if cfg.v.core.debug then
						local _, value, checked = is_panel_valid(p)
						log.info("net bridge ready", { panel = name, in_match = in_match,
							via = by_name and "name" or "panel",
							valid = (checked and type(value) or "error") .. "/" .. tostring(value) })
					end
					break
				end
				if diag then diag[#diag + 1] = data end
			end
		end
		if not raw then
			if diag then
				next_warn_at = t + 30
				log.info("net bridge waiting", { in_match = in_match, found = #diag, diag = table.concat(diag, ";") })
			end
			return
		end
	end

	M.synced_at = ctx.now
	if data then
		last_raw, last_in_match = raw, in_match
		apply_decoded(data, true)
	end
	if in_match and stats_attempts < 3 and t >= next_stats_at and not next(M.data.player_stats) then
		next_stats_at = t + 5
		stats_attempts = stats_attempts + 1
		M.send_custom("request_player_stats", {})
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
	local ctx_panel = is_panel_valid(panel_override) and panel_override or nil
	if not ctx_panel and panel_override then
		local ok, name = pcall(panel_id, panel_override)
		if ok and type(name) == "string" and name ~= "" then ctx_panel = name end
	end
	if not ctx_panel and bridge_by_name then ctx_panel = bridge_id end
	if not ctx_panel then
		ctx_panel = M.find_panel("LoadAfterPick") or (is_panel_valid(bridge_panel) and bridge_panel)
			or M.find_panel("Upgrades_Button") or M.find_panel("hero_pick")
	end
	if ctx_panel == nil then return false end
	local ok_run, res_run = pcall(Engine.RunScript, js, ctx_panel)
	return ok_run and (res_run == true or res_run == 1)
end

function M.reset()
	if bridge_by_name or is_panel_valid(bridge_panel) then
		pcall(Engine.RunScript, RESET_JS, bridge_by_name and bridge_id or bridge_panel)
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
	M.data.inventory = {}
	M.synced_at = nil
	missing_inventory = {}
	M.data.kunkka = nil
	M.data.tooltip = {}
	M.data.player_heroes = {}
	M.data.choise = nil
	M.data.wave = nil
	M.data.necro = nil
	M.version = 0
	last_raw = ""
	last_in_match = nil
	next_sync_at = 0
	last_glyph_cnt = -1
	next_warn_at = 0
	stats_attempts, next_stats_at = 0, 0
	stats_seen = false
	bridge_by_name = false
	bridge_panel = nil
	bridge_id = nil
end

return M
