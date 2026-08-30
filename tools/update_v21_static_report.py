from __future__ import annotations

import csv
import json
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
CANDIDATE_ROOT = ROOT / "assets" / "units_candidates" / "chapter1_v21"
REPORT_ROOT = ROOT / "reports" / "unit_art_v21"


def checks(path: Path) -> tuple[bool, str]:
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


def main() -> None:
    ids = []
    with (REPORT_ROOT / "01_unit_id_audit.csv").open(encoding="utf-8-sig", newline="") as f:
        ids = [row["asset_id"] for row in csv.DictReader(f)]

    rows = []
    state_path = REPORT_ROOT / "production_state.json"
    state = json.loads(state_path.read_text(encoding="utf-8"))
    for uid in ids:
        directory = CANDIDATE_ROOT / uid / "master"
        raw = directory / f"{uid}_static_master_v21_candidate_v01.png"
        normalized = directory / f"{uid}_static_master_v21.png"
        if raw.exists():
            raw_ok, raw_detail = checks(raw)
            rows.append({"asset_id": uid, "attempt": "v01", "filename": str(raw.relative_to(ROOT)).replace("\\", "/"), "status": "AUTO_REJECTED" if not raw_ok else "V21_STATIC_CANDIDATE", "technical_checks": raw_detail, "visual_checks": "REVIEW_REQUIRED", "notes": "原始生成候选；保留，不覆盖"})
        if normalized.exists():
            ok, detail = checks(normalized)
            idle = CANDIDATE_ROOT / uid / "idle" / f"{uid}_idle_00.png"
            if ok and not idle.exists():
                idle.write_bytes(normalized.read_bytes())
            rows.append({"asset_id": uid, "attempt": "v21", "filename": str(normalized.relative_to(ROOT)).replace("\\", "/"), "status": "V21_STATIC_CANDIDATE" if ok else "STATIC_NEEDS_HUMAN_REVIEW", "technical_checks": detail, "visual_checks": "REVIEW_REQUIRED", "notes": "Static Master 通过自动技术检查；动作可基于此 reference 继续，最终仍需人工审核"})
            state["static_status"][uid] = "V21_STATIC_CANDIDATE" if ok else "STATIC_NEEDS_HUMAN_REVIEW"
    with (REPORT_ROOT / "02_static_results.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["asset_id", "attempt", "filename", "status", "technical_checks", "visual_checks", "notes"])
        writer.writeheader()
        writer.writerows(rows)
    ready = [uid for uid, status in state["static_status"].items() if status == "V21_STATIC_CANDIDATE"]
    pending = [uid for uid, status in state["static_status"].items() if status == "QUEUED"]
    state["last_success_file"] = rows[-1]["filename"] if rows else state["last_success_file"]
    state["next_unit"] = pending[0] if pending else ""
    state["next_action"] = "static_master" if pending else "action_generation"
    state["current_unit"] = state["next_unit"]
    state["current_action"] = state["next_action"]
    state_path.write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"static_rows={len(rows)} ready={len(ready)} pending={len(pending)}")


if __name__ == "__main__":
    main()
