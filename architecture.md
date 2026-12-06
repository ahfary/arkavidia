# Arkavidia — Codebase & Asset Architecture

> Godot 4.7 (4.7.2-stable) pixel-art narrative & action-adventure project (`project.godot` -> `config/name="arkavidia"`).

---

## 1. Engine & Project Configuration

Defined in [project.godot](project.godot):

| Setting | Value | Notes |
| --- | --- | --- |
| Main Scene | `res://node_2d.tscn` (`uid://b3o1ievatt6ks`) | Kos Bedroom (`node_2d.gd`), acting as hub and Prolog entry point |
| Base Viewport | `640 x 320` | Low-res pixel art base resolution |
| Window Stretch | `canvas_items` / `expand` / `integer` scale | Sharp integer pixel scaling across display sizes |
| Texture Filter | `default_texture_filter=0` | Nearest-neighbor filtering (no bilinear blur) |
| Default Theme | `res://cozy_theme.tres` | Pixel UI styling paired with `Silkscreen` fonts |
| Input Map | Defined in `project.godot` | Movement, `interact` (`[E]`), `skill_2` (`[Q]` / `[K]`), `restart` (`[F5]`), `ui_*` |

---

## 2. High-Level Directory Layout

```text
arkavidia/
├── project.godot              # Engine config, autoloads, viewport, input actions, theme
├── cozy_theme.tres            # Global pixel-art UI theme
├── icon.svg                   # Project icon
├── Director.tscn / director.gd# Cutscene/transition autoload (camera, fades, time-travel FX)
├── node_2d.tscn / node_2d.gd  # Kos Bedroom scene & controller (main hub)
├── character_body_2d.gd       # Player CharacterBody2D controller (movement, outfits, animations)
├── architecture.md            # This document
├── GAME_SPEC.md / DECISIONS.md / storyline.txt / storyline_production_spec.md
├── autoload/                  # Global game singletons
├── core/                      # Reusable gameplay modules, SpriteFrames, Resources, NPCs, enemies
├── levels/                    # Stage scenes organized by chapter (stage_1 .. stage_5)
├── ui/                        # DialogueBox & QuestHUD scenes/scripts
├── data/                      # JSON dialogues, .tres quests & skills, CSV translations
├── assets/                    # Audio, backgrounds, fonts, shaders, character/prop sprites, UI 9-patches
├── tests/                     # Headless integration & unit test suite
└── tools/bg_remake/           # External asset-generation scripts (.gdignore'd by Godot)
```

---

## 3. Autoload Singletons Architecture

All singletons are registered in [project.godot](project.godot) and form the global runtime backbone:

```mermaid
flowchart LR
    subgraph Autoloads["Global Autoloads"]
        GS["GameState (autoload/game_state.gd)"]
        DIR["Director (Director.tscn / director.gd)"]
        QM["QuestManager (autoload/quest_manager.gd)"]
        DM["DialogueManager (autoload/dialogue_manager.gd)"]
        SM["SkillManager (autoload/skill_manager.gd)"]
        TM["TimeManager (autoload/time_manager.gd)"]
        AM["AudioManager (autoload/audio_manager.gd)"]
        DT["DevTools (autoload/dev_tools.gd)"]
    end

    SC["Active Level Scene (StageArea / node_2d)"]
    PL["Player (character_body_2d.gd)"]
    UI_D["DialogueBox (ui/dialogue_box/)"]
    UI_Q["QuestHUD (ui/hud/quest_hud.gd)"]

    SC <--> GS
    SC --> DIR
    SC <--> QM
    SC --> DM
    DM --> UI_D
    DM --> QM
    DM --> DIR
    QM --> UI_Q
    PL <--> GS
    PL --> SM
    SM --> TM
    DT --> GS
    DT --> QM
    DT --> SM
    DT --> DIR
```

| Autoload | Source | Responsibilities |
| --- | --- | --- |
| `Director` | [Director.tscn](Director.tscn) / [director.gd](director.gd) | Screen fade transitions, `play_timeskip_and_change_room()`, `change_room_time_travel()`, `play_time_travel_surge()` shader surge, location banners, letterbox cutscenes, clamped camera tweens/shake, actor emotes |
| `GameState` | [autoload/game_state.gd](autoload/game_state.gd) | Inventory management, persistent story flags, `OutfitState` (`CASUAL` / `FORMAL`), skill unlock tracking, `is_input_locked()`, localization CSV bootstrap, `start_stage_1()` through `start_stage_5()` chapter setup factories |
| `TimeManager` | [autoload/time_manager.gd](autoload/time_manager.gd) | `world_time_scale` simulation dilation, dark-blue Slow-Mo `CanvasLayer` tint overlay, `get_world_delta()`, `get_quest_timer_delta()` |
| `QuestManager` | [autoload/quest_manager.gd](autoload/quest_manager.gd) | Loads all `res://data/quests/*.tres` (`QuestData`, `QuestObjective`, `QuestProgress`), tracks objectives (`COLLECT_ITEM`, `REACH_LOCATION`, `INTERACT_OBJECT`, `TALK_TO_NPC`), timed quests, NPC markers, `get_catalog_ids()` |
| `SkillManager` | [autoload/skill_manager.gd](autoload/skill_manager.gd) | Loads `res://data/skills/*.tres` (`dash.tres`, `hyper_focus.tres`), manages duration & cooldown timers, activates `skill_2` (`[Q]` / `[K]`) |
| `DialogueManager` | [autoload/dialogue_manager.gd](autoload/dialogue_manager.gd) | Loads `res://data/dialogue/*.json`, drives [ui/dialogue_box/dialogue_box.tscn](ui/dialogue_box/dialogue_box.tscn), dispatches dialogue events (`emote`, `camera_shake`, `start_quest`), exposes `validate_all_dialogues()` |
| `AudioManager` | [autoload/audio_manager.gd](autoload/audio_manager.gd) | Streams looping BGM playlist (`bgm_daily_01.wav`, `bgm_daily_02.wav`) via `BgmPlayer` with volume & track-change signals |
| `DevTools` | [autoload/dev_tools.gd](autoload/dev_tools.gd) | Debug overlay toggled via `[P]`: Stage Selector (`STAGE_PRESETS`), Quest Selector (`QuestManager.get_catalog_ids()`), and Skill unlock toggles (`run`, `dash`, `hyper_focus`) |

---

## 4. Core Systems (`core/` & Root Actors)

### 4.1 Player Controller & SpriteFrames
- **Script:** [character_body_2d.gd](character_body_2d.gd) — handles horizontal/top-down movement within level bounds, outfit synchronization (`CASUAL` vs `FORMAL`), animation selection, and skill/input locking via `GameState.is_input_locked()`.
- **Player SpriteFrames (`core/player/`):**
  - `player_sprite_frames.tres`
  - `protagonist_interview_frames.tres`
  - `protagonist_extra_frames.tres`
  - `protagonist_casual_extra_frames.tres`

### 4.2 Level Base (`core/levels/`)
- [core/levels/stage_area.gd](core/levels/stage_area.gd) (`class_name StageArea`): shared base script for playable rooms handling spawn marker lookup, fade-in transitions, location banner display, and `[F5]` / `restart` chapter routing.

### 4.3 Interaction Framework (`core/interaction/`)
- [core/interaction/interactable.gd](core/interaction/interactable.gd) (`Interactable`): `Area2D` base class rendering contextual prompt badges (`assets/ui/interaction_badge_9patch.png`, `assets/ui/keycap_e.png`).
- [core/interaction/player_interactor.gd](core/interaction/player_interactor.gd): attached to the player to detect overlapping `Interactable` targets and trigger interaction on `[E]`.
- [core/interaction/room_exit_door.gd](core/interaction/room_exit_door.gd) (`RoomExitDoor`): locked/unlocked door transitions across scenes and conditional dialogue locks.
- [core/interaction/edge_portal.gd](core/interaction/edge_portal.gd): edge-of-map walkable room transitions.
- [core/interaction/bed_interactable.gd](core/interaction/bed_interactable.gd): bedroom rest/sleep interaction.
- [core/interaction/wardrobe_interactable.gd](core/interaction/wardrobe_interactable.gd): toggles protagonist outfit (`CASUAL` / `FORMAL`).
- [core/interaction/ground_item.tscn](core/interaction/ground_item.tscn) / [ground_item.gd](core/interaction/ground_item.gd): collectible world pickups feeding `QuestManager` (`COLLECT_ITEM`).
- [core/interaction/trash_pile.tscn](core/interaction/trash_pile.tscn) / [trash_pile.gd](core/interaction/trash_pile.gd): interactive cleanable clutter prop (`side_bersihin_sampah.tres`) using `assets/sprites/props/prop_room_objects_sheet.png`.

### 4.4 Enemies & Vision (`core/enemies/`)
- [core/enemies/enemy_thug.tscn](core/enemies/enemy_thug.tscn) / [enemy_thug.gd](core/enemies/enemy_thug.gd) (`EnemyThug`): multi-state alley enemy AI (`patrol`, `notice`, `chase`, `charge`, `attack`, `search`), 2 HP, dash combat interaction, fallback sprite `assets/sprites/characters/npc_thug_fallback.png`.
- [core/enemies/vision_cone.gd](core/enemies/vision_cone.gd) (`VisionCone`): raycast-occluded line-of-sight detection cone for alley stealth/chase encounters.

### 4.5 NPCs & Shared SpriteFrames (`core/npc/`)
- [core/npc/passing_npc.tscn](core/npc/passing_npc.tscn) / [passing_npc.gd](core/npc/passing_npc.gd): ambient background pedestrian spawner/mover for street and office crowds.
- **NPC & Entity SpriteFrames (`core/npc/`):**
  - `boss_sprite_frames.tres`, `boss_preman_sprite_frames.tres`
  - `butterfly_sprite_frames.tres`
  - `copet_sprite_frames.tres`
  - `ibu_kos_sprite_frames.tres`
  - `korban_sprite_frames.tres`
  - `laura_sprite_frames.tres`
  - `office_npc_frames.tres`
  - `thug_1_sprite_frames.tres`, `thug_2_sprite_frames.tres`, `thug_3_sprite_frames.tres`

### 4.6 Quest & Skill Data Models (`core/quests/`, `core/skills/`)
- `core/quests/`: `quest_data.gd` (`QuestData`), `quest_objective.gd` (`QuestObjective`), `quest_progress.gd` (`QuestProgress`).
- `core/skills/`: `skill_data.gd` (`SkillData`).

---

## 5. UI Layer (`ui/`)

- **Dialogue System:** [ui/dialogue_box/dialogue_box.tscn](ui/dialogue_box/dialogue_box.tscn) / [dialogue_box.gd](ui/dialogue_box/dialogue_box.gd)
  - Typewriter text reveal, choice buttons (`choice_button_normal_9patch.png`, `choice_button_active_9patch.png`), `next_id` branching/chaining, speaker portrait frames (`portrait_frame_9patch.png`), and animated continue indicator (`continue_arrow_spritesheet.png`).
- **Quest & Hints HUD:** [ui/hud/quest_hud.tscn](ui/hud/quest_hud.tscn) / [quest_hud.gd](ui/hud/quest_hud.gd)
  - Displays active quest titles, objective counters, timed quest countdowns, and control hints (`controls_hint_bar_9patch.png`, `callout_tag_9patch.png`).

---

## 6. Scene Map & Chapter Progression (`levels/` & `node_2d`)

The narrative spans a Prolog (original rejection & first time-travel rewind) followed by five playable stages across 9 distinct playable `.tscn` scenes:

```mermaid
flowchart TD
    BED["Kos Bedroom (node_2d.tscn)<br/>Prolog, Stage 1-2/4/6, Stage 2-3/5, Stage 3-1, Stage 4-2 loops, Stage 5-2 rest"]
    STR["Wide Street 1920px (street_scene.tscn)<br/>Prolog CV check, Stage 1 chases, Stage 2-1 scream, Stage 3-5 sunset, Stage 4-2 loops, Stage 5-3 rush"]
    PRK["City Park (park_scene.tscn)<br/>Prolog butterfly, Stage 1-1/3/5 chases, Stage 4-1 Laura invite"]
    OFC_W["Prolog Workspace (office_workspace_scene.tscn)<br/>Prolog past CV delivery"]
    OFC_B["Boss Office (office_boss_scene.tscn)<br/>Prolog rejection & past redemption"]
    ALY["Night Alley (stage2_alley_scene.tscn)<br/>Stage 2 stealth/dash rescue of Laura"]
    S3["Stage 3 Office (stage3_office_scene.tscn)<br/>Multitasking loops, Hyper-Focus unlock, right-side Boss"]
    S5["Stage 5 Office (stage5_storm_scene.tscn)<br/>Biggest Storm +2 escalation, LauraSoulEntity triage, BS-5 Boss"]
    CAF["Cafe (stage4_cafe_scene.tscn)<br/>Stage 4-3 Imperfect Date & Stage 5-4 AngelButterfly Finale"]

    BED <--> STR
    STR <--> PRK
    STR --> OFC_B
    PRK -->|Prolog Past Rewind| OFC_W
    OFC_W --> OFC_B
    STR <--> ALY
    STR --> S3
    S3 -->|Stage 3-5 sunset| STR
    S3 --> S5
    S5 -->|Stage 5-2 go home| BED
    STR -->|Stage 4-3 / Stage 5-3 PintuKafe| CAF
```

### Level-by-Level Breakdown

| Scene File | Script | Stages & Role | Key Mechanics & Special Nodes |
| --- | --- | --- | --- |
| [node_2d.tscn](node_2d.tscn) | [node_2d.gd](node_2d.gd) | **Kos Bedroom**: Prolog, Stages 1-2/1-4/1-6, 2-3/2-5, 3-1, Stage 4-2 prep loops, Stage 5-2 tired rest | Wardrobe outfit switch, collectible props (`prop_cv_paper.tres`, `prop_house_key.tres`), `BedInteractable`, Laura text interrupt ending Stage 5-2 rest |
| [levels/stage_1/street_scene.tscn](levels/stage_1/street_scene.tscn) | [street_scene.gd](levels/stage_1/street_scene.gd) | **Wide Street (1920px)**: Prolog, Stages 1, 2-1, 3-5, 4-2, 5-3 | Ambient `PassingNpc` traffic, Night Minimarket stops, Stage 3-5 sunset bridge to Park, Stage 4-2 time-travel prep/puddle loops, Stage 5-3 rush to `PintuKafe` with two-beat hesitation before entering |
| [levels/stage_1/park_scene.tscn](levels/stage_1/park_scene.tscn) | [park_scene.gd](levels/stage_1/park_scene.gd) | **Park**: Prolog butterfly cutscene, Stage 1-1/1-3/1-5, Stage 4-1 | Prolog white butterfly dialogue (guarded by `not is_stage5`), Stage 1 payday & pickpocket chases, Stage 4-1 Laura cafe invitation |
| [levels/stage_1/office_workspace_scene.tscn](levels/stage_1/office_workspace_scene.tscn) | [office_workspace_scene.gd](levels/stage_1/office_workspace_scene.gd) | **Workspace**: Prolog past timeline | Early-timeline CV delivery leading into Boss Office redemption |
| [levels/stage_1/office_boss_scene.tscn](levels/stage_1/office_boss_scene.tscn) | [office_boss_scene.gd](levels/stage_1/office_boss_scene.gd) | **Boss Office**: Prolog ending | Initial interview rejection and post-rewind acceptance |
| [levels/stage_2/stage2_alley_scene.tscn](levels/stage_2/stage2_alley_scene.tscn) | [stage2_alley_scene.gd](levels/stage_2/stage2_alley_scene.gd) | **Night Alley**: Stage 2 | `EnemyThug` encounters with `VisionCone` stealth, dash combat rescue of Laura |
| [levels/stage_3/stage3_office_scene.tscn](levels/stage_3/stage3_office_scene.tscn) | [stage3_office_scene.gd](levels/stage_3/stage3_office_scene.gd) | **Office**: Stage 3 | Escalating multitasking task loops, `Hyper-Focus` unlock, right-side Boss entrance |
| [levels/stage_5/stage5_storm_scene.tscn](levels/stage_5/stage5_storm_scene.gd) | [stage5_storm_scene.gd](levels/stage_5/stage5_storm_scene.gd) | **Office**: Stage 5-1 ("Biggest Storm") | Completing 1 task adds 2 (`+2` loop), gentle -> angry camera shakes + red `StressTintRect`, exhaustion pause, translucent blue `LauraSoulEntity` crossing out unnecessary tasks, calm phase, BS-5 right-side Boss praise |
| [levels/stage_4/stage4_cafe_scene.tscn](levels/stage_4/stage4_cafe_scene.tscn) | [stage4_cafe_scene.gd](levels/stage_4/stage4_cafe_scene.gd) | **Cafe**: Stage 4-3 Date & Stage 5-4 Finale | **Stage 4-3**: Raka & Laura's imperfect coffee/toast date (`prop_cafe_coffee.png`, `prop_cafe_toast.png`). **Stage 5-4**: Casual ending talk, slow upward camera lift, `AngelButterfly` sky/screen-fill, `Stage5EndOverlay/BlackoutRect`, and `EndPanel` |

---

## 7. Data Layer (`data/`)

### 7.1 Dialogues (`data/dialogue/`)
6 active JSON dialogue scripts consumed by `DialogueManager` (all validated by `DialogueManager.validate_all_dialogues()`):
- [data/dialogue/stage_1_prolog.json](data/dialogue/stage_1_prolog.json) — Prolog narration, bedroom/park/office lines, and `raka_door_locked`
- [data/dialogue/stage_1_copet.json](data/dialogue/stage_1_copet.json) — Stage 1 pickpocket & minimarket dialogues
- [data/dialogue/stage_2_laura.json](data/dialogue/stage_2_laura.json) — Stage 2 scream, alley rescue, and Laura conversations
- [data/dialogue/stage_3_office.json](data/dialogue/stage_3_office.json) — Stage 3 office coworkers, Boss, Hyper-Focus, and sunset walk dialogues
- [data/dialogue/stage_4_cafe.json](data/dialogue/stage_4_cafe.json) — Stage 4 park invite, bedroom/street prep-loop monologues, and imperfect cafe date
- [data/dialogue/stage_5_storm.json](data/dialogue/stage_5_storm.json) — Stage 5 storm overload, `LauraSoulEntity` triage conversation, BS-5 Boss praise, bedroom text alert, hesitation outside `PintuKafe`, and Stage 5-4 ending

### 7.2 Quests (`data/quests/`)
41 `.tres` (`QuestData`) resource definitions loaded at startup by `QuestManager`:
- **Misc / Side Quests (2 files):** `level_1_persiapan.tres`, `side_bersihin_sampah.tres`
- **Prolog (9 files):** `prolog_0_ganti_baju.tres`, `prolog_2_kembali_kos.tres`, `prolog_3_ambil_dokumen.tres`, `prolog_4_ke_kantor.tres`, `prolog_5_ke_taman.tres`, `prolog_6_pulang_kos.tres`, `prolog_7_tidur.tres`, `prolog_8_masa_lalu.tres`, `prolog_9_kantor_past.tres`
- **Stage 1 (6 files):** `stage1_1_pulang_kos.tres`, `stage1_2_uang_ilang.tres`, `stage1_3_kejar_copet_1.tres`, `stage1_4_rewind_lagi.tres`, `stage1_5_kejar_copet_2.tres`, `stage1_6_beli_makan.tres`
- **Stage 2 (5 files):** `stage2_1_periksa_suara.tres`, `stage2_2_hadapi_preman.tres`, `stage2_3_persiapan.tres`, `stage2_4_selamatkan_laura.tres`, `stage2_5_istirahat.tres`
- **Stage 3 (7 files):** `stage3_1_hari_kerja.tres`, `stage3_1b_ke_kantor.tres`, `stage3_2_cari_dokumen.tres`, `stage3_2a_tugas_sendiri.tres`, `stage3_4_multitasking.tres`, `stage3_4b_cukup.tres`, `stage3_5_ke_taman.tres`
- **Stage 4 (7 files):** `stage4_1_temui_laura.tres`, `stage4_2_persiapan_kencan.tres`, `stage4_2_c2_dompet.tres`, `stage4_2_c3_kunci.tres`, `stage4_2_c4_buru.tres`, `stage4_2b_ke_kafe.tres`, `stage4_3_kencan_awal.tres`
- **Stage 5 (5 files):** `stage5_1_badai_kantor.tres`, `stage5_1b_pilah_tugas.tres`, `stage5_2_istirahat_kos.tres`, `stage5_2b_ke_kafe.tres`, `stage5_3_datang_apa_adanya.tres`

### 7.3 Skills (`data/skills/`)
- `data/skills/dash.tres` (`SkillData`)
- `data/skills/hyper_focus.tres` (`SkillData`)

### 7.4 Localization (`data/translations/`)
- `translations.csv`, `translations.en.translation`, `translations.id.translation` (loaded/bootstrapped via `GameState`).

---

## 8. Asset Inventory & Naming Convention (`assets/`)

### Naming Convention
Assets follow explicit category prefixes with lowercase `snake_case`:
- `bgm_<context>_<nn>.wav` — looping background music tracks (`assets/audio/`)
- `bg_<location>[_<variant>].png` — scene background plates (`assets/backgrounds/`)
- `protagonist_<state>_spritesheet.png` — player character sprite sheets (`assets/sprites/characters/`)
- `npc_<role>[_<variant>].png` / `entity_<name>_spritesheet.png` — NPCs, enemies, and supernatural/story entities (`assets/sprites/characters/`)
- `prop_<name>.png` / `prop_<name>.tres` — interactive props, item textures, and `AtlasTexture` resources (`assets/sprites/props/`)
- `<element>_9patch.png` / `<element>_spritesheet.png` — HUD, dialogue panels, keycaps, and cursor frames (`assets/ui/`)

### Verified Active Asset Directory Map

| Directory | Files | Purpose |
| --- | --- | --- |
| `assets/audio/` | `bgm_daily_01.wav`, `bgm_daily_02.wav` | Daily looping BGM tracks streamed by `AudioManager` |
| `assets/backgrounds/` | `bg_cafe.png`, `bg_kamar_kos.png`, `bg_office_boss.png`, `bg_office_workspace_morning.png`, `bg_park_bench.png`, `bg_stage2_dark_alley.png`, `bg_street_wide.png` | Full-scene background artwork for cafe, bedroom, offices, park, dark alley, and 1920px street |
| `assets/fonts/` | `Silkscreen-Bold.ttf`, `Silkscreen-Regular.ttf` | Pixel UI typography |
| `assets/shaders/` | `time_travel_warp.gdshader` | Fullscreen time-rewind shader surge triggered by `Director` |
| `assets/sprites/characters/` | `entity_angel_butterfly_spritesheet.png`, `interact_spritesheet.png`, `npc_boss_preman.png`, `npc_boss_revised.png`, `npc_ibu_kos_idle_spritesheet.png`, `npc_office_coworkers_revised.png`, `npc_pickpocket_spritesheet.png`, `npc_street_pedestrians.png`, `npc_thug_1.png`, `npc_thug_2.png`, `npc_thug_3.png`, `npc_thug_fallback.png`, `protagonist_attack_spritesheet.png`, `protagonist_casual_attack_spritesheet.png`, `protagonist_casual_spritesheet.png`, `protagonist_extra_actions_spritesheet.png`, `protagonist_female_spritesheet.png`, `protagonist_interview_spritesheet.png` | All protagonist sheets, NPCs, thugs, coworkers, bosses, pickpocket, and `AngelButterfly` spritesheet |
| `assets/sprites/props/` | `amplop_coklat.png`, `prop_baseball_bat.tres`, `prop_cafe_coffee.png`, `prop_cafe_toast.png`, `prop_cafe_tray.png`, `prop_cv_paper.tres`, `prop_house_key.tres`, `prop_paper_bag.tres`, `prop_room_objects_sheet.png`, `prop_scene_objects_sheet.png` | World props, brown envelope sprite, cafe date items & tray, shared room & scene object atlases, CV, key, paper bag & bat `AtlasTexture` resources |
| `assets/ui/` | `callout_tag_9patch.png`, `choice_button_active_9patch.png`, `choice_button_normal_9patch.png`, `continue_arrow_spritesheet.png`, `controls_hint_bar_9patch.png`, `dialogue_panel_9patch.png`, `interaction_badge_9patch.png`, `keycap_e.png`, `portrait_frame_9patch.png` | 9-patch panels, buttons, `[E]` keycap icon, and dialogue advance arrow |

---

## 9. Testing, DevTools & Maintenance

### Automated Test Suite
- **Entry Scene & Script:** [tests/test_quest_system.tscn](tests/test_quest_system.tscn) / [tests/test_quest_system.gd](tests/test_quest_system.gd)
- **Headless Commands (Windows):**
  ```powershell
  # 1. Re-import resources after asset moves/renames
  Godot_v4.7.2-stable_win64.exe --headless --path . --import

  # 2. Run automated test suite
  Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/test_quest_system.tscn
  ```
- Covers `QuestManager` loading & objective progression, `TimeManager` slow-mo scaling, `SkillManager` activation & cooldowns, `GameState` stage transitions, `DialogueManager.validate_all_dialogues()`, enemy thug/stealth mechanics, and instantiation/animation checks across active playable scenes (including Stage 3 boss placement, Stage 4 loops, and Stage 5 storm & ending flows).

### In-Game QA Shortcuts (`DevTools`)
- Press **`[P]`** in-game to open the `DevTools` panel (`autoload/dev_tools.gd`) with instant warp presets (`STAGE_PRESETS`: `prolog_start` through `stage5_4`), quest catalog activation, and skill unlock toggles.
- Press **`[F5]`** (`restart` action) in any `StageArea` room to restart the active chapter cleanly.

### Recent Architecture Cleanup Summary
- Removed obsolete prototypes, unused NPC/zone helpers, unreferenced quests (`level_3_gang_sempit.tres`, `side_kopi_budi.tres`, `stage3_5_pulang_lelah.tres`), stale stage-end replay overlays (`Stage1EndOverlay`–`Stage4EndOverlay`, `LauraMemoryOverlay`, and `park_scene`'s old `Stage5EndOverlay`), unused sprites/backgrounds, and `assets/backgrounds_backup/`.
- Consolidated ambiguous asset filenames into the standard convention (`bgm_daily_01/02.wav`, `npc_thug_fallback.png`, `prop_room_objects_sheet.png`, `prop_cafe_coffee.png`, `prop_cafe_toast.png`, `prop_cv_paper.tres`, `prop_house_key.tres`) with updated `.tscn` / `.tres` / `.gd` references across the project.
