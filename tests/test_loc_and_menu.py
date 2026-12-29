"""Regression tests for localization parity, references, and menu keys."""

from __future__ import annotations

import re
import unittest

from tests._helpers import (
    ROOT,
    SRC_DIR,
    iter_src_lua_files,
    parse_lua_table_kv,
    read_text,
    strip_lua_comments,
)

CODE_LEAK_PATTERNS = (
    "CustomNetTables",
    "after_legen=",
    "spectator_points",
    "OnUpdate",
    "OnDraw",
)

MENU_KEY_RE = re.compile(
    r":(?:Switch|Slider|Combo|Bind|Button|MultiSelect|Create|Gear)\(\s*['\"]([^'\"]+)['\"]"
)

LOC_REF_PATTERNS = (
    re.compile(r"\bloc\.t\(\s*['\"]([^'\"]+)['\"]"),
    re.compile(r"\bloc\.label\(\s*[^,]+,\s*['\"]([^'\"]+)['\"]"),
    re.compile(r"\bloc\.tip\(\s*[^,]+,\s*['\"]([^'\"]+)['\"]"),
    re.compile(r"\bloc\.bind_prop\(\s*[^,]+,\s*['\"]([^'\"]+)['\"]"),
)


class TestLocAndMenu(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.en = parse_lua_table_kv(read_text(SRC_DIR / "core" / "loc_en.lua"))
        cls.ru = parse_lua_table_kv(read_text(SRC_DIR / "core" / "loc_ru.lua"))
        cls.dynamic_en: set[str] = set()
        cls.dynamic_ru: set[str] = set()
        for path in iter_src_lua_files(skip_generated=True):
            clean = strip_lua_comments(read_text(path))
            for m in re.finditer(r"\bloc\.add\(\s*(\{[^}]*\})\s*,\s*(\{[^}]*\})\s*\)", clean):
                cls.dynamic_en.update(re.findall(r"([A-Za-z_]\w*)\s*=", m.group(1)))
                cls.dynamic_ru.update(re.findall(r"([A-Za-z_]\w*)\s*=", m.group(2)))

    def test_loc_en_ru_key_parity(self) -> None:
        en_keys = set(self.en)
        ru_keys = set(self.ru)
        only_en = sorted(en_keys - ru_keys)
        only_ru = sorted(ru_keys - en_keys)
        msg_parts: list[str] = []
        if only_en:
            msg_parts.append(f"Only in loc_en.lua ({len(only_en)}): {only_en}")
        if only_ru:
            msg_parts.append(f"Only in loc_ru.lua ({len(only_ru)}): {only_ru}")
        self.assertEqual(msg_parts, [], "\n".join(msg_parts))

    def test_loc_referenced_keys_exist(self) -> None:
        valid_en = set(self.en) | self.dynamic_en
        valid_ru = set(self.ru) | self.dynamic_ru
        missing: list[str] = []
        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            clean = strip_lua_comments(read_text(path))
            for pat in LOC_REF_PATTERNS:
                for m in pat.finditer(clean):
                    key = m.group(1)
                    if key not in valid_en or key not in valid_ru:
                        line = clean.count("\n", 0, m.start()) + 1
                        where = []
                        if key not in valid_en:
                            where.append("en")
                        if key not in valid_ru:
                            where.append("ru")
                        missing.append(f"{rel}:L{line} '{key}' (missing in {'+'.join(where)})")
        self.assertEqual(missing, [], "Missing localization keys:\n  " + "\n  ".join(missing))

    def test_loc_no_internal_code_leaks(self) -> None:
        leaks: list[str] = []
        for lang, table in (("loc_en", self.en), ("loc_ru", self.ru)):
            for key, val in table.items():
                for pat in CODE_LEAK_PATTERNS:
                    if pat in val:
                        leaks.append(f"{lang}.{key} contains '{pat}': {val!r}")
        self.assertEqual(leaks, [], "Internal code leaks in localization:\n  " + "\n  ".join(leaks))

    def test_menu_keys_have_no_dots(self) -> None:
        targets = list((SRC_DIR / "ui").glob("*.lua")) + [SRC_DIR / "core" / "cfg.lua"]
        bad: list[str] = []
        for path in sorted(targets):
            rel = path.relative_to(ROOT).as_posix()
            clean = strip_lua_comments(read_text(path))
            for m in MENU_KEY_RE.finditer(clean):
                key = m.group(1)
                if "." in key:
                    line = clean.count("\n", 0, m.start()) + 1
                    bad.append(f"{rel}:L{line} menu key contains dot: {key!r}")
        self.assertEqual(bad, [], "Menu widget keys with dots:\n  " + "\n  ".join(bad))


if __name__ == "__main__":
    unittest.main()
