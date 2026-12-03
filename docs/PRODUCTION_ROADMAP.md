# AnimeWorld3D — Production Roadmap and Quality Gates

## Product goal
Create an original 3D anime-fantasy action RPG for Android, with an online co-op/open-world direction, scalable Ultra visual quality, responsive touch controls, and a tested release APK.

This is a production target, not a claim that the current prototype already has these features.

## Milestones

### 0. Project foundation
- Godot 4 project structure, version control, clear scene/script ownership.
- Establish supported Android renderer and minimum device profile.
- Add repeatable import, launch, export, and smoke-test instructions.
- Keep all gameplay and visual assets original or properly licensed.

### 1. Playable single-player vertical slice
- Third-person character controller: walk, run, jump, dodge, camera follow.
- Touch joystick and action buttons with configurable layout.
- One complete combat loop: light attacks, combo timing, hit detection, health, energy, cooldowns.
- One enemy archetype, one boss encounter, damage feedback and defeat/reward flow.
- One small polished island with collision, boundaries, landmarks, and a quest.
- Save/load player progression locally.

### 2. Content and progression
- Multiple distinct islands and unlock conditions.
- Quests, NPC dialogue, inventory, equipment, currencies, levels, and skill progression.
- Original elemental abilities with readable VFX, cooldowns, and balancing.
- More enemy types, boss phases, loot tables, and respawn rules.

### 3. Multiplayer
- Server-authoritative combat and progression.
- Player movement replication, interpolation, reconnect handling, party/lobby flow.
- Server-side validation for damage, rewards, inventory, and progression.
- Latency, disconnect, and abuse testing before public release.

### 4. Ultra visual production
- Cohesive anime art direction and original character/environment assets.
- PBR/stylized materials, high-quality lighting, shadows, atmospheric depth, water and VFX.
- LODs, occlusion culling, instancing, texture budgets, pooled effects.
- Scalable Ultra / High / Balanced / Performance presets (runtime selector and local preference persistence added; real-device profiling still required).
- Profile sustained performance and thermal behavior on real Android devices.

### 5. Android release
- App icon, title screen, settings, accessibility and safe-area support.
- Android export configuration, signing, versioning, permissions and crash reporting.
- Install and test APK on multiple physical devices.
- Release checklist: no blocker crashes, no progression loss, no critical multiplayer exploits.

## Definition of done
A feature is not complete merely because code was committed. It must:
1. Import and run in the selected Godot 4 version without script errors.
2. Work in its intended gameplay scenario.
3. Be tested on touch input where relevant.
4. Be profiled on target Android hardware.
5. Have known limitations documented.

## Current honest status (2026-12-03)
The repository has grown beyond the initial foundation into a feature-rich procedural prototype. Implemented code includes four explorable regions, a third-person player controller, touch controls, enemy and boss encounters, elemental abilities, quests, local save/load, inventory and weapon progression, a boat/Sea Beast loop, and an ENet LAN prototype with remote avatars.

Multiplayer protections now include host-validated enemy/boss damage and rewards, session-scoped purchase/potion/ability-unlock/ability-energy checks, host-approved dash, movement sanity checks, and disconnect cleanup. This is still not a fully authoritative online RPG: player movement/physics, several progression/save flows, boss AI and some world interactions remain partly client/local driven. Remote sprint energy, dash energy, and elemental ability energy are now charged and regenerated through a host-held session ledger, but player movement physics itself is not authoritative. Session ledgers are not persistent account profiles; internet matchmaking, relay/NAT traversal, PvP, and production anti-cheat are not implemented.

The player and world are still largely procedural placeholder art rather than a finished Ultra-quality asset pipeline. A runtime graphics selector offers Ultra / High / Balanced / Performance settings, but these are rendering trade-offs rather than proof of Ultra performance on target phones. Recent combat work adds telegraphed raider and boss melee attacks, boss slam area damage, player damage feedback, and co-op nearest-player targeting with server-routed damage for remote peers. The Android renderer is configured for GL Compatibility and an Android arm64 landscape export preset exists, but no APK export, release signing, physical-device performance report, or completed runtime QA is claimed. GitHub Actions repeatedly runs Godot 4.4.1 headless import and startup checks; these do not prove full gameplay or Android release readiness.

## Release principle
Prioritize a polished, testable vertical slice before expanding the world. Do not label a feature complete or promise an APK until it has actually been built and tested.


### Android export preparation
An unsigned-secret-free Android export preset is committed for landscape arm64 APK preparation. Matching Godot export templates, Android SDK/JDK configuration, an actual debug export, and physical-device QA are still outstanding.

## Engineering audit — 2026-12-03

### Current repository findings
- The playable prototype is currently assembled procedurally from GDScript. The player controller is a large, multi-responsibility script; movement, combat inputs, progression, inventory, save/load, HUD and ability orchestration need to be separated into focused components.
- The world bootstrap script owns construction of most regions and actors. Move reusable content into scenes and data Resources so world composition is not coupled to one long setup script.
- The mobile controls now include an analog virtual joystick, separate camera-drag input, action buttons, responsive viewport layout, and focus/pause cleanup. This is an input foundation, not yet a full configurable control-layout system.
- The current renderer is GL Compatibility for Android. The existing Ultra preset is a quality target and must be measured on real devices; it is not evidence of Ultra frame rate or final art quality.
- LAN multiplayer has useful host-side validation, but the project roadmap's server-authority limitations remain: client-owned movement/physics and session-only progression are not production online-game security.

### Architecture patterns to adopt (study, do not copy wholesale)
- **Composition and focused systems:** split player movement, health, combat, abilities, inventory, progression, persistence and presentation into independently testable components.
- **Data-driven content:** represent weapon, enemy, ability, quest, loot and region definitions as typed Godot Resources rather than growing hard-coded conditionals.
- **State machines:** give player and enemy locomotion/combat explicit states (idle, move, attack, hurt, dodge, death) so actions cannot overlap accidentally.
- **Authoritative simulation:** keep gameplay-critical health, damage, rewards, cooldowns and movement validation on the host/server; clients send intent, not trusted outcomes.
- **World performance:** use region/chunk activation, LOD, instancing, visibility/occlusion strategies and pooled transient effects; profile before increasing draw distance or decorative density.
- **Quality gates:** add automated tests for gameplay rules and repeatable device checks for input, save/load, memory, heat and frame pacing.

### Public technical references reviewed
These repositories are engineering references only; their game content and assets are not being copied:
- Tactical Slash — MIT-licensed original code, with separately licensed third-party assets; focused folders for grid, units, battle, controllers, camera, UI, effects and tests: https://github.com/sion-rgb/tactical-slash
- Project Meridian — data-driven Resource definitions and composition-oriented architecture for a third-person open-world RPG: https://github.com/hamilto8/gemini_open_world_rpg
- VoidQuest — procedural world generation, chunk streaming and LAN multiplayer patterns: https://github.com/alex-pyslar/VoidQuest
- BreadbinEngine — modular third-person action-RPG framework and configurable weapon movesets: https://github.com/CornflakeWoof/BreadbinEngine

Before adopting any implementation, verify its exact license and engine-version compatibility. No proprietary game code, models, textures, animations or other assets are to be copied.

### Immediate implementation order
1. Split the player controller into movement/input, combat/abilities, progression/inventory and persistence components while preserving current gameplay.
2. Convert enemy/ability/weapon/quest configuration into typed Resources and add focused headless tests.
3. Replace placeholder procedural character geometry with an original rigged character and animation pipeline; add original environment assets.
4. Profile and optimize a single polished island on physical Android devices before expanding visual density.
5. Harden multiplayer so server authority covers movement, combat, rewards and persistent player identity before any public online launch.

### Latest Android build record
The Android arm64 debug APK workflow for commit 3006edf8 completed successfully on 2026-12-03. Its uploaded artifact is named `AnimeWorld3D-Android-debug` (about 26.9 MB; retained for 7 days by GitHub Actions). This proves that the configured debug export completed; it does not prove installation/runtime correctness, release signing, final graphics quality or physical-device performance. Workflow: https://github.com/shamanovfaxriddin0-creator/AnimeWorld3D/actions/runs/47148805669

