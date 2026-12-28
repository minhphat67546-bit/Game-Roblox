# PR #76 lifecycle correction (Ptpt #75 / issue #74 comment 8136980859)

Root cause: test called `toLobby()` then `cleanup()`, but cleanup rejected `lobby`. Lifecycle is now `results/cancelled -> lobby -> cleanup`; cancellation also permits direct cleanup. `cleanup()` is idempotent **by rejection**: first valid invocation emits exactly one `cleaned_up`, subsequent calls return `false, "already_cleaned"` and do not emit events. Unfinished lobby or active raid cannot be cleaned.

The in-memory `resultReceipts[userId]` archive retains the same pending receipt identity after transient `players/squads` are cleared. `getReceipt(userId)` exposes it read-only-by-convention; no reward granting, insurance transaction, DataStore write, profile or wallet mutation is implemented. Reconnect/addPlayer after cleanup is rejected; late `tick()` cannot replay 90/150/180/360 events or duplicate receipts. A new raid needs a new object and raidId.

Test cases are kept, with new assertions for retained receipt, first cleanup succeeds, second cleanup denied, no post-cleanup rejoin/prepare, cancelled session cleanup, early cleanup rejected, and late event isolation. This is an in-memory fixture contract; production persistence/settlement remains BLOCKED pending an approved adapter and Studio.
