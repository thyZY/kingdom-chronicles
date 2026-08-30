"""Delete all "road": true fields from test_map_bonadesk_large_01.json tiles."""

import re

path = "data/maps/test_map_bonadesk_large_01.json"
with open(path, "r", encoding="utf-8") as f:
    content = f.read()

# Pattern: comma + newline + 2 tabs + 2 spaces + "road": true
pattern = r',\n\t\t  "road": true'
new_content, count = re.subn(pattern, "", content)

with open(path, "w", encoding="utf-8") as f:
    f.write(new_content)

print(f"Removed {count} road fields from {path}")
