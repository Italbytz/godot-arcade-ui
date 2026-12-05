#!/usr/bin/env python3
"""Sync addons/arcade_ui from godot-arcade-ui into test_project and all Yard consumer games."""

from __future__ import annotations

import shutil
from pathlib import Path

PKG_ROOT = Path(__file__).resolve().parents[1]
SRC_ADDON = PKG_ROOT / "addons" / "arcade_ui"
YARD_ROOT = PKG_ROOT.parents[2] / "consumers" / "production" / "godot" / "yard"

TARGETS = [
    PKG_ROOT / "test_project" / "addons" / "arcade_ui",
    YARD_ROOT / "gd-godot-yard-bomber" / "addons" / "arcade_ui",
    YARD_ROOT / "gd-godot-yard-football" / "addons" / "arcade_ui",
    YARD_ROOT / "gd-godot-yard-party" / "addons" / "arcade_ui",
    YARD_ROOT / "gd-godot-yard-rally" / "addons" / "arcade_ui",
    YARD_ROOT / "gd-godot-yard-sumo" / "addons" / "arcade_ui",
]


def sync_dir(dst_dir: Path) -> int:
    changed = 0
    for src_file in sorted(SRC_ADDON.rglob("*")):
        if src_file.is_dir():
            continue
        if src_file.suffix in (".uid", ".import"):
            continue
        rel = src_file.relative_to(SRC_ADDON)
        dst_file = dst_dir / rel
        dst_file.parent.mkdir(parents=True, exist_ok=True)
        if not dst_file.exists() or dst_file.read_bytes() != src_file.read_bytes():
            shutil.copy2(src_file, dst_file)
            changed += 1
    return changed


def main() -> None:
    for tgt in TARGETS:
        if tgt.parent.parent.exists():
            n = sync_dir(tgt)
            print(f"{tgt.relative_to(PKG_ROOT.parents[2])}: {n} file(s) updated")
        else:
            print(f"SKIP (missing): {tgt}")


if __name__ == "__main__":
    main()
