#!/usr/bin/env python3
"""Lightweight checker for unit master/runtime PNG naming and frame hygiene."""

from __future__ import annotations

import argparse
import re
import sys
from collections import defaultdict
from pathlib import Path
from typing import Iterable

try:
    from PIL import Image
except ImportError:  # pragma: no cover - optional fallback for a bare Python install
    Image = None


NAME_RE = re.compile(
    r"^(?P<asset>[a-z0-9]+(?:_[a-z0-9]+)*)_"
    r"(?P<action>idle|move|attack|defend|hit|death|construct|repair)_"
    r"(?P<frame>\d{2})_(?P<tier>master|runtime)\.png$"
)
EXPECTED_SIZE = {"master": (1254, 1254), "runtime": (384, 384)}


def png_header(path: Path) -> tuple[int, int, int] | None:
    data = path.read_bytes()
    if len(data) < 26 or data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    width = int.from_bytes(data[16:20], "big")
    height = int.from_bytes(data[20:24], "big")
    bit_depth = data[24]
    color_type = data[25]
    return width, height, (bit_depth << 8) | color_type


def iter_pngs(root: Path) -> Iterable[Path]:
    return sorted(root.rglob("*.png"))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path("assets/units"))
    args = parser.parse_args()
    root = args.root
    if not root.exists():
        print(f"ERROR root_missing path={root}")
        return 1

    errors: list[str] = []
    warnings: list[str] = []
    groups: dict[tuple[str, str, str], list[int]] = defaultdict(list)
    checked = 0

    for path in iter_pngs(root):
        checked += 1
        match = NAME_RE.match(path.name)
        if not match:
            errors.append(f"bad_name path={path.as_posix()}")
            continue
        info = match.groupdict()
        asset = info["asset"]
        action = info["action"]
        frame = int(info["frame"])
        tier = info["tier"]
        groups[(asset, tier, action)].append(frame)

        header = png_header(path)
        if header is None:
            errors.append(f"invalid_png path={path.as_posix()}")
            continue
        width, height, packed = header
        bit_depth, color_type = packed >> 8, packed & 0xFF
        expected = EXPECTED_SIZE[tier]
        if (width, height) != expected:
            errors.append(
                f"bad_size path={path.as_posix()} actual={width}x{height} expected={expected[0]}x{expected[1]}"
            )
        if bit_depth != 8 or color_type != 6:
            errors.append(
                f"not_rgba8 path={path.as_posix()} bit_depth={bit_depth} color_type={color_type}"
            )
        if Image is not None:
            try:
                with Image.open(path) as image:
                    if "A" not in image.getbands():
                        errors.append(f"alpha_missing path={path.as_posix()}")
                    elif image.getchannel("A").getextrema() == (255, 255):
                        errors.append(f"fully_opaque path={path.as_posix()}")
            except Exception as exc:  # keep the checker useful even for one bad file
                warnings.append(f"alpha_probe_failed path={path.as_posix()} reason={exc}")
        else:
            warnings.append("Pillow_not_available alpha_pixel_probe_skipped")

    for (asset, tier, action), frames in sorted(groups.items()):
        unique = sorted(set(frames))
        expected = list(range(unique[-1] + 1)) if unique else []
        if unique != expected:
            errors.append(
                f"frame_gap asset={asset} tier={tier} action={action} frames={','.join(f'{n:02d}' for n in unique)}"
            )
        if len(frames) != len(unique):
            errors.append(f"duplicate_frame asset={asset} tier={tier} action={action}")

    for asset, action in sorted({(asset, action) for asset, _tier, action in groups}):
        master_frames = set(groups.get((asset, "master", action), []))
        runtime_frames = set(groups.get((asset, "runtime", action), []))
        missing_runtime = sorted(master_frames - runtime_frames)
        orphan_runtime = sorted(runtime_frames - master_frames)
        if missing_runtime:
            warnings.append(
                f"runtime_missing asset={asset} action={action} frames={','.join(f'{n:02d}' for n in missing_runtime)}"
            )
        if orphan_runtime:
            errors.append(
                f"runtime_without_master asset={asset} action={action} frames={','.join(f'{n:02d}' for n in orphan_runtime)}"
            )

    print(f"UNIT_ART_CHECK root={root.as_posix()} pngs={checked} groups={len(groups)}")
    for warning in warnings:
        print(f"WARNING {warning}")
    for error in errors:
        print(f"ERROR {error}")
    if errors:
        print(f"UNIT_ART_CHECK_RESULT failed errors={len(errors)} warnings={len(warnings)}")
        return 1
    print(f"UNIT_ART_CHECK_RESULT passed errors=0 warnings={len(warnings)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
