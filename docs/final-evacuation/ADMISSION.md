# Admission and v2 handoff · #74 / #75

> Historical handoff. The current [4 × 3 admission and travel path](TRAVEL-4x3.md) has 12 seats.

Cloud parent `41d3216eacda9e5327ddd3dec1b824fb8f36e852`. Comparison target [QA #80](https://github.com/minhphat67546-bit/Game-Roblox/blob/c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f/evacuation/src/server/FinalEvacuationSession.luau). QA already owns the station checks, spawns, clock, heartbeat, snapshots and cleanup. Its join path allocates seats in arrival order and its prestart loop waits indefinitely.

## Integration points for Astra

- Include only `FinalEvacuationAdmission` beside Raid in the QA server module list. Keep QA's packer layout, marker module and host. This patch leaves both place files untouched.
- Lobby calls `Admission.issue(raidId, squads, deadline)` once with a trusted four-slot array per A/B/C/D and a finite absolute server time. No default deadline. Keep the record in server-only storage and bind it to the reserved Raid server. Reject an absent or expired record. Reuse the Lobby raidId across the transfer.
- On Raid, call `Admission.open(Raid, trustedRecord, clock)` once before processing players. Use a server clock in the same time domain as the Lobby deadline. Use the returned controller's `raid` for existing reads. It is already prepared. Never run the old addPlayer, prepare or start path in parallel.
- On arrival, first verify the player's transfer server-side. Call `controller:join(player, verifiedRaidId)` and only add to the host roster on success. Ignore client claims about team or slot. Remove with `controller:leave(player)`. Rejoins require a fresh verified admission for that same seat. A stale PlayerRemoving cannot release a replacement.
- Drive `controller:step()` on the existing server tick. Position on `started`, then send snapshots on revision changes. On `prestart_expired` stop the wait loop and hold for an approved host decision. No implicit start, backfill, loss, payout or automatic return. The host calls `controller:close()` once during explicit teardown after disconnecting hooks. Results remain pending.
- Live cross-server storage, no-show policy and new-server rejoin remain pending. Tests inject a clock and players in memory.

## Existing client and melee contracts

[Ptpt #75](https://github.com/minhphat67546-bit/Game-Roblox/issues/75#issuecomment-8192624922) keeps `ReplicatedStorage.EvacuationV2`. Client intents remain `{op="sync"}` and `{op="inspectStation",station=MarkerId}`. Server sends `(snapshot, live)`. Team and slot come from `squad.id` and `squad.slot`. Deduplicate by raidId, revision and eventId. Use only the announced matching active exit during [180,360). No transfer or settlement intents. Preserve pending_resolution.

For #82 and #83 the verified legacy R15 SW01 cue in `src/client/WeaponFrames.luau` has contact frame 13 at 60 Hz. The trail in `WeaponMotion.luau` runs on [7,19). In `src/server/Encounter.luau` the actor gets miss, observers get whiff, and strike is the server hit cue. Check actor, character, swingWeapon and ready to reject stale or repeated presentation. A visual frame never authorizes damage. QA #80 does not pack this legacy combat path. No new block, parry, combo or unarmed cue is asserted here.

## Cloud checks

From this branch run `lune run tests/finalEvacuationAdmission.luau` and repeat with `../qa80/evacuation` as the last argument for the separate #80 checkout. Run `lune run tests/evacuation_contract.luau ../Game-Roblox` from QA for the cross-branch UI probe. No Studio or physical multiplayer claim.
