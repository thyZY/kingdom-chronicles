from __future__ import annotations

import csv
import json
import shutil
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "units.json"
CANDIDATE_ROOT = ROOT / "assets" / "units_candidates" / "chapter1_v21"
REPORT_ROOT = ROOT / "reports" / "unit_art_v21"

KINGDOM = [
    "engineer", "kingdom_militia", "kingdom_recruit", "kingdom_guard",
    "novice_wizard", "magic_apprentice", "kingdom_mage", "pikeman",
    "capital_pikeman", "stone_tower_knight", "provincial_cavalry",
    "light_cavalry", "balmora_steppe_cavalry", "black_armor_knight",
    "novice_archer", "hunters_guild", "elite_kingdom_archer", "catapult",
    "infantry_gun", "refined_artillery", "rainforest_frontier",
    "kingdom_scout", "kingdom_ranger",
]
CLAN = [
    "clan_engineer", "slave_warrior", "clan_warrior", "kuotlik_warrior",
    "healing_priest", "beast_summoner_priest", "clan_raider",
    "centipede_stalker", "badger_cavalry", "clan_archer", "javelin_hunter",
    "enemy_catapult", "clan_scout", "clan_ranger", "undead_warrior",
]

SPECIAL = {
    "engineer": {"actions": {"construct": 8, "repair": 8}},
    "clan_engineer": {"actions": {"construct": 8, "repair": 8}},
    "rainforest_frontier": {"actions": {"melee_attack": 8, "ranged_attack": 8}},
    "hunters_guild": {"actions": {"ranged_attack": 8, "melee_counter": 6}},
    "catapult": {"actions": {"ranged_attack": 8, "melee_counter": 6}},
    "refined_artillery": {"actions": {"ranged_attack": 8, "melee_counter": 6}},
    "enemy_catapult": {"actions": {"ranged_attack": 8, "melee_counter": 6}},
    "infantry_gun": {"actions": {"fire_attack": 8}},
    "novice_wizard": {"actions": {"spell_attack": 8}},
    "magic_apprentice": {"actions": {"spell_attack": 8}},
    "kingdom_mage": {"actions": {"spell_attack": 8}},
    "healing_priest": {"actions": {"magic_attack": 8, "heal_cast": 8}},
    "beast_summoner_priest": {"actions": {"magic_attack": 8, "summon_cast": 8}},
    "javelin_hunter": {"actions": {"ranged_throw": 8}},
    "clan_archer": {"actions": {"ranged_attack": 8}},
}


def unit_category(unit_id: str, data: dict) -> str:
    if unit_id == "clan_engineer":
        return "engineer"
    cats = data.get("categories", [])
    if "artillery" in cats or "siege" in cats:
        return "artillery"
    if "priest" in cats:
        return "priest"
    if "monster" in cats:
        return "monster"
    if "mage" in cats:
        return "mage"
    return cats[0] if cats else data.get("class", "special")


def base_actions(unit_id: str, data: dict) -> dict[str, int]:
    if unit_id in {"engineer", "clan_engineer"}:
        return {"idle": 1, "move": 8, "defend": 6, "death": 4, **SPECIAL[unit_id]["actions"]}
    actions = {"idle": 1, "move": 8, "defend": 6, "death": 4}
    profiles = {p.get("profile_id") for p in data.get("attack_profiles", [])}
    if unit_id in SPECIAL:
        actions.update(SPECIAL[unit_id]["actions"])
    elif "mage" in data.get("tags", []) or "priest" in data.get("categories", []):
        actions["magic_attack"] = 8
    elif "ranged" in profiles:
        actions["ranged_attack"] = 8
    elif "melee" in profiles:
        actions["melee_attack"] = 8
    return actions


def main() -> None:
    source = json.loads(DATA.read_text(encoding="utf-8"))
    units = {u["unit_id"]: u for u in source["units"]}
    all_ids = KINGDOM + CLAN
    missing = [uid for uid in all_ids if uid not in units and uid != "clan_engineer"]
    if missing:
        raise SystemExit(f"Missing real unit IDs: {missing}")

    REPORT_ROOT.mkdir(parents=True, exist_ok=True)
    CANDIDATE_ROOT.mkdir(parents=True, exist_ok=True)
    subdirs = ["master", "idle", "move", "attack", "defend", "death", "special", "runtime_preview", "reports"]
    for uid in all_ids:
        for sub in subdirs:
            (CANDIDATE_ROOT / uid / sub).mkdir(parents=True, exist_ok=True)
        if uid in {"rainforest_frontier", "hunters_guild", "catapult", "refined_artillery", "enemy_catapult"}:
            (CANDIDATE_ROOT / uid / "attack" / "melee").mkdir(parents=True, exist_ok=True)
            (CANDIDATE_ROOT / uid / "attack" / "ranged").mkdir(parents=True, exist_ok=True)

    with (REPORT_ROOT / "01_unit_id_audit.csv").open("w", encoding="utf-8-sig", newline="") as f:
        fields = ["asset_id", "display_name", "faction_scope", "source_type", "categories", "minimum_city_level", "producible", "production_facility", "attack_profiles", "scope_reason", "status"]
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        for faction_scope, ids in [("kingdom", KINGDOM), ("clan", CLAN)]:
            for uid in ids:
                data = units.get(uid, {})
                writer.writerow({
                    "asset_id": uid,
                    "display_name": data.get("display_name", "氏族工程师" if uid == "clan_engineer" else uid),
                    "faction_scope": faction_scope,
                    "source_type": "data/units.json" if data else "art_only_provisional",
                    "categories": ";".join(data.get("categories", ["support", "engineer"])),
                    "minimum_city_level": data.get("minimum_city_level", ""),
                    "producible": data.get("producible", ""),
                    "production_facility": ";".join(data.get("production_facility", [])),
                    "attack_profiles": ";".join(p.get("profile_id", "") for p in data.get("attack_profiles", [])),
                    "scope_reason": "current kingdom I-IV production pool / Chapter 1 high-level exception / scout-ranger system" if faction_scope == "kingdom" else "current clan production/special pool / Chapter 1 special deployment / summon target",
                    "status": "V21_SCOPE_CONFIRMED",
                })

    action_fields = ["asset_id", "display_name", "faction", "unit_type", "static", "idle", "move", "melee_attack", "ranged_attack", "magic_attack", "defend", "death", "construct", "repair", "heal_cast", "summon_cast", "melee_counter", "other_special", "frame_count", "status"]
    with (REPORT_ROOT / "03_action_matrix.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=action_fields)
        writer.writeheader()
        for faction_scope, ids in [("kingdom", KINGDOM), ("clan", CLAN)]:
            for uid in ids:
                data = units.get(uid, {})
                actions = base_actions(uid, data)
                row = {k: "" for k in action_fields}
                row.update({"asset_id": uid, "display_name": data.get("display_name", "氏族工程师" if uid == "clan_engineer" else uid), "faction": faction_scope, "unit_type": unit_category(uid, data), "static": "1", "status": "QUEUED"})
                for action, count in actions.items():
                    matrix_action = "magic_attack" if action == "spell_attack" else action
                    if matrix_action in row:
                        row[matrix_action] = str(count)
                    else:
                        row["other_special"] = (row["other_special"] + ";" if row["other_special"] else "") + f"{action}:{count}"
                row["frame_count"] = str(sum(actions.values()))
                writer.writerow(row)

    excluded = [
        {"asset_id": "skull_war_god", "display_name": "祭颅战神", "reason": "最新人工设定城市等级 V；本轮不生产"},
        {"asset_id": "blood_golem", "display_name": "鲜血巨像", "reason": "最新人工设定城市等级 V；本轮不生产"},
        {"asset_id": "forbidden_forest_guard", "display_name": "禁林护卫", "reason": "正常 V 级后期单位；第一章未实际部署"},
        {"asset_id": "sunlight_mage", "display_name": "日光法师", "reason": "正常 V 级后期单位；第一章未实际部署"},
        {"asset_id": "guard_cavalry", "display_name": "近卫骑兵", "reason": "正常 V 级后期单位；第一章未实际部署"},
        {"asset_id": "imperial_longbow", "display_name": "帝国长弓士兵", "reason": "正常 V 级后期单位；第一章未实际部署"},
        {"asset_id": "imperial_iron_guard", "display_name": "帝国铁卫重型机甲", "reason": "正常 VI 级后期单位；第一章未实际部署"},
        {"asset_id": "m600_siege_cannon", "display_name": "M600 攻城巨炮", "reason": "正常 VI 级后期单位；第一章未实际部署"},
        {"asset_id": "hephaestus_rocket_platform", "display_name": "赫非斯火箭基台", "reason": "正常 VI 级后期单位；第一章未实际部署"},
    ]
    (REPORT_ROOT / "00_scope.md").write_text(
        "# Unit Art V2.1 Scope\n\n"
        f"- 王国资产：{len(KINGDOM)}\n- 氏族资产：{len(CLAN)}\n- 额外召唤单位：1（undead_warrior，已计入氏族总表）\n- 总计：{len(all_ids)}\n\n"
        "本轮只建立美术候选，不新增或修改 Gameplay unit database。`clan_engineer` 是无稳定 Gameplay unit_id 的 art-only provisional 资产。\n\n"
        "巴尔摩罗草原骑兵必须完成美术，但不因此修改解锁。祭颅战神与鲜血巨像按最新 V 级人工修正排除。\n\n"
        "普通单位禁止大型旗帜；普通识别依靠制服、配色、小型纹章和现有 Faction Marker。\n\n"
        "## Excluded\n\n" + "\n".join(f"- `{x['asset_id']}`：{x['reason']}" for x in excluded) + "\n",
        encoding="utf-8",
    )
    (REPORT_ROOT / "production_state.json").write_text(json.dumps({
        "schema_version": "unit_art_v21.v1",
        "scope": "kingdom_and_clan_current_land_army",
        "candidate_root": "assets/units_candidates/chapter1_v21",
        "current_wave": "WAVE01_STATIC",
        "current_unit": all_ids[0],
        "current_action": "static_master",
        "completed_frames": 0,
        "failure_counts": {},
        "last_success_file": "",
        "next_unit": all_ids[0],
        "next_action": "static_master",
        "next_frame": 0,
        "static_status": {uid: "QUEUED" for uid in all_ids},
        "action_status": {uid: "QUEUED_AFTER_STATIC_QA" for uid in all_ids},
        "formal_runtime_overwritten": False,
        "gameplay_changed": False,
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    (REPORT_ROOT / "02_static_results.csv").write_text("asset_id,attempt,filename,status,technical_checks,visual_checks,notes\n", encoding="utf-8-sig")
    (REPORT_ROOT / "04_action_results.csv").write_text("asset_id,action,frame,filename,status,technical_checks,reference_master,notes\n", encoding="utf-8-sig")
    (REPORT_ROOT / "05_auto_rejected.md").write_text("# Auto Rejected\n\n尚未开始生成。\n", encoding="utf-8")
    (REPORT_ROOT / "06_needs_human_review.md").write_text("# Needs Human Review\n\nV2.1 所有候选在正式接入前都需要人工统一审核。\n", encoding="utf-8")
    (REPORT_ROOT / "08_tomorrow_review_queue.md").write_text("# Review Queue\n\n按 Wave01 视觉锚点、普通近战、远程、骑兵、法师/祭司、工程师、炮兵、怪物、侦察和亡灵顺序复核。\n", encoding="utf-8")
    (REPORT_ROOT / "09_generation_summary.md").write_text("# Generation Summary\n\nProduction scaffold initialized; generation results are appended after each successful candidate.\n", encoding="utf-8")


if __name__ == "__main__":
    main()
