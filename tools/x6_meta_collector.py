#!/usr/bin/env python3
"""Collector and analyzer for Dota 1x6 Hall of Fame (solo 1x6) match data."""

from __future__ import annotations

import argparse
import concurrent.futures
import glob
import json
import re
import threading
import time
import urllib.error
import urllib.request
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

BASE_URL = "https://proxystats.dota1x6.com/api"
USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
REPO_ROOT = Path(__file__).resolve().parents[1]

HERO_NAMES_RU: dict[str, str] = {
    "npc_dota_hero_abaddon": "Абаддон",
    "npc_dota_hero_alchemist": "Алхимик",
    "npc_dota_hero_antimage": "Анти-Маг",
    "npc_dota_hero_arc_warden": "Арк Варден",
    "npc_dota_hero_axe": "Акс",
    "npc_dota_hero_bane": "Бейн",
    "npc_dota_hero_bloodseeker": "Бладсикер",
    "npc_dota_hero_bristleback": "Бристлбек",
    "npc_dota_hero_broodmother": "Бруда",
    "npc_dota_hero_centaur": "Кентавр",
    "npc_dota_hero_crystal_maiden": "Кристал Мейден",
    "npc_dota_hero_drow_ranger": "Дроу Рейнджер",
    "npc_dota_hero_ember_spirit": "Эмбер Спирит",
    "npc_dota_hero_enigma": "Энигма",
    "npc_dota_hero_furion": "Фурион",
    "npc_dota_hero_hoodwink": "Худвинк",
    "npc_dota_hero_huskar": "Хускар",
    "npc_dota_hero_invoker": "Инвокер",
    "npc_dota_hero_jakiro": "Джакиро",
    "npc_dota_hero_juggernaut": "Джаггернаут",
    "npc_dota_hero_kunkka": "Кункка",
    "npc_dota_hero_legion_commander": "Легионка",
    "npc_dota_hero_leshrac": "Лешрак",
    "npc_dota_hero_life_stealer": "Лайфстилер",
    "npc_dota_hero_lina": "Лина",
    "npc_dota_hero_marci": "Марси",
    "npc_dota_hero_mars": "Марс",
    "npc_dota_hero_monkey_king": "Манки Кинг",
    "npc_dota_hero_morphling": "Морфлинг",
    "npc_dota_hero_muerta": "Муэрта",
    "npc_dota_hero_nevermore": "Шадоу Финд",
    "npc_dota_hero_night_stalker": "Найт Сталкер",
    "npc_dota_hero_nyx_assassin": "Никс",
    "npc_dota_hero_ogre_magi": "Огр Маг",
    "npc_dota_hero_pangolier": "Пангольер",
    "npc_dota_hero_phantom_assassin": "Фантомка",
    "npc_dota_hero_primal_beast": "Праймл Бист",
    "npc_dota_hero_puck": "Пак",
    "npc_dota_hero_pudge": "Пудж",
    "npc_dota_hero_queenofpain": "Квопа",
    "npc_dota_hero_razor": "Разор",
    "npc_dota_hero_sand_king": "Сэнд Кинг",
    "npc_dota_hero_skeleton_king": "Врайс Кинг",
    "npc_dota_hero_skywrath_mage": "Скайврат Маг",
    "npc_dota_hero_slark": "Сларк",
    "npc_dota_hero_snapfire": "Снэпфайр",
    "npc_dota_hero_sniper": "Снайпер",
    "npc_dota_hero_sven": "Свен",
    "npc_dota_hero_templar_assassin": "Темпларка",
    "npc_dota_hero_terrorblade": "Террорблейд",
    "npc_dota_hero_tinker": "Тинкер",
    "npc_dota_hero_troll_warlord": "Тролль",
    "npc_dota_hero_void_spirit": "Войд Спирит",
    "npc_dota_hero_witch_doctor": "Витч Доктор",
    "npc_dota_hero_zuus": "Зевс",
}

HERO_NAMES_EN: dict[str, str] = {
    "npc_dota_hero_furion": "Nature's Prophet",
    "npc_dota_hero_nevermore": "Shadow Fiend",
    "npc_dota_hero_queenofpain": "Queen of Pain",
    "npc_dota_hero_skeleton_king": "Wraith King",
    "npc_dota_hero_zuus": "Zeus",
    "npc_dota_hero_antimage": "Anti-Mage",
    "npc_dota_hero_life_stealer": "Lifestealer",
}

EXCLUDED_EXACT_ITEMS: set[str] = {
    "item_aegis",
    "item_cheese",
    "item_refresher_shard",
    "item_rapier_custom",
    "item_rapier",
    "item_gem_custom",
    "item_gem",
    "item_tpscroll",
    "item_ward_observer",
    "item_ward_sentry",
    "item_ward_dispenser",
    "item_dust",
    "item_smoke_of_deceit",
    "item_clarity",
    "item_flask",
    "item_tango",
    "item_enchanted_mango",
    "item_faerie_fire",
    "item_blood_grenade_custom",
    "item_infused_raindrop",
    "item_blue_upgrade",
    "item_gray_upgrade",
    "item_purple_upgrade",
    "item_purple_upgrade_shop",
    "item_patrol_razor",
    "item_patrol_trap",
    "item_grisgris_custom",
    "item_muerta_shovel_custom",
    "item_muerta_mercy_custom",
    "item_muerta_mercy_and_grace_custom",
    "item_muerta_mercy_and_grace_full_custom",
    # Raw basic components that should not occupy final 6-slot build suggestions
    "item_branches",
    "item_gauntlets",
    "item_mantle",
    "item_slippers",
    "item_circlet",
    "item_crown",
    "item_diadem",
    "item_quelling_blade",
    "item_magic_stick_custom",
    "item_magic_stick",
    "item_boots",
    "item_blades_of_attack",
    "item_chainmail",
    "item_robe",
    "item_gloves",
    "item_sobi_mask",
    "item_ring_of_regen",
    "item_ring_of_protection",
    "item_blight_stone",
    "item_orb_of_venom",
    "item_orb_of_frost",
    "item_wind_lace",
    "item_fluffy_hat",
    "item_belt_of_strength",
    "item_boots_of_elves",
    "item_ogre_axe",
    "item_blade_of_alacrity",
    "item_staff_of_wizardry",
    "item_broadsword_custom",
    "item_claymore_custom",
    "item_javelin_custom",
    "item_mithril_hammer",
    "item_cloak_custom",
    "item_shawl_custom",
    "item_helm_of_iron_will",
    "item_lifesteal_custom",
    "item_voodoo_mask_custom",
    "item_ring_of_health",
    "item_void_stone",
    "item_ring_of_tarrasque",
    "item_vitality_booster",
    "item_energy_booster",
    "item_point_booster",
    "item_platemail",
    "item_splintmail",
    "item_talisman_of_evasion_custom",
    "item_hyperstone",
    "item_ultimate_orb",
    "item_demon_edge",
    "item_eagle",
    "item_reaver",
    "item_mystic_staff",
    "item_relic",
    "item_pers",
    "item_soul_booster",
    "item_quarterstaff_custom",
    "item_oblivion_staff_custom",
    "item_blitz_knuckles_custom",
    "item_buckler",
}

ITEM_PRETTY_OVERRIDES: dict[str, str] = {
    "item_bfury_custom": "Battle Fury",
    "item_black_king_bar_custom": "BKB",
    "item_greater_crit_custom": "Daedalus",
    "item_lesser_crit_custom": "Crystalys",
    "item_sheepstick_custom": "Scythe of Vyse",
    "item_sphere_custom": "Linken's Sphere",
    "item_cyclone_custom": "Eul's Scepter",
    "item_invis_sword_custom": "Shadow Blade",
    "item_ancient_janggo_custom": "Drum of Endurance",
    "item_ultimate_scepter": "Aghanim's Scepter",
    "item_ultimate_scepter_2": "Aghanim's Blessing",
    "item_angels_demise_custom": "Khanda",
    "item_gungir_custom": "Gleipnir",
    "item_assault_custom": "Assault Cuirass",
    "item_heart_custom": "Heart of Tarrasque",
    "item_manta_custom": "Manta Style",
    "item_pers": "Perseverance",
    "item_vladmir_custom": "Vladmir's Offering",
    "item_pipe_custom": "Pipe of Insight",
    "item_shivas_guard_custom": "Shiva's Guard",
    "item_skadi_custom": "Eye of Skadi",
    "item_satanic_custom": "Satanic",
    "item_starforge_seal_custom": "Starforge Seal",
    "item_crellas_crozier_custom": "Crella's Crozier",
    "item_berserkers_sabatons_custom": "Berserker's Sabatons",
    "item_hydras_breath_custom": "Hydra's Breath",
    "item_ristuls_devotion": "Ristul's Devotion",
    "item_specialists_array_custom": "Specialist's Array",
}


def is_build_item(item_name: str) -> bool:
    if not item_name or not item_name.startswith("item_"):
        return False
    if item_name.startswith("item_recipe_") or item_name.startswith("item_alchemist_gold_"):
        return False
    return item_name not in EXCLUDED_EXACT_ITEMS


def http_json(
    method: str,
    path: str,
    body: Any = None,
    retries: int = 4,
    timeout: float = 15.0,
) -> Any:
    url = path if path.startswith("http") else f"{BASE_URL}{path}"
    headers = {
        "User-Agent": USER_AGENT,
        "Accept": "application/json",
    }
    data_bytes = None
    if method.upper() == "POST":
        headers["Content-Type"] = "application/json"
        payload = [] if body is None else body
        data_bytes = json.dumps(payload).encode("utf-8")

    last_err: Exception | None = None
    for attempt in range(retries):
        req = urllib.request.Request(url, data=data_bytes, headers=headers, method=method.upper())
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                raw = resp.read().decode("utf-8")
                return json.loads(raw)
        except urllib.error.HTTPError as exc:
            last_err = exc
            if exc.code == 429 or 500 <= exc.code < 600:
                retry_after = exc.headers.get("Retry-After") if exc.headers else None
                wait_s = float(retry_after) if retry_after and retry_after.isdigit() else (1.0 * (2 ** attempt))
                time.sleep(min(wait_s, 15.0))
                continue
            raise
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
            last_err = exc
            time.sleep(min(1.0 * (2 ** attempt), 10.0))

    raise RuntimeError(f"HTTP request failed after {retries} attempts: {method} {url} ({last_err})")


def pretty_hero_en(hero_name: str) -> str:
    if not hero_name:
        return "Unknown"
    if hero_name in HERO_NAMES_EN:
        return HERO_NAMES_EN[hero_name]
    short = hero_name.removeprefix("npc_dota_hero_")
    return " ".join(part.capitalize() for part in short.split("_"))


def pretty_hero_ru(hero_name: str) -> str:
    return HERO_NAMES_RU.get(hero_name, pretty_hero_en(hero_name))


def pretty_item(item_name: str) -> str:
    if item_name in ITEM_PRETTY_OVERRIDES:
        return ITEM_PRETTY_OVERRIDES[item_name]
    short = item_name.removeprefix("item_").removesuffix("_custom")
    return " ".join(part.capitalize() for part in short.split("_"))


def pretty_talent(talent_key: str) -> str:
    if not talent_key or talent_key == "none":
        return "None"
    short = talent_key
    for prefix in ("antimage_", "lifestealer_", "nature_"):
        if short.startswith(prefix):
            short = short.removeprefix(prefix)
            break
    return " ".join(part.capitalize() for part in short.split("_"))


def load_orange_talents_meta(src_dir: Path) -> dict[str, dict[str, dict[str, Any]]]:
    tv_path = src_dir / "scripts" / "vscripts" / "talents_values.lua"
    result: dict[str, dict[str, dict[str, Any]]] = {}
    if not tv_path.exists():
        return result

    txt = tv_path.read_text(encoding="utf-8", errors="replace")
    cur_hero: str | None = None
    cur_mod: str | None = None
    cur_data: dict[str, Any] = {}

    def flush() -> None:
        if cur_hero and cur_mod and cur_data.get("rarity") == "orange":
            icon = str(cur_data.get("skill_icon") or cur_data.get("mini_icon") or "").strip().lower()
            if icon:
                result.setdefault(cur_hero, {})[icon] = {
                    "modifier": cur_mod,
                    "skill_number": int(cur_data.get("skill_number") or 0),
                    "raw_icon": str(cur_data.get("skill_icon") or icon),
                }

    for line in txt.splitlines():
        mh = re.match(r"^\s*(npc_dota_hero_[a-z0-9_]+)\s*=", line)
        if mh:
            flush()
            cur_mod = None
            cur_data = {}
            cur_hero = mh.group(1)
            result.setdefault(cur_hero, {})
            continue
        mm = re.match(r'^\s*\["(modifier_[^"]+)"\]\s*=', line)
        if mm and cur_hero:
            flush()
            cur_mod = mm.group(1)
            cur_data = {}
            continue
        if cur_mod:
            for k in ("rarity", "skill_icon", "mini_icon"):
                mk = re.match(rf'^\s*{k}\s*=\s*"([^"]+)"', line)
                if mk:
                    cur_data[k] = mk.group(1)
            ms = re.match(r"^\s*skill_number\s*=\s*(\d+)", line)
            if ms:
                cur_data["skill_number"] = int(ms.group(1))

    flush()
    return result


def load_item_textures(src_dir: Path) -> dict[str, str]:
    textures: dict[str, str] = {}
    items_dir = src_dir / "scripts" / "npc" / "items"
    if not items_dir.exists():
        return textures

    for fp in glob.glob(str(items_dir / "*.txt")):
        txt = Path(fp).read_text(encoding="utf-8", errors="replace")
        cur: str | None = None
        for line in txt.splitlines():
            m = re.match(r'^\s*"(item_[^"]+)"\s*$', line)
            if m:
                cur = m.group(1)
                continue
            if cur:
                mt = re.match(r'^\s*"AbilityTextureName"\s+"([^"]+)"', line)
                if mt:
                    tex = mt.group(1).strip()
                    if tex.startswith("item_"):
                        tex = tex[5:]
                    if not tex.startswith("item_recipe") and "/" not in tex:
                        textures[cur] = tex
    return textures


def load_existing_matches(raw_path: Path) -> dict[int, dict[str, Any]]:
    matches: dict[int, dict[str, Any]] = {}
    if not raw_path.exists():
        return matches
    with raw_path.open("r", encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                obj = json.loads(line)
            except json.JSONDecodeError:
                continue
            if not isinstance(obj, dict):
                continue
            mid = obj.get("matchId")
            data = obj.get("data")
            if mid is None or isinstance(mid, bool) or not isinstance(data, dict):
                continue
            try:
                mid_int = int(mid)
            except (TypeError, ValueError):
                continue
            matches[mid_int] = data
    return matches


def is_valid_solo_match(data: dict[str, Any], since: str) -> bool:
    meta = data.get("meta")
    players = data.get("players")
    if not isinstance(meta, dict) or not isinstance(players, list):
        return False
    if meta.get("isDuo") is not False:
        return False
    if "duo" in str(meta.get("map") or "").lower():
        return False
    if meta.get("isFinished") is not True:
        return False
    if len(players) != 6:
        return False
    duration = meta.get("durationAtSeconds") or 0
    if duration < 300:
        return False
    created = str(meta.get("createdAt") or "")
    if len(created) < 10 or created[:10] < since:
        return False
    return True


def scan_player_histories(
    player_ids: list[int],
    since: str,
    max_pages: int,
    delay: float,
    label: str,
) -> set[int]:
    discovered: set[int] = set()
    for idx, pid in enumerate(player_ids, start=1):
        for page in range(1, max_pages + 1):
            if delay > 0:
                time.sleep(delay)
            try:
                hist = http_json("GET", f"/v2/matches/history?playerId={pid}&page={page}&count=20")
            except Exception as exc:
                print(f"  [{label}] Player {pid} page {page} failed: {exc}")
                break

            page_data = (hist or {}).get("data") or {}
            values = page_data.get("values") or []
            if not values:
                break

            all_older = True
            for entry in values:
                if not isinstance(entry, dict):
                    continue
                created = str(entry.get("createdAtUtc") or "")
                date_part = created[:10]
                if date_part >= since:
                    all_older = False
                else:
                    continue

                map_name = str(entry.get("mapName") or "").lower()
                if (
                    entry.get("isDuo") is False
                    and entry.get("isFinished") is True
                    and entry.get("place") is not None
                    and "duo" not in map_name
                    and entry.get("matchId") is not None
                ):
                    discovered.add(int(entry["matchId"]))

            if page_data.get("isLastPage") is True or all_older:
                break

        if idx % 15 == 0 or idx == len(player_ids):
            print(f"  [{label}] Scanned {idx}/{len(player_ids)} players -> {len(discovered)} solo match IDs")
    return discovered


def collect_data(args: argparse.Namespace, out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    raw_path = out_dir / "raw_matches.jsonl"

    print(f"[1/4] Fetching updates and leaderboard (since {args.since})...")
    updates = http_json("GET", "/v2/updates/?page=1&count=20")
    (out_dir / "updates.json").write_text(json.dumps(updates, ensure_ascii=False, indent=2), encoding="utf-8")

    leaderboard = http_json("POST", "/match_leaderboard", body=[])
    (out_dir / "leaderboard.json").write_text(json.dumps(leaderboard, ensure_ascii=False, indent=2), encoding="utf-8")

    solo_rows = (leaderboard.get("solo") or [])[: args.max_players]
    player_ids: list[int] = []
    seen_players: set[int] = set()
    for row in solo_rows:
        pid = row.get("playerId")
        if pid is not None and int(pid) not in seen_players:
            seen_players.add(int(pid))
            player_ids.append(int(pid))

    masters_added = 0
    if args.include_masters:
        try:
            masters_resp = http_json("GET", "/v2/leaderboard/heromasters")
            (out_dir / "heromasters.json").write_text(
                json.dumps(masters_resp, ensure_ascii=False, indent=2), encoding="utf-8"
            )
            masters_list = ((masters_resp or {}).get("data") or {}).get("heroMasters") or []
            for row in masters_list:
                pid = row.get("playerId")
                if pid is not None and int(pid) not in seen_players:
                    seen_players.add(int(pid))
                    player_ids.append(int(pid))
                    masters_added += 1
        except Exception as exc:
            print(f"Warning: failed to load heromasters ({exc}), continuing with solo leaderboard only.")

    print(f"Hall of Fame players to scan: {len(player_ids)} (solo={len(solo_rows)}, extra_masters={masters_added})")

    existing = load_existing_matches(raw_path)
    print(f"Already cached matches in {raw_path.name}: {len(existing)}")

    print("[2/4] Scanning Hall of Fame match histories...")
    discovered_ids = scan_player_histories(
        player_ids, args.since, args.max_pages, args.delay, label="HoF"
    )

    if args.expand_min_rating > 0 and existing:
        high_ratings: dict[int, float] = {}
        for data in existing.values():
            if not is_valid_solo_match(data, args.since):
                continue
            for pl in data.get("players") or []:
                pid = pl.get("id")
                r = pl.get("ratingStart")
                if pid is not None and isinstance(r, (int, float)) and r >= args.expand_min_rating:
                    pid_int = int(pid)
                    if pid_int not in seen_players:
                        if r > high_ratings.get(pid_int, 0.0):
                            high_ratings[pid_int] = float(r)

        extra_players = [
            pid for pid, _ in sorted(high_ratings.items(), key=lambda kv: -kv[1])[: args.expand_max_players]
        ]
        if extra_players:
            print(
                f"[2b/4] 1-hop expansion: scanning top {len(extra_players)} players "
                f"with rating >= {args.expand_min_rating}..."
            )
            seen_players.update(extra_players)
            extra_ids = scan_player_histories(
                extra_players,
                args.since,
                min(args.max_pages, 15),
                args.delay,
                label="1-hop",
            )
            discovered_ids.update(extra_ids)

    pending_ids = sorted((mid for mid in discovered_ids if mid not in existing), reverse=True)
    total_pending = len(pending_ids)
    if args.max_new_matches > 0 and total_pending > args.max_new_matches:
        print(
            f"[3/4] Capping pending matches from {total_pending} to newest {args.max_new_matches} "
            f"(cached: {len(existing)})"
        )
        pending_ids = pending_ids[: args.max_new_matches]
    else:
        print(f"[3/4] Matches to download: {total_pending} (cached: {len(existing)})")

    if not pending_ids:
        print("No new matches to download.")
        return

    lock = threading.Lock()
    stats = {"done": 0, "saved": 0, "skipped": 0, "failed": 0}

    def fetch_and_store(mid: int, fh: Any) -> None:
        if args.delay > 0:
            time.sleep(args.delay)
        try:
            resp = http_json("GET", f"/v2/matches/?dotaMatchId={mid}")
            data = (resp or {}).get("data")
            valid = isinstance(data, dict) and is_valid_solo_match(data, args.since)
            with lock:
                stats["done"] += 1
                if valid:
                    fh.write(json.dumps({"matchId": mid, "data": data}, ensure_ascii=False) + "\n")
                    stats["saved"] += 1
                    if stats["saved"] % 25 == 0:
                        fh.flush()
                else:
                    stats["skipped"] += 1
                if stats["done"] % 50 == 0 or stats["done"] == len(pending_ids):
                    print(
                        f"  Progress: {stats['done']}/{len(pending_ids)} "
                        f"(saved={stats['saved']}, skipped={stats['skipped']}, failed={stats['failed']})"
                    )
        except Exception as exc:
            with lock:
                stats["done"] += 1
                stats["failed"] += 1
                if stats["failed"] <= 10:
                    print(f"  Match {mid} failed: {exc}")

    with raw_path.open("a", encoding="utf-8") as fh:
        with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
            futures = [pool.submit(fetch_and_store, mid, fh) for mid in pending_ids]
            for fut in concurrent.futures.as_completed(futures):
                fut.result()
        fh.flush()

    print(
        f"Download complete: saved={stats['saved']}, skipped={stats['skipped']}, failed={stats['failed']}"
    )


def analyze_matches(args: argparse.Namespace, out_dir: Path) -> None:
    raw_path = out_dir / "raw_matches.jsonl"
    if not raw_path.exists():
        raise FileNotFoundError(f"Missing raw matches file: {raw_path}")

    src_dir = Path(args.src_dir)
    talents_meta = load_orange_talents_meta(src_dir)
    item_textures = load_item_textures(src_dir)

    static_cache_path = Path(args.static_cache)
    if talents_meta or item_textures:
        if (not talents_meta or not item_textures) and static_cache_path.exists():
            cached = json.loads(static_cache_path.read_text(encoding="utf-8"))
            if not talents_meta:
                talents_meta = cached.get("orange_talents") or {}
            if not item_textures:
                item_textures = cached.get("item_textures") or {}
        static_cache_path.parent.mkdir(parents=True, exist_ok=True)
        static_cache_path.write_text(
            json.dumps(
                {"orange_talents": talents_meta, "item_textures": item_textures},
                ensure_ascii=False,
                separators=(",", ":"),
            ),
            encoding="utf-8",
        )
    elif static_cache_path.exists():
        cached = json.loads(static_cache_path.read_text(encoding="utf-8"))
        talents_meta = cached.get("orange_talents") or {}
        item_textures = cached.get("item_textures") or {}
        print(
            f"Loaded static metadata cache from {static_cache_path} "
            f"(heroes={len(talents_meta)}, textures={len(item_textures)})"
        )

    raw_map = load_existing_matches(raw_path)
    matches = [
        (mid, data)
        for mid, data in raw_map.items()
        if is_valid_solo_match(data, args.since)
    ]
    matches.sort(key=lambda item: str((item[1].get("meta") or {}).get("createdAt") or ""))

    print(f"[4/4] Analyzing {len(matches)} valid solo matches since {args.since}...")

    dates = [str((d.get("meta") or {}).get("createdAt") or "")[:10] for _, d in matches]
    min_date = min(dates) if dates else args.since
    max_date = max(dates) if dates else args.since

    hero_acc: dict[str, dict[str, Any]] = defaultdict(
        lambda: {
            "games": 0,
            "place_sum": 0,
            "top1": 0,
            "top2": 0,
            "top3": 0,
            "rating_sum": 0,
            "rating_n": 0,
            "dur_sum": 0,
            "pick_order_sum": 0,
            "pick_order_n": 0,
            "dmg_phys_pct_sum": 0.0,
            "dmg_mag_pct_sum": 0.0,
            "dmg_pure_pct_sum": 0.0,
            "dmg_n": 0,
            "high_games": 0,
            "high_place_sum": 0,
            "high_top1": 0,
            "high_top2": 0,
        }
    )

    talent_acc: dict[str, dict[str, dict[str, Any]]] = defaultdict(
        lambda: defaultdict(
            lambda: {
                "games": 0,
                "place_sum": 0,
                "top1": 0,
                "top2": 0,
                "items": defaultdict(lambda: {"games": 0, "place_sum": 0, "top2": 0}),
                "builds": defaultdict(lambda: {"games": 0, "place_sum": 0}),
            }
        )
    )

    matchup_acc: dict[str, dict[str, dict[str, Any]]] = defaultdict(
        lambda: defaultdict(
            lambda: {
                "games": 0,
                "better": 0,
                "place_sum": 0,
                "dmg_total_sum": 0.0,
                "dmg_phys_sum": 0.0,
                "dmg_mag_sum": 0.0,
                "dmg_pure_sum": 0.0,
                "items": defaultdict(lambda: {"games": 0, "place_sum": 0, "top2": 0}),
            }
        )
    )

    talent_matchup_acc: dict[str, dict[str, dict[str, dict[str, Any]]]] = defaultdict(
        lambda: defaultdict(
            lambda: defaultdict(
                lambda: {
                    "games": 0,
                    "better": 0,
                    "place_sum": 0,
                    "top2": 0,
                    "items": defaultdict(lambda: {"games": 0, "place_sum": 0, "top2": 0}),
                }
            )
        )
    )

    for _, match in matches:
        meta = match.get("meta") or {}
        duration = float(meta.get("durationAtSeconds") or 0)
        players = match.get("players") or []

        pick_order_map: dict[str, int] = {}
        for pick in match.get("picks") or []:
            if isinstance(pick, dict) and pick.get("heroName") and pick.get("number") is not None:
                pick_order_map[str(pick["heroName"])] = int(pick["number"]) + 1

        parsed_players: list[dict[str, Any]] = []
        for pl in players:
            if not isinstance(pl, dict):
                continue
            hero = str(pl.get("heroName") or "")
            place = int(pl.get("place") or 0)
            if not hero or place < 1 or place > 6:
                continue

            talents = pl.get("talents") if isinstance(pl.get("talents"), dict) else {}
            orange = str(talents.get("main") or "").strip().lower() or "none"
            raw_items = pl.get("items") if isinstance(pl.get("items"), list) else []
            build_items = sorted({str(it) for it in raw_items if it and is_build_item(str(it))})

            rating = pl.get("ratingStart")
            rating_val = float(rating) if isinstance(rating, (int, float)) else None

            dealt = pl.get("aggregatedDealtDamage") if isinstance(pl.get("aggregatedDealtDamage"), dict) else {}
            d_tot = float(dealt.get("total") or 0)
            d_phys = float(dealt.get("physical") or 0)
            d_mag = float(dealt.get("magical") or 0)
            d_pure = float(dealt.get("pure") or 0)

            recv_map: dict[str, dict[str, float]] = {}
            for src in pl.get("receivedDamages") or []:
                if isinstance(src, dict) and src.get("heroName"):
                    dmg = src.get("damage") if isinstance(src.get("damage"), dict) else {}
                    recv_map[str(src["heroName"])] = {
                        "total": float(dmg.get("total") or 0),
                        "physical": float(dmg.get("physical") or 0),
                        "magical": float(dmg.get("magical") or 0),
                        "pure": float(dmg.get("pure") or 0),
                    }

            ha = hero_acc[hero]
            ha["games"] += 1
            ha["place_sum"] += place
            if place == 1:
                ha["top1"] += 1
            if place <= 2:
                ha["top2"] += 1
            if place <= 3:
                ha["top3"] += 1
            if rating_val is not None:
                ha["rating_sum"] += rating_val
                ha["rating_n"] += 1
                if rating_val >= 1200:
                    ha["high_games"] += 1
                    ha["high_place_sum"] += place
                    if place == 1:
                        ha["high_top1"] += 1
                    if place <= 2:
                        ha["high_top2"] += 1
            ha["dur_sum"] += duration
            if hero in pick_order_map:
                ha["pick_order_sum"] += pick_order_map[hero]
                ha["pick_order_n"] += 1
            if d_tot > 0:
                ha["dmg_phys_pct_sum"] += d_phys / d_tot
                ha["dmg_mag_pct_sum"] += d_mag / d_tot
                ha["dmg_pure_pct_sum"] += d_pure / d_tot
                ha["dmg_n"] += 1

            ta = talent_acc[hero][orange]
            ta["games"] += 1
            ta["place_sum"] += place
            if place == 1:
                ta["top1"] += 1
            if place <= 2:
                ta["top2"] += 1
            for it in build_items:
                it_acc = ta["items"][it]
                it_acc["games"] += 1
                it_acc["place_sum"] += place
                if place <= 2:
                    it_acc["top2"] += 1

            if place <= 2 and 3 <= len(build_items) <= 6:
                core_key = tuple(build_items)
                b_acc = ta["builds"][core_key]
                b_acc["games"] += 1
                b_acc["place_sum"] += place

            parsed_players.append(
                {
                    "hero": hero,
                    "orange": orange,
                    "place": place,
                    "items": build_items,
                    "recv_map": recv_map,
                }
            )

        for pa in parsed_players:
            for pb in parsed_players:
                if pa["hero"] == pb["hero"]:
                    continue
                ma = matchup_acc[pa["hero"]][pb["hero"]]
                ma["games"] += 1
                if pa["place"] < pb["place"]:
                    ma["better"] += 1
                ma["place_sum"] += pa["place"]
                dmg_from = pa["recv_map"].get(pb["hero"])
                if dmg_from:
                    ma["dmg_total_sum"] += dmg_from["total"]
                    ma["dmg_phys_sum"] += dmg_from["physical"]
                    ma["dmg_mag_sum"] += dmg_from["magical"]
                    ma["dmg_pure_sum"] += dmg_from["pure"]
                for it in pa["items"]:
                    mi = ma["items"][it]
                    mi["games"] += 1
                    mi["place_sum"] += pa["place"]
                    if pa["place"] <= 2:
                        mi["top2"] += 1

                tma = talent_matchup_acc[pa["hero"]][pa["orange"]][pb["hero"]]
                tma["games"] += 1
                if pa["place"] < pb["place"]:
                    tma["better"] += 1
                tma["place_sum"] += pa["place"]
                if pa["place"] <= 2:
                    tma["top2"] += 1
                for it in pa["items"]:
                    tmi = tma["items"][it]
                    tmi["games"] += 1
                    tmi["place_sum"] += pa["place"]
                    if pa["place"] <= 2:
                        tmi["top2"] += 1

    updates_file = out_dir / "updates.json"
    patch_dates: list[dict[str, str]] = []
    if updates_file.exists():
        try:
            upd_json = json.loads(updates_file.read_text(encoding="utf-8"))
            for u in ((upd_json.get("data") or {}).get("values") or [])[:10]:
                created = str(u.get("createdAt") or "")[:10]
                if created >= args.since or not patch_dates:
                    patch_dates.append(
                        {
                            "date": created,
                            "type": str(u.get("type") or ""),
                            "ruName": str(u.get("ruName") or ""),
                            "url": str(u.get("url") or ""),
                        }
                    )
        except Exception:
            pass

    heroes_summary: dict[str, Any] = {}
    for hero, ha in sorted(
        hero_acc.items(),
        key=lambda kv: (kv[1]["place_sum"] / max(1, kv[1]["games"]), -kv[1]["games"]),
    ):
        g = ha["games"]
        dn = max(1, ha["dmg_n"])
        phys_pct = round(100.0 * ha["dmg_phys_pct_sum"] / dn, 1)
        mag_pct = round(100.0 * ha["dmg_mag_pct_sum"] / dn, 1)
        pure_pct = round(100.0 * ha["dmg_pure_pct_sum"] / dn, 1)
        dom = max(
            [("physical", phys_pct), ("magical", mag_pct), ("pure", pure_pct)],
            key=lambda x: x[1],
        )[0]

        hero_tal_meta = talents_meta.get(hero, {})
        talents_out: dict[str, Any] = {}
        for t_name, ta in sorted(
            talent_acc[hero].items(),
            key=lambda kv: (-kv[1]["games"], kv[1]["place_sum"] / max(1, kv[1]["games"])),
        ):
            tg = ta["games"]
            items_out = []
            for it_name, it_acc in sorted(
                ta["items"].items(),
                key=lambda kv: (-kv[1]["games"], kv[1]["place_sum"] / max(1, kv[1]["games"])),
            ):
                ig = it_acc["games"]
                items_out.append(
                    {
                        "item": it_name,
                        "games": ig,
                        "pick_rate": round(ig / tg, 3),
                        "avg_place": round(it_acc["place_sum"] / ig, 2),
                        "top2_rate": round(it_acc["top2"] / ig, 3),
                    }
                )
            winning_builds = []
            for core_tuple, b_acc in sorted(
                ta["builds"].items(),
                key=lambda kv: (-kv[1]["games"], kv[1]["place_sum"] / max(1, kv[1]["games"])),
            )[:5]:
                bg = b_acc["games"]
                winning_builds.append(
                    {
                        "items": list(core_tuple),
                        "games": bg,
                        "avg_place": round(b_acc["place_sum"] / bg, 2),
                    }
                )

            t_matchups_out: dict[str, Any] = {}
            for enemy, tma in sorted(
                talent_matchup_acc[hero][t_name].items(),
                key=lambda kv: (-kv[1]["games"], kv[0]),
            ):
                tmg = tma["games"]
                t_items_vs = []
                for it_name, tmi in tma["items"].items():
                    if tmi["games"] < 2:
                        continue
                    t_items_vs.append(
                        {
                            "item": it_name,
                            "games": tmi["games"],
                            "pick_rate": round(tmi["games"] / tmg, 3),
                            "avg_place": round(tmi["place_sum"] / tmi["games"], 2),
                            "top2_rate": round(tmi["top2"] / tmi["games"], 3),
                        }
                    )
                t_items_vs.sort(key=lambda x: (-x["top2_rate"], x["avg_place"], -x["games"]))
                t_matchups_out[enemy] = {
                    "games": tmg,
                    "avg_place": round(tma["place_sum"] / tmg, 2),
                    "top2_rate": round(tma["top2"] / tmg, 3),
                    "better_place_rate": round(tma["better"] / tmg, 3),
                    "items": t_items_vs[:12],
                }

            t_meta = hero_tal_meta.get(t_name, {})
            talents_out[t_name] = {
                "games": tg,
                "share": round(tg / g, 3),
                "avg_place": round(ta["place_sum"] / tg, 2),
                "top1_rate": round(ta["top1"] / tg, 3),
                "top2_rate": round(ta["top2"] / tg, 3),
                "skill_number": t_meta.get("skill_number", 0),
                "modifier": t_meta.get("modifier", ""),
                "items": items_out,
                "winning_builds": winning_builds,
                "matchups": t_matchups_out,
            }

        matchups_out: dict[str, Any] = {}
        for enemy, ma in sorted(matchup_acc[hero].items(), key=lambda kv: (-kv[1]["games"], kv[0])):
            mg = ma["games"]
            best_items_vs = []
            for it_name, mi in ma["items"].items():
                if mi["games"] < 3:
                    continue
                best_items_vs.append(
                    {
                        "item": it_name,
                        "games": mi["games"],
                        "pick_rate": round(mi["games"] / mg, 3),
                        "avg_place": round(mi["place_sum"] / mi["games"], 2),
                        "top2_rate": round(mi["top2"] / mi["games"], 3),
                    }
                )
            best_items_vs.sort(key=lambda x: (-x["top2_rate"], x["avg_place"], -x["games"]))

            matchups_out[enemy] = {
                "games": mg,
                "better_place_rate": round(ma["better"] / mg, 3),
                "avg_place_vs": round(ma["place_sum"] / mg, 2),
                "avg_dmg_received_from": {
                    "total": round(ma["dmg_total_sum"] / mg, 0),
                    "physical": round(ma["dmg_phys_sum"] / mg, 0),
                    "magical": round(ma["dmg_mag_sum"] / mg, 0),
                    "pure": round(ma["dmg_pure_sum"] / mg, 0),
                },
                "best_items_vs": best_items_vs[:10],
            }

        hg = ha["high_games"]
        heroes_summary[hero] = {
            "games": g,
            "avg_place": round(ha["place_sum"] / g, 2),
            "top1_rate": round(ha["top1"] / g, 3),
            "top2_rate": round(ha["top2"] / g, 3),
            "top3_rate": round(ha["top3"] / g, 3),
            "avg_rating": round(ha["rating_sum"] / ha["rating_n"], 0) if ha["rating_n"] else None,
            "avg_duration": round(ha["dur_sum"] / g, 0),
            "avg_pick_order": round(ha["pick_order_sum"] / ha["pick_order_n"], 2) if ha["pick_order_n"] else None,
            "damage_profile": {
                "physical_pct": phys_pct,
                "magical_pct": mag_pct,
                "pure_pct": pure_pct,
                "dominant": dom,
            },
            "high_mmr": {
                "min_rating": 1200,
                "games": hg,
                "avg_place": round(ha["high_place_sum"] / hg, 2) if hg else None,
                "top1_rate": round(ha["high_top1"] / hg, 3) if hg else None,
                "top2_rate": round(ha["high_top2"] / hg, 3) if hg else None,
            },
            "talents": talents_out,
            "matchups": matchups_out,
        }

    summary = {
        "generated_at_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "since": args.since,
        "date_range": {"min": min_date, "max": max_date},
        "total_matches": len(matches),
        "total_player_rows": sum(h["games"] for h in heroes_summary.values()),
        "patches": patch_dates,
        "heroes": heroes_summary,
    }
    (out_dir / "meta_summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    write_markdown_report(out_dir / "meta_report.md", summary)
    write_builds_text(out_dir / "hero_builds_export.txt", summary)

    lua_path = Path(args.lua_out)
    write_lua_db(lua_path, summary, item_textures)

    module_msg = ""
    if args.module_out:
        mod_path = Path(args.module_out)
        write_compact_module_db(mod_path, summary, item_textures)
        module_msg = f", module DB written to {mod_path} ({mod_path.stat().st_size} bytes)"

    injected_msg = ""
    if args.inject_script:
        inject_path = Path(args.inject_script)
        if inject_path.exists():
            db_block = build_embedded_db(summary, item_textures)
            inject_db_into_script(inject_path, db_block)
            injected_msg = f" and injected into {inject_path} ({inject_path.stat().st_size} bytes)"

    print(
        f"Reports written to {out_dir}, Lua DB written to {lua_path} ({lua_path.stat().st_size} bytes){module_msg}{injected_msg}"
    )


def lua_str(s: str) -> str:
    escaped = (
        s.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\r", "")
    )
    return f'"{escaped}"'


def render_lua_db(
    summary: dict[str, Any],
    item_textures: dict[str, str],
    min_vit_games: int = 2,
    max_vit_items: int = 12,
) -> str:
    heroes = summary["heroes"]
    sorted_hero_keys = sorted(heroes.keys())
    hero_idx = {hk: idx + 1 for idx, hk in enumerate(sorted_hero_keys)}

    used_items: set[str] = set()
    for hk in sorted_hero_keys:
        h = heroes[hk]
        for tn, td in h["talents"].items():
            if tn == "none" or td["games"] < 3:
                continue
            for it in td["items"][:24]:
                used_items.add(it["item"])
            for ek, tm in td["matchups"].items():
                if ek not in hero_idx:
                    continue
                cnt = 0
                for it in tm["items"]:
                    if it["games"] >= min_vit_games:
                        used_items.add(it["item"])
                        cnt += 1
                        if cnt >= max_vit_items:
                            break

    sorted_items = sorted(used_items)
    item_idx = {ik: idx + 1 for idx, ik in enumerate(sorted_items)}

    lines: list[str] = [
        "local DB = {",
        "  meta = {",
        f"    since = {lua_str(summary['since'])},",
        f"    min_date = {lua_str(summary['date_range']['min'])},",
        f"    max_date = {lua_str(summary['date_range']['max'])},",
        f"    matches = {int(summary['total_matches'])},",
        "  },",
        "  items = {},",
        "  hero_idx = {},",
        "  heroes = {},",
        "}",
    ]

    for idx, ik in enumerate(sorted_items, start=1):
        tex = item_textures.get(ik) or ik.removeprefix("item_").removesuffix("_custom")
        lines.append(
            f"DB.items[{idx}] = {{ k = {lua_str(ik)}, n = {lua_str(pretty_item(ik))}, tex = {lua_str(tex)} }}"
        )

    for hk in sorted_hero_keys:
        lines.append(f"DB.hero_idx[{lua_str(hk)}] = {hero_idx[hk]}")

    for hk in sorted_hero_keys:
        hid = hero_idx[hk]
        h = heroes[hk]
        dp = h["damage_profile"]
        dmg_tbl = f"{{ {round(dp['physical_pct'])}, {round(dp['magical_pct'])}, {round(dp['pure_pct'])} }}"

        vs_parts: list[str] = []
        for ek, mv in h["matchups"].items():
            eid = hero_idx.get(ek)
            if not eid:
                continue
            vs_parts.append(
                f"[{eid}]={{{mv['games']},{mv['avg_place_vs']:.2f},{mv['better_place_rate']:.3f}}}"
            )

        tal_entries = [
            (tn, td)
            for tn, td in h["talents"].items()
            if tn != "none" and td["games"] >= 3
        ]
        tal_entries.sort(key=lambda kv: (kv[1].get("skill_number") or 99, -kv[1]["games"]))
        tal_entries = tal_entries[:4]

        lines.append(f"DB.heroes[{hid}] = {{")
        lines.append(
            f"  id = {hid}, k = {lua_str(hk)}, ru = {lua_str(pretty_hero_ru(hk))}, en = {lua_str(pretty_hero_en(hk))},"
        )
        lines.append(
            f"  g = {h['games']}, pl = {h['avg_place']:.2f}, t1 = {h['top1_rate']:.3f}, t2 = {h['top2_rate']:.3f}, dmg = {dmg_tbl},"
        )
        lines.append("  vs = { " + ", ".join(vs_parts) + " },")
        lines.append("  tal = {")

        for tn, td in tal_entries:
            tvs_parts: list[str] = []
            vit_parts: list[str] = []
            for ek, tm in td["matchups"].items():
                eid = hero_idx.get(ek)
                if not eid:
                    continue
                tvs_parts.append(
                    f"[{eid}]={{{tm['games']},{tm['avg_place']:.2f},{tm['top2_rate']:.3f},{tm['better_place_rate']:.3f}}}"
                )
                vit_rows = [
                    f"{{{item_idx[it['item']]},{it['games']},{it['avg_place']:.2f},{it['top2_rate']:.3f}}}"
                    for it in tm["items"]
                    if it["games"] >= min_vit_games and it["item"] in item_idx
                ][:max_vit_items]
                if vit_rows:
                    vit_parts.append(f"[{eid}]={{" + ",".join(vit_rows) + "}")

            base_it_rows = [
                f"{{{item_idx[it['item']]},{it['games']},{it['avg_place']:.2f},{it['top2_rate']:.3f}}}"
                for it in td["items"][:24]
                if it["item"] in item_idx
            ]

            lines.append("    {")
            lines.append(
                f"      k = {lua_str(tn)}, s = {int(td.get('skill_number') or 0)}, "
                f"mod = {lua_str(td.get('modifier') or '')}, n = {lua_str(pretty_talent(tn))},"
            )
            lines.append(
                f"      g = {td['games']}, pl = {td['avg_place']:.2f}, t1 = {td['top1_rate']:.3f}, t2 = {td['top2_rate']:.3f},"
            )
            lines.append("      vs = { " + ", ".join(tvs_parts) + " },")
            lines.append("      it = { " + ", ".join(base_it_rows) + " },")
            lines.append("      vit = { " + ", ".join(vit_parts) + " },")
            lines.append("    },")

        lines.append("  },")
        lines.append("}")

    lines.append("return DB")
    return "\n".join(lines) + "\n"


def write_lua_db(lua_path: Path, summary: dict[str, Any], item_textures: dict[str, str]) -> None:
    lua_path.parent.mkdir(parents=True, exist_ok=True)
    content = render_lua_db(summary, item_textures, min_vit_games=2, max_vit_items=12)
    if len(content.encode("utf-8")) > 4_000_000:
        content = render_lua_db(summary, item_textures, min_vit_games=3, max_vit_items=8)
    lua_path.write_text(content, encoding="utf-8")


def render_embedded_db(
    summary: dict[str, Any],
    item_textures: dict[str, str],
    min_vit_games: int = 2,
    max_vit_items: int = 8,
) -> str:
    heroes = summary["heroes"]
    sorted_hero_keys = sorted(heroes.keys())
    hero_idx = {hk: idx + 1 for idx, hk in enumerate(sorted_hero_keys)}

    used_items: set[str] = set()
    for hk in sorted_hero_keys:
        h = heroes[hk]
        for tn, td in h["talents"].items():
            if tn == "none" or td["games"] < 3:
                continue
            for it in td["items"][:24]:
                used_items.add(it["item"])
            for ek, tm in td["matchups"].items():
                if ek not in hero_idx:
                    continue
                cnt = 0
                for it in tm["items"]:
                    if it["games"] >= min_vit_games:
                        used_items.add(it["item"])
                        cnt += 1
                        if cnt >= max_vit_items:
                            break

    sorted_items = sorted(used_items)
    item_idx = {ik: idx + 1 for idx, ik in enumerate(sorted_items)}

    lines: list[str] = [
        "-- @gen:db",
        "DB = {",
        f"  meta = {{ since = {lua_str(summary['since'])}, min_date = {lua_str(summary['date_range']['min'])}, max_date = {lua_str(summary['date_range']['max'])}, matches = {int(summary['total_matches'])} }},",
        "  items = {},",
        "  hero_idx = {},",
        "  heroes = {},",
        "}",
        "do",
        "  local function _init_dict(D)",
    ]

    for idx, ik in enumerate(sorted_items, start=1):
        tex = item_textures.get(ik) or ik.removeprefix("item_").removesuffix("_custom")
        short_k = ik.removeprefix("item_")
        lines.append(
            f"    D.items[{idx}]={{k={lua_str(short_k)},n={lua_str(pretty_item(ik))},tex={lua_str(tex)}}}"
        )

    for hk in sorted_hero_keys:
        lines.append(f"    D.hero_idx[{lua_str(hk)}]={hero_idx[hk]}")

    lines.extend(["  end", "  _init_dict(DB)", "end"])

    chunk_size = 15
    for start in range(0, len(sorted_hero_keys), chunk_size):
        chunk = sorted_hero_keys[start : start + chunk_size]
        fn_name = f"_init_h{start // chunk_size + 1}"
        lines.extend(["do", f"  local function {fn_name}(D)"])
        for hk in chunk:
            hid = hero_idx[hk]
            h = heroes[hk]
            dp = h["damage_profile"]
            dmg_tbl = f"{{{round(dp['physical_pct'])},{round(dp['magical_pct'])},{round(dp['pure_pct'])}}}"

            vs_parts: list[str] = []
            for ek, mv in h["matchups"].items():
                eid = hero_idx.get(ek)
                if not eid:
                    continue
                vs_parts.append(
                    f"[{eid}]={{{mv['games']},{mv['avg_place_vs']:.2f},{mv['better_place_rate']:.3f}}}"
                )

            tal_entries = [
                (tn, td)
                for tn, td in h["talents"].items()
                if tn != "none" and td["games"] >= 3
            ]
            tal_entries.sort(key=lambda kv: (kv[1].get("skill_number") or 99, -kv[1]["games"]))
            tal_entries = tal_entries[:4]

            lines.append(f"    D.heroes[{hid}]={{")
            lines.append(
                f"      id={hid},k={lua_str(hk)},ru={lua_str(pretty_hero_ru(hk))},en={lua_str(pretty_hero_en(hk))},"
            )
            lines.append(
                f"      g={h['games']},pl={h['avg_place']:.2f},t1={h['top1_rate']:.3f},t2={h['top2_rate']:.3f},dmg={dmg_tbl},"
            )
            lines.append("      vs={" + ",".join(vs_parts) + "},")
            lines.append("      tal={")

            for tn, td in tal_entries:
                tvs_parts: list[str] = []
                vit_parts: list[str] = []
                for ek, tm in td["matchups"].items():
                    eid = hero_idx.get(ek)
                    if not eid:
                        continue
                    tvs_parts.append(
                        f"[{eid}]={{{tm['games']},{tm['avg_place']:.2f},{tm['top2_rate']:.3f},{tm['better_place_rate']:.3f}}}"
                    )
                    vit_rows = [
                        f"{{{item_idx[it['item']]},{it['games']},{it['avg_place']:.2f},{it['top2_rate']:.3f}}}"
                        for it in tm["items"]
                        if it["games"] >= min_vit_games and it["item"] in item_idx
                    ][:max_vit_items]
                    if vit_rows:
                        vit_parts.append(f"[{eid}]={{" + ",".join(vit_rows) + "}")

                base_it_rows = [
                    f"{{{item_idx[it['item']]},{it['games']},{it['avg_place']:.2f},{it['top2_rate']:.3f}}}"
                    for it in td["items"][:24]
                    if it["item"] in item_idx
                ]

                lines.append("        {")
                lines.append(
                    f"          k={lua_str(tn)},s={int(td.get('skill_number') or 0)},"
                    f"mod={lua_str(td.get('modifier') or '')},n={lua_str(pretty_talent(tn))},"
                )
                lines.append(
                    f"          g={td['games']},pl={td['avg_place']:.2f},t1={td['top1_rate']:.3f},t2={td['top2_rate']:.3f},"
                )
                lines.append("          vs={" + ",".join(tvs_parts) + "},")
                lines.append("          it={" + ",".join(base_it_rows) + "},")
                lines.append("          vit={" + ",".join(vit_parts) + "},")
                lines.append("        },")

            lines.append("      },")
            lines.append("    }")
        lines.extend(["  end", f"  {fn_name}(DB)", "end"])

    lines.append("-- @gen:db:end")
    return "\n".join(lines)


def build_embedded_db(summary: dict[str, Any], item_textures: dict[str, str]) -> str:
    content = render_embedded_db(summary, item_textures, min_vit_games=2, max_vit_items=8)
    if len(content.encode("utf-8")) > 1_800_000:
        content = render_embedded_db(summary, item_textures, min_vit_games=3, max_vit_items=6)
    return content


def render_compact_module_db(
    summary: dict[str, Any],
    item_textures: dict[str, str],
    min_vit_games: int = 3,
    max_vit_items: int = 5,
    max_base_items: int = 14,
) -> str:
    heroes = summary["heroes"]
    sorted_hero_keys = sorted(heroes.keys())
    hero_idx = {hk: idx + 1 for idx, hk in enumerate(sorted_hero_keys)}

    selected_base: dict[tuple[str, str], list[dict[str, Any]]] = {}
    selected_vit: dict[tuple[str, str, int], list[dict[str, Any]]] = {}
    used_items: set[str] = set()

    for hk in sorted_hero_keys:
        h = heroes[hk]
        tal_entries = [
            (tn, td)
            for tn, td in h["talents"].items()
            if tn != "none" and td["games"] >= 3
        ]
        tal_entries.sort(key=lambda kv: (kv[1].get("skill_number") or 99, -kv[1]["games"]))
        tal_entries = tal_entries[:4]

        for tn, td in tal_entries:
            base_list = td["items"][:max_base_items]
            selected_base[(hk, tn)] = base_list
            for it in base_list:
                used_items.add(it["item"])

            tal_t2 = td["top2_rate"]
            tal_pl = td["avg_place"]
            for ek, tm in td["matchups"].items():
                eid = hero_idx.get(ek)
                if not eid:
                    continue
                sig_items: list[dict[str, Any]] = []
                for it in tm["items"]:
                    ig = it["games"]
                    if ig < min_vit_games:
                        continue
                    it_t2 = it["top2_rate"]
                    it_pl = it["avg_place"]
                    if it_t2 >= tal_t2 + 0.03 or it_pl <= tal_pl - 0.12 or (ig >= 5 and it_t2 >= 0.35):
                        sig_items.append(it)
                        if len(sig_items) >= max_vit_items:
                            break
                if sig_items:
                    selected_vit[(hk, tn, eid)] = sig_items
                    for it in sig_items:
                        used_items.add(it["item"])

    sorted_items = sorted(used_items)
    item_idx = {ik: idx + 1 for idx, ik in enumerate(sorted_items)}

    def clean_lua_str(s: str) -> str:
        return lua_str(s.replace("\u2014", "-"))

    lines: list[str] = [
        "local DB = {",
        f"  meta = {{ since = {clean_lua_str(summary['since'])}, min_date = {clean_lua_str(summary['date_range']['min'])}, max_date = {clean_lua_str(summary['date_range']['max'])}, matches = {int(summary['total_matches'])} }},",
        "  items = {},",
        "  hero_idx = {},",
        "  heroes = {},",
        "}",
        "do",
        "  local function _init_dict(D)",
    ]

    for idx, ik in enumerate(sorted_items, start=1):
        tex = item_textures.get(ik) or ik.removeprefix("item_").removesuffix("_custom")
        if tex.startswith("item_"):
            tex = tex[5:]
        short_k = ik.removeprefix("item_")
        lines.append(
            f"    D.items[{idx}]={{k={clean_lua_str(short_k)},n={clean_lua_str(pretty_item(ik))},tex={clean_lua_str(tex)}}}"
        )

    for hk in sorted_hero_keys:
        lines.append(f"    D.hero_idx[{clean_lua_str(hk)}]={hero_idx[hk]}")

    lines.extend(["  end", "  _init_dict(DB)", "end"])

    chunk_size = 12
    for start in range(0, len(sorted_hero_keys), chunk_size):
        chunk = sorted_hero_keys[start : start + chunk_size]
        fn_name = f"_init_h{start // chunk_size + 1}"
        lines.extend(["do", f"  local function {fn_name}(D)"])
        for hk in chunk:
            hid = hero_idx[hk]
            h = heroes[hk]
            dp = h["damage_profile"]
            dmg_tbl = f"{{{round(dp['physical_pct'])},{round(dp['magical_pct'])},{round(dp['pure_pct'])}}}"

            vs_parts: list[str] = []
            for ek, mv in h["matchups"].items():
                eid = hero_idx.get(ek)
                if not eid or mv["games"] < 2:
                    continue
                vs_parts.append(
                    f"[{eid}]={{{mv['games']},{mv['avg_place_vs']:.2f},{mv['better_place_rate']:.3f}}}"
                )

            tal_entries = [
                (tn, td)
                for tn, td in h["talents"].items()
                if tn != "none" and td["games"] >= 3
            ]
            tal_entries.sort(key=lambda kv: (kv[1].get("skill_number") or 99, -kv[1]["games"]))
            tal_entries = tal_entries[:4]

            lines.append(f"    D.heroes[{hid}]={{")
            lines.append(
                f"      id={hid},k={clean_lua_str(hk)},en={clean_lua_str(pretty_hero_en(hk))},"
            )
            lines.append(
                f"      g={h['games']},pl={h['avg_place']:.2f},t1={h['top1_rate']:.3f},t2={h['top2_rate']:.3f},dmg={dmg_tbl},"
            )
            lines.append("      vs={" + ",".join(vs_parts) + "},")
            lines.append("      tal={")

            for tn, td in tal_entries:
                tvs_parts: list[str] = []
                vit_parts: list[str] = []
                for ek, tm in td["matchups"].items():
                    eid = hero_idx.get(ek)
                    if not eid:
                        continue
                    if tm["games"] >= 2:
                        tvs_parts.append(
                            f"[{eid}]={{{tm['games']},{tm['avg_place']:.2f},{tm['top2_rate']:.3f},{tm['better_place_rate']:.3f}}}"
                        )
                    sig_items = selected_vit.get((hk, tn, eid))
                    if sig_items:
                        vit_flat: list[str] = []
                        for it in sig_items:
                            iid = item_idx.get(it["item"])
                            if iid:
                                vit_flat.append(f"{iid},{it['games']},{it['avg_place']:.2f},{it['top2_rate']:.3f}")
                        if vit_flat:
                            vit_parts.append(f"[{eid}]={{" + ",".join(vit_flat) + "}")

                base_flat: list[str] = []
                for it in selected_base.get((hk, tn), []):
                    iid = item_idx.get(it["item"])
                    if iid:
                        base_flat.append(f"{iid},{it['games']},{it['avg_place']:.2f},{it['top2_rate']:.3f}")

                lines.append("        {")
                lines.append(
                    f"          k={clean_lua_str(tn)},s={int(td.get('skill_number') or 0)},"
                    f"mod={clean_lua_str(td.get('modifier') or '')},n={clean_lua_str(pretty_talent(tn))},"
                )
                lines.append(
                    f"          g={td['games']},pl={td['avg_place']:.2f},t1={td['top1_rate']:.3f},t2={td['top2_rate']:.3f},"
                )
                lines.append("          vs={" + ",".join(tvs_parts) + "},")
                lines.append("          it={" + ",".join(base_flat) + "},")
                lines.append("          vit={" + ",".join(vit_parts) + "},")
                lines.append("        },")

            lines.append("      },")
            lines.append("    }")
        lines.extend(["  end", f"  {fn_name}(DB)", "end"])

    lines.append("return DB")
    return "\n".join(lines) + "\n"


def render_compact_json_db(
    summary: dict[str, Any],
    item_textures: dict[str, str],
    min_vit_games: int = 3,
    max_vit_items: int = 5,
    max_base_items: int = 14,
) -> str:
    heroes = summary["heroes"]
    sorted_hero_keys = sorted(heroes.keys())
    hero_idx = {hk: idx + 1 for idx, hk in enumerate(sorted_hero_keys)}

    selected_base: dict[tuple[str, str], list[dict[str, Any]]] = {}
    selected_vit: dict[tuple[str, str, int], list[dict[str, Any]]] = {}
    used_items: set[str] = set()

    for hk in sorted_hero_keys:
        h = heroes[hk]
        tal_entries = [
            (tn, td)
            for tn, td in h["talents"].items()
            if tn != "none" and td["games"] >= 3
        ]
        tal_entries.sort(key=lambda kv: (kv[1].get("skill_number") or 99, -kv[1]["games"]))
        tal_entries = tal_entries[:4]

        for tn, td in tal_entries:
            base_list = td["items"][:max_base_items]
            selected_base[(hk, tn)] = base_list
            for it in base_list:
                used_items.add(it["item"])

            tal_t2 = td["top2_rate"]
            tal_pl = td["avg_place"]
            for ek, tm in td["matchups"].items():
                eid = hero_idx.get(ek)
                if not eid:
                    continue
                sig_items: list[dict[str, Any]] = []
                for it in tm["items"]:
                    ig = it["games"]
                    if ig < min_vit_games:
                        continue
                    it_t2 = it["top2_rate"]
                    it_pl = it["avg_place"]
                    if it_t2 >= tal_t2 + 0.03 or it_pl <= tal_pl - 0.12 or (ig >= 5 and it_t2 >= 0.35):
                        sig_items.append(it)
                        if len(sig_items) >= max_vit_items:
                            break
                if sig_items:
                    selected_vit[(hk, tn, eid)] = sig_items
                    for it in sig_items:
                        used_items.add(it["item"])

    sorted_items = sorted(used_items)
    item_idx = {ik: idx + 1 for idx, ik in enumerate(sorted_items)}

    def clean_text(s: str) -> str:
        return s.replace("\u2014", "-")

    items_out: list[dict[str, str]] = []
    for ik in sorted_items:
        tex = item_textures.get(ik) or ik.removeprefix("item_").removesuffix("_custom")
        if tex.startswith("item_"):
            tex = tex[5:]
        short_k = ik.removeprefix("item_")
        items_out.append({
            "k": clean_text(short_k),
            "n": clean_text(pretty_item(ik)),
            "tex": clean_text(tex),
        })

    heroes_out: list[dict[str, Any]] = []
    for hk in sorted_hero_keys:
        hid = hero_idx[hk]
        h = heroes[hk]
        dp = h["damage_profile"]

        vs_out: dict[str, list[Any]] = {}
        for ek, mv in h["matchups"].items():
            eid = hero_idx.get(ek)
            if not eid or mv["games"] < 2:
                continue
            vs_out[str(eid)] = [
                int(mv["games"]),
                round(mv["avg_place_vs"], 2),
                round(mv["better_place_rate"], 3),
            ]

        tal_entries = [
            (tn, td)
            for tn, td in h["talents"].items()
            if tn != "none" and td["games"] >= 3
        ]
        tal_entries.sort(key=lambda kv: (kv[1].get("skill_number") or 99, -kv[1]["games"]))
        tal_entries = tal_entries[:4]

        tal_out: list[dict[str, Any]] = []
        for tn, td in tal_entries:
            tvs_out: dict[str, list[Any]] = {}
            vit_out: dict[str, list[Any]] = {}
            for ek, tm in td["matchups"].items():
                eid = hero_idx.get(ek)
                if not eid:
                    continue
                if tm["games"] >= 2:
                    tvs_out[str(eid)] = [
                        int(tm["games"]),
                        round(tm["avg_place"], 2),
                        round(tm["top2_rate"], 3),
                        round(tm["better_place_rate"], 3),
                    ]
                sig_items = selected_vit.get((hk, tn, eid))
                if sig_items:
                    vit_flat: list[Any] = []
                    for it in sig_items:
                        iid = item_idx.get(it["item"])
                        if iid:
                            vit_flat.extend([
                                iid,
                                int(it["games"]),
                                round(it["avg_place"], 2),
                                round(it["top2_rate"], 3),
                            ])
                    if vit_flat:
                        vit_out[str(eid)] = vit_flat

            base_flat: list[Any] = []
            for it in selected_base.get((hk, tn), []):
                iid = item_idx.get(it["item"])
                if iid:
                    base_flat.extend([
                        iid,
                        int(it["games"]),
                        round(it["avg_place"], 2),
                        round(it["top2_rate"], 3),
                    ])

            tal_out.append({
                "k": clean_text(tn),
                "s": int(td.get("skill_number") or 0),
                "mod": clean_text(td.get("modifier") or ""),
                "n": clean_text(pretty_talent(tn)),
                "g": int(td["games"]),
                "pl": round(td["avg_place"], 2),
                "t1": round(td["top1_rate"], 3),
                "t2": round(td["top2_rate"], 3),
                "vs": tvs_out,
                "it": base_flat,
                "vit": vit_out,
            })

        heroes_out.append({
            "id": hid,
            "k": clean_text(hk),
            "en": clean_text(pretty_hero_en(hk)),
            "g": int(h["games"]),
            "pl": round(h["avg_place"], 2),
            "t1": round(h["top1_rate"], 3),
            "t2": round(h["top2_rate"], 3),
            "dmg": [round(dp["physical_pct"]), round(dp["magical_pct"]), round(dp["pure_pct"])],
            "vs": vs_out,
            "tal": tal_out,
        })

    obj = {
        "meta": {
            "since": clean_text(summary["since"]),
            "min_date": clean_text(summary["date_range"]["min"]),
            "max_date": clean_text(summary["date_range"]["max"]),
            "matches": int(summary["total_matches"]),
        },
        "items": items_out,
        "hero_idx": hero_idx,
        "heroes": heroes_out,
    }
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))


def write_compact_module_db(mod_path: Path, summary: dict[str, Any], item_textures: dict[str, str]) -> None:
    mod_path.parent.mkdir(parents=True, exist_ok=True)
    min_vit_games, max_vit_items = 3, 5
    content = render_compact_module_db(
        summary, item_textures, min_vit_games=min_vit_games, max_vit_items=max_vit_items, max_base_items=14
    )
    if len(content.encode("utf-8")) > 450_000:
        min_vit_games, max_vit_items = 4, 4
        content = render_compact_module_db(
            summary, item_textures, min_vit_games=min_vit_games, max_vit_items=max_vit_items, max_base_items=14
        )
    mod_path.write_text(content, encoding="utf-8")
    json_content = render_compact_json_db(
        summary, item_textures, min_vit_games=min_vit_games, max_vit_items=max_vit_items, max_base_items=14
    )
    mod_path.with_suffix(".json").write_text(json_content, encoding="utf-8")


def inject_db_into_script(script_path: Path, db_block: str) -> None:
    text = script_path.read_text(encoding="utf-8")
    pattern = re.compile(r"-- @gen:db\r?\n.*?-- @gen:db:end", re.DOTALL)
    if not pattern.search(text):
        raise RuntimeError(f"Markers '-- @gen:db' .. '-- @gen:db:end' not found in {script_path}")
    updated = pattern.sub(lambda _: db_block, text, count=1)
    script_path.write_text(updated, encoding="utf-8")


def write_markdown_report(path: Path, summary: dict[str, Any]) -> None:
    lines: list[str] = [
        "# Мета Dota 1x6 (Зал славы, только соло 1x6)",
        "",
        f"- **Период матчей:** `{summary['date_range']['min']}` — `{summary['date_range']['max']}` (фильтр с `{summary['since']}`)",
        f"- **Уникальных соло-матчей:** **{summary['total_matches']}** ({summary['total_player_rows']} выступлений героев)",
        f"- **Сгенерировано (UTC):** `{summary['generated_at_utc']}`",
    ]
    if summary.get("patches"):
        lines.append("- **Патчи за период:**")
        for p in summary["patches"]:
            lines.append(f"  - `{p['date']}` [{p['type']}] — {p['ruName']} (`{p['url']}`)")

    lines.extend(
        [
            "",
            "## Тир-лист героев (сортировка по среднему месту, минимум 10 игр в верху, далее редкие)",
            "",
            "| Герой | Игр | Ср. место | Топ-1% | Топ-2% | Топ-3% | Лучший талант | Тип урона | High-MMR (>=1200) |",
            "| :--- | ---: | ---: | ---: | ---: | ---: | :--- | :--- | :--- |",
        ]
    )

    heroes = summary["heroes"]
    sorted_heroes = sorted(
        heroes.items(),
        key=lambda kv: (0 if kv[1]["games"] >= 10 else 1, kv[1]["avg_place"], -kv[1]["games"]),
    )

    dmg_ru = {"physical": "Физ", "magical": "Маг", "pure": "Чист"}
    for hero_key, h in sorted_heroes:
        best_talent = "—"
        valid_talents = [(tn, td) for tn, td in h["talents"].items() if td["games"] >= 3] or list(h["talents"].items())
        if valid_talents:
            bt_name, bt_data = min(valid_talents, key=lambda kv: (kv[1]["avg_place"], -kv[1]["games"]))
            best_talent = f"`{bt_name}` ({bt_data['games']}г, {bt_data['avg_place']})"
        dp = h["damage_profile"]
        dom_str = f"{dmg_ru.get(dp['dominant'], dp['dominant'])} ({dp['physical_pct']:.0f}/{dp['magical_pct']:.0f}/{dp['pure_pct']:.0f}%)"
        hm = h["high_mmr"]
        hm_str = f"{hm['games']}г, ср.{hm['avg_place']}" if hm["games"] else "—"
        lines.append(
            f"| {pretty_hero_ru(hero_key)} (`{hero_key}`) | {h['games']} | **{h['avg_place']:.2f}** | "
            f"{h['top1_rate']*100:.1f}% | {h['top2_rate']*100:.1f}% | {h['top3_rate']*100:.1f}% | "
            f"{best_talent} | {dom_str} | {hm_str} |"
        )

    lines.extend(["", "## Выраженные матчапы (минимум 8 общих лобби)", ""])
    strong_matchups: list[tuple[float, str, str, dict[str, Any]]] = []
    for hero_key, h in heroes.items():
        for enemy_key, m in h["matchups"].items():
            if m["games"] >= 8:
                strong_matchups.append((m["better_place_rate"], hero_key, enemy_key, m))

    strong_matchups.sort(key=lambda x: (-x[0], -x[3]["games"]))
    lines.append("### Лучшие контрпики / благоприятные пары")
    for rate, hero_key, enemy_key, m in strong_matchups[:20]:
        lines.append(
            f"- **{pretty_hero_ru(hero_key)}** против **{pretty_hero_ru(enemy_key)}**: "
            f"выше в **{rate*100:.1f}%** игр ({m['games']} матчей, ср. место {m['avg_place_vs']:.2f})"
        )

    lines.extend(["", "### Худшие матчапы"])
    for rate, hero_key, enemy_key, m in sorted(strong_matchups, key=lambda x: (x[0], -x[3]["games"]))[:20]:
        lines.append(
            f"- **{pretty_hero_ru(hero_key)}** против **{pretty_hero_ru(enemy_key)}**: "
            f"выше лишь в **{rate*100:.1f}%** игр ({m['games']} матчей, ср. место {m['avg_place_vs']:.2f})"
        )

    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_builds_text(path: Path, summary: dict[str, Any]) -> None:
    lines: list[str] = [
        f"DOTA 1X6 HALL OF FAME BUILDS (SOLO, SINCE {summary['since']})",
        f"Matches: {summary['total_matches']} | Range: {summary['date_range']['min']} .. {summary['date_range']['max']}",
        "=" * 88,
        "",
    ]
    heroes = summary["heroes"]
    for hero_key, h in sorted(heroes.items(), key=lambda kv: (-kv[1]["games"], kv[1]["avg_place"])):
        dp = h["damage_profile"]
        lines.append(
            f"[{pretty_hero_ru(hero_key)} / {pretty_hero_en(hero_key)}] ({hero_key}) | games={h['games']} | avg_place={h['avg_place']:.2f} | "
            f"top1={h['top1_rate']*100:.1f}% | top2={h['top2_rate']*100:.1f}% | "
            f"dmg(P/M/Pure)={dp['physical_pct']:.0f}/{dp['magical_pct']:.0f}/{dp['pure_pct']:.0f}%"
        )
        for t_name, td in h["talents"].items():
            lines.append(
                f"  Talent: {t_name} | games={td['games']} ({td['share']*100:.1f}%) | "
                f"avg_place={td['avg_place']:.2f} | top1={td['top1_rate']*100:.1f}% | top2={td['top2_rate']*100:.1f}%"
            )
            top_items = ", ".join(
                f"{pretty_item(it['item'])} ({it['games']}g, {it['pick_rate']*100:.0f}%, top2={it['top2_rate']*100:.0f}%)"
                for it in td["items"][:8]
            )
            lines.append(f"    Core items: {top_items or 'none'}")
            for wb in td["winning_builds"][:3]:
                build_str = " + ".join(pretty_item(x) for x in wb["items"])
                lines.append(f"    Win build ({wb['games']}x top2, avg={wb['avg_place']:.2f}): {build_str}")

        notable_vs = [
            (ek, mv)
            for ek, mv in h["matchups"].items()
            if mv["games"] >= 5 and mv["best_items_vs"]
        ]
        notable_vs.sort(key=lambda kv: (-kv[1]["games"], kv[0]))
        if notable_vs:
            lines.append("  Situational items vs specific enemies (min 5 lobbies, >=3 item games):")
            for ek, mv in notable_vs[:8]:
                items_str = ", ".join(
                    f"{pretty_item(it['item'])} ({it['games']}g, top2={it['top2_rate']*100:.0f}%, avg={it['avg_place']:.2f})"
                    for it in mv["best_items_vs"][:4]
                )
                lines.append(
                    f"    vs {pretty_hero_ru(ek)} ({mv['games']}g, win%={mv['better_place_rate']*100:.0f}%): {items_str}"
                )
        lines.append("")

    path.write_text("\n".join(lines), encoding="utf-8")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Collect and analyze Dota 1x6 Hall of Fame solo matches.")
    parser.add_argument("--since", default="2026-11-19", help="Collect matches from YYYY-MM-DD (inclusive)")
    parser.add_argument(
        "--days",
        type=int,
        default=0,
        help="Rolling window in UTC days (overrides --since when > 0)",
    )
    parser.add_argument("--out-dir", default=str(REPO_ROOT / "meta_data"), help="Output directory")
    parser.add_argument("--src-dir", default=str(REPO_ROOT / "dota1x6_src"), help="Path to dota1x6_src")
    parser.add_argument(
        "--static-cache",
        default=str(REPO_ROOT / "tools" / "meta_static_cache.json"),
        help="Path to cached orange talents and item textures JSON",
    )
    parser.add_argument("--lua-out", default=str(REPO_ROOT / "dist" / "x6_meta_db.lua"), help="Output Lua DB path")
    parser.add_argument("--module-out", default=str(REPO_ROOT / "src" / "features" / "meta_db.lua"), help="Output compact Dota 1x6 Next module DB path")
    parser.add_argument("--inject-script", default="", help="Optional legacy script with @gen:db markers")
    parser.add_argument("--max-players", type=int, default=50, help="Max players from solo leaderboard")
    if hasattr(argparse, "BooleanOptionalAction"):
        parser.add_argument(
            "--include-masters",
            action=argparse.BooleanOptionalAction,
            default=True,
            help="Also include players from hero masters leaderboard",
        )
    else:
        parser.add_argument("--no-masters", dest="include_masters", action="store_false", default=True)
    parser.add_argument("--expand-min-rating", type=int, default=1000, help="1-hop min ratingStart (0 disables)")
    parser.add_argument("--expand-max-players", type=int, default=100, help="Max 1-hop high-MMR players to scan")
    parser.add_argument("--max-new-matches", type=int, default=2500, help="Safety cap on new matches per run")
    parser.add_argument("--workers", type=int, default=4, help="Concurrent HTTP workers")
    parser.add_argument("--delay", type=float, default=0.08, help="Delay per request in seconds")
    parser.add_argument("--max-pages", type=int, default=25, help="Max history pages per player")
    parser.add_argument("--analyze-only", action="store_true", help="Skip download and rebuild reports from cache")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    if args.days > 0:
        args.since = (datetime.now(timezone.utc) - timedelta(days=args.days)).strftime("%Y-%m-%d")
    out_dir = Path(args.out_dir)
    if not args.analyze_only:
        collect_data(args, out_dir)
    analyze_matches(args, out_dir)


if __name__ == "__main__":
    main()
