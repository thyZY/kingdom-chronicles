from __future__ import annotations

import csv
import hashlib
import json
import shutil
from datetime import date
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
CANDIDATE_ROOT = ROOT / "assets" / "units_candidates" / "chapter1_v22"
RUNTIME_ROOT = ROOT / "assets" / "units"
REPORT_ROOT = ROOT / "reports" / "unit_art_v22_static_runtime_integration"
RUNTIME_SIZE = 384

GROUP_POLICY = {
    "infantry": {"target_height_px": 300, "foot_y_px": 350},
    "light": {"target_height_px": 286, "foot_y_px": 350},
    "scout": {"target_height_px": 250, "foot_y_px": 350},
    "cavalry": {"target_height_px": 318, "foot_y_px": 350},
    "monster": {"target_height_px": 330, "foot_y_px": 350},
}

ASSETS = [
    {"asset_id": "rainforest_frontier", "gameplay_unit_id": "rainforest_frontier", "display_name": "雨林边境军", "faction": "kingdom", "subfaction": "heman_frontier_guard", "category": "infantry", "source_class": "ranged"},
    {"asset_id": "engineer", "gameplay_unit_id": "engineer", "display_name": "工程师", "faction": "kingdom", "subfaction": "limoya_engineer_corps", "category": "light", "source_class": "engineer"},
    {"asset_id": "clan_engineer", "gameplay_unit_id": "", "display_name": "氏族工程师", "faction": "clan", "subfaction": "chago_engineer_corps", "category": "light", "source_class": "engineer_art_only"},
    {"asset_id": "slave_warrior", "gameplay_unit_id": "slave_warrior", "display_name": "奴隶勇士", "faction": "clan", "subfaction": "enslaved_warrior", "category": "infantry", "source_class": "infantry"},
    {"asset_id": "undead_warrior", "gameplay_unit_id": "undead_warrior", "display_name": "亡灵勇士", "faction": "clan", "subfaction": "enslaved_undead", "category": "monster", "source_class": "infantry"},
    {"asset_id": "badger_cavalry", "gameplay_unit_id": "badger_cavalry", "display_name": "獾骑兵", "faction": "clan", "subfaction": "chago_badger_riders", "category": "cavalry", "source_class": "cavalry"},
    {"asset_id": "javelin_hunter", "gameplay_unit_id": "javelin_hunter", "display_name": "飞矛猎手", "faction": "clan", "subfaction": "chago_javelin_hunters", "category": "infantry", "source_class": "ranged"},
    {"asset_id": "kingdom_scout", "gameplay_unit_id": "kingdom_scout", "display_name": "王国斥候", "faction": "kingdom", "subfaction": "limoya_scouts", "category": "scout", "source_class": "infantry"},
    {"asset_id": "kingdom_ranger", "gameplay_unit_id": "kingdom_ranger", "display_name": "王国游骑兵", "faction": "kingdom", "subfaction": "limoya_rangers", "category": "cavalry", "source_class": "cavalry"},
    {"asset_id": "clan_scout", "gameplay_unit_id": "clan_scout", "display_name": "氏族斥候", "faction": "clan", "subfaction": "chago_scouts", "category": "scout", "source_class": "infantry"},
    {"asset_id": "clan_ranger", "gameplay_unit_id": "clan_ranger", "display_name": "氏族游骑兵", "faction": "clan", "subfaction": "chago_rangers", "category": "cavalry", "source_class": "cavalry"},
]


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def valid_source(asset_id: str) -> Path | None:
    expected = CANDIDATE_ROOT / asset_id / "master" / f"{asset_id}_static_master_v22.png"
    if expected.is_file():
        return expected
    return None


def make_runtime(source: Path, target: Path, target_height: int, foot_y: int) -> dict[str, int | float | str]:
    with Image.open(source) as image:
        rgba = image.convert("RGBA")
        alpha = rgba.getchannel("A")
        bbox = alpha.getbbox()
        if bbox is None:
            raise ValueError(f"transparent source: {source}")
        x0, y0, x1, y1 = bbox
        bbox_width = x1 - x0
        bbox_height = y1 - y0
        scale = target_height / bbox_height
        resized = rgba.crop(bbox).resize(
            (max(1, round(bbox_width * scale)), target_height),
            Image.Resampling.LANCZOS,
        )
        canvas = Image.new("RGBA", (RUNTIME_SIZE, RUNTIME_SIZE), (0, 0, 0, 0))
        left = (RUNTIME_SIZE - resized.width) // 2
        top = foot_y - resized.height
        if left < 8 or top < 8 or left + resized.width > RUNTIME_SIZE - 8 or foot_y > RUNTIME_SIZE - 8:
            raise ValueError(f"runtime safety margin failed: {source}")
        canvas.alpha_composite(resized, (left, top))
        target.parent.mkdir(parents=True, exist_ok=True)
        canvas.save(target, "PNG")
        return {
            "bbox_x": x0,
            "bbox_y": y0,
            "bbox_width": bbox_width,
            "bbox_height": bbox_height,
            "runtime_width": resized.width,
            "runtime_height": resized.height,
            "runtime_scale": round(scale, 6),
            "runtime_foot_y": foot_y,
        }


def write_csv(path: Path, fieldnames: list[str], rows: list[dict[str, object]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def main() -> int:
    REPORT_ROOT.mkdir(parents=True, exist_ok=True)
    mapping_rows: list[dict[str, object]] = []
    generation_rows: list[dict[str, object]] = []
    missing_rows: list[dict[str, object]] = []
    scale_rows: list[dict[str, object]] = []
    runtime_config: dict[str, object] = {
        "schema_version": 1,
        "generated_on": date.today().isoformat(),
        "static_only_visual_mode": True,
        "runtime_texture_size": RUNTIME_SIZE,
        "assets": {},
    }
    for spec in ASSETS:
        asset_id = str(spec["asset_id"])
        source = valid_source(asset_id)
        runtime_path = RUNTIME_ROOT / asset_id / "runtime" / f"{asset_id}_static_v22_runtime.png"
        policy = GROUP_POLICY[str(spec["category"])]
        if source is None:
            missing_rows.append({"asset_id": asset_id, "expected_master": str((CANDIDATE_ROOT / asset_id / "master" / f"{asset_id}_static_master_v22.png").relative_to(ROOT)).replace("\\", "/"), "reason": "CURRENT_V22_MASTER_MISSING"})
            continue
        try:
            qa = make_runtime(source, runtime_path, int(policy["target_height_px"]), int(policy["foot_y_px"]))
            with Image.open(runtime_path) as runtime_image:
                runtime_bbox = runtime_image.getchannel("A").getbbox()
                runtime_mode = runtime_image.mode
                runtime_size = runtime_image.size
            integration_status = "RUNTIME_INTEGRATED_STATIC_ONLY"
            generation_status = "PASS"
            error = ""
        except Exception as exc:
            qa = {}
            runtime_bbox = None
            runtime_mode = ""
            runtime_size = (0, 0)
            integration_status = "RUNTIME_GENERATION_FAILED"
            generation_status = "FAIL"
            error = str(exc)
        source_rel = source.relative_to(ROOT).as_posix()
        runtime_rel = runtime_path.relative_to(ROOT).as_posix()
        mapping_row = {
            **spec,
            "v22_master": source_rel,
            "runtime_texture": runtime_rel,
            "category_group": spec["category"],
            "bbox_width": qa.get("bbox_width", ""),
            "bbox_height": qa.get("bbox_height", ""),
            "runtime_scale": qa.get("runtime_scale", ""),
            "target_height_px": policy["target_height_px"],
            "runtime_size": f"{runtime_size[0]}x{runtime_size[1]}",
            "integration_status": integration_status,
        }
        mapping_rows.append(mapping_row)
        generation_rows.append({
            "asset_id": asset_id,
            "source": source_rel,
            "runtime_texture": runtime_rel,
            "status": generation_status,
            "runtime_mode": runtime_mode,
            "runtime_size": f"{runtime_size[0]}x{runtime_size[1]}",
            "runtime_alpha_bbox": str(runtime_bbox) if runtime_bbox else "",
            "source_sha256": sha256(source),
            "runtime_sha256": sha256(runtime_path) if runtime_path.exists() else "",
            "error": error,
        })
        scale_rows.append({
            "asset_id": asset_id,
            "category_group": spec["category"],
            "source_bbox_width": qa.get("bbox_width", ""),
            "source_bbox_height": qa.get("bbox_height", ""),
            "target_height_px": policy["target_height_px"],
            "runtime_scale": qa.get("runtime_scale", ""),
            "runtime_foot_y_px": policy["foot_y_px"],
            "normalization_status": "PASS" if generation_status == "PASS" else "FAIL",
        })
        if generation_status == "PASS":
            runtime_config["assets"][str(spec["gameplay_unit_id"] or asset_id)] = {
                "asset_id": asset_id,
                "display_name": spec["display_name"],
                "faction": spec["faction"],
                "subfaction": spec["subfaction"],
                "category_group": spec["category"],
                "runtime_texture": "res://" + runtime_rel,
                "v22_master": "res://" + source_rel,
                "world_height": 68.0,
                "foot_y": float(policy["foot_y_px"]),
                "visual_offset_y": 18.0,
                "health_bar_offset_y": 10.0,
                "integration_status": integration_status,
            }
    write_csv(REPORT_ROOT / "01_static_asset_mapping.csv", list(mapping_rows[0].keys()) if mapping_rows else [], mapping_rows)
    write_csv(REPORT_ROOT / "02_runtime_generation_results.csv", ["asset_id", "source", "runtime_texture", "status", "runtime_mode", "runtime_size", "runtime_alpha_bbox", "source_sha256", "runtime_sha256", "error"], generation_rows)
    write_csv(REPORT_ROOT / "03_missing_v22_static.csv", ["asset_id", "expected_master", "reason"], missing_rows)
    write_csv(REPORT_ROOT / "04_display_scale_audit.csv", ["asset_id", "category_group", "source_bbox_width", "source_bbox_height", "target_height_px", "runtime_scale", "runtime_foot_y_px", "normalization_status"], scale_rows)
    (ROOT / "data" / "unit_visual_runtime_v22.json").write_text(json.dumps(runtime_config, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"V22_RUNTIME_GENERATION assets={len(mapping_rows)} missing={len(missing_rows)} report={REPORT_ROOT}")
    return 0 if not missing_rows and all(row["status"] == "PASS" for row in generation_rows) else 1


if __name__ == "__main__":
    raise SystemExit(main())
