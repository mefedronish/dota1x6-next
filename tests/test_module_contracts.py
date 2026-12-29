"""Regression tests for cross-module API calls and cfg.v default keys."""

from __future__ import annotations

import re
import unittest

from tests._helpers import (
    ROOT,
    SRC_DIR,
    iter_src_lua_files,
    load_manifest,
    mask_lua_strings,
    parse_module_exports,
    parse_nested_table_keys,
    parse_use_imports,
    read_text,
    strip_lua_comments,
)

SKIP_EXPORT_CHECK = frozenset({
    "core.ver",
    "core.loc_en",
    "core.loc_ru",
    "core.cfg_heroes",
    "features.meta_db",
    "features.purple_db",
    "features.plus_db",
    "features.dodger_db",
})


class TestModuleContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.manifest = load_manifest()
        cls.mod_paths = {m["id"]: ROOT / m["path"].replace("\\", "/") for m in cls.manifest["modules"]}
        cls.exports_cache: dict[str, set[str]] = {}
        for mid, path in cls.mod_paths.items():
            if mid in SKIP_EXPORT_CHECK:
                continue
            cls.exports_cache[mid] = parse_module_exports(read_text(path))

    def test_cross_module_api_calls_exist(self) -> None:
        missing: list[str] = []
        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            raw = read_text(path)
            aliases, _ = parse_use_imports(raw)
            if not aliases:
                continue
            code = mask_lua_strings(strip_lua_comments(raw))
            for alias, mod_id in aliases:
                if mod_id in SKIP_EXPORT_CHECK or mod_id not in self.exports_cache:
                    continue
                exports = self.exports_cache[mod_id]
                if not exports:
                    continue
                pattern = re.compile(rf"(?<![\w.:]){re.escape(alias)}\.([A-Za-z_]\w*)\s*\(")
                for m in pattern.finditer(code):
                    member = m.group(1)
                    if member not in exports:
                        line = code.count("\n", 0, m.start()) + 1
                        missing.append(f"{rel}:L{line} {alias}.{member}() (from {mod_id})")
        self.assertEqual(missing, [], "Calls to missing module exports:\n  " + "\n  ".join(missing))

    def test_cfg_v_reads_have_defaults(self) -> None:
        cfg_sections = parse_nested_table_keys(read_text(SRC_DIR / "core" / "cfg.lua"), root_expr="M.v")
        hero_sections = parse_nested_table_keys(read_text(SRC_DIR / "core" / "cfg_heroes.lua"))

        self.assertIn("core", cfg_sections, "Could not parse M.v.core from src/core/cfg.lua")
        self.assertTrue(hero_sections, "Could not parse hero defaults from src/core/cfg_heroes.lua")

        missing: list[str] = []
        hero_ref_re = re.compile(r"\bcfg\.v\.heroes\.([A-Za-z_]\w*)\.([A-Za-z_]\w*)")
        sec_ref_re = re.compile(r"\bcfg\.v\.([A-Za-z_]\w*)\.([A-Za-z_]\w*)")

        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            code = mask_lua_strings(strip_lua_comments(read_text(path)))
            for m in hero_ref_re.finditer(code):
                hero, field = m.group(1), m.group(2)
                line = code.count("\n", 0, m.start()) + 1
                if hero not in hero_sections:
                    missing.append(f"{rel}:L{line} cfg.v.heroes.{hero}.{field} (missing hero section)")
                    continue
                fields = hero_sections[hero]
                if field not in fields and not (field.endswith("_alt") and field[:-4] in fields):
                    missing.append(f"{rel}:L{line} cfg.v.heroes.{hero}.{field}")
            for m in sec_ref_re.finditer(code):
                sec, field = m.group(1), m.group(2)
                if sec == "heroes":
                    continue
                line = code.count("\n", 0, m.start()) + 1
                if sec not in cfg_sections:
                    missing.append(f"{rel}:L{line} cfg.v.{sec}.{field} (missing section)")
                    continue
                fields = cfg_sections[sec]
                if field not in fields and not (field.endswith("_alt") and field[:-4] in fields):
                    missing.append(f"{rel}:L{line} cfg.v.{sec}.{field}")

        self.assertEqual(missing, [], "cfg.v references without defaults:\n  " + "\n  ".join(missing))


if __name__ == "__main__":
    unittest.main()
