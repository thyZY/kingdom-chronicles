# 王国战记 / Kingdom Chronicles

[English](README.md) | **简体中文**

> 一款基于 **Godot 4** 与 **GDScript** 独立开发的原创六边格回合制策略游戏。

## 快速体验

🎮 [下载 Windows Demo v0.11](https://github.com/thyZY/kingdom-chronicles/releases/download/v0.11.0-demo/Kingdom_Chronicles_Demo_v0.11_Windows.zip)

📦 [查看 Demo v0.11 Release](https://github.com/thyZY/kingdom-chronicles/releases/tag/v0.11.0-demo)

历史版本：

- [Demo v0.1.0](https://github.com/thyZY/kingdom-chronicles/releases/tag/v0.1.0-demo)

## 项目简介

《王国战记》是一款以原创架空世界为背景的六边格回合制策略游戏。

玩家需要在不同战役地图中调遣部队、配置将领、经营城市与行省，并围绕不同战略目标完成关卡。当前 v0.11 Demo 已包含第一章核心战役内容，并进一步完善了章节剧情演出、战役地图、关卡解锁与星级展示、战斗系统、城市与行省经营、将领系统及战役进度保存。

## 游戏截图

### 主界面
![主界面](screenshots/01_main_menu.png)

### 战役章节
![战役章节](screenshots/02_campaign.png)

### 六边格战斗
![战斗界面](screenshots/03_battle.png)

### 城市系统
![城市系统](screenshots/04_city.png)

### 将领系统
![将领系统](screenshots/05_general.png)

## 核心系统

- 六边格地图、单位移动与攻击
- 步兵、骑兵、弓兵、工程师等不同兵种
- 战争迷雾与地图探索
- 玩家 / 友军 AI / 敌军 AI 多阵营战斗
- 战斗预览、伤害与反击计算
- 城市建设与部队生产
- 行省建筑与资源收益
- 金币、铁、马匹、科技等资源管理
- 住房与军队规模限制
- 将领编队、技能与能力加成
- 战役章节、关卡目标与星级评价
- JSON 本地存档与战役进度持久化
- 多场景 BGM 与音量控制

## 技术栈

- **Engine:** Godot 4
- **Language:** GDScript
- **Data:** JSON
- **Version Control:** Git / GitHub
- **Target Platform:** Windows

## 工程实践

### 六边格战场
实现六边格地图上的单位选择、移动范围计算、攻击目标判断与战斗交互，并处理河流、渡口等特殊地形规则。

### 战争迷雾
实现未探索、已探索与当前可见三种地图状态，并针对较大规模六边格地图进行绘制与刷新性能优化。

### 多阵营 AI
同一战场中支持玩家、友军 AI 与敌军 AI 共存，不同阵营拥有独立的单位、城市与行动逻辑。

### GUI 输入与交互
处理地图拖拽、单位点击、HUD、弹窗与按钮之间的输入竞争，避免 UI 点击穿透、误触以及多层 Modal 同时关闭等问题。

### 游戏系统联动
将战斗、城市、行省、资源、住房、部队生产、将领和关卡目标连接到同一套战役流程中，而不是作为彼此独立的功能模块。

### 存档系统
基于 Godot `user://` 与 JSON 保存章节解锁、历史最高星级和游戏设置，使 Demo 在重新启动后能够继续读取本地进度。

## 项目结构

```text
kingdom-chronicles/
├─ addons/          # Godot 插件
├─ assets/          # 游戏美术资源
├─ bgm/             # 正式 BGM
├─ data/            # 游戏配置与数据
├─ scenes/          # Godot 场景
├─ scripts/         # GDScript 核心逻辑
├─ tools/           # 开发辅助工具
├─ screenshots/     # GitHub 展示截图
├─ project.godot
├─ README.md
└─ README.zh-CN.md
```

## 运行项目

推荐使用 **Godot 4.6** 或兼容的 Godot 4.x 版本。

1. 克隆本仓库。
2. 使用 Godot 打开 `project.godot`。
3. 运行项目。

如果只希望试玩游戏，可直接使用页面顶部的 Windows Demo 下载链接，无需安装 Godot。

## AI 辅助开发说明

本项目在开发过程中使用生成式 AI 作为辅助工具，主要用于：

- GDScript 实现与代码审计
- Bug 定位与测试方案设计
- 部分角色、场景与 UI 美术素材生成
- 部分背景音乐生成
- 策划文档与需求整理

原创世界观、核心玩法、关卡设计、数值取舍、功能验收、素材筛选以及最终内容选择由开发者完成。

AI 产出的代码与素材均经过人工测试、筛选和修改后再集成到项目中。

## 项目状态

当前状态：**Playable Demo / 持续开发中**

当前公开版本：**v0.11**

已完成第一章核心 Demo，后续计划继续扩展：

- 新的战役章节
- 更多国家与势力
- 更多将领与兵种
- 更完整的城市经营系统
- 长期战略玩法

## 作者

**独立开发：thyZY**

---

本仓库作为《王国战记》的公开作品集版本持续维护。
