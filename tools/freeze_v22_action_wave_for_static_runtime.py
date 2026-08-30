from __future__ import annotations

import csv
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ACTION_ROOT = ROOT / "reports" / "unit_art_v22_action_wave1"
STATUS_CSV = ROOT / "docs" / "art_pipeline" / "chapter1_units" / "07_art_production_status.csv"
RUNTIME_REPORT = ROOT / "reports" / "unit_art_v22_static_runtime_integration"
V22_IDS = {
    "rainforest_frontier", "engineer", "clan_engineer", "slave_warrior", "undead_warrior",
    "badger_cavalry", "javelin_hunter", "kingdom_scout", "kingdom_ranger", "clan_scout", "clan_ranger",
}


def update_state() -> None:
    path = ACTION_ROOT / "production_state.json"
    state = json.loads(path.read_text(encoding="utf-8-sig"))
    state["action_production_status"] = "ACTION_PRODUCTION_PAUSED_FOR_RUNTIME_INTEGRATION"
    state["runtime_visual_mode"] = "STATIC_FALLBACK"
    state["runtime_static_asset_count"] = 11
    state["runtime_static_mapping"] = "data/unit_visual_runtime_v22.json"
    state["wave2_started"] = False
    state["hit_vfx_started"] = False
    state["impact_vfx_started"] = False
    state["formal_runtime_overwritten"] = False
    state["formal_runtime_static_derivatives_added"] = True
    state["gameplay_changed"] = False
    state["lane_a"]["status"] = "ACTION_PENDING"
    state["lane_a"]["static_status"] = "RUNTIME_INTEGRATED_STATIC_ONLY"
    state["lane_a"]["runtime_visual_mode"] = "STATIC_FALLBACK"
    state["lane_b"]["status"] = "ACTION_PRODUCTION_PAUSED_FOR_RUNTIME_INTEGRATION"
    state["lane_b"]["runtime_visual_mode"] = "STATIC_FALLBACK"
    state["runtime_integration_checkpoint"] = {
        "completed_action_frames_preserved": state.get("completed_frames", 0),
        "next_action_resume": "resume existing Wave 1 matrix after STATIC_ONLY_VISUAL_MODE=false",
        "action_frames_not_used_by_runtime": True,
    }
    path.write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def update_action_results() -> None:
    path = ACTION_ROOT / "03_action_generation_results.csv"
    with path.open("r", newline="", encoding="utf-8-sig") as handle:
        rows = list(csv.DictReader(handle))
    if not any(row.get("action") == "static_runtime_integration" for row in rows):
        rows.append({
            "asset_id": "__V22_STATIC_RUNTIME__",
            "action": "static_runtime_integration",
            "frame": "-",
            "filename": "assets/units/*/runtime/*_static_v22_runtime.png",
            "status": "INTEGRATED_STATIC_ONLY",
            "technical_checks": "PASS:11 current V2.2 masters; RGBA; alpha safety; category bbox normalization",
            "reference_path": "data/unit_visual_runtime_v22.json",
            "notes": "Runtime uses STATIC_FALLBACK; Wave 1 action generation paused; no Wave 2 or Hit/Impact VFX",
        })
    with path.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=["asset_id", "action", "frame", "filename", "status", "technical_checks", "reference_path", "notes"])
        writer.writeheader()
        writer.writerows(rows)


def update_production_status() -> None:
    with STATUS_CSV.open("r", newline="", encoding="utf-8-sig") as handle:
        rows = list(csv.DictReader(handle))
        fieldnames = list(rows[0].keys())
    for row in rows:
        if row.get("asset_id") not in V22_IDS:
            continue
        row["static_master_status"] = "RUNTIME_INTEGRATED_STATIC_ONLY"
        row["godot_integration_status"] = "RUNTIME_INTEGRATED_STATIC_ONLY"
        row["action_status"] = "ACTION_PENDING"
        row["approved_for_action"] = "YES"
        row["review_needed"] = "YES"
        row["notes"] = (row.get("notes", "").rstrip("；") + "；runtime_visual_mode=STATIC_FALLBACK；"
                        "static runtime derivative integrated；action frames preserved but ignored until animation resume")
    with STATUS_CSV.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def update_markdown() -> None:
    (ACTION_ROOT / "04_failed_frames.md").write_text(
        "# Failed Frames\n\n"
        "本轮未新增动作生成。现有历史 rejected 帧保持原状，不得作为 runtime 或后续动作参考。\n\n"
        "## Runtime integration QA\n\n"
        "- V2.2 current static masters: 11/11 integrated.\n"
        "- Runtime derivative QA: PASS（RGBA、透明边角、384×384、类别主体高度与脚底锚点）。\n"
        "- Wave 1 action generation: PAUSED_FOR_RUNTIME_INTEGRATION。\n"
        "- Existing partial action candidates remain candidates only and are not consumed by STATIC_FALLBACK。\n",
        encoding="utf-8",
    )
    (ACTION_ROOT / "06_review_queue.md").write_text(
        "# Wave 1 Review Queue\n\n"
        "当前运行时已冻结为 `STATIC_FALLBACK`，动作生产暂停；不启动 Wave 2，不生成 Hit/Impact VFX。\n\n"
        "## Runtime integration checkpoint\n\n"
        "- 11/11 current V2.2 static masters: `RUNTIME_INTEGRATED_STATIC_ONLY`。\n"
        "- 所有单位的 idle / move / attack / defend / death / special 入口保留，但当前只显示静态 runtime texture。\n"
        "- 工程师 construct/repair 逻辑入口保留；当前不切换内部动作帧。\n"
        "- 恢复动作前需显式将 `STATIC_ONLY_VISUAL_MODE` 改为 `false`，再读取既有 Wave 1 checkpoint。\n",
        encoding="utf-8",
    )
    (ACTION_ROOT / "07_generation_summary.md").write_text(
        "# Generation Summary\n\n"
        "- Current V2.2 static masters integrated: 11/11\n"
        "- Runtime visual mode: `STATIC_FALLBACK`\n"
        "- Runtime derivatives: 11 added under formal `assets/units/*/runtime/`; no existing file overwritten\n"
        "- Existing Wave 1 action candidates preserved but ignored by runtime\n"
        "- Wave 1 action generation: `ACTION_PRODUCTION_PAUSED_FOR_RUNTIME_INTEGRATION`\n"
        "- Wave 2 started: NO\n"
        "- Hit VFX started: NO\n"
        "- Impact VFX started: NO\n"
        "- Gameplay/map/AI/scenario/production/balance changes: none\n",
        encoding="utf-8",
    )


def main() -> int:
    update_state()
    update_action_results()
    update_production_status()
    update_markdown()
    print("V22_ACTION_STATE_FROZEN_FOR_STATIC_RUNTIME")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
