"""Audit Chapter 1 heraldry masters and optionally build padded runtime PNGs.

This is deliberately deterministic and does not generate or alter any master art.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
ASSETS = {
    "limoya_emblem": ROOT / "assets/ui/heraldry/limoya/limoya_emblem_master.png",
    "chago_world_tree": ROOT / "assets/ui/heraldry/chago/chago_world_tree_emblem_master.png",
    "jaye_sunwheel": ROOT / "assets/ui/heraldry/jaye/jaye_golden_sunwheel_master.png",
}


def audit(path: Path) -> dict:
    with Image.open(path) as source:
        rgba = source.convert("RGBA")
        alpha = rgba.getchannel("A")
        alpha_min, alpha_max = alpha.getextrema()
        bbox = alpha.getbbox()
        edge_pixels = []
        white_opaque = 0
        opaque = 0
        for x, y in ((0, 0), (rgba.width - 1, 0), (0, rgba.height - 1), (rgba.width - 1, rgba.height - 1)):
            edge_pixels.append(list(rgba.getpixel((x, y))))
        for pixel in rgba.getdata():
            r, g, b, a = pixel
            if a >= 250:
                opaque += 1
                if r >= 245 and g >= 245 and b >= 245:
                    white_opaque += 1
        bbox_touches = {
            "left": bool(bbox and bbox[0] == 0),
            "top": bool(bbox and bbox[1] == 0),
            "right": bool(bbox and bbox[2] == rgba.width),
            "bottom": bool(bbox and bbox[3] == rgba.height),
        }
        white_background_suspected = all(pixel[3] >= 250 and pixel[0] >= 245 and pixel[1] >= 245 and pixel[2] >= 245 for pixel in edge_pixels)
        return {
            "path": str(path.relative_to(ROOT)).replace("\\", "/"),
            "size": [rgba.width, rgba.height],
            "format": source.format,
            "mode": source.mode,
            "alpha_min": alpha_min,
            "alpha_max": alpha_max,
            "corner_rgba": edge_pixels,
            "alpha_bbox": list(bbox) if bbox else None,
            "bbox_touches_canvas_edge": bbox_touches,
            "opaque_pixel_count": opaque,
            "opaque_white_pixel_ratio": (white_opaque / opaque) if opaque else 0.0,
            "white_background_suspected": white_background_suspected,
            "technical_pass": (
                source.format == "PNG"
                and source.mode == "RGBA"
                and alpha_min == 0
                and alpha_max == 255
                and all(pixel[3] == 0 for pixel in edge_pixels)
                and not white_background_suspected
            ),
            "review_warning": "主体包围盒触及画布边缘；运行时缩略图会增加内边距，主图不改写。"
            if any(bbox_touches.values())
            else "",
        }


def build_runtime(master_path: Path, runtime_path: Path, size: int = 128) -> None:
    with Image.open(master_path) as source:
        source = source.convert("RGBA")
        max_dimension = int(size * 0.86)
        scale = min(max_dimension / source.width, max_dimension / source.height)
        resized = source.resize((max(1, round(source.width * scale)), max(1, round(source.height * scale))), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        canvas.alpha_composite(resized, ((size - resized.width) // 2, (size - resized.height) // 2))
        runtime_path.parent.mkdir(parents=True, exist_ok=True)
        canvas.save(runtime_path, format="PNG", optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--build-runtime", action="store_true")
    parser.add_argument("--report", default="reports/heraldry_png_audit.json")
    args = parser.parse_args()

    report = {"generated_by": "tools/audit_heraldry_assets.py", "masters": {}, "runtime": {}}
    for asset_id, master_path in ASSETS.items():
        if not master_path.exists():
            report["masters"][asset_id] = {"path": str(master_path.relative_to(ROOT)).replace("\\", "/"), "missing": True, "technical_pass": False}
            continue
        report["masters"][asset_id] = audit(master_path)
        if args.build_runtime:
            runtime_path = master_path.with_name(master_path.name.replace("_master.png", "_runtime.png"))
            build_runtime(master_path, runtime_path)
            report["runtime"][asset_id] = audit(runtime_path)

    report_path = ROOT / args.report
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
