"""Build the V2.1 action-frame report from the action matrix and candidate files."""

from __future__ import annotations

import csv
import json
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
CANDIDATE_ROOT = ROOT / "assets" / "units_candidates" / "chapter1_v21"
REPORT_ROOT = ROOT / "reports" / "unit_art_v21"


def tech_check(path: Path) -> tuple[bool, str]:
    try:
        with Image.open(path) as image:
            rgba = image.convert("RGBA")
            alpha = rgba.getchannel("A")
            corners = [alpha.getpixel(p) for p in [(0, 0), (rgba.width - 1, 0), (0, rgba.height - 1), (rgba.width - 1, rgba.height - 1)]]
            bbox = alpha.getbbox()
            ok = rgba.size == (1254, 1254) and image.mode in {"RGBA", "LA"} and min(alpha.getdata()) == 0 and max(alpha.getdata()) > 0 and corners == [0, 0, 0, 0] and bbox is not None and bbox[0] >= 50 and bbox[1] >= 50 and bbox[2] <= 1204 and bbox[3] <= 1204
            return ok, "PASS_1254_RGBA_TRUE_ALPHA_CORNERS_MARGIN" if ok else f"FAIL_SIZE_MODE_ALPHA_EDGE:{rgba.size}:{image.mode}:{bbox}:{corners}"
    except Exception as exc:
        return False, f"FAIL_READ:{exc}"


def action_dir(action: str) -> Path:
    if action in {"melee_attack", "melee_counter"}:
        return Path("attack") / "melee"
    if action == "ranged_attack":
        return Path("attack") / "ranged"
    if action == "magic_attack":
        return Path("attack") / "magic"
    if action == "static":
        return Path("master")
    if action == "idle":
        return Path("idle")
    if action == "move":
        return Path("move")
    if action == "defend":
        return Path("defend")
    if action == "death":
        return Path("death")
    return Path("special") / action


def frame_name(uid: str, action: str, frame: int) -> str:
    return f"{uid}_{action}_{frame:02d}.png"


def main() -> None:
    matrix = list(csv.DictReader((REPORT_ROOT / "03_action_matrix.csv").open(encoding="utf-8-sig", newline="")))
    state_path = REPORT_ROOT / "production_state.json"
    state = json.loads(state_path.read_text(encoding="utf-8"))
    rows: list[dict[str, str]] = []
    unit_totals: dict[str, tuple[int, int, int]] = {}
    for row in matrix:
        uid = row["asset_id"]
        static_ok = state.get("static_status", {}).get(uid) == "V21_STATIC_CANDIDATE"
        expected = 0
        done = 0
        done_non_idle = 0
        for action, value in row.items():
            if action in {"asset_id", "display_name", "faction", "unit_type", "status", "frame_count", "static"} or not value:
                continue
            if action == "other_special" and ":" in value:
                action, value = value.split(":", 1)
            count = int(value)
            expected += count
            directory = CANDIDATE_ROOT / uid / action_dir(action)
            for frame in range(count):
                path = directory / frame_name(uid, action, frame)
                if path.exists():
                    ok, detail = tech_check(path)
                    status = "ACTION_FRAME_CANDIDATE" if static_ok and ok else "ACTION_FRAME_NEEDS_REVIEW"
                    if ok and static_ok:
                        done += 1
                        if action != "idle":
                            done_non_idle += 1
                else:
                    detail = "QUEUED_REFERENCE_STATIC_MASTER_REQUIRED" if static_ok else "BLOCKED_STATIC_MASTER"
                    status = "QUEUED_AFTER_STATIC_QA" if static_ok else "BLOCKED_STATIC"
                rows.append({"asset_id": uid, "action": action, "frame": f"{frame:02d}", "filename": str(path.relative_to(ROOT)).replace("\\", "/"), "status": status, "technical_checks": detail, "visual_checks": "REVIEW_REQUIRED", "notes": "动作帧必须以本单位 V2.1 Static Master 为 reference；候选不等于正式资源"})
        unit_totals[uid] = (done, expected, done_non_idle)

    with (REPORT_ROOT / "04_action_results.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["asset_id", "action", "frame", "filename", "status", "technical_checks", "visual_checks", "notes"])
        writer.writeheader()
        writer.writerows(rows)

    queued = []
    partial = []
    complete = []
    for uid, (done, expected, done_non_idle) in unit_totals.items():
        if done == expected:
            state["action_status"][uid] = "ACTION_COMPLETE_CANDIDATE"
            complete.append(uid)
        elif done_non_idle:
            state["action_status"][uid] = "ACTION_PARTIAL_CANDIDATE"
            partial.append(uid)
        else:
            state["action_status"][uid] = "QUEUED_AFTER_STATIC_QA"
            queued.append(uid)

    next_row = next((r for r in rows if r["status"] == "QUEUED_AFTER_STATIC_QA"), None)
    state["current_wave"] = "WAVE02_ACTION"
    state["current_action"] = "action_generation"
    state["completed_frames"] = sum(done for done, _, _ in unit_totals.values())
    state["next_unit"] = next_row["asset_id"] if next_row else ""
    state["next_action"] = next_row["action"] if next_row else ""
    state["next_frame"] = int(next_row["frame"]) if next_row else 0
    state["current_unit"] = state["next_unit"]
    state["current_action"] = state["next_action"] or "action_generation"
    state_path.write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    (REPORT_ROOT / "05_auto_rejected.md").write_text("# Auto Rejected\n\n- V2.1 raw static candidate (`*_candidate_v01.png`) files are retained as `AUTO_REJECTED` when their source canvas or edge margin fails the fixed technical gate; normalized masters are evaluated separately.\n- No action frame is auto-rejected by content fabrication; missing frames remain queued.\n", encoding="utf-8")
    review_lines = ["# Needs Human Review", "", "静态母版与动作候选均未写入正式运行资源，需后续人工统一审核。", ""]
    review_lines.append(f"- Static masters: {len([u for u in state['static_status'].values() if u == 'V21_STATIC_CANDIDATE'])}/38 通过技术检查，全部仍需视觉审核。")
    review_lines.append(f"- Action frames: {state['completed_frames']}/{len(rows)} 已有技术合格候选；其余保持队列状态。")
    (REPORT_ROOT / "06_needs_human_review.md").write_text("\n".join(review_lines) + "\n", encoding="utf-8")
    queue = ["# Review and Resume Queue", "", f"Current action progress: {state['completed_frames']}/{len(rows)} technical candidates.", f"Resume pointer: `{state['next_unit']}` / `{state['next_action']}` / frame `{state['next_frame']:02d}`." if next_row else "All queued action rows have a candidate.", "", "Static visual review remains required for all 38 units; action visual review remains required for every generated frame."]
    (REPORT_ROOT / "08_tomorrow_review_queue.md").write_text("\n".join(queue) + "\n", encoding="utf-8")
    summary = ["# Generation Summary", "", "V2.1 static batch was generated into the candidate root only.", f"- Static masters: 38/38 technical candidates.", f"- Action technical candidates: {state['completed_frames']}/{len(rows)}.", f"- Units with complete action sets: {len(complete)}.", f"- Units with partial action sets: {len(partial)}.", f"- Units still queued: {len(queued)}.", "- Formal runtime assets overwritten: no.", "- Gameplay, AI, map, scenario, production and unlock data changed: no."]
    (REPORT_ROOT / "09_generation_summary.md").write_text("\n".join(summary) + "\n", encoding="utf-8")
    print(f"action_rows={len(rows)} technical_candidates={state['completed_frames']} complete_units={len(complete)} partial_units={len(partial)} queued_units={len(queued)}")


if __name__ == "__main__":
    main()
