from __future__ import annotations

import csv
import hashlib
import shutil
import sys
from datetime import datetime, timezone
from pathlib import Path


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: archive_formal_unit_assets.py <destination>")
        return 2
    source = Path(__file__).resolve().parents[1] / "assets" / "units"
    destination = Path(sys.argv[1]).resolve()
    if not source.is_dir():
        print(f"missing source: {source}")
        return 1
    if destination.exists() and any(destination.iterdir()):
        print(f"destination must be new or empty: {destination}")
        return 1
    destination.mkdir(parents=True, exist_ok=True)
    rows: list[dict[str, str | int]] = []
    for source_path in sorted(path for path in source.rglob("*") if path.is_file()):
        relative = source_path.relative_to(source)
        target = destination / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source_path, target)
        rows.append({
            "relative_path": relative.as_posix(),
            "bytes": target.stat().st_size,
            "sha256": sha256(target),
        })
    manifest = destination / "sha256_manifest.csv"
    with manifest.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=["relative_path", "bytes", "sha256"])
        writer.writeheader()
        writer.writerows(rows)
    metadata = destination / "archive_metadata.txt"
    metadata.write_text(
        "source=" + str(source) + "\n"
        + "created_utc=" + datetime.now(timezone.utc).isoformat() + "\n"
        + "file_count=" + str(len(rows)) + "\n"
        + "copy_mode=recursive_copy_preserving_metadata\n",
        encoding="utf-8",
    )
    print(f"ARCHIVE_OK destination={destination} files={len(rows)} manifest={manifest}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
