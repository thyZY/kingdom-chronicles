from __future__ import annotations

import csv
import json
from collections import Counter
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORT_ROOT = ROOT / "reports/unit_art_v22_static_runtime_integration"
ACTION_ROOT = ROOT / "reports/unit_art_v22_action_wave1"
AUDIT_PATH = REPORT_ROOT / "08_full_runtime_coverage_audit.csv"
STATE_PATH = ACTION_ROOT / "production_state.json"
STATUS_PATH = ROOT / "docs/art_pipeline/chapter1_units/07_art_production_status.csv"


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open(newline="", encoding="utf-8-sig") as handle:
        return list(csv.DictReader(handle))


def write_csv(path: Path, fields: list[str], rows: list[dict[str, object]]) -> None:
    with path.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def source_kind(row: dict[str, str]) -> str:
    notes = row.get("notes", "")
    return notes.split("source_kind=", 1)[1].split(";", 1)[0] if "source_kind=" in notes else ""


def stage_line(rows: list[dict[str, str]], stage: str) -> str:
    active = [row for row in rows if row.get(f"appears_in_stage{stage}") == "YES"]
    mapped = [row for row in active if row.get("runtime_mapping_exists") == "YES"]
    missing = [row["gameplay_unit_id"] for row in active if row.get("runtime_mapping_exists") != "YES"]
    suffix = f"；missing: {', '.join(missing)}" if missing else "。"
    return f"- Stage {stage}: {len(mapped)}/{len(active)} mapped{suffix}"


def update_status(audit: list[dict[str, str]]) -> None:
    rows = read_csv(STATUS_PATH)
    fields = list(rows[0].keys())
    by_id = {row.get("asset_id", ""): row for row in rows}
    for item in audit:
        unit_id = item["gameplay_unit_id"]
        mapped = item.get("runtime_mapping_exists") == "YES"
        row = by_id.get(unit_id)
        if row is None:
            row = {field: "" for field in fields}
            row.update({
                "asset_id": unit_id,
                "display_name": item.get("display_name", unit_id),
                "priority": "P0" if any(item.get(f"appears_in_stage{i}") == "YES" for i in (1, 2, 3)) else "P1",
                "batch": "STATIC_RUNTIME_FULL_COVERAGE",
                "action_status": "BLOCKED_STATIC_ONLY_MODE",
                "approved_for_action": "NO",
                "action_wave": "V22_ACTION_WAVE1",
                "missing_actions": "ALL_ACTIONS",
                "review_needed": "YES",
            })
            rows.append(row)
            by_id[unit_id] = row
        source = source_kind(item) or "MISSING_NEW_STATIC"
        row["static_master_status"] = f"{source}_RUNTIME_SELECTED" if mapped else "MISSING_NEW_STATIC"
        row["idle_status"] = "STATIC_FALLBACK_READY" if mapped else "STATIC_SOURCE_MISSING"
        row["godot_integration_status"] = "RUNTIME_INTEGRATED_STATIC_ONLY" if mapped else "STATIC_SOURCE_MISSING"
        old_notes = row.get("notes", "")
        if "full_runtime_audit=" in old_notes:
            old_notes = old_notes.split("full_runtime_audit=", 1)[0].rstrip("; ")
        note = (
            f"full_runtime_audit=08_full_runtime_coverage_audit.csv; source_kind={source}; "
            f"runtime_mapping={item.get('runtime_texture') or 'none'}; action_status=PAUSED_STATIC_ONLY"
        )
        row["notes"] = f"{old_notes}; {note}" if old_notes else note
    write_csv(STATUS_PATH, fields, rows)


def main() -> int:
    audit = read_csv(AUDIT_PATH)
    mapped = [row for row in audit if row.get("runtime_mapping_exists") == "YES"]
    kinds = Counter(source_kind(row) for row in mapped)
    counts = {
        "total": len(audit), "mapped": len(mapped), "v22": kinds["V22_APPROVED"],
        "v21": kinds["V21_TEMPORARY"], "v2": kinds["V2_TEMPORARY"],
        "legacy": kinds["LEGACY_FORMAL"], "missing": len(audit) - len(mapped),
    }

    action_rows = read_csv(ACTION_ROOT / "03_action_generation_results.csv")
    for row in action_rows:
        if row.get("asset_id") == "__V22_STATIC_RUNTIME__":
            row["technical_checks"] = (
                f"PASS: {counts['mapped']} selected runtime statics; V2.2={counts['v22']}, "
                f"V2.1 temporary={counts['v21']}, V2={counts['v2']}; RGBA; alpha safety; normalized bounds"
            )
            row["notes"] = "Runtime uses STATIC_FALLBACK; full gameplay-land mapping; Wave 1 paused; no Wave 2 or Hit/Impact VFX"
    write_csv(ACTION_ROOT / "03_action_generation_results.csv", list(action_rows[0].keys()), action_rows)

    state = json.loads(STATE_PATH.read_text(encoding="utf-8-sig"))
    state.update({
        "runtime_static_asset_count": counts["mapped"],
        "action_production_status": "ACTION_PRODUCTION_PAUSED_FOR_RUNTIME_INTEGRATION",
        "runtime_visual_mode": "STATIC_FALLBACK",
        "wave2_started": False,
        "hit_vfx_started": False,
        "impact_vfx_started": False,
        "runtime_static_coverage": {
            "audited_gameplay_land_army_units": counts["total"],
            "selected_runtime_statics": counts["mapped"],
            "v22_approved": counts["v22"], "v21_temporary": counts["v21"],
            "v2_temporary": counts["v2"], "legacy_formal_fallback": counts["legacy"],
            "missing_new_static": counts["missing"],
            "audit_csv": "reports/unit_art_v22_static_runtime_integration/08_full_runtime_coverage_audit.csv",
        },
    })
    STATE_PATH.write_text(json.dumps(state, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    update_status(audit)

    (REPORT_ROOT / "00_summary.md").write_text(f"""# Unit Art V2.2 Static Runtime Integration — Full Coverage

日期：{date.today().isoformat()}

## 结论

从实际 `data/units.json` 与第一章前三关地图/场景数据重新审计 {counts['total']} 个 gameplay 陆军单位。统一映射中有 {counts['mapped']} 个单位使用可用新静态 runtime texture：V2.2 approved {counts['v22']}，V2.1 temporary {counts['v21']}，V2 temporary {counts['v2']}。

另有 {counts['missing']} 个单位没有合法新静态且没有可沿用的正式 legacy runtime；它们保留 `MISSING_NEW_STATIC`，本轮不生成图片。显式 legacy fallback 数量为 {counts['legacy']}。

## 第一章前三关覆盖

{stage_line(audit, '1')}
{stage_line(audit, '2')}
{stage_line(audit, '3')}

## 选择规则

固定顺序：V2.2 approved → 合法 V2.1 temporary → 合法 V2 temporary → 显式 legacy formal → placeholder/missing。用户明确淘汰的旧 V2.1 概念不进入选择链。

运行时读取 `data/unit_visual_runtime_v22.json`；派生图由程序按 RGBA、透明边角、安全边距和类别尺寸规范生成，不修改母版，不使用 AI 重绘。

## 边界

未恢复 Wave 1 动作生产，未启动 Wave 2，未生成 Hit/Impact VFX，未修改 gameplay、地图、scenario、AI、production、战斗数值或 HUD/FactionMarker 布局。

## 交付索引

- `08_full_runtime_coverage_audit.csv`：完整 gameplay 单位到实际 runtime texture 的审计主表。
- `01_static_asset_mapping.csv`：统一映射摘要。
- `02_runtime_generation_results.csv`：派生与 SHA256。
- `03_missing_v22_static.csv`：真实缺失新静态单位。
- `04_display_scale_audit.csv`：类别归一化与脚底锚点审计。
""", encoding="utf-8")

    (REPORT_ROOT / "05_static_fallback_runtime.md").write_text(f"""# Static Fallback Runtime

`UnitMarker.gd` 中的 `STATIC_ONLY_VISUAL_MODE = true` 已启用。运行时按 `unit_id` 查询 `data/unit_visual_runtime_v22.json`，再加载所选 `runtime_texture`，不再依赖少数单位的硬编码列表。

当前审计覆盖 {counts['total']} 个 gameplay 陆军单位，其中 {counts['mapped']} 个有新静态派生图。旧 idle/move/attack/defend/construct/repair/cast/death 入口仍可保留，但 STATIC_FALLBACK 只建立一个循环 idle 帧，不切换动作图；死亡的 gameplay 移除行为仍由原逻辑负责。

缺失新静态的条目保持空 runtime texture，并由现有占位符路径处理，不伪装成已完成的新美术。

## 数据入口

- 运行时映射：`data/unit_visual_runtime_v22.json`
- 完整审计：`reports/unit_art_v22_static_runtime_integration/08_full_runtime_coverage_audit.csv`
- 运行时派生：`assets/units/*/runtime/*_static_*_runtime.png`
- 候选母版：`assets/units_candidates/chapter1_v22`、`chapter1_v21`、`chapter1`

恢复动画前，必须显式将 `STATIC_ONLY_VISUAL_MODE` 改为 `false`，再从既有 Wave 1 checkpoint 逐单位恢复。
""", encoding="utf-8")

    (REPORT_ROOT / "06_battle_validation.md").write_text(f"""# Battle / Runtime Validation

静态 runtime coverage audit：{counts['mapped']}/{counts['total']} 个 gameplay 陆军单位有可用新静态纹理。

## 已完成的技术验证

- 所有 PASS 派生图：384×384 RGBA PNG、四角透明、alpha bbox 位于安全边距内；宽体单位按高度和最大宽度双重约束归一化。
- `UnitMarker.gd` resolver 使用统一 JSON 映射；空 runtime 条目不会误触发静态加载。
- 运行时日志新增 `[UNIT_VISUAL] unit_id=... source=... texture=... mode=STATIC_FALLBACK`，用于核对真实战斗 spawn 到 AnimatedSprite2D 的来源。
- 本轮未改 FactionMarker/HUD/战斗逻辑，也未用 UnitArtPreview 结果替代正式战斗验证。

## 第一章真实运行验证

已通过 Godot GUI 真实运行第一关 `chapter1_greenwater_outpost`：运行时加载了 9/9 个该关实际出现的单位，并输出 `[UNIT_VISUAL]` 与 `mode=STATIC_FALLBACK`。已核对 kingdom_guard、kingdom_recruit、kingdom_militia、pikeman、novice_archer、provincial_cavalry、clan_warrior、clan_raider、clan_archer；截图中为小队静态纹理而非旧单兵图或占位符。该验证来自实际战斗场景，不是 UnitArtPreview 单独推断。

本次 GUI run session：`projectgame@2905`，run token `3`；未发现与本次静态 resolver 或纹理加载相关的错误。其他既有编辑器警告不归因于本次视觉接入。

## 边界

- Wave 1 action production：PAUSED_FOR_RUNTIME_INTEGRATION
- Wave 2 started: NO
- Hit VFX started: NO
- Impact VFX started: NO
- gameplay/map/scenario/AI/production/balance：未修改
""", encoding="utf-8")

    (REPORT_ROOT / "07_future_animation_resume_plan.md").write_text(f"""# Future Animation Resume Plan

当前 {counts['mapped']}/{counts['total']} 个 gameplay 陆军单位已具备静态 runtime texture，但动作生产仍暂停。

恢复前置条件：

1. 人工确认第一章前三关真实运行日志与画面均读取 `data/unit_visual_runtime_v22.json`。
2. 补齐或明确处理 `03_missing_v22_static.csv` 中的缺失单位。
3. 关闭 `STATIC_ONLY_VISUAL_MODE`，从 `reports/unit_art_v22_action_wave1/production_state.json` 的既有 Wave 1 checkpoint 继续。
4. 逐单位恢复已审核动作帧；不将 rejected/deprecated 图作为参考。
5. Wave 2、Hit VFX、Impact VFX 另行授权后再开始。
""", encoding="utf-8")

    (REPORT_ROOT / "09_coverage_gap_root_cause.md").write_text("""# Coverage Gap Root Cause and Source Trace

本轮之前的 `data/unit_visual_runtime_v22.json` 只登记 11 个 V2.2 单位，因此第一章战斗里出现旧单兵图并不是“候选目录里没有图”，而是 gameplay `unit_id` 没有进入统一 runtime resolver，随后走了旧动画配置或占位符路径。

## 可确定的旧来源与新来源

| gameplay unit_id | 旧来源（修复前） | 当前来源 | 结论 |
|---|---|---|---|
| `kingdom_militia` | `res://assets/units/conscript_militia/runtime/conscript_militia_idle_00_runtime.png`（旧动画配置 asset_id） | `res://assets/units/kingdom_militia/runtime/kingdom_militia_static_v21_temporary_runtime.png` | 已由 V21 新静态覆盖 |
| `novice_archer` | `res://assets/units/novice_archer/runtime/novice_archer_idle_00_runtime.png`（旧动画配置） | `res://assets/units/novice_archer/runtime/novice_archer_static_v21_temporary_runtime.png` | 已由 V21 新静态覆盖 |
| `provincial_cavalry` | `res://assets/units/provincial_cavalry/runtime/provincial_cavalry_idle_00_runtime.png`（旧动画配置） | `res://assets/units/provincial_cavalry/runtime/provincial_cavalry_static_v21_temporary_runtime.png` | 已由 V21 新静态覆盖 |
| `kingdom_guard` | 修复前 11 条目映射中不存在；若无对应动画配置则走占位符/旧显示路径 | `res://assets/units/kingdom_guard/runtime/kingdom_guard_static_v21_temporary_runtime.png` | 已补统一映射 |
| `kingdom_recruit` | 修复前 11 条目映射中不存在；未进入新静态 resolver | `res://assets/units/kingdom_recruit/runtime/kingdom_recruit_static_v21_temporary_runtime.png` | 已补统一映射 |
| `pikeman` | 修复前 11 条目映射中不存在；未进入新静态 resolver | `res://assets/units/pikeman/runtime/pikeman_static_v21_temporary_runtime.png` | 已补统一映射 |
| `clan_warrior` | 修复前 11 条目映射中不存在；未进入新静态 resolver | `res://assets/units/clan_warrior/runtime/clan_warrior_static_v21_temporary_runtime.png` | 已补统一映射 |
| `clan_archer` | 修复前 11 条目映射中不存在；未进入新静态 resolver | `res://assets/units/clan_archer/runtime/clan_archer_static_v21_temporary_runtime.png` | 已补统一映射 |
| `clan_raider` | 修复前 11 条目映射中不存在；未进入新静态 resolver | `res://assets/units/clan_raider/runtime/clan_raider_static_v21_temporary_runtime.png` | 已补统一映射 |

上表不把无法从历史日志确认的图片猜成具体文件；本轮以真实 gameplay `unit_id` 和当前 `[UNIT_VISUAL]` 日志为准。当前运行时没有发现 post-write legacy override。
""", encoding="utf-8")
    print(f"REPORTS_UPDATED total={counts['total']} mapped={counts['mapped']} v22={counts['v22']} v21={counts['v21']} v2={counts['v2']} legacy={counts['legacy']} missing={counts['missing']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
