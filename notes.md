# RFToolsBase — port notes (slice 1: the machine family and the Machine Infuser)

Ported from **RFToolsBase 1.21-6.0.11** (`McJtyMods/RFToolsBase`, **MIT**), the
exact ATM10 NeoForge 1.21.1 jar `rftoolsbase-1.21-6.0.11.jar` (SHA-1
`9614bdc12d6c633801b254a983d30dd4cbeb5aee`, byte-identical to the pack's
`modlist.json` entry and Modrinth version `f8Tk2cfj`; provenance in
[`ports/_shared/carry-work/rftoolsbase/SOURCE.md`](../_shared/carry-work/rftoolsbase/SOURCE.md)).
Upstream behaviour was read from branch `1.21_neo`, commit
`4f7e15e64c7eb05365895773aa8f20f78ec4ac15` (2026-06-16, `version=1.21-6.0.11`)
and McJtyLib `1.21_neo` `ef393e608eebc188a6e1decbf110506a55cc0725` — analysis
only, this is a clean-room rewrite. What was read and the numbers extracted:
[`FINDINGS.md`](FINDINGS.md).

**Licence: MIT → rank 0 (permissive).** Local-only until the maintainer
approves publishing (ARCHITECTURE.md §8). Ported now because RFToolsBase is the
core of the RFTools family (five pack mods and XNet declare it required), and it
is the rank-0 `content`/`machines` core mod `precheck-mod.py rftoolsbase`
offers (`DISPATCHABLE`, jar licence MIT, no unported content dependency, no
worldgen in this slice).

Pin **`1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`**, mixins
**`5a64af938ec86b00d53d16a408aabc0038fb3e57`** (schema 6) — the slice-1 build.
**Current format:** the flat **SDK package**, version **0.2.21**, mod API `0.2`, at
Horizon **`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`** / mixins
**`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`** (re-cut from `11cd443` on
2026-12-14 for the Filter Module block-entry slice,
[`## Recut to 7ec3f5b + Filter Module sneak-click-a-block entry`](#recut-to-7ec3f5b--filter-module-sneak-click-a-block-entry-2026-12-14-029);
earlier re-cut from `0a875da` on 2026-12-13,
[`## Recut to 11cd443 + information screen / infused chain`](#recut-to-11cd443--information-screen--infused-chain-2026-12-13-023);
earlier re-pin from `0b14f8a` on 2026-11-21,
[`## Repin to the campaign pin`](#repin-to-the-campaign-pin-2026-11-21-0a875da));
the `.hnmod` container is retired (2026-11-18). The migration is
[`## Migration to the SDK format`](#migration-to-the-sdk-format-2026-11-18-sdk-0b14f8a);
the retired tree is evidence at
`ports/_shared/evidence/rftoolsbase/retired-hnmod-0.1.0/`.

Status: **ported-partial** — slice 1 (the base machine family, the dimensional
shard, and the Machine Infuser with its buffer, slots, infusion cycle, menu,
placement and tooltip) is implemented and was verified in-game at the campaign
pin in a **three-package game** (2026-11-21: the infuser scenario A–G and the two
recipes that name `rftoolsbase:machine_frame`). The gap list below is the rest of
the mod.

## Class + tier and the approach

- **Class:** `content`; **tier:** `machines` (`ports/ledger.csv`,
  `ports/_shared/source-map/atm10-sources.csv`).
- **Approach** (`horizon/docs/modpacks.md`, "What packs need and what runs
  today"): a **machines** shape — a block entity with a server tick, a declared
  energy capability, a container and a menu/screen — plus the carried items,
  assets, recipes and loot. Not a data-only block, and nothing here is `deep`.
- **Carry-over vs agent port:** the models, textures, blockstate, lang lines,
  loot table, recipes, advancements and the `rftoolsbase:shards` tag are carried
  from the jar (`tools/assemble_content.py`, decisions in
  [`CONTENT.md`](CONTENT.md)); the behaviour, the block entity, the container,
  the energy buffer, the tick, the menu, the screen, the tooltip, placement and
  the commands are the agent port.

## What the slice does

- **The machine.** `rftoolsbase:machine_infuser`, a `BaseBlock` on the
  **`minecraft:stonecutter`** template (vanilla's only menued template with a
  horizontal `facing`), standard-iron properties (hardness 2.0 / blast 2.0,
  correct tool, metal sound), placed facing the player, with the jar's own cube
  model and `block/infuser` front texture.
- **The buffer.** 60,000 FE (`infuserMaxRF`), declared through
  `block_entity_energy` (API 142, `Capabilities.Energy.BLOCK`): any side may
  fill it 600 FE a call (`infuserRFPerTick`), nothing may drain it
  (`GenericEnergyStorage(this, true, 60000, 600)` has `canExtract` false). The
  amount is the int `energy` in the block entity's compound.
- **The slots.** Slot 0 takes `rftoolsbase:shards` items (the dimensional shard,
  64 a stack); slot 1 takes one infusable machine (a stack limit of 1) and is
  also the output. Every face reaches both; automation may take from slot 1.
- **The infusion.** `tickServer`: while `infusing > 0` the countdown drops and
  the last tick raises the machine in slot 1 by one level; otherwise, if slot 0
  holds a shard **and** slot 1 holds an infusable machine below 256, `startInfusing`
  spends `(int)(600 * (2 - blockInfused/256) / 2)` FE and one shard and sets
  `infusing = 5`. **The cost comes from the block's own level**, not the item's
  (600 FE at 0, 301 at 255, 300 at 256); the item's level only decides whether
  it can still be raised.
- **The level on the item.** A registered item component
  `rftoolsbase:infused` (API 65), the pin's form of mcjtylib's
  `mcjtylib:infusable`: one int, 0..=256. Placing an infused machine item seeds
  the block's own level (`applyImplicitComponents` → `DefaultInfusable.load`),
  so the placed machine infuses more cheaply; the item's tooltip shows
  `Infused: N%`, as upstream's `BaseBlock.intAddInformation` does.
- **The menu.** `rftoolsbase:machine_infuser_menu` (2 slots, 4 data slots:
  `energy/32`, `capacity/32`, `infusing`, block `infused`), slots at upstream's
  (64, 24) and (118, 24) pixels in its 180 × 152 panel with the player
  inventory at (10, 70); the screen draws the FE line, the block's infused level
  and the countdown as text instead of the energy bar.
- **The family.** `rftoolsbase:machine_frame`, `rftoolsbase:machine_base` and
  `rftoolsbase:dimensionalshard` as items (1.21 registers frame/base as plain
  items, not blocks), with the jar's four recipes and advancements.
- **Harness controls.** `/rftoolsbase info <pos> [nonce]`, `/rftoolsbase energy
  <pos> <amount>`, `/rftoolsbase infused <pos> <amount>`, `/rftoolsbase level
  <pos> <amount>`, `/rftoolsbase held <amount>`. Upstream has no commands (its
  config and GUI are the controls); precedent `/charginggadgets info|energy`,
  `/powah info|set`. The nonce exists so the e2e reads its own reply, not an
  older one in the client's chat.

## Hooks (all stamped; no pending hook is named)

| Hook (API) | Helper | What it does |
|---|---|---|
| `component_types` (65) | `component_types.rs` | registers `rftoolsbase:infused` before content loads |
| `block_entity` (15) | `block_entity.rs` | the machine's block entity |
| `block_entity_ticks` (15) | `block_entity_ticks.rs` | ticks on the server |
| `block_entity_container` (16/17) | `block_entity_container.rs` | two slots, every face in, slot 1 out, the menu type |
| `block_entity_energy` (142) | `block_entity_energy.rs` | the 60,000 FE insert-only buffer |
| `block_entity_tick` (17) | `block_entity_tick.rs` | the five-tick infusion cycle |
| `screen` (19) | `screen.rs` | the menu's two slots and the panel size |
| `screen_draw` (19) | `screen_draw.rs` | FE, infused level and countdown readouts |
| `tooltip` (12) | `tooltip.rs` | the item's `Infused: N%` line |
| `place_block` (14) | `place_block.rs` | an infused item seeds the block it becomes |
| `register_commands` (8) | `register_commands.rs` | the five harness commands |
| `perform_command` (8) | `perform_command.rs` | their bodies |
| `content_root` (raw target) | `embedded_content.rs` | writes the bundle's own content out and loads it |

13 injections (12 named hook points + one raw `content_root` target), 2 modules,
**0 unstamped**.

## Pin facts that shaped this slice

1. **The cost is the block's, not the item's.** `startInfusing` reads
   `this.infusable.getInfusedFactor()` — the block entity's own level — while
   `isInfusable(outputStack)` reads the item's. The first e2e run mixed the two
   (it set the *item* to 255 and expected 301 FE); the runtime now takes both
   and a unit test pins the separation. This is the kind of error a
   differential number check catches and a reading does not.
2. **`native_component`/`native_set_component` (API 65) are the pin's per-item
   data.** The amount lives in the stack's components, survives save/load and
   travels in the inventory packet, so the infused level is a real component,
   not a name suffix.
3. **A block entity's `entity` binding inside `block_entity_tick` is the live
   one.** Writing `entity.nbt` there persists (the e2e reads it back), unlike
   the reverted write a nested `native_with_mod_block_entity` during a tick
   would do; the command path (outside the tick) and the tick binding agree.
4. **`native_server_item_in_tag` is the server-side tag read** (API 63), so the
   shard test is the real `rftoolsbase:shards` tag, not a hard-coded id; the
   content declares that tag.
5. **The infuser block is infusable in 1.20 and not in 1.21.** The 1.20
   registration used `MachineInfuserTileEntity.createBlock()` (`.infusable()`);
   the 1.21 module builds a plain `BaseBlock` and loses the flag, leaving
   RFToolsBase with no infusable block (the machine could only infuse sibling
   mods' machines). The port restores the 1.20 intent — the machine infuses its
   own block item — which is what makes the curve observable in this pack.

## Content (`.hmod`)

`content/` is generated from the jar by
[`tools/assemble_content.py`](tools/assemble_content.py); [`CONTENT.md`](CONTENT.md)
lists every carried and every written file and why. 42 entries: the machine
blockstate (4 facings), the machine/frame/base models, the two item models, six
textures, the 26.3 item definitions, `en_us.json`, the four recipes (26.3
ingredient form), the four advancements, the loot table (singular typed
`survives_explosion`), the `rftoolsbase:shards` tag, the block/menu/tab
declarations, four `c:` convention tags and the pickaxe tag.

## Embedded content (AE2 pattern)

The registry stores **one file per project** (playbook §1.0), so a port with both
halves could not be listed faithfully: an `.hnmod` is code-only and an `.hmod`
is content. This bundle carries its content, as the merged AE2 entry does:

- **`mixins/rftoolsbase/data/rftoolsbase-content.hmod`** is the built
  `content/rftoolsbase.hmod`, byte for byte (15,488 B, `f545dd79…6615`).
  `tools/package.py` packs `data/**` as `mixins/<id>/data/…`, with fixed zip
  timestamps, and refuses a copy that is not byte-identical to the built one.
- **`mixins/rftoolsbase/embedded_content.rs`** (`content_root` HEAD, bindings
  `root`/`enabled`/`dev`) compiles the file in with `native_data!` (API 41),
  writes it to `.horizon-cache/rftoolsbase-embedded-content.hmod` when the copy
  differs, appends it to the dev-mod list and returns its `content_root`; the
  second call stops at its own `dev.contains(&file)` guard (AE2's one-level
  recursion). An unwritable cache logs and `Continue`s instead of failing.

Verified in game with **only the bundle** (`EMBEDDED=1`, no `--dev-mod`): the
whole scenario A–G passes, and the file the helper wrote is byte-identical to
`content/rftoolsbase.hmod`. The control (`CONTROL=1`) launches the same binary
with `.horizon-cache` replaced by a plain file, so the helper refuses its
content: no machine item arrives and `setblock … rftoolsbase:machine_infuser`
leaves `minecraft:air` — the ids are unknown without the embedded file, so the
PASS is not vacuous.

### In-game transcript (quoted from `e2e-embedded.log`)

```
== control: the same game with no embedded content file ==
  without the embedded file: no machine item, the block stayed minecraft:air
  embedded content: 15488 B at /tmp/opencode/rftoolsbase-home.Kz4QfQ/.horizon-cache/rftoolsbase-embedded-content.hmod, identical to content/rftoolsbase.hmod
== C: exactly 600 FE infuses one shard, so the item goes 0 -> 1 ==
  Machine Infuser at [202, 101, 0]: 0/60000 FE, infusing 0/5, block infused 0/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=353 nonce=4
== D: at block level 255 a shard costs 301 FE ==
  Machine Infuser at [202, 101, 0]: 299/60000 FE, infusing 0/5, block infused 255/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=460 nonce=5
== G: an item infused to 100 seeds the block; a shard then costs 482 FE ==
  Machine Infuser at [202, 101, 8]: 118/60000 FE, infusing 0/5, block infused 100/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=835 nonce=9
PASS: … one shard costs 301 FE (600->299) … at item level 256 a shard is refused … an item infused to 100 placed as a block makes a shard cost 482 FE (600->118, 0->1)
EXIT:0
```

This makes the `.hnmod` the single listable artifact of this port; it does not by
itself publish it (licence approval is still required, ARCHITECTURE.md §8).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Review fixes (2026-11-18)

The reviewer's source review of PR #1204 (`var/review-all/1204-rftoolsbase.md`) left one finding;
it is fixed in **0.2.1** (`40048 B`, sha256 `965003c8970f103385f2c8303fbfc72d0f0a3663beddc91e16c8535d1b9429de`).

- **`src/lib.rs:311` — the level-0 `/rftoolsbase info` command accepted arbitrary coordinates and
  revealed both slots' item ids and counts and the target's infusion level with no reach or
  inventory access.** The readout is now gated on the ordinary interaction rules: an operator (or
  the console) reads any machine, a player only one within `runtime::READ_REACH` (6 blocks, the
  vanilla interaction reach plus slack), and any other non-operator source nothing. Test:
  `runtime::tests::only_an_operator_or_a_nearby_player_reads_a_machine`.

Two harness facts were found while making the in-game leg green (both are scenario fixes, not
assertion changes): `/rftoolsbase held` wrote through `ItemPlace::PlayerHand` and answered success,
so the level is now written to the selected inventory slot and read back
(`player.set_inventory_slot`), and the placement step selected `--item`'s *first* machine stack in
the hotbar instead of the infused one (`ctl place` now uses the held, infused stack, in survival so
the placement consumes it).

**In-game leg:** `ports/tools/launcher-game.sh run rftoolsbase` → `PASS` + `E2E EXIT:0`, control
`FAIL: the machine item did not register` + `EXIT:1`, recorded in
`ports/_shared/evidence/rftoolsbase-e2e/`.

## Verification

Pin **`1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`**, mixins
**`5a64af938ec86b00d53d16a408aabc0038fb3e57`** (schema 6); checkouts
`ports/_shared/pins/horizon-1d63e0a` and `.../horizon-mixins-5a64af9`. Every
build/test/e2e ran through `ports/tools/build-slot.sh` with
`CARGO_INCREMENTAL=0`; no bare cargo, no `--target-dir`. Evidence:
`ports/_shared/evidence/rftoolsbase/`.

| Step | Evidence | Result |
|---|---|---|
| runtime TDD (red) | `test-red.log` | **0 passed, 14 failed** — every body `todo!()` |
| runtime tests (green) | `test-green.log` | **14 passed**, 0 failed |
| fmt | `fmt.log`, `fmt-helper.log` | `cargo fmt --all -- --check` and `rustfmt --check mixins/rftoolsbase/*.rs` both exit 0 (empty output) |
| clippy | `clippy.log` | `--all-targets --locked --offline -- -D warnings`, exit 0, `Finished dev profile` |
| stage | `stage.log` | `stage_changed: true`, 2 modules, 13 injections |
| check | `horizon-check.log` | `cargo_exit: 0`, **0 warnings** |
| embedded test | `horizon-test.log` | `test result: ok. **14 passed**; 0 failed; 1240 filtered out` |
| fast build | `horizon-build.log` | `cargo_exit: 0`, 0 warnings |
| e2e | `e2e.log` | **PASS**, `EXIT:0` |
| fail-capability | `e2e-selftest.log` | `SELFTEST=1` → **EXIT:1** (`the machine holds 0 FE, expected 600`) |
| e2e, one file only (`EMBEDDED=1`, no `--dev-mod`) | `e2e-embedded.log` | **PASS**, `EXIT:0`; the control leg (same binary, `.horizon-cache` unusable) shows the ids unknown |
| embed fail-capability | `e2e-embedded-selftest.log` | `SELFTEST=1 EMBEDDED=1` → **EXIT:1** |
| log checker | `check-e2e-logs.py rftoolsbase --strict` | `logs=4 ok=4 missing-exit=0 bad-exit=0` |
| `.hmod` build/check | `package-hmod.log` | 15,488 B, `f545dd79…6615`, 42 entries, “no code: content only” |
| `.hnmod` (content embedded) | `package-hnmod.log` | 24,746 B, `fa10a947…f6c8`, 18 entries incl. `mixins/rftoolsbase/data/rftoolsbase-content.hmod` |
| `cargo horizon-mod check --kind native-mod` | `package-hnmod.log` | exit 0, `native-mod … for 26.3` |
| load-check | `hmod-load.log` | **PASS** with `--dev-mod <the .hmod>` on the shared unmodded game; the same ids unknown without it (`block: minecraft:air`) |

Both packages were rebuilt a second time and reproduced their SHA-256 exactly
(15,488 B / `f545dd79…6615`; 24,746 B / `fa10a947…f6c8`).

### In-game transcript (quoted from `e2e.log`)

```
== A: a machine placed from its item is empty ==
  Machine Infuser at [202, 101, 0]: 0/60000 FE, infusing 0/5, block infused 0/256, shard empty, target empty, t=181 nonce=1
== B: 599 FE is one short of the 600 a shard costs ==
  Machine Infuser at [202, 101, 0]: 599/60000 FE, infusing 0/5, block infused 0/256, shard rftoolsbase:dimensionalshard x1, target rftoolsbase:machine_infuser x1 infused 0, t=283 nonce=3
== C: exactly 600 FE infuses one shard, so the item goes 0 -> 1 ==
  Machine Infuser at [202, 101, 0]: 0/60000 FE, infusing 0/5, block infused 0/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=353 nonce=4
== D: at block level 255 a shard costs 301 FE ==
  Machine Infuser at [202, 101, 0]: 299/60000 FE, infusing 0/5, block infused 255/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=460 nonce=5
== E: at item level 256 a shard and 600 FE do nothing ==
  Machine Infuser at [202, 101, 0]: 600/60000 FE, infusing 0/5, block infused 0/256, shard rftoolsbase:dimensionalshard x1, target rftoolsbase:machine_infuser x1 infused 256, t=567 nonce=6
== F: a non-shard in the shard slot does nothing ==
  Machine Infuser at [202, 101, -4]: 600/60000 FE, infusing 0/5, block infused 0/256, shard minecraft:dirt x1, target rftoolsbase:machine_infuser x1 infused 0, t=686 nonce=7
== G: an item infused to 100 seeds the block; a shard then costs 482 FE ==
  Machine Infuser at [202, 101, 8]: 0/60000 FE, infusing 0/5, block infused 100/256, shard empty, target empty, t=749 nonce=8
  Machine Infuser at [202, 101, 8]: 118/60000 FE, infusing 0/5, block infused 100/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=835 nonce=9
PASS: a fresh machine is empty; 599 FE is one short of a shard's 600; exactly 600 infuses one shard and raises the item 0->1; at block level 255 a shard costs 301 FE (600->299) while the item still goes 0->1; at item level 256 a shard is refused; a non-shard is refused; and an item infused to 100 placed as a block makes a shard cost 482 FE (600->118, 0->1)
EXIT:0
```

The run is fail-capable three ways: `SELFTEST=1` flips C's assertion and exits
1; B, E and F are controls that must not change a number (599 FE, an item at
256, a non-shard); and the embedded control shows the ids unknown without the
package. G is the differential: the same 600 FE infuses a level-0 block for 600
and a level-100 block for 482, and the item's own level does not move the price.

### Packaged artifacts

| File | Size | SHA-256 | Entries |
|---|---:|---|---:|
| `content/rftoolsbase.hmod` | 15,488 B | `f545dd79ec631d471272548fc027d59b4c00b11bdc0ade65058f12cfabaa6615` | 42 |
| `rftoolsbase.hnmod` | 24,746 B | `fa10a94738c65e787a55de1eece435c74d3ee90014f01f8d32b66f28857ff6c8` | 18 |

The `.hnmod` carries the content mod as
`mixins/rftoolsbase/data/rftoolsbase-content.hmod` (15,488 B, the same SHA-256),
so it is the single artifact a registry entry needs.

### Campaign gates at this touch

- `python3 ports/tools/precheck-mod.py rftoolsbase` → exit 0, `DISPATCHABLE`,
  jar licence MIT (rank 0).
- `python3 ports/tools/check-e2e-logs.py rftoolsbase --strict` → 4/4.
- `python3 ports/tools/upstream_ready.py rftoolsbase` → blocked on the ledger
  status (`pending`, the orchestrator records `ported-partial`) and this
  `Skills:` line, which is present; nothing about the artifact, the pin or the
  logs is a blocker.
- `tools/test_template.py` and `tools/test_stage.py` are the inherited scaffold
  fixtures; they do not apply to this bundle (the template test needs
  `native-hooks.json` in a no-catalog workspace and the stage test drives the
  old `ports/horizon` layout). They are kept unmodified so the scaffold stays
  comparable with `ports/_template`; the real ladder above is the evidence.

## Deviations and gaps (slice 1)

1. **The infuser's block is infusable.** Its 1.21 registration drops upstream's
   `.infusable()` flag (1.20's `createBlock()` sets it). Restored on purpose, so
   the machine has a target and the cost curve is observable; the item's own
   level only decides whether it can be raised (as upstream).
2. **`facing` is horizontal (4 values).** `minecraft:stonecutter`, the pin's
   only menued template, has four; upstream's `BaseBlock` faces all six ways, so
   placing a machine facing up/down is lost (the blockstate drops those two
   variants). Recorded rather than faked.
3. **`rftoolsbase:infused` is a component, not `mcjtylib:infusable`.** The
   library's component namespace does not exist in this tree; the port's own
   component carries the same int and is read by the same rules. Other RFTools
   mods' machines are not in this port, so only this machine's items carry it.
4. **A broken machine loses its FE and its slots.** Upstream's loot table copies
   mcjtylib's `item_energy`/`item_inventory` components onto the drop; the pin
   has no loot-function hook for a mod block's drop, so the drop is the plain
   block item and the two slots spill through the engine's container handling.
5. **The block's level is stored in the block entity, not a component.** As
   upstream (`DefaultInfusable.save/load`), so breaking the machine also loses
   its infused level; placing an infused item seeds it.
6. **No GUI texture or bars.** The carried `textures/gui/infuser.png` is not
   drawn: the menu uses the pin's plain panel and slot frames, and the energy bar
   becomes the `FE` and `infused` text lines. No hover tooltip inside the menu.
7. **No per-slot insert rules.** Upstream refuses a non-shard in slot 0 and a
   non-infusable item in slot 1 at `insertItem`; here both slots accept any
   item and the **tick** refuses what it cannot use (a non-shard sits in slot 0
   doing nothing, a machine at 256 sits in slot 1 doing nothing). The
   menu-slot-rules hook cannot reach a bundle.
8. **A stack of more than one in slot 1 is treated as one machine item**
   (upstream limits slot 1 to one). `ctl container`/the menu put one there; a
   hopper could put more and only the first is raised, one level per five ticks.
9. **No config file.** The four numbers are constants (the upstream defaults
   256 / 600 / 60,000 / 600); `config/` is not created.
10. **No particles, sounds, `lit`-style visuals or comparator output**, and no
    hopper automation test (the faces are declared, but only `ctl container`
    drove them).
11. **Block-to-block FE transfer is not exercised**: this build has one energy
    block, so the `Capabilities.Energy.BLOCK` insert path is declared and set
    through `/rftoolsbase energy` but no neighbour filled it.
12. **Not carried:** the three dimensional-shard ores and their worldgen
    (worldgen-last), `information_screen`, `security_manager`, `infused_diamond`
    / `infused_enderpearl`, the tool items (`smartwrench`, `smartwrench_select`,
    `filter_module`, `crafting_card`, `tablet`, `tablet_filled`, `manual`) and
    the Patchouli guide (unmapped library).

## Provenance (upstream analysis)

Repository `https://github.com/McJtyMods/RFToolsBase`, branch `1.21_neo`, commit
**`4f7e15e64c7eb05365895773aa8f20f78ec4ac15`** (2026-06-16,
`version=1.21-6.0.11`); McJtyLib `1.21_neo`
`ef393e608eebc188a6e1decbf110506a55cc0725`. Files read and behaviour extracted:
[`FINDINGS.md`](FINDINGS.md); the jar stays as licence evidence in
`ports/_shared/licence-cache/rftoolsbase-1.21-6.0.11.jar`. Both shallow clones
were deleted after the findings were written. Clean-room rewrite: no Java was
copied or translated and no jar was decompiled.

## Review repairs (PR #597)

The reviewer's blocking item is staging (the pinned artifact absent from the
registry release/staging and HTTP 404), which is the orchestrator's
(horizon-mods#686). The additional source-review item — *"Neither the native
archive nor its nested content archive contains LICENSE/NOTICE … Include the
original notice in the artifact"* — is fixed: `mixins/rftoolsbase/LICENSE` and
`NOTICE.md` travel inside the `.hnmod`, and both sit at the embedded content
archive's root. The stale audit tooling the reviewer flagged (`tools/audit/src/main.rs`
rejecting the cancellable embedded-content injection, and the one-injection
counts in `test_stage.py`/`test_template.py`) is repaired the same way as
`elevatorid`'s.

### Verification after the repairs

- Artifact: `rftoolsbase.hnmod`, 27,289 B, SHA-256 `fdc79718d95218ad35e54d7da2af178354e52d3cbc499cb31fc6b9c83cfb1bcc` (rebuilt twice, identical bytes; `tools/package.py`; the embedded content equals `content/rftoolsbase.hmod`).
- `python3 ports/tools/upstream_ready.py rftoolsbase` and `check-skills.py --notes ports/rftoolsbase`: exit 0.

## Migration to the SDK format (2026-11-18, SDK `0b14f8a`)

Horizon's mod-API merge (#16941, launcher ≥ 0.2.70) retired the `.hnmod` container (#17992), and
the registry closed this port's submission (PR **#823**) with *"republish this as a native `.hmod`
with the SDK from the next Nightly"*. The port is now **one flat package** that carries both halves.

- **Pin:** Horizon **`0b14f8acfd97fa2c750e42795249dcc981178ca4`** (nightly 2026-11-18), horizon-mixins
  **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, mod API **`0.2`**, game 26.3. The SDK is fetched
  into `.horizon/sdk/` by any `cargo horizon-mod` command and is never packed.
- **Version:** the port's own **0.2.0** (the retired bundle was 0.1.0; the old content half
  declared 0.1.0 too, and would have had to move anyway).
- **Class + tier unchanged:** class **content**, tier **machines** — the same block entity, FE
  buffer, two slots, menu, server tick and carried content, over the same pure runtime. No feature
  is added or removed by the migration.

### File map — created

| Path | What it holds |
|---|---|
| `horizon-mod.toml` | the only manifest and the only identity: `id = "rftoolsbase"`, `version = "0.2.0"`, `api = "0.2"`, `side = "both"`, `capabilities = ["registries"]`, `[native]` pinned to `0b14f8a` / `e59da90` |
| `Cargo.toml` | one crate; the only dependency is `horizon-mod-api` from `.horizon/sdk/` (no `rust-version`: the scaffold declares none) |
| `src/lib.rs` | the one `#[mod_api::horizon_mod] impl Hooks` (`register`, `component_types`, `register_commands`, `run_mod_command`), the `MachinePart` (`BlockPart` + `BlockEntityPart`: ticks, tick, screen, screen_draw), the `MachineItem` (`ItemPart`: tooltip, on_block_placed_by), the NBT/command/transaction glue and 7 glue tests |
| `src/runtime.rs` | the retired `mixins/rftoolsbase/runtime.rs`, **byte-identical** (`cmp` clean, SHA-256 `e6ffec7f164f65f0c641cca183b9fae8b420ed139b80ab45d92b0dcea1064425`); its 14 tests ran green before any glue existed, and `cargo test runtime::` re-runs them alone (`14 passed; 7 filtered out`) |
| `assets/rftoolsbase/**` | the carried assets, `cmp`-clean from the retired `content/assets/` |
| `data/**` (`rftoolsbase/`, `c/`, `minecraft/`) | the carried data, `cmp`-clean from the retired `content/data/` |
| `rftoolsbase.hmod` | the delivered package, port root, 39,218 B, SHA-256 `f754cd0db35461e6617f65db031efdf9c6a85151c4238e8c6394cbc18204ac20`, 49 entries |
| `.gitignore` | `/target`, `/.horizon`, `/Cargo.lock` |

### File map — deleted (and where it went)

| Deleted | Why | Where it went |
|---|---|---|
| `mixins/rftoolsbase/` (`horizon-mixin.toml`, `runtime.rs`, `support.rs`, 13 per-hook helpers, `data/rftoolsbase-content.hmod`) | the container, the plan/injection schema and the per-hook helper files are not part of any SDK package; `runtime.rs` moved to `src/`; the hook bodies became two Parts, three registrar declarations and two `Hooks` methods | `ports/_shared/evidence/rftoolsbase/retired-hnmod-0.1.0/mixins/` |
| `rftoolsbase.hnmod` (27,289 B) | unloadable on launcher ≥ 0.2.70 | same folder |
| `content/` (its `horizon-mod.toml`, `rftoolsbase.hmod` 15,488 B, `target/`) | a second package; the flat package carries `assets/` and `data/` itself | `assets/` + `data/` at the package root; the rest to the evidence folder |
| `compatibility.json` | `[native]` in `horizon-mod.toml` is the pin | evidence folder |
| `rust-toolchain.toml` | not part of any new package; the pin decides the toolchain | evidence folder |
| `Cargo.toml`, `Cargo.lock` (the old runtime crate) | replaced by the one SDK crate; the old lock carried the retired workspace | evidence folder |
| `tools/horizon.py`, `package.py`, `package.sh`, `build.sh`, `ladder.sh`, `assemble_content.py`, `add-notices.py`, `test_stage.py`, `test_template.py`, `hmod-load.sh`, `audit/` | the staged/mixin build machinery, the `.hnmod` packer, the content assembler, the stampers and the content-only load check; none applies to a package that is code *and* content at once | evidence folder |

**Kept on purpose:** `tools/e2e.sh` (its assertions are format-independent; the header now says
it needs a launcher-built game and the two embedded-content legs are gone), `tools/parse_info.py`
(the e2e's line parser), `FINDINGS.md`, `CONTENT.md`, `PLAN.md`, `LICENSE`, `LICENSE-NOTICE.md`
(both travel inside the `.hmod`), `README.md`/`VALIDATION.md` (rewritten for the flat layout —
`README.md` is packed, so a stale one would ship), this file.

**The embedded content is gone.** The retired bundle wrote its content half to
`.horizon-cache/` from a `content_root` injection (the AE2 pattern) because the registry kept one
file per project. The flat SDK package carries `assets/` and `data/` **inside its own `.hmod`**, so
that injection, the `native_data!` blob, the cache write, its control leg and the second package are
all deleted — the migration's biggest simplification.

### Helper → hook table (the retired 13 injections, and where each lives now)

| Retired (`.hnmod`) | SDK 0.2 | Where |
|---|---|---|
| `hook = "component_types"` + `component_types.rs` (API 65) | **`Hooks::component_types`**: `event.types.push("rftoolsbase:infused")` | `impl Hooks for Mod` |
| `hook = "block_entity"` + `block_entity.rs` (API 15; returned `Some((id, Compound::new()))`) | **no hook**: `r.block_entity_type("machine_infuser").blocks(&["rftoolsbase:machine_infuser"]).build()` declares the entity, and a declared type starts with an empty compound — the same state the helper seeded | `impl Hooks::register` |
| `hook = "block_entity_ticks"` + `block_entity_ticks.rs` (API 15) | **`BlockEntityPart::block_entity_ticks`**, `event.ticks = true` | `impl BlockEntityPart for MachinePart` |
| `hook = "block_entity_container"` + `block_entity_container.rs` (API 16/17) | **`r.block_container(&block, ModContainer { … })`**: two slots, all faces reaching both, slot 1 out, mod menu | `impl Hooks::register` |
| `hook = "block_entity_energy"` + `block_entity_energy.rs` (API 142) | **`r.block_energy(&block, ModEnergyBuffer { … })`**: 60,000 FE, 600 a call, insert-only; the amount stays the `energy` int | `impl Hooks::register` |
| `hook = "block_entity_tick"` + `block_entity_tick.rs` (API 17) | **`BlockEntityPart::block_entity_tick`**: `event.entity.nbt/items/data`, `event.pos`; answers `Unchanged` when nothing moved | `impl BlockEntityPart for MachinePart` |
| `hook = "screen"` + `screen.rs` (API 19) | **`BlockEntityPart::screen`** returning `Screen { 180 × 152, slots (64,24) and (118,24), inventory (10,70) }` | `impl BlockEntityPart for MachinePart` |
| `hook = "screen_draw"` + `screen_draw.rs` (API 19) | **`BlockEntityPart::screen_draw`**: `event.draw.text(…)` at the same three positions | same |
| `hook = "tooltip"` + `tooltip.rs` (API 12) | **`ItemPart::tooltip`**, attached to the machine item; `event.lines.push((Text::literal(…), 0xFFFF_FF55))` | `impl ItemPart for MachineItem` |
| `hook = "place_block"` + `place_block.rs` (API 14) | **`ItemPart::on_block_placed_by`**: the item's block was placed; write `infused` into the block entity's compound | same |
| `hook = "register_commands"` + `register_commands.rs` (API 8) | **`Hooks::register_commands`** with `Command::new` / `Command::op`; the nonce is an optional `[nonce:word]` | `impl Hooks for Mod` |
| `hook = "perform_command"` + `perform_command.rs` (API 8, split the raw line) | **`Hooks::run_mod_command`** returning `Flow`: typed `BlockPos` / `Integer` arguments, no string parsing | same |
| `[[injection]] embedded-content` (`content_root` HEAD) | — (content ships in the package) | — |

### What the glue converts, and why each conversion is not a behaviour change

- **The shard test.** `game.native_server_item_in_tag(stack, "rftoolsbase:shards")` became
  `host.tags().key(&Identifier::parse("rftoolsbase:shards"))` + `Tags::is_in_tag(stack.item(), key)`
  — the same merged item tag, resolved by name each tick (the tag key is retained once resolved).
- **The infused component.** `game.native_component`/`native_set_component` became
  `stack.components().and_then(|p| p.as_nbt().get(…))` and `stack.apply_components(&patch)`; the
  component id is still registered in `component_types` before content loads, so the content's
  items load under the same id.
- **The item writes.** `native_with_mod_block_entity` (a write outside the tick) became a
  `host.transaction`: `BlockEntityRef::set_item_slot` for slot 1 (`/rftoolsbase infused`) and
  `ItemPlace::PlayerHand{…}.edit` for the held stack (`/rftoolsbase held`), both journaled.
- **The block's state writes.** `entity.nbt` in the tick is still the saved compound; the commands
  read `BlockEntityRef::data` and write it back with `replace_data`. The retired
  `game.world.modified.insert(…)` (`setChanged`) has no equivalent and is not needed: the tick
  answers `Changed` only when it did something, which is the engine's own dirtying rule.
- **`native_feedback`** became `host.commands().feedback(Text::literal(…))`, which honours the
  source's silence and a swapped-in player, as before.
- **`native_text`** became `ScreenDrawEvent::draw.text(…)`; positions and the grey are unchanged.
- **The block's own level** is still the `infused` int in the block entity's compound, seeded on
  placement from the item's `rftoolsbase:infused` component. The retired `block` id test in
  `on_place` is unnecessary: the Part is attached to the machine item, so the hook hears only it.

### Build and check (verbatim)

`build-slot.sh` speaks the retired tool, so `cargo horizon-mod` runs **directly in the port**, with
`BUILD_LOCAL=1` (the second machine has no such path and `cargo horizon-mod` needs the port's own
`.horizon/sdk/`) and `CARGO_INCREMENTAL=0`; only the compile steps went through a slot.

```sh
# 0. the SDK must be fetched before anything compiles (`cargo test` alone fails on a missing
#    `.horizon/sdk/api/crates/horizon-mod-api/Cargo.toml`)
cd ports/rftoolsbase && cargo horizon-mod build
# 1. the pure runtime, before any glue existed
CARGO_INCREMENTAL=0 cargo test                       # → 14 passed
# 2. glue + all tests, lints, formatting
CARGO_INCREMENTAL=0 cargo test                       # → 21 passed (14 + 7)
CARGO_INCREMENTAL=0 cargo clippy --all-targets -- -D warnings   # → 0 warnings
cargo fmt --check                                    # → clean (never --all)
# 3. package, then the registry's own checks on the delivered file
rm -f Cargo.lock
CARGO_INCREMENTAL=0 cargo horizon-mod build           # → Built ./target/horizon-mod/rftoolsbase.hmod
cp target/horizon-mod/rftoolsbase.hmod ./rftoolsbase.hmod
cargo horizon-mod check rftoolsbase.hmod              # → CHECK_EXIT:0
cargo horizon-mod fits rftoolsbase.hmod --build nightly  # → "0b14f8a  made for", FITS_EXIT:0
sha256sum rftoolsbase.hmod
```

Measured (evidence `ports/_shared/evidence/rftoolsbase/sdk-0b14f8a/`): **21 passed**; clippy 0
warnings; `fmt --check` clean; package **39,218 B**, SHA-256
`f754cd0db35461e6617f65db031efdf9c6a85151c4238e8c6394cbc18204ac20`, **49 entries**; rebuilt a second
time from the same sources (`Cargo.lock` removed and `.horizon/sdk/` left in place) → the **same
bytes**; `check` and `fits` both exit 0:

```
rftoolsbase 0.2.0 (native-mod, format native-1/0b14f8acfd97fa2c750e42795249dcc981178ca4/e59da9094f0c2fdda6c627fe9eff22dec6a906f0, for 26.3)
  39218 bytes, SHA-256 f754cd0db35461e6617f65db031efdf9c6a85151c4238e8c6394cbc18204ac20, unsigned
RFToolsBase:
0b14f8a  made for
```

The package's `uses.json` (354 entries) names the surface the glue actually uses — the Parts'
hooks `hook:block_entity_ticks`, `hook:block_entity_tick`, `hook:screen`, `hook:screen_draw`,
`hook:tooltip`, `hook:on_block_placed_by`, the global `hook:component_types`,
`hook:register_commands`, `hook:run_mod_command`; the registrar calls
`method:DefaultCapabilitiesRegistrar::block_energy` / `::block_container`,
`handle:Registrar::block_entity_part`, `handle:BlockEntityTypeBuilder::blocks` / `::build`; and
the handles
`BlockEntityRef::data` / `::replace_data` / `::item_slot` / `::set_item_slot`,
`Tags::is_in_tag`, `ItemPlace::edit`, `LevelRef::game_time`, plus the content half's
`hook:blocks` / `hook:items` / `hook:command` (the carried `horizon/block`, `horizon/item` and
`horizon/menu` declarations).

### Traps this migration cost

1. **Delete the old layout before the first build.** The project root may hold only package paths;
   `mixins/`, the `.hnmod` and `content/` moved to evidence first.
2. **`cargo test` cannot fetch the SDK.** `.horizon/sdk/api/crates/horizon-mod-api` does not exist
   until one `cargo horizon-mod build` (or `new`/`hooks`) has run in the port.
3. **`build-slot.sh run` forwards to the second machine, which has no such path.** `BUILD_LOCAL=1`
   keeps the step local, and the runner does **not** `cd` into the port: wrap every command.
4. **`cargo fmt --all --check` reads the fetched SDK** (a path dependency) and reports its
   `build.rs` diffs. Use plain `cargo fmt` / `cargo fmt --check`; it leaves `runtime.rs` alone
   (`cmp` confirmed after every glue edit).
5. **`Cargo.lock` is packed and changes the artifact.** Any `cargo test`/`clippy` writes one;
   `rm -f Cargo.lock` right before the build, and `/Cargo.lock` in `.gitignore`.
6. **A 38-char hash reads as missing pins** (`native requires game and exact revisions`). Both
   commits are 40 hex, and the mixins commit is `e59da9094f0c…`, **not** the retired campaign pin
   `5a64af93…`.
7. **`cargo horizon-mod check` with no file checks wasm**, not the package (`can't find crate for
   'core'`). Always `check <file.hmod>`; `cargo check`/`test` are for the native build.
8. **`capabilities = ["registries"]` is required** even where it reads as a claim; the schema has
   exactly that value. Here it is also true (a block entity type, a menu and a component).
9. **`BlockEntityPart: BlockPart`** — one type answers both, so an empty `impl BlockPart for
   MachinePart {}` is needed beside the `BlockEntityPart` impl, and both need
   `#[mod_api::horizon_part]`.
10. **`host.levels()` is a `ServerHost` service, not a `Host` one** (`E0599: no method named
    levels`). `placed_level` therefore takes `&dyn ServerHost`; the `Host`-only reads stay
    `Host`.
11. **`Registrar::item_part` takes the `ItemKey` by value**, not by reference (`E0308` in the
    first draft).
12. **Handle writes are `&mut dyn ServerHost` methods, reads are `&dyn Host` ones.** Inside
    `host.transaction(…)`, `BlockEntityRef::set_item_slot` returns `Result<bool, _>`, so the
    transaction yields `bool` directly — not a nested `Result` (the first draft assumed nesting).
13. **Do not pass a borrowed read into `feedback(host, …)`** (`E0502`: `*host` is borrowed both
    mutably and immutably). Compute the line into a `String` first.
14. **Clippy `too_many_arguments`** on the eight-argument info formatter; the three state numbers
    are now one tuple.
15. **A `Vec` array literal is not `Copy`** in a test (`E0277`); use `array::from_fn` for the six
    faces.
16. **`BlockEntityView::id()` is the block entity *type* id**, and the Part dispatch already
    filters on it, so the tick needs no id test. The declared type happens to share the block's
    name (`rftoolsbase:machine_infuser`) because the machine is the family's only entity.
17. **The retired raw command parsing is gone.** `run_mod_command` gets typed arguments, so
    `parse_pos`/`parse_pos_amount` disappeared; the e2e's `parse_info.py` still parses the reply
    line, unchanged.
18. **The build packs root `README.md`.** Documentation travels inside the package, so a stale
    description of the retired layout would ship; `README.md` and `VALIDATION.md` were rewritten
    before the recorded build.
19. **The e2e could not be re-run here.** It needs a launcher-built game
    (`horizon-launcher native-build . --instance <i> --trust-native-code`) and `horizon-launcher`
    is not installed. `tools/e2e.sh` keeps its assertions and lost only the embedded-content legs.

### Gaps after the migration

1. **No in-game run at `0b14f8a`.** The shared binaries are at `1d63e0a5`/`41f822b6` and no
   launcher is installed, so the behaviour's last in-game proof is the 0.1.0 `.hnmod` run. What is
   proved here: the runtime is byte-identical and its 14 tests pass, the glue type-checks against
   the pinned API crate, and the package passes `check` and `fits`. **This is why the port stays
   `ported-partial`.**
2. **The menu is unverified at this pin.** `ModContainer::menu` carries the content's own
   `rftoolsbase:machine_infuser_menu` (declared in `data/rftoolsbase/horizon/menu/`,
   `slots = 2`, `data_slots = 4`); whether the game resolves a mod menu id for a mod block here is
   a gameplay fact the e2e must show (the retired `.hnmod` opened it).
3. **The placement seeding is unverified.** `on_block_placed_by` writes `infused` into the block
   entity's compound; if the entity did not exist yet at that moment, scenario G would fail (it
   would cost 600 FE instead of 482). It is the closest SDK position to
   `applyImplicitComponents`, and the retired `place_block` hook confirmed the timing there.
4. **The screen text colour is unverified.** `DrawContext::text` takes `0xAARRGGBB` and the port
   passes `0xFF40_4040`; the retired API took `0x404040` through `native_text`. The positions and
   strings are unchanged, but only an offscreen screenshot can prove the colour.
5. **The two command item writes are unverified in game** (`set_item_slot` in a transaction, and
   `ItemPlace::edit` for the held stack). The retired path used `native_with_mod_block_entity` and
   the same stack edits.
6. **Everything the slice did not implement stays a gap** (the three shard ores and their
   worldgen, `information_screen`, `security_manager`, `infused_diamond`/`infused_enderpearl`, the
   tool items and the Patchouli guide) — see the slice-1 gap list above, unchanged.

### Changelog for the resubmission

> Supersedes **#823**, closed because Horizon retired `.hnmod` (#17992). Changes: one flat SDK
> package with `api = "0.2"` and `[native]` pinned to `0b14f8a`/`e59da90`; the thirteen retired
> injections became one `impl mod_api::Hooks` (`register` declaring the machine's block entity type,
> its 60,000 FE domain and its two slots; `component_types` for `rftoolsbase:infused`;
> `register_commands`/`run_mod_command` for `/rftoolsbase info|energy|infused|level|held`), one
> `BlockEntityPart` (ticks, the infusion tick, the screen and its readouts) and one `ItemPart` (the
> `Infused: N%` tooltip and the level a placed item seeds); the carried block, items, menu, tab,
> models, textures, lang, recipes, loot, advancements and tags now ship **inside the same
> `.hmod`** (`assets/`, `data/`), so the AE2 embedded-content workaround and its control leg are
> gone; the item component is read and written with `ItemStack::components`/
> `apply_components`, the block's saved state with `BlockEntityRef::data`/`replace_data`/`set_item_slot`
> in a transaction, and the shard test with `Tags::is_in_tag`; `runtime.rs` and its 14 tests are
> unchanged. Version 0.2.0.

## Repin to the campaign pin (2026-11-21, `0a875da`)

### Why

`rftoolsstorage` 0.2.5 had to record **`blocked(rftoolsbase:machine_frame)`** for its own
`storage_scanner` recipe (`ToT` / `gFg` / `ToT`, `F = rftoolsbase:machine_frame`), and
`rftoolspower` 0.1.1's phase M proved the same block in `cTc` / `cFc` / `cTc` crafts nothing. Both
packages are at the campaign pin; this port still declared `0b14f8a`, and
`ports/tools/launcher-game.sh check_pins` **refuses a game whose packages disagree on
`[native] horizon`**. So no two-mod RFTools leg could exist, and no child's recipe that names the
frame could be crafted anywhere. Moving this port to the pin is what makes the family buildable as
one game.

### What changed

- `[native] horizon` → **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`**; mixins stay
  `e59da909…`; version **0.2.2** in `horizon-mod.toml` **and** `Cargo.toml` (the launcher reuses a
  native build whose manifest is unchanged, so the bump is what forces a fresh compile).
- **`.horizon/sdk` deleted** before the first build (HANDOVER §9d.17a: a repin alone leaves the old
  surface cached). `cargo horizon-mod build` answered
  `SDK 0a875da (build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a) in ./.horizon/sdk`.
- **No source change.** `src/runtime.rs` and `src/lib.rs` are byte-identical to 0.2.1; `README.md`
  was updated (it is packed, so it must not describe the old pin).
- `tools/e2e-craft.sh` is new (the three-package craft differential); `tools/e2e.sh` now honours
  `E2E_TMP` for its scratch home and socket (it used `/tmp` unconditionally).

### Ladder (all in `build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`)

| Step | Command | Evidence | Result |
|---|---|---|---|
| SDK | `rm -rf .horizon/sdk && cargo horizon-mod build` | `sdk-0a875da/sdk-build-1.log` | `SDK 0a875da (build 0a875da91…)` |
| tests | `cargo test` | `sdk-0a875da/sdk-test.log` | **22 passed**, 0 failed (14 runtime + 8 glue) |
| clippy | `cargo clippy --all-targets -- -D warnings` | `sdk-0a875da/sdk-clippy.log` | exit 0, **0 warnings** |
| fmt | `cargo fmt --check` (not `--all`) | `sdk-0a875da/sdk-fmt.log` | `FMT_EXIT:0` |
| package | `rm -rf target/horizon-mod && rm -f Cargo.lock && cargo horizon-mod build`, twice | `sdk-build-final1.log`, `sdk-build-final2.log` | **40,089 B**, SHA-256 `4e09f4f800aafaa4f6cc511a2b2781bf1c297484941668d67d9dbe3d831fed20`, **49 entries**, `CMP:identical`, no packed `Cargo.lock` |
| check | `cargo horizon-mod check rftoolsbase.hmod` | `sdk-check.log` | `CHECK_EXIT:0`; `rftoolsbase 0.2.2 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)` |
| fits, pin | `cargo horizon-mod fits … --build 0a875da` | `sdk-fits.log` | `0a875da  made for`, `FITS_EXIT:0` |
| fits, other | `cargo horizon-mod fits … --build 0b14f8a` | `sdk-fits-other.log` | `0b14f8a  fits`, `FITS_OTHER_EXIT:0` |
| gate | `python3 ports/tools/verify-sdk-package.py rftoolsbase` | — | **1/1**, 8/8 checks |
| logs | `check-e2e-logs.py rftoolsbase-e2e rftoolsbase --strict` | — | `logs=11 ok=11 missing-exit=0 bad-exit=0` |

`src/runtime.rs` packs as `c5293218484d…` (the tree file), and the package is unsigned local
build; `check`/`fits` both exit 0 on the delivered bytes.

### In-game: the three packages in one game (the differential)

`ports/_shared/evidence/rftoolsbase-e2e/three-game.sh` assembles a scratch folder with
`rftoolsbase` 0.2.2 + `rftoolsstorage` 0.2.5 + `rftoolspower` 0.1.1 (all checked at
`0a875da`/`e59da90`), runs the launcher's `native-build` and exports the version carrying all
three (log `three-game-build.log`):

```
rftoolsbase 0.2.2: 0a875da / e59da90
rftoolsstorage 0.2.5: 0a875da / e59da90
rftoolspower 0.1.1: 0a875da / e59da90
Checking 3 mods
Compiling rftoolsbase (1 of 3)
Compiling rftoolspower (2 of 3)
Compiling rftoolsstorage (3 of 3)
native-0a875da-ce46d69ed6e9 built and selected for its instance.
```

`native-mods.json` carries `0a875da91dbb0fdcb7ba8c42c11341aa229af51a rftoolsbase 0.2.2 1.99.1`,
and `horizon-native-mods/rftoolsbase/{horizon-mod.toml,Cargo.toml,README.md,src/lib.rs,src/runtime.rs}`
are `cmp`-identical to this port. `tools/e2e-craft.sh` (log
`ports/_shared/evidence/rftoolsbase-e2e/e2e-craft.log`) proves the thing this job exists for:

```
== A: the three packages are in one game ==
  in the inventory: rftoolsbase:machine_frame x1
  in the inventory: rftoolsstorage:storage_scanner x1
  in the inventory: rftoolspower:coalgenerator x1
== B: craft rftoolsstorage:storage_scanner (ToT / gFg / ToT, F = rftoolsbase:machine_frame) ==
  rftoolsstorage:storage_scanner pattern -> 'rftoolsstorage:storage_scanner x1'
  scanned: scanner=1, frame=0, grid empty
== C: a stone where rftoolsbase:machine_frame belongs crafts nothing ==
  same pattern with stone in the frame cell -> 'empty'
== D: craft rftoolspower:coalgenerator (cTc / cFc / cTc, c = #minecraft:coals) ==
  rftoolspower:coalgenerator pattern -> 'rftoolspower:coalgenerator x1'
  built: generator=1, frame=0, grid empty
PASS: …
EXIT:0
```

The take-result path shift-clicks slot 200, then asserts the inventory counts: the scanner and the
generator each appear **once**, and every ingredient — the frame, the torches, the ender pearls,
the gold, the coal — reads **0**. Phase C is the wrong-cell control: the same nine cells with
`minecraft:stone` where the frame belongs must leave the result empty while the stone stays in the
grid. **The leg cannot pass before the repin**: it needs the frame id, the recipe and a crafting
table in the same game, which is exactly what two mismatched pins made impossible.

Fail-capability, both recorded:

- `SELFTEST=1` (`e2e-craft-selftest.log`): `FAIL: SELFTEST: the frame cell crafted
  rftoolsstorage:storage_scanner x1, so the assertion is alive` + `EXIT:1`.
- `CONTROL=1` on the unmodded Nightly (`e2e-craft-control.log`): every `give` answers
  `{"error":"unknown item …"}` and A fails with `EXIT:1`.

The slice's own machine scenario was re-run on the same three-package game
(`e2e-repin-machines.log`): all of A–G pass (`PASS`, `EXIT:0`; 600/301/482 FE curve, the level-256
refusal, the dirt control), and its `SELFTEST=1` leg exits 1
(`e2e-repin-machines-selftest.log`).

### Coverage at this pin (slice 1)

| Family | Coverage |
|---|---|
| `rftoolsbase:machine_infuser` block + block entity + menu/tooltip | **tested** — A–G (`e2e-repin-machines.log`): placement, 60,000 FE buffer, 5-tick infusion, cost curve 600/301/482, level-256 refusal, non-shard control, placed-item level seeding |
| `rftoolsbase:machine_frame`/`machine_base`/`dimensionalshard` items | **tested** — present in the three-package game and consumed by both child recipes |
| the four carried recipes | **partly tested** — `machine_frame` is crafted as an ingredient by the child legs; the infuser recipe is not crafted in this leg (its result is the block, placed in A) |
| `rftoolsstorage:storage_scanner` recipe (`ToT`/`gFg`/`ToT`) | **tested** — B: result id/count, ingredients consumed, wrong-cell control empty |
| `rftoolspower:coalgenerator` recipe (`cTc`/`cFc`/`cTc`, `#minecraft:coals`) | **tested** — D: same assertions |
| shard ores/worldgen, information_screen, security_manager, infused_diamond/enderpearl, tools, Patchouli guide | **not ported** (gap list above, worldgen-last) |

### Gaps after the repin

1. The menu/screen and the two command item writes are still only covered by the retired `.hnmod`
   run and the unit tests; this leg drives gameplay, not the GUI (`--offscreen` is used, but no
   screenshot is taken).
2. The `machine_frame` recipe itself is not crafted in this leg; the two child recipes are the
   differential this job needed.
3. Everything the slice did not implement stays a gap (see “Deviations and gaps (slice 1)”).

### Next slice

**The remaining base items, starting with `information_screen` and the `infused_diamond` /
`infused_enderpearl` chain** — gap 12 of the slice-1 list. It fits the same `machines` tier: a
carried block/item plus one component and a small hook, no new engine surface. The in-game
assertion that would prove it: `ctl give rftoolsbase:infused_diamond 1`, craft it from
`rftoolsbase:dimensionalshard` + `minecraft:diamond` in a real table (assert result id/count and
both ingredients consumed), and read `ctl block` / the item's `rftoolsbase:infused` component after
placing the `information_screen` — with the same wrong-cell control.

## Recut to 11cd443 + information screen / infused chain (2026-12-13, 0.2.3)

### Why

The campaign pin moved **`0a875da` → `11cd443`** (ARCHITECTURE.md §5, ruling
2026-12-09) because every `sdk-0a875da…` asset answers HTTP 404, so nothing at
the old pin can be rebuilt. This port was frozen at `0a875da` (0.2.2), so the
recut is the slice; the recorded gap-12 family (`information_screen` +
`infused_diamond`/`infused_enderpearl`) rides on the recut bytes, gate-first.

### Repin gate (logged in `evidence/rftoolsbase/repin-11cd443/repin-gate.log`)

Surface census `0a875da` → `11cd443` from both pins' `surface.json`: hooks
749 → 819, traits 219 → 231, handles 1,795 → 1,930, functions 63 → 68, types
1,656 → 1,834, behaviours 2 → 3, **0 removals in any category**;
`package_format` 6, `content_api` "0.2", mixins `e59da909…` (rev and patch)
and toolchain 1.99.1 unchanged on both. The 0.2.2 package's `uses.json` (337
entries) has **0 hash-changed** indexed entries at the new pin. Licence
re-cited from the jar (`META-INF/neoforge.mods.toml`: MIT, rank 0);
`dispatch-gate.py` exit 0 — ours on main, publish an **Update** only.
`precheck-mod.py` exit 3 is the expected "already ported, continuation slice"
answer, not a dispatch refusal.

### Behaviour gate (jar `rftoolsbase-1.21-6.0.11.jar`, data/lang/models)

- **`information_screen`**: four-facing blockstate, `flatblock` (1 px slab)
  model, textures `block/information_screen` + `block/top`; recipe
  `---`/`rAr` (`#c:glass_panes` ×3, redstone ×2, `machine_base`); drops
  itself. **Carried.**
- **Dynamic readout**: upstream renders an adjacent powercell's (or any
  RF/FE block's) information (`message.rftoolsbase.information_screen.gold`).
  At `11cd443` there is **no handle to read a neighbour's energy buffer**
  (the `EnergyHandler` handles only declare a buffer; `LevelRef` neighbour
  reads are redstone signal), and this port has no powercell surface.
  Recorded `blocked(no-neighbour-energy-read)` for the readout; the carried
  panel is proven placed/read back instead.
- **`infused_diamond` / `infused_enderpearl`**: plain items (`item/generated`
  models) with shaped recipes `sss`/`sds`/`sss` (diamond) and
  `sss`/`sos`/`sss` (`#c:ender_pearls`), 8 shards each. **No data component
  in the jar** — they are crafting materials, not `rftoolsbase:infused`
  stacks (that component belongs to machines). The e2e therefore asserts the
  parsed components field carries no `rftoolsbase:infused` entry; the jar
  wins over the brief's "+component" wording. **Carried.**

### What changed

- `[native] horizon` → `11cd4438…`; version **0.2.3** in both manifests
  (the recut alone bumps). `.horizon/sdk` deleted before the first build.
  **No Rust source change** (`src/runtime.rs` byte-identical, packed
  `c5293218484d…` as before).
- Content: screen block/item/models/textures, both infused items + models +
  textures, three recipes, three advancements, screen loot table, two
  convention tags (`c:glass_panes`, `c:ender_pearls`), creative tab, pickaxe
  tag, lang. See `CONTENT.md` slice-2 section for the file list and the
  port-chosen declaration values (screen hardness 2.0/blast 2.0 iron, on the
  `carved_pumpkin` template with a per-facing panel shape — the jar carries
  no hardness data, registration was Java-side).
- `tools/e2e.sh` gained phases H–K in the same run as A–G, and now launches
  `--offscreen` (the crafting-table click path needs it, as in
  `e2e-craft.sh`). `SELFTEST=1` now inverts phase I (it previously inverted
  C; the machine legs are covered by their B/E/F controls).
- TDD red on recut bytes first: with only the pin bumped, phases A–H pass and
  I fails — `infused_diamond pattern -> 'empty'` with the correct 9-item
  grid in the log (`e2e-recutonly-red.log`, `EXIT:1`).

### Ladder (pin 11cd443; `BUILD_LOCAL` unset forwarded first per step)

| Step | How | Result |
|---|---|---|
| `cargo horizon-mod build` (recut-only) | forwarded **failed** (remote SDK fetch 404), scoped-local for step=build | `SDK 11cd443`, built |
| `cargo test` | forwarded | **22 passed**, 0 failed |
| `cargo clippy --all-targets -- -D warnings` | forwarded | exit 0, 0 warnings |
| `cargo fmt --check` | forwarded | exit 0 |
| `cargo horizon-mod build` ×2 (final) | forwarded | **54,639 B**, SHA-256 `c9a11118746e4e8a93953c67ca09a86f29cf1f0d8c71c6059dc5a449101fbf0a`, 74 entries, `CMP:identical` |
| `cargo horizon-mod check` | forwarded | exit 0 |
| `cargo horizon-mod fits --build 11cd443` | forwarded **failed** ("no SDK release for a build starting 11cd443"), scoped-local for step=fits | `11cd443 made for`, exit 0 |
| `verify-sdk-package.py rftoolsbase` | — | **1/1**, 13 checks ok |
| launcher build | `launcher-game.sh build rftoolsbase` | `native-11cd443-3229feaa304d`, rftoolsbase 0.2.3 |
| e2e | forwarded **failed** (launcher `GAME` env not carried remotely), scoped-local for step=e2e | A–K **PASS**, `EXIT:0` |
| e2e SELFTEST | scoped-local | **FAIL** at I, `EXIT:1` |

Evidence: `ports/_shared/evidence/rftoolsbase/repin-11cd443/`
(`repin-gate.log`, `sdk-*.log`, `launcher-build*.log`, `e2e.log`,
`e2e-selftest.log`, `e2e-recutonly-red.log`).

### In-game transcript (quoted from `e2e.log`, same run as A–G)

```
== H: the carried machine_frame recipe crafts (ili/g g/ili) ==
  machine_frame pattern -> 'rftoolsbase:machine_frame x1'
== I: infused_diamond crafts (sss/sds/sss, 8 shards + diamond) ==
  infused_diamond pattern -> 'rftoolsbase:infused_diamond x1'
  parsed infused_diamond inventory entry: [{"count":1,"item":"rftoolsbase:infused_diamond","slot":8}]
  parsed infused_diamond components field: ''
== J: infused_enderpearl crafts (sss/sos/sss, 8 shards + ender pearl) ==
  infused_enderpearl pattern -> 'rftoolsbase:infused_enderpearl x1'
== K: information_screen crafts (---/rAr), places, reads back exact id+state ==
  information_screen pattern -> 'rftoolsbase:information_screen x1'
  placed screen read back: {"block":"rftoolsbase:information_screen","loaded":true,"pos":[202,101,-12],"state":"rftoolsbase:information_screen[facing=west]"}
  parsed screen state: 'rftoolsbase:information_screen[facing=west]' facing: 'west'
  neighbouring cell read back: {"block":"minecraft:air",...,"state":"minecraft:air"}
PASS: …
EXIT:0
```

### Coverage at this pin (0.2.3)

| Family | Coverage |
|---|---|
| `machine_infuser` block + BE + menu/tooltip | **tested** — A–G same run (600/301/482 FE curve, level-256 refusal, non-shard control, placed-item seeding) |
| `machine_frame` recipe | **tested** — H: crafts x1 in a real table, ingredients consumed; stone-centre control crafts nothing |
| `machine_base` / `dimensionalshard` recipes | **partly tested** — `machine_base` crafted and consumed by K; the brick recipe (`machine_infuser`) and the shard recipe are carried, ids present |
| `infused_diamond` / `infused_enderpearl` | **tested** — I/J: x1 each from 8 shards + diamond/pearl, every ingredient consumed, parsed inventory entry (id, count 1, components field empty — plain materials as in the jar) |
| `information_screen` block/item | **tested (placement)** — K: recipe crafts x1, placed from its item, `ctl block` reads back exact id + `facing=west` state, neighbouring cell reads `minecraft:air` |
| `information_screen` dynamic readout (powercell/RF-FE display, wrench modes) | **blocked(no-neighbour-energy-read)** — no SDK handle reads a neighbour's energy buffer at `11cd443`; no powercell surface in this port |
| shard ores/worldgen, `security_manager` (unregistered in 1.21), tools, Patchouli guide | **not ported** (gap list above, worldgen-last) |

### Changelog 0.2.3

Re-cut at Horizon `11cd443` (+0 removals, `package_format` 6, mixins
`e59da909` unchanged) and carries the gap-12 family: the `information_screen`
panel (recipe `---`/`rAr`, jar blockstate/model/textures, drops itself) and
the `infused_diamond` / `infused_enderpearl` materials (8 dimensional shards
around a diamond or an ender pearl), each proven crafted in a real table on
the recut bytes with ingredients consumed. The screen's dynamic powercell
readout stays blocked (no neighbour-energy read at this pin). Version 0.2.3;
runtime unchanged (22 tests green).

### Next slice

**The tool items (`smartwrench`, `smartwrench_select`, `filter_module`,
`crafting_card`, `tablet`, `tablet_filled`, `manual`) — gate-first.** They are
the largest remaining non-worldgen family (gap 12's tail) and fit the same
`machines` tier if their use-hooks exist at the then-pin. Gate each jar
recipe/use surface first (absent surface → `blocked(symbol)` per item, no
inert carries). The in-game assertion that would prove the first carried
tool: craft `rftoolsbase:smartwrench` from its jar recipe in a real table
(assert result id/count x1 and every ingredient consumed), then use it on the
placed `rftoolsbase:machine_infuser` at `[202, 101, 0]` and read back the
`/rftoolsbase info` nonce line parsed exact (energy/infusing/infused numbers
unchanged, wrench stack still present) — with the same use on a stone block
as the no-effect control.

## Tool items gate + Smart Wrench normal mode (2026-12-13, 0.2.4)

### Gate (first, logged in `evidence/rftoolsbase/toolitems-gate/gate.log`)

Per item, from the jar (`rftoolsbase-1.21-6.0.11.jar` data/lang/models/classes
and the patchouli entries it ships) against the `11cd443` SDK surface:

| Item | Jar evidence | Pin surface | Verdict |
|---|---|---|---|
| `smartwrench` | recipe `  i`/` l `/`l  ` (1 `#c:ingots/iron`, 2 `#c:dyes/blue`); handheld model + texture; lang header/gold/info1/info2; patchouli: right-click rotates, sneak-right-click picks up, right-click air changes mode | `ItemPart::on_item_use_first` + `::tooltip` present; `LevelRef::set_block` + `BlockState::with` present | **carried (normal mode)** |
| `smartwrench_select` | mode-variant item (own model/texture/lang), **no jar recipe**; selection state is Java-side (`WrenchData`) | air-click mode transform would need stored item keys + a mode component whose enum names the jar data does not carry | `blocked(wrench-mode-component)` |
| `filter_module` | recipe (hopper/paper/redstone/iron); behaviour is an item container GUI (`FilterModuleContainer`, `GuiFilterModule`) + sneak-click capture from inventories (patchouli) | `PlayerRef::open_menu`, `MenuPart`, `ItemContainerProvider` all present at `11cd443` | **not ported** — surfaces exist; an item-GUI slice, not an absent surface |
| `crafting_card` | recipe x8; `CraftingCardContainer`/`GuiCraftingCard`/`CraftingCardData` (stores a recipe) | same three surfaces present | **not ported** — same item-GUI slice |
| `tablet` / `tablet_filled` | tablet recipe only (filled has none); `GuiTablet`, module slots, remote-GUI reference (`ITabletSupport` consumers in other mods) | no tablet-support machine exists in this port (the screen readout itself is `blocked(no-neighbour-energy-read)`) | **not ported** — no consumer surface in this port |
| `manual` | recipe (book + iron nuggets); opens the Patchouli book (`ManualItem`, `patchouli_books/manual/*` in the jar) | no `open_book` handle in the SDK surface; Patchouli is an unmapped library | `blocked(no-open-book-handle)` |

No inert items were carried for the unported rows: each would ship a recipe
whose result does nothing in this port.

### What landed (0.2.4)

- `rftoolsbase:smartwrench` item: jar model + texture byte-for-byte, `stick`
  template declaration, jar recipe in 26.3 ingredient form, jar advancement,
  lang (name + header/gold/info1/info2), creative-tab entry.
- Behaviour (normal mode only): `ItemPart::tooltip` adds the jar's header and
  gold lines; `ItemPart::on_item_use_first` (the wrench's first say, before the
  machine's menu swallows the click) turns `rftoolsbase:machine_infuser` one
  quarter turn on a plain right-click (`runtime::next_facing`, applied with
  `BlockState::with` + `LevelRef::set_block`). Sneak-click (upstream pickup),
  select mode, and the air-click mode change are not implemented — recorded
  above, not faked.
- TDD red first: the four new runtime tests failed to compile (exit 101,
  forwarded) before `next_facing`/`wrench_action` existed; green after.
- `SELFTEST=1` now inverts phase L (it inverted I in 0.2.3; the machine legs
  keep their B/E/F controls).

### Ladder (pin `11cd443`; `BUILD_LOCAL` unset forwarded first per step)

All compile steps ran **forwarded** this slice (the remote SDK is cached now):
test **26 passed** · clippy 0 warnings · fmt clean · build ×3 byte-identical
(`CMP:identical`) · check exit 0 · fits forwarded `11cd443 made for` ·
`verify-sdk-package.py` 1/1. The only scoped-local step was **e2e**: the
forwarded run failed with the known precedent (launcher `GAME` env not carried
remotely — `missing horizon-client: …/target/horizon-cargo/fast/horizon-client`,
`e2e-forwarded.log`), so `BUILD_LOCAL=1` was used for step=e2e only.

Package: **59,998 B**, SHA-256
`198a0c979c61e39217e769239a8d120898da279747b318f5693dc037df01fec6`, 80 entries.
Evidence: `ports/_shared/evidence/rftoolsbase/toolitems-gate/`.

### In-game transcript (quoted from `e2e.log`, same run as A–K)

```
== L: smartwrench crafts (  i/ l /l  ), rotates the machine, stone is untouched ==
  smartwrench pattern -> 'rftoolsbase:smartwrench x1'
  wrench done: smartwrench=1, iron=0, lapis=0
  before wrench: state 'rftoolsbase:machine_infuser[facing=north]' (energy=600 infusing=0 block=0 shard=1 target=1@256)
  after wrench on machine: state 'rftoolsbase:machine_infuser[facing=east]' (expected facing=east)
  Machine Infuser at [202, 101, 0]: 600/60000 FE, infusing 0/5, block infused 0/256, shard rftoolsbase:dimensionalshard x1, target rftoolsbase:machine_infuser x1 infused 256, t=1327 nonce=10
  machine after wrench: facing east, numbers unchanged exact, wrench=1
== L control: the same wrench right-click on the stone floor does nothing ==
  stone use: floor still minecraft:stone, machine state 'rftoolsbase:machine_infuser[facing=east]'
  stone control done: machine numbers+facing unchanged exact, wrench=1
PASS: …
EXIT:0
```

SELFTEST=1: `FAIL: SELFTEST: the smartwrench pattern crafted
rftoolsbase:smartwrench x1, so the assertion is alive` + `EXIT:1`
(`e2e-selftest.log`).

### Coverage at this pin (0.2.4)

| Family | Coverage |
|---|---|
| `machine_infuser` block + BE + menu/tooltip | **tested** — A–G same run |
| `machine_frame` recipe | **tested** — H |
| `infused_diamond` / `infused_enderpearl` | **tested** — I/J |
| `information_screen` block/item | **tested (placement)** — K |
| `information_screen` dynamic readout | **blocked(no-neighbour-energy-read)** — unchanged |
| `smartwrench` (normal mode: craft, tooltip, rotate) | **tested** — L: x1 crafted with ingredients consumed; right-click turns the machine north→east with every `/rftoolsbase info` number exact and the wrench still held; stone-floor use changes nothing; SELFTEST EXIT:1 |
| `smartwrench` sneak pickup / select mode / air mode-change | `blocked(wrench-mode-component)` — pickup not implemented, mode state is Java-side in the jar |
| `filter_module`, `crafting_card` | **not ported** — item-container GUI slice next; `PlayerRef::open_menu`/`MenuPart`/`ItemContainerProvider` present at `11cd443` |
| `tablet`, `tablet_filled` | **not ported** — no `ITabletSupport` consumer in this port |
| `manual` | `blocked(no-open-book-handle)` — no SDK handle; Patchouli unmapped |
| shard ores/worldgen, `security_manager` (unregistered in 1.21), Patchouli guide | **not ported** (worldgen-last) |

### Changelog 0.2.4

Adds `rftoolsbase:smartwrench` in its normal mode: crafted from its jar recipe
(1 iron ingot + 2 lapis lazuli on the diagonal), the jar's two tooltip lines,
and a right-click that turns a Machine Infuser one quarter turn — proven in
game on the placed machine at [202, 101, 0] (facing north→east, every info
number unchanged, wrench still held) with a stone-floor no-effect control.
The other tool items are gated per item (see the table above): select mode
blocked on the wrench mode component, the manual blocked on an absent
open-book handle, and filter module / crafting card / tablet left to their
own slices. Version 0.2.4; 26 tests green.

### Next slice

**The item-container GUI tools (`filter_module`, then `crafting_card`)** —
the gate measured their surfaces present at `11cd443`
(`PlayerRef::open_menu`, `MenuPart`, `ItemContainerProvider`), so this is a
behaviour slice, not a blocked one. It fits the same `machines` tier as a
second Part shape (an item with slots and a menu, like the infuser's block
container). The in-game assertion that would prove the first one: craft
`rftoolsbase:filter_module` from its jar recipe in a real table (result x1,
hopper/paper/redstone/iron consumed), sneak-right-click it on a chest with
known contents, and read the filter's parsed `Mode:`/contents back through
`ctl screen` — with the same sneak-click on an empty hand as the no-effect
control.

## Filter Module capture + read view (2026-12-13, 0.2.5)

### Gate (first, logged in `evidence/rftoolsbase/filtermodule-gate/gate.log`)

From the jar (`rftoolsbase-1.21-6.0.11.jar` recipe/lang/Patchouli/classes)
against the `11cd443` SDK surface:

| Item | Jar evidence | Pin surface | Verdict |
|---|---|---|---|
| `filter_module` | recipe ` h `/`rir`/` p ` (hopper, `#c:ingots/iron`, paper, redstone ×2), result ×1; Patchouli: sneak-right-click an inventory adds all its contents, sneak-right-click a block adds that block, GUI edits mode/tags/NBT/damage; lang `Mode: `; `FilterModuleContainer`/`GuiFilterModule`/`FilterModuleData` classes | `MenusServerHost::open_menu`, `PlayerRef::open_mod_menu`, `Registrar::item_container`/`::menu_part`, `ItemContainerProvider`, `MenuPart` all present; `PlayerRef::is_secondary_use_active` (sneak) present | **carried (capture + read view minimum)** |
| `crafting_card` | recipe ×8 (paper ×2, redstone, crafting table); `CraftingCardContainer`/`GuiCraftingCard`/`CraftingCardData` (stores a recipe) | same surfaces present | **not ported** — census only this slice; next slice |

`PlayerRef::open_menu` opens a block-entity menu, so the minimum uses the
tablet precedent (`MenusServerHost::open_menu`: rows + title + slots, clicks
move nothing) plus a registered `rftoolsbase:filter` component for storage.
Sneak must be **held** (`ctl key shift down`) across the click: `interact
--sneak` alone reads as not sneaking at `on_item_use_first` (measured in
enderstorage/framedblocks; re-measured in the gate note).

Blocked rows stand, not retried: `blocked(no-neighbour-energy-read)`,
`blocked(wrench-mode-component)`, `blocked(no-open-book-handle)`, tablet
not ported (no `ITabletSupport` consumer).

### What landed (0.2.5)

- `rftoolsbase:filter_module` item: jar model + texture (304 B) byte-for-byte,
  `stick` template, jar recipe in 26.3 ingredient form, jar advancement,
  lang (name + header/gold/info), creative-tab entry.
- Behaviour (minimum): `ItemPart::tooltip` adds the jar header/gold lines and
  the carried `Mode:` line; `on_item_use_first` — a **sneak** click on a
  vanilla `minecraft:chest` captures its distinct contents (first-seen order,
  counts merged, capped at 27 distinct) into the held stack's
  `rftoolsbase:filter` component (`{mode, items:[{id,count}]}`), tells the
  player `Filter captured Mode: …: <id> xN, …` and opens the read view
  (3 rows, title `Mode: Whitelist (N entries)`, one count-1 stack per
  distinct id); `use_item` (plain use) reopens that read view from the
  component. Spectators, non-chest blocks and non-sneak clicks fall through.
- Runtime: `FilterMode`, `filter_action`, `capture_filter`, `FilterData`
  (`title`/`capture_line`) — 5 new tests (26 → **31**).
- Deviations recorded, not faked: the GUI is a **read view** (no editing, no
  mode toggle — a capture always writes Whitelist, the jar default; no
  tags, NBT or damage matching); sneak-clicking a block to add it is not
  implemented; only a vanilla chest is captured from (other inventories are
  not); display slots collapse each entry to count 1 (the merged counts live
  in the component and the capture line).

### Harness fixes measured this slice (phase M had never run)

The adopted implementation came with an e2e phase M that had never been run;
five harness defects were found and fixed in `tools/e2e.sh` (logs
`e2e-red-*.log`): chest clicks must use the **west** face (the chest shape is
14/16 high, so an `up` aim ray hits its west face first and `ctl interact`
refuses); the chest stands at z=-13 **inside** the arena floor (z=-14..14 —
at z=-16 the player fell past it and it never opened); the plain chest read
runs **empty-handed** (with the module held, a plain click is the module's
own use); container/menu slots read back as **300+** and the title as a Text
array in the screen JSON; and the plain-use/empty-hand steps teleport beside
their targets and reuse the measured empty slot. `open_table` also gained
one retry (a table click once landed before the menu registered under load).

### Ladder (pin `11cd443`; `BUILD_LOCAL` unset forwarded first per step)

All compile steps ran **forwarded**: test **31 passed** · clippy 0 warnings ·
fmt clean · build ×2 byte-identical (`CMP:identical`) · check exit 0. **Fits**
forwarded failed twice (GitHub API 403 from the remote runner,
`sdk-fits-forwarded*.log`), so fits ran scoped-local after that logged
failure (`11cd443 made for`, exit 0; the 0.2.3 precedent). `verify-sdk-package.py`
1/1. Only **step=e2e** went scoped-local: the forwarded run failed with the
known precedent (launcher `GAME` env not carried remotely —
`missing horizon-client: …/target/horizon-cargo/fast/horizon-client`,
`e2e-forwarded.log`), so `BUILD_LOCAL=1` was used for step=e2e only.
Launcher build: `native-11cd443-a74a819fe84a`, rftoolsbase 0.2.5.

Note on adopted bytes: the delivered package on disk when this finish-only
respawn started was 67,441 B (`ede32f0a…`). Two stale packed doc lines were
fixed before the ladder (README test count, a `lib.rs` comment naming 14
tests) and `CONTENT.md` gained its slice-4 section, so the rebuilt package
below is the delivered 0.2.5 — production behaviour is the adopted code.

Package: **67,438 B**, SHA-256
`e1a4ffacf401c86498065c1cf72bdaf49db3110173977eb8af082415f0cd6f6c`, 86 entries.
Evidence: `ports/_shared/evidence/rftoolsbase/filtermodule-gate/`.

### In-game transcript (quoted from `e2e.log`, same run as A–L)

```
== M: filter_module crafts ( h /rir/ p ), captures a known chest, empty hand does nothing ==
  filter_module pattern -> 'rftoolsbase:filter_module x1'
  filter done: filter_module=1, hopper=0, iron=0, paper=0, redstone=0
  chest contents before capture (parsed): [{"slot":300,"item":"minecraft:diamond","count":3},{"slot":301,"item":"minecraft:emerald","count":5},{"slot":302,"item":"minecraft:diamond","count":2}]
  filter entry before capture (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  capture screen: {"screen":"container","title":[{…"text":"Mode: Whitelist (2 entries)"}]}
  parsed capture title: 'Mode: Whitelist (2 entries)'
  parsed capture slots: [{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1}]
  parsed capture line: 'Filter captured Mode: Whitelist: minecraft:diamond x5, minecraft:emerald x5'
  filter entry after capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
== M read-back: a plain use reopens the captured view; the chest is unchanged ==
  parsed read-back title: 'Mode: Whitelist (2 entries)' slots: [{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1}]
  chest contents after capture (parsed): [{"slot":300,"item":"minecraft:diamond","count":3},{"slot":301,"item":"minecraft:emerald","count":5},{"slot":302,"item":"minecraft:diamond","count":2}]
== M control: an empty-hand sneak click captures nothing ==
  control screen title: 'Chest' (screen: container)
  filter entry after control (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:…mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  chest contents after control (parsed): [{"slot":300,"item":"minecraft:diamond","count":3},{"slot":301,"item":"minecraft:emerald","count":5},{"slot":302,"item":"minecraft:diamond","count":2}]
PASS: …
EXIT:0
```

Vision: `filter-screen.png` (the capture screenshot) was opened and read —
a container titled `Mode: Whitelist (2 entries)` with a diamond in slot 0
and an emerald in slot 1, the filter item in the hotbar, and the capture
chat line — matching the parsed title/slots exactly.

SELFTEST=1: `FAIL: SELFTEST: the filter_module pattern crafted
rftoolsbase:filter_module x1, so the assertion is alive` + `EXIT:1`
(`e2e-selftest.log`). (SELFTEST moved from L to M this slice; L keeps its
stone-floor control and exact machine numbers in the same run.)

### Coverage at this pin (0.2.5)

| Family | Coverage |
|---|---|
| `machine_infuser` block + BE + menu/tooltip | **tested** — A–G same run |
| `machine_frame` recipe | **tested** — H |
| `infused_diamond` / `infused_enderpearl` | **tested** — I/J |
| `information_screen` block/item | **tested (placement)** — K |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — unchanged |
| `smartwrench` (normal mode: craft, tooltip, rotate) | **tested** — L same run (facing north→east, numbers unchanged exact, stone control) |
| `smartwrench` sneak pickup / select mode / air mode-change | `blocked(wrench-mode-component)` — unchanged |
| `filter_module` (craft, sneak-capture from a chest, Mode/contents read view) | **tested** — M: x1 crafted with hopper/iron/paper/redstone consumed; sneak-click merges diamond x3+x2 and emerald x5 (title `Mode: Whitelist (2 entries)`, slots 300/301 count-1, capture line merged, component on the held stack parsed); plain use reopens the exact view; chest unchanged exact; empty-hand sneak control changes neither module nor chest; SELFTEST EXIT:1; screenshot read and matching |
| `filter_module` editable GUI (mode toggle, tags, NBT/damage), sneak-click-a-block, non-chest inventories | **not ported** — read view only; capture always writes Whitelist |
| `crafting_card` | **not ported** — census this slice (recipe ×8); next slice |
| `tablet`, `tablet_filled` | **not ported** — no `ITabletSupport` consumer in this port |
| `manual` | `blocked(no-open-book-handle)` — unchanged |
| shard ores/worldgen, `security_manager` (unregistered in 1.21), Patchouli guide | **not ported** (worldgen-last) |

### Changelog 0.2.5

Adds `rftoolsbase:filter_module`: crafted from its jar recipe (hopper, iron
ingot, paper, 2 redstone), a sneak right-click on a chest captures its
distinct contents into the module (merged counts, whitelist mode), and a
plain use shows the captured Mode and entries in a read view — proven in
game on a chest holding diamond ×3+×2 and emerald ×5 (screen title
`Mode: Whitelist (2 entries)`, capture line merging diamond ×5/emerald ×5,
chest and stored filter unchanged by an empty-hand sneak-click control).
The editable GUI (mode/tags/NBT/damage), sneak-click-a-block and non-chest
inventories are recorded gaps, not faked. Version 0.2.5; 31 tests green.

### Next slice

**`crafting_card`** — the last item-GUI tool from the gate (census in
`evidence/rftoolsbase/filtermodule-gate/gate.log`): recipe ×8 (paper ×2,
redstone, crafting table), `CraftingCardContainer`/`GuiCraftingCard`/
`CraftingCardData` storing a recipe, same `open_menu` + component surfaces
this slice proved. It fits the same `machines` tier. The in-game assertion
that would prove it: craft `rftoolsbase:crafting_card` ×8 from its jar
recipe in a real table (result count 8, paper/redstone/table consumed),
store a known recipe (e.g. `rftoolsbase:machine_frame`) by clicking it in
the card GUI / `ctl screen`, read the parsed stored recipe back from the
card's component and screen title — with the same click sequence on an
empty card (or a stone-filled grid) as the no-effect control.

## Crafting Card store + read (2026-12-14, 0.2.6)

### Gate (first, logged in `evidence/rftoolsbase/craftingcard-gate/gate.log`)

From the jar (`rftoolsbase-1.21-6.0.11.jar`, re-verified this slice) against
the `11cd443` SDK surface:

| Item | Jar evidence | Pin surface | Verdict |
|---|---|---|---|
| `crafting_card` | recipe `pC`/`rp` (paper ×2, redstone ×1, crafting table ×1), **result ×8**; lang header "stores ingredients and end result for a recipe", info "Item: "; patchouli: holds a recipe, regular 3x3 or more complex shapes, stored recipes need not be valid upstream; `CraftingCardContainer`/`GuiCraftingCard`/`CraftingCardData`/`CraftingCardRecipeTransferHandler` classes | `PlayerRef::open_station` (blockless `minecraft:crafting`, keep-item validity), `hook:station_closing` (inputs before they return), `LevelRef::recipe_for` (`RecipeInput::Crafting` 3x3 match + result), `Host::menu_keys`/`MenuKey::id`, `ItemPlace::PlayerSlot` edit in a transaction, `ItemPart::use_item`/`::tooltip` — all present | **carried (craft + store + read minimum)** |

Blocked rows stand, not retried: `blocked(no-neighbour-energy-read)`,
`blocked(wrench-mode-component)`, `blocked(no-open-book-handle)`, tablet
not ported (no `ITabletSupport` consumer).

### What landed (0.2.6)

- `rftoolsbase:crafting_card` item: jar model + texture (533 B) byte-for-byte,
  `stick` template, jar recipe in 26.3 ingredient form, jar advancement,
  lang (name + header/info), creative-tab entry.
- Behaviour (minimum): `ItemPart::tooltip` adds the jar header line and,
  when a recipe is stored, the `Item: <result>` line. A plain use opens the
  card GUI — vanilla's blockless crafting station (empty grid, valid while
  the inventory holds a card). Closing it matches the grid through
  `recipe_for` (`minecraft:crafting`) and, on a match, stores
  `{recipe, result, result_count, grid[9]}` into the first card stack's
  `rftoolsbase:crafting_card` component and tells the player the store line.
  An empty or unmatched grid stores nothing (a stored recipe is kept). A
  failed station open tells the player why instead of failing silently.
- Runtime: `CraftingCardData`, `card_store`, `CARD_GRID_CELLS` — 2 new tests
  (31 → **33**). TDD red first: the two tests failed to compile (exit 101,
  forwarded) before the rules existed.
- Deviations recorded, not faked: the GUI is vanilla's crafting station, not
  upstream's card container (no JEI transfer handler, no ghost stacks): the
  player places real items, and closing returns them unconsumed — storing
  consumes nothing. Only a grid matching a real crafting recipe stores;
  upstream also saves invalid grids (stone would store) — recorded as a gap.
  Reopening does not prefill the grid from the component; the stored recipe
  is read from the component and the tooltip. The component sits on the
  whole stack, so the crafted x8 share one stored recipe.

### Harness facts measured this slice (phase N)

- `ctl` reports the blockless crafting station as screen `inventory`
  (craft_size 3, grid slots 100–108, result 200), not `container`: the first
  N run waited on `screen container` and timed out while the station was in
  fact open (probe screenshot read: empty 3x3 Crafting screen, card held).
  `open_card` now waits on the nine grid slots (`probe-open.log`).
- The plain chest read in M flaked once (click landed before the menu
  registered; screen stayed `playing`, reply still ok — `e2e-red3.log`):
  the plain open now retries up to three clicks, as `open_table` already did.
- The stored-component assertion is an exact string equality on the parsed
  components field (a glob-pattern check on the grid prefix was wrong: `[`
  starts a character class). Red logs kept: `e2e-red1.log` (station wait),
  `e2e-red2.log` (glob), `e2e-red3.log` (chest flake).

### Ladder (pin `11cd443`; `BUILD_LOCAL` unset forwarded first per step)

All compile steps ran **forwarded** except where named: test **33 passed**
forwarded · clippy 0 warnings (local slot; the runner does not forward
clippy) · fmt clean forwarded (after applying the forwarded check's diff) ·
build ×2 forwarded byte-identical (`CMP:identical`) · check forwarded exit 0.
**Fits** forwarded failed (`no SDK release for a build starting 11cd443`,
`sdk-fits-forwarded.log`), so fits ran scoped-local after that logged
failure (`11cd443 made for`, exit 0; the 0.2.3/0.2.5 precedent).
`verify-sdk-package.py` 1/1. Only **step=e2e** went scoped-local: the
forwarded run failed with the known precedent (launcher `GAME` env not
carried remotely — `missing horizon-client:
…/target/horizon-cargo/fast/horizon-client`, `e2e-forwarded.log`), so
`BUILD_LOCAL=1` was used for step=e2e only.
Launcher build: `native-11cd443-eef4eec13961`, rftoolsbase 0.2.6.

Package: **74,391 B**, SHA-256
`28fbc8352fd3a0f2111a921f24dee1c772565d12d47e2b6e504f93c35864698a`, 92 entries.
Evidence: `ports/_shared/evidence/rftoolsbase/craftingcard-gate/`.

### In-game transcript (quoted from `e2e.log`, same run as A–M)

```
== N: crafting_card crafts x8 (pC/rp), its GUI stores machine_frame, controls store nothing ==
  crafting_card pattern -> 'rftoolsbase:crafting_card x8'
  card done: crafting_card=8, paper=0, redstone=0, crafting_table=0
== N empty-card control: open the fresh card GUI and close it empty; nothing is stored ==
  card entry before the empty open (parsed): [{"count":8,"item":"rftoolsbase:crafting_card","slot":8}]
  card GUI screen on open: {"screen":"inventory","filled":[{"slot":8,"item":"rftoolsbase:crafting_card","count":8}]}
  parsed card GUI grid on open: []
  card entry after the empty close (parsed): [{"count":8,"item":"rftoolsbase:crafting_card","slot":8}]
== N store: fill the card GUI with the machine_frame grid (ili/g g/ili) and close it ==
  machine_frame pattern in the card GUI -> 'rftoolsbase:machine_frame x1'
  card entry after the store close (parsed): [{"components":"{...rftoolsbase:crafting_card...grid:[iron,lapis,iron,gold,empty,gold,iron,lapis,iron],recipe:rftoolsbase:machine_frame,result:rftoolsbase:machine_frame,result_count:1}...","count":8,"item":"rftoolsbase:crafting_card","slot":8}]
  parsed store line: 'Crafting card stored Item: rftoolsbase:machine_frame x1 (recipe rftoolsbase:machine_frame)'
  stored component parsed exact (recipe, result x1, nine grid cells)
  store done: recipe+grid on the card parsed, ingredients returned exact, cards=8
== N read-back: reopen the card GUI and close it empty; the stored recipe is unchanged exact ==
== N stone control: a stone-filled card GUI stores nothing and keeps the stored recipe exact ==
  stone-filled card GUI pattern -> 'empty'
  stone control done: nothing stored, stored recipe unchanged exact, stone=9
PASS: …
EXIT:0
```

Vision: `card-screen.png` (the store screenshot, copied into the evidence
folder) was opened and read — a Crafting screen whose 3x3 grid is
iron ingot / lapis lazuli / iron ingot, gold nugget / empty / gold nugget,
iron ingot / lapis lazuli / iron ingot, with the machine frame in the result
slot and the card ×8 selected in the hotbar — matching the parsed result
and stored grid exactly.

SELFTEST=1: `FAIL: SELFTEST: the crafting_card pattern crafted
rftoolsbase:crafting_card x8, so the assertion is alive` + `EXIT:1`
(`e2e-selftest.log`). (SELFTEST moved from M to N this slice; M keeps its
capture/read-back/control assertions and L its stone control in the same run.)

### Coverage at this pin (0.2.6)

| Family | Coverage |
|---|---|
| `machine_infuser` block + BE + menu/tooltip | **tested** — A–G same run |
| `machine_frame` recipe | **tested** — H |
| `infused_diamond` / `infused_enderpearl` | **tested** — I/J |
| `information_screen` block/item | **tested (placement)** — K |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — unchanged |
| `smartwrench` (normal mode: craft, tooltip, rotate) | **tested** — L same run (facing north→east, numbers unchanged exact, stone control) |
| `smartwrench` sneak pickup / select mode / air mode-change | `blocked(wrench-mode-component)` — unchanged |
| `filter_module` (craft, sneak-capture from a chest, Mode/contents read view) | **tested** — M same run (craft consumed, title/slots/capture line/component exact, chest unchanged, empty-hand control, SELFTEST moved to N) |
| `filter_module` editable GUI (mode toggle, tags, NBT/damage), sneak-click-a-block, non-chest inventories | **not ported** — read view only; capture always writes Whitelist |
| `crafting_card` (craft ×8, GUI store, component read-back) | **tested** — N: x8 crafted with paper/redstone/crafting table consumed exact 0; fresh card GUI opens empty and stores nothing on an empty close (entry unchanged exact); machine_frame grid filled in the card GUI shows result `rftoolsbase:machine_frame x1`, closing stores the exact component (recipe, result ×1, nine cells) with a parsed store line and ingredients returned exact; reopen+empty close and a stone-filled grid (result empty) leave the stored component unchanged exact; SELFTEST EXIT:1; screenshot read and matching |
| `crafting_card` invalid-grid storage, JEI transfer fill, grid prefill on reopen, per-stack-1 storage | **not ported** — station GUI only; valid recipes only; x8 stack shares one recipe |
| `tablet`, `tablet_filled` | **not ported** — no `ITabletSupport` consumer in this port |
| `manual` | `blocked(no-open-book-handle)` — unchanged |
| shard ores/worldgen, `security_manager` (unregistered in 1.21), Patchouli guide | **not ported** (worldgen-last) |

### Changelog 0.2.6

Adds `rftoolsbase:crafting_card`: crafted x8 from its jar recipe (2 paper,
redstone, crafting table), a plain use opens its crafting GUI, and closing
that GUI with a recipe in the grid stores the recipe's ingredients and
result on the card — proven in game by storing `rftoolsbase:machine_frame`
(parsed component exact: recipe, result x1, nine grid cells; store line
exact; ingredients returned unconsumed), with an empty-card close and a
stone-filled grid storing nothing. Upstream's invalid-grid storage and JEI
transfer fill are recorded gaps, not faked. Version 0.2.6; 33 tests green.

### Next slice

**The Smart Wrench select mode** — the `blocked(wrench-mode-component)` row
above. This port now stores per-item state in components twice over
(`rftoolsbase:filter`, `rftoolsbase:crafting_card`), so the mode state the
jar keeps Java-side (`WrenchData`) has a proven storage route at this pin;
gate it first (air-click mode transform, the `smartwrench_select` item's
jar model/lang, and whether the swap is expressible as an inventory-slot
write from `use_item`). It fits the same `machines` tier as a second mode
on the existing wrench Part. The in-game assertion that would prove it:
craft `rftoolsbase:smartwrench` ×1 in a real table (ingredients consumed),
plain-use it in air (or on the stone floor) and parse `ctl inventory` —
the held stack's item flips to `rftoolsbase:smartwrench_select` with the
mode component reading select — then use it again and parse the flip back
to `rftoolsbase:smartwrench`, with phase L's rotate-on-machine numbers
unchanged exact in normal mode in the same run.

## Smart Wrench select mode (2026-12-14, 0.2.7)

### Gate (first, logged in `evidence/rftoolsbase/wrenchselect-gate/gate.log`)

From the jar (`rftoolsbase-1.21-6.0.11.jar`) and the upstream clone
(`McJtyMods/RFToolsBase` `1.21_neo`, analysis only) against the `11cd443`
SDK surface:

| Family | Jar evidence | Pin surface | Verdict |
|---|---|---|---|
| Air-click mode toggle | `SmartWrenchItem.use` (server): `MODE_WRENCH` item swaps to `SMARTWRENCH_SELECT` and back (mode is item identity, two registered items), copies `rftoolsbase:wrench_data` (selected block only) to the new stack, announces "Smart wrench is now in <mode> mode." (names `wrench` / `focus`) | `ItemPart::use_item`, `PlayerRef::selected_slot`/`inventory_slots`/`set_inventory_slot`, `Host::item_key` + `ItemStack::new`, component register/read/write (filter + crafting-card precedents in this port) — all present | **carried (minimum)** |
| Block-click swallow | upstream `useOn` returns SUCCESS for every server block click, so a block click never toggles | `Hooks::right_click_block` broadcast (both sides) + `on_item_use_first` — present; the broadcast is required because the client prediction sends its air use on a Pass result before the server answer could retract it (measured in phase L) | **carried** |
| Select-mode associate / select master | `ISmartWrenchSelector.selectBlock(player, clickedPos)` on the selected block's block entity | no block in this port implements it | `blocked(no-smartwrench-selector-block)` |
| Sneak pickup (normal mode) | sneak-right-click a `BaseBlock` picks it up | unchanged from 0.2.4 | `blocked(wrench-pickup)` — stands, not retried |

The `blocked(wrench-mode-component)` row from 0.2.4–0.2.6 is therefore
**resolved for the air toggle**: the mode needs no component (it is item
identity), and `rftoolsbase:wrench_data` is registered and carried verbatim
across toggles so a future selector slice has the storage; nothing here
writes a selection.

### What landed (0.2.7)

- `rftoolsbase:smartwrench_select` item: jar model + texture (440 B)
  byte-for-byte, `stick` template declaration, jar lang (name + header /
  gold / info1 / info2), creative-tab entry. **No recipe and no
  advancement** — the jar has neither; the item is reached only by toggling.
- Behaviour (minimum): a plain **air** use swaps the held stack between
  `rftoolsbase:smartwrench` and `rftoolsbase:smartwrench_select` in the same
  slot at the held count, carrying any `rftoolsbase:wrench_data` component,
  and announces the new mode (`Smart wrench is now in focus mode.` /
  `... wrench mode.`). The wrench tooltip gains the jar's `Mode:` and
  `Block:` lines. Block clicks are consumed as upstream's `useOn` SUCCESS
  (the `right_click_block` broadcast on both sides, server-exempting only
  rotate and sneak activation on the machine), so only a true air use
  toggles. Select-mode association is not carried (blocked row above).
- Runtime: `WrenchMode` (`from_item`/`other`/`name`/`announce`),
  `wrench_toggle`, `wrench_click_swallowed` — 4 new tests (33 → **37**).
  TDD red first: the new tests failed to compile (exit 101, forwarded)
  before the rules existed (`test-red.log`).
- Deviations recorded, not faked: select-mode block association and
  sneak-select-master have no implementing block in this port
  (`blocked(no-smartwrench-selector-block)`); sneak pickup stays
  `blocked(wrench-pickup)`; the toggle writes a fresh stack of the other item
  (upstream `setItemInHand`), so any component other than `wrench_data`
  (none can exist on a wrench today) would not carry.

### Harness facts measured this slice (phase O had never run)

- The pre-fix run (`e2e-red1-prefixed.log`, `EXIT:1`): the stone-floor click
  in phase L flipped the wrench to focus mode — a block click fell through
  to the air use. That measurement is why the swallow lives in the
  `right_click_block` broadcast, not only in `on_item_use_first`.
- `give_set` in phases M/N clears the whole inventory, so phase L's wrench
  is gone by phase O (`e2e-red2-oharness.log`): O crafts a fresh wrench from
  the same jar recipe (asserted consumed) before toggling.
- `ctl use-item` after crafting aimed at the crafting table, so the click
  was a block click and toggled nothing (`e2e-red3-oair.log`): O now aims at
  the sky (`ctl look 0 -90`) and asserts `ctl state` target is `none` before
  each air use.
- `ctl messages` matched with `tail -1` kept returning the earlier focus
  line after the flip-back (`e2e-red4-ochat.log`,
  `e2e-red5-ochat2.log`; the game log shows both announcements 1 s apart):
  the toggle-back announcement is asserted by exact presence in the chat
  snapshot, re-read a few times. The exactness assertion is unchanged.
- The guard wrapper resolves `tools/e2e.sh` from the caller cwd, so a
  root-relative invocation exits 127 (`e2e-cwd127.log`); the run uses
  `ports/rftoolsbase/tools/e2e.sh` from the campaign root.

### Ladder (pin `11cd443`; `BUILD_LOCAL` unset forwarded first per step)

All compile steps ran **forwarded** except where named: test **37 passed**
forwarded · clippy 0 warnings (local slot; the runner does not forward
step=clippy — the crafting-card precedent; the predecessor's `clippy3.log`
unused-import failure was already fixed in the adopted tree, and no lint,
`borrow_deref_ref` included, fires on the final bytes) · fmt clean forwarded ·
build ×2 forwarded byte-identical · check forwarded exit 0. **Fits** forwarded
failed (`no SDK release for a build starting 11cd443`,
`fits-forwarded-final.log`), so fits ran scoped-local after that logged
failure (`11cd443 made for`, exit 0; the 0.2.3/0.2.5/0.2.6 precedent).
`verify-sdk-package.py` 1/1. Only **step=e2e** went scoped-local: the forwarded
run failed with the known precedent (launcher `GAME` env not carried remotely —
`missing horizon-client: …/target/horizon-cargo/fast/horizon-client`,
`e2e-forwarded-finish.log`), so `BUILD_LOCAL=1` was used for step=e2e only.
Launcher build: `native-11cd443-3ea676203d21`, rftoolsbase 0.2.7.

Note on adopted bytes: this slice was finished by an adoption respawn. The
predecessor's 0.2.7 candidate (79,643 B, `f167aebc…`) was re-verified
(test/clippy/fmt/build/check all reproduced), then one stale packed token
was fixed before the final ladder — `README.md` still named manifest 0.2.6 —
and the package rebuilt. The delivered package below is that rebuild;
production behaviour is the adopted code, and the e2e legs were re-run on
the delivered bytes.

Package: **79,643 B**, SHA-256
`7518bdbace357389f25fe26daae455f9a5fe92736b53dbcb53dcb9c23f0850bb`, 96 entries.
Evidence: `ports/_shared/evidence/rftoolsbase/wrenchselect/` (plus the gate
in `wrenchselect-gate/`).

### In-game transcript (quoted from `e2e.log`, same run as A–N)

```
== L: smartwrench crafts (  i/ l /l  ), rotates the machine, stone is untouched ==
  smartwrench pattern -> 'rftoolsbase:smartwrench x1'
  before wrench: state 'rftoolsbase:machine_infuser[facing=north]' (energy=600 infusing=0 block=0 shard=1 target=1@256)
  after wrench on machine: state 'rftoolsbase:machine_infuser[facing=east]' (expected facing=east)
  machine after wrench: facing east, numbers unchanged exact, wrench=1
== L control: the same wrench right-click on the stone floor does nothing ==
  stone control done: machine numbers+facing unchanged exact, wrench=1
== O: the smartwrench air use toggles normal <-> select and back ==
  fresh smartwrench pattern -> 'rftoolsbase:smartwrench x1'
  wrench entry before the air use (parsed): [{"count":1,"item":"rftoolsbase:smartwrench","slot":8}]
  crosshair target while aimed at the sky: 'none'
  held entry after the air use (parsed): [{"count":1,"item":"rftoolsbase:smartwrench_select","slot":8}]
  parsed mode announcement: 'Smart wrench is now in focus mode.'
  toggle done: smartwrench=0, smartwrench_select=1 (same slot, no component stored), announcement exact
  held entry after the second air use (parsed): [{"count":1,"item":"rftoolsbase:smartwrench","slot":8}]
  parsed mode announcement: 'Smart wrench is now in wrench mode.'
  toggle back done: smartwrench=1, smartwrench_select=0 (same slot), announcement exact
PASS: …
EXIT:0
```

Vision: `rftoolsbase-filter-screen.png` and `rftoolsbase-card-screen.png`
(the M/N screenshots, copied into the evidence folder) were opened and
read — the filter read view titled `Mode: Whitelist (2 entries)` with a
diamond and an emerald in its first slots and the capture line in chat, and
the card GUI showing the machine_frame grid (iron/lapis/gold) with the
frame in the result slot and the card ×8 selected — both matching the
parsed assertions in the same run. Phase O is headless inventory parsing;
no screenshot is taken for it.

SELFTEST=1: `FAIL: SELFTEST: the air use flipped the wrench to
rftoolsbase:smartwrench_select, so the assertion is alive` + `EXIT:1`
(`e2e-selftest.log`). (SELFTEST moved from N to O this slice; N keeps its
store/empty/stone assertions and L its rotate numbers plus stone control
in the same run.)

### Coverage at this pin (0.2.7)

| Family | Coverage |
|---|---|
| `machine_infuser` block + BE + menu/tooltip | **tested** — A–G same run |
| `machine_frame` recipe | **tested** — H |
| `infused_diamond` / `infused_enderpearl` | **tested** — I/J |
| `information_screen` block/item | **tested (placement)** — K |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — unchanged |
| `smartwrench` (normal mode: craft, tooltip, rotate) | **tested** — L same run (facing north→east, numbers unchanged exact, stone control) |
| `smartwrench` air mode toggle (`smartwrench_select` item, `wrench_data` carry, announcements) | **tested** — O same run: fresh wrench crafted x1 consumed; sky-aimed air use flips the parsed held entry to `rftoolsbase:smartwrench_select` x1 in the same slot (no component stored) with the exact focus announcement, second air use flips back exact with the wrench announcement; L's block clicks in the same run toggle nothing; SELFTEST EXIT:1. The `blocked(wrench-mode-component)` row is resolved for the toggle |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — no `ISmartWrenchSelector` block in this port; `rftoolsbase:wrench_data` is registered and carried, nothing writes a selection |
| `smartwrench` sneak pickup | `blocked(wrench-pickup)` — unchanged from 0.2.4 |
| `filter_module` (craft, sneak-capture from a chest, Mode/contents read view) | **tested** — M same run (craft consumed, title/slots/capture line/component exact, chest unchanged, empty-hand control; screenshot read and matching) |
| `filter_module` editable GUI (mode toggle, tags, NBT/damage), sneak-click-a-block, non-chest inventories | **not ported** — read view only; capture always writes Whitelist |
| `crafting_card` (craft ×8, GUI store, component read-back) | **tested** — N same run (x8 consumed exact 0; empty close stores nothing; machine_frame grid stores the exact component with ingredients returned; stone grid stores nothing; screenshot read and matching) |
| `crafting_card` invalid-grid storage, JEI transfer fill, grid prefill on reopen, per-stack-1 storage | **not ported** — station GUI only; valid recipes only; x8 stack shares one recipe |
| `tablet`, `tablet_filled` | **not ported** — no `ITabletSupport` consumer in this port |
| `manual` | `blocked(no-open-book-handle)` — unchanged |
| shard ores/worldgen, `security_manager` (unregistered in 1.21), Patchouli guide | **not ported** (worldgen-last) |

### Changelog 0.2.7

Adds the Smart Wrench select mode: `rftoolsbase:smartwrench_select` (the
jar's mode-variant item, no recipe as upstream) reached by a plain air use
of the normal wrench, which swaps the held stack between the two items in
the same slot, carries any selected-block component, and announces the new
mode (focus, then wrench on the way back) — proven in game by exact parsed
inventory entries flipping to the select item and back, with the normal
mode's rotate-on-machine numbers and stone control unchanged exact in the
same run. Block clicks never toggle. Select-mode block association stays
blocked on the absent selector-block surface, and sneak pickup stays
blocked. Version 0.2.7; 37 tests green.

### Next slice

**The Smart Wrench sneak pickup** — the `blocked(wrench-pickup)` row above,
unchanged since 0.2.4. Gate it first: upstream sneak-right-click on a
`BaseBlock` sets the block air and gives its item (with contents/level as
the block's own rules dictate); the gate must name the pin surfaces for
reading the sneak state at the block click, removing the block, and giving
the item stack (absent surface → `blocked(symbol)` precise, no inert carry).
It fits the same `machines` tier as a third action on the existing wrench
Part. The in-game assertion that would prove it: with the wrench held
(`ctl key shift down`), interact the placed `rftoolsbase:machine_infuser`
at [202, 101, 0] and parse `ctl block` — the cell reads `minecraft:air` —
and `ctl inventory` — the machine item is back x1 with its exact pre-pickup
`/rftoolsbase info` numbers readable after re-placing it — with the same
sneak-click on the stone floor (still `minecraft:stone`, wrench still held)
as the no-effect control, and phase L's plain-click rotate unchanged exact
in the same run. Re-measure the standing blocked rows
(`no-neighbour-energy-read`, `no-smartwrench-selector-block`,
`no-open-book-handle`) at the then-pin before other work.

## Smart Wrench sneak pickup (2026-12-14, 0.2.8)

### Gate (first, logged in `evidence/rftoolsbase/wrenchpickup-gate/gate.log`)

Slot status first: no `rftoolsbase` lease or orphan to adopt (slots held by
other ports, one free). Version 0.2.8 verified unused before the bump.
Standing blocked rows re-measured at the then-pin (`11cd443`) before other
work, all unchanged with citations: `blocked(no-neighbour-energy-read)`
(0 neighbour-energy handles/hooks/functions in the `11cd443` surface),
`blocked(no-open-book-handle)` (0 `open_book`/`openBook`/`tablet` surface
entries), `blocked(no-smartwrench-selector-block)` (no block in this port
implements `ISmartWrenchSelector`/`selectBlock`).

| Family | Upstream evidence (cited) | Pin surface | Verdict |
|---|---|---|---|
| Sneak pickup, normal mode | `SmartWrenchItem.useOn` (RFToolsBase `1.21_neo` @ `40884671`):88-96 sneak + `BaseBlock` calls `useWithoutItem` first; McJtyLib (`1.21_neo` @ `68c94f26`) `BaseBlock.java`:138-140 NORMAL+shift becomes SNEAKING, :148 SELECT+shift is SNEAK_SELECT (not pickup), :174 SNEAKING dispatches `wrenchSneak`, :210-220 `breakAndRemember`: `playerDestroy` (drops with copied components) **then** `setBlockAndUpdate(AIR)`. Jar loot `machine_infuser.json`:9-23 copies `item_energy`/`item_inventory`/`infuser_data`/`infusable`; `MachineInfuserTileEntity.java`:132-151 applies/collects them on placement | sneak read `PlayerRef::is_secondary_use_active` at `on_item_use_first` (phase-M precedent, shift held); removal `LevelRef::set_block` + `Host::block_state_id("minecraft:air")`; give `PlayerRef::set_inventory_slot` first-empty slot, `LevelRef::spawn_item` fallback; state snapshot `BlockEntityRef::data` + `item_slot`/`ItemStack::to_nbt`, restore in `MachineItem::on_block_placed_by` (phase-G-proven live point) | **carried (minimum: `machine_infuser`, normal mode)** |
| Sneak click on a non-`BaseBlock` (stone) | `SmartWrenchItem.java`:115 every other server block click returns SUCCESS untouched | `wrench_action` `NoEffect` + broadcast swallow (0.2.7) | **control, unchanged** |

One measured deviation from the gate's first choice of carry: vanilla's
`minecraft:block_entity_data` component was dropped by this item's direct
inventory write (phase P red run, `e2e-red1-pickup-components.log`: cell air
and item back, but components read only `{"rftoolsbase:infused":0}`). The
payload therefore rides the port-owned `rftoolsbase:machine_data` component
(registered like `rftoolsbase:filter`/`crafting_card`, both proven to survive
inventory writes in this port), in the same `{id, energy, infusing, infused,
Items}` shape, and the placement seeding restores it manually. Upstream's
components are likewise mod-owned (`mcjtylib:item_energy` etc.), so this is
the pin's equivalent form, recorded not faked.

### What landed (0.2.8)

- Behaviour: a sneak right-click with the normal-mode wrench on
  `rftoolsbase:machine_infuser` picks it up — the returned item (x1) carries
  `rftoolsbase:machine_data` (type id, energy, infusing, block infused, and
  both slot stacks with their components) plus `rftoolsbase:infused`, goes to
  the player's first empty inventory slot (item-entity drop fallback if
  full), and only then is the block set to air. If the item cannot be given,
  the block stays. Re-placing the item restores the exact saved numbers and
  slot contents. Plain click still rotates; select-mode sneak still falls
  through (blocked selector row); stone still does nothing.
- Runtime: `MachineSnapshot` (clamped energy/infusing/infused) and
  `pickup_applies` (normal+sneak+machine only) — 3 new tests (37 → **40**).
  TDD red first: the new tests failed to compile (exit 101, forwarded)
  before the rules existed (`test-red.log`).
- Deviations recorded, not faked: the payload rides
  `rftoolsbase:machine_data`, not vanilla `minecraft:block_entity_data`
  (measured strip above); pickup covers only the machine this port ships
  (the `information_screen` has no block-entity Part here and stays
  wrench-inert); a machine broken by mining still drops plain (slice-1
  deviation 4, unchanged — only the wrench pickup carries state).

### Harness facts measured this slice (phase P had never run)

- Red 1 (`e2e-red1-pickup-components.log`, `EXIT:1`): pickup fired (cell
  `minecraft:air`, item back x1 in slot 0) but components read only
  `{"rftoolsbase:infused":0}` — the vanilla payload strip measured above.
  After the carry switch the parsed payload reads exact:
  `Items:[{Slot:0b,count:1,id:"rftoolsbase:dimensionalshard"},{Slot:1b,components:{"rftoolsbase:infused":256},count:1,id:"rftoolsbase:machine_infuser"}],energy:600,id:"rftoolsbase:machine_infuser",infused:0,infusing:0`.
- Red 2/3 (`e2e-red2-replace-consume.log`, `e2e-red3-replace-interact.log`):
  re-place numbers were exact in both, but the held stack's consumption
  flipped between runs (survives with `ctl place`, survives with the native
  interact, consumed in the next run) — a client inventory sync race around
  the gamemode switch. Phase P therefore asserts the exact disjunction
  (empty, or the exact returned stack unchanged); any third state fails.
- The launcher moved to pin `7ec3f5b` mid-slice (owner ruling: in-flight
  `11cd443` slices finish as briefed). `launcher-game.sh` now refuses this
  pin, so the game was built with the retained launcher-0.2.92 binary on an
  isolated instance (`rftoolsbase-e2e-11cd443`, nightly-2026-12-06-11cd443),
  exported by the same hardlink rules (`launcher-build-final.log`:
  `native-11cd443-584d8086c491`, manifest/lib/runtime cmp-identical).

### Ladder (pin `11cd443`; `BUILD_LOCAL` unset forwarded first per step)

All compile steps ran **forwarded** except where named: test **40 passed**
forwarded · clippy 0 warnings (local slot; step=clippy is not forwarded —
the wrenchselect precedent) · fmt clean forwarded · build ×2 forwarded
byte-identical · check forwarded exit 0. **Fits** forwarded failed
(`no SDK release for a build starting 11cd443`, `fits-forwarded-final.log`),
so fits ran scoped-local for step=check after that logged failure
(`11cd443 made for`, exit 0). `verify-sdk-package.py` 1/1. Only **step=e2e**
went scoped-local: the forwarded run failed with the known precedent
(launcher `GAME` not carried remotely — `missing horizon-client:
…/target/horizon-cargo/fast/horizon-client`, `e2e-forwarded2.log`), so
`BUILD_LOCAL=1` was used for step=e2e only.
Evidence: `ports/_shared/evidence/rftoolsbase/wrenchpickup/` (gate:
`wrenchpickup-gate/gate.log`).

Package: **83,115 B**, SHA-256
`a2c5c445f4b7bc045b8e5cfe669cbb28b50f53309cf2e855fd1aaa32194ad6f5`, 96 entries.

### In-game transcript (quoted from `e2e.log`, same run as A–O)

```
== P control: a sneak click on the stone floor picks nothing up ==
  stone sneak use: floor still minecraft:stone, machine state 'rftoolsbase:machine_infuser[facing=east]'
  stone sneak control done: machine numbers+facing unchanged exact, no machine item, wrench=1
== P pickup: sneak-interact the placed machine; it becomes air and its item returns x1 ==
  cell after the sneak pickup: {"block":"minecraft:air","loaded":true,"pos":[202,101,0],"state":"minecraft:air"}
  returned machine entry (parsed): [{"components":"{\"rftoolsbase:infused\":0,\"rftoolsbase:machine_data\":{Items:[{Slot:0b,count:1,id:\"rftoolsbase:dimensionalshard\"},{Slot:1b,components:{\"rftoolsbase:infused\":256},count:1,id:\"rftoolsbase:machine_infuser\"}],energy:600,id:\"rftoolsbase:machine_infuser\",infused:0,infusing:0}}","count":1,"item":"rftoolsbase:machine_infuser","slot":0}]
  pickup done: cell is minecraft:air, machine item back x1 with saved-state components, wrench=1
== P re-place: placing the returned item reads back the exact pre-pickup numbers ==
  re-placed cell read back: {"block":"rftoolsbase:machine_infuser","loaded":true,"pos":[202,101,0],"state":"rftoolsbase:machine_infuser[facing=west]"}
  Machine Infuser at [202, 101, 0]: 600/60000 FE, infusing 0/5, block infused 0/256, shard rftoolsbase:dimensionalshard x1, target rftoolsbase:machine_infuser x1 infused 256, t=1506 nonce=15
  re-place done: exact pre-pickup numbers restored (energy=600 infusing=0 block=0 shard='rftoolsbase:dimensionalshard x1' target='rftoolsbase:machine_infuser x1 infused 256')
PASS: …
EXIT:0
```

Vision: `rftoolsbase-filter-screen.png` (read view titled
`Mode: Whitelist (2 entries)` with diamond + emerald slots and the capture
line in chat) and `rftoolsbase-card-screen.png` (Crafting GUI with the
machine_frame grid and result, card ×8 held) were opened with the read tool
and match the parsed assertions. Phase P is parsed-state proof
(`ctl block`/`ctl inventory`/`info`); no screenshot is taken for it.

SELFTEST=1: `FAIL: SELFTEST: the sneak pickup removed the machine at
202,101,0 to minecraft:air, so the assertion is alive` + `EXIT:1`
(`e2e-selftest.log`). (SELFTEST moved from O to P this slice; O keeps its
flip-both-ways assertions and L its rotate numbers plus stone control, M/N
their legs, all in the same run.)

### Coverage at this pin (0.2.8)

| Family | Coverage |
|---|---|
| `machine_infuser` block + BE + menu/tooltip | **tested** — A–G same run |
| `machine_frame` recipe | **tested** — H |
| `infused_diamond` / `infused_enderpearl` | **tested** — I/J |
| `information_screen` block/item | **tested (placement)** — K; wrench pickup for it **not ported** (no BE Part in this port) |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured unchanged |
| `smartwrench` (normal mode: craft, tooltip, rotate) | **tested** — L same run (facing north→east, numbers unchanged exact, stone control) |
| `smartwrench` air mode toggle | **tested** — O same run (flip and back exact, announcements exact) |
| `smartwrench` sneak pickup | **tested** — P same run: stone sneak-click changes nothing exact (no item); sneak-interact on the machine at [202, 101, 0] reads `minecraft:air`, item back x1 carrying `rftoolsbase:machine_data` (energy 600, both slots, target infused 256) + `rftoolsbase:infused`; re-place reads the exact pre-pickup numbers; SELFTEST EXIT:1. The `blocked(wrench-pickup)` row is resolved |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured unchanged |
| `filter_module` (craft, sneak-capture, read view) | **tested** — M same run (screenshot read and matching) |
| `filter_module` editable GUI, non-chest inventories | **not ported** — read view only |
| `crafting_card` (craft ×8, GUI store, read-back) | **tested** — N same run (screenshot read and matching) |
| `crafting_card` invalid-grid storage, JEI transfer, prefill | **not ported** |
| `tablet`, `tablet_filled` | **not ported** — no `ITabletSupport` consumer in this port |
| `manual` | `blocked(no-open-book-handle)` — re-measured unchanged |
| shard ores/worldgen, `security_manager`, Patchouli guide | **not ported** (worldgen-last) |

### Changelog 0.2.8

Adds the Smart Wrench sneak pickup: a sneak right-click with the normal-mode
wrench on a Machine Infuser picks it up — the block becomes air and its item
returns to the inventory carrying its saved energy, infusion countdown,
block level and both slot contents, so re-placing it restores the exact
pre-pickup state — proven in game at [202, 101, 0] (parsed payload exact,
re-place numbers exact) with a stone-floor sneak-click control, rotate,
select-toggle, filter and crafting-card legs unchanged in the same run.
Select-mode association stays blocked (no selector block in this port).
Version 0.2.8; 40 tests green.

### Next slice

**The Filter Module's sneak-click-a-block entry** — the recorded
`not ported` row above (`filter_module` editable GUI / sneak-click-a-block).
Gate first: upstream patchouli `tools/filtermodule` + lang `.gold`
(`Sneak-right click on a block to add that block to the filter`) against the
`11cd443` surface this port already reads for capture
(`on_item_use_first` + `is_secondary_use_active` + the
`rftoolsbase:filter` component); absent surface → `blocked(symbol)`. It fits
the same `machines` tier as a second click rule on the existing Filter Part.
The in-game assertion that would prove it: with the module held
(`ctl key shift down`), sneak-click a known block (e.g. the placed
`rftoolsbase:machine_infuser` at [202, 101, 0]) and parse `ctl inventory` —
the held module's `rftoolsbase:filter` component gains exactly that block id
(count 1) merged into its captured entries, the block itself unchanged —
with the same sneak-click on air (or on a chest, phase M's capture) as the
controls, and phases M/N/L/P unchanged exact in the same run. Re-measure
`blocked(no-neighbour-energy-read)`, `blocked(no-smartwrench-selector-block)`
and `blocked(no-open-book-handle)` at the then-pin before other work.

## Recut to 7ec3f5b + Filter Module sneak-click-a-block entry (2026-12-14, 0.2.9)

### Recut first (logged in `evidence/rftoolsbase/filterentry-gate/gate.log` and `evidence/rftoolsbase/filterentry-recut/`)

Slot status first: no `rftoolsbase` lease or orphan to adopt (local queue
5/5 running with a waiting list throughout, so every compile step forwarded
with `BUILD_LOCAL` unset; the launcher game build and the e2e legs name the
queue state and their fresh forwarded failures below). `[native] horizon`
→ **`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`** (mixins `e59da909…`
unchanged), version held at **0.2.8** for the recut proof; `.horizon/sdk`
deleted before the first build. **No signature adaptation was needed**: the
0.2.8 sources compile and test green at `7ec3f5b` unchanged (forwarded
`cargo horizon-mod build` answered `SDK 7ec3f5b`, forwarded `cargo test`
**40 passed**). The recut package (83,144 B, SHA-256 `f13c1f79…`) was
proven in game on a `7ec3f5b` game: phases A–P PASS + `EXIT:0` in one run
(`e2e-recut-red1.log`; the first recut run flaked at phase P pickup count 2,
see harness facts). Standing blocked rows re-measured at `7ec3f5b` in the
gate log, all unchanged with name-level census citations:
`blocked(no-neighbour-energy-read)` (0 neighbour/neighbor names in any
surface section), `blocked(no-open-book-handle)` (0 `open_book`/`openBook`
names), `blocked(no-smartwrench-selector-block)` (0 `ISmartWrenchSelector`/
`selectBlock` names and no implementing block in this port).

Launcher note (campaign-wide, measured): the released launcher 0.2.109
refuses the `7ec3f5b` SDK (`calls.json: unknown asset kind "calls"`, exit
10; forwarded attempts exit 7, remote has no `7ec3f5b` nightly/MC install).
The games for this slice were built with a calls-aware `horizon-launcher`
built from the pin checkout (`pins/horizon-7ec3f5b/launcher`, slot step
=build, exit 0, `launcher-tool-build.log`) running the same `native-build`
the script runs, exported by the same hardlink rules
(`launcher-native-build*.log`; `native-mods.json` horizon `7ec3f5b…`,
rftoolsbase only, `left_out` empty, sources cmp-identical).

### Gate (first, logged in `evidence/rftoolsbase/filterentry-gate/gate.log`)

Upstream semantics cited from the jar (`rftoolsbase-1.21-6.0.11.jar`,
SHA-256 `5195ba53…`): patchouli `tools/filtermodule` — "Sneak right click
on an inventory (like a chest) to add all items/block in that inventory to
the filter" and "Sneak right click on a block in the world to add that
block to the filter"; lang `.gold` the same two clauses; classes
`FilterModuleItem` (`useOn`, `getBlockState`, `addStack`),
`FilterModuleData` (`stacks;tags;blacklist;damage;components;mod`),
`FilterModuleInventory` (`addAll`/`addStack`/`addTag`). Capture surfaces at
`7ec3f5b` per part, all present: sneak `is_secondary_use_active` read at
`on_item_use_first` (phase-M precedent), held-module slot read/write
(`selected_slot`/`inventory_slots`/`set_inventory_slot`, phases M/P),
`rftoolsbase:filter` component read/merge/write (`filter_from_stack` +
`write_filter`, phase M), clicked block id (`LevelRef::block`), and the
block-unchanged guarantee (entry returns `Success` before the block's own
use and never calls `set_block`). Verdict: **carried** as a second click
rule on the existing Filter Part.

### What landed (0.2.9)

- Behaviour: a sneak click with the module held on any non-chest,
  non-air block adds that block's id at count 1 to the held stack's
  `rftoolsbase:filter` entries — merged capture-style (an id already
  present gains one instead of a second slot), mode and existing entries
  preserved, display cap 27 — tells the player the merged capture line
  and opens the read view, with the click consumed so the block itself is
  never opened, turned or removed. Chest capture (phase M) unchanged;
  air and plain clicks fall through untouched.
- Runtime: `FilterTarget` (Chest/Block/Air), `FilterAction::AddBlock`,
  `add_filter_entry` — 4 new tests (40 → **44**). TDD red first: the new
  tests failed to compile (exit 101, forwarded, `test-red.log`) before
  the rules existed.
- Recut adaptation in the pickup glue: after the returned item is given,
  the machine's two slots are cleared before the block is set to air, so
  removing the block cannot spill its contents loose. Measured need: the
  first recut run read a machine item count of 2 after the pickup (a
  spilled slot-1 stack picked straight back up); with the clear, the
  parsed pickup reads exactly one entry carrying `rftoolsbase:machine_data`
  and no loose shard. Upstream `playerDestroy` likewise drops only the
  carried item. The harness also gained parsed diagnostic echoes at the
  pickup and the CTL default moved `horizon-11cd443` → `horizon-7ec3f5b`.
- Manifests bumped to **0.2.9** (verified unused; both manifests, README,
  manifest description). No registry-entry edits (orchestrator/publisher).

### Harness facts measured this slice (phase Q had never run)

- Q run 1 (`e2e-final.log`, `EXIT:1`): the held shift did not survive the
  teleport to the chest (sneaking read false); the chest control now
  re-presses shift down across its click, as phase M does.
- Q run 2 (`e2e-final2.log`, `EXIT:1`): the entry itself was exact, but
  the read-back plain use failed because the entry click's read view was
  still open (a click with a screen open is refused); the read-back now
  closes the screen first.
- Recut run 1 flaked at the phase-P pickup (count 2, no dump kept); the
  diagnostic rerun read exactly one `machine_data` entry and shard count
  0. The slot clear above removes the spill source either way.

### Ladder (pin `7ec3f5b`; `BUILD_LOCAL` unset forwarded first per step)

Evidence: `ports/_shared/evidence/rftoolsbase/filterentry-recut/` (gate:
`filterentry-gate/gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`FilterTarget`/`AddBlock`/`add_filter_entry` missing) |
| test | forwarded | **44 passed**, 0 failed |
| clippy | forwarded | exit 0, 0 warnings |
| fmt | forwarded `--check` (diff applied by hand, re-checked) | `FMT_OK` |
| build ×2 | forwarded | **84,705 B**, SHA-256 `9f8ddb07aa8c34a1ad677926c23f1940b09aef84b6eb8a820946f2a22626fec1`, byte-identical (`CMP_IDENTICAL`) |
| check | forwarded, `HORIZON_SDK_BASE` = `7ec3f5b` channel | `rftoolsbase 0.2.9 (native-mod, format native-1/7ec3f5b…/e59da90…, for 26.3)`, exit 0 |
| fits | forwarded | `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (44 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC), released launcher exit 10 (`calls`) → pin-built calls-aware launcher, local slot step=build | `native-7ec3f5b-cf255c3a8558`, rftoolsbase 0.2.9 only, cmp-identical sources |
| e2e | forwarded **failed** fresh (far-side cache path / cwd, exit 127) → scoped-local step=e2e only | A–Q **PASS**, `EXIT:0` |
| e2e SELFTEST | scoped-local | **FAIL** at Q naming the observed entry, `EXIT:1` |

Package: **84,705 B**, SHA-256
`9f8ddb07aa8c34a1ad677926c23f1940b09aef84b6eb8a820946f2a22626fec1`, 96 entries.

### In-game transcript (quoted from `e2e-final3.log`, same run as A–P)

```
== Q entry: sneak-click the placed machine_infuser; the held module gains exactly that block id count 1 ==
  filter entry after the block entry (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"},{count:1,id:\"rftoolsbase:machine_infuser\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  parsed entry line: 'Filter captured Mode: Whitelist: minecraft:diamond x5, minecraft:emerald x5, rftoolsbase:machine_infuser x1'
== Q read-back: a plain use reopens the view with the block entry; the machine is unchanged ==
  parsed read-back title: 'Mode: Whitelist (3 entries)' slots: [{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1},{"slot":302,"item":"rftoolsbase:machine_infuser","count":1}]
  machine state after Q: 'rftoolsbase:machine_infuser[facing=west]' (before 'rftoolsbase:machine_infuser[facing=west]')
  entry done: rftoolsbase:machine_infuser x1 merged into the captured entries (parsed component + line + read view exact), block state and numbers unchanged exact, air and chest controls inert exact
PASS: …
EXIT:0
```

The air control parsed the held entry unchanged exact after a held-shift
sky use; the chest control parsed title `Mode: Whitelist (2 entries)` and
the same unchanged exact entry (no `minecraft:chest` entry).

Vision: `rftoolsbase-filter-screen.png` and `rftoolsbase-card-screen.png`
(copied into the evidence folder) were opened and read — the filter read
view titled `Mode: Whitelist (2 entries)` with a diamond and an emerald in
its first slots and the capture line in chat, and the Crafting GUI showing
the machine_frame grid with the frame in the result slot and the card x8
held — both matching the parsed assertions in the same run. Phase Q is
parsed-inventory/state proof; no screenshot is taken for it.

SELFTEST=1: `FAIL: SELFTEST: the sneak-click entry added
rftoolsbase:machine_infuser x1 to the held module, so the assertion is
alive (observed …)` + `EXIT:1` (`e2e-selftest.log`). (SELFTEST moved from
P to Q this slice; P keeps its stone control and exact re-place numbers,
M/N/O/L their legs, all in the same run.)

### Coverage at this pin (0.2.9)

| Family | Coverage |
|---|---|
| `machine_infuser` block + BE + menu/tooltip | **tested** — A–G same run |
| `machine_frame` recipe | **tested** — H |
| `infused_diamond` / `infused_enderpearl` | **tested** — I/J |
| `information_screen` block/item | **tested (placement)** — K |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, unchanged |
| `smartwrench` (normal mode: craft, tooltip, rotate) | **tested** — L same run |
| `smartwrench` air mode toggle | **tested** — O same run |
| `smartwrench` sneak pickup | **tested** — P same run (slot-clear adaptation; parsed payload exact) |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, unchanged |
| `filter_module` (craft, sneak-capture from a chest, Mode/contents read view) | **tested** — M same run (screenshot read and matching) |
| `filter_module` sneak-click-a-block entry | **tested** — Q same run: held-shift air use inert exact; chest sneak-click recaptures identically (title + entry exact, no chest entry); sneak-click on the placed `machine_infuser` at [202, 101, 0] merges exactly `rftoolsbase:machine_infuser` count 1 into the captured diamond x5/emerald x5 (parsed component, entry line and 3-entry read view exact), block state `facing=west` and every `/rftoolsbase info` number unchanged exact; SELFTEST EXIT:1 |
| `filter_module` editable GUI (mode toggle, tags, NBT/damage), non-chest inventories | **not ported** — read view only; capture always writes Whitelist |
| `crafting_card` (craft ×8, GUI store, component read-back) | **tested** — N same run (screenshot read and matching) |
| `crafting_card` invalid-grid storage, JEI transfer, prefill | **not ported** |
| `tablet`, `tablet_filled` | **not ported** — no `ITabletSupport` consumer in this port |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, unchanged |
| shard ores/worldgen, `security_manager`, Patchouli guide | **not ported** (worldgen-last) |

Parent-pin note for `rftoolspower`: this recut (0.2.9 at `7ec3f5b`) is the
parent half of its power-level two-package slice. The parent package
itself (`rftoolspower` 0.1.24, 242,569 B, SHA-256
`6351995799d8fc315934326c72ada253a3411019bb3a104681598f90f8b68226`) still
names `11cd443` until its own recut; a shared two-package game needs both
packages at `7ec3f5b`.

### Changelog 0.2.9

Re-cut at Horizon `7ec3f5b` (the 0.2.8 sources needed no signature
adaptation; 40 tests green unchanged) and adds the Filter Module
sneak-click-a-block entry: a sneak right-click with the module held on
any non-chest block adds that block as one entry of its filter (merged
count, mode preserved), proven in game on the placed Machine Infuser at
[202, 101, 0] (parsed component exact: captured diamond x5 and emerald x5
plus `rftoolsbase:machine_infuser` x1; entry line and 3-entry read view
exact; block state and machine numbers unchanged) with held-shift air
and chest controls leaving the parsed filter entry unchanged exact. The
wrench pickup now clears the machine's slots before removing the block
so contents cannot spill loose at this pin. The three standing blocked
rows were re-measured at `7ec3f5b` and stand. Version 0.2.9; 44 tests green.

### Next slice

**The Filter Module's editable GUI (mode toggle first)** — the remaining
`not ported` filter row above (editable GUI: mode toggle, tags, NBT/damage).
Gate first: upstream `GuiFilterModule`/`FilterModuleContainer` against the
`7ec3f5b` menu-click surfaces this port's read view already opens with
(`MenusServerHost::open_menu` rows reach the mod; name the exact click
handle or record `blocked(symbol)`). It fits the same `machines` tier as a
third action on the existing Filter Part/component. The in-game assertion
that would prove the toggle: capture a known chest in phase M, open the
filter GUI, toggle Whitelist to Blacklist, and parse `ctl inventory` —
the held module's `rftoolsbase:filter` component reads mode Blacklist with
the same entries exact and the read-view title reads `Mode: Blacklist
(2 entries)` — with the same click sequence on a fresh module (no entries)
changing nothing parsed, and phases M/Q unchanged exact in the same run.
Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module editable GUI mode toggle (2026-12-14, 0.2.10, FINISH-only adoption)

Predecessor died provider-denied after the default e2e PASS; this closing
pass adopts its evidence in `ports/_shared/evidence/rftoolsbase/filtergui-gate/`
rather than redoing it, runs the missing SELFTEST leg on the final bytes,
and writes this section, the slice report and the fresh gates. Adopted
logs were re-read first and no step contradicted them, so no compile or
default-e2e step was redone. Slot status first: 5/5 running, 11 waiting,
no orphan rftoolsbase lease to adopt.

### Gate (adopted `gate.log`, re-read)

Standing blocked rows re-measured at `7ec3f5b` by name census over the SDK
surface and all three stand: `blocked(no-neighbour-energy-read)` (only
neighbour-shape/update names, no handle reads a neighbour block entity
energy buffer), `blocked(no-open-book-handle)` (0 open-book names),
`blocked(no-smartwrench-selector-block)` (0 selector names, no selector
block in this port). Upstream semantics cited in the gate:
`GuiFilterModule.java` lines 51-57, 79-81, 95-100, 221-245, 255-271 and
`FilterModuleContainer.java` lines 38-48 (held module stays in hand while
the GUI edits its stack in place; the Black/White choice rebuilds the
filter data and syncs it). Pin surfaces present at `7ec3f5b`:
`MenusServerHost::open_menu` (screen open, already used by the read view),
`hook:menu_clicked` plus `MenuRef::slot_backing` (click routing),
`ItemStack::apply_components` plus `PlayerRef::set_inventory_slot`
(component write) and in-place menu reopening for the title. Verdict:
EXPRESSIBLE as a minimal toggle — the read view last display slot
(Native 26, screen slot 326) flips the bound module mode via the pure
`toggle_filter_mode` rule (entries preserved, empty filter writes nothing).
Deviation: upstream labelled Black/White image-choice button has no
equivalent widget in `open_menu`; slot click plus title and line readback
stand in for it. Tags, damage, component and mod choices and entry
editing stay not ported.

### Ladder (adopted logs, re-verified by reading)

| Step | Evidence | Result |
|---|---|---|
| test red | `test-red.log` | exit 101 (`toggle_filter_mode` missing) |
| test green / final | `test-green1.log`, `test-final.log` | **46 passed**, 0 failed (44 from 0.2.9 plus 2 toggle tests) |
| clippy | `clippy-final.log` | exit 0, `CLIPPY_OK` |
| fmt | `fmt-final.log`, `fmt-check1.log` | `FMT_OK` |
| build x2 | `build-final1.log`, `build-final2.log` | **87,041 B**, SHA-256 `3271e855e4fe6906c5db5bc734f3ce52631bc39af527b539e8288ebf63fb8758`, byte-identical (`CMP_IDENTICAL`) |
| check + fits | `check-fits-final.log` | `rftoolsbase 0.2.10 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | `verify-sdk-package-final.log` | 1/1, 13 checks ok (46 tests, clippy, check, fits, skills PASS) |
| launcher game | `launcher-build-forwarded.log` (exit 7) then `launcher-build.log` pin-built override | `native-7ec3f5b-7aa041b21336`, rftoolsbase 0.2.10 only, exit 0 |
| e2e default | `e2e-r2.log` scoped-local after `e2e-forwarded.log` exit 127 and `e2e-r1.log` EXIT:127 (harness `screen_title` ordering, fixed before r2) | A-R **PASS**, `EXIT:0` |
| e2e SELFTEST | `e2e-fwd-attempt.log` (forwarded, exit 1, far side has no game binary) then `e2e-selftest.log` scoped-local with the pin-built launcher override | **FAIL** naming the observed entry, `EXIT:1` (closing pass, this run) |

Package on disk re-measured by the closing pass: **87,041 B**, SHA-256
`3271e855e4fe6906c5db5bc734f3ce52631bc39af527b539e8288ebf63fb8758`,
unchanged by the SELFTEST leg (no rebuild was needed or performed).

### In-game transcript (phase R, quoted from adopted `e2e-r2.log`)

```
== R fresh control: the mode-slot click on a fresh module stores nothing ==
  fresh filter entry after the mode click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the mode click (parsed): 'Mode: Whitelist (0 entries)'
== R: filter GUI mode toggle (Whitelist -> Blacklist -> Whitelist on the captured entries) ==
  filter entry after the mode toggle (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"}],mode:\"Blacklist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after the toggle (parsed): 'Mode: Blacklist (2 entries)'
  parsed toggle line: 'Filter mode: Blacklist'
  filter entry after the toggle-back (parsed): [Whitelist entry exact as captured]
  toggle done: mode slot flipped Whitelist->Blacklist (component, title and line exact) and back to the exact captured entry
PASS: ... the filter GUI mode toggle flips the captured module Whitelist->Blacklist (parsed component, title 'Mode: Blacklist (2 entries)' and toggle line exact) and back to the exact captured entry, and the same click on a fresh module stores nothing
EXIT:0
```

Phases M and Q run unchanged exact in the same run (capture, read view,
block entry, air and chest controls all parsed exact before and after R).
Vision: `rftoolsbase-filter-toggle-screen.png` (copied into the evidence
folder) was opened and read in the closing pass — it shows the view titled
`Mode: Blacklist (2 entries)` with a diamond and an emerald in the first
slots and the chat line `Filter mode: Blacklist`, agreeing with the parsed
assertions in the same run.

SELFTEST (closing pass, `e2e-selftest.log`): the harness exact form is
`SELFTEST=1` flipping phase R only. It requires the toggle click to have
flipped nothing, so the observed Blacklist write fails it:
`FAIL: SELFTEST: the GUI mode toggle flipped the held module to Blacklist,
so the assertion is alive (observed ...mode Blacklist...)` plus
`EXIT:1`. The observed entry, not the title, is named (the title
assertion sits after the SELFTEST block and is unreachable in that leg).

### Coverage at this pin (0.2.10)

| Family | Coverage |
|---|---|
| `filter_module` editable GUI mode toggle | **tested** — R same run: fresh-module control stores nothing exact (entry and title `Mode: Whitelist (0 entries)` unchanged); captured module flips Whitelist to Blacklist (parsed component mode Blacklist with diamond x5 and emerald x5 exact, title `Mode: Blacklist (2 entries)`, line `Filter mode: Blacklist`) and back to the exact captured entry; screenshot read and matching; SELFTEST EXIT:1 |
| `filter_module` editable GUI (tags, NBT/damage/component/mod choices, entry editing), non-chest inventories | **not ported** — mode toggle only this slice; capture and entry still write through phases M/Q |
| `filter_module` (craft, sneak-capture, read view) | **tested** — M same run, unchanged exact |
| `filter_module` sneak-click-a-block entry | **tested** — Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.10

Adds the Filter Module editable GUI mode toggle at Horizon 7ec3f5b. The
filter read view gains a mode slot: clicking it flips the held module
between Whitelist and Blacklist with its entries preserved, proven in
game on the captured diamond and emerald entries (parsed component exact
with mode Blacklist, view title Mode Blacklist with 2 entries, toggle
line exact, and back to the exact captured Whitelist entry), while the
same click on a fresh module stores nothing. The fresh control and the
toggle back make the leg fail capable, confirmed by the SELFTEST run
failing at exactly that write. The three standing blocked rows were
re-measured at 7ec3f5b and stand. Version 0.2.10; 46 tests green.

### Next slice

**Filter Module GUI entry editing (remove, then add, one entry by clicking
read-view slots)** — the remaining not-ported filter GUI row above. Gate
first against the same menu-click surface this slice proved
(`hook:menu_clicked` with `MenuRef::slot_backing` Native routing on the
tracked window): name which display slots route entry clicks and which
return `blocked(symbol)`. It fits the same machines tier as the next
action on the existing Filter Part and component. The in-game assertion:
capture phase M, open the view, click the emerald display slot to remove
that entry, and parse the held module — component reads diamond x5 only
with mode unchanged, title reads `Mode: Whitelist (1 entries)`, and a
second click on the removed slot changes nothing; the same click sequence
on a fresh module changes nothing parsed; phases M, Q and R unchanged
exact in the same run; SELFTEST inverts the removal and fails naming the
observed entry. Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module GUI entry-remove click (2026-12-15, 0.2.11)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/filterentryedit-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` by surface name census and stand —
`blocked(no-neighbour-energy-read)` (neighbour names are signal/shape
handles and the removal hook only),
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 selector names).
Upstream: `GuiFilterModule.java` line 75 (Remove button),
153-165 (`removeSelection` deletes the selected stack entry and
refreshes, gated by `canRemove` at 176-178), 231-245 (`slotClicked`
adds a clicked filled slot stack, sneak adds tags);
`FilterModuleContainer.java` 38-48 (module stays in hand).
Routed slots named on the pin surface (`hook:menu_clicked` plus
`handle:MenuRef::slot_backing`, already proven by phase R):
Native 26 is the mode toggle (unchanged); Native 0..=25 with index
below the entry count is the entry-remove route; an empty display slot
routes nothing. The add route (`handle:MenuRef::slot` plus Player
backing) is surface-present but cursor semantics inside a native menu
are unproven in-tree, so add is deferred by the remove-first scope —
recorded as a scope deferral in the gate, not a blocked symbol.
Deviation recorded in the gate: the brief expectation
`Mode: Whitelist (1 entries)` contradicts this port's established
title singular `(1 entry)` (runtime title, unit-pinned since the
capture slice); the artifact wins and `title()` is unchanged.
The slice was stopped by the owner pause after TDD green and resumed
finish-only (`STOPPED.md` in the same evidence folder); the clippy
rerun on resume also fixed one pre-existing `nonminimal_bool` lint in
the wrench toggle (`is_ok` negation to `is_err`, behaviour identical).

### Ladder (pin `7ec3f5b`; forwarded first per step)

Evidence: `ports/_shared/evidence/rftoolsbase/filterentryedit-gate/`
(gate: `gate.log`; pause record: `STOPPED.md`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`remove_filter_entry` missing) |
| test | forwarded | **48 passed**, 0 failed (46 baseline + 2 remove tests) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings (after the one-line lint fix above) |
| fmt | forwarded `--check` (diff applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded | **87,637 B**, SHA-256 `5d59eba0da1d4f1989a03c061e91c9abc806116127dcbd466db57aad38482c2b`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock (stale local lock removed before the final builds) |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.11 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (48 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → pin-built calls-aware launcher, local slot step=build | `native-7ec3f5b-856a7c3fb922`, rftoolsbase 0.2.11 only, exit 0 |
| e2e | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-S **PASS**, `EXIT:0` |
| e2e SELFTEST_S | scoped-local | **FAIL** at S naming the observed entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-R)

```
== S fresh control: an entry-slot click on a fresh module stores nothing ==
  fresh filter entry after the entry click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the entry click (parsed): 'Mode: Whitelist (0 entries)'
  S fresh control done: entry-slot click on the fresh module stored nothing (entry and title unchanged exact)
== S: filter GUI entry-remove click (emerald display slot removes exactly that entry) ==
  filter entry after the removal (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after the removal (parsed): 'Mode: Whitelist (1 entry)'
  parsed remove line: 'Filter entry removed: minecraft:emerald'
  view slots after the removal (parsed): [{"slot":300,"item":"minecraft:diamond","count":1}]
  filter entry after the second click (parsed): [diamond-only Whitelist entry exact, unchanged]
  removal done: emerald entry removed exact (component, title, line and slots), second click inert exact
== S restore: a chest recapture restores the captured entry exact for Q ==
  filter entry after the restore (parsed): [exact phase M capture: diamond x5, emerald x5, Whitelist]
  restore done: chest recapture restored the exact captured entry (Q sees phase M's entry)
PASS: …
EXIT:0
```

Vision: `rftoolsbase-filter-remove-screen.png` (copied into the evidence
folder) was opened and read — the view titled `Mode: Whitelist (1 entry)`
with only a diamond in the first slot and the remove line in chat,
matching the parsed assertions in the same run.

SELFTEST_S=1 (the harness exact form for this leg; `SELFTEST=1` already
fails at R before S is reached): `FAIL: SELFTEST: the GUI entry-remove
click removed minecraft:emerald from the held module, so the assertion
is alive (observed …diamond-only Whitelist entry…)` + `EXIT:1`
(`e2e-selftest-s.log`).

### Coverage at this pin (0.2.11)

| Family | Coverage |
|---|---|
| `filter_module` GUI entry-remove click | **tested** — S same run: fresh-module empty-slot control stores nothing exact; emerald display-slot click on the captured module removes exactly that entry (parsed component diamond x5 only, mode Whitelist unchanged, title `Mode: Whitelist (1 entry)`, line `Filter entry removed: minecraft:emerald`, one-slot view exact); second click on the emptied slot inert exact; chest recapture restores the captured entry exact for Q; screenshot read and matching; SELFTEST_S EXIT:1 |
| `filter_module` GUI entry-add click | **not ported (deferred, surface present)** — gate names `handle:MenuRef::slot` plus Player backing as the route; cursor semantics unproven, remove-first scope landed instead |
| `filter_module` editable GUI (tags, NBT/damage/component/mod choices), non-chest inventories | **not ported** — mode toggle and entry-remove only |
| `filter_module` (craft, capture, read view), sneak-click-a-block entry, GUI mode toggle | **tested** — M/Q/R same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.11

Adds the Filter Module GUI entry-remove click at Horizon 7ec3f5b.
Clicking an entry display slot in the filter view removes exactly that
entry from the held module, proven in game on the captured diamond and
emerald entries (parsed component left with diamond x5 only and the
Whitelist mode unchanged, view title naming one entry, remove line
exact, one-slot view), while a second click on the emptied slot and the
same click on a fresh module store nothing, and a chest recapture
restores the captured entry exact. Entry addition from the GUI stays
deferred: its surface is present and named in the gate, but its cursor
semantics are unproven at this pin. The three standing blocked rows
were re-measured at 7ec3f5b and stand. Version 0.2.11; 48 tests green.

### Next slice

**Filter Module GUI entry-add click (click a filled player-inventory slot
in the view to merge its stack)** — the deferred route named in this
slice gate. Gate first: pin the cursor semantics of a Player-backing
click inside this port native menu (`handle:MenuRef::slot` read at
`menu_clicked` time, whether the native menu itself moves the stack),
and name the exact slot range that routes add clicks versus
`blocked(symbol)`. It fits the same machines tier as the next action on
the existing Filter Part. The in-game assertion: capture phase M,
remove the emerald entry as in phase S, then click the player slot
holding a known emerald stack and parse the held module — component
reads diamond x5 plus emerald at the clicked stack count with mode
unchanged, title back to `Mode: Whitelist (2 entries)`; clicking an
empty player slot and the same sequence on a fresh module change
nothing parsed; phases M, Q, R and S unchanged exact in the same run;
SELFTEST_S2 inverts the addition and fails naming the observed entry.
Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module GUI entry-add click (2026-12-15, 0.2.12)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/filterentryadd-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`
(neighbour names are signal/shape handles and the removal hook only),
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `GuiFilterModule.java:231-245` (`slotClicked` adds a clicked
filled slot stack; sneak adds tags), `:255-259` (sync after edit);
`FilterModuleInventory.java:47-56` (`addStack` copies the stack at
count 1, no-op if the same item and components are already present);
`FilterModuleContainer.java:38-48` (player inventory slots are
ordinary container slots; only the held module slot is special).
Routed slots named: Player backing inventory 0..=35 excluding the
bound module slot routes the add click (the framedblocks applicator
precedent, `hook:menu_clicked` plus `MenuRef::slot_backing`, read the
clicked stack from the player inventory at hook time); an empty
player slot routes nothing; Native 26 (mode) and Native 0..=25
(remove) unchanged. Cursor semantics were measured by the leg, not
assumed: the clicked emerald stack read x5 in player slot 0 before
and after the add click, so the native menu moved nothing and the
copy semantics hold in game. Deviation recorded in the gate: upstream
`addStack` forces count 1 and ignores duplicates; this port merges
the clicked count, matching its capture model (diamond x5 entries),
as the brief asserts.

### Ladder (pin `7ec3f5b`; forwarded first per step)

Evidence: `ports/_shared/evidence/rftoolsbase/filterentryadd-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`add_filter_stack` missing) |
| test | forwarded | **50 passed**, 0 failed (48 baseline + 2 add tests) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **88,484 B**, SHA-256 `0d52f80042a0b05784036315264291f2b3208d497140b732691921aa6024b70d`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.12 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (50 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → pin-built calls-aware launcher, local slot step=build | `native-7ec3f5b-8ad66bfce7ae`, rftoolsbase 0.2.12 only, exit 0 |
| e2e | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-T **PASS**, `EXIT:0` |
| e2e SELFTEST_S2 | scoped-local | **FAIL** at T naming the observed merged entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-S)

```
== T fresh control: an empty player-slot click on a fresh module stores nothing ==
  fresh filter entry after the empty player click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the empty player click (parsed): 'Mode: Whitelist (0 entries)'
== T: filter GUI entry-add click (emerald player slot merges back into the filter) ==
  player emerald stacks before the add click (parsed): [{"count":5,"item":"minecraft:emerald","slot":0}]
  parsed emerald player screen slot: 0
  filter entry after the add click (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after the add click (parsed): 'Mode: Whitelist (2 entries)'
  parsed add line: 'Filter entry added: minecraft:emerald x5'
  player emerald stacks after the add click (parsed, cursor measurement): [{"count":5,"item":"minecraft:emerald","slot":0}]
  filter entry after the empty player click (parsed): [merged entry unchanged exact]
  add done: emerald player click merged exactly x5 (component, title, line and slots), empty player click inert exact
PASS: …
EXIT:0
```

Vision: `rftoolsbase-filter-add-screen.png` (copied into the evidence
folder) was opened and read — the view titled `Mode: Whitelist
(2 entries)` with diamond and emerald in its first slots, the emerald
x5 stack still in the player inventory first slot, and the add line
in chat, matching the parsed assertions in the same run.

SELFTEST_S2=1 (harness exact form; `SELFTEST=1` fails at R and
`SELFTEST_S=1` at S, both before T): `FAIL: SELFTEST: the GUI
entry-add click merged minecraft:emerald x5 into the held module, so
the assertion is alive (observed …diamond x5 + emerald x5 Whitelist…)`
+ `EXIT:1` (`e2e-selftest-s2.log`).

### Coverage at this pin (0.2.12)

| Family | Coverage |
|---|---|
| `filter_module` GUI entry-add click | **tested** — T same run: after the S removal (diamond only, title `Mode: Whitelist (1 entry)`), clicking the filled emerald player slot merges exactly x5 (parsed component diamond x5 + emerald x5, mode unchanged, title `Mode: Whitelist (2 entries)`, line `Filter entry added: minecraft:emerald x5`, two-slot view exact); clicked stack unconsumed (emerald x5 slot 0 before and after, measured); empty player slot inert exact on the captured module and on a fresh module; screenshot read and matching; SELFTEST_S2 EXIT:1 |
| `filter_module` GUI entry-remove click, mode toggle, capture, sneak-click-a-block entry | **tested** — S/R/M/Q same run, unchanged exact |
| `filter_module` editable GUI (tags, NBT/damage/component/mod choices), non-chest inventories | **not ported** — entry add/remove and mode toggle only; upstream sneak-for-tags on slotClicked stays unported |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.12

Adds the Filter Module GUI entry-add click at Horizon 7ec3f5b.
Clicking a filled player inventory slot while the filter view is open
merges that stack into the held module, proven in game after the
entry-remove leg: the emerald stack merges back at its clicked count
(parsed component diamond and emerald entries exact with the Whitelist
mode unchanged, view title naming two entries, add line exact) while
the clicked stack itself stays in the player inventory at the same
count, and empty player slot clicks on both the captured and a fresh
module store nothing. The three standing blocked rows were
re-measured at 7ec3f5b and stand. Version 0.2.12; 50 tests green.

### Next slice

**Filter Module GUI tag toggle (sneak-click entry adds the tag form)** —
upstream `slotClicked` sneak branch (`GuiFilterModule.java:236-240`:
sneak adds the clicked stack item tags instead of the stack) is the
remaining entry-edit route. Gate first: whether the pin menu-click
surface exposes sneaking state and a tag-membership read for the
clicked stack at hook time, or records `blocked(symbol)` for the tag
route. It fits the same machines tier as the next action on the
existing Filter Part. The in-game assertion: capture phase M, open the
view, sneak-click a filled player slot holding a known tagged item and
parse the held module — component gains the tag entry with mode
unchanged and the title count exact, the plain (non-sneak) click on
the same slot adds the stack as in phase T, fresh-module and empty
slot clicks inert exact, phases M/Q/R/S/T unchanged exact in the same
run, SELFTEST_S3 inverts the tag addition and fails naming the
observed entry. Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module GUI sneak-click tag branch (2026-12-15, 0.2.13)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/filtertagtoggle-gate/gate.log`,
logged before any code, with a measured correction appended after the
first e2e round): all three standing rows re-measured at `7ec3f5b`
and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `GuiFilterModule.java:231-245` (`slotClicked`: sneaking adds
every tag of the clicked item via `TagTools.getTags`, else adds the
stack), `FilterModuleInventory.java:74-76` (`addTag` is a set),
`FilterModuleData.java:14` (tags are a separate list field upstream).
Pin surfaces: sneak state at `menu_clicked` via
`PlayerRef::is_secondary_use_active` (already proven by phases M/Q),
tag membership via `Tags::item_tags` plus `Tags::name` (proven
in-tree by rftoolsstorage), component write via the existing
round-trip. Port form stated: a tag joins the unified items list as
a `#tag` entry at count 1 (deduped like upstream's set), title counts
it, and it renders no display stack. The leg item was measured from
the prepared 26.3 resources: `minecraft:redstone` is in exactly one
item tag, `minecraft:trim_materials`, direct and transitive.
Measured correction: holding the shift key with the screen open did
not set the server secondary-use flag in the first e2e round (the
plain branch appended the stack instead; kept as `e2e-round1.log`).
The pin carries the click type in `MenuClickedEvent.mode`
(QUICK_MOVE = 1, `lan/menu.rs`), and a real shift-click in a container
arrives as QUICK_MOVE, so the tag branch keys on secondary-use-active
or mode 1, driven in the harness by `click-slot shift`.

### Ladder (pin `7ec3f5b`; forwarded first per step)

Evidence: `ports/_shared/evidence/rftoolsbase/filtertagtoggle-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`add_filter_tags` missing) |
| test | forwarded | **52 passed**, 0 failed (50 baseline + 2 tag tests) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **89,469 B**, SHA-256 `a39c7ec4422b23f5f9c7fae9b53809cb4597dea09af058109c20e950a4289554`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.13 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (52 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → pin-built calls-aware launcher, local slot step=build | `native-7ec3f5b-79639d169bad`, rftoolsbase 0.2.13 only, exit 0 |
| e2e round 1 | scoped-local | **FAIL** at U (key-shift did not reach the server flag; plain branch ran) — kept as `e2e-round1.log`, correction measured and gated |
| e2e round 2 | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-U **PASS**, `EXIT:0` |
| e2e SELFTEST_S3 | scoped-local | **FAIL** at U naming the observed tag entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-T)

```
== U fresh control: a sneak click on an empty player slot of a fresh module stores nothing ==
  fresh filter entry after the sneak empty click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the sneak empty click (parsed): 'Mode: Whitelist (0 entries)'
== U: filter GUI sneak-click adds the clicked item's tag (redstone -> #minecraft:trim_materials) ==
  filter entry after the tag click (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"},{count:1,id:\"#minecraft:trim_materials\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after the tag click (parsed): 'Mode: Whitelist (3 entries)'
  parsed tag line: 'Filter entry added: #minecraft:trim_materials'
  view slots after the tag click (parsed): [diamond and emerald display stacks only; the tag entry renders no stack]
== U plain differential: a plain click on the same redstone slot adds the stack as in T ==
  filter entry after the plain click (parsed): [tag entry then {count:4,id:"minecraft:redstone"} appended, mode Whitelist]
  view title after the plain click (parsed): 'Mode: Whitelist (4 entries)'
  parsed plain add line: 'Filter entry added: minecraft:redstone x4'
  filter entry after the sneak empty click (parsed): [unchanged exact]
  tag done: sneak click appended exactly #minecraft:trim_materials x1 (component, title, line exact), plain click appended redstone x4 as in T, sneak empty click inert exact
PASS: …
EXIT:0
```

Vision: `rftoolsbase-filter-tag-screen.png` (copied into the evidence
folder) was opened and read — the view titled `Mode: Whitelist
(3 entries)` with diamond and emerald rendered and the third entry
slot blank (the tag entry renders no stack, as stated), the add line
in chat, matching the parsed assertions in the same run.

SELFTEST_S3=1 (harness exact form; SELFTEST fails at R, SELFTEST_S at
S, SELFTEST_S2 at T, all before U): `FAIL: SELFTEST: the GUI sneak
tag click added #minecraft:trim_materials to the held module, so the
assertion is alive (observed …)` + `EXIT:1` (`e2e-selftest-s3.log`).

### Coverage at this pin (0.2.13)

| Family | Coverage |
|---|---|
| `filter_module` GUI sneak-click tag branch | **tested** — U same run: sneak (shift) click on the filled redstone player slot appends exactly `#minecraft:trim_materials` count 1 (redstone's only item tag, measured from the prepared resources; parsed component exact with mode unchanged, title `Mode: Whitelist (3 entries)`, line exact, tag entry renders no display stack); plain click on the same slot then appends the redstone stack x4 as in T (differential exact); sneak clicks on empty player slots inert exact on the captured module and on a fresh module; screenshot read and matching; SELFTEST_S3 EXIT:1 |
| `filter_module` GUI entry-add/remove clicks, mode toggle, capture, sneak-click-a-block entry | **tested** — T/S/R/M/Q same run, unchanged exact |
| `filter_module` GUI (damage/component/mod choice toggles, expand-to-tags), non-chest inventories | **not ported** — entry add/remove, mode toggle and tag branch only |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.13

Adds the Filter Module GUI sneak-click tag branch at Horizon 7ec3f5b.
A shift-click on a filled player inventory slot while the filter view
is open adds that item tags to the held module instead of its stack,
proven in game on a redstone stack (parsed component gains exactly
the trim_materials tag entry at count 1 with the Whitelist mode
unchanged, view title naming three entries, add line exact), while a
plain click on the same slot still adds the stack itself and sneak
clicks on empty slots store nothing on either a captured or a fresh
module. The three standing blocked rows were re-measured at 7ec3f5b
and stand. Version 0.2.13; 52 tests green.

### Next slice

**Filter Module GUI damage-ignore toggle (the remaining choice
toggles)** — upstream `GuiFilterModule.java:83-91` damage, component
and mod image choices (`updateSettings` rebuilds the data with the
flags). Gate first: which of the three flags the pin component write
can carry today, which display slot routes each toggle without
colliding with the mode slot (Native 26) or entry slots (Native
0..=25), and the exact component/title form — or `blocked(symbol)`
per flag. It fits the same machines tier as the next action on the
existing Filter Part. The in-game assertion for the first flag that
gates expressible: capture phase M, toggle damage-ignore on in the
view, parse the held module — component carries the damage flag with
entries and mode unchanged exact and the toggle line exact; toggle
back restores the exact captured entry; the same click on a fresh
module changes nothing parsed; phases M/Q/R/S/T/U unchanged exact in
the same run; SELFTEST_S4 inverts the toggle and fails naming the
observed entry. Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module GUI damage toggle (2026-12-15, 0.2.14)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/damageignore-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream per flag (`GuiFilterModule.java`): blacklist choice at
79-81, damage choice at 83-86 (Off = ignore damage, On = damage must
match), components choice at 87-90, mod choice at 91-94; initial
choices read from the held stack at 100-103 (all default false);
`updateSettings` at 261-271 rebuilds the whole record preserving
stacks, tags and the other choices. Pin routing named without
collision: Native 26 (screen 326) mode toggle, Native 0..=25 with
index below the entry count entry-remove, and the new Native 25
(screen 325, second-to-last display slot by the mode-slot precedent)
damage toggle, routed before remove; a filter with 26+ entries
shadows remove at slot 25, the same cap class as the mode slot.
Components and mod toggles are surface-present (same bool-key write)
but deferred by the minimal-subset scope — no missing symbol, with
Native 24 named as the future components slot. Component form: NBT
has no bool variant, so Java's byte form rides — `damage:1b` present
only when the must-match flag is on, absent when off, so toggling
back restores the byte-exact capture component. Title unchanged
(mode + entry count); toggle lines `Filter damage mode: match` and
`Filter damage mode: ignore`.

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/damageignore-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`toggle_damage_ignore` / `damage` / slot missing) |
| test | forwarded | **55 passed**, 0 failed (52 baseline + 3 damage tests, incl. flag preservation through mode/remove/add/tag edits) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diff applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **90,418 B**, SHA-256 `918b32c587886f24717fcab261bce8ce61003694ededc58b665b7d1bd502bb59`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.14 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (55 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → pin-built calls-aware launcher, local slot step=build | `native-7ec3f5b-14f6c84de396`, rftoolsbase 0.2.14 only, exit 0 |
| e2e (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-V **PASS**, `EXIT:0` |
| e2e SELFTEST_S4 | scoped-local | **FAIL** at V naming the observed damage entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-U)

```
== V fresh control: the damage-slot click on a fresh module stores nothing ==
  fresh filter entry after the damage click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the damage click (parsed): 'Mode: Whitelist (0 entries)'
== V: filter GUI damage toggle (damage slot on, then back exact) ==
  filter entry after damage on (parsed): [{"components":"{\"rftoolsbase:filter\":{damage:1b,items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"},{count:1,id:\"#minecraft:trim_materials\"},{count:4,id:\"minecraft:redstone\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after damage on (parsed): 'Mode: Whitelist (4 entries)'
  parsed damage-on line: 'Filter damage mode: match'
  filter entry after damage back (parsed): [exact pre-toggle entry, no damage key]
  parsed damage-off line: 'Filter damage mode: ignore'
  damage done: damage slot flipped on (component damage:1b exact, entries/mode/title unchanged, line exact) and back to the exact pre-toggle entry
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read): `rftoolsbase-filter-damage-screen.png`
(copied into the evidence folder) was opened and read — the view
titled `Mode: Whitelist (4 entries)` with diamond, emerald and
redstone rendered (the tag entry slot blank as stated) and the
`Filter damage mode: match` line in chat, matching the parsed
assertions in the same run.

SELFTEST_S4=1 (harness exact form; SELFTEST fails at R, SELFTEST_S at
S, SELFTEST_S2 at T, SELFTEST_S3 at U, all before V): `FAIL:
SELFTEST: the GUI damage toggle flipped the held module to
damage-match, so the assertion is alive (observed …damage:1b…)`
+ `EXIT:1` (`e2e-selftest-s4.log`).

### Coverage at this pin (0.2.14)

| Family | Coverage |
|---|---|
| `filter_module` GUI damage toggle | **tested** — V same run (offscreen): fresh-module damage-slot click stores nothing exact; on the captured/tagged module the click writes exactly `damage:1b` (parsed component exact with entries, mode and title unchanged, toggle line exact) and back restores the byte-exact pre-toggle entry with the line exact; unit pins prove the flag survives mode/remove/add/tag edits; screenshot read and matching; SELFTEST_S4 EXIT:1 |
| `filter_module` GUI components / mod choice toggles | **deferred (surface present)** — gate names the same bool-key write and Native 24 as the future components slot; minimal-subset scope landed damage only |
| `filter_module` GUI entry add/remove, tag branch, mode toggle, capture, sneak-click-a-block entry | **tested** — T/S/U/R/M/Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.14

Adds the Filter Module GUI damage toggle at Horizon 7ec3f5b. The
second-to-last display slot flips the damage must-match flag on the
held module, proven in game on the captured entries (parsed component
gains exactly the damage byte with entries, mode and title unchanged
and the toggle line exact, then toggling back restores the exact
pre-toggle entry), while the same click on a fresh module stores
nothing. The components and mod toggles stay deferred: their write
surface is present and named in the gate, with the next display slot
reserved for them. The three standing blocked rows were re-measured
at 7ec3f5b and stand. Version 0.2.14; 55 tests green.

### Next slice

**Filter Module GUI components toggle (next choice flag)** — upstream
`GuiFilterModule.java:87-90` components choice, same `updateSettings`
write path as damage. Gate first: the Native 24 slot routing (entry
remove at 24+ shadowed, state the cap), the `components:1b` component
form and `Filter component mode: match/ignore` line forms, and flag
preservation through damage/mode/remove/add/tag edits. It fits the
same machines tier as the next action on the existing Filter Part.
The in-game assertion: capture phase M, toggle components on, parse
the held module — component carries `components:1b` with entries,
mode, damage flag and title unchanged exact and the toggle line
exact; toggle back restores the exact pre-toggle entry; the same
click on a fresh module changes nothing parsed; phases
M/Q/R/S/T/U/V unchanged exact in the same run; SELFTEST_S5 inverts
the toggle and fails naming the observed entry (offscreen screenshot
read-opened). Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module GUI components toggle (2026-12-15, 0.2.15)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/componentstoggle-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `GuiFilterModule.java:87-90` components choice (Off =
ignore components, On index 1 = components must match), initials
from the held stack at 100-103 (default false), and
`updateSettings` at 261-271 preserving stacks, tags, mode and the
damage choice. Pin routing without collision: Native 26 (screen
326) mode, Native 25 (screen 325) damage, entries Native 0..=23
remove below the toggle slots, and the new Native 24 (screen 324)
components toggle routed before remove — a filter with 25+ entries
shadows remove at slot 24, the same stated cap class as damage at
25+ and mode at 26+. Component form re-derived from damage: NBT
byte `components:1b` present only when on (absent = false), BTreeMap
key order components, damage, items, mode in the parsed form, and
toggling back restores the byte-exact prior entry. Title unchanged;
lines `Filter component mode: match` / `Filter component mode:
ignore`. The mod toggle stays deferred (surface present, Native 23
named future slot).

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/componentstoggle-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`toggle_components_match` / field / slot missing) |
| test | forwarded | **58 passed**, 0 failed (55 baseline + 3 components tests, incl. preservation through damage/mode/remove/add/tag edits) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diff applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **91,016 B**, SHA-256 `ad2b31e641405c520ab12b80a2eccc2ae39615fc17497e0f7dd2609ae670e6aa`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.15 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (58 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → pin-built calls-aware launcher, local slot step=build | `native-7ec3f5b-f231d74cd413`, rftoolsbase 0.2.15 only, exit 0 |
| e2e (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-W **PASS**, `EXIT:0` |
| e2e SELFTEST_S5 | scoped-local | **FAIL** at W naming the observed components entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-V)

```
== W fresh control: the components-slot click on a fresh module stores nothing ==
  fresh filter entry after the components click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the components click (parsed): 'Mode: Whitelist (0 entries)'
== W: filter GUI components toggle (components slot on; damage and remove preserve it) ==
  filter entry after components on (parsed): [{"components":"{\"rftoolsbase:filter\":{components:1b,items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"},{count:1,id:\"#minecraft:trim_materials\"},{count:4,id:\"minecraft:redstone\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after components on (parsed): 'Mode: Whitelist (4 entries)'
  parsed components-on line: 'Filter component mode: match'
  filter entry with both flags (parsed): [{components:1b,damage:1b,items unchanged,mode unchanged}]
  filter entry after damage back off (parsed): [components-only entry exact as after toggle-on]
  filter entry after the remove (parsed): [{components:1b,items:[diamond,#trim,redstone],mode unchanged}]
  filter entry after components back (parsed): [no flag keys, items exact]
  parsed components-off line: 'Filter component mode: ignore'
  components done: components slot flipped on (component components:1b exact, entries/mode/damage/title unchanged, line exact), preserved through damage and remove, and back off exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read): `rftoolsbase-filter-components-screen.png`
(copied into the evidence folder) was opened and read — the view
titled `Mode: Whitelist (4 entries)` with diamond, emerald and
redstone rendered (tag slot blank) and the `Filter component mode:
match` line in chat, matching the parsed assertions in the same run.

SELFTEST_S5=1 (harness exact form; earlier SELFTEST flips all fail
before W): `FAIL: SELFTEST: the GUI components toggle flipped the
held module to components-match, so the assertion is alive
(observed …components:1b…)` + `EXIT:1` (`e2e-selftest-s5.log`).

### Coverage at this pin (0.2.15)

| Family | Coverage |
|---|---|
| `filter_module` GUI components toggle | **tested** — W same run (offscreen): fresh-module components-slot click stores nothing exact; on the captured/tagged module the click writes exactly `components:1b` (parsed component exact with entries, mode, damage flag and title unchanged, toggle line exact); a damage toggle round-trip carries both flags exact and back; an entry remove keeps `components:1b` exact; toggle back drops exactly the flag; unit pins prove preservation through damage/mode/remove/add/tag edits; screenshot read and matching; SELFTEST_S5 EXIT:1 |
| `filter_module` GUI mod choice toggle | **deferred (surface present)** — gate names Native 23 as the future slot; minimal-subset scope landed components only |
| `filter_module` GUI damage toggle, entry add/remove, tag branch, mode toggle, capture, sneak-click-a-block entry | **tested** — V/T/S/U/R/M/Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.15

Adds the Filter Module GUI components toggle at Horizon 7ec3f5b. The
third-to-last display slot flips the components must-match flag on
the held module, proven in game (parsed component gains exactly the
components byte with entries, mode, damage flag and title unchanged
and the toggle line exact; the flag survives a damage toggle
round-trip and an entry remove exact; toggling back restores the
exact prior entry), while the same click on a fresh module stores
nothing. The mod toggle stays deferred: its write surface is present
and named in the gate, with the next display slot reserved for it.
The three standing blocked rows were re-measured at 7ec3f5b and
stand. Version 0.2.15; 58 tests green.

### Next slice

**Filter Module GUI mod toggle (last choice flag)** — upstream
`GuiFilterModule.java:91-94` mod choice, same `updateSettings` write
path. Gate first: Native 23 routing (remove at 23+ shadowed, stated
cap), `mod:1b` component form, `Filter mod mode: match/ignore` lines,
and preservation through damage/components/mode/remove/add/tag edits.
It fits the same machines tier as the next action on the existing
Filter Part. The in-game assertion: capture phase M, toggle mod on,
parse the held module — component carries `mod:1b` with entries,
mode, damage, components and title unchanged exact and the toggle
line exact; toggle back restores the exact prior entry; the same
click on a fresh module changes nothing parsed; phases
M/Q/R/S/T/U/V/W unchanged exact in the same run (offscreen screenshot
read-opened); SELFTEST_S6 inverts the toggle and fails naming the
observed entry. Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module GUI mod toggle (2026-12-15, 0.2.16)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/modtoggle-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `GuiFilterModule.java:91-94` mod choice (Off = don't match
on mod, On index 1 = only mod must match), initial from the held
stack at 100-103 (default false), `updateSettings` at 261-271
preserving stacks, tags, mode, damage and components. Pin routing
without collision: Native 26 (screen 326) mode, Native 25 (325)
damage, Native 24 (324) components, entries Native 0..=22 remove
below the toggle slots, and the new Native 23 (screen 323) mod
toggle routed before remove — a filter with 24+ entries shadows
remove at slot 23, the same stated cap class as the other toggle
slots. Component form: `mod:1b` present only when on (absent =
false), BTreeMap key order components, damage, items, mod, mode in
the parsed form; toggling back restores the byte-exact prior entry.
Title unchanged; lines `Filter mod mode: match` / `Filter mod mode:
ignore`. All three choice flags now land; the remaining GUI rows are
expand-to-tags, the add-tags window and non-chest captures.

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/modtoggle-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`toggle_mod_match` / field / slot missing) |
| test | forwarded | **61 passed**, 0 failed (58 baseline + 3 mod tests, incl. preservation through damage/components/mode/remove/add/tag edits) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diff applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **91,566 B**, SHA-256 `9fd1007aba08114ad96a7389cdc3a9cd1653a90697ad2b48c03257846b349e69`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.16 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (61 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → pin-built calls-aware launcher, local slot step=build | `native-7ec3f5b-33424adb32cb`, rftoolsbase 0.2.16 only, exit 0 |
| e2e (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-X **PASS**, `EXIT:0` |
| e2e SELFTEST_S6 | scoped-local | **FAIL** at X naming the observed mod entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-W)

```
== X fresh control: the mod-slot click on a fresh module stores nothing ==
  fresh filter entry after the mod click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the mod click (parsed): 'Mode: Whitelist (0 entries)'
== X: filter GUI mod toggle (mod slot on; damage, components and one add preserve it) ==
  filter entry after mod on (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"},{count:1,id:\"#minecraft:trim_materials\"},{count:4,id:\"minecraft:redstone\"}],mod:1b,mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after mod on (parsed): 'Mode: Whitelist (3 entries)'
  parsed mod-on line: 'Filter mod mode: match'
  filter entry with damage+mod (parsed): [{damage:1b,items unchanged,mod:1b,mode unchanged}]
  filter entry with components+mod (parsed): [{components:1b,items unchanged,mod:1b,mode unchanged}]
  filter entry after the add (parsed): [{items + emerald x5 appended,mod:1b retained,mode unchanged}]
  view title after the add (parsed): 'Mode: Whitelist (4 entries)'
  filter entry after mod back (parsed): [no flag keys, items exact]
  parsed mod-off line: 'Filter mod mode: ignore'
  mod done: mod slot flipped on (component mod:1b exact, entries/mode/damage/components/title unchanged, line exact), preserved through damage, components and add, and back off exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read): `rftoolsbase-filter-mod-screen.png`
(copied into the evidence folder) was opened and read — the view
titled `Mode: Whitelist (3 entries)` with diamond and redstone
rendered (tag slot blank) and the `Filter mod mode: match` line in
chat, matching the parsed assertions in the same run.

SELFTEST_S6=1 (harness exact form; earlier SELFTEST flips all fail
before X): `FAIL: SELFTEST: the GUI mod toggle flipped the held
module to mod-match, so the assertion is alive (observed …mod:1b…)`
+ `EXIT:1` (`e2e-selftest-s6.log`).

### Coverage at this pin (0.2.16)

| Family | Coverage |
|---|---|
| `filter_module` GUI mod toggle | **tested** — X same run (offscreen): fresh-module mod-slot click stores nothing exact; on the captured/tagged module the click writes exactly `mod:1b` (parsed component exact with entries, mode, damage, components and title unchanged, toggle line exact); damage and components round-trips carry their flags beside mod exact and back; one entry add keeps `mod:1b` exact; toggle back drops exactly the flag; unit pins prove preservation through damage/components/mode/remove/add/tag edits; screenshot read and matching; SELFTEST_S6 EXIT:1 |
| `filter_module` GUI damage/components toggles, entry add/remove, tag branch, mode toggle, capture, sneak-click-a-block entry | **tested** — V/W/T/S/U/R/M/Q same run, unchanged exact |
| `filter_module` GUI (expand-to-tags, add-tags window), non-chest inventory captures | **not ported** — all three choice toggles and entry editing landed; expand/add-tags windows remain |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.16

Adds the Filter Module GUI mod toggle at Horizon 7ec3f5b, the last of
the three choice flags. The fourth-to-last display slot flips the
mod must-match flag on the held module, proven in game (parsed
component gains exactly the mod byte with entries, mode, damage,
components and title unchanged and the toggle line exact; the flag
survives damage and components round-trips and one entry add exact;
toggling back restores the exact prior entry), while the same click
on a fresh module stores nothing. The three standing blocked rows
were re-measured at 7ec3f5b and stand. Version 0.2.16; 61 tests green.

### Next slice

**Filter Module GUI expand-to-tags (replace one entry by its tags)** —
upstream `GuiFilterModule.java:76` Expand button and
`expandToTags` at 131-149 (selected stack entry removed, its tags
added). Gate first: the selection model on this port's display menu
(a sneak/shift click on an entry display slot is the candidate
route, measured against the landed remove click and the QUICK_MOVE
tag-branch condition), tag read for the entry item via
`Tags::item_tags`, and the exact component/title form — or
`blocked(symbol)` for the route. It fits the same machines tier as
the next action on the existing Filter Part. The in-game assertion:
capture phase M, expand the diamond entry and parse the held module
— the diamond entry is gone, its tags are present as hash entries,
mode and all flags unchanged, title count exact, expand line exact;
plain click on the same slot still removes as in phase S; fresh and
tag-entry expands inert exact; phases M/Q/R/S/T/U/V/W/X unchanged
exact in the same run (offscreen screenshot read-opened);
SELFTEST_S7 inverts the expansion and fails naming the observed
entry. Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module GUI expand-to-tags (2026-12-15, 0.2.17)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/expandtotags-gate/gate.log`,
logged before any code, with the collision analysis explicit): all
three standing rows re-measured at `7ec3f5b` and stand —
`blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: Expand button at `GuiFilterModule.java:76`;
`expandToTags` at 131-149 (selected stack entry replaced by its
item's tags via `TagTools.getTags`, early return before removal when
the item has no tags); `canExpand` at 180-182 (selection is a stack
entry, not a tag entry); `addTag` is a set add
(`FilterModuleInventory.java:74-76`). Collision analysis against the
landed routes: the expand route is a sneak (shift) click on an entry
display slot — the same modifier condition as the phase-U tag branch
(secondary-use-active or QUICK_MOVE mode 1) — inside the generic
Native arm, after the toggle slots 23-26. It cannot collide with
remove (plain clicks, mode 0, still remove exactly as phase S), with
the player-slot add/tag routes (disjoint Player backing), or with
menu movement (native menus restore menu and cursor untouched,
measured phases T/U). Tag read for the entry item via
`Tags::item_tags` plus `Tags::name`, present and proven. Forms
stated: title counts entries as today; expand line
`Filter entry expanded: <id> -> <#tag>[, …]` listing only tags
actually appended in append (alphabetical `Tags::item_tags`) order;
diamond's tags measured from the prepared resources (beacon
payment, diamond tool materials, repairs diamond armor, trim
materials — the last already present in the leg, so three append).

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/expandtotags-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`expand_filter_entry` missing) |
| test | forwarded | **63 passed**, 0 failed (61 baseline + 2 expand tests, incl. dedup and all-flag preservation) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diffs applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **92,623 B**, SHA-256 `b1ff3e35184dde7cc1d6372c52d4ff423c37c2468d5b3ae6d1e6ab22e5075f61`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.17 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (63 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → **released launcher 0.2.110 local** (repinned primary; pin-built override NOT needed, no refusal logged) | `native-7ec3f5b-f9c74bc4f6fc`, rftoolsbase 0.2.17 only, exit 0 |
| e2e (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only, released-launcher game | A-Y **PASS**, `EXIT:0` |
| e2e SELFTEST_S7 | scoped-local, released-launcher game | **FAIL** at Y naming the observed expanded entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-X)

```
== Y fresh control: a sneak click on an empty entry slot of a fresh module stores nothing ==
  fresh filter entry after the sneak entry click (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":8}]
  fresh view title after the sneak entry click (parsed): 'Mode: Whitelist (0 entries)'
== Y: filter GUI expand-to-tags (sneak-click diamond entry replaces it by its tags) ==
  filter entry after the expand (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:1,id:\"#minecraft:trim_materials\"},{count:4,id:\"minecraft:redstone\"},{count:5,id:\"minecraft:emerald\"},{count:1,id:\"#minecraft:beacon_payment_items\"},{count:1,id:\"#minecraft:diamond_tool_materials\"},{count:1,id:\"#minecraft:repairs_diamond_armor\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
  view title after the expand (parsed): 'Mode: Whitelist (6 entries)'
  parsed expand line: 'Filter entry expanded: minecraft:diamond -> #minecraft:beacon_payment_items, #minecraft:diamond_tool_materials, #minecraft:repairs_diamond_armor'
== Y plain differential: a plain click on the same slot still removes as in S ==
  filter entry after the plain click (parsed): [first entry (#trim) removed exact, rest unchanged]
  parsed plain remove line: 'Filter entry removed: #minecraft:trim_materials'
  filter entry after the tag-entry expand click (parsed): [unchanged exact]
  expand done: sneak click replaced diamond by its deduped tags exact (component, title, line exact), plain click still removes as in S, tag-entry and fresh expands inert exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read): `rftoolsbase-filter-expand-screen.png`
(copied into the evidence folder) was opened and read — the view
titled `Mode: Whitelist (6 entries)` with the diamond gone (first
slot blank for the tag entry, redstone and emerald rendered) and the
expand line listing the three appended tags in chat, matching the
parsed assertions in the same run.

SELFTEST_S7=1 (harness exact form; earlier SELFTEST flips all fail
before Y): `FAIL: SELFTEST: the GUI expand click replaced
minecraft:diamond by its tags in the held module, so the assertion
is alive (observed …)` + `EXIT:1` (`e2e-selftest-s7.log`).

### Coverage at this pin (0.2.17)

| Family | Coverage |
|---|---|
| `filter_module` GUI expand-to-tags | **tested** — Y same run (offscreen, released-launcher game): fresh-module sneak entry click inert exact; sneak-click on the diamond entry replaces it by its deduped tags (parsed component exact: diamond gone, `#minecraft:trim_materials` already present kept once, beacon/diamond-tool/repairs tags appended in API order, mode and all flags unchanged, title `Mode: Whitelist (6 entries)`, expand line exact); plain click on the same slot still removes exactly as phase S; sneak-click on a tag entry inert exact; screenshot read and matching; SELFTEST_S7 EXIT:1 |
| `filter_module` GUI toggles (mode/damage/components/mod), entry add/remove, tag branch, capture, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/M/Q same run, unchanged exact |
| `filter_module` GUI add-tags window, non-chest inventory captures | **not ported** — expand lands the last entry-editing route; add-tags window and non-chest captures remain |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.17

Adds the Filter Module GUI expand-to-tags branch at Horizon 7ec3f5b.
A sneak-click on an entry display slot replaces that stack entry by
its item tags, proven in game on the captured diamond entry (parsed
component loses the diamond entry and gains its three not-yet-present
tags as hash entries with the mode and all flags unchanged, view
title naming six entries, expand line exact), while a plain click on
the same slot still removes as before and expanding a tag entry or a
fresh module slot stores nothing. The three standing blocked rows
were re-measured at 7ec3f5b and stand. Version 0.2.17; 63 tests green.

### Next slice

**Filter Module capture from non-chest inventories (barrel first)** —
the remaining capture row: phase M captures a chest only
(`FilterTarget::Chest` is the `minecraft:chest` block id today).
Gate first: upstream capture semantics for inventory blocks
(patchouli `tools/filtermodule`: sneak right-click on an inventory
adds all its contents), the pin surface that names a clicked block
entity inventory (saved `Items` read already proven for chests;
barrel/shulker/generic container classification), and which block
ids route Capture versus AddBlock versus `blocked(symbol)`. It fits
the same machines tier as the next action on the existing Filter
Part. The in-game assertion: fill a placed barrel with a known
stack mix, sneak-click it with the module held, and parse the held
module — component reads exactly the barrel contents merged,
Whitelist, title count exact, barrel contents unchanged; a plain
click reopens the read view exact; phases M/Q/R/S/T/U/V/W/X/Y
unchanged exact in the same run (offscreen screenshot read-opened);
SELFTEST_S8 inverts the capture and fails naming the observed entry.
Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from a barrel (2026-12-15, 0.2.18)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/barrelcapture-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` (`useOn` crouching: any block
entity `InventoryTools.isInventory` captures all its items via
`addStack`, else the clicked block itself is added) and patchouli
`tools/filtermodule` ("Sneak right click on an inventory (like a
chest) to add all items/block in that inventory"). Landed chest route
re-derived: block-id classification to `FilterTarget`, saved `Items`
read with declared-slots fallback (`chest_entries`), merged-count
capture (the port deviation from upstream count-1 dedup, unchanged).
Routing table landed this slice: `minecraft:chest` and
`minecraft:barrel` capture, `minecraft:air` nothing, every other
block (including other inventories) adds itself — barrel-only
subset, other inventory blocks gated rows only. Barrel saved-items
read measured by the leg: the captured component equals the barrel
contents parsed before the click.

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/barrelcapture-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`filter_target` / `Barrel` missing) |
| test | forwarded | **64 passed**, 0 failed (63 baseline + 1 routing test; merged/dedup/empty capture pins from earlier slices intact) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diffs applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **92,867 B**, SHA-256 `5d61ee20fe5d568c4e22006f8d003df5743fc8f1de66205c71f873467cd1e5ce`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.18 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (64 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → **released launcher 0.2.110 local** (repinned primary; pin-built override NOT needed) | `native-7ec3f5b-0e42b0953602`, rftoolsbase 0.2.18 only, exit 0 |
| e2e (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only, released-launcher game | A-Z **PASS**, `EXIT:0` |
| e2e SELFTEST_S8 | scoped-local, released-launcher game | **FAIL** at Z naming the observed captured entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-Y)

```
== Z: sneak-click a filled barrel captures its merged contents ==
  barrel contents before capture (parsed): [{"slot":300,"item":"minecraft:gold_ingot","count":7},{"slot":301,"item":"minecraft:iron_ingot","count":2}]
  filter entry after the barrel capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:7,id:\"minecraft:gold_ingot\"},{count:2,id:\"minecraft:iron_ingot\"}],mode:\"Whitelist\"}}","count":1,"item\":\"rftoolsbase:filter_module\",\"slot\":8}]
  parsed capture title: 'Mode: Whitelist (2 entries)' slots: [{"slot":300,"item":"minecraft:gold_ingot","count":1},{"slot":301,"item":"minecraft:iron_ingot","count":1}]
  parsed capture line: 'Filter captured Mode: Whitelist: minecraft:gold_ingot x7, minecraft:iron_ingot x2'
  barrel contents after capture (parsed): [gold x7, iron x2 unchanged exact]
  parsed read-back title: 'Mode: Whitelist (2 entries)' slots: [gold, iron]
  barrel done: sneak capture wrote exactly the merged barrel contents (component, title, line exact), barrel unchanged exact, plain read-back exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read): `rftoolsbase-filter-barrel-screen.png`
(copied into the evidence folder) was opened and read — the capture
view titled `Mode: Whitelist (2 entries)` with a gold ingot and an
iron ingot in its first slots and the capture line in chat, matching
the parsed assertions in the same run.

SELFTEST_S8=1 (harness exact form; earlier SELFTEST flips all fail
before Z): `FAIL: SELFTEST: the sneak barrel click captured gold x7
+ iron x2 into the held module, so the assertion is alive (observed
…)` + `EXIT:1` (`e2e-selftest-s8.log`).

### Coverage at this pin (0.2.18)

| Family | Coverage |
|---|---|
| `filter_module` capture from a barrel | **tested** — Z same run (offscreen, released-launcher game): barrel filled gold_ingot x7 + iron_ingot x2 (contents parsed exact before), sneak-click with module held captures exactly the merged contents (parsed component gold x7 + iron x2 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), barrel contents unchanged exact after, plain use reopens the exact read view; screenshot read and matching; SELFTEST_S8 EXIT:1 |
| `filter_module` capture from other inventories (shulker box, hopper, dispenser, modded containers) | **not ported (gated rows)** — routing table lands chest + barrel only; other blocks still add themselves until their gate names the saved-items shape |
| `filter_module` GUI (mode/damage/components/mod toggles, entry add/remove/expand, tag branch), sneak-click-a-block entry, chest capture | **tested** — R/V/W/X/T/S/U/Y/M/Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.18

Adds Filter Module capture from a barrel at Horizon 7ec3f5b. A sneak
right-click with the module held on a barrel now captures its
contents exactly like a chest, proven in game (parsed component
reads the filled gold and iron entries merged with the Whitelist
mode, capture line and read-back title exact, barrel contents
unchanged). Other inventory blocks stay on the add-the-block route
until their own gate lands them. The three standing blocked rows
were re-measured at 7ec3f5b and stand. Version 0.2.18; 64 tests green.

### Next slice

**Filter Module capture from a shulker box (next inventory row)** —
gate first: upstream `FilterModuleItem.java:62-82` any-inventory
capture, the shulker block-id family (plain plus sixteen colours)
routing on the pin, and its saved `Items` read shape at this pin —
or `blocked(symbol)` for the family if no surface names it. It fits
the same machines tier as the next action on the existing Filter
Part. The in-game assertion: place and fill a (coloured) shulker box
with a known mix parsed exact, sneak-click with the module held and
parse the held module — component reads exactly the merged shulker
contents Whitelist, title count exact, capture line exact, shulker
contents unchanged; plain click reopens the read view exact; phases
M/Q/R/S/T/U/V/W/X/Y/Z unchanged exact in the same run (offscreen
screenshot read-opened); SELFTEST_S9 inverts the capture and fails
naming the observed entry. Re-measure
`blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from a shulker box (2026-12-15, 0.2.19)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/shulkercapture-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity (`InventoryTools.isInventory`), shulker boxes included;
patchouli `tools/filtermodule` states the same inventory rule.
Scope decided at the gate from evidence: the family is 17 blockstates
in the prepared 26.3 resources (`minecraft:shulker_box` plus the
sixteen colours), all sharing the one shulker block-entity type and
its saved `Items` shape, so routing lands family-wide by suffix rule
(plain id exact, coloured ids by `_shulker_box` suffix, unit-pinned
edges incl. `shulker_shell` staying Block) and the in-game leg
measures the shared read on `minecraft:red_shulker_box`. Routing
table now: chest, barrel and the shulker family capture; air
nothing; every other block (incl. hopper/dispenser/modded
inventories) still adds itself, gated rows only.

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/shulkercapture-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`FilterTarget::Shulker` missing) |
| test | forwarded | **65 passed**, 0 failed (64 baseline + 1 shulker-family routing test) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diffs applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **93,139 B**, SHA-256 `a59855299e6ccde0db6e0d13e6af2afaddc9aaa44a3f26f4f899434017cf014e`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.19 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (65 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → **released launcher 0.2.110 local** (repinned primary; pin-built override NOT needed) | `native-7ec3f5b-3f8a2e6b1e0b`, rftoolsbase 0.2.19 only, exit 0 |
| e2e round 1 (offscreen) | scoped-local, released-launcher game | **FAIL** at AA sneak interact (aim race on the shulker west face; reply discarded) — kept as `e2e-round1.log` |
| e2e round 2 (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-AA **PASS**, `EXIT:0` (west interact ok:true, reply quoted in log) |
| e2e SELFTEST_S9 | scoped-local, released-launcher game | **FAIL** at AA naming the observed captured entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-Z)

```
== AA: sneak-click a filled red shulker box captures its merged contents ==
  shulker contents before capture (parsed): [{"slot":300,"item":"minecraft:coal","count":6},{"slot":301,"item":"minecraft:lapis_lazuli","count":4}]
  shulker sneak interact (west) reply: {"block":{"block":"minecraft:red_shulker_box",...},"ok":true,"screen":"container"}
  filter entry after the shulker capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:6,id:\"minecraft:coal\"},{count:4,id:\"minecraft:lapis_lazuli\"}],mode:\"Whitelist\"}}","count":1,"item\":\"rftoolsbase:filter_module\",\"slot\":8}]
  parsed capture title: 'Mode: Whitelist (2 entries)' slots: [{"slot":300,"item":"minecraft:coal","count":1},{"slot":301,"item":"minecraft:lapis_lazuli","count":1}]
  parsed capture line: 'Filter captured Mode: Whitelist: minecraft:coal x6, minecraft:lapis_lazuli x4'
  shulker contents after capture (parsed): [coal x6, lapis x4 unchanged exact]
  parsed read-back title: 'Mode: Whitelist (2 entries)' slots: [coal, lapis]
  shulker done: sneak capture wrote exactly the merged shulker contents (component, title, line exact), shulker unchanged exact, plain read-back exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read): `rftoolsbase-filter-shulker-screen.png`
(copied into the evidence folder) was opened and read — the capture
view titled `Mode: Whitelist (2 entries)` with a coal and a lapis
lazuli in its first slots and the capture line in chat, matching the
parsed assertions in the same run.

SELFTEST_S9=1 (harness exact form; earlier SELFTEST flips all fail
before AA): `FAIL: SELFTEST: the sneak shulker click captured coal
x6 + lapis x4 into the held module, so the assertion is alive
(observed …)` + `EXIT:1` (`e2e-selftest-s9.log`).

### Coverage at this pin (0.2.19)

| Family | Coverage |
|---|---|
| `filter_module` capture from a shulker box | **tested** — AA same run (offscreen, released-launcher game): red shulker box filled coal x6 + lapis_lazuli x4 (contents parsed exact before), sneak-click with module held captures exactly the merged contents (parsed component coal x6 + lapis x4 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), shulker contents unchanged exact after, plain use reopens the exact read view; family routing (plain + 16 colours) unit-pinned, one coloured leg proves the shared saved-Items read; screenshot read and matching; SELFTEST_S9 EXIT:1 |
| `filter_module` capture from other inventories (hopper, dispenser, modded containers) | **not ported (gated rows)** — routing lands chest, barrel and the shulker family only |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.19

Adds Filter Module capture from shulker boxes at Horizon 7ec3f5b.
A sneak right-click with the module held on any shulker box — plain
or coloured — now captures its contents exactly like a chest,
proven in game on a red shulker box (parsed component reads the
filled coal and lapis entries merged with the Whitelist mode,
capture line and read-back title exact, shulker contents unchanged).
Other inventory blocks stay on the add-the-block route until their
own gate lands them. The three standing blocked rows were
re-measured at 7ec3f5b and stand. Version 0.2.19; 65 tests green.

### Next slice

**Filter Module capture from a hopper (next inventory row)** — gate
first: upstream any-inventory capture (`FilterModuleItem.java:62-82`),
the hopper block-entity saved `Items` shape at this pin (hopper
saves its five slots the same way, but ticks items through — gate
whether the snapshot read is stable), and Capture-vs-AddBlock
routing for `minecraft:hopper` — or `blocked(symbol)` if the pin
names no stable read. It fits the same machines tier as the next
action on the existing Filter Part. The in-game assertion: place a
hopper with a block above feeding nothing, fill a known mix parsed
exact, sneak-click with the module held and parse the held module —
component reads exactly the merged hopper contents Whitelist, title
count exact, capture line exact, hopper contents unchanged; plain
click reopens the read view exact; phases
M/Q/R/S/T/U/V/W/X/Y/Z/AA unchanged exact in the same run (offscreen
screenshot read-opened); SELFTEST_S10 inverts the capture and fails
naming the observed entry. Re-measure
`blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from a hopper (2026-12-15, 0.2.20)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/hoppercapture-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity, hopper included (`InventoryTools.isInventory`); patchouli
`tools/filtermodule` states the same inventory rule. Routing table
now: chest, barrel, shulker family and hopper capture; air nothing;
everything else (dispenser, dropper, modded inventories) still adds
itself, gated rows only. Snapshot stability gated explicitly: the
hopper saves the same five-slot `Items` list the landed read
consumes, but it ticks items through — with nothing feeding from
above or below no item can move, so the nothing-feeding placement
the leg proves is stable (contents parsed exact before the capture
and read back unchanged after); a feeding hopper's snapshot is the
same live read upstream performs. Aim discipline from the shulker
lesson: the sneak interact reply is quoted and must report ok:true
before any capture assertion; held key-shift from the side fails
visibility on the hopper funnel (round-1/2 replies in the gate
evidence), so the leg drives `interact --sneak` from standing aim.

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/hoppercapture-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`FilterTarget::Hopper` missing) |
| test | forwarded | **66 passed**, 0 failed (65 baseline + 1 hopper routing test) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diffs applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **93,264 B**, SHA-256 `a56dc00f7c22427c396737194f6afc6a98b84f61cfb98aef44bf24069844f815`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.20 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (66 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → **released launcher 0.2.110 local** (repinned primary; pin-built override NOT needed) | `native-7ec3f5b-002e2ac851ce`, rftoolsbase 0.2.20 only, exit 0 |
| e2e rounds 1-2 (offscreen) | scoped-local, released-launcher game | **FAIL** at AB sneak interact (held key-shift eye ray blocked by the stone below the funnel; up face blocked the same way) — kept as `e2e-round1.log` / `e2e-round2.log` |
| e2e round 3 (offscreen) | scoped-local | **FAIL** at Z barrel read-back (screen-sync race under load, empty parse) — kept as `e2e-round3.log`; read hardened with a bounded retry, assertion unchanged |
| e2e round 4 (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only | A-AB **PASS**, `EXIT:0` (`--sneak` west interact ok:true, reply quoted) |
| e2e SELFTEST_S10 | scoped-local, released-launcher game | first run flaked at AA aim race; rerun (bounded interact retries added, assertions unchanged) **FAIL** at AB naming the observed captured entry, `EXIT:1` |

### In-game transcript (quoted from `e2e-final.log`, same run as A-AA)

```
== AB: sneak-click a filled hopper (nothing feeding) captures its merged contents ==
  hopper contents before capture (parsed): [{"slot":300,"item":"minecraft:gold_nugget","count":9},{"slot":301,"item":"minecraft:flint","count":3}]
  hopper sneak interact (--sneak west) reply: {"block":{"block":"minecraft:hopper",...},"ok":true,"screen":"container"}
  filter entry after the hopper capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:9,id:\"minecraft:gold_nugget\"},{count:3,id:\"minecraft:flint\"}],mode:\"Whitelist\"}}","count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":8}]
  parsed capture title: 'Mode: Whitelist (2 entries)' slots: [{"slot":300,"item":"minecraft:gold_nugget","count":1},{"slot":301,"item":"minecraft:flint","count":1}]
  parsed capture line: 'Filter captured Mode: Whitelist: minecraft:gold_nugget x9, minecraft:flint x3'
  hopper contents after capture (parsed): [gold_nugget x9, flint x3 unchanged exact]
  parsed read-back title: 'Mode: Whitelist (2 entries)' slots: [gold_nugget, flint]
  hopper done: sneak capture wrote exactly the merged hopper contents (component, title, line exact), hopper unchanged exact (stable snapshot), plain read-back exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read): `rftoolsbase-filter-hopper-screen.png`
(copied into the evidence folder) was opened and read — the capture
view titled `Mode: Whitelist (2 entries)` with a gold nugget and a
flint in its first slots and the capture line in chat, matching the
parsed assertions in the same run.

SELFTEST_S10=1 (harness exact form; earlier SELFTEST flips all fail
before AB): `FAIL: SELFTEST: the sneak hopper click captured
gold_nugget x9 + flint x3 into the held module, so the assertion is
alive (observed …)` + `EXIT:1` (`e2e-selftest-s10.log`).

### Coverage at this pin (0.2.20)

| Family | Coverage |
|---|---|
| `filter_module` capture from a hopper | **tested** — AB same run (offscreen, released-launcher game): hopper with nothing feeding filled gold_nugget x9 + flint x3 (contents parsed exact before), sneak-click (`--sneak` west, reply ok:true quoted) with module held captures exactly the merged contents (parsed component gold_nugget x9 + flint x3 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), hopper contents unchanged exact after (stable snapshot measured), plain use reopens the exact read view; screenshot read and matching; SELFTEST_S10 EXIT:1 |
| `filter_module` capture from other inventories (dispenser, dropper, modded containers) | **not ported (gated rows)** — routing lands chest, barrel, shulker family and hopper only |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.20

Adds Filter Module capture from a hopper at Horizon 7ec3f5b. A sneak
right-click with the module held on a hopper now captures its
contents exactly like a chest, proven in game on a
nothing-feeding hopper (parsed component reads the filled gold
nugget and flint entries merged with the Whitelist mode, capture
line and read-back title exact, hopper contents unchanged — the
snapshot is stable while nothing feeds it). Other inventory blocks
stay on the add-the-block route until their own gate lands them.
The three standing blocked rows were re-measured at 7ec3f5b and
stand. Version 0.2.20; 66 tests green.

### Next slice

**Filter Module capture from a dispenser (next inventory row)** —
gate first: upstream any-inventory capture
(`FilterModuleItem.java:62-82`), the dispenser block-entity saved
`Items` shape at this pin (nine slots, same vanilla container list),
and Capture-vs-AddBlock routing for `minecraft:dispenser` — or
`blocked(symbol)` if no surface names it. It fits the same machines
tier as the next action on the existing Filter Part. The in-game
assertion: place and fill a dispenser with a known mix parsed exact,
sneak-click with the module held and parse the held module —
component reads exactly the merged dispenser contents Whitelist,
title count exact, capture line exact, dispenser contents unchanged;
plain click reopens the read view exact; phases
M/Q/R/S/T/U/V/W/X/Y/Z/AA/AB unchanged exact in the same run
(offscreen screenshot read-opened, interact reply ok:true verified
before the capture click); SELFTEST_S11 inverts the capture and
fails naming the observed entry. Re-measure
`blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from a dispenser (2026-12-15, 0.2.21)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/dispensercapture-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity (`InventoryTools.isInventory`), dispenser included; patchouli
`tools/filtermodule` states the same inventory rule. Routing table
now: chest, barrel, shulker family, hopper and dispenser capture;
air nothing; every other block (incl. the dropper, same nine-slot
shape by vanilla design but deferred by the dispenser-only scope)
still adds itself, gated rows only. Saved-`Items` read measured by
the leg: the captured component equals the dispenser contents
parsed before the click (nine-slot shape, first-seen merge order).
Aim discipline (shulker/hopper lesson): the sneak interact reply is
quoted and must report ok:true before any capture assertion, with
bounded retries that re-teleport beside the target (the player
drifts out of reach between failed tries under load — measured in
the AC retries).

### Ladder (pin `7ec3f5b`; forwarded first per step, e2e offscreen)

Evidence: `ports/_shared/evidence/rftoolsbase/dispensercapture-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`FilterTarget::Dispenser` missing) |
| test | forwarded | **67 passed**, 0 failed (66 baseline + 1 dispenser routing test; merged/dedup capture pins intact) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diffs applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **93,406 B**, SHA-256 `b1622931b0293d7e136c390497b9ff58a225501c18035019c88f6e6367667d66`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.21 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (67 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **failed** exit 7 (no far-side nightly/MC) → **released launcher 0.2.110 local** (repinned primary; pin-built override NOT needed) | `native-7ec3f5b-1380577357d5`, rftoolsbase 0.2.21 only, exit 0 |
| e2e default (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only, released-launcher game | A-AC **PASS**, `EXIT:0` |
| e2e SELFTEST_S11 | forwarded **failed fresh** twice (`e2e-fwd-attempt.log`: missing far-side GAME export on the env form; `e2e-fwd-attempt2.log`: far-side jq exit 3 at e2e.sh:690 after EXPORT_BUILD_EXIT:0 with Nightly/SDK ensured) → scoped-local licensed negative leg, released-launcher game | first local run flaked at the AC aim race; rerun (bounded retries with re-teleport added, assertions unchanged) **FAIL** at AC naming the observed captured entry, `EXIT:1` |

Placement note (owner correction 2026-12-15): this slice's first
SELFTEST_S11 local waiter was terminated by the orchestrator under
the queue-stall correction; the leg was re-issued forwarded first
per exact leg (two fresh forwarded failures logged above), then
scoped-local as licensed. Screens are part of the one e2e run: every
screenshot in this slice was taken inside the default leg after its
parsed assertions, in the same lease/game session, and read-opened
afterward for comparison — no screenshot-only rebuild or lease.

### In-game transcript (quoted from `e2e-final.log`, same run as A-AB)

```
== AC: sneak-click a filled dispenser captures its merged contents ==
  dispenser contents before capture (parsed): [{"slot":300,"item":"minecraft:arrow","count":11},{"slot":301,"item":"minecraft:snowball","count":5}]
  dispenser sneak interact (west, try 1) reply: {"block":{"block":"minecraft:dispenser",...},"ok":true,"screen":"container"}
  filter entry after the dispenser capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:11,id:\"minecraft:arrow\"},{count:5,id:\"minecraft:snowball\"}],mode:\"Whitelist\"}}","count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":8}]
  parsed capture title: 'Mode: Whitelist (2 entries)' slots: [{"slot":300,"item":"minecraft:arrow","count":1},{"slot":301,"item":"minecraft:snowball","count":1}]
  parsed capture line: 'Filter captured Mode: Whitelist: minecraft:arrow x11, minecraft:snowball x5'
  dispenser contents after capture (parsed): [arrow x11, snowball x5 unchanged exact]
  parsed read-back title: 'Mode: Whitelist (2 entries)' slots: [arrow, snowball]
  dispenser done: sneak capture wrote exactly the merged dispenser contents (component, title, line exact), dispenser unchanged exact, plain read-back exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read, folded into the default run):
`rftoolsbase-filter-dispenser-screen.png` (copied into the evidence
folder) was taken inside the default e2e leg after the capture
assertions passed and opened and read — the capture view titled
`Mode: Whitelist (2 entries)` with an arrow and a snowball in its
first slots and the capture line in chat, matching the parsed
assertions in the same run.

SELFTEST_S11=1 (harness exact form; earlier SELFTEST flips all fail
before AC): `FAIL: SELFTEST: the sneak dispenser click captured
arrow x11 + snowball x5 into the held module, so the assertion is
alive (observed …)` + `EXIT:1` (`e2e-selftest-s11.log`).

### Coverage at this pin (0.2.21)

| Family | Coverage |
|---|---|
| `filter_module` capture from a dispenser | **tested** — AC same run (offscreen, released-launcher game): dispenser filled arrow x11 + snowball x5 (contents parsed exact before, nine-slot saved read), sneak-click held with interact reply ok:true verified first captures exactly the merged contents (parsed component arrow x11 + snowball x5 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), dispenser contents unchanged exact after, plain use reopens the exact read view; screenshot read and matching; SELFTEST_S11 EXIT:1 |
| `filter_module` capture from a dropper | **not ported (gated row)** — same nine-slot shape by vanilla design, deferred by the dispenser-only scope; routing stays AddBlock until its own gate |
| `filter_module` capture from other inventories (modded containers) | **not ported (gated rows)** — routing lands chest, barrel, shulker family, hopper and dispenser only |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker/hopper captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/AB/Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.21

Adds Filter Module capture from a dispenser at Horizon 7ec3f5b. A
sneak right-click with the module held on a dispenser now captures
its contents exactly like a chest, proven in game (parsed component
reads the filled arrow and snowball entries merged with the
Whitelist mode, capture line and read-back title exact, dispenser
contents unchanged). The dropper and other inventory blocks stay on
the add-the-block route until their own gate lands them. The three
standing blocked rows were re-measured at 7ec3f5b and stand.
Version 0.2.21; 67 tests green.

### Next slice

**Filter Module capture from a dropper (next inventory row)** — gate
first: upstream any-inventory capture (`FilterModuleItem.java:62-82`),
the dropper's nine-slot saved `Items` shape at this pin (same
container family as the dispenser, measured), and Capture-vs-AddBlock
routing for `minecraft:dropper` — or `blocked(symbol)` if no surface
names it. It fits the same machines tier as the next action on the
existing Filter Part. The in-game assertion: place and fill a
dropper with a known mix parsed exact, sneak-click with the module
held (interact reply ok:true verified first) and parse the held
module — component reads exactly the merged dropper contents
Whitelist, title count exact, capture line exact, dropper contents
unchanged; plain click reopens the read view exact; phases
M/Q/R/S/T/U/V/W/X/Y/Z/AA/AB/AC unchanged exact in the same run
(offscreen screenshot read-opened, screens inside the one default
leg); SELFTEST_S12 inverts the capture and fails naming the observed
entry. Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.
