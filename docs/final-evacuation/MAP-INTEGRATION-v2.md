# Map handoff adapter — M1/M2 v2

- Map commit: `45d7be4661bf1fddae5ea76a6066eb055f2deb85`; server parent: `ae221323b4d924e5b94f32241d4699ca52e42c06`.
- `FinalEvacuationMarkers.bind(Workspace,"Raid"|"Lobby",CollectionService)` validates named/MarkerId instances in `Workspace.Map.GameplayMarkers`. Exact 46 Raid or 8 Lobby marker IDs required, rejects duplicates, unexpected IDs/types. Never reads position or CFrame to infer squad.
- 16 named squad spawns; A→C, B→D, C→A, D→B. `Extraction_X` = ExtractionZone; `Extraction_X_Ship` = ShipAnchor; `Extraction_X_Interact` = only authorized interaction request; successful eligibility result still `boarding_policy_pending` (no boarding, teleport, or rewards).
- `eventMarkers` resolves 10 loot spawns, one supply, three radiation, and vault alarm/door/light/console. Caller must attach approved gameplay; no damage, loot, alarms or business transaction implemented.
- Lobby stations: Interact_Deploy/Market/Workshop/Storage/Return/Gallery/Leaderboard gated to lobby only. Existing UI under Ptpt #75 stays unchanged. Raid shop/trade/upgrade/persistentStorage remains forbidden.
- Map README source SHA256 Lobby: `46ad3c534dcc9570bb9c6b411571943fff7b7bf499651a8f8031c41e1f8bf662`, Raid: `3968f7da74efe8f3fa3d916a17bf2a0e7728aa9c4f1ddd1b837860a9eabc91ea`. The actual binaries were NOT downloaded/hashed here: raw.githubusercontent.com DNS unavailable, so **byte-level verification BLOCKED**. CSV/README/QA were read via GitHub connector. Map QA is not gameplay PASS.
- Test: `lune run tests/finalEvacuationMarkers.luau`. Current tool environment has no Lune/compiler; execution BLOCKED. No production DataStore, geometry changes, UI changes or publish.
