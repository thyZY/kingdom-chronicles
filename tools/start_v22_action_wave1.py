"""Initialize V2.2 Action Wave 1 from approved V2.2 static masters only."""

from __future__ import annotations

import csv
import json
import shutil
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
V22 = ROOT / "assets" / "units_candidates" / "chapter1_v22"
REPORT = ROOT / "reports" / "unit_art_v22_action_wave1"
LEDGER = ROOT / "docs" / "art_pipeline" / "chapter1_units" / "07_art_production_status.csv"

REQUESTED = [
    ("kingdom_guard", "王国护卫", "kingdom_guard", "未通过 V2.2 approved gate，保留 V2.1 reference-only"),
    ("kingdom_engineer", "王国工程师", "engineer", "真实 ID 为 engineer"),
    ("clan_engineer", "氏族工程师", "clan_engineer", "art-only provisional；无 gameplay unit_id"),
    ("provincial_cavalry", "行省骑兵", "provincial_cavalry", "未通过 V2.2 approved gate，保留 V2.1 reference-only"),
    ("rainforest_frontier", "雨林边境军", "rainforest_frontier", ""),
    ("slave_warrior", "奴隶勇士", "slave_warrior", ""),
    ("undead_warrior", "亡灵勇士", "undead_warrior", ""),
    ("badger_rider", "獾骑兵", "badger_cavalry", "真实 ID 为 badger_cavalry"),
    ("javelin_hunter", "飞矛猎手", "javelin_hunter", "真实显示名为标枪猎手"),
    ("kingdom_scout", "王国斥候", "kingdom_scout", ""),
    ("kingdom_ranger", "王国游骑兵", "kingdom_ranger", ""),
    ("clan_scout", "氏族斥候", "clan_scout", ""),
    ("clan_ranger", "氏族游骑兵", "clan_ranger", ""),
]
APPROVED = {"engineer", "clan_engineer", "rainforest_frontier", "slave_warrior", "undead_warrior", "badger_cavalry", "javelin_hunter", "kingdom_scout", "kingdom_ranger", "clan_scout", "clan_ranger"}


def matrix_for(uid: str) -> dict[str, int]:
    result = {"static": 1, "idle": 1, "move": 8, "melee_attack": 0, "ranged_attack": 0, "defend": 6, "death": 4, "construct": 0, "repair": 0}
    if uid in {"engineer", "clan_engineer"}:
        result["construct"] = 8; result["repair"] = 8
    elif uid == "rainforest_frontier":
        result["melee_attack"] = 8; result["ranged_attack"] = 8
    else:
        result["melee_attack"] = 8
    return result


def main() -> None:
    REPORT.mkdir(parents=True, exist_ok=True)
    v22_state_path = ROOT / "reports" / "unit_art_v22_static_repair" / "production_state.json"
    state = json.loads(v22_state_path.read_text(encoding="utf-8"))
    scope_rows = []
    action_rows = []
    approved_units = []
    for requested_id, display, uid, note in REQUESTED:
        master = V22 / uid / "master" / f"{uid}_static_master_v22.png"
        approved = uid in APPROVED and master.exists() and state.get("static_status", {}).get(uid) == "V22_STATIC_READY_FOR_HUMAN_REVIEW"
        reason = "V22_STATIC_APPROVED_FOR_ACTION" if approved else note or "静态母版未达到 V22_STATIC_APPROVED_FOR_ACTION"
        scope_rows.append({"requested_id": requested_id, "display_name": display, "asset_id": uid, "static_approval_status": "V22_STATIC_APPROVED_FOR_ACTION" if approved else state.get("static_status", {}).get(uid, "MISSING"), "eligible": "YES" if approved else "NO", "static_reference_path": str(master.relative_to(ROOT)).replace("\\", "/"), "mapping_note": note, "skip_reason": "" if approved else reason})
        if not approved:
            continue
        approved_units.append(uid)
        for subdir in ["idle", "move", "attack", "defend", "death", "special", "reports"]:
            (V22 / uid / subdir).mkdir(parents=True, exist_ok=True)
        idle = V22 / uid / "idle" / f"{uid}_idle_00.png"
        shutil.copy2(master, idle)
        matrix = matrix_for(uid)
        action_rows.append({"asset_id": uid, "display_name": display, **matrix, "total_frames": str(sum(matrix.values())), "status": "QUEUED"})
        state["static_status"][uid] = "V22_STATIC_APPROVED_FOR_ACTION"
        state.setdefault("action_status", {})[uid] = "V22_ACTION_WAVE1_IN_PROGRESS"

    with (REPORT / "00_scope.md").open("w", encoding="utf-8") as f:
        f.write("# V2.2 Action Wave 1 Scope\n\nOnly V2.2 approved static masters are legal action references. V2.1 and older assets remain legacy/reference-only. This wave excludes hit, impact VFX, navy and all unapproved static units.\n\nEligible units: " + ", ".join(approved_units) + ".\n")
    with (REPORT / "01_unit_action_scope.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(scope_rows[0])); writer.writeheader(); writer.writerows(scope_rows)
    with (REPORT / "02_action_matrix.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(action_rows[0])); writer.writeheader(); writer.writerows(action_rows)
    with (REPORT / "03_action_generation_results.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["asset_id", "action", "frame", "filename", "status", "technical_checks", "reference_path", "notes"]); writer.writeheader()
    (REPORT / "04_failed_frames.md").write_text("# Failed Frames\n\n尚未有失败帧。缺失动作保持队列状态，不用静态图伪装。\n", encoding="utf-8")
    (REPORT / "05_partial_units.md").write_text("# Partial Units\n\nWave 1 已初始化，动作候选尚未全部生成。\n", encoding="utf-8")
    (REPORT / "06_review_queue.md").write_text("# Wave 1 Review Queue\n\n人工审核顺序：人数/性别 → 武器/坐骑 → 纹章克制 → 动作连续性 → Alpha/边缘 → 主体高度。动作候选全部保持 candidate，不写 FINAL/DONE。\n", encoding="utf-8")
    total = sum(int(r["total_frames"]) for r in action_rows)
    (REPORT / "07_generation_summary.md").write_text(f"# Generation Summary\n\n- Eligible approved units: {len(approved_units)}\n- Skipped requested units: {len(REQUESTED)-len(approved_units)}\n- Planned frames including static/idle: {total}\n- Hit / impact VFX: excluded\n- Formal runtime overwritten: no\n- Gameplay changed: no\n", encoding="utf-8")
    state["current_wave"] = "V22_ACTION_WAVE1_IN_PROGRESS"
    state["current_unit"] = approved_units[0] if approved_units else ""
    state["current_action"] = "move"
    state["next_unit"] = approved_units[0] if approved_units else ""
    state["next_action"] = "move"
    state["next_frame"] = 0
    state["completed_frames"] = 0
    state["action_wave"] = "V22_ACTION_WAVE1"
    state["formal_runtime_overwritten"] = False
    state["gameplay_changed"] = False
    v22_state_path.write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    rows = list(csv.DictReader(LEDGER.open(encoding="utf-8-sig", newline="")))
    fields = list(rows[0])
    for extra in ["action_status", "approved_for_action", "action_wave", "missing_actions", "review_needed"]:
        if extra not in fields:
            fields.append(extra)
    for row in rows:
        uid = row.get("asset_id", "")
        match = next((x for x in REQUESTED if x[2] == uid), None)
        if not match:
            continue
        approved = uid in approved_units
        row["action_status"] = "V22_ACTION_WAVE1_IN_PROGRESS" if approved else "SKIPPED_STATIC_NOT_APPROVED"
        row["approved_for_action"] = "YES" if approved else "NO"
        row["action_wave"] = "V22_ACTION_WAVE1"
        row["missing_actions"] = "move,attack,defend,death,special" if approved else "ALL_ACTIONS"
        row["review_needed"] = "YES"
        if approved:
            row["static_master_status"] = "V22_STATIC_APPROVED_FOR_ACTION"
    existing = {r.get("asset_id") for r in rows}
    for requested_id, display, uid, note in REQUESTED:
        if uid in existing:
            continue
        approved = uid in approved_units
        base = {field: "" for field in fields}
        base.update({"asset_id": uid, "display_name": f"{display} / {uid}", "priority": "P0", "batch": "V22_ACTION_WAVE1", "static_master_status": "V22_STATIC_APPROVED_FOR_ACTION" if approved else "V21_STATIC_REFERENCE_ONLY", "action_status": "V22_ACTION_WAVE1_IN_PROGRESS" if approved else "SKIPPED_STATIC_NOT_APPROVED", "approved_for_action": "YES" if approved else "NO", "action_wave": "V22_ACTION_WAVE1", "missing_actions": "move,attack,defend,death,special" if approved else "ALL_ACTIONS", "review_needed": "YES", "notes": note or "V2.2 action wave 1 candidate-only"})
        rows.append(base)
    with LEDGER.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields); writer.writeheader(); writer.writerows(rows)
    print(f"eligible={len(approved_units)} skipped={len(REQUESTED)-len(approved_units)} planned_frames={total}")


if __name__ == "__main__":
    main()
