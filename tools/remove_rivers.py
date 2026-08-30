"""Delete all river edges from test_map_bonadesk_large_01.json."""

import json

path = "data/maps/test_map_bonadesk_large_01.json"
with open(path, "r", encoding="utf-8") as f:
    data = json.load(f)

before = len(data.get("edges", []))
data["edges"] = [e for e in data.get("edges", []) if e.get("type") != "river"]
after = len(data["edges"])

with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)

print(f"removed river edges: {before - after}")
