---
name: lastcore-blender-creature
description: Use the pinned UIverse Blender Creature pipeline to prepare Roblox-ready 3D models from approved reference images or existing GLB files for LastCore. Activate for an explicitly scoped Blender/model creation or cleanup task; prefer existing assets and never automatically generate or install dependencies.
---

# LastCore Blender Creature (UIverse)

Read root AGENTS.md and docs/RESOURCE-CATALOG.md. Reuse an existing model/asset matching the item ID first. If a new 3D model is explicitly approved, use the pinned third-party pipeline in `tools/vendor/uiverse-blender-creature/`, separate from game runtime.

- Upstream: UIverse, MIT; [pinned source](https://github.com/VynoxGames/claude-roblox-blender-skill-uiverse/tree/cbead152ab562d0f43813ef72c809673f41239ed/skills/blender-creature). Preserve LICENSE. The README names an older part-splitting skill; at this revision the actual `blender-creature` exporter writes one mesh, not an automatically part-split rig.
- Inspect `UPSTREAM-SKILL.md` and only the script needed for the task. Dependencies are not installed by this repository. Check Blender 4.2+, a supported Blender connector or local execution, Python/Pillow, and (only for image-to-mesh) local Hunyuan3D-2mini, compatible GPU with 8GB+ VRAM, separately applicable model licence and user approval for downloads or paid usage.
- **Safety boundary:** do not execute third-party scripts automatically. Work in a saved, disposable Blender scene, use a new unique model/collection name and a new output directory. The upstream cleanup deletes objects in an existing collection with the same name; check and avoid collisions. The export script selects by name and may overwrite an FBX if it already exists. The shape script may download weights and writes files. Do not upload studs textures/assets, modify a live Studio place, change map/GF05, or use production data without the relevant approval.
- If the source GLB already exists, skip Hunyuan generation. Review orientations, scale/pivot, polygon budget, silhouette and materials before exporting. Prefer original asset conversion to generating again. The optional studs PNG is [available upstream at the same pinned commit](https://github.com/VynoxGames/claude-roblox-blender-skill-uiverse/blob/cbead152ab562d0f43813ef72c809673f41239ed/skills/blender-creature/assets/studs_overlay.png); verify rights, Roblox asset ID and upload approval if needed.
- Report reference provenance, tool versions, GPU/environment, input/output hash, dimensions, triangle count, export/import evidence and remaining checks. Studio/physical device checks are separate from Blender preview. Don't report the integration as PASS until actually tested; no main merge/publish.
