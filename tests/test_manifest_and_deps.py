"""Regression tests for manifest integrity, module graph, and hero wiring."""

from __future__ import annotations

import re
import unittest

from tests._helpers import (
    ROOT,
    SRC_DIR,
    iter_src_lua_files,
    load_manifest,
    parse_nested_table_keys,
    parse_top_level_use_imports,
    parse_use_imports,
    read_text,
    strip_lua_comments,
)

NON_HERO_MODULES = frozenset({"combat_core", "arc_warden_farm", "universal"})
# Intentionally excluded from manifest.json in v0.5.17 (Sniper Purple Reroll removed).
OPTIONAL_UNREGISTERED = frozenset({"src/features/purple_db.lua"})
REMOVED_FEATURE_IDS = frozenset({"features.lasthit", "features.range_rings", "features.timers_hud"})
REMOVED_FEATURE_FILES = frozenset({"lasthit.lua", "range_rings.lua", "timers_hud.lua"})


class TestManifestAndDeps(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.manifest = load_manifest()
        cls.modules = cls.manifest.get("modules", [])
        cls.mod_by_id = {m["id"]: m for m in cls.modules}

    def test_manifest_files_exist_and_unique(self) -> None:
        seen_ids: set[str] = set()
        seen_paths: set[str] = set()
        for item in self.modules:
            mid = item["id"]
            rel = item["path"].replace("\\", "/")
            self.assertNotIn(mid, seen_ids, f"Duplicate manifest id: {mid}")
            self.assertNotIn(rel, seen_paths, f"Duplicate manifest path: {rel}")
            seen_ids.add(mid)
            seen_paths.add(rel)
            full = ROOT / rel
            self.assertTrue(full.is_file(), f"Missing manifest file for '{mid}': {rel}")
        entry = self.manifest.get("entry")
        if entry:
            self.assertIn(entry, seen_ids, f"Manifest entry '{entry}' not in modules")

    def test_all_src_lua_registered_in_manifest(self) -> None:
        registered = {m["path"].replace("\\", "/") for m in self.modules}
        unregistered = [
            p.relative_to(ROOT).as_posix()
            for p in iter_src_lua_files()
            if p.relative_to(ROOT).as_posix() not in registered
            and p.relative_to(ROOT).as_posix() not in OPTIONAL_UNREGISTERED
        ]
        self.assertEqual(unregistered, [], f"Unregistered src/*.lua files: {unregistered}")

    def test_all_use_targets_exist(self) -> None:
        valid = set(self.mod_by_id) | {"core.ver"}
        missing: list[str] = []
        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            _, used = parse_use_imports(read_text(path))
            for mod_id in used:
                if mod_id not in valid:
                    missing.append(f"{rel} -> use('{mod_id}')")
        self.assertEqual(missing, [], f"Unknown use() targets: {missing}")

    def test_no_circular_use_dependencies(self) -> None:
        graph: dict[str, list[str]] = {}
        for item in self.modules:
            mid = item["id"]
            rel = item["path"].replace("\\", "/")
            if rel in ("src/features/meta_db.lua", "src/features/purple_db.lua"):
                graph[mid] = []
                continue
            used = parse_top_level_use_imports(read_text(ROOT / rel))
            graph[mid] = [u for u in used if u in self.mod_by_id]

        visiting: list[str] = []
        visiting_set: set[str] = set()
        visited: set[str] = set()
        cycles: list[str] = []

        def dfs(node: str) -> None:
            visiting.append(node)
            visiting_set.add(node)
            for dep in graph.get(node, ()):
                if dep in visiting_set:
                    idx = visiting.index(dep)
                    cycles.append(" -> ".join(visiting[idx:] + [dep]))
                elif dep not in visited:
                    dfs(dep)
            visiting.pop()
            visiting_set.remove(node)
            visited.add(node)

        for mid in graph:
            if mid not in visited:
                dfs(mid)

        self.assertEqual(cycles, [], f"Circular use() dependencies found: {cycles}")

    def test_all_heroes_wired_in_main_and_cfg(self) -> None:
        main_src = strip_lua_comments(read_text(SRC_DIR / "main.lua"))
        cfg_heroes = parse_nested_table_keys(read_text(SRC_DIR / "core" / "cfg_heroes.lua"))

        imported_heroes = dict(
            re.findall(r'\blocal\s+([A-Za-z_]\w*)\s*=\s*use\("(heroes\.[^"]+)"\)', main_src)
        )
        registered_vars = set(
            re.findall(r'\brouter\.add_hero\(\s*"npc_dota_hero_[^"]+"\s*,\s*([A-Za-z_]\w*)\s*\)', main_src)
        )
        registered_mod_ids = {
            imported_heroes[var] for var in registered_vars if var in imported_heroes
        }

        missing_main: list[str] = []
        missing_cfg: list[str] = []
        for path in sorted((SRC_DIR / "heroes").glob("*.lua")):
            name = path.stem
            if name in NON_HERO_MODULES:
                continue
            mod_id = f"heroes.{name}"
            if mod_id not in registered_mod_ids:
                missing_main.append(mod_id)
            if name not in cfg_heroes:
                missing_cfg.append(name)

        self.assertEqual(missing_main, [], f"Hero modules not registered in src/main.lua: {missing_main}")
        self.assertEqual(missing_cfg, [], f"Hero modules missing defaults in src/core/cfg_heroes.lua: {missing_cfg}")

    def test_no_removed_modules_reintroduced(self) -> None:
        present_ids = set(self.mod_by_id) & REMOVED_FEATURE_IDS
        self.assertEqual(sorted(present_ids), [], f"Removed feature IDs reintroduced in manifest: {sorted(present_ids)}")

        present_files = [
            f for f in sorted(REMOVED_FEATURE_FILES) if (SRC_DIR / "features" / f).exists()
        ]
        self.assertEqual(present_files, [], f"Removed feature files reintroduced in src/features/: {present_files}")


if __name__ == "__main__":
    unittest.main()
