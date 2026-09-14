# Kingdom Chronicles / 王国战记

**English** | [简体中文](README.zh-CN.md)

> An original hex-based turn-based strategy game independently developed with **Godot 4** and **GDScript**.

## Quick Play

🎮 [Download Windows Demo v0.11](https://github.com/thyZY/kingdom-chronicles/releases/download/v0.11.0-demo/Kingdom_Chronicles_Demo_v0.11_Windows.zip)

📦 [View Demo v0.11 Release](https://github.com/thyZY/kingdom-chronicles/releases/tag/v0.11.0-demo)

Previous release:

- [Demo v0.1.0](https://github.com/thyZY/kingdom-chronicles/releases/tag/v0.1.0-demo)

## Overview

**Kingdom Chronicles** is a hex-based turn-based strategy game set in an original fictional world.

Players command troops across campaign maps, assign generals, manage cities and provinces, and complete scenario-specific strategic objectives. The current v0.11 demo includes the core systems of Chapter 1, an updated campaign map, chapter intro presentation, scenario unlocking and star-rating flow, combat, city and province management, general systems, and persistent campaign progress.

## Screenshots

### Main Menu
![Main Menu](screenshots/01_main_menu.png)

### Campaign Map
![Campaign Map](screenshots/02_campaign.png)

### Hex-based Battle
![Battle](screenshots/03_battle.png)

### City System
![City System](screenshots/04_city.png)

### General System
![General System](screenshots/05_general.png)

## Core Features

- Hex-grid movement and combat
- Multiple unit types, including infantry, cavalry, archers, and engineers
- Fog of war and map exploration
- Player, friendly AI, and enemy AI factions on the same battlefield
- Combat preview, damage calculation, and counterattack handling
- City construction and unit production
- Province buildings and resource income
- Gold, iron, horses, technology, and other resource systems
- Housing and army-size constraints
- General assignment, skills, and stat bonuses
- Campaign chapters, scenario objectives, and star-based ratings
- Local JSON save data and persistent campaign progress
- Multi-scene BGM and volume control

## Tech Stack

- **Engine:** Godot 4
- **Language:** GDScript
- **Data:** JSON
- **Version Control:** Git / GitHub
- **Target Platform:** Windows

## Technical Highlights

### Hex-grid Battlefield
Implemented unit selection, movement-range calculation, attack-target validation, and combat interaction on a hex grid, including special terrain rules for rivers and crossings.

### Fog of War
Implemented three visibility states—unexplored, explored, and currently visible—and optimized rendering and refresh behavior for larger hex maps.

### Multi-faction AI
Supports the player, friendly AI, and enemy AI on the same battlefield, with independent units, cities, and action logic for different factions.

### GUI Input and Interaction
Handles input competition between map dragging, unit selection, HUD elements, dialogs, and buttons, reducing click-through, accidental selection, and multi-layer modal conflicts.

### Interconnected Game Systems
Connects combat, cities, provinces, resources, housing, unit production, generals, and scenario objectives into a shared campaign flow rather than treating them as isolated features.

### Save System
Uses Godot `user://` and JSON to store chapter unlocks, best star ratings, and game settings so local progress can persist between sessions.

## Project Structure

```text
kingdom-chronicles/
├─ addons/          # Godot plugins
├─ assets/          # Game art assets
├─ bgm/             # Game BGM
├─ data/            # Game configuration and data
├─ scenes/          # Godot scenes
├─ scripts/         # Core GDScript logic
├─ tools/           # Development utilities
├─ screenshots/     # GitHub showcase images
├─ project.godot
├─ README.md
└─ README.zh-CN.md
```

## Running the Project

Godot **4.6** or a compatible Godot 4.x version is recommended.

1. Clone this repository.
2. Open `project.godot` with Godot.
3. Run the project.

If you only want to play the game, use the Windows Demo link at the top of this page—Godot is not required.

## AI-assisted Development

Generative AI was used as an auxiliary development tool for:

- GDScript implementation and code review
- Bug diagnosis and test-plan design
- Generation of some character, scene, and UI art assets
- Generation of some background music
- Planning documents and requirement organization

The original world setting, core gameplay, scenario design, balancing decisions, feature acceptance, asset selection, and final content decisions were made by the developer.

AI-generated code and assets were tested, reviewed, selected, and modified before being integrated into the project.

## Project Status

Current status: **Playable Demo / In Active Development**

Current release: **v0.11**

The core demo for the first campaign chapter is complete. Planned future work includes:

- New campaign chapters
- More kingdoms and factions
- More generals and unit types
- A more complete city-management system
- Deeper long-term strategy gameplay

## Author

**Independent Developer: thyZY**

---

This repository is maintained as a portfolio version of the project.
