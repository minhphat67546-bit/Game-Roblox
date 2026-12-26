---
name: lastcore-resource-reuse
description: Reuse LastCore's approved UI components, gameplay interfaces, item art, animation and other existing resources when implementing or handing off a game feature. Use for LastCore asset discovery, UI/gameplay change, integration or test handoff; avoid regenerating existing work.
---

# Reuse before creation

Work from the current owner-approved integration branch and exact base SHA. Read root `AGENTS.md`. Don't load all the files below: select by task.

1. Read `docs/RESOURCE-CATALOG.md`; use the named resource and exact ID, path or commit. If UI, read `docs/ui/README.md` and the 8-token snapshot. If multiplayer gameplay, use the server schema/callback fixture from the issue. For item art consult `docs/item-2d.csv`; never infer identity from a repeated icon number. For a cross-role handoff consult `docs/TEAM-HANDOFF.md`.
2. Find the smallest existing component or asset that satisfies the request. Use grep/diff or native lookup; do not load entire archives, vaults, long encoded atlases, screenshots or an entire history. Search a private pack/Obsidian note only if accessible and licensed, then read the selected file/section. Preserve provenance and rights. Missing authorized resource = BLOCKED, do not rebuild or distribute it by default.
3. The owner implements a minimal tested runtime patch: Ptpt owns UI Luau and assets, Pmy server data/authority, Astra reviews and builds direct patches, Phụng tests the exact packed SHA on Studio. HTML/Figma alone = DESIGN ONLY. Do not replace functionality to match a mockup.
4. Run the appropriate existing focused tests, then `python3 tests/test_ui_contract.py` and `python3 scripts/check_ui_contract.py` for palette/handoff changes. For private packed QA, run the guard with `--place <file.rbxlx>` and the existing strict gate. Report counts, SHA, log and remaining gaps; never treat a mocked or solo test as physical device/multiplayer.
5. Use the PR template. Only after the owner approves scope and there is no usable existing asset should new art/feature design begin. Do not upload private/proprietary source, spend credits, merge main, save production data or publish without explicit approval. 
