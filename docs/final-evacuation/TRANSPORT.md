# Server transfer adapter · #74

> Historical proposal. For the active branch use [Raid 07 travel for 4 × 3](TRAVEL-4x3.md), including its updated server reservation and transport contract.

Cloud base `41d3216eacda9e5327ddd3dec1b824fb8f36e852`. QA #80 `c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f` has no transport in its server host. Both local places have PlaceId 0. No live path is enabled.

## Staging requirements

After Phát approves isolated places in the same experience, Astra can include `FinalEvacuationTransport` in the QA server pack list. Instantiate once per host with `Transport.new(config, ledger)`. The optional host and options factory arguments are for tests. Use server-only config with explicit approved=true, gameId, distinct positive lobbyPlaceId and raidPlaceId, and a finite positive integer maxAttempts. Verify both destinations belong to the approved GameId at provisioning. Local checks validate the current game and place. Keep the normal path disabled in Studio.

The server issuer supplies one immutable ticket per player per leg. Fields are id, userId, raidId, source and target PlaceIds, privateServerId, absolute expiresAt, claimed, and the reserved Raid accessCode on the outbound sender. All 16 outbound records for one raid must point to the same previously reserved server. Never log or replicate access codes, profiles or insurance. Provisioning, matchmaking and live persistence are outside this patch.

- `ledger:get(id)` reads trusted server state. `ledger:claim(id,userId,expected,now)` must atomically check unchanged identity, route, reserved server, expiry and unclaimed state, then consume once. Retain the claim to reconcile interrupted arrivals. No live ledger is provided.
- Call `send(player,id)` after server authorization. A true result means submitted only. Only a synchronous failure or matching TeleportInitFailed permits `retry(player,id)`. The host schedules backoff, never retries a silent submission and stops on exhausted or blocked. New tickets require server reconciliation. On removal call `forget(player)`. Call `close()` on teardown.
- At destination `receive(player)` verifies join source, player, route and ticket before returning the verified raidId. TeleportData carries only transferId and attempt. Read seats from the trusted manifest. Return to Lobby uses a different ticket and the retained server receipt. Never grant items based on transport success or loss of connectivity.
- Keep #80's EvacuationV2 contract unchanged. No client-triggered transport, live transactions or new remotes.

## Tests

`lune run tests/finalEvacuationTransport.luau` runs standalone. For the optional 16-player mock round trip pass the separate Admission, Settlement and core roots in order.

```sh
lune run tests/finalEvacuationTransport.luau ../Game-Roblox ../settlement .
lune run tests/finalEvacuationTransport.luau ../Game-Roblox ../settlement ../qa80/evacuation
```

The optional probe injects server tickets, a fake TeleportService and an explicit insurance outcome. It exercises the server modules in memory. Cross-server delivery, storage atomicity, device play and network failures need staging QA.
