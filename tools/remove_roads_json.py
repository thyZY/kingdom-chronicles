import json
from pathlib import Path

path = Path("data/maps/test_map_bonadesk_large_01.json")
backup = Path("data/maps/test_map_bonadesk_large_01.before_remove_roads_manual.json")

backup.write_text(path.read_text(encoding="utf-8"), encoding="utf-8")

data = json.loads(path.read_text(encoding="utf-8"))

count = 0
for tile in data.get("tiles", []):
    if isinstance(tile, dict) and "road" in tile:
        tile.pop("road")
        count += 1

path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")

print(f"removed road fields: {count}")
