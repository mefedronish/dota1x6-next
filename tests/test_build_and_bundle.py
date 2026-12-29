"""Regression tests for tools/build.py bundling, safety guards, and luatool check."""

from __future__ import annotations

import copy
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from tests._helpers import ROOT, load_manifest

if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from tools import build as build_tool

EXPECTED_WARN_MODS = frozenset({"core.loc", "core.log"})
EXPECTED_WARN_PREFIXES = (
    "WARN: localizer is not embedded:",
)


class TestBuildAndBundle(unittest.TestCase):
    def test_build_bundle_into_temp_dir(self) -> None:
        manifest = copy.deepcopy(load_manifest())
        with tempfile.TemporaryDirectory() as tmp:
            out_path = Path(tmp) / "dota1x6_next.lua"
            manifest["output"] = str(out_path)
            built = build_tool.build_bundle(manifest, "v0.0.0-test")
            self.assertEqual(built, out_path)
            self.assertTrue(out_path.is_file())

            text = out_path.read_text(encoding="utf-8")
            self.assertIn('__cache["core.ver"] = "v0.0.0-test"', text)
            for mod in manifest.get("modules", []):
                mid = mod["id"]
                self.assertIn(f'-- region {mid} ({mod["path"]})', text)
                self.assertIn(f'__mods["{mid}"] = function(use)', text)
            self.assertIn('return use("main")', text)

    def test_deploy_bundle_blocks_protected_targets(self) -> None:
        manifest = load_manifest()
        with tempfile.TemporaryDirectory() as tmp:
            dummy = Path(tmp) / "dummy.lua"
            dummy.write_text("-- dummy\n", encoding="utf-8")

            with self.assertRaises(ValueError):
                build_tool.deploy_bundle(dummy, r"S:\pakost\dota1x6_next.lua", manifest)
            with self.assertRaises(ValueError):
                build_tool.deploy_bundle(dummy, "scripts/dota1x6_pack_actual.lua", manifest)
            with self.assertRaises(ValueError):
                build_tool.deploy_bundle(dummy, "scripts/x6_meta_advisor.lua", manifest)

    def test_luatool_check_clean(self) -> None:
        if not build_tool.LUATOOL_PATH.is_file():
            self.skipTest(f"luatool.exe not found at {build_tool.LUATOOL_PATH}")

        manifest = copy.deepcopy(load_manifest())
        with tempfile.TemporaryDirectory() as tmp:
            out_path = Path(tmp) / "dota1x6_next.lua"
            manifest["output"] = str(out_path)
            build_tool.build_bundle(manifest, "v0.0.0-test")

            res = subprocess.run(
                [str(build_tool.LUATOOL_PATH), "check", str(out_path), "--data", str(ROOT)],
                cwd=str(ROOT),
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
            )
            self.assertEqual(res.returncode, 0, f"luatool check failed:\n{res.stdout}\n{res.stderr}")

            # Map line numbers to region names so we can allow only core.loc / core.log WARNs.
            region_starts: list[tuple[int, str]] = []
            for lineno, line in enumerate(out_path.read_text(encoding="utf-8").splitlines(), 1):
                if line.startswith("-- region "):
                    region_starts.append((lineno, line.split()[2]))

            def mod_for_line(target: int) -> str:
                current = "(header)"
                for start, name in region_starts:
                    if start > target:
                        break
                    current = name
                return current

            errors: list[str] = []
            unexpected_warns: list[str] = []
            for raw_line in res.stdout.splitlines():
                stripped = raw_line.strip()
                if stripped.startswith("ERROR"):
                    errors.append(stripped)
                elif stripped.startswith("WARN"):
                    if stripped.startswith(EXPECTED_WARN_PREFIXES):
                        continue
                    lm = re.search(r"line\s+(\d+)", stripped)
                    mod_name = mod_for_line(int(lm.group(1))) if lm else "(unknown)"
                    if mod_name not in EXPECTED_WARN_MODS:
                        unexpected_warns.append(f"[{mod_name}] {stripped}")

            self.assertEqual(errors, [], "luatool errors:\n  " + "\n  ".join(errors))
            self.assertEqual(unexpected_warns, [], "Unexpected luatool warnings:\n  " + "\n  ".join(unexpected_warns))


if __name__ == "__main__":
    unittest.main()
