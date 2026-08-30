from __future__ import annotations

import csv
import json
from datetime import date
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAPPING_PATH = ROOT / "data/unit_visual_runtime_v22.json"
AUDIT_PATH = ROOT / "reports/unit_art_v22_static_runtime_integration/05_display_scale_override_audit.csv"

GROUPS = {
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

OVERRIDES = {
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


def group_for(unit_id: str, category: str) -> str:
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


def apply_entry(unit_id: str, entry: dict[str, object]) -> dict[str, object]:
    group = group_for(unit_id, str(entry.get("category_group", "infantry")))
    base = float(GROUPS[group]["base_multiplier"])
    override = float(OVERRIDES.get(unit_id, 1.0))
    entry["display_scale_group"] = group
    entry["display_scale_base_multiplier"] = base
    entry["runtime_scale_override"] = override
    entry["display_scale_multiplier"] = round(base * override, 6)
    entry["ignore_protruding_weapon_for_scale"] = GROUPS[group]["ignore_protruding_weapon_for_scale"]
    return entry


def main() -> int:
    mapping = json.loads(MAPPING_PATH.read_text(encoding="utf-8-sig"))
    mapping["display_scale_policy_version"] = 1
    mapping["display_scale_groups"] = GROUPS
    mapping["display_scale_overrides"] = OVERRIDES
    assets = mapping.setdefault("assets", {})
    for unit_id, entry in list(assets.items()):
        if isinstance(entry, dict):
            apply_entry(unit_id, entry)

    # clan_engineer is an approved art-only reference in the current database,
    # not one of the 57 gameplay units. Keep it available to preview/runtime
    # callers without changing the gameplay audit denominator.
    if "clan_engineer" not in assets:
        assets["clan_engineer"] = {
            "asset_id": "clan_engineer",
            "display_name": "氏族工程师",
            "faction": "clan",
            "source_kind": "V22_APPROVED_ART_ONLY",
            "selected_static_source": "res://assets/units_candidates/chapter1_v22/clan_engineer/master/clan_engineer_static_master_v22.png",
            "runtime_texture": "res://assets/units/clan_engineer/runtime/clan_engineer_static_v22_runtime.png",
            "category_group": "light",
            "world_height": 68.0,
            "foot_y": 350.0,
            "visual_offset_y": 18.0,
            "health_bar_offset_y": 10.0,
            "integration_status": "RUNTIME_INTEGRATED_STATIC_ONLY",
        }
        apply_entry("clan_engineer", assets["clan_engineer"])
    mapping["scope"] = "full_gameplay_land_army_plus_art_only_references"
    mapping["generated_on"] = date.today().isoformat()
    MAPPING_PATH.write_text(json.dumps(mapping, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    rows = []
    for unit_id, entry in assets.items():
        if not isinstance(entry, dict) or not entry.get("runtime_texture"):
            continue
        old_scale = float(entry.get("world_height", 68.0)) / float(mapping.get("runtime_texture_size", 384))
        group = str(entry["display_scale_group"])
        override = float(entry["runtime_scale_override"])
        multiplier = float(entry["display_scale_multiplier"])
        note = "long/protruding weapon or tool allowed outside body-height target" if entry.get("ignore_protruding_weapon_for_scale") else "category baseline"
        if unit_id in OVERRIDES and override != 1.0:
            note += "; individual override applied"
        if unit_id == "clan_engineer":
            note += "; art-only preview/runtime reference, not gameplay audit row"
        rows.append({
            "unit_id": unit_id,
            "display_group": group,
            "old_runtime_scale": f"{old_scale:.6f}",
            "group_base_multiplier": f"{float(GROUPS[group]['base_multiplier']):.2f}",
            "runtime_scale_override": f"{override:.2f}",
            "new_runtime_scale": f"{old_scale * multiplier:.6f}",
            "whether_override_applied": "YES" if override != 1.0 else "NO",
            "runtime_texture": str(entry["runtime_texture"]),
            "note": note,
        })
    rows.sort(key=lambda row: row["unit_id"])
    with AUDIT_PATH.open("w", newline="", encoding="utf-8-sig") as handle:
        fields = list(rows[0].keys())
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)
    print(f"DISPLAY_SCALE_POLICY entries={len(rows)} art_only_clan_engineer=yes audit={AUDIT_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
