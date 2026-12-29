"""Regression tests for known Umbrella runtime and performance traps."""

from __future__ import annotations

import re
import unittest

from tests._helpers import (
    ROOT,
    SRC_DIR,
    iter_src_lua_files,
    mask_lua_strings,
    read_text,
    strip_lua_comments,
)

HOT_FUNC_RE = re.compile(
    r"(?m)^(?:local\s+)?function\s+(?:[A-Za-z_]\w*[.:])?(OnDraw|OnUpdate|on_draw|on_update|on_frame)\s*\("
)
FUNC_START_RE = re.compile(r"\bfunction\s*(?:[A-Za-z_]\w*[.:][A-Za-z_]\w*|[A-Za-z_]\w*)?\s*\(")
BLOCK_OPEN_RE = re.compile(r"\b(?:function|if|for|while|repeat)\b")
BLOCK_CLOSE_RE = re.compile(r"\b(?:end|until)\b")


def _extract_top_level_function_body(code: str, func_start: int) -> str:
    """Return slice from function header to its matching `end` (best-effort lexer)."""
    pos = func_start
    n = len(code)
    depth = 0
    started = False
    while pos < n:
        m_open = BLOCK_OPEN_RE.search(code, pos)
        m_close = BLOCK_CLOSE_RE.search(code, pos)
        if m_close is None:
            return code[func_start:]
        if m_open is not None and m_open.start() < m_close.start():
            depth += 1
            started = True
            pos = m_open.end()
        else:
            depth -= 1
            pos = m_close.end()
            if started and depth <= 0:
                return code[func_start:pos]
    return code[func_start:]


class TestUmbrellaGuards(unittest.TestCase):
    def test_no_unguarded_global_G_indexing(self) -> None:
        violations: list[str] = []
        guard_re = re.compile(r"""type\(\s*_G\s*\)\s*==\s*['"]table['"]""")
        use_re = re.compile(r"(?<![A-Za-z0-9_])_G(?:\[|\.[A-Za-z_])")

        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            clean = strip_lua_comments(read_text(path))
            lines = clean.splitlines()
            for idx, line in enumerate(lines):
                if not use_re.search(line):
                    continue
                window_start = max(0, idx - 3)
                window = "\n".join(lines[window_start : idx + 1])
                if not guard_re.search(window):
                    violations.append(f"{rel}:L{idx + 1}: {line.strip()}")

        self.assertEqual(violations, [], "Unguarded _G access found:\n  " + "\n  ".join(violations))

    def test_no_ctx_creeps(self) -> None:
        hits: list[str] = []
        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            code = mask_lua_strings(strip_lua_comments(read_text(path)))
            for m in re.finditer(r"\bctx\.creeps\b", code):
                line = code.count("\n", 0, m.start()) + 1
                hits.append(f"{rel}:L{line}")
        self.assertEqual(hits, [], f"Non-existent ctx.creeps used: {hits}")

    def test_no_lua_zero_truthy_ability_traps(self) -> None:
        hits: list[str] = []
        trap_re = re.compile(
            r"\bAbility\.(?:GetCastRange|GetLevelSpecialValueFor)\([^()\n]*\)\s*or\b"
        )
        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            code = mask_lua_strings(strip_lua_comments(read_text(path)))
            for m in trap_re.finditer(code):
                line = code.count("\n", 0, m.start()) + 1
                hits.append(f"{rel}:L{line}: {m.group(0)}")
        self.assertEqual(hits, [], "Lua 0-truthy Ability.* or fallback traps:\n  " + "\n  ".join(hits))

    def test_no_banned_legacy_patterns(self) -> None:
        banned = (
            "qLocalization.wrap",
            "X6P.menu",
            "X6P.tick",
            "Engine.GetDisplayNameByUnitName",
        )
        # umbrella.lua calls Engine.GetDisplayNameByUnitName inside pause() in-match (with aliases fallback),
        # not for hero menu creation at load time.
        allow = {
            ("src/core/umbrella.lua", "Engine.GetDisplayNameByUnitName"),
        }
        hits: list[str] = []
        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            code = mask_lua_strings(strip_lua_comments(read_text(path)))
            for pat in banned:
                if (rel, pat) in allow:
                    continue
                for m in re.finditer(re.escape(pat), code):
                    line = code.count("\n", 0, m.start()) + 1
                    hits.append(f"{rel}:L{line} {pat}")
        self.assertEqual(hits, [], "Banned legacy API/patterns found:\n  " + "\n  ".join(hits))

    def test_no_pcall_closure_in_hot_callbacks(self) -> None:
        hits: list[str] = []
        pcall_fn_re = re.compile(r"\bpcall\s*\(\s*function\s*\(")
        for path in iter_src_lua_files(skip_generated=True):
            rel = path.relative_to(ROOT).as_posix()
            code = mask_lua_strings(strip_lua_comments(read_text(path)))
            for m in HOT_FUNC_RE.finditer(code):
                body = _extract_top_level_function_body(code, m.start())
                for pm in pcall_fn_re.finditer(body):
                    line = code.count("\n", 0, m.start() + pm.start()) + 1
                    hits.append(f"{rel}:L{line} in {m.group(1)}")
        self.assertEqual(hits, [], "pcall(function() inside hot callbacks:\n  " + "\n  ".join(hits))

    def test_main_ondraw_has_ingame_ui_gate(self) -> None:
        code = mask_lua_strings(strip_lua_comments(read_text(SRC_DIR / "main.lua")))
        m = re.search(r"(?m)^function\s+script\.OnDraw\s*\(", code)
        self.assertIsNotNone(m, "script.OnDraw not found in src/main.lua")
        body = _extract_top_level_function_body(code, m.start())
        self.assertIn(
            "DOTA_GAME_UI_DOTA_INGAME",
            body,
            "script.OnDraw must gate rendering on Enum.UIState.DOTA_GAME_UI_DOTA_INGAME",
        )


if __name__ == "__main__":
    unittest.main()
