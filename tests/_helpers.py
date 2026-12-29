"""Shared read-only Lua parsing helpers for Dota 1x6 Next regression tests."""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC_DIR = ROOT / "src"
MANIFEST_PATH = SRC_DIR / "manifest.json"

# Huge generated DB files: skip heavy text scans (manifest existence still checks them).
GENERATED_SKIP_REL = frozenset({
    "src/features/meta_db.lua",
    "src/features/purple_db.lua",
})

_LONG_BRACKET_RE = re.compile(r"\[(=*)\[")
_USE_ALIAS_RE = re.compile(r"\blocal\s+([A-Za-z_]\w*)\s*=\s*use\(\s*['\"]([^'\"]+)['\"]\s*\)")
_USE_ANY_RE = re.compile(r"\buse\(\s*['\"]([^'\"]+)['\"]\s*\)")


def load_manifest() -> dict:
    return json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))


def iter_src_lua_files(*, skip_generated: bool = False) -> list[Path]:
    files = sorted(SRC_DIR.rglob("*.lua"))
    if skip_generated:
        out: list[Path] = []
        for p in files:
            rel = p.relative_to(ROOT).as_posix()
            if rel not in GENERATED_SKIP_REL:
                out.append(p)
        return out
    return files


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8", errors="replace")


def strip_lua_comments(text: str) -> str:
    """Remove Lua line/block comments while preserving string literals and newlines."""
    out: list[str] = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        # String literal: '...' or "..."
        if ch in ("'", '"'):
            quote = ch
            start = i
            i += 1
            while i < n:
                c = text[i]
                if c == "\\":
                    i += 2
                    continue
                if c == quote:
                    i += 1
                    break
                i += 1
            out.append(text[start:i])
            continue
        # Long string literal: [=[ ... ]=]
        if ch == "[":
            m = _LONG_BRACKET_RE.match(text, i)
            if m:
                eq = m.group(1)
                close = "]" + eq + "]"
                end_idx = text.find(close, m.end())
                if end_idx == -1:
                    out.append(text[i:])
                    break
                end_idx += len(close)
                out.append(text[i:end_idx])
                i = end_idx
                continue
        # Comment: -- or --[=[ ... ]=]
        if ch == "-" and i + 1 < n and text[i + 1] == "-":
            m = _LONG_BRACKET_RE.match(text, i + 2)
            if m:
                eq = m.group(1)
                close = "]" + eq + "]"
                end_idx = text.find(close, m.end())
                if end_idx == -1:
                    out.append("\n" * text[i:].count("\n"))
                    break
                segment = text[i : end_idx + len(close)]
                out.append("\n" * segment.count("\n"))
                i = end_idx + len(close)
                continue
            nl = text.find("\n", i + 2)
            if nl == -1:
                break
            out.append("\n")
            i = nl + 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def mask_lua_strings(text: str) -> str:
    """Replace contents of Lua string literals with empty quotes, preserving newlines."""
    out: list[str] = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                c = text[i]
                if c == "\\":
                    i += 2
                    continue
                if c == quote:
                    i += 1
                    break
                if c == "\n":
                    out.append("\n")
                i += 1
            out.append(quote + quote)
            continue
        if ch == "[":
            m = _LONG_BRACKET_RE.match(text, i)
            if m:
                eq = m.group(1)
                close = "]" + eq + "]"
                end_idx = text.find(close, m.end())
                if end_idx == -1:
                    out.append('""')
                    out.append("\n" * text[i:].count("\n"))
                    break
                seg = text[m.end() : end_idx]
                out.append('""')
                out.append("\n" * seg.count("\n"))
                i = end_idx + len(close)
                continue
        out.append(ch)
        i += 1
    return "".join(out)


def _strip_comments_keeping_code(text: str) -> str:
    """Internal alias used by helpers."""
    return strip_lua_comments(text)


def _iter_code_segments_for_use(clean: str) -> list[tuple[str, int]]:
    """Return top-level-safe code with outer string literals blanked except direct use("...")."""
    out: list[str] = []
    i = 0
    n = len(clean)
    while i < n:
        ch = clean[i]
        if ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                if clean[i] == "\\":
                    i += 2
                    continue
                if clean[i] == quote:
                    i += 1
                    break
                if clean[i] == "\n":
                    out.append("\n")
                i += 1
            out.append(quote + quote)
            continue
        if ch == "[":
            m = _LONG_BRACKET_RE.match(clean, i)
            if m:
                close = "]" + m.group(1) + "]"
                end_idx = clean.find(close, m.end())
                if end_idx == -1:
                    break
                out.append('""')
                out.append("\n" * clean[m.end() : end_idx].count("\n"))
                i = end_idx + len(close)
                continue
        m_use = _USE_ANY_RE.match(clean, i)
        if m_use and (i == 0 or not (clean[i - 1].isalnum() or clean[i - 1] == "_")):
            out.append(m_use.group(0))
            i = m_use.end()
            continue
        out.append(ch)
        i += 1
    return [("".join(out), 0)]


def parse_use_imports(text: str) -> tuple[list[tuple[str, str]], list[str]]:
    """Return ([(alias, mod_id), ...], [mod_id, ...]) from comment-stripped Lua source."""
    clean = strip_lua_comments(text)
    filtered = _iter_code_segments_for_use(clean)[0][0]
    aliases = [(m.group(1), m.group(2)) for m in _USE_ALIAS_RE.finditer(filtered)]
    all_mods = [m.group(1) for m in _USE_ANY_RE.finditer(filtered)]
    return aliases, all_mods


def parse_top_level_use_imports(text: str) -> list[str]:
    """Return mod IDs imported via top-level (load-time) `use(...)` statements."""
    clean = strip_lua_comments(text)
    filtered = _iter_code_segments_for_use(clean)[0][0]
    # Track function/do/if/for/while/repeat nesting depth to keep only depth-0 imports.
    mods: list[str] = []
    depth = 0
    for line in filtered.splitlines():
        if depth == 0:
            for m in _USE_ANY_RE.finditer(line):
                mods.append(m.group(1))
        opens = len(re.findall(r"\b(?:function|if|for|while|repeat|do)\b", line))
        # Avoid double-counting `for ... do` and `while ... do`
        opens -= len(re.findall(r"\b(?:for|while)\b[^;\n]*\bdo\b", line))
        closes = len(re.findall(r"\b(?:end|until)\b", line))
        depth = max(0, depth + opens - closes)
    return mods


def _find_matching_brace(text: str, open_idx: int) -> int:
    """Given text[open_idx] == '{', return index of matching '}', skipping strings."""
    depth = 0
    i = open_idx
    n = len(text)
    while i < n:
        ch = text[i]
        if ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                if text[i] == "\\":
                    i += 2
                    continue
                if text[i] == quote:
                    i += 1
                    break
                i += 1
            continue
        if ch == "[":
            m = _LONG_BRACKET_RE.match(text, i)
            if m:
                close = "]" + m.group(1) + "]"
                end_idx = text.find(close, m.end())
                if end_idx == -1:
                    return -1
                i = end_idx + len(close)
                continue
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def _extract_top_level_table_keys(body: str) -> set[str]:
    """Extract depth-1 keys from the inside of a Lua table constructor."""
    keys: set[str] = set()
    depth = 0
    i = 0
    n = len(body)
    at_entry_start = True
    while i < n:
        ch = body[i]
        if ch in (" ", "\t", "\r", "\n", ";"):
            i += 1
            continue
        if ch == "," and depth == 0:
            at_entry_start = True
            i += 1
            continue
        if ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                if body[i] == "\\":
                    i += 2
                    continue
                if body[i] == quote:
                    i += 1
                    break
                i += 1
            continue
        if ch == "{":
            depth += 1
            at_entry_start = False
            i += 1
            continue
        if ch == "}":
            depth -= 1
            i += 1
            continue
        if ch == "(":
            depth += 1
            at_entry_start = False
            i += 1
            continue
        if ch == ")":
            depth -= 1
            i += 1
            continue
        if depth == 0 and at_entry_start:
            # ["key"] = ...
            m_br = re.match(r"\[\s*['\"]([^'\"]+)['\"]\s*\]\s*=(?!=)", body[i:])
            if m_br:
                keys.add(m_br.group(1))
                i += m_br.end()
                at_entry_start = False
                continue
            # key = ...
            m_id = re.match(r"([A-Za-z_]\w*)\s*=(?!=)", body[i:])
            if m_id:
                keys.add(m_id.group(1))
                i += m_id.end()
                at_entry_start = False
                continue
            at_entry_start = False
        if ch == "[":
            m = _LONG_BRACKET_RE.match(body, i)
            if m:
                close = "]" + m.group(1) + "]"
                end_idx = body.find(close, m.end())
                if end_idx == -1:
                    break
                i = end_idx + len(close)
                continue
            depth += 1
            i += 1
            continue
        if ch == "]":
            depth -= 1
            i += 1
            continue
        i += 1
    return keys


def _extract_top_level_table_sections(body: str) -> dict[str, set[str]]:
    """Extract {section_key: {field_key, ...}} for a 2-level Lua table body."""
    sections: dict[str, set[str]] = {}
    depth = 0
    i = 0
    n = len(body)
    at_entry_start = True
    while i < n:
        ch = body[i]
        if ch in (" ", "\t", "\r", "\n", ";"):
            i += 1
            continue
        if ch == "," and depth == 0:
            at_entry_start = True
            i += 1
            continue
        if ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                if body[i] == "\\":
                    i += 2
                    continue
                if body[i] == quote:
                    i += 1
                    break
                i += 1
            continue
        if ch == "{":
            depth += 1
            at_entry_start = False
            i += 1
            continue
        if ch == "}":
            depth -= 1
            i += 1
            continue
        if ch == "(":
            depth += 1
            at_entry_start = False
            i += 1
            continue
        if ch == ")":
            depth -= 1
            i += 1
            continue
        if depth == 0 and at_entry_start:
            m = re.match(r"(?:\[\s*['\"]([^'\"]+)['\"]\s*\]|([A-Za-z_]\w*))\s*=(?!=)\s*", body[i:])
            if m:
                sec_name = m.group(1) or m.group(2)
                after = i + m.end()
                if after < n and body[after] == "{":
                    close = _find_matching_brace(body, after)
                    if close != -1:
                        sections[sec_name] = _extract_top_level_table_keys(body[after + 1 : close])
                        i = close + 1
                        at_entry_start = False
                        continue
                sections.setdefault(sec_name, set())
                i = after
                at_entry_start = False
                continue
            at_entry_start = False
        i += 1
    return sections


def parse_module_exports(text: str) -> set[str]:
    """Extract exported member names from a Lua module returning a table."""
    clean = strip_lua_comments(text)
    exports: set[str] = set()

    # Check direct `return { ... }` at end of module
    ret_table_matches = list(re.finditer(r"(?m)^return\s*\{", clean))
    if ret_table_matches:
        m = ret_table_matches[-1]
        open_idx = m.end() - 1
        close_idx = _find_matching_brace(clean, open_idx)
        if close_idx != -1:
            exports.update(_extract_top_level_table_keys(clean[open_idx + 1 : close_idx]))

    # Determine returned identifier (e.g. `return M`), fallback to M
    ret_id = None
    ret_id_matches = list(re.finditer(r"(?m)^return\s+([A-Za-z_]\w*)\s*$", clean))
    if ret_id_matches:
        ret_id = ret_id_matches[-1].group(1)
    elif not exports:
        ret_id = "M"

    if ret_id:
        esc = re.escape(ret_id)
        for m in re.finditer(rf"\bfunction\s+{esc}[.:]([A-Za-z_]\w*)\s*\(", clean):
            exports.add(m.group(1))
        for m in re.finditer(rf"(?m)^[ \t]*{esc}\.([A-Za-z_]\w*)\s*=(?!=)", clean):
            exports.add(m.group(1))
        for m in re.finditer(rf"(?m)^[ \t]*{esc}\[\s*['\"]([^'\"]+)['\"]\s*\]\s*=(?!=)", clean):
            exports.add(m.group(1))
        init_m = re.search(rf"(?m)^local\s+{esc}\s*=\s*\{{", clean)
        if init_m:
            open_idx = init_m.end() - 1
            close_idx = _find_matching_brace(clean, open_idx)
            if close_idx != -1:
                exports.update(_extract_top_level_table_keys(clean[open_idx + 1 : close_idx]))

    return exports


def parse_lua_table_kv(text: str) -> dict[str, str]:
    """Extract top-level `key = "value"` string entries from a Lua table file."""
    clean = strip_lua_comments(text)
    m = re.search(r"(?m)^return\s*\{", clean)
    if not m:
        return {}
    open_idx = m.end() - 1
    close_idx = _find_matching_brace(clean, open_idx)
    if close_idx == -1:
        return {}
    body = clean[open_idx + 1 : close_idx]
    kv: dict[str, str] = {}
    for entry in re.finditer(
        r"(?m)^[ \t]*(?:\[\s*['\"]([^'\"]+)['\"]\s*\]|([A-Za-z_]\w*))\s*=\s*(\"([^\"\\]*(?:\\.[^\"\\]*)*)\"|'([^'\\]*(?:\\.[^'\\]*)*)')",
        body,
    ):
        key = entry.group(1) or entry.group(2)
        val = entry.group(4) if entry.group(4) is not None else (entry.group(5) or "")
        kv[key] = val
    return kv


def parse_lua_table_keys(text: str) -> set[str]:
    """Extract all top-level keys from a module returning a table."""
    clean = strip_lua_comments(text)
    m = re.search(r"(?m)^return\s*\{", clean)
    if not m:
        return set()
    open_idx = m.end() - 1
    close_idx = _find_matching_brace(clean, open_idx)
    if close_idx == -1:
        return set()
    return _extract_top_level_table_keys(clean[open_idx + 1 : close_idx])


def parse_nested_table_keys(text: str, root_expr: str | None = None) -> dict[str, set[str]]:
    """Extract two-level {section: {field, ...}} keys from a Lua table definition."""
    clean = strip_lua_comments(text)
    if root_expr is None:
        m = re.search(r"(?m)^return\s*\{", clean)
    else:
        m = re.search(rf"(?m)^{re.escape(root_expr)}\s*=\s*\{{", clean)
    if not m:
        return {}
    open_idx = m.end() - 1
    close_idx = _find_matching_brace(clean, open_idx)
    if close_idx == -1:
        return {}
    return _extract_top_level_table_sections(clean[open_idx + 1 : close_idx])
