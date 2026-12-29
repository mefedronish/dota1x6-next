#!/usr/bin/env python3
"""Bundler and validator for modular Umbrella Lua scripts (Dota 1x6 Next)."""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
if hasattr(sys.stderr, "reconfigure"):
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_MANIFEST = ROOT / "src" / "manifest.json"
DEFAULT_DATA_DIR = ROOT
FORBIDDEN_DEPLOY_ROOT = Path(r"S:\pakost").resolve()
RUNTIME_SCRIPTS_DIR = Path(os.environ.get("APPDATA", "")) / "YjkzXpMrcRQWT" / "scripts"
LUATOOL_PATH = Path(os.environ.get("USERPROFILE", "")) / ".gemini" / "config" / "skills" / "umbrella-lua" / "scripts" / "luatool.exe"


def load_manifest(path: Path) -> dict:
    if not path.is_file():
        raise FileNotFoundError(f"Manifest not found: {path}")
    return json.loads(path.read_text(encoding="utf-8"))


def resolve_path(raw: str) -> Path:
    p = Path(raw)
    return p if p.is_absolute() else (ROOT / p)


def build_bundle(manifest: dict, ver_str: str) -> Path:
    out_path = resolve_path(manifest.get("output", "dist/dota1x6_next.lua"))
    modules = manifest.get("modules", [])
    entry = manifest.get("entry")

    chunks = [
        "---@diagnostic disable: undefined-global",
        "-- Built automatically by tools/build.py from src/manifest.json",
        "local __mods, __cache = {}, {}",
        f'__cache["core.ver"] = "{ver_str}"',
        "local function use(id)",
        "  local mod = __cache[id]",
        "  if mod ~= nil then return mod end",
        "  local loader = __mods[id]",
        "  if type(loader) ~= 'function' then",
        "    error('dota1x6_next: unknown module ' .. tostring(id))",
        "  end",
        "  local res = loader(use)",
        "  if res == nil then res = true end",
        "  __cache[id] = res",
        "  return res",
        "end",
        "",
    ]

    for item in modules:
        mod_id = item["id"]
        mod_path = resolve_path(item["path"])
        if not mod_path.is_file():
            raise FileNotFoundError(f"Module file not found for '{mod_id}': {mod_path}")
        source = mod_path.read_text(encoding="utf-8").rstrip()
        chunks.append(f'-- region {mod_id} ({item["path"]})')
        chunks.append(f'__mods["{mod_id}"] = function(use)')
        chunks.append(source)
        chunks.append("end")
        chunks.append(f"-- endregion {mod_id}")
        chunks.append("")

    if entry:
        chunks.append(f'return use("{entry}")')
    else:
        chunks.append("return {}")
    chunks.append("")

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(chunks), encoding="utf-8")
    return out_path


def run_check(
    out_path: Path,
    data_dir: Path | None = None,
    *,
    strict: bool = False,
    explain: bool = False,
    against: Path | None = None,
) -> int:
    if not LUATOOL_PATH.is_file():
        print(f"luatool.exe not found at: {LUATOOL_PATH}", file=sys.stderr)
        return 1
    cmd = [str(LUATOOL_PATH), "check", str(out_path)]
    if data_dir is not None:
        cmd.extend(["--data", str(data_dir)])
    if strict:
        cmd.append("--strict")
    if explain:
        cmd.append("--explain")
    if against is not None:
        cmd.extend(["--against", str(against)])
    res = subprocess.run(cmd, cwd=str(ROOT), capture_output=True, text=True, encoding="utf-8", errors="replace")
    if res.stdout:
        print(res.stdout, end="" if res.stdout.endswith("\n") else "\n")
    if res.stderr:
        print(res.stderr, file=sys.stderr, end="" if res.stderr.endswith("\n") else "\n")
    return res.returncode


def run_tests() -> int:
    cmd = [sys.executable, "-m", "unittest", "discover", "-s", str(ROOT / "tests"), "-v"]
    res = subprocess.run(cmd, cwd=str(ROOT))
    return res.returncode


def deploy_bundle(out_path: Path, raw_target: Path | str | None, manifest: dict) -> Path:
    if not raw_target:
        raw_target = manifest.get("deploy_target")
    if not raw_target:
        raise ValueError("Neither --deploy path nor manifest deploy_target is specified")
    target = resolve_path(str(raw_target))
    resolved_target = target.resolve()
    if resolved_target == FORBIDDEN_DEPLOY_ROOT or FORBIDDEN_DEPLOY_ROOT in resolved_target.parents:
        raise ValueError(f"Refusing to deploy into protected directory {FORBIDDEN_DEPLOY_ROOT}: {target}")
    if target.name in ("dota1x6_pack_actual.lua", "x6_meta_advisor.lua"):
        raise ValueError(f"Refusing to overwrite protected legacy script: {target}")

    if target.is_file():
        backups_dir = ROOT / "backups"
        backups_dir.mkdir(parents=True, exist_ok=True)
        stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        backup_path = backups_dir / f"{target.stem}_{stamp}{target.suffix}"
        shutil.copy2(target, backup_path)
        print(f"Backup created: {backup_path}")
        old_backups = sorted(
            backups_dir.glob("dota1x6_next_*.lua"),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )[10:]
        for old in old_backups:
            try:
                old.unlink()
            except OSError:
                pass

    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(out_path, target)
    print(f"Deployed to: {target}")
    return target


def deploy_runtime_bundle(out_path: Path, target_name: str) -> Path:
    if not RUNTIME_SCRIPTS_DIR.is_dir():
        raise FileNotFoundError(f"Runtime scripts directory not found: {RUNTIME_SCRIPTS_DIR}")
    dest = RUNTIME_SCRIPTS_DIR / target_name
    shutil.copy2(out_path, dest)
    print(f"Deployed runtime script to: {dest}")
    return dest


def list_modules(manifest: dict) -> None:
    modules = manifest.get("modules", [])
    entry = manifest.get("entry") or "(none)"
    print(f"Output: {resolve_path(manifest.get('output', 'dist/dota1x6_next.lua'))}")
    print(f"Deploy: {manifest.get('deploy_target', '(none)')}")
    print(f"Entry : {entry}")
    print(f"Modules ({len(modules)}):")
    total_lines = 0
    for idx, item in enumerate(modules, 1):
        p = resolve_path(item["path"])
        if p.is_file():
            line_count = len(p.read_text(encoding="utf-8").splitlines())
            total_lines += line_count
            status = f"{line_count} lines"
        else:
            status = "MISSING"
        print(f"  {idx:2d}. {item['id']} -> {item['path']} ({status})")
    print(f"Total source lines: {total_lines}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Build and check Dota 1x6 Next modular Lua bundle")
    parser.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST, help="Path to manifest.json")
    parser.add_argument("--data", type=Path, default=DEFAULT_DATA_DIR, help="Project root with assets/data for luatool")
    parser.add_argument("--list", action="store_true", help="List modules from manifest and line counts")
    parser.add_argument("--check", action="store_true", help="Run luatool.exe check on built output")
    parser.add_argument("--test", action="store_true", help="Run regression unittest suite under tests/")
    parser.add_argument("--strict", action="store_true", help="Pass --strict to luatool.exe check (non-zero exit on warnings)")
    parser.add_argument("--explain", action="store_true", help="Pass --explain to luatool.exe check (print source lines)")
    parser.add_argument("--against", type=Path, default=None, help="Pass --against OLD_LUA to luatool.exe check (menu diff)")
    parser.add_argument("--deploy", nargs="?", const="", default=None, help="Copy built bundle to target path (defaults to manifest deploy_target; S:\\pakost is forbidden)")
    parser.add_argument("--no-runtime", action="store_true", help="Skip copying to YjkzXpMrcRQWT\\scripts\\ during --deploy")
    parser.add_argument("--sync-runtime", action="store_true", help="Copy existing built bundle directly to YjkzXpMrcRQWT\\scripts\\ without rebuilding")
    args = parser.parse_args()

    manifest = load_manifest(args.manifest)
    if args.list:
        list_modules(manifest)
        return 0

    if args.sync_runtime:
        out_path = resolve_path(manifest.get("output", "dist/dota1x6_next.lua"))
        if not out_path.is_file():
            print(f"Built bundle not found: {out_path}", file=sys.stderr)
            return 1
        raw_target = manifest.get("deploy_target", "scripts/dota1x6_next.lua")
        target_name = Path(str(raw_target)).name
        deploy_runtime_bundle(out_path, target_name)
        return 0

    if args.test and not args.check and args.deploy is None:
        return run_tests()

    next_build = int(manifest.get("build", 0))
    if args.deploy is not None:
        next_build += 1

    ver_str = f"v{manifest.get('version', '0.2')}.{next_build}"
    out_path = build_bundle(manifest, ver_str)
    line_count = len(out_path.read_text(encoding="utf-8").splitlines())
    print(f"Built {out_path} ({ver_str}, {line_count} lines, {len(manifest.get('modules', []))} modules)")

    if args.check:
        rc = run_check(
            out_path,
            args.data,
            strict=args.strict,
            explain=args.explain,
            against=args.against,
        )
        if rc != 0:
            return rc

    if args.test:
        rc = run_tests()
        if rc != 0:
            return rc

    if args.deploy is not None:
        target = deploy_bundle(out_path, args.deploy, manifest)
        if not args.no_runtime:
            deploy_runtime_bundle(out_path, target.name)
        manifest["build"] = next_build
        args.manifest.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
