# Source review — read-only, 29/12/2026
Fetched public GitHub URLs (connector GET only; no write, no clone). Both tree refs returned complete, not truncated. Relevant files match blob SHA across base and #80 root:
| Path | Blob SHA both refs |
|---|---|
| AGENTS.md | 912685e298fe51d65ebd7b7f3182d008a491e670 |
| docs/TEAM-HANDOFF.md | 4f1d598bdaf7c84effc70239c211cd2e975e9888 |
| docs/RESOURCE-CATALOG.md | 9bdc9896c22e2cdd1e0e48a2cef9a32d4f254cfd |
| src/client/LootHUD.client.luau | 007a25066e2764c417a848851b0a40aa7f9c0462 |
| src/client/FieldView.luau | 1d93c22009411da3f9722cd758889fbfbecef211 |
| src/client/LootFeedback.luau | a559a5ddf1de5e0abf732361a8e0084662284cb2 |
| src/client/WeaponMotion.luau | 56329afc57bac903cace81b0cf26c3b095b7c45b |

- Root LootHUD lines 1583–1631: lastSwing weak table and author/current Humanoid validation precede Movement.playStrike; VFX and sound are called separately in router. Owner needs one dedup cosmetic path, not another listener.
- #80 evacuation/src/client/LootHUD.client.luau blob 1d21fd0a394381ed8e2954cc4cd7f50856dd071a lines 1635–1683: equivalent combat path; distinct file. No assumption which tree will ship.
- FieldView.strike (lines near 45–65): uses data.weapon and data.from/to, arc/line/pulse with Debris; separate weather/beacon/ping mechanisms must remain untouched.
- LootFeedback: reused sound bank, SFX swing/hit/jostle; current slide/swing share whoosh bank. Existing non-combat audio/playlist outside task. New independent short voices avoid that collision.
- WeaponMotion: specific SW01 trail visibility derived from clip; no change. Existing source marker information is NOT #82 final approved manifest.
- scripts/build.py: glob src/client/*.luau, names from basename, so five new flat unique modules. No build invocation on place.
- PR #68 (open; base 224ed0588ef919328337d03a754dd8773ccdbee8 head deded18226b6146646f7ab0e83024ae107947bf9): reviewed patch paths FieldView, ItemModels, LootFeedback, LootHUD, tests/feedback. Useful: separate launch/contact voices, origin on hand instead of fake victim, reduced-motion handling, valid current actor and lastSwing. Do NOT copy changed grip poses, trail frame windows or delayed contact/swing timing, do NOT merge whole PR. Reported PR tests are historical claims, not run here. No external code or pack copied.
- #82 issue fetched: no comments at retrieval, requests exact clip marker export; no approved manifest attached in inspected issue. Await GPT-5 rather than extrapolate.
- Catalog checked; private Obsidian/resources not accessed due public-source-only scope. No third-party pack downloaded, no credit consumed. Original procedural assets cover missing sound keys; existing sword trail remains owner-controlled.

Public references:
https://github.com/minhphat67546-bit/Game-Roblox/issues/83
https://github.com/minhphat67546-bit/Game-Roblox/issues/82
https://github.com/minhphat67546-bit/Game-Roblox/pull/68/files
https://github.com/minhphat67546-bit/Game-Roblox/tree/68f2777ca85a9270217a4f4096ca92ddf74e41bb
https://github.com/minhphat67546-bit/Game-Roblox/tree/c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f

## Exact outstanding inputs
1. #82 approved marker manifest and signed-off clip/action mapping (light combo 1–3, heavy, equip, fist, block/parry if available, exact frames/markers/clip identifiers and source SHA); preview along real rig.
2. GPT-3/Phát authoritative event contract: exact result fields, identity, scope, sequence monotonicity, verified contact position, overlap semantics vs jostle, equip acceptance, interruption/unequip lifecycle. If absent in current protocol, report missing; server changes out of scope.
3. Confirm intended source tree on #80 and which runtime bridge owner will patch, whether legacy sword trail retained, actual grip/fist attachment references and camera composition integration. No new place needed for this independent module; QA requires exact Phát-approved place/build SHA.
4. Owner rights-approved SoundIds for WAV import and permission in test experience; no fabricated IDs, no upload here.
