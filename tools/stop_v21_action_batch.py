"""Freeze the interrupted V2.1 action queue without deleting any candidates."""

from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REPORT_ROOT = ROOT / "reports" / "unit_art_v21"


def main() -> None:
    path = REPORT_ROOT / "production_state.json"
    state = json.loads(path.read_text(encoding="utf-8"))
    state["current_wave"] = "V21_ACTION_STOPPED"
    state["current_action"] = "STOPPED_BEFORE_V22_STATIC_REPAIR"
    state["next_action"] = "V22_STATIC_REPAIR"
    state["next_frame"] = 0
    state["formal_runtime_overwritten"] = False
    state["gameplay_changed"] = False
    state["static_status"] = {uid: "V21_STATIC_REFERENCE_ONLY" for uid in state.get("static_status", {})}
    state["action_status"] = {uid: "V21_ACTION_STOPPED" for uid in state.get("action_status", {})}
    path.write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("V21_ACTION_STOPPED")


if __name__ == "__main__":
    main()
