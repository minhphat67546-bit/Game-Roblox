# Final Evacuation v2 • Cloud QA for #74 and #75

The Cloud branch extends PR #76 at `4fef90f602640bf03d94c5fdef697e060b4a8521`.
Use the [map handoff](https://github.com/minhphat67546-bit/Game-Roblox/tree/45d7be4661bf1fddae5ea76a6066eb055f2deb85/maps/final-evacuation) at `45d7be4661bf1fddae5ea76a6066eb055f2deb85` and its [manifest](https://github.com/minhphat67546-bit/Game-Roblox/blob/45d7be4661bf1fddae5ea76a6066eb055f2deb85/maps/final-evacuation/markers.csv).

## Server integration for Astra

Load `FinalEvacuationContract` from ReplicatedStorage and `FinalEvacuationRaid` and `FinalEvacuationMarkers` from ServerScriptService. This matches the service layout in `scripts/build.py`. The two standalone Studio maps still need a host and the modules in sandbox copies.

- Create a fresh Raid per raidId. Call `Markers.forSession(workspace, place, game:GetService("CollectionService"), raid)` with the server's place kind (`Lobby` or `Raid`). Stop on a nil session and log the returned reason. It validates `Workspace.Map.GameplayMarkers`, tags, ID, type, folder, spawn assignment and station permissions. The lower-level name-only bind is for fixtures.
- Prepare the raid and admit 16 server-identified participants. Call `session:start()` in Raid, then `session:step()` from the server loop. The host owns that loop and stops it on teardown. The adapter samples `Workspace:GetServerTimeNow()` again on requests. Use the server Player.UserId. Never accept client timestamps, squad, action outcomes or reward amounts.
- `session:spawn(userId)` returns a SpawnLocation and ID for a connected participant. `session:eventMarkers(kind)` returns instances for loot (10), vault (console, alarm, door and light), supply (from 90 s), and radiation (from 150 s). The host owns any approved gameplay effects.
- `session:checkInteract(userId, id)` only checks station routing or extraction eligibility. In Lobby it maps Deploy, Gallery, Leaderboard, Market, Return, Storage and Workshop to deploy, gallery, leaderboard, shop, return, persistentStorage and upgrade. Never execute commerce, trade, upgrades or long-term storage in Raid. The host must check player presence, proximity and business permissions separately.
- In Raid only the matching `Extraction_X_Interact` can return `true, "boarding_policy_pending"`. The zone `Extraction_X` and ship anchor `Extraction_X_Ship` cannot initiate boarding. A→C, B→D, C→A and D→B are fixed by squad ID. After results call `raid:toLobby()`, then `raid:cleanup()` once. Receipts remain pending in memory. A cancelled raid may also be cleaned directly.

## Snapshot handoff for Ptpt #75

Use `session:snapshot(userId)` with the [v2 contract](CONTRACT-v2.md). Keep one current raidId, reject stale revisions and deduplicate events by eventId. Supply markerIds and radiation zoneIds are populated at their server thresholds in Raid. Show the V4 pin only in phase `raid` during [180, 360) with a valid squad, `extraction.announced` and a non-nil `activeMarkerId` equal to `assignedMarkerId`. The ID names the zone. Resolve its `_Interact` marker for the pin. Hide it when disconnected, cancelled, in results or when no target is active. Use a fresh snapshot on reconnect. Keep RaidRouteDemo out of the integrated HUD. No UI changes are included here.

## Reproduce the read-only tests

Run from the source checkout with Lune 0.11.2 and the separate map directory as the final argument.

```sh
lune run tests/finalEvacuation.luau
lune run tests/finalEvacuationMarkers.luau
lune run tests/finalEvacuationPlaces.luau ../maps/final-evacuation
luau-compile --null src/*/*.luau tests/*.luau
```

| File | Verified SHA-256 |
| --- | --- |
| Lobby-Orbit-UIverse.rbxlx | `46ad3c534dcc9570bb9c6b411571943fff7b7bf499651a8f8031c41e1f8bf662` |
| Raid-AC-BD-Mini.rbxlx | `3968f7da74efe8f3fa3d916a17bf2a0e7728aa9c4f1ddd1b837860a9eabc91ea` |
| markers.csv | `ae7722e9ae0a78e751154c14044f8a47844db14ce90173987eac972ee2fb4a95` |

- PASS in Cloud with exit 0 for all four commands. Lune deserialized both places without executing embedded scripts. All 54 rows matched, including transforms. The simulated clock and roster covered 16 spawns, 64 participant/exit combinations, 7 stations, 90/150/180/360, disconnect, reconnect, cancellation after reveal, retained receipts, cleanup and invalid metadata.
- FAIL on the committed legacy LastCore place at the source checkpoint and after this patch. `python3 scripts/build.py --check` and `bash scripts/check.sh` exit 1. The Source guard reports the three missing Final Evacuation modules. The rest of that gate did not run. Keep the original place unchanged.
- BLOCKED pending integrated Studio QA with two places, real clients, teleport, physical interaction checks, boarding rules and settlement approval. No live storage, economy writes or publication.
