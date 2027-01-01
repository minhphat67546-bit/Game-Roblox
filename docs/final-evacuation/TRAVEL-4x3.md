# Raid 07 · Server travel and local Studio test

This branch supersedes the 16-seat QA L1 handoff for Final Evacuation. Start with the [three artifacts and evidence](../../maps/final-evacuation/raid07/README.md). The prior release is [ce5220f](https://github.com/minhphat67546-bit/Game-Roblox/commit/ce5220f30b0a0b7be2a5daba5baeda428c2cd5aa).

## Offline Studio

Open Studio-Loop-4x3.rbxlx in a signed-in solo Play session. This runner mounts one map at a time in the same DataModel. It requires Studio and zero universe and place IDs. Eleven server fixture seats and a clock offset of 175 seconds let one person check all four teams in consecutive runs. The actor occupies slot 01. Only this file contains StudioLoop. No teleport, MemoryStore, purchase or reward request is made by the runner.

## Separate place setup

The two separate artifacts have the same v2 server and client sources as the runner. In this checkout the cloud switch is off. Set the three positive IDs in [FinalEvacuationConfig](../../evacuation/src/server/FinalEvacuationConfig.luau) for the approved test universe with Lobby as its entry place and Raid as a separate restricted place. Check both places belong to this universe, allow at least 12 players each and support secure server-initiated transfers. Set approved to true only in the controlled configuration. Repack both files together and verify their source manifest. No cloud resources or settings were changed here.

This adapter uses TeleportAsync with a server-generated ReservedServerId, shared by all 12 tickets. See [Roblox teleport guidance](https://create.roblox.com/docs/projects/teleport) and [MemoryStore hash maps](https://create.roblox.com/docs/cloud-services/memory-stores/hash-map). The adapter deliberately stays disabled in Studio. It needs matching private server identity at destination and a shared server ledger. The loose XML files have no bound destinations. An actual cross-server run, 12 clients, simultaneous failures, memory-store limits and live callbacks remain unverified.

## Contract

- Host → Travel → Session. One FIFO per Lobby process. Deploy at Interact_Deploy enters or leaves the queue. Disconnect removes a waiting player. At 12, the server assigns A1–A3 through D1–D3, writes the manifest and issues all outbound tickets before requesting transport. Arrival order cannot grant a different team. Slot 04 markers remain disabled.
- The server checks a living character in the correct interaction volume, operation, current round ID, revision and rate. EvacuationV2 adds deploy and board to sync and inspectStation. No client recipient, position, squad, reservation, item or payout is accepted. Clicking a stale panel may require confirming again.
- TeleportData contains a transfer ID and attempt number. The server checks source universe/place, player, route, destination, deadline and private server before consuming a ticket with UpdateAsync. Retry only an explicit matching failure, up to three attempts. A submitted request alone is not evidence of arrival. Outstanding silent requests are not duplicated.
- Admission starts only after all 12 verified players are connected. The window lasts 120 seconds. A missed deadline returns admitted players without a win. Extraction uses the assigned Interact marker at seconds 180 through 359.999. Reaching the wrong station never boards. At 360, remaining players are sent back. Failed return after retries can require rejoining the Lobby.
- MemoryStore holds short-lived transfer records only. No durable settlement, insurance payment, loot transfer, global lobby queue, replacement players or new reconnect ticket service is included.

## Checks

Run the [L1 regression suite](QA-L1.md) for the underlying modules, then the current commands in the [map README](../../maps/final-evacuation/raid07/README.md). The L1 counts and hashes are historical. The dedicated integration test runs the real Session, Admission, Travel, Ledger and Transport modules with simulated time, player events, storage and TeleportService. No server reservations were issued in testing.
