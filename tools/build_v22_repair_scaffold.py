"""Create the V2.2 static-repair audit, classification and queue reports."""

from __future__ import annotations

import csv
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
V21 = ROOT / "assets" / "units_candidates" / "chapter1_v21"
V22 = ROOT / "assets" / "units_candidates" / "chapter1_v22"
REPORT = ROOT / "reports" / "unit_art_v22_static_repair"

FIRST_WAVE = {
    "rainforest_frontier": ("B", "STATIC_REBUILD", "雨林边军核心特征、战地感与队伍比例需要回到规范"),
    "engineer": ("A", "STATIC_REPAIR", "构图可保留，修正纹章克制、战地感和主体一致性"),
    "clan_engineer": ("A", "STATIC_REPAIR", "构图可保留，强化成熟军事工匠与克制世界树身份提示"),
    "slave_warrior": ("B", "STATIC_REBUILD", "需要统一奴隶勇士装备、肤色/战地感与 2男1女构成"),
    "undead_warrior": ("C", "CONCEPT_REBUILD", "必须改为死去不久、仍保留血肉与奴隶勇士装备的亡灵"),
    "badger_cavalry": ("C", "CONCEPT_REBUILD", "正确概念必须是人骑大型獾，不能是人骑马或獾骑马"),
    "javelin_hunter": ("B", "STATIC_REBUILD", "强化标枪主武器、氏族一致性与 2男1女小队构成"),
    "kingdom_scout": ("B", "STATIC_REBUILD", "步行斥候由三人改为 1~2 人轻量侦察单位"),
    "kingdom_ranger": ("B", "STATIC_REBUILD", "游骑兵按 2骑处理，避免三人普通步兵模板"),
    "clan_scout": ("B", "STATIC_REBUILD", "步行斥候由三人改为 1~2 人轻量侦察单位"),
    "clan_ranger": ("B", "STATIC_REBUILD", "游骑兵按 2骑处理，避免三人普通步兵模板"),
}

CLASSIFICATION = {
    "engineer": "A", "kingdom_militia": "A", "kingdom_recruit": "A", "kingdom_guard": "A",
    "novice_wizard": "B", "magic_apprentice": "B", "kingdom_mage": "B", "pikeman": "A",
    "capital_pikeman": "A", "stone_tower_knight": "A", "provincial_cavalry": "A", "light_cavalry": "A",
    "balmora_steppe_cavalry": "B", "black_armor_knight": "B", "novice_archer": "B", "hunters_guild": "B",
    "elite_kingdom_archer": "B", "catapult": "A", "infantry_gun": "A", "refined_artillery": "A",
    "rainforest_frontier": "B", "kingdom_scout": "B", "kingdom_ranger": "B", "clan_engineer": "A",
    "slave_warrior": "B", "clan_warrior": "A", "kuotlik_warrior": "B", "healing_priest": "B",
    "beast_summoner_priest": "B", "clan_raider": "B", "centipede_stalker": "A", "badger_cavalry": "C",
    "clan_archer": "B", "javelin_hunter": "B", "enemy_catapult": "A", "clan_scout": "B",
    "clan_ranger": "B", "undead_warrior": "C",
}

DISPLAY = {
    "engineer": ("工程师", "kingdom", "工程支援"), "kingdom_militia": ("征召民兵", "kingdom", "王国民兵"),
    "kingdom_recruit": ("王国新兵", "kingdom", "王国主力"), "kingdom_guard": ("王国护卫", "kingdom", "王国主力"),
    "novice_wizard": ("见习巫师", "kingdom", "王国法术线"), "magic_apprentice": ("魔法学徒", "kingdom", "王国法术线"),
    "kingdom_mage": ("王国法师", "kingdom", "王国法术线"), "pikeman": ("长枪兵", "kingdom", "王国步兵"),
    "capital_pikeman": ("都城长枪兵", "kingdom", "王国精锐"), "stone_tower_knight": ("石塔骑士", "kingdom", "杰伊直属精锐"),
    "provincial_cavalry": ("行省骑兵", "kingdom", "王国骑兵"), "light_cavalry": ("轻骑兵", "kingdom", "王国骑兵"),
    "balmora_steppe_cavalry": ("巴尔摩罗草原骑兵", "kingdom", "巴尔摩罗"), "black_armor_knight": ("黑甲骑士", "kingdom", "杰伊直属精锐"),
    "novice_archer": ("见习弓箭手", "kingdom", "王国远程"), "hunters_guild": ("猎户公会", "kingdom", "王国远程"),
    "elite_kingdom_archer": ("王国精锐弓箭手", "kingdom", "王国精锐"), "catapult": ("投石车", "kingdom", "王国器械"),
    "infantry_gun": ("步兵炮", "kingdom", "王国火器"), "refined_artillery": ("精制火炮", "kingdom", "王国器械"),
    "rainforest_frontier": ("雨林边境军", "kingdom", "赫曼边军"), "kingdom_scout": ("王国斥候", "kingdom", "王国侦察"),
    "kingdom_ranger": ("王国游骑兵", "kingdom", "王国侦察"), "clan_engineer": ("氏族工程师", "clan", "氏族军事工匠"),
    "slave_warrior": ("奴隶勇士", "clan", "氏族低阶战士"), "clan_warrior": ("氏族战士", "clan", "氏族步兵"),
    "kuotlik_warrior": ("库特利克战士", "clan", "氏族精锐"), "healing_priest": ("治疗祭司", "kingdom", "王国祭司"),
    "beast_summoner_priest": ("召唤兽祭司", "kingdom", "王国祭司"), "clan_raider": ("蛮族骑手", "clan", "氏族骑兵"),
    "centipede_stalker": ("蜈蚣潜行者", "clan", "氏族远程"), "badger_cavalry": ("獾骑兵", "clan", "氏族骑兵"),
    "clan_archer": ("祖里吹箭手", "clan", "祖里猎手"), "javelin_hunter": ("标枪猎手", "clan", "氏族远程"),
    "enemy_catapult": ("敌方投石车", "clan", "氏族器械"), "clan_scout": ("氏族斥候", "clan", "氏族侦察"),
    "clan_ranger": ("氏族游骑兵", "clan", "氏族侦察"), "undead_warrior": ("亡灵勇士", "clan", "祭司召唤目标"),
}


def issue_flags(uid: str, classification: str) -> dict[str, str]:
    flags = {key: "NO" for key in ["issue_large_flag", "issue_too_clean_skin", "issue_excess_emblem", "issue_gender_bias", "issue_wrong_headcount", "issue_wrong_weapon", "issue_wrong_mount", "issue_wrong_concept", "issue_scale_inconsistent"]}
    flags["issue_too_clean_skin"] = "YES" if classification in {"B", "C"} else "MAYBE"
    flags["issue_excess_emblem"] = "YES" if uid in {"kingdom_guard", "kingdom_recruit", "stone_tower_knight", "clan_engineer", "clan_warrior"} else "NO"
    flags["issue_gender_bias"] = "YES" if uid in {"novice_wizard", "magic_apprentice", "kingdom_mage", "novice_archer", "elite_kingdom_archer", "balmora_steppe_cavalry", "black_armor_knight", "healing_priest", "beast_summoner_priest", "clan_raider", "slave_warrior", "javelin_hunter"} else "NO"
    flags["issue_wrong_headcount"] = "YES" if uid in {"kingdom_scout", "clan_scout", "kingdom_ranger", "clan_ranger"} else "NO"
    flags["issue_wrong_weapon"] = "YES" if uid in {"rainforest_frontier", "javelin_hunter", "clan_archer"} else "NO"
    flags["issue_wrong_mount"] = "YES" if uid == "badger_cavalry" else "NO"
    flags["issue_wrong_concept"] = "YES" if uid in {"badger_cavalry", "undead_warrior"} else "NO"
    flags["issue_scale_inconsistent"] = "YES" if uid in {"kingdom_scout", "clan_scout", "kingdom_ranger", "clan_ranger"} else "NO"
    return flags


def main() -> None:
    REPORT.mkdir(parents=True, exist_ok=True)
    for uid in DISPLAY:
        (V22 / uid / "master").mkdir(parents=True, exist_ok=True)
        (V22 / uid / "reports").mkdir(parents=True, exist_ok=True)
        (V22 / uid / "references").mkdir(parents=True, exist_ok=True)

    inventory_rows = []
    for uid, (name, faction, subfaction) in DISPLAY.items():
        classification = CLASSIFICATION[uid]
        candidate = V21 / uid / "master" / f"{uid}_static_master_v21.png"
        action_files = [p for p in (V21 / uid).rglob("*.png") if "master" not in p.parts and "idle" not in p.parts]
        flags = issue_flags(uid, classification)
        notes = FIRST_WAVE.get(uid, (classification, "NO_REPAIR_THIS_WAVE", "先保留 V2.1 作为静态参考，等待第一批人工复核"))[2]
        if uid == "clan_engineer":
            notes += "；art-only provisional，当前无 gameplay unit_id"
        inventory_rows.append({"asset_id": uid, "display_name": name, "faction": faction, "candidate_path": str(candidate.relative_to(ROOT)).replace("\\", "/"), "has_static": "YES" if candidate.exists() else "NO", "has_action_samples": "YES" if action_files else "NO", **flags, "classification": classification, "repair_priority": "FIRST_WAVE" if uid in FIRST_WAVE else "LATER_WAVE", "notes": notes})

    fields = list(inventory_rows[0])
    with (REPORT / "02_static_audit_inventory.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields); writer.writeheader(); writer.writerows(inventory_rows)
    class_rows = []
    for row in inventory_rows:
        uid = row["asset_id"]
        old, mode, reason = FIRST_WAVE.get(uid, (row["classification"], "NO_REPAIR_THIS_WAVE", "排入后续修正波次"))
        class_rows.append({"asset_id": uid, "display_name": row["display_name"], "classification": old, "repair_mode": mode, "repair_priority": row["repair_priority"], "selected_this_wave": "YES" if uid in FIRST_WAVE else "NO", "reason": reason})
    with (REPORT / "04_classification_table.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(class_rows[0])); writer.writeheader(); writer.writerows(class_rows)

    summary = ["# V2.2 静态分类摘要", "", f"审计范围：{len(inventory_rows)} 个当前王国/氏族陆军相关单位，真实 ID 以项目 `units.json` 与 V2.1 审计为准。", "", "## 分类", "", f"- A 可保留小修：{sum(r['classification'] == 'A' for r in class_rows)}", f"- B 需要重画静态母版：{sum(r['classification'] == 'B' for r in class_rows)}", f"- C 概念错误必须重做：{sum(r['classification'] == 'C' for r in class_rows)}", f"- 第一批修正：{len(FIRST_WAVE)}", "", "## 第一批策略", "", "- A：`STATIC_REPAIR`，保持构图语义，统一战地感、纹章克制与比例。", "- B：`STATIC_REBUILD`，按 V2.2 人数、性别、武器和阵营规范重画。", "- C：`CONCEPT_REBUILD`，优先纠正坐骑/生物概念，禁止基于错误概念继续动作。", "", "第一批静态母版全部仍是 candidate，完成后只进入 `V22_STATIC_READY_FOR_HUMAN_REVIEW`，不进入正式 runtime。"]
    (REPORT / "03_classification_summary.md").write_text("\n".join(summary) + "\n", encoding="utf-8")

    state = {"schema_version": "unit_art_v22_static_repair.v1", "scope": "chapter1_related_kingdom_clan_land_units", "candidate_root": "assets/units_candidates/chapter1_v22", "previous_action_state": "V21_ACTION_STOPPED", "current_wave": "V22_STATIC_REPAIR_FIRST_WAVE", "current_unit": next(iter(FIRST_WAVE)), "current_action": "static_master", "next_unit": next(iter(FIRST_WAVE)), "next_action": "static_master", "next_frame": 0, "static_status": {uid: ("V22_STATIC_REPAIR" if uid in FIRST_WAVE and FIRST_WAVE[uid][0] == "A" else "V22_STATIC_REBUILD" if uid in FIRST_WAVE and FIRST_WAVE[uid][0] == "B" else "V22_CONCEPT_REBUILD" if uid in FIRST_WAVE else "V21_STATIC_REFERENCE_ONLY") for uid in DISPLAY}, "action_status": {uid: "V21_ACTION_STOPPED" for uid in DISPLAY}, "formal_runtime_overwritten": False, "gameplay_changed": False}
    (REPORT / "production_state.json").write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"inventory={len(inventory_rows)} first_wave={len(FIRST_WAVE)} A={sum(r['classification']=='A' for r in class_rows)} B={sum(r['classification']=='B' for r in class_rows)} C={sum(r['classification']=='C' for r in class_rows)}")


if __name__ == "__main__":
    main()
