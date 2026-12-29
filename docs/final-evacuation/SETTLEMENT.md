# Sandbox settlement · #74

This module consumes the existing pending receipt format from Cloud `41d3216eacda9e5327ddd3dec1b824fb8f36e852` and QA #80 `c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f`. It leaves the host, UI snapshot, wallet and original receipt unchanged.

- Use one `Settlement.new()` per raid in the sandbox. Obtain the receipt from `raid:getReceipt(userId)` on the server. Never accept a client-provided receipt, outcome, transaction ID or insurance choice.
- `stage(receipt, storage, carried, coverage)` snapshots two dense lists and a server-approved coverage set. Every item has a unique string instanceId and numeric ownerId. A catalogue ID alone cannot identify an item. Quantity and nested metadata are preserved. Missing policy blocks staging. An explicit empty set means no eligible coverage in the fixture.
- `resolve(receipt, tx, outcome, maxItems)` supports explicit fixture outcomes. Success keeps the carried items. Failure retains covered items and records other carried items in a separate audit list. Both paths preserve storage. maxItems is a test constraint. The real grid, prices, capacity, eligibility and boarding decisions remain with their owners.
- A failed fit leaves the original escrow pending. Retrying the same committed transaction returns its immutable record. Conflicting transactions, owners, instance IDs and receipts are rejected. Lost items are never available to spend.
- The commit is non-yielding and local to one ledger object. It cannot guarantee durability or exclusion across server restarts. A durable transaction adapter, policy approval and isolated QA must precede actual grants. Do not map the fixture result to a successful UI receipt or a teleport acknowledgment.

Run `lune run tests/finalEvacuationSettlement.luau` for 32 coverage/outcome combinations, full storage and retry, metadata retention, ownership, duplicate and replay tests.
