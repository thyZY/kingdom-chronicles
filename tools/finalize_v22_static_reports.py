"""Run technical QA/height audit for V2.2 and update the art production ledger."""

from __future__ import annotations

import csv
import json
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
V22 = ROOT / "assets" / "units_candidates" / "chapter1_v22"
REPORT = ROOT / "reports" / "unit_art_v22_static_repair"
FIRST_WAVE = ["rainforest_frontier", "engineer", "clan_engineer", "slave_warrior", "undead_warrior", "badger_cavalry", "javelin_hunter", "kingdom_scout", "kingdom_ranger", "clan_scout", "clan_ranger"]


def category(uid: str) -> str:
    if uid in {"badger_cavalry", "kingdom_ranger", "clan_ranger"}:
        return "cavalry"
    if uid in {"kingdom_scout", "clan_scout"}:
        return "scout"
    if uid in {"engineer", "clan_engineer"}:
        return "light"
    if uid == "undead_warrior":
        return "monster"
    return "infantry"


def check(path: Path) -> tuple[bool, str, tuple[int, int, int, int] | None]:
    try:
        with Image.open(path) as image:
            rgba = image.convert("RGBA")
            alpha = rgba.getchannel("A")
            bbox = alpha.getbbox()
            corners = [alpha.getpixel(p) for p in [(0, 0), (1253, 0), (0, 1253), (1253, 1253)]]
            ok = rgba.size == (1254, 1254) and image.mode == "RGBA" and alpha.getextrema() == (0, 255) and corners == [0, 0, 0, 0] and bbox is not None and bbox[0] >= 50 and bbox[1] >= 50 and bbox[2] <= 1204 and bbox[3] <= 1204
            return ok, "PASS_1254_RGBA_ALPHA_CORNERS_MARGIN" if ok else f"FAIL:{rgba.size}:{image.mode}:{alpha.getextrema()}:{bbox}:{corners}", bbox
    except Exception as exc:
        return False, f"FAIL_READ:{exc}", None


def main() -> None:
    inventory = {r["asset_id"]: r for r in csv.DictReader((REPORT / "02_static_audit_inventory.csv").open(encoding="utf-8-sig", newline=""))}
    classifications = {r["asset_id"]: r for r in csv.DictReader((REPORT / "04_classification_table.csv").open(encoding="utf-8-sig", newline=""))}
    result_rows = []
    height_rows = []
    state = json.loads((REPORT / "production_state.json").read_text(encoding="utf-8"))
    for uid in FIRST_WAVE:
        master = V22 / uid / "master" / f"{uid}_static_master_v22.png"
        ok, detail, bbox = check(master)
        retry = 2 if (V22 / uid / "master" / f"{uid}_static_master_v22_candidate_v03.png").exists() else 1 if (V22 / uid / "master" / f"{uid}_static_master_v22_candidate_v02.png").exists() else 0
        classification = classifications[uid]["classification"]
        mode = classifications[uid]["repair_mode"]
        remaining = "技术通过；需人工确认概念、性别构成、纹章克制、缩小可读性" if ok else detail
        result_rows.append({"asset_id": uid, "old_classification": classification, "repair_mode": mode, "old_candidate_path": inventory[uid]["candidate_path"], "new_candidate_path": str(master.relative_to(ROOT)).replace("\\", "/"), "qa_pass": "YES_TECHNICAL_CANDIDATE" if ok else "NO", "retry_count": str(retry), "remaining_issues": remaining, "notes": "V2.2 静态候选；不生成动作、不覆盖正式 runtime"})
        state["static_status"][uid] = "V22_STATIC_READY_FOR_HUMAN_REVIEW" if ok else "V22_NEEDS_HUMAN_REVIEW"
        if bbox:
            x0, y0, x1, y1 = bbox
            height_rows.append({"asset_id": uid, "display_name": inventory[uid]["display_name"], "classification": classification, "category": category(uid), "bbox_x": str(x0), "bbox_y": str(y0), "bbox_width": str(x1 - x0), "bbox_height": str(y1 - y0), "height_ratio": f"{(y1-y0)/1254:.4f}", "width_ratio": f"{(x1-x0)/1254:.4f}", "suggested_display_group": category(uid), "technical_status": "PASS" if ok else "REVIEW"})

    with (REPORT / "06_static_repair_results.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(result_rows[0])); writer.writeheader(); writer.writerows(result_rows)
    with (REPORT / "07_height_audit.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(height_rows[0])); writer.writeheader(); writer.writerows(height_rows)

    state["current_wave"] = "V22_STATIC_REPAIR_FIRST_WAVE_COMPLETE"
    state["current_unit"] = ""
    state["current_action"] = "WAITING_HUMAN_STATIC_REVIEW"
    state["next_unit"] = ""
    state["next_action"] = "WAITING_HUMAN_STATIC_REVIEW"
    state["next_frame"] = 0
    state["action_status"] = {uid: "V21_ACTION_STOPPED" for uid in state["action_status"]}
    (REPORT / "production_state.json").write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    ledger = ROOT / "docs" / "art_pipeline" / "chapter1_units" / "07_art_production_status.csv"
    rows = list(csv.DictReader(ledger.open(encoding="utf-8-sig", newline="")))
    first_map = {uid: classifications[uid] for uid in FIRST_WAVE}
    scoped = set(inventory)
    for row in rows:
        uid = row.get("asset_id", "")
        if uid not in scoped:
            continue
        prior_note = row.get("notes", "")
        if uid in first_map:
            row["static_master_status"] = "V22_STATIC_READY_FOR_HUMAN_REVIEW" if state["static_status"][uid] == "V22_STATIC_READY_FOR_HUMAN_REVIEW" else "V22_NEEDS_HUMAN_REVIEW"
            row["notes"] = prior_note + ("；" if prior_note else "") + f"v22_repair_mode={first_map[uid]['repair_mode']}；v21_action_state=V21_ACTION_STOPPED；candidate_only=true"
        else:
            row["static_master_status"] = "V21_STATIC_REFERENCE_ONLY"
            row["notes"] = prior_note + ("；" if prior_note else "") + "v21_action_state=V21_ACTION_STOPPED；v22_static_repair=待后续波次"
        for field in ["idle_status", "move_status", "attack_status", "defend_status", "hit_status", "death_status", "special_action_status", "effect_status"]:
            row[field] = "V21_ACTION_STOPPED"
    with ledger.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys()); writer.writeheader(); writer.writerows(rows)
    print(f"v22_static_results={len(result_rows)} qa_pass={sum(r['qa_pass'].startswith('YES') for r in result_rows)} height_rows={len(height_rows)} ledger_rows={len(rows)}")


if __name__ == "__main__":
    main()
