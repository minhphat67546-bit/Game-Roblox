# Final Evacuation — M1/M2 contract v2 (Pmy #74 → Ptpt #75)

> [Raid 07 update](TRAVEL-4x3.md) overrides earlier seat limits and the read-only travel restrictions on this branch.

Base: `68f2777ca85a9270217a4f4096ca92ddf74e41bb`. Breaking change from provisional v1: **no random extraction and no three-point candidate set**. `schemaVersion=2`. There are four stable markers `Extraction_A`, `Extraction_B`, `Extraction_C`, `Extraction_D`.

| Squad spawn | Allowed exit from 180s | All other exits |
| --- | --- | --- |
| A | Extraction_C | rejected |
| B | Extraction_D | rejected |
| C | Extraction_A | rejected |
| D | Extraction_B | rejected |

Exactly one designated marker **per squad**, not globally one of four. `extraction.assignedMarkerId` identifies the squad's fixed destination, but `extraction.activeMarkerId` is `nil` before 180s. At 180s, announcement is server-authored. `canUseExtraction` checks membership, current phase, time, and squad assignment; it is **not a boarding or reward implementation**.

## Snapshot for Ptpt

Server-authored `schemaVersion=2`, `revision`, `eventId`, `raidId`, `serverNow`, `startedAt`, `elapsedSeconds`, `remainingSeconds`, `phase`, `squad`, `raidCapacity`, `profile`, `storage`, `wallet`, `equipment`, `temporaryLoot`, `insurance`, `supply`, `radiation`, `extraction`, `alerts`, `result`, `markerManifestVersion=2`, `gameplayScope`.

Example 1 (before reveal, user in squad A, elapsed 179): `{schemaVersion=2, phase="raid", squad={id="A"}, extraction={assignedMarkerId="Extraction_C", activeMarkerId=nil, announced=false, boardingPolicy="pending_approval"}}`.

Example 2 (after reveal, user in squad B, elapsed 180): `{schemaVersion=2, phase="raid", squad={id="B"}, extraction={assignedMarkerId="Extraction_D", activeMarkerId="Extraction_D", announced=true, boardingPolicy="pending_approval"}}`.

Example 3 (rejoin, existing user from squad C): same `raidId`, `squad.id="C"`, `assignedMarkerId="Extraction_A"`; higher `revision`, no duplicate receipt.

Example 4 (late join): no active participant, `late_join_spectator_pending`; UI renders blocked, no invented squad.

Example 5 (end): `phase="results"`, `result.status="pending_resolution"`; success/failure and money/insurance not determined until Phát approves settlement rules.

Events: supply 90s, radiation 150s, per-squad exit reveal 180s, end 360s; once each. All clocks are server-owned. UI should discard snapshots with older revision within same raid and deduplicate `eventId`. Do not infer extraction from map orientation.

## UI / gameplay ownership and location

During raid: approved HUD, inventory/bag, Index, plus server-side loot/inspection interactions. Retain existing compatible `SlotGrid`, `Loot`, `Packing`, `Gear` and approved Ptpt components; do not recreate. Shop, upgrades, trade, persistent storage **only in Lobby**, never raid. A guard in the isolated raid module returns `lobby_only_or_unapproved` for those actions; real legacy server adapter is not wired yet.

Markers are IDs only under `Map/GameplayMarkers`: `SquadSpawns` (16 positions named SquadA_01..SquadD_04), `LootSpawns`, `ExtractionPoints` (4 exits), `SupplyPoints`, `RadiationZones`, `VaultPoints`. All transforms/paths/radiation regions arrive later from map-owned manifest; no hardcoded coordinates, no forced PvP or assumptions about lanes.

## BLOCKED

No boarding/capacity/insurance/price/damage rules approved. `profile/storage/wallet/equipment/temporaryLoot` use `not_connected`; insurance `policy_pending`. No production data/rewards, no physical map/studio 16-client QA. `tests/finalEvacuation.luau` is an isolated fixture, not a Studio pass. Check actual command/exit when runner is available. No UI/client changes in this PR.
