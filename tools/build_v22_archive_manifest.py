"""Hash source assets against the copied V2.2 pre-repair archive."""

from __future__ import annotations

import csv
import hashlib
from datetime import datetime
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = Path(r"D:\projectGame_art_archive\unit_art_v22_static_repair_start_20260829_102500")
REPORT = ROOT / "reports" / "unit_art_v22_static_repair" / "01_legacy_archive_manifest.csv"
SOURCES = [
    ("formal_units", ROOT / "assets" / "units"),
    ("chapter1_candidates_v20", ROOT / "assets" / "units_candidates" / "chapter1"),
    ("chapter1_candidates_v21", ROOT / "assets" / "units_candidates" / "chapter1_v21"),
]


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> None:
    timestamp = datetime.now().astimezone().isoformat(timespec="seconds")
    rows = []
    for category, source_root in SOURCES:
        archive_root = ARCHIVE / category
        for source in source_root.rglob("*"):
            if not source.is_file():
                continue
            relative = source.relative_to(source_root)
            archived = archive_root / relative
            rows.append({
                "source_path": str(source),
                "archive_path": str(archived),
                "file_size": str(source.stat().st_size),
                "sha256": sha256(source),
                "category": category,
                "timestamp": timestamp,
                "archive_exists": str(archived.exists()).upper(),
                "archive_sha256": sha256(archived) if archived.exists() else "",
                "hash_match": str(archived.exists() and sha256(source) == sha256(archived)).upper(),
            })
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    with REPORT.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    print(f"archive_rows={len(rows)} hash_pass={sum(row['hash_match'] == 'TRUE' for row in rows)} hash_fail={sum(row['hash_match'] != 'TRUE' for row in rows)}")


if __name__ == "__main__":
    main()
