# GAME_SPEC.md — Project Brief for the Coding Agent

> Read this file fully before writing any code. It is the source of truth for
> the game's concept, art direction, systems, and conventions. If something is
> unclear or missing, ask or leave a `TODO(spec):` comment instead of inventing
> major design decisions.

---

## 1. Project Summary

- **Working title:** `TBD` (placeholder: "Second Chance"). Keep the title in one config constant.
- **Engine:** Godot 4.x (latest stable), **GDScript** only (no C#).
- **Genre:** Narrative-driven 2D game with puzzles/timed missions and light combat.
- **Perspective:** 2D top-down, **8-direction** movement.
- **Art style:** Cozy pixel art (warm lighting, lived-in environments, expressive portraits).
- **Game length:** 5 stages, multiple levels per stage (exact level count is flexible).
- **Gameplay mix:** ~50% conversation/story, ~35% puzzle/timed-objective missions, ~15% combat.
- **Text language:** All player-facing text is **Indonesian** (casual, natural tone). Code, comments, variable names, and docs are **English**.

### One-sentence pitch
A struggling young man is granted the power to rewind time to "fix" his life,
but every fix creates new problems, until he learns that failure is sometimes
necessary for growth.

---

## 2. Story Overview (Narrative Spine)

The story is split into **5 stages**. A *stage* is a narrative act; each stage
contains one or more *levels* (missions). Level count per stage is flexible.

| Stage | Name | Tone | Gameplay focus |
|---|---|---|---|
| 1 | Backstory + First Rewind | Grounded, cozy, small-scale | Tutorial, simple missions (find items, remember things, talk differently) |
| 2 | Perfect Results | Hopeful, satisfying | Easy-to-medium missions; MC achieves "perfect" outcomes; first skills unlocked |
| 3 | Things Get Complicated | Tense, escalating | Harder missions; combat, stopping disasters, rescuing people; unrealistic for a normal human |
| 4 | Overload | Stressed, desperate | Missions are deliberately overloaded so **at least one will fail**; MC may take extreme/ruthless shortcuts |
| 5 | The Park (Ending) | Quiet, reflective | No challenge; a single calm scene that delivers the theme |

### Stage 1 — Backstory
- MC lives a hard life: not tragic, but poor, with many problems piling up.
- MC wishes to go back and fix his life, believing that with present knowledge he can succeed.
- An angel-like entity asks: *"Are you sure going back will make everything better?"*
- MC answers confidently **yes**. The wish is granted.
- Opening mission example (see screenshot 1): "Level 1: Kunci yang Tertinggal" — he wakes up late for his first job interview and must grab his documents and motorbike key, then leave the room before time runs out.

### Stage 2 — Perfect Results
- Missions are easy: find objects, recall information, communicate differently.
- MC aims for a **perfect result** in every activity. It works, and he succeeds.
- Rewards: first skills (see §6).

### Stage 3 — Complications
- Because MC interfered so much, the future no longer matches what he remembers.
- New mistakes appear, so he rewinds more, and each rewind has **more and harder missions**: fighting enemies, preventing disasters, rescuing people (see screenshot 2: "Level 3: Gang Sempit Malam Hari — Selamatkan Pak Hendra").
- These tasks are not realistic for a normal person; this is intentional.

### Stage 4 — Overload
- Missions are intentionally too numerous/too hard, so something **must** fail.
- MC feels responsible for everything because he has the power.
- Failure happens no matter how many retries. MC sometimes takes extreme paths (e.g., being cruel to others to reach the goal).
- **Design intent:** the player has powerful skills by now but still cannot win everything. The failure should feel **bitter**.

### Stage 5 — Ending
- MC, exhausted, sits in a quiet park.
- A small child slips and scrapes their leg. MC sighs and prepares to rewind to warn the child.
- Before he can, the child gets up, doesn't cry, and warns their friends to be careful. One fall protects all the others.
- MC cancels the rewind. He sits still and realizes: **failure is sometimes necessary for growth.**
- Implementation note: show the rewind prompt/UI one last time. The ending must resolve whether or not the player presses it (e.g., a gentle refusal), so the player is guided to the intended realization without being punished.

---

## 3. Art Direction

Reference screenshots (concept mockups) show the target look:

- **Cozy pixel art**: warm, saturated-but-soft palette; lived-in clutter (cardboard boxes, clothes on the bed, laundry lines, potted plants, power lines).
- **Lighting:** strong mood lighting. Warm interior light in daytime scenes; dark blue night with rain, sodium street lamps, and car headlight cones at night.
- **Setting vibe:** modern Indonesian urban neighborhood (boarding house/"kos", narrow alleys, warung-style details, tiled roofs, overhead cables).
- **Characters:** pixel sprites for the world, **larger painted-pixel portraits** in the dialogue box with distinct emotions (worried, determined, etc.).
- **Effects:** skill VFX are readable and stylish: Hyper-Focus shows a blue aura with small clock particles; Dash shows a yellow speed trail.
- **Pixel rules:** no sub-pixel movement artifacts, nearest-neighbor filtering, integer scaling, no anti-aliased textures.

> The screenshots are **mood/layout references**, not final assets. Do not try to
> reproduce them pixel-for-pixel. Use placeholder art (colored rectangles / simple
> sprites) until real assets are provided, and keep asset paths easy to swap.

### Godot project settings for pixel art
- `rendering/textures/canvas_textures/default_texture_filter` = **Nearest**
- Stretch mode: `canvas_items` (or `viewport`), aspect `keep`, scale mode `integer`
- Base resolution: **480x270** (scales cleanly to 1920x1080). Adjust only if told to.
- Snap 2D transforms to pixel where needed.

---

## 4. Controls

| Action | Default input | Notes |
|---|---|---|
| Move (8-dir) | WASD / Arrow keys / Left stick | Use `Input.get_vector`, normalize diagonals |
| Interact | `E` | Context prompt shown near objects, e.g. "[E] Buka Pintu" |
| Choice shortcuts | `1`, `2`, `3` | Objective/action choices shown in HUD |
| Advance / skip dialogue | `Space` (also Enter / click) | Hint shown: "Tekan [Space] untuk Skip" |
| Skill 1 (Dash) | `Shift` (or `J`) | Once unlocked |
| Skill 2 (Slow-Mo) | `Q` (or `K`) | Once unlocked |
| Pause | `Esc` | |
| Restart level | `R` (or HUD button top-right) | Restart icon shown in top-right of HUD |

Define everything in the **Input Map** with named actions (`move_left`, `move_right`,
`move_up`, `move_down`, `interact`, `confirm`, `skip_dialogue`, `choice_1..3`,
`skill_1..5`, `pause`, `restart`). Never hardcode keys in scripts. Support
keyboard + gamepad from the start.

---

## 5. Core Systems (what to build)

Build these as small, decoupled systems. Prefer **autoloads** for global services
and **signals** for communication.

### 5.1 Player Controller
- `CharacterBody2D`, 8-direction movement via `Input.get_vector(...)`.
- Smooth acceleration/friction, tunable via exported variables.
- 8-direction facing/animation selection (idle + walk for each direction; can start with 4 and mirror).
- Movement locked while dialogue is active.

### 5.2 Interaction System
- `Interactable` component (Area2D + script) with: `display_name`, `prompt_text`, `interact()`, optional `required_state`.
- Nearest-interactable highlighting, floating label above object (e.g., "Kunci Motor", "Map Berkas Lamaran"), optional `!` marker for objective-critical items.
- Interactables emit signals (`interacted`) so levels/puzzles react without tight coupling.

### 5.3 Dialogue System
- Autoload `DialogueManager`.
- Data-driven: dialogue stored in **JSON** or Godot **Resources** (`DialogueLine`: speaker, text, portrait/emotion, optional choices, optional events).
- Bottom dialogue box: portrait on the left, speaker name colored, typewriter text, "next" arrow, `Space` to advance/skip.
- Supports choices, conditional branches, and triggering game events (give item, start timer, unlock skill).
- Dialogue content lives in data files, **not** in scripts.

### 5.4 Mission / Level System
- Each level is a scene + a `LevelData` resource: id, title (Indonesian), stage number, objective list, time limit (optional), success/fail conditions, reward (skill), next level.
- HUD shows: level title (top-left), countdown timer (top-center, optional), stage tag like `Stage 2-1` (top-right), current objective line, and numbered action hints.
- Support **multiple objectives** (Stage 4 uses overload: too many for the time/resources).
- Outcomes: `PERFECT`, `SUCCESS`, `PARTIAL`, `FAIL`. Outcome is tracked and can influence later dialogue/scenes.
- Failure in Stage 4 is **scripted and unavoidable** for at least one objective. Do not treat it as a bug; see §7.

### 5.4.1 Stage/Level numbering
Screenshots show both a global level title ("LEVEL 3") and a stage tag ("Stage 2-1" = stage 2, mission 1). Treat **Level** as the global sequential index and **Stage X-Y** as act X, mission Y within it.

### 5.5 Skill System
- Autoload `SkillManager`; skills are `Resource`s (`SkillData`): id, name, description, cooldown, unlock level, input action, VFX/SFX.
- Skills unlock on mission completion and persist across levels.
- HUD shows unlocked skills and state (e.g., `[Active]`, cooldown).
- Skills must be **gameplay-easing, not game-breaking** (see §6).

### 5.6 Combat (light)
- Keep it simple. Enemies are patrols/thugs with basic AI (patrol, notice with a vision cone/flashlight, chase).
- Combat is mostly **avoidance + dash**, not a heavy fighting system. Dash kills on contact, so the player never gets stuck in a fight.
- Detection uses vision cones (see flashlights in screenshot 2). Being spotted causes a fail state or a short chase, depending on the level.

### 5.7 Timer
- Optional per-level countdown (`MM:SS`), pausable during dialogue/cutscenes.
- Slow-mo skill must not unfairly drain the timer (decide in `TimeManager`; expose a flag for whether the timer runs in real time or scaled time).

### 5.8 Rewind Framing / Transitions
- A recognizable "rewind" transition effect (clock/film-rewind style) between levels.
- Between levels, a short narrative beat shows the consequences of the previous result.

### 5.9 Save / Progress
- Save: current level, unlocked skills, level outcomes, settings.
- Autosave on level completion. Use `ConfigFile` or JSON in `user://`.

### 5.10 Localization
- All player-facing strings go through Godot's translation system (`tr()` with keys, CSV or PO files).
- Default locale: `id` (Indonesian). Keep keys stable so an English locale can be added later.

---

## 6. Skill Design

**Philosophy:** Skills are earned by completing missions and reflect MC becoming
more competent through repetition. They are **not supernatural**: they are the
result of practice. They remove frustration (repetitive fights, tight timers) but
never remove the possibility of failure.

Target: **3 to 5 skills**, none overpowered.

| # | Skill | Fiction | Gameplay | Status |
|---|---|---|---|---|
| 1 | **Hyper-Focus (Slow-Mo)** | MC is used to doing things fast and efficiently, so time *feels* slower | Slows the world while MC keeps near-normal speed; short duration + cooldown | Confirmed |
| 2 | **Muscle Memory (Dash)** | MC has beaten enemies many times and moves on instinct | Quick dash; **instantly defeats an enemy it hits**, so combat never blocks progress | Confirmed |
| 3 | TBD | e.g. memory-based: highlights objective-relevant objects/clues | Assist for puzzles | Proposal, confirm with designer |
| 4 | TBD | e.g. conversation-based: shows the "best" dialogue option | Assist for dialogue puzzles | Proposal, confirm with designer |
| 5 | TBD | Optional | | Optional |

Rules:
- Implement skills 1 and 2 first; leave 3-5 as stubs behind the `SkillData` interface.
- Do not invent extra skills without a `TODO(spec)` note.
- Slow-mo implementation tip: prefer scaling enemy/world time and compensating the player, rather than a global `Engine.time_scale` that also slows UI, input and the dialogue system.

---

## 7. Design Pillars (do not violate)

1. **Cozy first.** Even in dark moments, the visual language stays warm and handcrafted.
2. **Skills ease, never solve.** The player should feel powerful, and then feel the sting when a mission **still** fails in Stage 4.
3. **Bitter failure is the point.** Unavoidable failures in Stage 4 must be authored, readable, and emotionally clear, not framed as the player's mistake or as a glitch.
4. **Escalation across stages.** Stage 1-2 feel mundane and satisfying. Stage 3-4 feel impossible and exhausting. Stage 5 is quiet.
5. **Anti-repetition.** Missions vary: find items, recall information, dialogue puzzles, stealth/rescue, short combat. Avoid the same loop in consecutive levels. Skills unlocking after missions is the mechanism for keeping progression fresh.
6. **Ending is stillness.** Stage 5 has no timer, no combat, no fail state.

---

## 8. Level Reference (from mockups)

**Level 1 — "Kunci yang Tertinggal" (Stage 1-1)**
- Setting: MC's small rented room (cutaway view) + the courtyard with the landlady ("Ibu Kos").
- Timer: counts down; MC is late (07:15) for his first interview.
- Objectives (HUD choices): `[1] Ambil Berkas`, `[2] Ambil Kunci`, `[3] Keluar Kamar`.
- Interactables: job-application folder on the desk, motorbike key under the bed, stuck room door (`[E] Buka Pintu`).
- Systems exercised: movement, interaction, HUD timer, dialogue box, objective list.

**Level 3 — "Gang Sempit Malam Hari" (Stage 2-1 tag in the mockup)**
- Setting: rainy night alley and parking area.
- Objective: **"Selamatkan Pak Hendra"** (rescue an ally cornered by thugs).
- Entities: patrolling thugs with flashlight vision cones, parked cars as cover, target NPC in a dead-end corner.
- Skills shown active: Muscle Memory (Dash) and Hyper-Focus (Slow-Mo).
- Systems exercised: stealth/patrol AI, skills, dash-kill, slow-mo.

---

## 9. Recommended Project Structure

```
res://
├── project.godot
├── GAME_SPEC.md
├── autoload/
│   ├── game_state.gd
│   ├── dialogue_manager.gd
│   ├── skill_manager.gd
│   ├── level_manager.gd
│   ├── save_manager.gd
│   └── audio_manager.gd
├── core/
│   ├── player/
│   ├── interaction/
│   ├── enemies/
│   └── time/
├── levels/
│   ├── stage_1/
│   ├── stage_2/
│   ├── stage_3/
│   ├── stage_4/
│   └── stage_5/
├── data/
│   ├── dialogue/        # JSON/Resources, Indonesian text
│   ├── levels/          # LevelData resources
│   ├── skills/          # SkillData resources
│   └── translations/    # CSV/PO
├── ui/
│   ├── hud/
│   ├── dialogue_box/
│   └── menus/
├── assets/
│   ├── sprites/
│   ├── portraits/
│   ├── tilesets/
│   ├── vfx/
│   ├── audio/
│   └── fonts/
└── tests/
```

---

## 10. Coding Conventions

- GDScript with **static typing everywhere** (`var speed: float = 80.0`, typed function signatures).
- `snake_case` for variables/functions/files, `PascalCase` for classes (`class_name`).
- One script per responsibility; keep scripts small.
- Use **signals** over direct node references; use groups sparingly; avoid `get_node("../../..")` chains.
- Tunable values via `@export`, not magic numbers.
- Data-driven content: dialogue, levels, skills, and strings are data, not code.
- Comment the *why*, not the *what*. Add a short header comment to each system.
- No hardcoded user-facing strings in scripts.
- Keep placeholder assets clearly named (`placeholder_*.png`) so they are easy to replace.

---

## 11. Suggested Build Order (milestones)

1. **Project setup:** pixel-art settings, input map, folder structure, autoload stubs.
2. **Player:** 8-direction movement with placeholder sprite, camera, collision.
3. **Interaction:** interactable component, prompt labels, `!` markers.
4. **Dialogue:** dialogue box UI, typewriter, portraits, choices, `Space` to skip.
5. **HUD + Mission system:** level title, timer, stage tag, objective list, outcomes.
6. **Vertical slice, Level 1:** "Kunci yang Tertinggal" fully playable with win/fail and restart.
7. **Skill system:** Hyper-Focus and Dash, with VFX placeholders.
8. **Enemy patrols + Level 3 slice:** vision cones, dash-kill, rescue objective.
9. **Rewind transitions, save/progress, localization plumbing.**
10. **Stage 4 overload logic:** scripted unavoidable failure and consequence beats.
11. **Stage 5 ending scene.**
12. Polish: audio, juice, balancing.

Complete and verify each milestone before starting the next. After each one,
summarize what was built, what is stubbed, and what you need from the designer.

---

## 12. Rules for the Agent

- Follow this spec; do not change the story, tone, or pillars on your own.
- When you make a design assumption, record it in `DECISIONS.md` with one line of reasoning.
- Prefer a **working, small, playable slice** over broad unfinished scaffolding.
- Do not add third-party plugins/addons unless asked.
- Do not generate or fetch copyrighted art/audio. Use placeholders.
- Keep the project runnable at the end of every task (no broken scenes or missing references).
- If a requirement conflicts with another, ask before choosing.

---

## 13. Open Questions (to confirm with the designer)

- Final game title.
- Exact number of levels per stage.
- Skills 3-5: which to include and when they unlock.
- Whether the countdown timer is shown in every level or only in time-pressure missions.
- Whether the screenshot's side-view room cutaway is an actual camera style or a one-off mockup (default assumption: top-down 8-direction; the cutaway is a stylized interior presentation).
- Final rewind mechanic framing: is it triggered by the player in the hub, or automatic after each outcome?
- Music/SFX direction (default assumption: soft, warm, lo-fi acoustic during calm scenes; tense layered ambience for Stage 3-4).
