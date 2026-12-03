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
