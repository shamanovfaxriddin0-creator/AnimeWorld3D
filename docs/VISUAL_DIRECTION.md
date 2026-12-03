# AnimeWorld3D — Visual Direction

## Chosen target: Ultra anime 3D

The project targets a premium, stylized anime-fantasy look while remaining scalable to Android hardware. "Ultra" is the visual target, not a promise that every device can render every effect at maximum settings.

## Art direction
- Original anime-fantasy world, characters, creatures, locations, and visual effects.
- Strong silhouettes, expressive character proportions, readable combat poses, and carefully authored materials.
- Rich island environments with layered terrain, vegetation, landmarks, atmospheric depth, and distinct regional palettes.
- Stylized water, animated skies, soft atmospheric lighting, high-quality shadows, and selective bloom.
- Distinct elemental VFX with clear shapes, colors, impact frames, trails, and cooldown readability.
- Consistent UI language for inventory, quests, character stats, map, party, and mobile combat controls.

## Rendering priorities
1. Stable frame pacing and responsive controls.
2. Clear silhouettes and readable combat.
3. Lighting, shadows, water, and atmospheric depth.
4. Character and environment material quality.
5. Optional post-processing and dense decorative detail.

## Scalable Android quality tiers
- **Ultra:** highest supported render scale, shadow quality, effects density, water detail, and post-processing.
- **High:** reduced shadow and effects cost while preserving the art direction.
- **Balanced:** lower render scale and effects density for mid-range devices.
- **Performance:** simplified shadows, water, foliage, and post-processing for lower-end devices.

The game should select a safe default based on device capability and allow players to change quality in Settings. Avoid forcing expensive effects on unsupported devices.

## Performance and production requirements
- Profile on real Android devices; do not infer performance from editor preview alone.
- Use LODs, occlusion culling, instancing, texture atlases, and pooled VFX where appropriate.
- Keep gameplay-critical effects visible when decorative effects are reduced.
- Test thermal behavior, memory use, loading times, and sustained frame rate.
- Multiplayer gameplay must remain authoritative and readable under network latency.

## Current status
This document defines the target direction only. The current repository is an early Godot 4 prototype and does not yet contain the final art, production rendering pipeline, complete multiplayer gameplay, or a tested Android APK.
