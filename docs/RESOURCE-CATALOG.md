# Reuse existing assets first — shared resource catalog

Before any new design/model/animation, search this index and the team's private resource collection. The repository is public; **do not upload entire third-party archives, paid skill packs, private source or unlicensed asset files**. Only commit an explicitly approved, redistributable artifact or original output and its provenance.

| Resource in repository | Reuse for | How to find |
|---|---|---|
| UI modules + palette | HUD, buttons, panels, inventory, settings, upgrade | [UI component registry](ui/README.md), [8 runtime colour tokens](ui/tokens.json); reuse module/interface, not a screenshot recreated by AI. |
| Item art and catalogue | Inventory, Index, chest, storage | [76-item manifest](item-2d.csv), [LC catalogue](../assets/items.csv), `assets/items/` incl. extra; match item name/key/ID and hash, not reused icon number. |
| UI atlas / pack | Existing menu style and 2D fallbacks | `assets/ui/Pack.zst`, `src/client/PackStyle.luau`, `scripts/pack_item_ui.py`; follow approved asset source, preserve mapping. |
| Weapon motion | Existing animation clips/feedback | `src/client/WeaponMotion.luau`; existing runtime modules and clip tests; check `tests/combatClips.luau`, `tests/combatNetwork.luau`. |
| Game mechanics | Item definitions, pricing, rules | `src/shared/Gear.luau` + relevant server modules; update only approved delta. |
| **UIverse Blender Creature (MIT)** | Reuse/clean an approved GLB; create a necessary Roblox 3D model from supplied reference only after approval | [LastCore skill](../.agents/skills/lastcore-blender-creature/SKILL.md), [vendored upstream scripts and license](../tools/vendor/uiverse-blender-creature/LICENSE), [pinned source](https://github.com/VynoxGames/claude-roblox-blender-skill-uiverse/tree/cbead152ab562d0f43813ef72c809673f41239ed/skills/blender-creature). Local Hunyuan model requires separate terms/GPU; no auto-execution or downloads. |
| Reference notes/skill packs | UI/UX, animation, map, icons, optimization, models | See private gameroblox resource catalog. Search by keyword; select only relevant entry, follow license and verify access. Knowledge references are not automatically runtime assets. |

## Asset registry contract for new reuse
Record one row per used asset or component: `resource_id, file/version, exact path/URL or access class, source author, license/rights, owner, target component/item ID, SHA256/Roblox asset ID when applicable, status (AVAILABLE/REFERENCE ONLY/RESTRICTED/NEEDS REVIEW), test`. Add an issue link if a change requires approval. Do not invent IDs or upload/modify licenses.

**Prioritize reuse:** look up the manifest or one selected note; inspect the small set of matching files; use the source asset directly or an allowed conversion/export. If the asset is not suitable or not licensed for the intended users, mark BLOCKED and request the owner to supply an authorized alternative. Generate a new design/3D only once the gap is proven and Phát approves any new paid usage.

For a permitted pack, use a versioned common location with read access for named engineers, not multiple chat attachments. Keep the pack immutable, reference a manifest/checksum, and hand off only the selected asset/runtime patch. Do not send whole ZIPs or entire Obsidian vault into each prompt. Never copy a proprietary skill or examples to the public repository. A licensed local skill can generate original project output as its terms allow; verify rights on third-party samples separately.
