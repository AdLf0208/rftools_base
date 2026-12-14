# RFToolsBase slice 1 — content (`.hmod`)

The carried content now lives at the package root (`assets/rftoolsbase/**`,
`data/**`) inside the flat SDK `.hmod`, beside `src/`: there is no separate
`content/` package any more (migrated 2026-11-18, see
`notes.md#migration-to-the-sdk-format`). The paths below name the retired
`content/` tree; each file is now the same file at the package root. The
assembler moved to
`ports/_shared/evidence/rftoolsbase/retired-hnmod-0.1.0/tools/assemble_content.py`.

`content/` was generated from the pack jar by
[`tools/assemble_content.py`](../_shared/evidence/rftoolsbase/retired-hnmod-0.1.0/tools/assemble_content.py); rerun it to rebuild.
The jar is `ports/_shared/licence-cache/rftoolsbase-1.21-6.0.11.jar`, SHA-1
`9614bdc1…5aee` (the pack record's own hash). Nothing is invented: models,
textures, blockstate, lang lines, recipes, advancements, loot table and the
`rftoolsbase:shards` tag come out of the jar, re-spelled only where 26.3
differs. The block/item/menu/tab declarations, the item definitions and the
`c:` tags the recipes name are written by the assembler, because a code-
registered 1.21.1 block has no datapack declaration to carry and the prepared
26.3 root ships no `c:` tags.

## Carried from the jar, byte for byte

| File | Why |
|---|---|
| `assets/rftoolsbase/models/block/machine_infuser.json` | the machine's cube model (front `block/infuser`) |
| `assets/rftoolsbase/models/block/machine_frame.json` | the frame's `cube_all` model (the item uses it) |
| `assets/rftoolsbase/models/block/machine_base.json` + `rftools_logicblock.json` | the base's five-pixel-tall model and its parent |
| `assets/rftoolsbase/models/item/{machine_infuser,machine_frame,machine_base,dimensionalshard}.json` | the four item models |
| `assets/rftoolsbase/textures/block/{infuser,+base/machinebottom,+base/machineside,+base/machinetop}.png` | the machine and frame textures |
| `assets/rftoolsbase/textures/item/dimensionalsharditem.png` | the shard |
| `assets/rftoolsbase/textures/gui/infuser.png` | upstream's GUI background — **carried but not drawn** (the menu uses the pin's plain panel) |
| `data/rftoolsbase/recipe/{machine_infuser,machine_frame,machine_base,dimensionalshard}.json` | the four recipes |
| `data/rftoolsbase/advancement/recipes/misc/*.json` | the four recipe unlocks |
| `data/rftoolsbase/loot_table/blocks/machine_infuser.json` | the machine's drop |
| `data/rftoolsbase/tags/item/shards.json` | `#rftoolsbase:shards` = the shard, which the tick tests |

## Patched, because 1.21.1 → 26.3 differs

| File | Patch |
|---|---|
| `blockstates/machine_infuser.json` | the jar lists six `facing` variants; the port's template (`minecraft:stonecutter`, the pin's only menued template) has four, so `facing=up/down` are dropped |
| the four recipes | `{"item": X}` → `"X"`, `{"tag": T}` → `"#T"` (26.3's ingredient form; the 1.21.1 object form is an unknown ingredient) |
| `loot_table/blocks/machine_infuser.json` | the entry's `copy_components` functions are removed (they name mcjtylib's item components, which this port does not have) and the pool gains the **singular typed** `{"type": "minecraft:survives_explosion"}` condition |

## Written by the assembler

| File | What |
|---|---|
| `assets/rftoolsbase/items/*.json` | 26.3 item definitions (`minecraft:model` → the carried item model) for the machine and the three items |
| `data/rftoolsbase/horizon/block/machine_infuser.json` | the block: `minecraft:stonecutter` template, hardness 2.0 / blast 2.0, correct tool, metal sound, full cube |
| `data/rftoolsbase/horizon/item/{machine_frame,machine_base,dimensionalshard}.json` | three items (`minecraft:stick` template, stack 64) |
| `data/rftoolsbase/horizon/menu/machine_infuser_menu.json` | 2 slots, 4 data slots |
| `data/rftoolsbase/horizon/creative_tab/rftoolsbase.json` | `itemGroup.rftoolsbase`, the four entries |
| `data/c/tags/item/{ingots/iron,dyes/blue,stones,glass_blocks}.json` | the convention tags the recipes name (the prepared 26.3 root ships none) |
| `data/minecraft/tags/block/mineable/pickaxe.json` | the machine |
| `assets/rftoolsbase/lang/en_us.json` | the four names, the tab, and upstream's two machine tooltip lines |

## Why the port draws its own screen

The pin's mod menu surface is a plain panel plus slot frames and numeric data
slots, not a texture blit (the same choice `charginggadgets` and `powah` made).
The 180 × 152 panel, the two slot positions and the inventory origin are
upstream's; the energy bar becomes the `energy/capacity FE` line and the two
new data slots (`infusing`, block `infused`) become text.

## Coverage

- One machine: `rftoolsbase:machine_infuser`.
- Three items: `rftoolsbase:machine_frame`, `rftoolsbase:machine_base`,
  `rftoolsbase:dimensionalshard`.
- Four recipes, four advancements, one loot table, one pickaxe tag, four
  convention tags, one creative tab.

## Slice 2 (0.2.3, pin `11cd443`): information screen + infused materials

Carried from the same jar, byte for byte: the `information_screen` blockstate
(four `facing` variants) and its `flatblock` parent model, the block and item
models of the screen and of both infused items, and the four textures
(`block/information_screen`, `block/top`, `item/infuseddiamond`,
`item/infusedenderpearl`). Written for 26.3, following the slice-1 patterns:
the three item definitions, the screen's block declaration (`carved_pumpkin`
template — horizontal `facing`, no menu — with a thin panel shape per facing
and the machine family's iron properties), the two infused item declarations
(`stick` template), the three recipes in 26.3 ingredient form
(`information_screen`: `#c:glass_panes` ×3 / redstone ×2 / `machine_base`;
`infused_diamond`: 8 shards + diamond; `infused_enderpearl`: 8 shards +
`#c:ender_pearls`), the screen's loot table (the jar's, plus the singular
`survives_explosion` condition slice 1 adopted), the three recipe
advancements (the jar's), the two new convention tags (`c:glass_panes` with
the 17 vanilla panes, `c:ender_pearls`), the creative-tab entries, the
pickaxe tag and the lang lines (three names and the screen's two message
lines, from the jar).

The screen's dynamic readout (upstream renders an adjacent powercell's or
RF/FE block's information) is **not** carried: this pin has no handle to read
a neighbour's energy buffer and this port has no powercell surface, so the
block is the carried panel only. Recorded in `notes.md` as
`blocked(no-neighbour-energy-read)`.

- One more block: `rftoolsbase:information_screen`.
- Two more items: `rftoolsbase:infused_diamond`, `rftoolsbase:infused_enderpearl`
  (plain crafting materials in the jar — no data component).
- Three more recipes and advancements, one more loot table, two more
  convention tags; creative tab and pickaxe tag extended.

## Slice 3 (0.2.4, pin `11cd443`): the Smart Wrench (normal mode)

Carried from the same jar, byte for byte: the `smartwrench` item model
(`item/handheld`, texture `item/smartwrenchitem`) and its recipe advancement.
Written for 26.3, following the slice-1 patterns: the item definition
(`stick` template), the recipe in 26.3 ingredient form (`  i`/` l `/`l  `,
`#c:ingots/iron` ×1 + `#c:dyes/blue` ×2 — both convention tags already
declared), the creative-tab entry and the five lang lines (name + header /
gold / info1 / info2, from the jar). The model's texture is the jar's
`smartwrenchitem.png` (455 B).

Not carried (gate in `notes.md`): `smartwrench_select` (mode variant, no jar
recipe), `filter_module`, `crafting_card`, `tablet`, `tablet_filled`,
`manual` — each recorded with its jar evidence and pin surface there.

- One more item: `rftoolsbase:smartwrench` (normal mode only).
- One more recipe and advancement; creative tab extended.

## Slice 4 (0.2.5, pin `11cd443`): the Filter Module (capture + read view)

Carried from the same jar, byte for byte: the `filter_module` item model
(`item/generated`, texture `item/filtermodule`) and its recipe advancement.
Written for 26.3, following the slice-1 patterns: the item definition
(`stick` template), the recipe in 26.3 ingredient form (` h `/`rir`/` p `,
`#c:ingots/iron` ×1 + hopper ×1 + paper ×1 + redstone ×2 — the iron tag was
already declared), the creative-tab entry and the lang lines (name + header /
gold / info, from the jar). The model's texture is the jar's
`filtermodule.png` (304 B).

Behaviour (minimum, gate in `notes.md`): a sneak right-click on a vanilla
chest captures its distinct contents into the held module's
`rftoolsbase:filter` component (mode whitelist, merged counts) and opens a
read view titled `Mode: Whitelist (N entries)`; a plain use reopens that
view from the component. The editable GUI (mode toggle, tags, NBT/damage
matching), sneak-clicking a block to add it, and inventories other than a
chest are not carried — recorded in `notes.md`, not faked.

Not carried: `crafting_card` (census only this slice; next slice), `tablet`,
`tablet_filled`, `manual`, `smartwrench_select` — each recorded with its jar
evidence and pin surface in `notes.md`.

- One more item: `rftoolsbase:filter_module`.
- One more recipe and advancement; creative tab extended.

## Slice 5 (0.2.6, pin `11cd443`): the Crafting Card (craft + store + read)

Carried from the same jar, byte for byte: the `crafting_card` item model
(`item/generated`, texture `item/craftingcard`) and its recipe advancement.
Written for 26.3, following the slice-1 patterns: the item definition
(`stick` template), the recipe in 26.3 ingredient form (`pC`/`rp`, paper ×2 +
redstone ×1 + crafting table ×1, result ×8), the creative-tab entry and the
lang lines (name + header/info, from the jar). The model's texture is the
jar's `craftingcard.png` (533 B).

Behaviour (minimum, gate in `notes.md`): a plain use opens the card's
crafting GUI (vanilla's blockless crafting station); closing it with a
matching recipe grid stores `{recipe, result, result_count, grid}` on the
card's `rftoolsbase:crafting_card` component, items returned unconsumed.
Invalid-grid storage, JEI transfer fill and grid prefill on reopen are not
carried — recorded in `notes.md`, not faked.

Not carried: `tablet`, `tablet_filled`, `manual`, `smartwrench_select` —
each recorded with its jar evidence and pin surface in `notes.md`.

- One more item: `rftoolsbase:crafting_card`.
- One more recipe (result ×8) and advancement; creative tab extended.

## Slice 6 (0.2.7, pin `11cd443`): the Smart Wrench select mode (air toggle)

Carried from the same jar, byte for byte: the `smartwrench_select` item model
(`item/handheld`, texture `item/smartwrenchselectitem`, 440 B). Written for
26.3, following the slice-3 pattern: the item definition (`stick` template),
the creative-tab entry and the lang lines (name + header / gold / info1 /
info2, from the jar). No recipe and no advancement — the jar has neither for
the select item; it is reached only by toggling the normal wrench in air
(upstream `SmartWrenchItem.use`).

Behaviour (minimum, gate in `notes.md`): a plain air use swaps the held
stack between `rftoolsbase:smartwrench` and `rftoolsbase:smartwrench_select`
(the mode is item identity upstream), carrying any
`rftoolsbase:wrench_data` component (the selected master block) verbatim and
announcing the new mode (`Smart wrench is now in focus mode.` / `... wrench
mode.`). Block clicks are consumed as upstream's `useOn` SUCCESS, so only a
true air use toggles; normal-mode rotation on the machine is unchanged.
Selecting/associating a master block is not carried —
`blocked(no-smartwrench-selector-block)`: no block in this port implements
`ISmartWrenchSelector`.

Not carried: `tablet`, `tablet_filled`, `manual` — each recorded with its
jar evidence and pin surface in `notes.md`.

- One more item: `rftoolsbase:smartwrench_select` (no recipe, as in the jar);
  creative tab extended.
