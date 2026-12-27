"""Merge personal 1x6 Plus captures, report coverage and optionally build a local Meta Advisor bundle."""
from __future__ import annotations

import argparse
import json
import math
import re
import sys
from pathlib import Path

import build
from x6_meta_collector import load_orange_talents_meta, pretty_hero_en

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "plus_local"
FORMAT = "dota1x6_plus_capture_v3"
STAGES = ("startItems", "earlyItems", "midItems", "lateItems")
BEGIN = re.compile(r"X6PLUS_DUMP_BEGIN bytes=(\d+) chunks=(\d+)")
CHUNK = re.compile(r"X6PLUS_CHUNK (\d+)/(\d+) (.*)$")
ID = re.compile(r"[A-Za-z0-9_]{1,128}")
ITEM = re.compile(r"item_([a-z0-9_]{1,90})")


def entries(value):
    if isinstance(value, dict):
        return [(str(k), v) for k, v in value.items() if k != "n"]
    if isinstance(value, list):
        return [(str(k), v) for k, v in enumerate(value, 1)]
    if value is None:
        return []
    raise ValueError("Ожидался объект или список")


def captures(path):
    if path.name.lower() == "debug.log" or path.suffix.lower() not in (".json", ".txt"):
        raise ValueError("Нужен JSON или TXT только с блоками X6PLUS_DUMP")
    if path.stat().st_size > 64_000_000:
        raise ValueError("Файл больше 64 МБ")
    text = path.read_text(encoding="utf-8-sig")
    if path.suffix.lower() == ".json":
        yield json.loads(text)
        return
    parts, expected, size, complete = [], 0, 0, 0
    for line in text.splitlines():
        header = BEGIN.search(line)
        if header:
            if expected:
                raise ValueError("Обрыв предыдущего блока X6PLUS")
            size, expected = map(int, header.groups())
            parts = []
        elif expected and (chunk := CHUNK.search(line)):
            if int(chunk[1]) != len(parts) + 1 or int(chunk[2]) != expected:
                raise ValueError("Неверная последовательность X6PLUS_CHUNK")
            parts.append(chunk[3])
        elif expected and "X6PLUS_DUMP_END" in line:
            data = "".join(parts)
            if len(parts) != expected or len(data.encode("utf-8")) != size:
                raise ValueError("Неполный блок X6PLUS")
            yield json.loads(data)
            expected = 0
            complete += 1
    if expected or not complete:
        raise ValueError("Нет полного блока X6PLUS_DUMP_BEGIN ... X6PLUS_DUMP_END")


def ordered_items(value):
    if value is None or value is False:
        return []
    if isinstance(value, str):
        if not value or value == "item_empty":
            return []
        m = ITEM.fullmatch(value)
        if not m:
            raise ValueError(f"Неизвестный формат предмета {value[:80]!r}")
        return [m[1]]
    keys = entries(value)
    keys.sort(key=lambda pair: int(pair[0]) if pair[0].isdigit() else 10000)
    result = []
    for key, v in keys:
        if ITEM.fullmatch(key):
            if v:
                result.extend(ordered_items(key))
        elif isinstance(v, (str, list, dict)):
            result.extend(ordered_items(v))
    return result


def item_pages(entry):
    source = entry.get("build")
    if not isinstance(source, dict):
        raise ValueError("Нет состава сборки")
    stages, alternatives = [], []
    for i, stage in enumerate(STAGES, 1):
        block = source.get(stage)
        if block is None:
            continue
        if not isinstance(block, dict):
            raise ValueError(f"Некорректная стадия {stage}")
        main = ordered_items(block.get("items"))
        alt = ordered_items(block.get("altItems"))
        for flag, name in (("hasAghanimScepter", "ultimate_scepter_2"), ("hasAghanimShard", "aghanims_shard")):
            if block.get(flag) in (True, 1, "1") and name not in main:
                main.append(name)
        for dest, items in ((stages, main), (alternatives, alt)):
            for offset in range(0, len(items), 8):
                dest.append([i, items[offset:offset+8]])
    if not stages:
        raise ValueError("В сборке нет предметов")
    for title, field in ((5, "situational"), (6, "shard")):
        val = entry.get(field)
        if isinstance(val, (dict, list)) or (isinstance(val, str) and ITEM.fullmatch(val)):
            try:
                items = ordered_items(val)
            except ValueError:
                print(f"  {field}: исходные данные сохранены только в JSON")
                continue
            for offset in range(0, len(items), 8):
                alternatives.append([title, items[offset:offset+8]])
    pages = []
    for kind, rows in ((1, stages), (2, alternatives)):
        for start in range(0, len(rows), 4):
            pages.append([kind, rows[start:start+4]])
    return pages


def validate_rate(name, value):
    if not ID.fullmatch(name) or isinstance(value, bool):
        raise ValueError("Некорректное имя или значение частоты выбора")
    v = float(value)
    if not math.isfinite(v) or not 0 <= v <= 1:
        raise ValueError(f"Частота выбора вне диапазона 0..1 для {name}")
    return v


def selection_rates(data, hero, meta):
    result = {}
    raw = data.get("pickrates_raw", {}).get(hero, {})
    for key, records in entries(raw.get("talents")):
        icon = key.lower()
        if icon not in meta:
            continue
        rates = {}
        for _, record in entries(records):
            if not isinstance(record, dict) or not record.get("name"):
                continue
            name = record["name"]
            rates[name] = validate_rate(name, record.get("pickRate"))
        second = [t["modifier"] for k, t in meta.items() if k != icon and t["modifier"] in rates]
        total = sum(rates[k] for k in second)
        if total > 0:
            for k in second:
                rates[k] /= total
        if rates:
            result[icon] = rates
    for key, records in entries(data.get("pickrates_norm", {}).get(hero)):
        icon = key.lower()
        if icon not in meta:
            continue
        rates = {k: validate_rate(k, v) for k, v in entries(records)}
        if rates:
            result.setdefault(icon, {}).update(rates)
    return result


def checked(data):
    if not isinstance(data, dict) or data.get("format") != FORMAT:
        raise ValueError("Нужен экспорт v3. Сборки из старой очереди нельзя надёжно привязать к ветке")
    for key in ("heroes", "pickrates_norm", "pickrates_raw"):
        if data.get(key) == [] or data.get(key) is None:
            data[key] = {}
        if not isinstance(data[key], dict):
            raise ValueError(f"Некорректное поле {key}")
        data[key].pop("n", None)
    return data


def aggregate(paths, catalog):
    result = {"format": FORMAT, "heroes": {}, "pickrates_norm": {}, "pickrates_raw": {}}
    for path in paths:
        for record in captures(path):
            data = checked(record)
            for section in ("heroes", "pickrates_norm", "pickrates_raw"):
                for hero in data[section]:
                    if hero not in catalog:
                        raise ValueError(f"Нет героя {hero} в локальной версии карты")
            for hero, row in data["heroes"].items():
                dst = result["heroes"].setdefault(hero, {"builds": {}})
                if not isinstance(row, dict):
                    raise ValueError(f"Некорректные данные {hero}")
                names = row.get("talentNames")
                if names:
                    dst["talentNames"] = names
                for branch, v in entries(row.get("builds")):
                    icon = branch.lower()
                    if icon not in catalog[hero] or not isinstance(v, dict):
                        raise ValueError(f"Неизвестная ветка {hero}/{branch}")
                    if names and icon not in {str(n).lower() for _, n in entries(names)}:
                        raise ValueError(f"Сборка не соответствует списку веток {hero}/{branch}")
                    item_pages(v)
                    dst["builds"][icon] = v
            for hero in sorted(set(data["pickrates_raw"]) | set(data["pickrates_norm"])):
                if not isinstance(data["pickrates_raw"].get(hero, {}), dict):
                    raise ValueError("Некорректная статистика талантов")
                rates = selection_rates(data, hero, catalog[hero])
                if rates:
                    result["pickrates_norm"].setdefault(hero, {}).update(rates)
                if data["pickrates_raw"].get(hero):
                    result["pickrates_raw"][hero] = data["pickrates_raw"][hero]
    return result

def lua(value):
    if isinstance(value, str):
        if not ID.fullmatch(value):
            raise ValueError(f"Недопустимый ключ {value!r}")
        return '"' + value + '"'
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, list):
        return "{" + ",".join(lua(x) for x in value) + "}"
    if isinstance(value, dict):
        return "{" + ",".join("[" + lua(k) + "]=" + lua(v) for k, v in value.items()) + "}"
    raise TypeError("Недопустимый тип для базы")


def compile_data(data, catalog):
    result, report = {}, []
    builds = complete = rate_count = 0
    for hero, meta in sorted(catalog.items()):
        branches = data["heroes"].get(hero, {}).get("builds", {})
        rates = data["pickrates_norm"].get(hero, {})
        builds += len(branches)
        complete += len(branches) == len(meta)
        rate_count += len(rates)
        available = {}
        missing = []
        for icon, desc in sorted(meta.items(), key=lambda pair: pair[1]["skill_number"]):
            slot = desc["skill_number"]
            pages = item_pages(branches[icon]) if icon in branches else []
            if not pages:
                missing.append("QWER"[slot-1])
            rows = sorted(rates.get(icon, {}).items(), key=lambda kv: (-kv[1], kv[0]))
            for start in range(0, len(rows), 8):
                pages.append([3, [[name, round(rate * 100, 1)] for name, rate in rows[start:start+8]]])
            if pages:
                available[slot] = {"key": icon, "pages": pages}
        if available:
            result[hero] = available
        report.append(f"{pretty_hero_en(hero):24}  {len(branches)}/{len(meta)}   PR {len(rates)}/{len(meta)}   " +
                      ("нет сборок " + " ".join(missing) if missing else "все сборки"))
    total = sum(len(v) for v in catalog.values())
    summary = f"Герои с полным набором {complete}/{len(catalog)} | сборки {builds}/{total} | частоты по веткам {rate_count}/{total}"
    lines = ["local data = {}"]
    for hero, row in result.items():
        lines.append("data[" + lua(hero) + "] = " + lua(row))
    lines.append("return data")
    return "\n".join(lines) + "\n", summary + "\n\n" + "\n".join(report) + "\n"


def install(path, text):
    temp = path.with_suffix(path.suffix + ".tmp")
    temp.write_text(text, encoding="utf-8", newline="\n")
    temp.replace(path)


def build_local(text):
    manifest = build.load_manifest(build.DEFAULT_MANIFEST)
    output = OUT / "dota1x6_next.lua"
    temp = OUT / "dota1x6_next.pending.lua"
    module = OUT / "plus_db.lua"
    install(module, text)
    target = next((m for m in manifest["modules"] if m["id"] == "features.plus_db"), None)
    if target is None:
        raise ValueError("В проекте отсутствует features.plus_db")
    target["path"] = module.relative_to(ROOT).as_posix()
    manifest["output"] = str(temp)
    version = f"v{manifest['version']}.{manifest['build']}"
    build.build_bundle(manifest, version)
    if build.run_check(temp, ROOT) != 0:
        raise ValueError("Сборка не прошла проверку")
    temp.replace(output)
    print("Локальная сборка", output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="*", type=Path, help="Снимки v3 в порядке от старого к новому")
    parser.add_argument("--build", action="store_true", help="Создать локальный пакет с данными")
    parser.add_argument("--check", action="store_true", help="Только проверка и сводка")
    parser.add_argument("--list", action="store_true", help="Показать покрытие героев и веток")
    args = parser.parse_args()
    catalog = load_orange_talents_meta(ROOT / "dota1x6_src")
    if not catalog or any(sorted(v["skill_number"] for v in row.values()) != [1,2,3,4] for row in catalog.values()):
        raise ValueError("Проверьте список оранжевых талантов в локальной версии карты")
    merged = OUT / "merged.json"
    files = ([merged] if merged.is_file() else []) + args.files
    data = aggregate(files, catalog)
    text, report = compile_data(data, catalog)
    print(report if args.list else report.splitlines()[0])
    if not files and args.list and not args.build:
        return
    if not any(row["builds"] for row in data["heroes"].values()) and not data["pickrates_norm"]:
        raise ValueError("Нет пригодных записей")
    if args.check:
        return
    OUT.mkdir(exist_ok=True)
    if args.build:
        build_local(text)
    install(merged, json.dumps(data, ensure_ascii=False, allow_nan=False, separators=(",", ":")) + "\n")
    install(OUT / "coverage.txt", report)
    print("Сводка", OUT / "coverage.txt")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, TypeError, RecursionError, KeyError) as error:
        sys.exit(f"Ошибка импорта: {error}")
