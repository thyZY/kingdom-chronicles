from __future__ import annotations

import csv
import hashlib
import json
from datetime import date
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
UNITS_PATH = ROOT / "data" / "units.json"
CANDIDATE_ROOT = ROOT / "assets" / "units_candidates"
RUNTIME_ROOT = ROOT / "assets" / "units"
REPORT_ROOT = ROOT / "reports" / "unit_art_v22_static_runtime_integration"
MAPPING_PATH = ROOT / "data" / "unit_visual_runtime_v22.json"
RUNTIME_SIZE = 384

STAGE_FILES = {
    "1": [ROOT / "data/maps/chapter1/chapter1_greenwater_outpost.json", ROOT / "data/scenarios/chapter1_greenwater_outpost.json"],
    "2": [ROOT / "data/maps/chapter1/chapter1_xuanhe_high_bridge.json", ROOT / "data/scenarios/chapter1_xuanhe_high_bridge.json"],
    "3": [ROOT / "data/maps/chapter1/chapter1_dense_forest_battle.json", ROOT / "data/scenarios/chapter1_dense_forest_battle.json"],
}

# These V2.1 concepts were explicitly superseded by the current V2.2 masters.
V21_SUPERSEDED = {"badger_cavalry", "clan_engineer", "rainforest_frontier", "undead_warrior"}

# The existing code uses these legacy asset folders for the four historical animations.
LEGACY_ASSET_IDS = {
    "kingdom_militia": "conscript_militia",
    "engineer": "engineer",
    "novice_archer": "novice_archer",
    "provincial_cavalry": "provincial_cavalry",
}

GROUP_POLICY = {
    "infantry": {"target_height_px": 300, "foot_y_px": 350},
    "light": {"target_height_px": 286, "foot_y_px": 350},
    "ranged": {"target_height_px": 292, "foot_y_px": 350},
    "scout": {"target_height_px": 250, "foot_y_px": 350},
    "cavalry": {"target_height_px": 318, "foot_y_px": 350},
    "artillery": {"target_height_px": 268, "foot_y_px": 350},
    "monster": {"target_height_px": 330, "foot_y_px": 350},
}

DISPLAY_SCALE_GROUPS = {
    "standard_infantry": {"base_multiplier": 1.00, "ignore_protruding_weapon_for_scale": False},
    "light_infantry": {"base_multiplier": 0.98, "ignore_protruding_weapon_for_scale": False},
    "long_weapon_infantry": {"base_multiplier": 1.14, "ignore_protruding_weapon_for_scale": True},
    "ranged_infantry": {"base_multiplier": 1.01, "ignore_protruding_weapon_for_scale": True},
    "cavalry": {"base_multiplier": 1.03, "ignore_protruding_weapon_for_scale": False},
    "artillery": {"base_multiplier": 1.00, "ignore_protruding_weapon_for_scale": True},
    "monster_large": {"base_multiplier": 1.02, "ignore_protruding_weapon_for_scale": True},
    "engineer_team": {"base_multiplier": 1.08, "ignore_protruding_weapon_for_scale": True},
    "caster": {"base_multiplier": 1.03, "ignore_protruding_weapon_for_scale": True},
}

DISPLAY_SCALE_OVERRIDES = {
    "pikeman": 1.16,
    "capital_pikeman": 1.08,
    "kingdom_guard": 1.00,
    "kingdom_recruit": 1.02,
    "javelin_hunter": 1.10,
    "engineer": 1.07,
    "clan_engineer": 1.07,
    "kingdom_mage": 1.05,
    "novice_archer": 1.02,
    "rainforest_frontier": 1.05,
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def load_json(path: Path) -> object:
    return json.loads(path.read_text(encoding="utf-8-sig"))


def collect_strings(value: object) -> set[str]:
    found: set[str] = set()
    if isinstance(value, dict):
        for key, child in value.items():
            if key in {"unit_id", "unit_type", "spawn_unit_id", "reinforcement_unit_id", "summon_unit_id"} and isinstance(child, str):
                found.add(child)
            found.update(collect_strings(child))
    elif isinstance(value, list):
        for child in value:
            found.update(collect_strings(child))
    return found


def stage_unit_sets() -> dict[str, set[str]]:
    result: dict[str, set[str]] = {}
    for stage, paths in STAGE_FILES.items():
        ids: set[str] = set()
        for path in paths:
            if path.is_file():
                ids.update(collect_strings(load_json(path)))
        result[stage] = ids
    return result


def is_archived_path(path: Path) -> bool:
    lowered = "/".join(path.parts).lower()
    return any(token in lowered for token in ("rejected", "deprecated", "replaced", "not_selected"))


def find_master(version: str, asset_id: str) -> Path | None:
    root_name = "chapter1_v21" if version == "V21" else ("chapter1_v22" if version == "V22" else "chapter1")
    unit_root = CANDIDATE_ROOT / root_name / asset_id
    if not unit_root.is_dir():
        return None
    files = [path for path in unit_root.rglob("*.png") if not is_archived_path(path)]
    if version == "V22":
        expected = unit_root / "master" / f"{asset_id}_static_master_v22.png"
        return expected if expected.is_file() and not is_archived_path(expected) else None
    if version == "V21":
        expected = unit_root / "master" / f"{asset_id}_static_master_v21.png"
        return expected if expected.is_file() and not is_archived_path(expected) else None
    candidates = [path for path in files if "static_master_candidate_v" in path.name.lower()]
    if not candidates:
        return None
    return sorted(candidates)[-1]


def legacy_runtime_path(unit_id: str) -> str:
    asset_id = LEGACY_ASSET_IDS.get(unit_id, unit_id)
    path = RUNTIME_ROOT / asset_id / "runtime" / f"{asset_id}_idle_00_runtime.png"
    if path.is_file():
        return "res://" + path.relative_to(ROOT).as_posix()
    master = RUNTIME_ROOT / asset_id / "master" / f"{asset_id}_idle_00_master.png"
    if master.is_file():
        return "res://" + master.relative_to(ROOT).as_posix()
    return ""


def category_group(unit: dict[str, object]) -> str:
    unit_id = str(unit.get("unit_id", ""))
    tags = set(str(value) for value in unit.get("tags", []))
    categories = set(str(value) for value in unit.get("categories", []))
    unit_class = str(unit.get("class", ""))
    if "artillery" in tags or "artillery" in categories or unit_id in {"catapult", "enemy_catapult", "refined_artillery", "infantry_gun", "m600_siege_cannon", "tlaloc_breaching_cannon", "hephaestus_rocket_platform"}:
        return "artillery"
    if unit_class == "cavalry" or "cavalry" in categories:
        if "monster" in categories or unit_id in {"badger_cavalry", "centipede_stalker", "skull_war_god", "blood_golem", "flame_knight"}:
            return "monster"
        return "cavalry"
    if "scout" in tags or unit_id in {"kingdom_scout", "clan_scout"}:
        return "scout"
    if unit_id == "engineer" or "support" in categories or "mage" in unit_id or "wizard" in unit_id or "priest" in unit_id:
        return "light"
    if unit_class == "ranged" or "ranged" in categories:
        return "ranged"
    return "infantry"


def display_scale_group(unit_id: str, category: str) -> str:
    if unit_id in {"pikeman", "capital_pikeman", "stone_tower_knight"}:
        return "long_weapon_infantry"
    if unit_id in {"engineer", "clan_engineer"}:
        return "engineer_team"
    if unit_id in {"novice_wizard", "magic_apprentice", "kingdom_mage", "sunlight_mage", "healing_priest", "beast_summoner_priest", "guardian_priest", "sun_priest", "high_priest"}:
        return "caster"
    if category == "artillery":
        return "artillery"
    if category == "monster":
        return "monster_large"
    if category == "cavalry":
        return "cavalry"
    if category == "ranged":
        return "ranged_infantry"
    if category in {"light", "scout"}:
        return "light_infantry"
    return "standard_infantry"


def make_runtime(source: Path, target: Path, target_height: int, foot_y: int) -> dict[str, int | float]:
    with Image.open(source) as image:
        rgba = image.convert("RGBA")
        bbox = rgba.getchannel("A").getbbox()
        if bbox is None:
            raise ValueError(f"transparent source: {source}")
        x0, y0, x1, y1 = bbox
        bbox_width = x1 - x0
        bbox_height = y1 - y0
        # Fit by both the category height ceiling and the transparent canvas width.
        # Wide silhouettes (artillery, carts, beasts with equipment) must not be
        # cropped merely because their nominal category height is correct.
        max_content_width = RUNTIME_SIZE - 16
        scale = min(target_height / bbox_height, max_content_width / bbox_width)
        runtime_width = max(1, round(bbox_width * scale))
        runtime_height = max(1, round(bbox_height * scale))
        resized = rgba.crop(bbox).resize(
            (runtime_width, runtime_height),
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
    with path.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def main() -> int:
    REPORT_ROOT.mkdir(parents=True, exist_ok=True)
    root_data = load_json(UNITS_PATH)
    units = [entry for entry in root_data.get("units", []) if isinstance(entry, dict) and str(entry.get("class", "")) != "navy"]
    stage_sets = stage_unit_sets()
    selected_assets: dict[str, dict[str, object]] = {}
    coverage_rows: list[dict[str, object]] = []
    generation_rows: list[dict[str, object]] = []
    scale_rows: list[dict[str, object]] = []
    missing_rows: list[dict[str, object]] = []

    for unit in units:
        unit_id = str(unit["unit_id"])
        group = category_group(unit)
        policy = GROUP_POLICY[group]
        display_group = display_scale_group(unit_id, group)
        display_policy = DISPLAY_SCALE_GROUPS[display_group]
        individual_override = DISPLAY_SCALE_OVERRIDES.get(unit_id, 1.0)
        v22 = find_master("V22", unit_id)
        v21 = find_master("V21", unit_id)
        v2 = find_master("V2", unit_id)
        selected = None
        source_kind = ""
        if v22 is not None:
            selected, source_kind = v22, "V22_APPROVED"
        elif v21 is not None and unit_id not in V21_SUPERSEDED:
            selected, source_kind = v21, "V21_TEMPORARY"
        elif v2 is not None:
            selected, source_kind = v2, "V2_TEMPORARY"
        legacy_path = legacy_runtime_path(unit_id)
        runtime_path = legacy_path
        qa: dict[str, int | float] = {}
        generation_status = "NOT_APPLICABLE"
        source_rel = str(selected.relative_to(ROOT).as_posix()) if selected else ""
        runtime_rel = runtime_path.replace("res://", "") if runtime_path.startswith("res://") else ""
        integration_status = "MISSING_NEW_STATIC"
        actual_fallback = legacy_path or f"PlaceholderUnitVisual.symbol_for({unit_id})"
        if selected is not None:
            suffix = "v22" if source_kind == "V22_APPROVED" else ("v21_temporary" if source_kind == "V21_TEMPORARY" else "v2_temporary")
            target = RUNTIME_ROOT / unit_id / "runtime" / f"{unit_id}_static_{suffix}_runtime.png"
            try:
                qa = make_runtime(selected, target, int(policy["target_height_px"]), int(policy["foot_y_px"]))
                runtime_path = "res://" + target.relative_to(ROOT).as_posix()
                runtime_rel = target.relative_to(ROOT).as_posix()
                generation_status = "PASS"
                integration_status = "RUNTIME_INTEGRATED_STATIC_ONLY" if source_kind == "V22_APPROVED" else f"{source_kind}_RUNTIME_INTEGRATED"
                actual_fallback = "none"
                source_sha = sha256(selected)
                runtime_sha = sha256(target)
            except Exception as exc:
                generation_status = "FAIL"
                integration_status = "RUNTIME_GENERATION_FAILED"
                source_sha = sha256(selected)
                runtime_sha = ""
                missing_rows.append({"gameplay_unit_id": unit_id, "selected_source": source_rel, "reason": str(exc)})
            generation_rows.append({
                "gameplay_unit_id": unit_id,
                "source_kind": source_kind,
                "source": source_rel,
                "runtime_texture": runtime_rel,
                "status": generation_status,
                "runtime_mode": "RGBA" if generation_status == "PASS" else "",
                "runtime_size": "384x384" if generation_status == "PASS" else "",
                "source_sha256": source_sha,
                "runtime_sha256": runtime_sha,
                "error": "" if generation_status == "PASS" else integration_status,
            })
            scale_rows.append({
                "gameplay_unit_id": unit_id,
                "source_kind": source_kind,
                "category_group": group,
                "display_scale_group": display_group,
                "display_scale_base_multiplier": display_policy["base_multiplier"],
                "runtime_scale_override": individual_override,
                "display_scale_multiplier": round(float(display_policy["base_multiplier"]) * individual_override, 6),
                "ignore_protruding_weapon_for_scale": display_policy["ignore_protruding_weapon_for_scale"],
                "source_bbox_width": qa.get("bbox_width", ""),
                "source_bbox_height": qa.get("bbox_height", ""),
                "target_height_px": policy["target_height_px"],
                "runtime_scale": qa.get("runtime_scale", ""),
                "runtime_foot_y_px": policy["foot_y_px"],
                "normalization_status": generation_status,
            })
        elif legacy_path:
            generation_rows.append({
                "gameplay_unit_id": unit_id,
                "source_kind": "LEGACY_FORMAL",
                "source": legacy_path,
                "runtime_texture": runtime_rel,
                "status": "NOT_REGENERATED",
                "runtime_mode": "EXISTING",
                "runtime_size": "",
                "source_sha256": "",
                "runtime_sha256": "",
                "error": "No legal V2/V2.1/V2.2 static; legacy retained as explicit fallback",
            })
        else:
            missing_rows.append({"gameplay_unit_id": unit_id, "selected_source": "", "reason": "MISSING_NEW_STATIC_AND_LEGACY_RUNTIME"})

        if selected is not None or legacy_path:
            selected_assets[unit_id] = {
                "asset_id": unit_id,
                "display_name": str(unit.get("display_name", unit_id)),
                "faction": "kingdom" if str(unit.get("faction_group", "")) == "ally" else str(unit.get("faction_group", "")),
                "source_kind": source_kind or "LEGACY_FORMAL",
                "selected_static_source": "res://" + source_rel if source_rel else legacy_path,
                "runtime_texture": runtime_path,
                "category_group": group,
                "display_scale_group": display_group,
                "display_scale_base_multiplier": display_policy["base_multiplier"],
                "runtime_scale_override": individual_override,
                "display_scale_multiplier": round(float(display_policy["base_multiplier"]) * individual_override, 6),
                "ignore_protruding_weapon_for_scale": display_policy["ignore_protruding_weapon_for_scale"],
                "world_height": 68.0,
                "foot_y": float(policy["foot_y_px"]),
                "visual_offset_y": 18.0,
                "health_bar_offset_y": 10.0,
                "integration_status": integration_status,
            }
        else:
            selected_assets[unit_id] = {
                "asset_id": unit_id,
                "display_name": str(unit.get("display_name", unit_id)),
                "faction": "kingdom" if str(unit.get("faction_group", "")) == "ally" else str(unit.get("faction_group", "")),
                "source_kind": "MISSING_NEW_STATIC",
                "selected_static_source": "",
                "runtime_texture": "",
                "category_group": group,
                "display_scale_group": display_group,
                "display_scale_base_multiplier": display_policy["base_multiplier"],
                "runtime_scale_override": individual_override,
                "display_scale_multiplier": round(float(display_policy["base_multiplier"]) * individual_override, 6),
                "ignore_protruding_weapon_for_scale": display_policy["ignore_protruding_weapon_for_scale"],
                "world_height": 68.0,
                "foot_y": float(policy["foot_y_px"]),
                "visual_offset_y": 18.0,
                "health_bar_offset_y": 10.0,
                "integration_status": integration_status,
            }

        coverage_rows.append({
            "gameplay_unit_id": unit_id,
            "display_name": unit.get("display_name", unit_id),
            "faction": "kingdom" if str(unit.get("faction_group", "")) == "ally" else str(unit.get("faction_group", "")),
            "appears_in_stage1": "YES" if unit_id in stage_sets["1"] else "NO",
            "appears_in_stage2": "YES" if unit_id in stage_sets["2"] else "NO",
            "appears_in_stage3": "YES" if unit_id in stage_sets["3"] else "NO",
            "producible_up_to_city_level_4": "YES" if bool(unit.get("producible", False)) and int(unit.get("minimum_city_level", 99) or 99) <= 4 else "NO",
            "art_asset_id": unit_id,
            "v22_static_exists": "YES" if v22 else "NO",
            "v21_static_exists": "YES" if v21 else "NO",
            "v2_static_exists": "YES" if v2 else "NO",
            "old_formal_static_exists": "YES" if legacy_path else "NO",
            "selected_static_source": "res://" + source_rel if source_rel else (legacy_path or ""),
            "runtime_texture": runtime_path,
            "runtime_mapping_exists": "YES" if runtime_path else "NO",
            "actual_fallback_source": actual_fallback,
            "integration_status": integration_status,
            "notes": f"category_group={group}; source_kind={source_kind or 'LEGACY_FORMAL/MISSING'}; V21_SUPERSEDED={unit_id in V21_SUPERSEDED}",
        })

    clan_engineer_runtime = RUNTIME_ROOT / "clan_engineer" / "runtime" / "clan_engineer_static_v22_runtime.png"
    clan_engineer_master = CANDIDATE_ROOT / "chapter1_v22" / "clan_engineer" / "master" / "clan_engineer_static_master_v22.png"
    if clan_engineer_runtime.is_file() and clan_engineer_master.is_file():
        clan_engineer_entry = {
            "asset_id": "clan_engineer",
            "display_name": "氏族工程师",
            "faction": "clan",
            "source_kind": "V22_APPROVED_ART_ONLY",
            "selected_static_source": "res://" + clan_engineer_master.relative_to(ROOT).as_posix(),
            "runtime_texture": "res://" + clan_engineer_runtime.relative_to(ROOT).as_posix(),
            "category_group": "light",
            "display_scale_group": "engineer_team",
            "display_scale_base_multiplier": DISPLAY_SCALE_GROUPS["engineer_team"]["base_multiplier"],
            "runtime_scale_override": DISPLAY_SCALE_OVERRIDES["clan_engineer"],
            "display_scale_multiplier": round(float(DISPLAY_SCALE_GROUPS["engineer_team"]["base_multiplier"]) * DISPLAY_SCALE_OVERRIDES["clan_engineer"], 6),
            "ignore_protruding_weapon_for_scale": True,
            "world_height": 68.0,
            "foot_y": 350.0,
            "visual_offset_y": 18.0,
            "health_bar_offset_y": 10.0,
            "integration_status": "RUNTIME_INTEGRATED_STATIC_ONLY",
        }
        selected_assets["clan_engineer"] = clan_engineer_entry

    mapping = {
        "schema_version": 2,
        "generated_on": date.today().isoformat(),
        "scope": "full_gameplay_land_army_plus_art_only_references",
        "static_only_visual_mode": True,
        "runtime_texture_size": RUNTIME_SIZE,
        "display_scale_policy_version": 1,
        "display_scale_groups": DISPLAY_SCALE_GROUPS,
        "display_scale_overrides": DISPLAY_SCALE_OVERRIDES,
        "selection_priority": ["V22_APPROVED", "V21_TEMPORARY", "V2_TEMPORARY", "LEGACY_FORMAL", "MISSING_NEW_STATIC"],
        "assets": selected_assets,
    }
    MAPPING_PATH.write_text(json.dumps(mapping, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    write_csv(REPORT_ROOT / "08_full_runtime_coverage_audit.csv", list(coverage_rows[0].keys()), coverage_rows)
    write_csv(REPORT_ROOT / "01_static_asset_mapping.csv", [
        "gameplay_unit_id", "display_name", "source_kind", "selected_static_source",
        "runtime_texture", "category_group", "runtime_mapping_exists", "integration_status"
    ], [{
        "gameplay_unit_id": row["gameplay_unit_id"],
        "display_name": row["display_name"],
        "source_kind": row["notes"].split("source_kind=", 1)[-1].split(";", 1)[0],
        "selected_static_source": row["selected_static_source"],
        "runtime_texture": row["runtime_texture"],
        "category_group": row["notes"].split("category_group=", 1)[-1].split(";", 1)[0],
        "runtime_mapping_exists": row["runtime_mapping_exists"],
        "integration_status": row["integration_status"],
    } for row in coverage_rows])
    write_csv(REPORT_ROOT / "02_runtime_generation_results.csv", list(generation_rows[0].keys()), generation_rows)
    write_csv(REPORT_ROOT / "04_display_scale_audit.csv", list(scale_rows[0].keys()), scale_rows)
    write_csv(REPORT_ROOT / "03_missing_v22_static.csv", ["gameplay_unit_id", "selected_source", "reason"], missing_rows)
    print(f"FULL_RUNTIME_COVERAGE units={len(units)} mapped_entries={len(selected_assets)} generated={sum(row['status'] == 'PASS' for row in generation_rows)} missing={len(missing_rows)}")
    return 0 if not any(row["status"] == "FAIL" for row in generation_rows) else 1


if __name__ == "__main__":
    raise SystemExit(main())
