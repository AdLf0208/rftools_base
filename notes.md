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
**Current format:** the flat **SDK package**, version **0.2.27**, mod API `0.2`, at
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

## Filter Module capture from a dropper (2026-12-15, 0.2.22)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/droppercapture-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity (`InventoryTools.isInventory`), dropper included; patchouli
`tools/filtermodule` states the same inventory rule. Routing table
now: chest, barrel, shulker family, hopper, dispenser and dropper
capture; air nothing; every other block (incl. modded containers)
still adds itself, gated rows only. Saved-`Items` nine-slot read
measured by the leg: the captured component equals the dropper
contents parsed before the click (same container family shape as
the dispenser, phase AC precedent). Aim discipline: the sneak
interact reply is quoted and must report ok:true before any
capture assertion, with bounded retries that re-teleport beside the
target.

### Ladder (pin `7ec3f5b`; hosted-first per GH-primary rewind)

Evidence: `ports/_shared/evidence/rftoolsbase/droppercapture-gate/`
(gate: `gate.log`).

| Step | How | Result |
|---|---|---|
| test red | forwarded | exit 101 (`FilterTarget::Dropper` missing) |
| test | forwarded | **68 passed**, 0 failed (67 baseline + 1 dropper routing test; dispenser pin updated to the landed routing) |
| clippy | forwarded (`lint` step) | exit 0, 0 warnings |
| fmt | forwarded `--check` (diffs applied by hand, re-checked) | `FMT_OK` |
| build x2 | forwarded, stale lock deleted first | **93,521 B**, SHA-256 `284999b0756f20eb92eeff4251802d98ac7bb8ab135b38c8285ae363169af7aa`, byte-identical (`CMP_IDENTICAL`), 96 entries, no packed Cargo.lock |
| check + fits | forwarded, SDK base = `7ec3f5b` channel | `rftoolsbase 0.2.22 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `7ec3f5b made for`, exit 0 |
| verify-package | — | **1/1**, 13 checks ok (68 tests, clippy, check, fits, skills PASS) |
| launcher game | forwarded **succeeded** far-side (exit 0, `native-7ec3f5b-e6799c42d1df`, Nightly/SDK ensured) and **released launcher 0.2.110 local** built the identical tag | `native-7ec3f5b-e6799c42d1df`, rftoolsbase 0.2.22 only, exit 0, no override |
| e2e default (offscreen) | forwarded **failed** EXIT:127 (far-side path) → scoped-local step=e2e only, released-launcher game | A-AD **PASS**, `EXIT:0` |
| e2e SELFTEST_S12 | forwarded **failed fresh** (missing far-side GAME export on env form; far-side jq exit 3 at e2e.sh:699 after EXPORT_BUILD_EXIT:0) → scoped-local local runs flaked at aim races (AA/AC/Z reads hardened with bounded retries, assertions unchanged) → **hosted inverted leg** on `test/github-actions-rftoolsbase` (manual template route, run 49545387585) after fixing two non-portable `capture(...)` jq sites in the harness (try/match form) | **FAIL** at AD naming the observed captured entry, `EXIT:1` (hosted log mirrored as `e2e-selftest-s12-hosted.log`) |

Placement notes (2026-12-15 rulings): mid-slice the campaign removed
`build-slot.sh`/`remote-slot.sh` (exit-77 stubs) and rewound to
GH-primary; this in-flight slice finished under its brief with the
local default leg recorded before removal and the SELFTEST leg
carried hosted (run 49545387585, ladder+e2e+inverted SELFTEST green,
logs mirrored to `evidence/github-actions-probes/rftoolsbase/run-49545387585/`
and the selftest transcript copied into this gate dir as
`e2e-selftest-s12-hosted.log`, the hosted default transcript as
`e2e-hosted.log`). Screens are part of the one e2e run: the dropper
screenshot was taken inside the local default leg after its parsed
assertions and read-opened — no screenshot-only rebuild or lease.
Artefact cleanup (owner ruling): deleted after the legs were
recorded — local export cache `~/.cache/horizon-e2e/7ec3f5b/rftoolsbase`
(274M apparent) and local native build
`~/.cache/horizon-e2e/root/data/horizon-launcher/versions/native-7ec3f5b-e6799c42d1df`
(1007M), confirmed idle via the completed hosted run state; the
far-side export/native of the same tag could not be deleted
(ssh no-route; remote tooling removed) and is recorded pending.

### In-game transcript (quoted from `e2e-final.log`, same run as A-AC)

```
== AD: sneak-click a filled dropper captures its merged contents ==
  dropper contents before capture (parsed): [{"slot":300,"item":"minecraft:egg","count":4},{"slot":301,"item":"minecraft:ender_pearl","count":2}]
  dropper sneak interact (west, try 1) reply: {"block":{"block":"minecraft:dropper",...},"ok":true,"screen":"container"}
  filter entry after the dropper capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:4,id:\"minecraft:egg\"},{count:2,id:\"minecraft:ender_pearl\"}],mode:\"Whitelist\"}}","count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":8}]
  parsed capture title: 'Mode: Whitelist (2 entries)' slots: [{"slot":300,"item":"minecraft:egg","count":1},{"slot":301,"item":"minecraft:ender_pearl","count":1}]
  parsed capture line: 'Filter captured Mode: Whitelist: minecraft:egg x4, minecraft:ender_pearl x2'
  dropper contents after capture (parsed): [egg x4, ender_pearl x2 unchanged exact]
  parsed read-back title: 'Mode: Whitelist (2 entries)' slots: [egg, ender_pearl]
  dropper done: sneak capture wrote exactly the merged dropper contents (component, title, line exact), dropper unchanged exact, plain read-back exact
PASS: …
EXIT:0
```

Vision (offscreen leg, mandatory read, folded into the default run):
`rftoolsbase-filter-dropper-screen.png` (copied into the evidence
folder) was taken inside the local default e2e leg after the capture
assertions passed and opened and read — the capture view titled
`Mode: Whitelist (2 entries)` with an egg and an ender pearl in its
first slots and the capture line in chat, matching the parsed
assertions in the same run.

SELFTEST_S12=1 (harness exact form, hosted inverted leg; earlier
SELFTEST flips all fail before AD): `FAIL: SELFTEST: the sneak
dropper click captured egg x4 + ender_pearl x2 into the held module,
so the assertion is alive (observed …)` + `EXIT:1` (hosted run
49545387585, mirrored log `e2e-selftest-s12-hosted.log`).

### Coverage at this pin (0.2.22)

| Family | Coverage |
|---|---|
| `filter_module` capture from a dropper | **tested** — AD same run (offscreen, released-launcher game; hosted run 49545387585 repeats the full A-AD suite green): dropper filled egg x4 + ender_pearl x2 (contents parsed exact before, nine-slot saved read), sneak-click held with interact reply ok:true verified first captures exactly the merged contents (parsed component egg x4 + ender_pearl x2 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), dropper contents unchanged exact after, plain use reopens the exact read view; screenshot read and matching; SELFTEST_S12 EXIT:1 (hosted) |
| `filter_module` capture from other inventories (modded containers) | **not ported (gated rows)** — routing lands chest, barrel, shulker family, hopper, dispenser and dropper only |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker/hopper/dispenser captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/AB/AC/Q same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.22

Adds Filter Module capture from a dropper at Horizon 7ec3f5b. A
sneak right-click with the module held on a dropper now captures its
contents exactly like a chest, proven in game (parsed component
reads the filled egg and ender pearl entries merged with the
Whitelist mode, capture line and read-back title exact, dropper
contents unchanged). Other inventory blocks stay on the
add-the-block route until their own gate lands them. The three
standing blocked rows were re-measured at 7ec3f5b and stand.
Version 0.2.22; 68 tests green.

### Next slice

**Hosted pipeline adoption for this port (GH-primary)** — move the
remaining rftoolsbase slices onto `ports/tools/gh-slice.sh` on
`test/github-actions-rftoolsbase` (author repo `AdLf0208/rftools_base`,
branch and workflow already proven by run 49545387585 carrying the
0.2.22 bytes): prepare from the current port tree, dispatch, watch,
mirror logs into the gate evidence. The first hosted slice candidate
is the next inventory row (modded-container capture gate: name a
surfaced inventory block-entity family at the pin whose saved
`Items` shape the landed read consumes, or record
`blocked(symbol)` and stay audit-green) — assertion unchanged in
shape: fill parsed exact, sneak capture exact, unchanged readback,
plain reopen exact, SELFTEST_S13 inverted naming the observed entry,
screenshot inside the one default leg read-opened. Re-measure
`blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from the furnace family (2026-12-15, 0.2.23, GH-primary)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/moddedcapture-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`
(neighbour ids are the signal/shape handles and removal hook only),
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity (`InventoryTools.isInventory`), furnaces included; patchouli
`tools/filtermodule` states the same inventory rule. Candidate
families from the pin registries (prepared 26.3 blockstates measured:
furnace, blast_furnace, smoker, brewing_stand, beacon, crafter,
campfire, lectern, jukebox all present) with per-family verdicts:
the furnace family shares one block-entity shape saving the vanilla
`Items` list (3 slots) the landed read consumes — EXPRESSIBLE and
landed (nothing-feeding/no-fuel snapshot stability measured by the
leg); brewing stand and crafter share the shape in principle,
deferred; campfire saves bare compounds without Slot keys, deferred;
beacon (payment field), lectern (book field) and jukebox (record
field) are `blocked(shape:…)` — no Items list exists to read.
Routing table now: chest, barrel, shulker family, hopper, dispenser,
dropper and the furnace family capture; air nothing; everything else
adds itself, gated rows only. This slice ran GH-primary end to end
(`ports/tools/gh-slice.sh` on `test/github-actions-rftoolsbase`,
author repo `AdLf0208/rftools_base`): hosted red run 49551745656
(ladder E0599 Furnace missing) and hosted green run 49553839549
(ladder + e2e PASS + inverted SELFTEST_S13, workflow inverted env
wired to `SELFTEST_S13=1` by the manual template route). Vision
tradeoff stated: hosted artifacts are text logs only, so the
furnace leg's proof is parsed text assertions quoted from the
mirrored logs — no PNG claim is made for this slice.

### Ladder (hosted, pin `7ec3f5b`)

Evidence: `ports/_shared/evidence/rftoolsbase/moddedcapture-gate/`
(gate: `gate.log`; hosted mirror:
`evidence/github-actions-probes/rftoolsbase/run-49553839549/`).

| Step | How | Result |
|---|---|---|
| test red | hosted ladder (run 49551745656) | **FAIL** (E0599 `FilterTarget::Furnace` missing in mirrored `unit.log`, copied as `test-red-hosted.log`) |
| test | hosted ladder (run 49553839549) | **69 passed** (68 baseline + 1 furnace routing test), 0 failed |
| clippy / fmt | hosted ladder | exit 0 / clean (same run) |
| build x2 + check/fits/verify | hosted pipeline (run 49553839549 jobs green); delivered package rebuilt locally twice byte-identical after the slot-tooling removal | **93,714 B**, SHA-256 `eeb20a9228fb422a621fad8692ff9ad633e5e78d18beb3fda32418d1e350d438`, 96 entries, no packed Cargo.lock; local verify-package 1/1 over the mirrored hosted logs |
| launcher game | hosted in-workflow native-build, released launcher 0.2.110 primary (template pin-built fallback retained, unused) | run 49553839549 e2e job green |
| e2e default (offscreen) | hosted run 49553839549 | A-AE **PASS**, `EXIT:0` (mirrored `e2e-hosted.log`) |
| e2e SELFTEST_S13 | hosted inverted leg, same run | **FAIL** at AE naming the observed captured entry, `EXIT:1` (mirrored `e2e-selftest-s13-hosted.log`) |

### In-game transcript (mirrored hosted log, `e2e-hosted.log`)

```
furnace contents before capture (parsed): [{"slot":300,"item":"minecraft:cobblestone","count":8},{"slot":301,"item":"minecraft:dirt","count":3}]
furnace sneak interact (west) reply: {"block":{"block":"minecraft:furnace",...},"ok":true,"screen":"container"}
filter entry after the furnace capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:8,id:\"minecraft:cobblestone\"},{count:3,id:\"minecraft:dirt\"}],mode:\"Whitelist\"}}","count":1,"item\":\"rftoolsbase:filter_module\",\"slot\":8}]
parsed capture title: 'Mode: Whitelist (2 entries)'
Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3
furnace done: sneak capture wrote exactly the merged furnace contents (component, title, line exact), furnace unchanged exact (stable snapshot), plain read-back exact
PASS: … a sneak-click on a filled furnace with nothing feeding it and no fuel captures exactly its merged contents (parsed component cobblestone x8 plus dirt x3 Whitelist exact, capture line and read-back title exact) with the furnace snapshot unchanged
EXIT:0
```

SELFTEST_S13=1 (hosted inverted leg): `FAIL: SELFTEST: the sneak
furnace click captured cobblestone x8 + dirt x3 into the held module,
so the assertion is alive (observed …)` + `EXIT:1` (mirrored
`e2e-selftest-s13-hosted.log`).

### Coverage at this pin (0.2.23)

| Family | Coverage |
|---|---|
| `filter_module` capture from the furnace family | **tested** — AE same hosted run: furnace with nothing feeding and no fuel filled cobblestone x8 + dirt x3 (contents parsed exact before), sneak-click held with interact reply ok:true verified first captures exactly the merged contents (parsed component cobblestone x8 + dirt x3 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), furnace contents unchanged exact after (stable snapshot), plain use reopens the exact read view; blast_furnace/smoker routing unit-pinned (same BE family/shape); SELFTEST_S13 EXIT:1 (hosted) |
| `filter_module` capture from brewing stand / crafter | **not ported (deferred, shape present)** — gate names the same saved-Items shape; next rows in turn |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:…)` — payment/book/record single-field persistence, no Items list for the landed read to consume |
| `filter_module` capture from campfire | **not ported (deferred)** — bare compounds without Slot keys; needs its own shape measurement |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker/hopper/dispenser/dropper captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/AB/AC/AD/Q same hosted run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.23

Adds Filter Module capture from the furnace family at Horizon
7ec3f5b. A sneak right-click with the module held on a furnace,
blast furnace or smoker now captures its contents exactly like a
chest, proven hosted in game on a nothing-feeding furnace (parsed
component reads the filled cobblestone and dirt entries merged with
the Whitelist mode, capture line and read-back title exact, furnace
contents unchanged). Brewing stand and crafter keep their deferred
rows; beacon, lectern and jukebox are shape-blocked (no Items list
to read). The three standing blocked rows were re-measured at
7ec3f5b and stand. Version 0.2.23; 69 tests green.

### Next slice

**Filter Module capture from a brewing stand (next inventory row)** —
gate first: upstream any-inventory capture
(`FilterModuleItem.java:62-82`), the brewing stand block-entity
saved `Items` shape at this pin (five slots plus a fuel compound —
measure which fields the landed read consumes and state the rest),
and Capture-vs-AddBlock routing for `minecraft:brewing_stand` — or
`blocked(symbol)` if no surface names it. It fits the same machines
tier as the next action on the existing Filter Part. The in-game
assertion: place and fill a brewing stand with a known mix parsed
exact (slot contents quoted), sneak-click with the module held
(interact reply ok:true verified first) and parse the held module —
component reads exactly the merged stand contents Whitelist, title
count exact, capture line exact, stand contents unchanged; plain
click reopens the read view exact; phases
M/Q/R/S/T/U/V/W/X/Y/Z/AA/AB/AC/AD/AE unchanged exact in the same
hosted run; SELFTEST_S14 inverts the capture and fails naming the
observed entry. Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from a crafter (2026-12-15, 0.2.25, GH-primary)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/crafter-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`
(neighbour ids are the signal/shape handles and removal hook only),
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity (`InventoryTools.isInventory`); a crafter (nine slots)
qualifies exactly like the landed rows. Measured saved shape: the
crafter BE saves the vanilla `Items` list (slots 0-8, Slot-sorted) —
the identical shape the landed read consumes, no Slot-less compounds
and no single-field persistence. An idle crafter (no redstone
trigger) does not consume its slots, so the snapshot is stable
(before/after exact). Routing table now: chest, barrel, shulker
family, hopper, dispenser, dropper, furnace family, brewing stand
and crafter capture; air nothing; everything else adds itself,
gated rows only. This slice ran GH-primary end to end
(`ports/tools/gh-slice.sh` on `test/github-actions-rftoolsbase`,
author repo `AdLf0208/rftools_base`; route decision quoted in the
slice report): hosted red run 49572403353 (ladder E0599 Crafter
missing) and hosted green run 49574646648 (ladder + e2e PASS +
inverted SELFTEST_S15, workflow inverted env wired to
`SELFTEST_S15=1` by the manual template route). Screenshots exported
in the same run (`e2e-shots-49574646648`): all 18 frames read-opened
against the parsed assertions; verdicts + sha256 recorded as text in
`screenshots-verdict.txt`, PNGs deleted locally afterwards. The AG
frame shows the planks + stick icons under
`Mode: Whitelist (2 entries)`, matching the parsed component exact.

### Ladder (hosted, pin `7ec3f5b`)

Evidence: `ports/_shared/evidence/rftoolsbase/crafter-gate/`
(gate: `gate.log`; hosted mirror:
`evidence/github-actions-probes/rftoolsbase/run-49574646648/`).

| Step | How | Result |
|---|---|---|
| test red | hosted ladder (run 49572403353) | **FAIL** (E0599 `FilterTarget::Crafter` missing in mirrored unit log, copied as `test-red-hosted.log`) |
| test | hosted ladder (run 49574646648) | **71 passed** (70 baseline + 1 crafter routing test), 0 failed |
| clippy / fmt | hosted ladder | exit 0 / clean (same run) |
| build x2 + check/fits/verify | hosted pipeline (run 49574646648 jobs green); delivered package rebuilt locally twice byte-identical | **93,943 B**, SHA-256 `6dcb2c53a8cc446e250204c166d29adbd761b1b90195113879c670bfe6fab8d9`, 96 entries, no packed Cargo.lock; local verify-sdk-package 1/1 over the mirrored hosted logs |
| launcher game | hosted in-workflow native-build, released launcher 0.2.110 primary (template pin-built fallback retained, unused) | run 49574646648 e2e job green |
| e2e default (offscreen) | hosted run 49574646648 | A-AG **PASS**, `EXIT:0` (mirrored `e2e-hosted.log`) |
| e2e SELFTEST_S15 | hosted inverted leg, same run | **FAIL** at AG naming the observed captured entry, `EXIT:1` (mirrored `e2e-selftest-s15-hosted.log`) |
| screenshots | exported `e2e-shots-49574646648`, read-opened, hashes recorded, PNGs deleted | verdict text in `screenshots-verdict.txt`; AG frame matches parsed assertions exact |

### In-game transcript (mirrored hosted log, `e2e-hosted.log`)

```
crafter contents before capture (parsed): [{"slot":300,"item":"minecraft:oak_planks","count":6},{"slot":301,"item":"minecraft:stick","count":4}]
crafter sneak interact (west, try 1) reply: {"block":{"block":"minecraft:crafter",...},"ok":true,"screen":"container"}
filter entry after the crafter capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:6,id:\"minecraft:oak_planks\"},{count:4,id:\"minecraft:stick\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
parsed capture title: 'Mode: Whitelist (2 entries)'
Filter captured Mode: Whitelist: minecraft:oak_planks x6, minecraft:stick x4
crafter contents after capture (parsed): [{"slot":300,"item":"minecraft:oak_planks","count":6},{"slot":301,"item":"minecraft:stick","count":4}]
crafter done: sneak capture wrote exactly the merged crafter contents (component, title, line exact), crafter unchanged exact, plain read-back exact
PASS: … a sneak-click on a filled crafter captures exactly its merged contents (parsed component oak_planks x6 plus stick x4 Whitelist exact, capture line and read-back title exact) with the crafter contents unchanged
EXIT:0
```

SELFTEST_S15=1 (hosted inverted leg): `FAIL: SELFTEST: the sneak
crafter click captured oak_planks x6 + stick x4 into the held module,
so the assertion is alive (observed …)` + `EXIT:1` (mirrored
`e2e-selftest-s15-hosted.log`).

### Coverage at this pin (0.2.25)

| Family | Coverage |
|---|---|
| `filter_module` capture from a crafter | **tested** — AG same hosted run: crafter filled oak_planks x6 + stick x4 (contents parsed exact before), sneak-click held with interact reply ok:true quoted first captures exactly the merged contents (parsed component oak_planks x6 + stick x4 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), crafter unchanged exact after, plain use reopens the exact read view; screenshot frame read-opened and matching; SELFTEST_S15 EXIT:1 (hosted) |
| `filter_module` capture from campfire | **not ported (deferred)** — bare compounds without Slot keys per the moddedcapture gate; needs its own shape measurement (next candidate) |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:…)` — payment/book/record single-field persistence, no Items list for the landed read to consume (unchanged) |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker/hopper/dispenser/dropper/furnace/brewing-stand captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/AB/AC/AD/AE/AF/Q same hosted run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.25

Adds Filter Module capture from a crafter at Horizon 7ec3f5b. A
sneak right-click with the module held on a crafter now captures its
contents exactly like a chest, proven hosted in game (parsed
component reads the filled oak planks and sticks merged with the
Whitelist mode, capture line and read-back title exact, crafter
contents unchanged). Campfire keeps its deferred row; beacon,
lectern and jukebox stay shape-blocked. The three standing blocked
rows were re-measured at 7ec3f5b and stand. Version 0.2.25; 71 tests
green.

### Next slice

**Filter Module capture from campfire (last deferred inventory row)** —
gate first: upstream any-inventory capture
(`FilterModuleItem.java:62-82`), and measure the campfire
block-entity saved shape at this pin exactly (the moddedcapture gate
recorded bare compounds without Slot keys — confirm or refute from
the pin's persistence, and state which fields the landed read can
and cannot consume), then Capture-vs-AddBlock routing for
`minecraft:campfire` (and `soul_campfire` if the same shape) — or
`blocked(shape:…)`/`blocked(symbol)` precise, audit-green, keeping
0.2.25. If expressible it fits the same machines tier as the next
action on the existing Filter Part. The in-game assertion: place and
fill a campfire with a known mix parsed exact (slot contents
quoted), sneak-click with the module held (interact reply ok:true
verified first) and parse the held module — component reads exactly
the merged campfire contents Whitelist, title count exact, capture
line exact, campfire contents unchanged; plain click reopens the
read view exact; phases M–AG unchanged exact in the same hosted run;
SELFTEST_S16 inverts the capture and fails naming the observed
entry; screenshots exported and read-opened in-leg. Re-measure
`blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from a brewing stand (2026-12-15, 0.2.24, GH-primary)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/brewingstand-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`
(neighbour ids are the signal/shape handles and removal hook only),
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity (`InventoryTools.isInventory`); a brewing stand (five slots)
qualifies exactly like the landed rows. Measured saved shape: the
stand BE saves the vanilla `Items` list (slots 0-4: three bottle
inputs, ingredient, fuel) plus separate scalar fields (BrewTime,
Fuel); the landed read consumes only the `Items` list, so the scalar
fuel/brew fields are not read (capture = items only, stated). The leg
filled glass bottles + gunpowder with an empty fuel slot, so nothing
brews or consumes and the snapshot is stable (before/after exact).
Routing table now: chest, barrel, shulker family, hopper, dispenser,
dropper, furnace family and brewing stand capture; air nothing;
everything else adds itself, gated rows only. This slice ran
GH-primary end to end (`ports/tools/gh-slice.sh` on
`test/github-actions-rftoolsbase`, author repo
`AdLf0208/rftools_base`): hosted red run 49563560860 (ladder E0599
BrewingStand missing) and hosted green run 49567561068 (ladder + e2e
PASS + inverted SELFTEST_S14, workflow inverted env wired to
`SELFTEST_S14=1` by the manual template route). Screenshots exported
in the same run (`e2e-shots-49567561068`: the harness now honours
`$SHOT_DIR`, 15 prior sites folded to the template export): all 17
frames read-opened against the parsed assertions; verdicts + sha256
recorded as text in `screenshots-verdict.txt`, PNGs deleted locally
afterwards. The AF frame shows the bottle + gunpowder icons under
`Mode: Whitelist (2 entries)`, matching the parsed component exact.

### Ladder (hosted, pin `7ec3f5b`)

Evidence: `ports/_shared/evidence/rftoolsbase/brewingstand-gate/`
(gate: `gate.log`; hosted mirror:
`evidence/github-actions-probes/rftoolsbase/run-49567561068/`).

| Step | How | Result |
|---|---|---|
| test red | hosted ladder (run 49563560860) | **FAIL** (E0599 `FilterTarget::BrewingStand` missing in mirrored unit log, copied as `test-red-hosted.log`) |
| test | hosted ladder (run 49567561068) | **70 passed** (69 baseline + 1 brewing-stand routing test), 0 failed |
| clippy / fmt | hosted ladder | exit 0 / clean (same run) |
| build x2 + check/fits/verify | hosted pipeline (run 49567561068 jobs green); delivered package rebuilt locally twice byte-identical | **93,863 B**, SHA-256 `43a18a01f0cdd6484d37f819356f34e76d53139b484374099d2f491cbd8da9cc`, 96 entries, no packed Cargo.lock; local verify-sdk-package 1/1 over the mirrored hosted logs |
| launcher game | hosted in-workflow native-build, released launcher 0.2.110 primary (template pin-built fallback retained, unused) | run 49567561068 e2e job green |
| e2e default (offscreen) | hosted run 49567561068 | A-AF **PASS**, `EXIT:0` (mirrored `e2e-hosted.log`) |
| e2e SELFTEST_S14 | hosted inverted leg, same run | **FAIL** at AF naming the observed captured entry, `EXIT:1` (mirrored `e2e-selftest-s14-hosted.log`) |
| screenshots | exported `e2e-shots-49567561068`, read-opened, hashes recorded, PNGs deleted | verdict text in `screenshots-verdict.txt`; AF frame matches parsed assertions exact |

### In-game transcript (mirrored hosted log, `e2e-hosted.log`)

```
stand contents before capture (parsed): [{"slot":300,"item":"minecraft:glass_bottle","count":3},{"slot":301,"item":"minecraft:gunpowder","count":2}]
stand sneak interact (west, try 1) reply: {"block":{"block":"minecraft:brewing_stand",...},"ok":true,"screen":"container"}
filter entry after the stand capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:3,id:\"minecraft:glass_bottle\"},{count:2,id:\"minecraft:gunpowder\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
parsed capture title: 'Mode: Whitelist (2 entries)'
Filter captured Mode: Whitelist: minecraft:glass_bottle x3, minecraft:gunpowder x2
stand contents after capture (parsed): [{"slot":300,"item":"minecraft:glass_bottle","count":3},{"slot":301,"item":"minecraft:gunpowder","count":2}]
stand done: sneak capture wrote exactly the merged stand contents (component, title, line exact), stand unchanged exact, plain read-back exact
PASS: … a sneak-click on a filled brewing stand captures exactly its merged contents (parsed component glass_bottle x3 plus gunpowder x2 Whitelist exact, capture line and read-back title exact) with the stand contents unchanged
EXIT:0
```

SELFTEST_S14=1 (hosted inverted leg): `FAIL: SELFTEST: the sneak
stand click captured glass_bottle x3 + gunpowder x2 into the held
module, so the assertion is alive (observed …)` + `EXIT:1` (mirrored
`e2e-selftest-s14-hosted.log`).

### Coverage at this pin (0.2.24)

| Family | Coverage |
|---|---|
| `filter_module` capture from a brewing stand | **tested** — AF same hosted run: stand filled glass_bottle x3 + gunpowder x2 with empty fuel slot (contents parsed exact before), sneak-click held with interact reply ok:true quoted first captures exactly the merged contents (parsed component glass_bottle x3 + gunpowder x2 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), stand unchanged exact after, plain use reopens the exact read view; screenshot frame read-opened and matching; SELFTEST_S14 EXIT:1 (hosted) |
| `filter_module` capture from a crafter | **not ported (deferred, shape present)** — gate names the same saved-`Items` shape; next row in turn |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:…)` — payment/book/record single-field persistence, no Items list for the landed read to consume (unchanged from the moddedcapture gate) |
| `filter_module` capture from campfire | **not ported (deferred)** — bare compounds without Slot keys; needs its own shape measurement (unchanged) |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker/hopper/dispenser/dropper/furnace captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/AB/AC/AD/AE/Q same hosted run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.24

Adds Filter Module capture from a brewing stand at Horizon 7ec3f5b.
A sneak right-click with the module held on a brewing stand now
captures its contents exactly like a chest, proven hosted in game on
a no-fuel stand (parsed component reads the filled glass bottles and
gunpowder merged with the Whitelist mode, capture line and read-back
title exact, stand contents unchanged; the stand's scalar brew/fuel
fields are not item slots and are not read). The crafter keeps its
deferred row; beacon, lectern and jukebox stay shape-blocked. The
three standing blocked rows were re-measured at 7ec3f5b and stand.
Harness screenshots now honour `$SHOT_DIR` so hosted runs export
frames for the read-open protocol. Version 0.2.24; 70 tests green.

### Next slice

**Filter Module capture from a crafter (next inventory row)** —
gate first: upstream any-inventory capture
(`FilterModuleItem.java:62-82`), the crafter block-entity saved
`Items` shape at this pin (nine slots, Slot-sorted list — measure
exactly), and Capture-vs-AddBlock routing for `minecraft:crafter` —
or `blocked(symbol)` if no surface names it. It fits the same
machines tier as the next action on the existing Filter Part. The
in-game assertion: place and fill a crafter with a known mix parsed
exact (slot contents quoted), sneak-click with the module held
(interact reply ok:true verified first) and parse the held module —
component reads exactly the merged crafter contents Whitelist, title
count exact, capture line exact, crafter contents unchanged; plain
click reopens the read view exact; phases
M/Q/R/S/T/U/V/W/X/Y/Z/AA/AB/AC/AD/AE/AF unchanged exact in the same
hosted run; SELFTEST_S15 inverts the capture and fails naming the
observed entry; screenshots exported and read-opened in-leg.
Re-measure `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work.

## Filter Module capture from a campfire (2026-12-15, 0.2.26, GH-primary)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/campfire-gate/gate.log`,
logged before any code): all three standing rows re-measured at
`7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`
(neighbour ids are the signal/shape handles and removal hook only),
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity (`InventoryTools.isInventory`); a campfire (four cooking
slots) qualifies. The shape question was measured, not assumed: the
moddedcapture gate's "bare compounds without Slot keys" note is
**refuted at this pin** — `block_entity_nbt.rs:766-767` persists
`minecraft:campfire` via `f.items(4, true)` (documented
`ContainerHelper.loadAllItems`/`saveAllItems` at lines 181-187;
entries require a `Slot` int and are re-emitted sorted by slot,
lines 366-390), plus scalar `CookingTimes`/`CookingTotalTimes`
IntArrays the landed read does not consume. `soul_campfire` has no
arm in `block_entity_nbt.rs` or `block_entity_item.rs` at this pin:
`blocked(shape:no-items-arm-at-pin)`, not landed, not routed
(lookalikes stay `Block`). Routing table now: chest, barrel, shulker
family, hopper, dispenser, dropper, furnace family, brewing stand,
crafter and campfire capture; air nothing; everything else adds
itself, gated rows only. This slice ran GH-primary end to end
(`ports/tools/gh-slice.sh` on `test/github-actions-rftoolsbase`,
author repo `AdLf0208/rftools_base`; route decision quoted in the
slice report): hosted red run 49578859793 (ladder E0599 Campfire
missing), two failed green attempts (49581285647 `ctl container`
refused the campfire; 49584326004 `item replace` answered "not a
container" and the `data get` grep matched a stale furnace capture
line — fill moved to `data modify block … Items set value …`),
then hosted green run 49589388608 (ladder + e2e PASS + inverted
SELFTEST_S16, workflow inverted env wired to `SELFTEST_S16=1` by the
manual template route). Screenshots exported in the same run
(`e2e-shots-49589388608`): all 19 frames read-opened against the
parsed assertions; verdicts + sha256 recorded as text in
`screenshots-verdict.txt`, PNGs deleted locally afterwards. The AH
frame shows the cobblestone + dirt icons under
`Mode: Whitelist (2 entries)` with the persisted block data behind
it, matching the parsed component exact.

### Ladder (hosted, pin `7ec3f5b`)

Evidence: `ports/_shared/evidence/rftoolsbase/campfire-gate/`
(gate: `gate.log`; hosted mirror:
`evidence/github-actions-probes/rftoolsbase/run-49589388608/`).

| Step | How | Result |
|---|---|---|
| test red | hosted ladder (run 49578859793) | **FAIL** (E0599 `FilterTarget::Campfire` missing in mirrored unit log, copied as `test-red-hosted.log`) |
| test | hosted ladder (runs 49581285647/49584326004/49589388608) | **72 passed** (71 baseline + 1 campfire routing test), 0 failed |
| clippy / fmt | hosted ladder | exit 0 / clean (same runs) |
| build x2 + check/fits/verify | hosted pipeline (run 49589388608 jobs green); delivered package rebuilt locally twice byte-identical | **94,071 B**, SHA-256 `1df7d999d2199b8b8995ddcde01dafaf8ccf6ef7a05a3aa7fdeeccd5d9789f16`, 96 entries, no packed Cargo.lock; local verify-sdk-package 1/1 over the mirrored hosted logs |
| launcher game | hosted in-workflow native-build, released launcher 0.2.110 primary (template pin-built fallback retained, unused) | run 49589388608 e2e job green |
| e2e default (offscreen) | hosted run 49589388608 | A-AH **PASS**, `EXIT:0` (mirrored `e2e-hosted.log`) |
| e2e SELFTEST_S16 | hosted inverted leg, same run | **FAIL** at AH naming the observed captured entry, `EXIT:1` (mirrored `e2e-selftest-s16-hosted.log`) |
| screenshots | exported `e2e-shots-49589388608`, read-opened, hashes recorded, PNGs deleted | verdict text in `screenshots-verdict.txt`; AH frame matches parsed assertions exact |

### In-game transcript (mirrored hosted log, `e2e-hosted.log`)

```
campfire persisted Items before capture (data get, parsed line): 182, 101, -13 has the following block data: {components: {}, x: 182, y: 101, Items: [{count: 8, Slot: 0b, id: "minecraft:cobblestone"}, {count: 3, Slot: 1b, id: "minecraft:dirt"}], z: -13, CookingTimes: [I; 0, 0, 0, 0], CookingTotalTimes: [I; 0, 0, 0, 0], id: "minecraft:campfire"}
campfire sneak interact (west, try 1) reply: {"block":{"block":"minecraft:campfire",...,"state":"minecraft:campfire[facing=north,lit=false,...]"},"ok":true,"screen":"container"}
filter entry after the campfire capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:8,id:\"minecraft:cobblestone\"},{count:3,id:\"minecraft:dirt\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":8}]
parsed capture title: 'Mode: Whitelist (2 entries)'
Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3
campfire persisted Items after capture (data get, parsed line): … Items: [{count: 8, Slot: 0b, id: "minecraft:cobblestone"}, {count: 3, Slot: 1b, id: "minecraft:dirt"}] … (byte-identical line)
campfire done: sneak capture wrote exactly the merged campfire contents (component, title, line exact), campfire unchanged exact, plain read-back exact
PASS: … a sneak-click on a filled unlit campfire captures exactly its merged contents (parsed component cobblestone x8 plus dirt x3 Whitelist exact, capture line and read-back title exact) with the campfire contents unchanged
EXIT:0
```

SELFTEST_S16=1 (hosted inverted leg): `FAIL: SELFTEST: the sneak
campfire click captured cobblestone x8 + dirt x3 into the held
module, so the assertion is alive (observed …)` + `EXIT:1` (mirrored
`e2e-selftest-s16-hosted.log`).

### Coverage at this pin (0.2.26)

| Family | Coverage |
|---|---|
| `filter_module` capture from a campfire | **tested** — AH same hosted run: unlit campfire filled cobblestone x8 + dirt x3 (persisted `Items` quoted via `data get block` before, Slot keys exact), sneak-click held with interact reply ok:true quoted first captures exactly the merged contents (parsed component cobblestone x8 + dirt x3 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), persisted Items byte-identical after, plain use reopens the exact read view; screenshot frame read-opened and matching; SELFTEST_S16 EXIT:1 (hosted) |
| `filter_module` capture from a soul campfire | `blocked(shape:no-items-arm-at-pin)` — no persistence arm in `block_entity_nbt.rs`/`block_entity_item.rs` at this pin (gate census); not routed |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:…)` — payment/book/record single-field persistence, no Items list for the landed read to consume (unchanged) |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker/hopper/dispenser/dropper/furnace/brewing-stand/crafter captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/AB/AC/AD/AE/AF/AG/Q same hosted run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-measured at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-measured at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-measured at `7ec3f5b`, stands |

### Changelog 0.2.26

Adds Filter Module capture from a campfire at Horizon 7ec3f5b. A
sneak right-click with the module held on a campfire now captures
its contents exactly like a chest, proven hosted in game on an unlit
campfire (persisted Items quoted before/after byte-identical, parsed
component reads the filled cobblestone and dirt merged with the
Whitelist mode, capture line and read-back title exact, campfire
contents unchanged). The soul campfire stays shape-blocked (no
items-persistence arm at the pin); beacon, lectern and jukebox stay
shape-blocked. The three standing blocked rows were re-measured at
7ec3f5b and stand. Version 0.2.26; 72 tests green.

### Next slice

**Filter Module capture from a soul campfire (re-measure the shape
row)** — gate first: upstream any-inventory capture
(`FilterModuleItem.java:62-82`), and measure the soul campfire
block-entity persistence in game at this pin (place one, fill via
`data modify block … Items set value …`, read back with
`data get block` and quote the persisted fields — if the measured
shape is the same Slot-keyed 4-slot Items list as the campfire, it
is expressible by the same read; if not, `blocked(shape:…)` stands
with the quoted NBT as proof). Routing verdict for
`minecraft:soul_campfire` separately from `minecraft:campfire`. If
expressible it fits the same machines tier as the next action on the
existing Filter Part. The in-game assertion: place and fill an
unlit soul campfire with a known mix parsed exact (persisted Items
quoted), sneak-click with the module held (interact reply ok:true
verified first) and parse the held module — component reads exactly
the merged contents Whitelist, title count exact, capture line
exact, persisted Items unchanged; plain click reopens the read view
exact; phases M–AH unchanged exact in the same hosted run;
SELFTEST_S17 inverts the capture and fails naming the observed
entry; screenshots exported and read-opened in-leg. Re-measure
`blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)` and
`blocked(no-open-book-handle)` at the then-pin before other work;
if the soul row also stands blocked, say so plainly and stop the
capture-family queue rather than inventing work.

## Filter Module capture from a soul campfire (2026-12-15, 0.2.27, GH-primary, measure-first)

Gate first (evidence `ports/_shared/evidence/rftoolsbase/soulcampfire-gate/gate.log`,
logged before any routing code): all three standing rows re-grepped
at `7ec3f5b` and stand — `blocked(no-neighbour-energy-read)`,
`blocked(no-open-book-handle)` (0 names),
`blocked(no-smartwrench-selector-block)` (0 names).
Upstream: `FilterModuleItem.java:62-82` captures any inventory block
entity. Shape was **measured in game, not assumed** (probe run
49593856454, backend=github): an unlit `minecraft:soul_campfire`
filled via `data modify block … Items set value […]` read back
`data get block` as
`{… Items: [{count: 8, Slot: 0b, id: "minecraft:cobblestone"}, {count: 3, Slot: 1b, id: "minecraft:dirt"}], … CookingTimes: [I; 0, 0, 0, 0], …, id: "minecraft:campfire"}`
— the soul campfire's block entity **is** `minecraft:campfire` with
the same Slot-keyed 4-slot Items list as the campfire's
`f.items(4, true)` arm (`block_entity_nbt.rs:766`), despite having
no pin-code arm of its own (0 hits in `block_entity_nbt.rs` and
`block_entity_item.rs`). Verdict: SAME SHAPE, EXPRESSIBLE, landed.
Routing table now: chest, barrel, shulker family, hopper, dispenser,
dropper, furnace family, brewing stand, crafter, campfire and soul
campfire capture; air nothing; everything else adds itself, gated
rows only. Hosted sequence (`ports/tools/gh-slice.sh` on
`test/github-actions-rftoolsbase`, author repo
`AdLf0208/rftools_base`; route decisions quoted in the slice
report): probe 49593856454, red 49596072615 (E0599 SoulCampfire),
failed greens 49598891003/49605362572/49618161216 (the AI leg held
the smartwrench: earlier legs rearrange/clear the hotbar and the
filter module was gone by AI time — the leg now resolves the module
slot fresh and re-gives a module if absent, capture overwriting its
component) and 49623446013 (infra: `apt-get` 403 on the Microsoft
repo, exit 100, before any e2e), then green 49630260515 (dispatched
by manual `gh workflow run` after `gh-slice.sh dispatch` returned
the stale failed run id; same branch bytes): ladder + e2e PASS +
inverted SELFTEST_S17. Screenshots exported in the same run
(`e2e-shots-49630260515`): all 20 frames read-opened against the
parsed assertions; verdicts + sha256 recorded as text in
`screenshots-verdict.txt`, PNGs deleted locally afterwards. The AI
frame shows the cobblestone + dirt icons under
`Mode: Whitelist (2 entries)` with the persisted block data behind
it, matching the parsed component exact.

### Ladder (hosted, pin `7ec3f5b`)

Evidence: `ports/_shared/evidence/rftoolsbase/soulcampfire-gate/`
(gate: `gate.log` incl. measured NBT; hosted mirror:
`evidence/github-actions-probes/rftoolsbase/run-49630260515/`).

| Step | How | Result |
|---|---|---|
| shape probe | hosted e2e probe leg (run 49593856454) | measured persisted block data quoted above (`id: "minecraft:campfire"`, Slot-keyed Items) — same shape as campfire |
| test red | hosted ladder (run 49596072615) | **FAIL** (E0599 `FilterTarget::SoulCampfire` missing, copied as `test-red-hosted.log`) |
| test | hosted ladder (run 49630260515) | **73 passed** (72 baseline + 1 soul routing test), 0 failed |
| clippy / fmt | hosted ladder | exit 0 / clean (same run) |
| build x2 + check/fits/verify | hosted pipeline (run 49630260515 jobs green); delivered package rebuilt locally twice byte-identical | **94,195 B**, SHA-256 `dd0c5121d5aafe6d624aeed8270cf99e48c7683f2d1441d60fdbef0ea5eb32da`, 96 entries, no packed Cargo.lock; local verify-sdk-package 1/1 over the mirrored hosted logs |
| launcher game | hosted in-workflow native-build, released launcher 0.2.110 primary (template pin-built fallback retained, unused) | run 49630260515 e2e job green |
| e2e default (offscreen) | hosted run 49630260515 | A-AI **PASS**, `EXIT:0` (mirrored `e2e-hosted.log`) |
| e2e SELFTEST_S17 | hosted inverted leg, same run | **FAIL** at AI naming the observed captured entry, `EXIT:1` (mirrored `e2e-selftest-s17-hosted.log`) |
| screenshots | exported `e2e-shots-49630260515`, read-opened, hashes recorded, PNGs deleted | verdict text in `screenshots-verdict.txt`; AI frame matches parsed assertions exact |

### In-game transcript (mirrored hosted log, `e2e-hosted.log`)

```
soul campfire persisted Items before capture (data get, parsed line): 180, 101, -13 has the following block data: {components: {}, x: 180, y: 101, Items: [{count: 8, Slot: 0b, id: "minecraft:cobblestone"}, {count: 3, Slot: 1b, id: "minecraft:dirt"}], z: -13, CookingTimes: [I; 0, 0, 0, 0], CookingTotalTimes: [I; 0, 0, 0, 0], id: "minecraft:campfire"}
soul diag: filter_module absent after earlier legs (parsed hotbar): [… smartwrench at slot 8 …]
soul held entry before capture (parsed): [{"count":1,"item":"rftoolsbase:filter_module","slot":0}]
soul campfire sneak interact (west, try 1) reply: {"block":{"block":"minecraft:soul_campfire",…,"ok":true,"screen":"container"}
filter entry after the soul campfire capture (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:8,id:\"minecraft:cobblestone\"},{count:3,id:\"minecraft:dirt\"}],mode:\"Whitelist\"}}","count":1,"item":"rftoolsbase:filter_module","slot":0}]
parsed capture title: 'Mode: Whitelist (2 entries)'
Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3
soul campfire persisted Items after capture (data get, parsed line): … byte-identical …
soul campfire done: sneak capture wrote exactly the merged contents (component, title, line exact), persisted Items unchanged exact, plain read-back exact
PASS: … a sneak-click on a filled unlit soul campfire captures exactly its merged contents (persisted campfire-entity Items quoted before/after byte-identical, parsed component cobblestone x8 plus dirt x3 Whitelist exact, capture line and read-back title exact)
EXIT:0
```

SELFTEST_S17=1 (hosted inverted leg): `FAIL: SELFTEST: the sneak
soul campfire click captured cobblestone x8 + dirt x3 into the held
module, so the assertion is alive (observed …)` + `EXIT:1` (mirrored
`e2e-selftest-s17-hosted.log`).

### Coverage at this pin (0.2.27)

| Family | Coverage |
|---|---|
| `filter_module` capture from a soul campfire | **tested** — AI same hosted run: unlit soul campfire filled cobblestone x8 + dirt x3 (persisted campfire-entity Items quoted via `data get block` before, Slot keys exact), sneak-click held with interact reply ok:true quoted first captures exactly the merged contents (parsed component cobblestone x8 + dirt x3 Whitelist exact, title `Mode: Whitelist (2 entries)`, capture line exact), persisted Items byte-identical after, plain use reopens the exact read view; screenshot frame read-opened and matching; SELFTEST_S17 EXIT:1 (hosted) |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:…)` — payment/book/record single-field persistence, no Items list for the landed read to consume (unchanged; the only capture-family rows left unlanded) |
| `filter_module` GUI (toggles, entry add/remove/expand, tag branch), chest/barrel/shulker/hopper/dispenser/dropper/furnace/brewing-stand/crafter/campfire captures, sneak-click-a-block entry | **tested** — R/V/W/X/T/S/U/Y/M/Z/AA/AB/AC/AD/AE/AF/AG/AH/Q same hosted run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-grepped at `7ec3f5b`, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — re-grepped at `7ec3f5b`, stands |
| `manual` | `blocked(no-open-book-handle)` — re-grepped at `7ec3f5b`, stands |

### Changelog 0.2.27

Adds Filter Module capture from a soul campfire at Horizon 7ec3f5b.
Measured in game first: the soul campfire persists as a
`minecraft:campfire` block entity with the same Slot-keyed Items
list, so a sneak right-click with the module held now captures its
contents exactly like a campfire/chest, proven hosted (persisted
Items quoted before/after byte-identical, parsed component exact,
capture line and read-back title exact). The capture-family queue
is now exhausted at this pin: beacon, lectern and jukebox stay
shape-blocked and the three standing rows stand. Version 0.2.27;
73 tests green.

### Next slice

**No capture-family row remains — standing-rows audit-close (do not
invent work).** Gate first at the then-pin: re-grep the three
standing rows (`blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)`,
`blocked(no-open-book-handle)`) with surface name counts quoted,
and re-census the beacon/lectern/jukebox saved shapes from pin
persistence (payment/book/record single fields). If any row
unblocks at a new pin, it becomes the slice (TDD red hosted →
minimal subset → fail-capable e2e leg with SELFTEST_S18 naming the
observed entry, M–AI legs unchanged exact in the same hosted run,
screenshots exported/read-opened/PNGs deleted). If none unblocks,
close audit-green keeping 0.2.27 (sha
`dd0c5121d5aafe6d624aeed8270cf99e48c7683f2d1441d60fdbef0ea5eb32da`
proof), state the capture queue stopped plainly in notes and
report, and stop — the next real work is whatever the owner queues
from the port's remaining gaps, not a new capture family.

## Standing-rows audit-close (2026-12-16, 0.2.27, GH-primary)

Scoped goal was the tail `## Next slice` verbatim (audit-close, do not
invent work). Gate first (evidence
`ports/_shared/evidence/rftoolsbase/auditclose-gate/gate.log`, logged
before any judgement): `licence-gate.py` exit 0 (`MIT status=ported ->
dispatchable`), `dispatch-gate.py` exit 0 (`OURS on main ... publish an
Update, never an Add`); manifest re-measured at pin `7ec3f5b` /
mixins `e59da909`, version 0.2.27; delivered package 94,195 B sha256
`dd0c5121…b32da`; merge state `#2334 Update rftoolsbase 0.2.27
state=MERGED mergedAt=2026-12-16T02:22:48Z`, no open PR, main entry ours
with 0.2.27 newest. Already at the pin: **no recut, no version bump**.
Resume check: standing hosted run 49630260515 at branch head
`53607d74` concluded success and the branch carries the current bytes
(tools differs only by gh-slice's hosted `CLONE`/`PORT` adaptation), so
it was adopted and nothing was redone.

### Per-part verdicts at this pin (surface census quoted in the gate log)

| Row | Verdict |
|---|---|
| `blocked(no-neighbour-energy-read)` (`information_screen` readout) | **stands** — 264 neighbour/neighbor surface names, **0** containing energy; the 103 energy names are the owning-buffer handles (`EnergyHandler`, `block_energy`, `AttachedEnergy`, `ItemComponentEnergy`, `move_energy`), none reads a neighbour block entity's energy |
| `blocked(no-open-book-handle)` (`manual`) | **stands** — 0 `open_book`/`openBook` names |
| `blocked(no-smartwrench-selector-block)` (select-mode associate) | **stands** — 0 `ISmartWrenchSelector`/`selectBlock`/`smartwrench` names; no implementing block in this port |
| beacon / lectern / jukebox captures `blocked(shape:…)` | **stands** — pin persistence (`block_entity_nbt.rs:685/:752/:611`) saves `Levels`+effects / `Book`+`Page` / `RecordItem`; no `Items` list for the landed read (control campfire `:766` `f.items(4, true)`) |

No row unblocked, so the slice is an **audit-close**: the capture-family
queue is exhausted at this pin and the version stays **0.2.27** with the
package unchanged (94,195 B,
`dd0c5121d5aafe6d624aeed8270cf99e48c7683f2d1441d60fdbef0ea5eb32da`).

### Hosted proof (unchanged bytes, standing run cited per leg)

Route quoted (`gh-slice.sh route rftoolsbase --kind full --dry-run`):
`ROUTE_BACKEND=github`, `ROUTE_RATIONALE=circle token invalid/suspended
-> GH (probe /me failed; owner action to restore Circle account/token)`,
`GH_CORE_PCT=86`. Standing hosted run **49630260515** (head `53607d74`,
success; mirror `evidence/github-actions-probes/rftoolsbase/run-49630260515/`):
ladder green in the same run, e2e default `PASS ... EXIT:0`, inverted
SELFTEST_S17 `FAIL: SELFTEST: the sneak soul campfire click captured
cobblestone x8 + dirt x3 into the held module, so the assertion is
alive (observed ...)` + `EXIT:1`. No new run was dispatched: bytes
unchanged, nothing to re-prove. No screenshots this slice (no visual
claim); the earlier runs' frames were already read-opened and deleted
per protocol.

### Strict gates on the unchanged bytes

- `check-slice.py --strict rftoolsbase` -> exit 0 (`pin, ladder, both
  verdicts, notes`).
- `check-e2e-logs.py rftoolsbase --strict` -> exit 0
  (`logs=128 ok=128 missing-exit=0 bad-exit=0`).

Pin **`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`**, mixins
**`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

### Next slice

**Standing-row re-gate at the next pin (audit-close repeat) - no new
capture family.** The exact gap lines this port still carries:
`blocked(no-neighbour-energy-read)` (`information_screen` dynamic
readout), `blocked(no-smartwrench-selector-block)` (select-mode
associate / select-master), `blocked(no-open-book-handle)` (`manual`),
`blocked(shape:…)` for beacon/lectern/jukebox, and `tablet`/`tablet_filled`
(no `ITabletSupport` consumer). It fits the same `machines` tier: each is
a small action on an existing Part once its surface lands. The in-game
assertion that would prove the first row if a pin unblocks it: place
`rftoolsbase:information_screen` at [203, 101, 0] beside the Machine
Infuser holding exactly 600 FE at [202, 101, 0], call the port's nonce
readout and assert the parsed panel line reports `600` FE, with the same
screen beside an empty machine reporting `0` as the control. Re-measure
all rows at the then-pin before other work.

## Machine container admission: per-slot insert rules + one-machine target (2026-12-17, 0.2.28, GH-primary)

### Gate (first, logged in `ports/_shared/evidence/rftoolsbase/admission-gate/gate.log`)

The notes-tail `## Next slice` was the standing-row audit-close **"at the next
pin"**; the campaign pin has not moved (7ec3f5b; upstream tip 4e51d283 is 1221
commits ahead but no repin ruling exists), and that audit ran on 2026-12-16, so
it was not redone. The next workable rows are the port's own gap list, carried
verbatim from `## Deviations and gaps (slice 1)`:

> 7. **No per-slot insert rules.** Upstream refuses a non-shard in slot 0 and a
>    non-infusable item in slot 1 at `insertItem`; here both slots accept any
>    item and the **tick** refuses what it cannot use ... The
>    menu-slot-rules hook cannot reach a bundle.
> 8. **A stack of more than one in slot 1 is treated as one machine item**
>    (upstream limits slot 1 to one).

Both were written against the retired bundle format; at `7ec3f5b` the pin ships
`hook:can_place_item` (14 surface hits) and `hook:menu_slot_rules` (27 hits,
`handle:Registrar::menu_part` 4), so the rows are gate-passable now.

- `licence-gate.py rftoolsbase` → exit 0: `rftoolsbase: MIT  status=ported -> dispatchable`.
- `dispatch-gate.py rftoolsbase` → exit 0: `licence -> MIT: ok` + `registry -> OURS on main (status=ported): publish an Update, never an Add`.
- Manifest re-measured: 0.2.27, `[native] horizon 7ec3f5b…`, mixins `e59da909…` → already at the pin, **no recut**; version bumped 0.2.28 only for the landed product.
- Delivered package was 94,195 B, `dd0c5121…` (0.2.27).
- Merge state: `#2334 Update rftoolsbase 0.2.27 state=MERGED mergedAt=2026-12-16T02:22:48Z`; no open PR; main entry head 0.2.27 (sha `dd0c5121…`) → **0.2.28 unused**.
- Standing rows re-grepped at `7ec3f5b`: `blocked(no-neighbour-energy-read)` (70 neighbour/neighbor names, 0 containing energy), `blocked(no-open-book-handle)` (0 names), `blocked(no-smartwrench-selector-block)` (0 names) — all stand.
- Concurrent evidence noted, not adopted: runs `49906960757`/`49911459467` for this branch exist from another session that was working the same admission family and is no longer live (no process, no lease); its failed run's log was read only to confirm the family overlap, and none of its work is claimed here.

### What landed (0.2.28)

- `MachinePart::can_place_item` (BlockEntityPart): slot 0 admits a shard, slot 1
  an infusable machine, any other slot keeps the engine's answer. It covers every
  shared insertion path the pin documents (hoppers, droppers, `/loot insert`, the
  item capability).
- `MachineMenuPart` (MenuPart registered with `r.menu_part(MENU, …)`):
  `menu_slot_rules` for `rftoolsbase:machine_infuser_menu` reads the real
  `rftoolsbase:shards` tag for slot 0, the infusable test for slot 1, and clamps
  slot 1's `max_stack` to 1 (upstream `SLOT_OUTPUT` limit); player-inventory
  slots are untouched.
- Runtime: `SlotContent` (Shard/Infusable/Other), `slot_admission(slot, content)`
  and `slot_stack_limit(slot)` with 4 tests (73 → **77**). TDD red first: the new
  tests failed to compile in hosted run 49889708619 (`E0425`/`E0433`, unit
  `EXIT:101`) before the rules existed.

Two deviations recorded, not faked:

- `can_place_item` carries **no Host**, so it cannot resolve an id or read a tag:
  it compares the shard/machine `ItemKey`s remembered at registration (the
  charginggadgets precedent). A datapack-added `rftoolsbase:shards` entry is
  therefore not admitted on the hopper path; the menu rule reads the real tag.
- Slot 1's cap on the automation path comes from the item limit (the machine
  stack is 64) unless the menu is the writer; the menu's `max_stack` is the
  upstream rule.

### Harness facts measured this slice (phase AJ)

- The machine menu **does open** at this pin (right-click with an empty hand,
  `MIGRATION gap 2` closed): the screen shows the two machine slots as menu
  slots **300/301** beside the player inventory, and `ctl screen` flattens slots
  to `{slot,item,count}` while `ctl menu` nests them under `stack`.
- Run `49936351951` red (kept): my first AJ mapped slot 0 as the first shard in
  the slot array, which is the **player's** stack (player slots sort first), so
  the shard shift-click moved the machine's shard out and the final read was 0.
  Fixed by identifying the container slots in the 300+ range and the player
  slots below it; the assertion values are unchanged.
- A shift-clicked 3-machine player stack puts exactly 1 into slot 301 and leaves
  2 in the player slot; dirt is refused by both slots; a shard tops slot 0 up to
  2; the final `/rftoolsbase info` reads shards=2, target=1.

### Ladder (hosted, pin `7ec3f5b`; `gh-slice.sh` on `test/github-actions-rftoolsbase`)

Evidence: `ports/_shared/evidence/rftoolsbase/admission-gate/` (gate:
`gate.log`; mirrored logs: `e2e-hosted.log`, `e2e-selftest-s18-hosted.log`;
run mirrors under `evidence/github-actions-probes/rftoolsbase/run-<id>/`).

| Step | Run | Result |
|---|---|---|
| test red | 49889708619 | unit **EXIT:101** (E0425/E0433: `SlotContent`, `slot_admission`, `slot_stack_limit` missing); e2e job cancelled with the workflow |
| test green | 49936351951 | **77 passed**, 0 failed; fmt EXIT:0; clippy EXIT:0 |
| e2e (harness bug) | 49936351951 | **FAIL** at AJ: `the machine holds 0 shards after the menu legs, expected 2` (slot mapping, fixed above) |
| test final | 49944149272 | **77 passed**, 0 failed |
| fmt / clippy | 49944149272 | EXIT:0 / 0 warnings, EXIT:0 |
| e2e default | 49944149272 | A-AJ **PASS**, `EXIT:0` |
| e2e SELFTEST_S18 | 49944149272 | **FAIL** at AJ: `SELFTEST: the dirt shift-click into the machine menu was refused, so the assertion is alive (observed dirt still in slot 3, machine slot 0 unchanged)` + `EXIT:1` |
| package x2 | local `cargo horizon-mod build` x2 (Cargo.lock removed) | **96,930 B**, SHA-256 `d7d11ab2e5243e7fda9ab0e23d0e8b0b45dd33c553fa6a78f2c52bd44d43612c`, 96 entries, byte-identical |
| check / fits | local | `rftoolsbase 0.2.28 (native-mod, format native-1/7ec3f5b…/e59da90…, for 26.3)`, `CHECK_EXIT:0`; `7ec3f5b  made for`, `FITS_EXIT:0` |
| verify-package | local | **1/1**, 13 checks ok |

Route (`gh-slice.sh dispatch`): `ROUTE_BACKEND=github`,
`ROUTE_KIND=full`, `ROUTE_RATIONALE=github primary (pipeline order: 1 GitHub
Actions, 2 Cloudflare Builds, 3 CircleCI; GH core 88%)`,
`gh-slice: ROUTE_DECISION backend=github kind=full`; no other backend tried.

### In-game transcript (mirrored `e2e-hosted.log`, phase AJ)

```
== AJ: machine admission (slot 0 shards only, slot 1 one machine; hopper path + menu) ==
  Machine Infuser at [202, 101, 4]: 0/60000 FE, infusing 0/5, block infused 0/256, shard empty, target empty, t=4324 nonce=18
  hopper data after the refused dirt (data get, parsed): 202, 102, 4 has the following block data: {... Items: [{count: 1, Slot: 0b, id: "minecraft:dirt"}], ... id: "minecraft:hopper"}
  Machine Infuser at [202, 101, 4]: 0/60000 FE, infusing 0/5, block infused 0/256, shard rftoolsbase:dimensionalshard x1, target empty, t=4384 nonce=19
  hopper data after the shard (data get, parsed): 202, 102, 4 has the following block data: {... Items: [{count: 1, Slot: 0b, id: "minecraft:dirt"}], ...}
  chest data after the same hopper (data get, parsed): 204, 101, -8 has the following block data: {... Items: [{count: 1, Slot: 0b, id: "minecraft:dirt"}], ... id: "minecraft:chest"}
  machine menu: [{"slot":3,"item":"minecraft:dirt","count":1},{"slot":4,"item":"rftoolsbase:dimensionalshard","count":1},{"slot":5,"item":"rftoolsbase:machine_infuser","count":3},{"slot":300,"item":"rftoolsbase:dimensionalshard","count":1}]
  menu after the dirt shift-click: [ ... unchanged ... ]
  menu after the machine shift-click: [{"slot":3,...dirt...},{"slot":4,...shard...},{"slot":5,"item":"rftoolsbase:machine_infuser","count":2},{"slot":300,"item":"rftoolsbase:dimensionalshard","count":1},{"slot":301,"item":"rftoolsbase:machine_infuser","count":1}]
  menu after the shard shift-click: [{"slot":3,...dirt...},{"slot":5,...machine x2...},{"slot":300,"item":"rftoolsbase:dimensionalshard","count":2},{"slot":301,"item":"rftoolsbase:machine_infuser","count":1}]
  Machine Infuser at [202, 101, 4]: 0/60000 FE, infusing 0/5, block infused 0/256, shard rftoolsbase:dimensionalshard x2, target rftoolsbase:machine_infuser x1 infused 0, t=4511 nonce=20
PASS (AJ): the machine admits a shard and refuses dirt on the hopper path (with a vanilla chest hopper control) and in its own menu, and slot 1 holds exactly one machine
EXIT:0
```

Visual: screenshots read-open 7 frame(s), sha256
3b171602099cf9777ab518b0c682dad468d418e1bd6ca09fecd4e8c3742882f9,
cb7705209b214c14350ac9743b0b4de5c63f0d0ca35a99742a579a8bcbb3911d,
6e7e0dd54607e0c558963c2cfd31b2b8352696b4256b827f26c8e46f8d9885cf,
7296ae505bd38d60a991fe3b0abca5f5ec80bac9d2cfe9471870fa43cbba494f,
10d261b3cd924159af23bbd131ec209550046eddc962c49cca9575487ca3c883,
411d4e92e42082451b6ab4a64d56bde6133db667deeab5f435011dbbb3ecfd75,
49153461ed3f76d8c69b2b7091c604ef7884f3dbe16b93eeb50c4a1533f04d1c,
verdict recorded, PNGs deleted (the remaining 14 frames are recorded by hash in
`shots-49944149272/shots-manifest.txt` and `shots-verdict.txt`; no visual claim
is made for them)

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

### Coverage at this pin (0.2.28)

| Family | Coverage |
|---|---|
| `machine_infuser` hopper/item-capability admission | **tested** — AJ: dirt refused (hopper keeps it) while a shard moves in; vanilla chest hopper control moves the same dirt |
| `machine_infuser` menu slot rules + target stack limit | **tested** — AJ: the menu opens; dirt shift-click refused exact; a 3-machine stack caps at 1 in slot 301 with 2 left; a shard tops slot 0 to 2; SELFTEST_S18 EXIT:1 |
| `machine_infuser` block + BE + menu/tooltip | **tested** — A-G same run, unchanged exact |
| `filter_module` capture family and GUI, `crafting_card`, `smartwrench`, carried recipes | **tested** — M-AI same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` — re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` — stands |
| `manual` | `blocked(no-open-book-handle)` — stands |

### Changelog 0.2.28

Machine container admission at Horizon 7ec3f5b: the infuser's shared insertion
paths (hopper, dropper, `/loot insert`, item capability) now admit only a shard
into slot 0 and only an infusable machine into slot 1, and its menu applies the
same rules with a one-machine limit on slot 1. Proven in game: a hopper's dirt
is refused while a shard moves in (a vanilla chest hopper control moves the same
dirt), and in the menu a dirt shift-click is refused, a 3-machine stack caps at
one, and a shard tops the shard slot to two, with an inverted SELFTEST_S18 leg.
Version 0.2.28; 77 tests green.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

**The machine config file** — gap 9 of the slice-1 list: *"No config file. The
four numbers are constants (the upstream defaults 256 / 600 / 60,000 / 600);
`config/` is not created."* It fits the same machines tier: the pin's
`ConfigFiles` service (read/write under the mod's config dir) turns the four
constants into a loaded config with the upstream defaults, provable in game by
launching with `maxInfuse = 64` written into the scratch config and asserting a
shard at block level 64 is refused while the same 600 FE infuses at the default
256 (the differential), with a malformed config falling back to the defaults and
phases A-AJ unchanged exact in the same hosted run. Re-measure
`blocked(no-neighbour-energy-read)`, `blocked(no-smartwrench-selector-block)`
and `blocked(no-open-book-handle)` at the then-pin before other work.

## Machine config file (2026-12-17, 0.2.29, GH-primary)

### Gate (first, logged in `ports/_shared/evidence/rftoolsbase/config-gate/gate.log`)

The notes-tail `## Next slice` was this row ("the machine config file - gap 9");
the pin has not moved (7ec3f5b), so the standing-rows audit of 2026-12-16 was
not redone, and the three standing blocked rows were re-grepped at the pin:
`blocked(no-neighbour-energy-read)` (9 neighbour/neighbor surface names, 0
containing energy), `blocked(no-open-book-handle)` (0), and
`blocked(no-smartwrench-selector-block)` (0) - all stand.

- `licence-gate.py rftoolsbase` -> exit 0: `rftoolsbase: MIT  status=ported -> dispatchable`.
- `dispatch-gate.py rftoolsbase` -> exit 0: `licence -> MIT: ok` + `registry -> OURS on main (status=ported): publish an Update, never an Add`.
- Manifest re-measured: version 0.2.28, `[native] horizon 7ec3f5b...`, mixins `e59da909...` -> already at the pin, **no recut**; the version moves to 0.2.29 only for this slice's product.
- Delivered package was 96,930 B, `d7d11ab2...` (0.2.28).
- Merge state (checked before any PR action): `#2707 Update rftoolsbase 0.2.28 state=OPEN mergedAt=null`; main's entry head is 0.2.27 -> **0.2.28 is in the open PR, 0.2.29 is unused**.
- Resume check: the standing hosted run 49630260515 is green on the 0.2.27 bytes; this slice changes the bytes, so nothing was adopted.
- Pin-surface census (`ports/_shared/sdk/7ec3f5b/surface.json`): `hook:register_configs`, `hook:config_loading`, `hook:config_reloading`, `hook:config_unloading`, `trait:ConfigFiles`, `type:ConfigFile`/`ConfigKind`/`ConfigPath`, `handle:ConfigPath::{new,root,as_str,is_valid_name,owned_by}` - all present, so the config family is gate-passable.

### What landed (0.2.29)

- Runtime `InfuserConfig` (the four upstream numbers: `max_infuse`,
  `rf_per_tick`, `max_rf`, `receive_per_tick`), `DEFAULT_CONFIG_TEXT` (the
  `[infuser]` section with upstream's key names and defaults) and
  `parse_config`. The four constants are now the config's defaults;
  `shard_cost`, `Machine::tick`, `Machine::data_slots` and
  `MachineSnapshot::new` take the loaded config.
- Glue `Hooks::register_configs` (a `Server` config, `rftoolsbase-server.toml`),
  `config_loading`, `config_reloading` and `config_unloading` keep one shared
  `InfuserConfig`. The tick, the command clamps and readouts, the tooltip and
  the menu data slots read it; `/rftoolsbase config` prints the loaded numbers
  (a sixth harness command, level 0).
- 5 new tests (77 -> 82): the default text round-trips, each key loads and the
  others stay, a malformed text falls back whole-file, an out-of-range value
  keeps that key's default, and a lowered cap changes the curve and the
  ceiling (the level-64 differential in pure code).
- Deviations recorded, not faked: the energy capability (capacity and insert
  rate) is declared at registration, which precedes config loading, so its two
  numbers stay the upstream defaults while the configured values drive the
  port's own accounting and readouts; the menu's `infused N/max` text uses the
  client's own config (a multiplayer client with another file would show a
  different denominator - single player shares the process config); and
  `config_reloading` is wired but was **not observed** to fire on an external
  file edit (see the harness facts).

### Harness facts measured this slice (phase AK)

- **The game folder is the process working directory**, not `HORIZON_HOME`:
  the e2e's `launch()` does `cd "$SCRATCH"`, so the config file is
  `$SCRATCH/config/rftoolsbase-server.toml` (the first hosted run failed on
  `$HORIZON_HOME/config/...`, run 49951961582).
- **An external edit does not reload**: after rewriting the file with
  `maxInfuse = 64`, `/rftoolsbase config` still read 256 through 30 polls of
  a second (run 49961298372). The pin's reload path has only an ignored
  "daily" engine test, so this is recorded as measured, not diagnosed. The
  slice therefore proves each value at launch by relaunching the game (a
  fresh world name each time, so no world lock is reused).
- The hosted workflow accepts an inverted SELFTEST leg only when the log
  carries the marker `(selftest, must fail)` (generic) or
  `(selftest: must fail)` (family): its first AK attempt failed at the
  assertion but was retried as a flake (run 49964348475, 3 attempts), so the
  S19 message now carries the marker.

### Ladder (hosted, pin `7ec3f5b`; `gh-slice.sh` on `test/github-actions-rftoolsbase`)

Evidence: `ports/_shared/evidence/rftoolsbase/config-gate/` (gate, red log);
the hosted mirrors are under
`ports/_shared/evidence/github-actions-probes/rftoolsbase/run-<id>/`.

| Step | Run | Result |
|---|---|---|
| first hosted attempt | 49951961582 | ladder green; e2e **FAIL** at AK (`the mod did not write its config file at …/game/config/…` - wrong folder) |
| second | 49961298372 | e2e **FAIL** at AK (the external edit never reloaded; 30 polls) |
| third | 49964348475 | ladder green; default e2e **PASS A-AK**, `EXIT:0`; the SELFTEST leg was retried 3 times (a barrel flake, then the AK inversion without the marker) and rejected |
| final | 49970867266 | ladder green (fmt/test/clippy); default e2e **PASS A-AK** `EXIT:0`; inverted `SELFTEST_S19` **FAIL** at AK with the marker, `EXIT:1` |
| package x2 | local `cargo horizon-mod build` x2 (Cargo.lock removed) | **100,858 B**, SHA-256 `caf54514788f8e50d690bbcd2e0f9f2129c41a792f6c36e093ebff5b6407306b`, 96 entries, byte-identical |
| check / fits | local | `rftoolsbase 0.2.29 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `CHECK_EXIT:0`; `7ec3f5b  made for`, `FITS_EXIT:0` |
| verify-package | local | **1/1**, 13 checks ok |

Route (`gh-slice.sh dispatch`): `ROUTE_BACKEND=github`, `ROUTE_KIND=full`,
`ROUTE_RATIONALE=github primary (pipeline order: 1 GitHub Actions, 2 Cloudflare
Builds, 3 CircleCI; GH core 83%)`,
`gh-slice: ROUTE_DECISION backend=github kind=full`; no other backend was
tried.

### In-game transcript (mirrored `e2e-human.log`, phase AK)

```
== AK: machine config (defaults written and read; maxInfuse 64 and a malformed file at launch) ==
  config file on disk: # RFToolsBase machine settings (upstream's infuser server config).|[infuser]|# The highest infused level a machine can take.|maxInfuse = 256|# The FE one infusion costs at infused level 0.|usePerTick = 600|# The Machine Infuser's FE buffer.|infuserMaxRF = 60000|# The most FE one insert moves into the buffer.|infuserRFPerTick = 600|
  config readout: Machine Infuser config: maxInfuse=256 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600
  Machine Infuser at [202, 101, 14]: 75/60000 FE, infusing 0/5, block infused 64/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=4602 nonce=21
  parsed: energy=75 shards=0 item=1 block=64 t=4602
  default cap 256: a shard at block level 64 infuses (600 - 525 = 75 FE)
  config readout after the relaunch with maxInfuse = 64: Machine Infuser config: maxInfuse=64 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600
  Machine Infuser at [202, 101, 14]: 600/60000 FE, infusing 0/5, block infused 64/64, shard rftoolsbase:dimensionalshard x1, target rftoolsbase:machine_infuser x1 infused 64, t=480 nonce=22
  parsed: energy=600 shards=1 item=64 block=64 t=480
  capped at 64: still 600 FE and 1 shard, item 64
  config readout after the relaunch with a malformed file: Machine Infuser config: maxInfuse=256 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600
  Machine Infuser at [202, 101, 14]: 75/60000 FE, infusing 0/5, block infused 64/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=485 nonce=23
  parsed: energy=75 shards=0 item=1 block=64 t=485
  malformed fallback: the level-64 shard infuses (600 - 525 = 75 FE), item 1
PASS (AK): the config file is written with upstream's four defaults and read back exact; a maxInfuse of 64 at launch is live (a level-64 shard refused) where the default 256 infuses it; a malformed file falls back to the defaults
```

Visual: screenshots read-open 7 frame(s), sha256 8f169a2aff171d29da121e59b1bb09b6a005b54e9b5fff1a3fecb47f6020825e, fa9bb3e7b33f615f76e1835a27a988eeb51ea9c2d32a8106a17c4516e3033d89, 347e69967579f5b8ea63226ba0b688ec06fe78199af621861a0c6d9678694c81, a0813944249375567c6db3a562ab369769553e503bfba14b752282cace916210, 2ae0fd52cc614997c7e6630d85617d85f5ac1b32a397901144bc9ba439aed88f, 988c051414b20f535c77c4f4756a09fc0d7588d086fca1a598ef3c4b3c093831, 6fff14f079ee6f8a4c7b0de1b5e9cb50086cb1441cc7a99b9bf158a44f1e1fd7, verdict recorded (machine menu, filter capture/toggle/remove/add/tag views and card GUI matching their parsed assertions), PNGs deleted (the other 14 frames are recorded by hash in `shots-49970867266/shots-verdict.txt`, no visual claim; phase AK takes no screenshot)

SELFTEST (final run, `SELFTEST_S19` via the generic `SELFTEST=1`):
`FAIL: SELFTEST: the shard at block level 64 was refused under maxInfuse 64,
so the assertion is alive (observed shard=1 energy=600 target=64) (selftest,
must fail)` + `EXIT:1`. (SELFTEST moved from AJ/S18 to AK/S19 this slice;
every earlier phase keeps its own controls in the same run.)

### Coverage at this pin (0.2.29)

| Family | Coverage |
|---|---|
| `machine_infuser` config file (`[infuser]` maxInfuse/usePerTick/infuserMaxRF/infuserRFPerTick) | **tested** - AK: the default file is written by the game and read back exact by `/rftoolsbase config`; at block level 64 a shard infuses for 525 FE at the default 256; relaunched with maxInfuse = 64 the same shard is refused (600 FE, 1 shard, item 64 stay) and the info readout divides by 64; relaunched on a malformed file the defaults are back and the shard infuses again (525); SELFTEST_S19 EXIT:1 |
| `machine_infuser` config **reload** of an edited file | **not proven** - measured: an external edit fired no `config_reloading` within 30 s (run 49961298372); the handler is wired, the pin's reload path is only covered by an ignored engine test |
| `machine_infuser` config values in the declared energy capability | **partial** - capacity/insert rate are registration-time (the config loads after registration), recorded as a deviation; they drive the port's accounting and readouts |
| `machine_infuser` block + BE + menu/tooltip, admission | **tested** - A-AJ same run, unchanged exact |
| `filter_module` family and GUI, `crafting_card`, `smartwrench`, carried recipes | **tested** - M-AI same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |

### Changelog 0.2.29

The machine's four numbers are now a loaded config file at Horizon 7ec3f5b:
`config/rftoolsbase-server.toml` (`[infuser]` maxInfuse = 256, usePerTick =
600, infuserMaxRF = 60000, infuserRFPerTick = 600) is registered, written with
upstream's defaults when missing, and parsed by the port; the tick, the cost
curve, the cap, the menu data slots, the command clamps and readouts and the
tooltip read it. Proven in game: the default file and `/rftoolsbase config`
agree; a shard at block level 64 infuses for 525 FE at the default cap but is
refused when the game is launched with maxInfuse = 64 (600 FE, the shard and
the item's level all stay); a malformed file falls back to the defaults and
the shard infuses again - with an inverted SELFTEST_S19 leg. An external edit
was measured not to reload at this pin (recorded). Version 0.2.29; 82 tests
green.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

**The declared energy capability from the loaded config** - the deviation this
slice recorded: `buffer()` runs at registration, before the Config phase, so
`infuserMaxRF`/`infuserRFPerTick` cannot reach `ModEnergyBuffer` today. Gate
first whether the pin has any post-registration way to replace a declared
capability (a mutable registrar handle, or a capability re-registration hook);
absent surface -> record `blocked(capability-reconfigure)` and stop. It fits
the same machines tier. The in-game assertion that would prove it: launch with
`infuserMaxRF = 1000` and read `/rftoolsbase config` plus a `/rftoolsbase
energy` write clamped at 1000, with the default launch's 60000 as the
differential, phases A-AK unchanged exact in the same run.

## Declared energy capability gate (2026-12-17, 0.2.29 unchanged, GH-primary)

Scoped goal was the notes-tail `## Next slice` verbatim (the declared energy
capability from the loaded config), quoted in the gate log. Gate first
(evidence `ports/_shared/evidence/rftoolsbase/capability-gate/gate.log`,
logged before any judgement): `licence-gate.py` exit 0 (`rftoolsbase: MIT
status=ported -> dispatchable`), `dispatch-gate.py` exit 0 (`licence -> MIT:
ok` / `registry -> OURS on main (status=ported): publish an Update, never an
Add`). Manifest re-measured: version 0.2.29, `[native] horizon 7ec3f5b...`,
mixins `e59da909...` -> already at the pin, **no recut**. Delivered package
100,860 B, SHA-256
`51ee4a5a4177d093c99177c8bc62cb005662a05631a89466a578749e7a5d7385`, 96 entries;
unpacked, `horizon-mod.toml`, `README.md`, `src/lib.rs` and `src/runtime.rs` are
byte-identical to the tree and no `Cargo.lock` is packed (the 0.2.29 ladder
line `100,858 B caf545...` is one rebuild stale; `RECEIPT.md` and the file
agree on `51ee4a5a`). Merge state (checked before any PR action): `#2707
Update rftoolsbase 0.2.29 state=OPEN mergedAt=null`, head
`submit/rftoolsbase-0.2.28`; main's entry head is 0.2.27 (the contents REST
re-read was rate-limited - request id recorded in the log - and the PR title
is the 0.2.29 append) -> **0.2.30 unused**. Resume check: standing hosted run
**49970867266** (conclusion success, head `807777bb`) is green on the 0.2.29
bytes - e2e default `PASS ... EXIT:0`, inverted `SELFTEST_S19` `FAIL ...
EXIT:1` - so nothing was adopted or redone.

### The gate: no post-registration replacement surface

| Search | Result |
|---|---|
| `Hooks` methods carrying a `Registrar` | **one**: `register(&self, r: &mut dyn Registrar, cx: &RegistrationContext)`, doc "Once, at startup" (`mod_api_generated.rs:2168`; the only `dyn Registrar` in the trait) |
| Registrar energy operations | `DefaultCapabilitiesRegistrar::block_energy(&mut self, block, ModEnergyBuffer)` - a registration-time write returning `()` (`default_capabilities.rs:40`) |
| Provider-side energy operations | `DefaultCapabilitiesCapabilityProviders::block_energy(&self, block) -> Option<ModEnergyBuffer>` - a read (`default_capabilities.rs:65`); `host.capability_providers()` returns `&'static dyn CapabilityProviders` (`mod_api_generated_host.rs:10`) |
| Second registration of the same block | `default_block_energy` is a `Vec` and `first_enabled` takes the **first** enabled declaration (`default_capabilities.rs:109`) - a later call cannot replace an earlier one |
| Installed parts table | `Parts` fields are `pub(crate)` ("its fields are private, so mods cannot build or destructure it", `shared.rs:57`); `install_resolved_parts(Option<Parts>)` is an engine load boundary (`shared.rs:469`) - a mod has no `Parts` to install |
| Energy hook methods | **0** of the pin's 854 hooks contain "energy" in their id; the 30 nested energy ids are buffers/handlers/reads (`surface.json` census in the log) |
| Phase order | `ModPhase` is `Packages -> Registration -> Setup -> Config -> World -> Reloading` (`world/phase.rs:29`): the declaration runs in Registration, the config loads in Config |

The adjacent measured fact: `RegistrationContext::setting` *can* read a
setting at registration (`world/phase.rs`), but settings are the **client**
settings store (`SettingsRegistrar::register_setting`, "client settings only",
`parts/settings.rs:31`), a different store from the mod config file
(`ConfigFiles`, `host/config.rs:55`) that carries `rftoolsbase-server.toml`.
So no route exists from the loaded config to the declared capability.

**Verdict: `blocked(capability-reconfigure)`.** No product change: the version
stays **0.2.29**, the delivered package is unchanged (100,860 B,
`51ee4a5a...`), no rebuild and no new hosted run (bytes unchanged, the
standing run cited). Per the evidence-only ruling this is not a version.

### Coverage at this pin (0.2.29 unchanged)

Supersedes the 0.2.29 row `config values in the declared energy capability:
partial`.

| Family | Coverage |
|---|---|
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - the declaration is registration-time and the pin has no post-registration replacement surface; the configured numbers drive the port's accounting and readouts |
| `machine_infuser` config file and its readouts | **tested** - AK, standing run 49970867266, unchanged |
| `machine_infuser` block + BE + menu/tooltip, admission | **tested** - A-AJ same run, unchanged |
| `filter_module` family and GUI, `crafting_card`, `smartwrench`, carried recipes | **tested** - M-AI same run, unchanged |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` - stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |

### Strict gates on the unchanged bytes

- `check-slice.py rftoolsbase --strict` -> exit 0.
- `check-e2e-logs.py rftoolsbase --strict` -> exit 0.
- `check-skills.py --notes ports/rftoolsbase --strict` -> exit 0.
- `check-skills.py --vision` / `--ci` on this file and on the report -> exit 0.
- `verify-sdk-package.py rftoolsbase` -> 1/1, 13 checks ok.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: the capability gate is blocked(capability-reconfigure) and the 0.2.29 bytes are unchanged, so no new e2e run exists to take a frame in; the standing run's visual evidence was already handled and its PNGs deleted per protocol), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 49970867266, no new dispatch on the unchanged 0.2.29 bytes); single backend: no other backend tried

### Next slice

**The `config_reloading` on an external edit** - the other measured open row:
an external edit of `rftoolsbase-server.toml` fired no `config_reloading`
within 30 s (run 49961298372), while the handler is wired and the pin's reload
path is covered only by an ignored engine test. It fits the same machines
tier. Gate first whether the pin dispatches `config_reloading` for a file
change at all (a `ConfigFiles` write through the host service vs an external
editor write, watching the hook), and record `blocked(no-config-file-watch)`
if it does not. The in-game assertion that would prove it: launch, rewrite the
file through the host's own config service (or trigger `/reload`), and assert
`/rftoolsbase config` reports the new `maxInfuse` while the machine refuses a
shard at that new cap - with the external-edit no-op as the recorded control.

## Config reload: the external edit does reload (2026-12-17, 0.2.30, GH-primary)

### Gate (first, logged in `ports/_shared/evidence/rftoolsbase/config-reload-gate/gate.log`)

The notes-tail `## Next slice` was this row (quoted in the gate log). The pin has
not moved (7ec3f5b), so the 2026-12-16 standing-rows audit was not redone.

- `licence-gate.py rftoolsbase` -> exit 0: `rftoolsbase: MIT  status=ported -> dispatchable`.
- `dispatch-gate.py rftoolsbase` -> exit 0: `licence -> MIT: ok` + `registry -> OURS on main (status=ported): publish an Update, never an Add`.
- Manifest re-measured: 0.2.29, `[native] horizon 7ec3f5b...`, mixins `e59da909...` -> already at the pin, **no recut**; the version moves to 0.2.30 only for this slice's product.
- Delivered package was 100,860 B, `51ee4a5a...` (0.2.29).
- Merge state (checked before any PR action): `#2707 Update rftoolsbase 0.2.29 state=OPEN mergedAt=null`, head `submit/rftoolsbase-0.2.28` (it carries 0.2.28 and 0.2.29); main's entry head is 0.2.27 -> **0.2.30 is unused**. A contents re-read was rate-limited (request id recorded in the gate log).
- Resume check: standing hosted run 49970867266 is green on the 0.2.29 bytes; this slice changes them, so nothing was adopted.
- Pin-surface census (`ports/_shared/sdk/7ec3f5b/surface.json`): `hook:register_configs` (collect, both), `hook:config_loading` (listen, both), `hook:config_reloading` (listen, both), `hook:config_unloading` (listen, server), `trait:ConfigFiles` (`read`/`write`/`stat`/`list`/`delete`), `ConfigPath::{new,owned_by,as_str,root,is_valid_name}`, `type:ConfigFile`/`ConfigKind`/`ConfigReloadingEvent` - all present.

### Does the pin dispatch `config_reloading` for a file change? Yes

Read from the pin's source (`ports/_shared/pins/horizon-7ec3f5b`): `NativeConfigs`
(`game/modding/native_configs.rs`) polls every registered config file once a
second (`CHECK_EVERY`, `due()`), compares its **text** (`changed()`, not the
mtime) and dispatches `native_config_reloading` (`native_configs_poll`, called
from `world/levels.rs:1341-1343` on every logical-server tick - "A config edited
while the server is paused (empty) still reloads" - and from the window's frame
step). The SDK documents it the same way (`hooks/mod_configs.rs:34-38`), and
`ConfigFiles::write` is documented as "observed by the registered config reload
poll". So this was **not** `blocked(no-config-file-watch)`.

### The 0.2.29 "external edit did not reload" was a harness read, not the pin

`ctl messages` is **newest first** (`horizon-ctl commands.rs:436`: "chat is
newest first"), and the AK helper took `tail -1`, i.e. the *oldest* matching
line in the window. In the 0.2.29 run the readout really had reloaded while the
harness kept reading the stale line; this slice's first hosted attempt
(50003861451) reproduced it exactly: the game log shows
`Machine Infuser config: maxInfuse=64` right after the external edit and
`maxInfuse=32` after the service write, while the harness printed 256. The
helper now takes `head -1`. No pin defect, no mod defect: the reload path
works.

### What landed (0.2.30)

- Runtime `config_text(InfuserConfig) -> String` (the `[infuser]` text in
  `DEFAULT_CONFIG_TEXT`'s shape, so `parse_config` round-trips it) and
  `config_set(InfuserConfig, key, value) -> Option<InfuserConfig>` (one key,
  the same ranges `parse_config` keeps; `None` for an unknown key or an
  out-of-range value). 3 tests (82 -> 85).
- Glue: `/rftoolsbase config set <key> <value>` (op level 2, the seventh
  harness control) writes the new text through the mod's own checked
  `ConfigFiles` service - the route the pin's own test uses - and prints what
  it wrote. It does not set the loaded config itself: the loaded value changes
  only if the pin's reload poll really dispatches.
- TDD red first: the tests were written against the missing functions and the
  hosted ladder failed to compile with `E0425 cannot find function
  config_text/config_set` (unit `EXIT:101`, run 49994236704).

### Harness facts measured this slice (phase AL)

- The external edit of `config/rftoolsbase-server.toml` **does** reload (64 read
  back within the polls after the fix); the service write reloads too (32).
- With `maxInfuse = 32` loaded, a level-64 shard is clamped to 32 and refused:
  600 FE and the shard stay, block and item read 32.
- An earlier hosted attempt (49985127094) went red on `cargo fmt` before the
  test, and 50003861451 on a glue test that pinned the old command count (6);
  both were fixed (the count test now asserts 7 and the new usage).

### Ladder (hosted, pin `7ec3f5b`; `gh-slice.sh` on `test/github-actions-rftoolsbase`)

Evidence: `ports/_shared/evidence/rftoolsbase/config-reload-gate/` (gate, red
log); the hosted mirrors are under
`ports/_shared/evidence/github-actions-probes/rftoolsbase/run-<id>/`.

| Step | Run | Result |
|---|---|---|
| fmt red | 49985127094 | ladder `EXIT:1` (rustfmt diff in the new tests; e2e leg passed on the old bytes) |
| test red | 49994236704 | unit **EXIT:101** (`E0425`: `config_text`, `config_set` missing) - the TDD red kept |
| e2e fail (harness read) | 50003861451 | AL: external edit and service write both reloaded in the game log, but the harness read the oldest chat line; one glue test also failed on the old command count |
| final | 50015993274 | ladder green (fmt, **85 passed**, clippy 0); e2e default A-AL **PASS**, `EXIT:0`; inverted `SELFTEST_S20` **FAIL** at AL with the marker, `EXIT:1` |
| package x2 | local `cargo horizon-mod build` x2 (Cargo.lock removed) | **102,548 B**, SHA-256 `5f39186b2d2ab1bf113dfa23e8d3802b58a61c371fab87066f965ca99f035229`, 96 entries, byte-identical |
| check / fits | local | `rftoolsbase 0.2.30 (native-mod, format native-1/7ec3f5b.../e59da90..., for 26.3)`, `CHECK_EXIT:0`; `7ec3f5b  made for`, `FITS_EXIT:0` |
| verify-package | local | **1/1**, 13 checks ok (sdk-test.log 85 passed, sdk-clippy.log 0 warnings) |

Route (`gh-slice.sh dispatch`): `ROUTE_BACKEND=github`, `ROUTE_KIND=full`,
`ROUTE_RATIONALE=github primary (pipeline order: 1 GitHub Actions, 2 Cloudflare
Builds, 3 CircleCI; GH core 89%)`,
`gh-slice: ROUTE_DECISION backend=github kind=full`; no other backend was
tried.

### In-game transcript (mirrored `e2e-human.log`, phase AL)

```
== AL: config reload (external-edit control; a host-service write reloads live) ==
  external edit on disk: [infuser]|maxInfuse = 64|usePerTick = 600|infuserMaxRF = 60000|infuserRFPerTick = 600|
  external edit readout after the polls: Machine Infuser config: maxInfuse=64 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600
  config set reply: Config written: maxInfuse=32 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600
  readout after the service write: Machine Infuser config: maxInfuse=32 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600
  Machine Infuser at [202, 101, -12]: 600/60000 FE, infusing 0/5, block infused 32/32, shard rftoolsbase:dimensionalshard x1, target rftoolsbase:machine_infuser x1 infused 32, t=724 nonce=24
  parsed: energy=600 shards=1 item=32 block=32 t=724
  cap 32 from the reloaded config: still 600 FE and 1 shard, item 32
PASS (AL): a config written through the mod's own service reloads live (maxInfuse 32 read back, a level-64 shard refused at it) with the external-edit control recorded
```

SELFTEST (final run, `SELFTEST_S20` via the generic `SELFTEST=1`):
`FAIL: SELFTEST: the config written through the mod's own service reloaded to
maxInfuse=32, so the assertion is alive (observed Machine Infuser config:
maxInfuse=32 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600) (selftest,
must fail)` + `EXIT:1`.

Visual: screenshots read-open 7 frame(s), sha256 d3207e2b94a939bdce0ec7cacfec173506dc9597f0d6033ea48c9691c7ebcf61, 4842a498c73a649c7549beab3ed4a8c3a146d9be8e8e6c0487a1ce029fa91103, 29b6200552ffd85db6eaad879d9a4e5538d83ab838de429dc6ce1cfa1ce25daa, 8224eee0aaf11ef197f2e570622e87db73900d7dc001090ea778811b2aec8741, c18f4c993b42f6595577610334df3aa768ac809a085dcba5076e8fb95d500d25, bf8b0f04761b01e440bef3b3d134e04da053cee4f8de627c88babf428e9cefe1, 3fde9a7f76096a8151536e51fdb6fcd99da01b2b51d8f2de0838676e3b8e3b86, verdict recorded (machine menu, filter read views and card GUI matching their parsed assertions), PNGs deleted (the other 14 frames are recorded by hash in `shots-50015993274/shots-verdict.txt`, no visual claim)

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

### Coverage at this pin (0.2.30)

| Family | Coverage |
|---|---|
| `machine_infuser` config **reload** (external edit and a `ConfigFiles` write) | **tested** - AL: the external edit reloads to maxInfuse=64; `/rftoolsbase config set maxInfuse 32` reloads to 32; a level-64 shard clamped to 32 is refused (600 FE and the shard stay); SELFTEST_S20 EXIT:1. Supersedes the 0.2.29 row `not proven` (that reading was the newest-first chat read) |
| `machine_infuser` config file (`[infuser]` four keys) | **tested** - AK, same run, unchanged |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - the 0.2.29 gate stands |
| `machine_infuser` block + BE + menu/tooltip, admission | **tested** - A-AJ same run, unchanged exact |
| `filter_module` family and GUI, `crafting_card`, `smartwrench`, carried recipes | **tested** - M-AI same run, unchanged exact |
| `information_screen` dynamic readout | `blocked(no-neighbour-energy-read)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |

### Changelog 0.2.30

The config reload is proven at Horizon 7ec3f5b: a config file edited on disk
(or written through the mod's own checked config service) reloads live - the
pin's once-a-second poll hands the changed text back to `config_reloading` -
so `/rftoolsbase config` reads the new `maxInfuse` and the Machine Infuser
refuses a shard at the new cap. The 0.2.29 reading of "an external edit does
not reload" was the harness reading the oldest chat line (`ctl messages` is
newest first); with the fixed read the external edit reloads as well. The new
`/rftoolsbase config set <key> <value>` harness control writes through the
host's own `ConfigFiles` service, with pure `config_text`/`config_set` rules
and 3 new tests (85 total). Version 0.2.30.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

**No workable row of the machine family is left open at this pin.** The rows
still standing are `blocked(capability-reconfigure)` (the energy declaration
from the loaded config; the 0.2.29 gate proved there is no post-registration
replacement surface), `blocked(no-neighbour-energy-read)`,
`blocked(no-smartwrench-selector-block)`, `blocked(no-open-book-handle)` and
the beacon/lectern/jukebox capture shapes. Re-measure all of them at the next
pin before other work; if none unblocks, the next slice is whatever the owner
queues from `## Deviations and gaps (slice 1)` - do not invent one.

## Standing-row re-measure at the pin (2026-12-18, 0.2.30 unchanged, GH-primary)

Scoped goal was the notes-tail `## Next slice` verbatim (re-measure every standing
row at the pin before other work), quoted in the gate log. Gate first (evidence
`ports/_shared/evidence/rftoolsbase/remeasure-7ec3f5b/gate.log`, logged before any
judgement): `licence-gate.py` exit 0 (`rftoolsbase: MIT  status=ported ->
dispatchable`), `dispatch-gate.py` exit 0 (`licence -> MIT: ok` / `registry ->
OURS on main (status=ported): publish an Update, never an Add`). Manifest
re-measured: version 0.2.30, `[native] horizon
7ec3f5b46c2cd06bff377e8080bffef3e7edff19`, mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0` -> already at the pin, **no recut**.
Delivered package 102,548 B, SHA-256
`5f39186b2d2ab1bf113dfa23e8d3802b58a61c371fab87066f965ca99f035229` (the dispatch
brief's numbers). Registry state (checked before any PR action): main's
`mods/rftoolsbase.toml` head is **0.2.30** (`#2707 Update rftoolsbase 0.2.30
state=MERGED mergedAt=2026-12-17T18:23:33Z`, head `submit/rftoolsbase-0.2.28`),
no open `submit/rftoolsbase-*` PR -> a product change would be **0.2.31**.
Resume check: the standing hosted run **50015993274** (conclusion success, head
`f9d7a8d`, branch `test/github-actions-rftoolsbase`) is green on the 0.2.30 bytes
- nothing was adopted or redone.

### Row by row at 7ec3f5b

| Recorded row | Measurement (gate log) | Result |
|---|---|---|
| `blocked(capability-reconfigure)` - the energy declaration from the loaded config | `DefaultCapabilitiesRegistrar::block_energy(&mut self, block, ModEnergyBuffer)` is a registration-time `()` write (`default_capabilities.rs:40`); the only `Hooks` method carrying a `Registrar` is `register` (`mod_api_generated.rs:2168`); a second declaration cannot replace the first (`first_enabled` takes the first enabled, `:109`); `Parts` fields are private and `install_resolved_parts` is an engine boundary (`parts/shared.rs:57`, `:469`); **0 of 854** hooks carry "energy" in their id; the declaration runs in Registration, the config in Config (`world/phase.rs:29-43`) | **stands** (unchanged from the 0.2.29 gate) |
| `blocked(no-neighbour-energy-read)` - the information screen's dynamic readout | `LevelRef::capability(host, key, pos, side) -> Option<Capability<T>>` is in **both** pins' surfaces (`handle:LevelRef::capability`) and reads the handler of the block at **any** position (`item/capability.rs:184-191`); `ENERGY: CapabilityKey<dyn EnergyHandler>` reads amount/capacity (`item/energy_capability.rs:12-35`); the display half exists too: `block_entity_submit` (client, listen; vanilla's BER submit) with `BlockEntityDrawContext::text` (`hooks/block_entity_submit.rs:25`, `host/draw.rs:546`), and `ModBlockEntityView::set_client_update_fields` syncs the values to the client (`block/types.rs:130`) | **the recorded blocker no longer reproduces** - the read, the draw and the sync all exist at 7ec3f5b. The family is workable; no product change this slice (see Next slice) |
| `blocked(no-smartwrench-selector-block)` - select-mode associate/select-master | upstream's only `ISmartWrenchSelector` mention is `SmartWrenchItem.java`; no block of RFToolsBase implements it, and this port has no selector block either (its only machine is the infuser; the wrench's select mode carries `rftoolsbase:wrench_data` for a future one) | **stands** |
| `blocked(no-open-book-handle)` - the `manual` item | the surface's book entries are RecipeBook handles/`RecipeBooksRegistrar` only; `open_book` matches nothing in the API source; Patchouli stays unmapped | **stands** |
| beacon/lectern/jukebox capture shapes (filter module) | pin persistence (`block_entity_nbt.rs`): beacon `Levels`+effects `:691`, lectern `Book`+`Page` `:753-754`, jukebox `RecordItem` `:612`, `:617`, while the campfire control saves an item list `f.items(4, true)` `:767` - no `Items` list for the capture read to consume | **stand** |

### Coverage at this pin (0.2.30 unchanged)

Supersedes the 0.2.30 row `information_screen dynamic readout:
blocked(no-neighbour-energy-read) - re-grepped, stands`.

| Family | Coverage |
|---|---|
| `information_screen` dynamic readout (powercell/RF-FE display, wrench modes) | **not ported - unblocked at 7ec3f5b** (re-measured 2026-12-18: the energy read, the text draw and the client sync all exist; the read half was already in 11cd443's surface, so the original record was inaccurate). Workable; next slice |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-measured, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - re-measured, stands |
| `manual` | `blocked(no-open-book-handle)` - re-measured, stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:…)` - re-measured, stands |
| everything else (machine, filter, card, wrench, carried recipes) | **tested** - standing run 50015993274, unchanged |

### Upstream read for the readout (analysis only)

`McJtyMods/RFToolsBase` `1.21_neo` at `4f7e15e64c7eb05365895773aa8f20f78ec4ac15`:
`InformationScreenBlock.java` (horizontal facing; the click passes through to the
block behind; the wrench toggles the mode; no GUI), `InformationScreenTileEntity.java`
(every 10 ticks reads `getBlockPos().relative(orientation.getOpposite())`: an
`IInformationScreenInfo` provider first, else any energy block entity through
`DefaultPowerInformationScreenInfo`), `DefaultPowerInformationScreenInfo.java`
(reads `Capabilities.EnergyStorage.BLOCK` at the neighbour, `{energy, maxenergy}`,
two modes: power text and graphical bar). The clone was deleted after this record;
no Java was copied or decompiled.

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.30, package 102,548 B `5f39186b…`, no rebuild
and no new hosted run (the standing run 50015993274 is cited). The re-measure found
one recorded blocker that does not reproduce at the pin - the information screen's
`no-neighbour-energy-read` - so its family becomes the next slice with a concrete
assertion; every other standing row re-measured as blocked with the exact symbols
above.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: the pin is unchanged at 7ec3f5b and the delivered 0.2.30 bytes are unchanged, so a frame from a new e2e is unavailable - no run exists to take it in; the standing run's visual evidence was already handled and its PNGs deleted per protocol), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50015993274, no new dispatch on the unchanged 0.2.30 bytes); single backend: no other backend tried

### Next slice

**The information screen dynamic readout** - the row that no longer reproduces as
blocked. It fits the same `machines` tier: a block entity on the carried
`rftoolsbase:information_screen`, one server tick that reads the facing-side
neighbour's `ENERGY` capability through `LevelRef::capability` (amount/capacity into
`set_client_update_fields`), and one `block_entity_submit` client draw with
`draw.text`; the wrench toggles the text/graphical mode. The in-game assertion that
would prove it: place `rftoolsbase:information_screen` against the
`rftoolsbase:machine_infuser` at [202, 101, 0] holding 600 FE and read the screen's
parsed line back through a harness control (e.g. `/rftoolsbase screen <pos> <nonce>`
printing `energy=600 capacity=60000 mode=power`, from the synced block entity data,
not from the screen's own state), with the same screen against a plain stone block
reading `energy=none` as the differential, and `SELFTEST` inverting the 600. An
offscreen screenshot read-open corroborates the drawn text.



## Information screen dynamic readout (2026-12-19, 0.2.31, GH-primary)

### Gate (first, logged in `ports/_shared/evidence/rftoolsbase/infoscreen-gate/gate.log`)

The notes-tail `## Next slice` was this row (quoted in the gate log); the
2026-12-18 re-measure had found `blocked(no-neighbour-energy-read)` no longer
reproducing at 7ec3f5b, and the pin has not moved.

- `licence-gate.py rftoolsbase` -> exit 0: `rftoolsbase: MIT  status=ported -> dispatchable`.
- `dispatch-gate.py rftoolsbase` -> exit 0: `licence -> MIT: ok` + `registry -> OURS on main (status=ported): publish an Update, never an Add`.
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected continuation-slice answer, not a refusal.
- Manifest re-measured: 0.2.30, `[native] horizon 7ec3f5b...`, mixins `e59da909...` -> already at the pin, no recut; the version moves to 0.2.31 only for this slice's product.
- Delivered package was 102,548 B, `5f39186b...` (0.2.30).
- Registry state (checked before any PR action): main's `mods/rftoolsbase.toml` head is **0.2.30**; no open `submit/rftoolsbase-*` PR -> **0.2.31** is unused.
- Pin-surface census (`ports/_shared/sdk/7ec3f5b/surface.json`): `handle:LevelRef::capability`, `ENERGY` (`CapabilityKey<dyn EnergyHandler>`), `handle:ModBlockEntityView::set_client_update_fields`, `method:prelude::BlockEntitiesServerHost::block_entity_sync`, `hook:block_entity_submit` (with its `state`/`entity`/`draw` arguments), `hook:block_entity_tick`, `hook:block_entity_ticks`, `BlockEntityDrawContext` (pose `push/pop/translate/rotate_about/scale`, `quad`, `text`, `text_width`) - all present.
- Jar census (the exact pack jar, sha256 `5195ba53...dd4b00`): the information screen family - blockstate with four horizontal facings, block/item models, texture, loot table, recipe, recipe advancement, Patchouli entry, and the Java `InformationScreenBlock`/`InformationScreenTileEntity`/`DefaultPowerInformationScreenInfo`/renderer/network classes.
- Upstream read (analysis only, recorded at the 2026-12-18 re-measure): the tile entity reads `getBlockPos().relative(orientation.getOpposite())`, an `IInformationScreenInfo` provider first and else any energy block entity; `DefaultPowerInformationScreenInfo` reads `Capabilities.EnergyStorage.BLOCK` as `{energy, maxenergy}`, and the renderer draws the power text or a bar. This port's provider route is the SDK's own `ENERGY` capability.

### What landed (0.2.31)

- `ScreenPart`, a `BlockEntityPart` on a second block entity type
  (`rftoolsbase:information_screen`) bound to the carried block.
- The server tick (`block_entity_tick`): the facing is read from the block
  state at the ticking position, the neighbour is `pos.relative(facing.getOpposite())`,
  its `ENERGY` handler is asked through `LevelRef::capability(..., Some(face))`,
  and `powered`/`energy`/`capacity` are kept in the saved compound. The same
  values go into `set_client_update_fields`, and `block_entity_sync(pos)` runs
  only when they changed (an idle screen writes nothing and answers `Unchanged`).
- `block_entity_update_tag`: the readout keys (and `mode`) are what a client
  merges on a chunk send or a wrench sync.
- `block_entity_submit`: the power text (`600/60000 FE`, or `No power`) or the
  bar + its percentage, laid on the panel's face for all four facings
  (`screen_anchor`), full bright with a black outline.
- The Smart Wrench's click on the screen toggles the mode (`power` <-> `graph`)
  in the saved data and syncs it (upstream `InformationScreenBlock`). It runs
  in `right_click_block`, not the item's first-use hook: a swallowed click
  returns from `use_hand` before `item_use_first` (measured, see below).
- `/rftoolsbase screen <pos:block_pos> [nonce:word]`: the eighth harness
  control (level 0, the `info` reach rule), printing the synced compound:
  `Information Screen at [x, y, z]: energy=... capacity=... mode=... t=... [nonce=...]`.
- Runtime: `ScreenMode` (`name`/`toggled`/`from_name`), `ScreenPower`
  (`new`), `screen_neighbour`, `screen_anchor`, `screen_power_text`,
  `screen_bar_fraction`, `screen_line`; **6 new tests** (77 -> 83 runtime,
  91 total with the 8 glue tests).
- Version 0.2.31 in `horizon-mod.toml` and `Cargo.toml`.

### Harness facts measured this slice (phase AM)

- The screen places facing west from a player standing west of the cell; the
  facing property is `rftoolsbase:information_screen[facing=west]`.
- With the machine_infuser at [202,101,4] holding 600 FE, `/rftoolsbase screen 201 101 4`
  reads `energy=600 capacity=60000 mode=power` - the neighbour's energy through
  `LevelRef::capability(&ENERGY)` (amount 600, capacity 60,000), from the
  block entity's synced compound.
- **A swallowed wrench click never reaches `on_item_use_first`.** `use_hand`
  returns on the cancelled `right_click_block` answer, so the first
  implementation (the toggle in the item hook) toggled nothing (run
  50445120413: mode stayed power). The toggle now runs in the
  `right_click_block` server branch; one click reads `mode=graph`, the next
  `mode=power`.
- **A mob in the target cell blocks a placement** (the known End flake:
  `the block did not change (blocked by an entity, or the item cannot be
  placed)` at AL in run 50440873065). `place_machine`/`place_screen` now clear
  entities around the target and retry once.
- **`ctl look-at-block` at a face behind a placed block exits 1** (the ray is
  occluded): the AM screenshots aim at the floor block in front of the screen
  instead (run 50451869547 failed at the first aim).
- Against a plain stone neighbour the same screen reads
  `energy=none capacity=none` (the differential), and the generic
  `SELFTEST=1` now selects `SELFTEST_S21`, which inverts the 600 assertion and
  fails with the marker (`EXIT:1`).

### Ladder (hosted, pin `7ec3f5b`; `gh-slice.sh` on `test/github-actions-rftoolsbase`)

The dispatch routing kept refusing or failing (admission: queue backlog, then a
stalled-run circuit; one `backend=groundbox` decision died at `gh workflow
run`), so the push-triggered GitHub-hosted run of the same sha was the run
watched each time (recorded in the gate log; the groundbox attempt created no
run).

| Attempt | Run | Result |
|---|---|---|
| fmt red | 50436334436 | ladder `EXIT:1` (rustfmt diff in the new runtime tests); e2e skipped |
| TDD red | 50436748963 | fmt `EXIT:0`; unit **`EXIT:101`** (`E0422 ScreenPower`, `E0425 screen_neighbour`, `E0433 ScreenMode`, `screen_line`/`screen_power_text`/`screen_bar_fraction` missing); e2e skipped |
| fmt red | 50437775844 | ladder `EXIT:1` (rustfmt diffs in lib.rs: import list, `draw.quad`, `screen_line`) |
| fmt red | 50439345594 | ladder `EXIT:1` (rustfmt diff: `ScreenPower::new` call split) |
| e2e red | 50440873065 | ladder **success**, package built; e2e `FAIL` at AL's placement (mob in the cell); SELFTEST leg not reached |
| e2e red | 50445120413 | ladder success; e2e `FAIL` at AM (the wrench toggle never ran from the item hook) |
| e2e red | 50451869547 | ladder success; e2e `FAIL` at AM (the occluded `look-at-block` exited 1) |
| **final** | **50454640008** | ladder green (fmt `EXIT:0`, **91 passed**, clippy 0); package x2 byte-identical **109,372 B** `750696ea...` `CHECK_EXIT:0` `FITS_EXIT:0`; e2e A-AM **`PASS` `EXIT:0`**; inverted `SELFTEST_S21` **`FAIL`** with the marker **`EXIT:1`** |

### In-game transcript (mirrored `e2e-human.log`, phase AM)

```
== AM: the information screen reads the facing machine's energy ==
  screen placed at [201, 101, 4]: rftoolsbase:information_screen[facing=west]
  Information Screen at [201, 101, 4]: energy=600 capacity=60000 mode=power t=621 nonce=1
  parsed: energy=600 capacity=60000 mode=power
  wrench click reply: {"block":{"block":"rftoolsbase:information_screen",...,"state":"rftoolsbase:information_screen[facing=west]"},"block_before":"rftoolsbase:information_screen[facing=west]",...}
  Information Screen at [201, 101, 4]: energy=600 capacity=60000 mode=graph t=684 nonce=2
  Information Screen at [201, 101, 4]: energy=600 capacity=60000 mode=power t=735 nonce=3
  Information Screen at [201, 101, 4]: energy=none capacity=none mode=power t=757 nonce=4
PASS (AM): the screen facing the 600 FE infuser reads energy=600 capacity=60000 mode=power from its synced block entity data; a wrench click toggles it to graph and back; against plain stone it reads energy=none
```

SELFTEST (final run, `SELFTEST_S21` via the generic `SELFTEST=1`):
`FAIL: SELFTEST: the screen read energy=600 capacity=60000 mode=power from the
facing machine, so the assertion is alive (observed Information Screen at
[201, 101, 4]: energy=600 capacity=60000 mode=power t=644 nonce=1) (selftest,
must fail)` + `EXIT:1`.

### Coverage at this pin (0.2.31)

| Family | Coverage |
|---|---|
| `information_screen` dynamic readout (neighbour energy, text/bar modes, wrench toggle) | **tested** - AM: the screen facing the 600 FE infuser reads `energy=600 capacity=60000 mode=power` from its synced block entity data, the wrench toggles `graph` and back, plain stone reads `energy=none`; SELFTEST_S21 inverts the 600. Supersedes the row `not ported - unblocked at 7ec3f5b` |
| `information_screen` block/item placement, recipe, loot | **tested** - K, same run, unchanged |
| `information_screen` provider route (`IInformationScreenInfo` from another mod) | **blocked(no-cross-mod-api)**: each port is its own crate with no shared symbol table (ARCHITECTURE.md §3); the SDK `ENERGY` cap is the generic route this port reads |
| `information_screen` monitor-log GUI (the jar's two packets) | **blocked(no-client-text-readout)**: the list is drawn text in a screen and `ctl screen` reads no drawn text (the rftoolsutility `redstone_information` ruling) |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-measured 2026-12-18, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, carried recipes) | **tested** - same final run, A-AL unchanged |

### Changelog 0.2.31

The information screen is now a working machine display: its block entity
reads the facing-side neighbour's energy every server tick (through the SDK's
`ENERGY` capability), keeps the amount, capacity and presence in its synced
data, draws the power text or the graphical bar with its percentage in
`block_entity_submit`, and the Smart Wrench toggles the two modes. The new
`/rftoolsbase screen <pos> [nonce]` harness control reads the same synced
compound, and the AM in-game phase proves 600/60000 from the 600 FE infuser,
the graph/power toggle, the stone differential and its SELFTEST inversion. 6
new runtime tests (91 total). Version 0.2.31.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 2 frame(s), sha256 b647a2b0c6556c57ed55a869d18ab64d6fc7b871bdd903818c8b20fa13317275, 57d6ae186b2a309d7bc30eedd4525dc6dac39d1359cd335c4299d7430362491f, verdict recorded (the drawn power text and graph percentage match their parsed modes; the bar's extent not claimed), PNGs deleted

CI: backend=github (the push-triggered GitHub-hosted run 50454640008 on ubuntu-24.04 is the slice run; the routed dispatch was refused or failed and created no run); single backend: no other backend tried

### Next slice

**The screen's remaining upstream half**, gated first: (1) the click passing
through to the block behind (upstream `InformationScreenBlock` forwards the
use) - in game: a lever at [200,101,4] behind a screen at [201,101,4], a
right-click on the screen, `ctl block 200 101 4` reads `lever[powered=true]`,
with the same click on a screen against stone as the no-effect control;
(2) the `IInformationScreenInfo` provider route - needs a cross-mod capability
key, so gate it as `blocked(no-cross-mod-api)` unless the pin grows one; (3)
the monitor-log GUI - gate it as `blocked(no-client-text-readout)` unless a
parsed client text readback exists. If none is expressible, the slice is the
gate evidence and the next job is the owner's queued row, not an invented one.

## Information screen click-through (2026-12-19, 0.2.32, GH-primary)

### Gate (first, logged in `ports/_shared/evidence/rftoolsbase/clickthrough-gate/gate.log`)

The notes-tail `## Next slice` was this row (quoted in the gate log).

- `licence-gate.py rftoolsbase` -> exit 0: `rftoolsbase: MIT  status=ported -> dispatchable`.
- `dispatch-gate.py rftoolsbase` -> exit 0: `licence -> MIT: ok` + `registry -> OURS on main (status=ported): publish an Update, never an Add`.
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected continuation-slice answer.
- Manifest at dispatch: 0.2.31, `[native] horizon 7ec3f5b46c2cd06bff377e8080bffef3e7edff19`, mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0` -> already at the pin, no recut; the version moves to 0.2.32 only for this slice's product.
- Delivered package was 109,372 B, `750696ea178c24794b9f1cbfa23d5ab98e6bc5f170bcf03b64491300048e2425` (0.2.31); registry main head 0.2.31 (`kind = "native-mod"`); no open `submit/rftoolsbase-*` PR -> 0.2.32 is unused.
- Pin-surface census (`ports/_shared/sdk/7ec3f5b/surface.json`, hash `04ed08b9683da208abe5d084cd486403`): `hook:use_without_item`, `hook:use_item_on`, `hook:use_item_on_block`, `hook:right_click_block`, `method:prelude::PlayersServerHost::fake_player`, `handle:PlayerRef::perform_action_scoped`, `handle:PlayerActionSetup::new`, `handle:BlockHit::new`, `handle:Registrar::block_part` - all present.
- Upstream read (analysis only, the clone at the exact 6.0.11 commit `4f7e15e6`): `InformationScreenBlock.useWithoutItem` runs `super.useWithoutItem`, and when that is not `SUCCESS` re-points the hit at `pos.relative(orientation.getOpposite())` and returns `world.getBlockState(offset).useWithoutItem(world, player, result)`.

### What landed (0.2.32)

- `ScreenClickPart`, a `BlockPart` on the carried `rftoolsbase:information_screen`
  (`r.block_part`), whose `use_without_item` queues the click for the block behind
  the screen's face.
- `information_tick` drains it: `ServerHost::fake_player` +
  `PlayerRef::perform_action_scoped` with `PlayerAction::UseOn`, the player's exact
  held stack (None for an empty hand) and an actor view beside the clicked face.
  When the only effect was a menu (which a connectionless actor cannot open), the
  behind block's own menu is opened for the player with `PlayerRef::open_menu`.
- Why a tick and not the click: measured (probe runs below) that `fake_player`
  refuses inside the player's own click turn - `in_place=true`,
  `max_players=Some(8)`, the player real, yet both the port's UUID and a second one
  answer `None`, and the pin's own `LevelRef::use_item_on_block` answers `Ok(Fail)`
  for the same reason. A block entity tick has no swapped-in guest turn, which is
  the context machines run `perform_action_scoped` in.
- `runtime::ScreenForward` / `screen_forward` (the target, the face, the hit point
  on the target's face and the actor's eye/yaw/pitch) and `runtime::ForwardedUse` /
  `ends_click`; **2 new tests** (83 -> 85 runtime, 93 total with the 8 glue tests).
- Version 0.2.32 in `horizon-mod.toml` and `Cargo.toml`.

### Harness facts measured this slice (phase AN)

- A screen facing east at [201,101,12] sits in front of the lever at [200,101,12];
  the player stands east at [203.5,101,12.5] and clicks with an empty hand.
- One tick later the queued click toggles the lever: `powered=false` ->
  `powered=true`; a direct click on the lever toggles it back; with stone behind
  the same click changes nothing.
- A chest behind the screen opens its menu for the player: the actor's use ends
  `EffectBlocked`, and the tick's `open_menu` opens the chest's own menu.
- The click forward runs one tick later than upstream's synchronous return, and a
  behind block that passes does not fall through to the item on the screen (the
  click was already answered). A forwarded use's item transformations are not
  written back to the player's hand. Recorded deviations of the pin's actor API.

### Ladder (hosted, pin `7ec3f5b`; `gh-slice.sh` on `test/github-actions-rftoolsbase`)

| Attempt | Run | Result |
|---|---|---|
| TDD red | 50462209166 | fmt `EXIT:0`; unit **91 passed; 2 failed** (exactly `a_screens_click_is_acted_on_at_the_block_behind_it`, `a_forwarded_click_ends_the_outer_one_unless_it_passed`), `EXIT:101`; e2e skipped by `needs: ladder` |
| probe | 50469116565 | ladder green; e2e `FAIL` at AN with `RFB-P4 forward ScreenForward {…}`, `RFB-P5 no fake` - the click-turn refusal |
| probe | 50476781594 | ladder green; e2e `FAIL` at AN with `RFB-P5a in_place=true max_players=Some(8) is_fake=Some(false)`, `RFB-P5b level use Ok(Fail)`, `RFB-P5c alt fake=false`, `RFB-P5d own fake=false` - the refusal is not the UUID, name or level (probe removed before the final run) |
| **final** | **50481710856** | fmt `EXIT:0`; **93 passed**, 0 failed; clippy **0 warnings**; package x2 byte-identical **113,241 B** `c0cace3a...`, `CHECK_EXIT:0`, `FITS_EXIT:0`; e2e A-AN **`PASS` `EXIT:0`**; inverted `SELFTEST_S22` **`FAIL`** with the marker **`EXIT:1`** |

The final run was the push-triggered GitHub-hosted run (the routed dispatch was refused:
GitHub admission on queue backlog, Groundbox on capacity/backlog, Sengi credits
exhausted, Circle's project probe 403).

### In-game transcript (mirrored `e2e-human.log`, phase AN)

```
== AN: the screen's click passes to the block behind it ==
  lever before: minecraft:lever[face=floor,facing=north,powered=false]
  click reply: {"block":{"block":"rftoolsbase:information_screen","loaded":true,"pos":[201,101,12],"state":"rftoolsbase:information_screen[facing=east]"},"block_before":"rftoolsbase:information_screen[facing=east]",
  lever after: minecraft:lever[face=floor,facing=north,powered=true]
  direct click reply: {"block":{"block":"minecraft:lever","loaded":true,"pos":[200,101,12],"state":"minecraft:lever[face=floor,facing=north,powered=false]"},"block_before":"minecraft
  lever after a direct click: minecraft:lever[face=floor,facing=north,powered=false]
  behind the screen after the control click: minecraft:stone
  the chest behind the screen opened its menu for the player
PASS (AN): an empty-hand click on the information screen toggles the lever behind it (powered=false -> true), a direct click toggles it back, a chest behind it opens its menu for the player, and the same click against a stone neighbour changes nothing and opens nothing
```

SELFTEST (final run, `SELFTEST_S22` via the generic `SELFTEST=1`):
`FAIL: SELFTEST: the click on the screen toggled the lever behind it, so the
assertion is alive (observed minecraft:lever[face=floor,facing=north,powered=true])
(selftest, must fail)` + `EXIT:1`.

### Coverage at this pin (0.2.32)

| Family | Coverage |
|---|---|
| `information_screen` click-through to the block behind (lever toggle, chest menu, stone control) | **tested** - AN: an empty-hand click on the screen toggles the lever behind it (`powered=false` -> `true`), a direct lever click toggles it back, a chest behind a screen opens its menu for the player, and against stone nothing changes and no menu opens; `SELFTEST_S22` inverts the lever assertion |
| `information_screen` provider route (`IInformationScreenInfo` from another mod) | **blocked(no-cross-mod-api)** - re-measured at 7ec3f5b: the SDK's capability list is the fixed built-in set, and `CapabilityKey::new` is documented "A mod's own capability, answered only by the parts registered for it" - a key is typed in one mod crate, so no cross-mod provider key exists; the SDK `ENERGY` cap is the generic route this port reads |
| `information_screen` monitor-log GUI (the jar's two packets) | **blocked(no-client-text-readout)** - re-measured at 7ec3f5b: the screen hooks are draw/cancel/input (`hook:screen_draw` is a listen: draw only) and no handle returns text a screen drew, so no parsed client text readback exists (the rftoolsutility `redstone_information` ruling) |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, carried recipes) | **tested** - same final run, A-AM unchanged |

### Changelog 0.2.32

The information screen now passes a click on it to the block behind its face:
a queued click runs on the screen's next server tick through a fake actor
holding the player's exact stack, and a menu the actor cannot open is opened
for the player instead. The AN in-game phase proves a lever toggling behind a
screen (and back by a direct click), a chest behind a screen opening its menu,
and a stone neighbour as the no-effect control, with `SELFTEST_S22` inverting
the lever assertion. 2 new runtime tests (93 total). Version 0.2.32.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 3 frame(s), sha256 b273ca5ddcf4d421fa9103398cdc7ab707109957c1f9fb5a9529feebf1b8272c, 6c792a9358aff6729e2646c4235fde7ce02eba68053153a049aadde506f934f4, 46a287f46d13473120ce4f1f6b0a83256a2dee4384b810abddb23606ce30b542, verdict recorded (power frame draws the gold 600/60000 FE matching the parsed power mode; graph frame draws the bar with 1%, the parsed graph mode's fraction; the lever frame shows the lever at the asserted cell in front of the screen - the powered state itself is the parsed ctl block assertion, not claimed from pixels), PNGs deleted

CI: backend=github (the push-triggered GitHub-hosted run 50481710856 on ubuntu-24.04 is the slice run; no routed dispatch ran: GitHub admission refused on queue backlog, Groundbox on capacity/backlog, Sengi credits exhausted, Circle project probe 403); single backend: no other backend tried

### Next slice

No unblocked family remains in this port: the screen's provider route and
monitor-log GUI are both re-measured blocked above, and every other standing
row is blocked or not ported. The next job is the owner's queued row. If one
must be named, the nearest is the monitor-log GUI re-gated at the next pin: it
needs a parsed client text readback (a `ctl`/handle that returns the lines a
screen drew), and the in-game assertion would be opening the monitor screen
with a logged entry and reading its drawn line back parsed, not just its
widgets.

## Top-up gate: monitor-log GUI re-gated at the pin (2026-12-21, 0.2.32 unchanged, GH-primary)

Scoped goal was this file's tail `## Next slice` (the monitor-log GUI re-gated).
Gate first, before any judgement, and every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate/gate.log`:

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok` / `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- Registry state (checked before any action): main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`), no open `submit/rftoolsbase-*` PR -> the next product version would be
  **0.2.33**, unused. This slice never publishes or opens a PR.
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; delivered `rftoolsbase.hmod`
  **113,241 B**, SHA-256 `c0cace3a5b495f2bb3691e15aa319b6c609868a45ce5e6d03761d15658e8bd13`;
  pin `7ec3f5b…` / mixins `e59da909…` already declared -> no recut.
- Standing hosted run **50481710856** (`test/github-actions-rftoolsbase`, head `c17ca532`,
  ladder + e2e both success): 93 tests passed, package x2 byte-identical to the delivered
  bytes (`package-manifest.txt`: `BUILD_CMP=identical`, `CHECK_EXIT=0`, `FITS_EXIT=0`),
  e2e `PASS` + `EXIT:0`, inverted SELFTEST `EXIT:1`, shots manifest
  `shots-50481710856/shots-manifest.txt`. Nothing was re-run: the bytes are unchanged.

### The re-measure: no parsed client text readback at 7ec3f5b

Surface census (`ports/_shared/sdk/7ec3f5b/surface.json`, hash `04ed08b9683da208abe5d084cd486403`):

- The pin has **39 screen hooks** (listen 14, replace 5, cancel 16, collect 4). `hook:screen_draw`
  is a **listen** hook whose only outputs are draws (`draw: &'a mut dyn DrawContext`).
  `hook:screen_render_post` hands `screen: &ScreenView`, and `ScreenView` carries exactly
  `id, menu, title, rect, slots, mouse, partial_tick` - no text it drew.
- `trait:DrawContext` has **37 methods, all draw sinks** (text, quad, sprite, fill, ...); none
  returns what was drawn.
- Every `Vec<String>` / `Vec<(text::Text, u32)>` in the hook surface is a **`&mut` in-parameter a
  mod pushes lines into** (tooltip collectors, chat suggestions, debug-entry lines, sign lines,
  ...); none returns drawn lines. The only screen-adjacent text reads are a text field's own value
  (`client::widgets::TextField::value`) and rendering a `text::Text` the caller already holds
  (`text::Text::plain`) - neither is the lines a screen drew.
- The `ctl` side reads `screen` ("the open screen or title menu, its buttons and its slots") and
  `ui` ("every widget ... id, kind, label, bounds, value") - widgets, not drawn text.

**Verdict: `blocked(no-client-text-readout)` stands.**

### The jar's two packets, read from upstream (analysis only)

Jar census: `modules/informationscreen/network/PacketGetMonitorLog.class` and
`PacketMonitorLogReady.class` (jar SHA-256 `5195ba53…dd4b00`, the licence evidence). Upstream
`McJtyMods/RFToolsBase` at `4f7e15e6` (`1.21-6.0.11`), read shallow and deleted after:

- `InformationScreenRenderer.java:27` sends `PacketGetMonitorLog` every 250 ms;
- `PacketGetMonitorLog.java:44-45` answers `PacketMonitorLogReady(pos, h.getInfo(mode))` from the
  neighbour provider's `TypedMap`;
- `DefaultPowerInformationScreenInfo.java:21-22,40-53` fills `energy`/`maxenergy` from
  `Capabilities.EnergyStorage.BLOCK` and renders the power text or the graphical bar in the
  world.

So the pair is the information screen's client-data sync, not a separate GUI. The port carries
the same behaviour on the pin's own route: the server tick reads the neighbour `ENERGY` capability
and syncs the readout keys (`set_client_update_fields` + `block_entity_sync`, `src/lib.rs:1564`,
`:1608-1609`), `block_entity_update_tag` (:311) is the client merge, `block_entity_submit` draws
the text/bar, `/rftoolsbase screen` parses the synced compound, and phase AM proved
`energy=600 capacity=60000 mode=power` against the 600 FE infuser with a stone differential. The
data half is tested; only the drawn lines have no parsed readback (their content is the synced
data AM asserts; their rendering is screenshot-only, and AM read 2 frames).

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hooks carry "energy" in their id; the energy declaration is a registration-time `()` write (`DefaultCapabilitiesRegistrar::block_energy`), and `ModPhase` runs Registration before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it" | stands |
| `blocked(no-smartwrench-selector-block)` | 0 ids carry `ISmartWrenchSelector`/`selectBlock` | stands |
| `blocked(no-open-book-handle)` | 0 ids carry `open_book`/`openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs`: beacon `Levels` + effects, lectern `Book` + `Page`, jukebox `RecordItem`, campfire an item list | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the 0.2.32 `information_screen monitor-log GUI` row.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-21: the screen hooks are draw/cancel/input, `ScreenView` carries no text, `DrawContext` is a draw sink, no handle returns the lines a screen drew, and `ctl screen`/`ui` read widgets only. The data half (neighbour energy -> synced readout -> drawn text/bar) is carried by the sync route and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:…)` - stands |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a…`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The re-gate measured no parsed client text
readback at 7ec3f5b, so the monitor-log GUI row stays `blocked(no-client-text-readout)`; the
upstream read shows the jar's two packets are the information screen's client-data sync, whose
data half this port already carries and AM proves.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so no new in-game leg ran and no frame exists to take; the standing run's frames were already read and deleted per protocol), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** The standing rows were re-measured at
`7ec3f5b` in this gate: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin
grows a `ctl`/handle that returns the lines a screen drew, the provider route is
`blocked(no-cross-mod-api)`, and `capability-reconfigure`, `no-smartwrench-selector-block`,
`no-open-book-handle` and the beacon/lectern/jukebox shapes stand. If one must be named, the
nearest is the **monitor-log GUI**: its in-game assertion, once the readback exists, is placing
the `rftoolsbase:information_screen` against the 600 FE `rftoolsbase:machine_infuser`, opening
its monitor screen with a logged entry and reading the drawn line back parsed
(`energy=600 capacity=60000 mode=power`), with the same screen against plain stone as the
no-entry control (the line reads no power) and `SELFTEST` inverting the 600. Re-gate all rows at
the next pin; until then the next job is the owner's queued row - do not invent one.

## Top-up re-gate at the pin, second pass (2026-12-22, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up, re-run at the unchanged pin: no unblocked family remains,
so the standing rows are re-measured rather than re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-22/gate.log` (reproducible with its
`gate.sh` + `regate.py`).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`); **no open `submit/rftoolsbase-*` PR**; the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32, pin `7ec3f5b...` / mixins `e59da909...` already declared -> no recut; delivered
  `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`, the same bytes the registry's 0.2.32
  record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed since. 854 hooks / 244 traits / 2,031 handles / 70 functions.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`) re-verified as success via `gh run view`; its mirror
  (`run-50481710856/verdict.txt`) deployed exactly the delivered bytes
  (`PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`). No new run was dispatched: the bytes are
  unchanged and this slice changes no product.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick` - no field
  holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**. (Refines the
  earlier one-line summary "all draw sinks"; the verdict is unchanged.)
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration and the `ModPhase` order is `Packages, Registration, Setup, Config, World` (`phase.rs:29-39`), so Registration runs before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire 4-item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the 2026-12-21 top-up's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-22: no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The second re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no new in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the pin, third pass (2026-12-22, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up and its 2026-12-22 second pass, re-run at the unchanged pin
(a respawn re-gate): no unblocked family remains, so the standing rows are re-measured rather than
re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-22-pass3/gate.log` (reproducible with its
`gate.sh` + `regate.py`).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`, sha256 `c0cace3a...`); **no open `submit/rftoolsbase-*`
  PR** (`gh pr list --state open --search rftoolsbase` -> `[]`); the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; pin `7ec3f5b...` / mixins `e59da909...`
  already declared -> no recut; delivered `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`,
  the same bytes the registry's 0.2.32 record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`, file sha256 `1bb50067...`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed. 854 hooks / 244 traits / 2,031 handles / 70 functions / 1,934 types.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`, workflow `test-pipeline`) re-verified as `conclusion: success` via `gh run view`;
  its mirror (`run-50481710856/verdict.txt`) reads `JOBS ladder=success e2e=success` and
  `PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`; `shots-50481710856/` holds only
  `shots-manifest.txt`. No new run was dispatched: the bytes are unchanged and this slice changes no
  product.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick`; 0 fields name
  text or drawn output - no field holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**.
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.
- The only monitor-adjacent candidates are the draw hooks `hook:hand_drawn`, `hook:world_drawn`,
  `hook:world_view_drawn` - draw outputs, not text readbacks.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration (`default_capabilities.rs:46`) and `ModPhase` runs `Packages, Registration, Setup, Config, World` (Registration before Config) | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire an item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the second pass's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-22 (third pass): no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The third re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included; no family unblocked.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the pin, fourth pass (2026-12-22, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up and its 2026-12-22 second and third passes, re-run at the
unchanged pin (a respawn re-gate): no unblocked family remains, so the standing rows are re-measured
rather than re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-22-pass4/gate.log` (reproducible with its
`gate.sh` + `regate.py`).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`, sha256 `c0cace3a...`); **no open `submit/rftoolsbase-*`
  PR** (`gh pr list --state open --search rftoolsbase` -> `[]`); the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; pin `7ec3f5b...` / mixins `e59da909...`
  already declared -> no recut; delivered `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`,
  the same bytes the registry's 0.2.32 record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`, file sha256 `1bb50067...`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed. 854 hooks / 244 traits / 2,031 handles / 70 functions / 1,934 types.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`, workflow `test-pipeline`) is still the newest run on the branch and re-verified
  as `conclusion: success` via `gh run view`; its mirror (`run-50481710856/verdict.txt`) reads
  `JOBS ladder=success e2e=success` and `PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`;
  `shots-50481710856/` holds only `shots-manifest.txt`. No new run was dispatched: the bytes are
  unchanged and this slice changes no product.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick`; 0 fields name
  text or drawn output - no field holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**.
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.
- The only monitor-adjacent candidates are the draw hooks `hook:hand_drawn`, `hook:world_drawn`,
  `hook:world_view_drawn` - draw outputs, not text readbacks.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration (`default_capabilities.rs:46`) and `ModPhase` runs `Packages, Registration, Setup, Config, World` (Registration before Config) | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire an item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the third pass's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-22 (fourth pass): no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The fourth re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included; no family unblocked.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the pin, fifth pass (2026-12-22, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up and its 2026-12-22 second, third and fourth passes,
re-run at the unchanged pin (a respawn re-gate): no unblocked family remains, so the standing rows
are re-measured rather than re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-22-pass5/gate.log` (reproducible with its
`gate.sh` + `regate.py`, the pass-4 scripts with only the pass name changed).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`); **no open `submit/rftoolsbase-*` PR**
  (`gh pr list --state open --search rftoolsbase` -> `[]`); the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; pin `7ec3f5b...` / mixins `e59da909...`
  already declared -> no recut; delivered `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`,
  the same bytes the registry's 0.2.32 record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`, file sha256 `1bb50067...`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed. 854 hooks / 244 traits / 2,031 handles / 70 functions / 1,934 types.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`, workflow `test-pipeline`) is still the newest run on the branch and re-verified
  as `conclusion: success` via `gh run view`; its mirror (`run-50481710856/verdict.txt`) reads
  `JOBS ladder=success e2e=success` and `PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`;
  `shots-50481710856/` holds only `shots-manifest.txt`. No new run was dispatched: the bytes are
  unchanged and this slice changes no product.
- Harness pre-edit check (owner's screenshot ruling): `tools/e2e.sh` already launches
  `--offscreen` (L405) and captures through `SHOT_DIR` (`ctl screenshot "$SHOT_DIR/<name>.png"`,
  L1274-1275 and later phases), so no harness edit was needed - and none was made.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick`; 0 fields name
  text or drawn output - no field holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**.
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.
- The only monitor-adjacent candidates are the draw hooks `hook:hand_drawn`, `hook:world_drawn`,
  `hook:world_view_drawn` - draw outputs, not text readbacks.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration (`default_capabilities.rs:46`) and `ModPhase` runs `Packages, Registration, Setup, Config, World` (`phase.rs:29-39`), so Registration runs before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire an item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the fourth pass's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-22 (fifth pass): no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The fifth re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included; no family unblocked.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the pin, sixth pass (2026-12-22, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up and its 2026-12-22 second to fifth passes, re-run at the
unchanged pin (a respawn re-gate): no unblocked family remains, so the standing rows are re-measured
rather than re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-22-pass6/gate.log` (reproducible with its
`gate.sh` + `regate.py`, the pass-5 scripts with only the pass name changed).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`); **no open `submit/rftoolsbase-*` PR**
  (`gh pr list --state open --search rftoolsbase` -> `[]`); the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; pin `7ec3f5b...` / mixins `e59da909...`
  already declared -> no recut; delivered `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`,
  the same bytes the registry's 0.2.32 record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`, file sha256 `1bb50067...`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed. 854 hooks / 244 traits / 2,031 handles / 70 functions / 1,934 types.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`, workflow `test-pipeline`) is still the newest run on the branch and re-verified
  as `conclusion: success` via `gh run view`; its mirror (`run-50481710856/verdict.txt`) reads
  `JOBS ladder=success e2e=success` and `PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`;
  `shots-50481710856/` holds only `shots-manifest.txt`. No new run was dispatched: the bytes are
  unchanged and this slice changes no product.
- Harness pre-edit check (owner's screenshot ruling): `tools/e2e.sh` already launches
  `--offscreen` (L405) and captures through `SHOT_DIR` (`ctl screenshot "$SHOT_DIR/<name>.png"`,
  L1274-1275 and later phases), so no harness edit was needed - and none was made.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick`; 0 fields name
  text or drawn output - no field holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**.
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.
- The only monitor-adjacent candidates are the draw hooks `hook:hand_drawn`, `hook:world_drawn`,
  `hook:world_view_drawn` - draw outputs, not text readbacks.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration (`default_capabilities.rs:46`) and `ModPhase` runs `Packages, Registration, Setup, Config, World` (`phase.rs:29-39`), so Registration runs before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire an item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the fifth pass's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-22 (sixth pass): no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The sixth re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included; no family unblocked.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the pin, seventh pass (2026-12-22, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up and its 2026-12-22 second to sixth passes, re-run at the
unchanged pin (a respawn re-gate): no unblocked family remains, so the standing rows are re-measured
rather than re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-22-pass7/gate.log` (reproducible with its
`gate.sh` + `regate.py`, the pass-6 scripts with only the pass name changed).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`); **no open `submit/rftoolsbase-*` PR**
  (`gh pr list --state open --search rftoolsbase` -> `[]`); the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; pin `7ec3f5b...` / mixins `e59da909...`
  already declared -> no recut; delivered `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`,
  the same bytes the registry's 0.2.32 record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`, file sha256 `1bb50067...`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed. 854 hooks / 244 traits / 2,031 handles / 70 functions / 1,934 types.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`, workflow `test-pipeline`) is still the newest run on the branch and re-verified
  as `conclusion: success` via `gh run view`; its mirror (`run-50481710856/verdict.txt`) reads
  `JOBS ladder=success e2e=success` and `PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`;
  `shots-50481710856/` holds only `shots-manifest.txt`. No new run was dispatched: the bytes are
  unchanged and this slice changes no product.
- Harness pre-edit check (owner's screenshot ruling): `tools/e2e.sh` already launches
  `--offscreen` (L405) and captures through `SHOT_DIR` (`ctl screenshot "$SHOT_DIR/<name>.png"`,
  L1274-1275 and later phases), so no harness edit was needed - and none was made.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick`; 0 fields name
  text or drawn output - no field holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**.
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.
- The only monitor-adjacent candidates are the draw hooks `hook:hand_drawn`, `hook:world_drawn`,
  `hook:world_view_drawn` - draw outputs, not text readbacks.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration (`default_capabilities.rs:46`) and `ModPhase` runs `Packages, Registration, Setup, Config, World` (`phase.rs:29-39`), so Registration runs before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire an item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the sixth pass's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-22 (seventh pass): no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The seventh re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included; no family unblocked.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the pin, eighth pass (2026-12-22, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up and its 2026-12-22 second to seventh passes, re-run at the
unchanged pin (a respawn re-gate): no unblocked family remains, so the standing rows are re-measured
rather than re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-22-pass8/gate.log` (reproducible with its
`gate.sh` + `regate.py`, the pass-7 scripts with only the pass name changed).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`); **no open `submit/rftoolsbase-*` PR**
  (`gh pr list --state open --search rftoolsbase` -> `[]`); the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; pin `7ec3f5b...` / mixins `e59da909...`
  already declared -> no recut; delivered `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`,
  the same bytes the registry's 0.2.32 record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`, file sha256 `1bb50067...`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed. 854 hooks / 244 traits / 2,031 handles / 70 functions / 1,934 types.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`, workflow `test-pipeline`) is still the newest run on the branch and re-verified
  as `conclusion: success` via `gh run view`; its mirror (`run-50481710856/verdict.txt`) reads
  `JOBS ladder=success e2e=success` and `PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`;
  `shots-50481710856/` holds only `shots-manifest.txt`. No new run was dispatched: the bytes are
  unchanged and this slice changes no product.
- Harness pre-edit check (owner's screenshot ruling): `tools/e2e.sh` already launches
  `--offscreen` (L405) and captures through `SHOT_DIR` (`ctl screenshot "$SHOT_DIR/<name>.png"`,
  L1274-1275 and later phases), so no harness edit was needed - and none was made.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick`; 0 fields name
  text or drawn output - no field holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**.
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.
- The only monitor-adjacent candidates are the draw hooks `hook:hand_drawn`, `hook:world_drawn`,
  `hook:world_view_drawn` - draw outputs, not text readbacks.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration (`default_capabilities.rs:46`) and `ModPhase` runs `Packages, Registration, Setup, Config, World` (`phase.rs:29-39`), so Registration runs before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire an item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the seventh pass's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-22 (eighth pass): no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The eighth re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included; no family unblocked.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the pin, ninth pass (2026-12-23, 0.2.32 unchanged, GH-primary)

The same re-gate as the 2026-12-21 top-up and its 2026-12-22 second to eighth passes, re-run at the
unchanged pin (a respawn re-gate): no unblocked family remains, so the standing rows are re-measured
rather than re-attempted. Every command with its output is in
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-23-pass9/gate.log` (reproducible with its
`gate.sh` + `regate.py`, the pass-8 scripts with only the pass name changed).

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`); **no open `submit/rftoolsbase-*` PR**
  (`gh pr list --state open --search rftoolsbase` -> `[]`); the next product version would be
  0.2.33, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.32 in `horizon-mod.toml` and `Cargo.toml`; pin `7ec3f5b...` / mixins `e59da909...`
  already declared -> no recut; delivered `rftoolsbase.hmod` **113,241 B**, SHA-256 `c0cace3a...`,
  the same bytes the registry's 0.2.32 record names.
- Pin surface (`ports/_shared/sdk/7ec3f5b/surface.json`, file sha256 `1bb50067...`): internal hash
  `04ed08b9683da208abe5d084cd486403` - the same hash the 0.2.32 gate recorded, so the surface has
  not changed. 854 hooks / 244 traits / 2,031 handles / 70 functions / 1,934 types.
- Standing hosted run **50481710856** (`AdLf0208/rftools_base`, `test/github-actions-rftoolsbase`,
  head `c17ca532`, workflow `test-pipeline`) is still the newest run on the branch and re-verified
  as `conclusion: success` via `gh run view`; its mirror (`run-50481710856/verdict.txt`) reads
  `JOBS ladder=success e2e=success` and `PACKAGE_DEPLOYED ... size=113241 sha256=c0cace3a...`;
  `shots-50481710856/` holds only `shots-manifest.txt`. No new run was dispatched: the bytes are
  unchanged and this slice changes no product.
- Harness pre-edit check (owner's screenshot ruling): `tools/e2e.sh` already launches
  `--offscreen` (L405) and captures through `SHOT_DIR` (`ctl screenshot "$SHOT_DIR/<name>.png"`,
  L1274-1275 and later phases), so no harness edit was needed - and none was made.

### No parsed client text readback at 7ec3f5b (re-measured)

- **39 screen hooks** (`'screen' in id`: listen 14 / replace 5 / cancel 16 / collect 4; the narrower
  `hook:screen*` prefix gives 32). `hook:screen_draw` is a listen hook that only draws through
  `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** carries exactly `id, menu, title, rect, slots, mouse, partial_tick`; 0 fields name
  text or drawn output - no field holds text a screen drew.
- **`DrawContext`** has 37 methods; 27 declare a return value (success flags/`Result`s, geometry
  reads `size`/`text_width`/`translation`/`hotbar_origin`/`game_time_delta_ticks`, clip and
  translation state, one `TextFieldLayout`) - **none returns the text or lines drawn**.
- **Every text-carrying hook argument** (9: the tooltip `lines`, `skipped_ids`/`skipped_groups`,
  item/standalone `models`, sign `lines`) is a `&'a mut` in-parameter a mod pushes into; **0** are
  non-mut. No hook returns drawn lines.
- The 94 returning text signatures across traits/handles/functions are id/name getters, host
  queries, or a re-render of a `Text` the caller already holds (`text::Text::plain`/`render`,
  `TextField::value`) - none is the lines a screen drew.
- `ctl screen` reads "the open screen or title menu, its buttons and its slots"; `ctl ui` reads
  "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md`). Widgets, not
  drawn text.
- The only monitor-adjacent candidates are the draw hooks `hook:hand_drawn`, `hook:world_drawn`,
  `hook:world_view_drawn` - draw outputs, not text readbacks.

**Verdict: `blocked(no-client-text-readout)` stands.**

The jar's two packets are unchanged (`PacketGetMonitorLog`/`PacketMonitorLogReady` in
`rftoolsbase-1.21-6.0.11.jar`, SHA-256 `5195ba53...dd4b00`); the standing read records them as the
information screen's client-data sync, whose data half this port carries and AM proves.

### Standing rows re-grepped at the pin

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | **0 of 854** hook ids contain "energy"; `block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is a registrar declaration (`default_capabilities.rs:46`) and `ModPhase` runs `Packages, Registration, Setup, Config, World` (`phase.rs:29-39`), so Registration runs before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`: "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole surface | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` | stands |
| beacon/lectern/jukebox capture shapes | `block_entity_nbt.rs` at the pin: beacon `Levels` + effects (L685), lectern `Book` + `Page` (L752), jukebox `RecordItem` (L611), campfire an item list + `CookingTimes` (L766) | stand |

### Coverage at this pin (0.2.32 unchanged)

Supersedes the eighth pass's rows; every verdict is the same.

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-23 (ninth pass): no handle returns the lines a screen drew; the data half (neighbour energy -> synced readout -> drawn text/bar) is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no `ITabletSupport` consumer in this port |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 50481710856, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.32, package 113,241 B `c0cace3a...`, no rebuild and no new
hosted run (the standing run 50481710856 is cited). The ninth re-gate at the unchanged pin
reproduced every standing verdict, `blocked(no-client-text-readout)` for the monitor-log GUI
included; no family unblocked.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log re-gate is blocked(no-client-text-readout) and the 0.2.32 bytes are unchanged, so there is nothing new to capture; the standing run's shots were already handled and deleted in the 0.2.32 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full; standing run 50481710856, no new dispatch on the unchanged 0.2.32 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port.** Every standing row was re-measured at `7ec3f5b`
again: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin grows a `ctl`/handle
that returns the lines a screen drew, the provider route is `blocked(no-cross-mod-api)`, and
`capability-reconfigure`, `no-smartwrench-selector-block`, `no-open-book-handle` and the
beacon/lectern/jukebox shapes stand. If one must be named, the nearest is the **monitor-log GUI**:
its in-game assertion, once the readback exists, is placing the `rftoolsbase:information_screen`
against the 600 FE `rftoolsbase:machine_infuser`, opening its monitor screen with a logged entry and
reading the drawn line back parsed (`energy=600 capacity=60000 mode=power`), with the same screen
against plain stone as the no-entry control (the line reads no power) and `SELFTEST` inverting the
600. Re-gate all rows at the next pin; until then the next job is the owner's queued row - do not
invent one.

## Top-up re-gate at the campaign pin, tenth pass: re-cut to c666da0 (2026-12-23, 0.2.33, GH-primary)

The owner re-pinned the campaign on 2026-12-23 to Horizon
`c666da0ce8ba97d5542e9d321d40f9df10455e29` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c` (launcher 0.2.114, game 26.3;
[`ARCHITECTURE.md` §5](../ARCHITECTURE.md)). This pass is the port's first touch at
the new pin: re-cut, re-gate every standing row, and rebuild the package hosted.
Gate evidence: `ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-23-pass10/`
(`gate.sh` + `regate.py` reproduce `gate.log`).

### Gate (first, before any change)

- `licence-gate.py rftoolsbase` -> exit 0 (`MIT status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`registry -> OURS on main: publish an Update`);
  `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`, the expected
  continuation answer).
- Registry state observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.32**
  (`kind = "native-mod"`, name `RFTools Base`, sha256 `c0cace3a...`); no open
  `submit/rftoolsbase-*` PR (`gh pr list --state open --search rftoolsbase` -> `[]`). 0.2.33 is
  unused. Nothing was published or opened (a slice never does).
- State at the gate (before the re-cut): manifest 0.2.32 at `7ec3f5b`, delivered
  `rftoolsbase.hmod` 113,241 B `c0cace3a...`.
- The pin surface at `c666da0` (`ports/_shared/sdk/c666da0/surface.json`): internal hash
  `73636ac4f898f645bc2ccd6fb77585ff`; 938 hooks / 278 traits / 2,480 handles / 76 functions /
  2,186 types / 13 capabilities / 4 macros / 6 parts / 3 behaviours.
- The delivered package's `uses.json` (735 entries, `made_for` `7ec3f5b...`) cross-checked
  entry by entry against the `c666da0` surface: **731 same, 0 missing, 4 hash-changed** -
  `hook:can_place_item.pos` and `type:CanPlaceItemEvent.pos` (the event now carries a
  `BlockPos` and the block `BlockState`; this port reads only `stack`/`slot`, so no source
  change), `method:LevelHost::tags` (signature unchanged, `fn tags(&self) -> &dyn Tags`),
  `type:Screen.slots` (a slot is now `ScreenSlot { position, no_item_icon }` - the one real
  source break). No used entry is missing.
- The hosted ladder then found two more additions `uses.json` does not name because the port
  never referenced the field: `ModContainer` and `ModEnergyBuffer` each gained
  `facing: Option<String>` (`E0063`). Both are `facing: None` here - the machine's faces are
  world-fixed and all six reach the same slots.

### Standing blocked rows re-measured at c666da0

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(no-client-text-readout)` (monitor-log GUI) | 51 hooks whose id contains `screen` (listen 20 / replace 7 / cancel 18 / collect 6; the `hook:screen*` prefix gives 41). `ScreenView` still carries exactly `id, menu, title, rect, slots, mouse, partial_tick` - no drawn text. `DrawContext` has 33 methods, 21 returning: flags/`Result`s, geometry (`size`, `text_width`, `translation`, `hotbar_origin`, `game_time_delta_ticks`), clip/translation state and one `TextFieldLayout` - none returns text drawn; `gui_paint`/`gui_tooltip` return `Result<(), TextFormError>` (an error type) and `widget_text_field` a layout. 26 hook fields carry `Text`; the only non-`&mut` one is `hook:player_name_format.username: &'a text::Text` (the name being formatted, not a drawn line). 13 surface signatures return `Text`: item/entity/display names, login messages and text parsers (`text_from_json/legacy/nbt`, `text_split`, `hover_name_text`) - none is the lines a screen drew. The new screen APIs are checked one by one: `screen_draw_v2` only adds `pos: Option<[i32; 3]>`; `menu_screen_draw` is another `draw: &mut dyn DrawContext` sink; `screen_init_post_v2` hands `ScreenChild { id, label, bounds, active }` - widget labels, what `ctl ui` already reads; `recipe_book_place/ghost` are mod-menu recipe-book actions. `ctl screen` reads "the open screen or title menu, its buttons and its slots" and `ctl ui` "every widget ... id, kind, label, bounds, value" (`docs/horizon-ctl-commands.md` at the pin). | stands |
| `blocked(no-cross-mod-api)` (provider route) | `handle:CapabilityKey::new`'s doc is unchanged: "A mod's own capability, answered only by the parts registered for it." The provider registry is keyed by name, but a consumer still needs the same `CapabilityKey<T>` static, and two ports cannot share a symbol table. The one new capability `horizon:kinetic` is a game capability for kinetic networks only, not a general or information-provider bridge. | stands |
| `blocked(capability-reconfigure)` | **0 of 938** hook ids contain "energy"; `Registrar::block_energy(&mut self, &BlockKey, ModEnergyBuffer)` is still a registration-time declaration (`default_capabilities.rs:43`); `ModEnergyBuffer` fields are `capacity, max_insert, max_extract, insert_faces, extract_faces, facing` with no setter; `ModPhase` runs `Packages, Registration, Setup, Config, World, Reloading` - Registration before Config. | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector` / `selectBlock` / `select_block` in the whole `c666da0` api-source; no block in this port implements one. | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book` / `openBook` in the api-source. The pin's unblock analysis lists this row as still blocked. | stands |
| beacon / lectern / jukebox capture shapes | `BlockEntityDataView` is still `id / nbt / item_slots / item_slot / copy_item_slot / data_slots`: a raw compound plus mod-container slots, no generic vanilla-container item view. Those block entities keep their own NBT shapes (`Levels`+effects, `Book`+`Page`, `RecordItem`); the api-source has no typed view for them. | stand |
| `tablet`, `tablet_filled` | no `ITabletSupport`-style consumer surface was added (the new cross-mod bridge is kinetic-only). | not ported, unchanged |

### Newly workable families: none

The new menu/screen surface (`menu_button_click`/`menu_button_valid`, `menu_screen_*`,
`screen_draw_v2`, `screen_init_post_v2`, `screen_widgets`, `recipe_book_place/ghost`,
`mod_screen_open_over_menu` + `ScreenOpening::Vanilla`) can enrich menus this port has
already landed (real buttons instead of slot stand-ins, a recipe-book fill on a mod-owned
menu), but it does not make any standing row or not-ported family expressible: those still
need a drawn-text readback, a cross-mod provider type, a config-time capability, a selector
block, an open-book handle, or vanilla-container item views. No new family is started on
refinement alone; the next real candidate is still the monitor-log GUI, gated on the readback.

### What changed (0.2.33)

- **Re-cut** with `ports/tools/repin-port.sh rftoolsbase --bump patch --apply`: `[native]
  horizon` -> `c666da0...`, mixins -> `4b21053b...`, version 0.2.33 in `horizon-mod.toml`;
  `.horizon/sdk/` staged from `ports/_shared/sdk/c666da0/`; the two retired 404 pin caches
  removed by the tool's documented rule. No other directory was deleted.
- `Cargo.toml` version 0.2.33 (the launcher reuses an unchanged manifest's build).
- `src/lib.rs`: the `ScreenSlot` import and the two slot entries in `screen()` and its glue
  test; `facing: None` in the `ModContainer` and `ModEnergyBuffer` declarations. No behaviour
  change.
- `tools/e2e.sh`: `PIN_BIN` -> `ports/_shared/bin/horizon-c666da0`; the tag-branch item is now
  `minecraft:anvil` (one tag at this pin) and phase Y expects diamond's six tags (below).
- `README.md`: 0.2.33, `[native] c666da0 / 4b21053b`, `fits --build c666da0`.

### Harness facts measured this pass (why U/Y changed)

- Horizon `c666da0` ships **convention tags** in code
  (`crates/horizon-core/src/convention_tags.rs`): `c:dusts` holds `#c:dusts/glowstone` and
  `#c:dusts/redstone` (L123-125), `c:gems` holds `#c:gems/diamond` (L116-121). In game
  `minecraft:redstone` therefore resolves to `#c:dusts, #c:dusts/redstone,
  #minecraft:trim_materials` - the old single-tag expectation was stale game data, not a port
  defect (run 51371715069 failed exactly there with the three tags observed).
- The tag phase now sneak-clicks an **anvil** (exactly one tag, `minecraft:anvil`) so the U-X
  chain keeps its shape, and Y expects diamond's six tags (`#c:gems, #c:gems/diamond,
  #minecraft:beacon_payment_items, #minecraft:diamond_tool_materials,
  #minecraft:repairs_diamond_armor, #minecraft:trim_materials`), title `(9 entries)` after the
  expand and `(8 entries)` after the plain remove. The derivation model (prepared 26.3 data +
  the port's data + `convention_tags.rs`) reproduces the observed redstone set exactly.
- The harness's final `PASS:` summary prose still names the pre-fix items (redstone, the trim
  tag, six expand entries); the assertions around it are the updated ones. Cosmetic,
  recorded, not re-run for prose.

### Ladder (hosted; campaign pin c666da0; branch `test/github-actions-rftoolsbase`)

| Run | Head | Result |
|---|---|---|
| 51357631579 | b32aed8 | ladder red: `fmt --check` - the import wrap and the ScreenSlot literal layout |
| 51359750198 | ffb0878 | ladder red: `cargo test` exit 101 - `E0063` `ModContainer.facing`, `ModEnergyBuffer.facing` |
| 51371715069 | (before the tag fix) | e2e red at U: redstone resolved to three tags - the measured red |
| **51381643924** | bf1dae8 | **green**: fmt `EXIT:0`; **93 tests passed**, 0 failed; clippy `EXIT:0`, 0 warnings; package built twice **114,356 B**, SHA-256 `f3e3f5a216c22e26a6a41aae085fa0d5d48c5fcbea942743f8f21c9a42873448` (`BUILD_CMP=identical`; both builds equal the delivered file); `cargo horizon-mod check` `EXIT:0` (`rftoolsbase 0.2.33 (native-mod, format native-1/c666da0.../4b21053b..., for 26.3)`); `fits --build c666da0` -> `c666da0  made for`, `FITS_EXIT=0`; e2e A-AN `PASS` + `EXIT:0`; inverted `SELFTEST` `FAIL` at AN + `EXIT:1`; `SHOT_GATE=PASS frames=24` |

Evidence: `ports/_shared/evidence/github-actions-probes/rftoolsbase/run-51381643924/`
(`route-decision.txt`, `unit.log`, `clippy.log`, `fmt.log`, `package-manifest.txt`,
`package-check.log`, `package-fits.log`, `e2e-human.log`, `e2e-selftest.log`, `shot-gate.txt`,
`visual-verdict.txt`) and the frames' manifest at
`ports/_shared/evidence/rftoolsbase/shots-51381643924/shots-manifest.txt`.

### In-game transcript (quoted from the mirrored `e2e-human.log`)

```
== U: filter GUI sneak-click adds the clicked item's tag (anvil -> #minecraft:anvil) ==
  player anvil stacks before the tag click (parsed): [{"count":1,"item":"minecraft:anvil","slot":2}]
  filter entry after the tag click (parsed): [{"components":"{\"rftoolsbase:filter\":{items:[{count:5,id:\"minecraft:diamond\"},{count:5,id:\"minecraft:emerald\"},{count:1,id:\"#minecraft:anvil\"}],mode:\"Whitelist\"}}",...
  parsed tag line: 'Filter entry added: #minecraft:anvil'
== Y: filter GUI expand-to-tags (sneak-click diamond entry replaces it by its tags) ==
  parsed expand line: 'Filter entry expanded: minecraft:diamond -> #c:gems, #c:gems/diamond, #minecraft:beacon_payment_items, #minecraft:diamond_tool_materials, #minecraft:repairs_diamond_armor, #minecraft:trim_materials'
PASS: ... (the full line in e2e-human.log)
EXIT:0
```

Inverted SELFTEST (`e2e-selftest.log`):
`FAIL: SELFTEST: the click on the screen toggled the lever behind it, so the assertion is
alive (observed minecraft:lever[face=floor,facing=north,powered=true]) (selftest, must fail)`
+ `EXIT:1`.

### Coverage at this pin (0.2.33)

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured at `c666da0` (pass 10) |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-measured, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-measured, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - re-measured, stands |
| `manual` | `blocked(no-open-book-handle)` - re-measured, stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - re-measured, stands |
| `tablet`, `tablet_filled` | **not ported** - no consumer surface |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - run 51381643924 at `c666da0`, same assertions |

### Changelog 0.2.33

Re-cut at Horizon `c666da0` + horizon-mixins `4b21053b` (launcher 0.2.114, game
26.3). No feature is added or removed: the source adaptations are the pin's
`ScreenSlot` slot type and the new `facing` fields on the container and energy
declarations (`facing: None`, world-fixed faces), and the e2e follows the pin's
convention tags (the tag phase clicks an anvil; expand expects diamond's six
tags). Every standing blocked row was re-measured at the new pin and stands.
Version 0.2.33; 93 tests green; package 114,356 B
`f3e3f5a216c22e26a6a41aae085fa0d5d48c5fcbea942743f8f21c9a42873448`.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 24 frame(s), sha256 265f6a3bb3d8aeac..., per-frame hashes in shots-51381643924/shots-manifest.txt, verdict recorded (all 24 match their parsed assertions), PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full run=51381643924 runner_label=ubuntu-24.04); single backend: no other backend tried

### Next slice

**No workable family remains in this port at `c666da0`.** Every standing row was
re-measured at the new pin: the monitor-log GUI is `blocked(no-client-text-readout)` until
the pin grows a `ctl`/handle that returns the lines a screen drew, the provider route is
`blocked(no-cross-mod-api)`, and `capability-reconfigure`, `no-smartwrench-selector-block`,
`no-open-book-handle` and the beacon/lectern/jukebox shapes stand; the new menu/screen APIs
are refinements of tested families, not unblocked rows. If one must be named, the nearest is
the **monitor-log GUI**: its in-game assertion, once the readback exists, is placing the
`rftoolsbase:information_screen` against the 600 FE `rftoolsbase:machine_infuser`, opening
its monitor screen with a logged entry and reading the drawn line back parsed
(`energy=600 capacity=60000 mode=power`), with the same screen against plain stone as the
no-entry control (the line reads no power) and `SELFTEST` inverting the 600. Re-gate all rows
at the next pin; until then the next job is the owner's queued row - do not invent one.

## Top-up re-gate at the campaign pin, eleventh pass: monitor-log GUI re-check (2026-12-23, 0.2.33 unchanged, GH-primary)

The brief's goal is this file's tail `## Next slice`: re-check the monitor-log GUI family at
`c666da0` and implement it only if a parsed client text readback exists; otherwise record the
evidence-only blocked row with exact cites. Gate evidence:
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-23-pass11/` (`gate.sh` + `regate.py`
reproduce `gate.log`).

### Gate (first, before any judgement)

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.33**
  (`kind = "native-mod"`, name `RFTools Base`, sha256 `f3e3f5a2...`; the 0.2.32 record sits below
  it), merged as PR **#3782** (`Update rftoolsbase 0.2.33`, merged 2026-12-23T17:34:58Z); no open
  `submit/rftoolsbase-*` PR (`gh pr list --state open --search rftoolsbase` -> `[]`). The next
  product version would be 0.2.34, unused. Nothing was published or opened (a slice never does).
- Manifest 0.2.33 at pin `c666da0ce8ba97d5542e9d321d40f9df10455e29` / mixins
  `4b21053b491513f3991272cca1898e39889de06c`; delivered `rftoolsbase.hmod` **114,356 B**, SHA-256
  `f3e3f5a216c22e26a6a41aae085fa0d5d48c5fcbea942743f8f21c9a42873448`, the same bytes the
  registry's 0.2.33 record names.
- Delivered package `uses.json`: made_for `c666da0`, **776 entries, 776 same / 0 changed / 0
  missing** against the `c666da0` surface - the re-cut package's used surface is exactly the
  current pin's.
- Pin surface (`ports/_shared/sdk/c666da0/surface.json`, internal hash
  `73636ac4f898f645bc2ccd6fb77585ff`): 938 hooks / 278 traits / 2,480 handles / 76 functions /
  2,186 types / 13 capabilities / 4 macros / 6 parts / 3 behaviours.

### The re-measure: still no parsed client text readback at c666da0

The exact greps are in `gate.log` §B; one item each:

- **51 hooks whose id contains `screen`** (listen 20 / replace 7 / cancel 18 / collect 6; the
  narrower `hook:screen*` prefix gives 41). `hook:screen_draw` is a listen hook that only draws
  through `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** (`crates/horizon-mod-vocab/src/client/types.rs:990`) carries exactly
  `id, menu, title, rect, slots, mouse, partial_tick` - no field holds text a screen drew.
- **`DrawContext`** (`crates/horizon-mod-vocab/src/host/draw.rs:66`): 33 methods, 21 with a return
  value - success flags/`Result`s (`TextFormError`, `GuiPaintError`, `GuiClipRefusal`,
  `GuiEntityError`), geometry (`size` :68, `text_width` :161, translation, hotbar origin, game time
  delta), clip/translation state and one `TextFieldLayout` (:372). **None returns the text or lines
  drawn**; `text` itself (:118) is `fn text(&mut self, ...)` with no return.
- **Every text-carrying hook argument** (26 fields) is a `&mut` in-parameter a mod pushes into
  (tooltip `lines`, chat `message`/`replies`, sign lines, toast title/description, ...); the only
  non-`&mut` one is `hook:player_name_format.username: &'a text::Text` - the name being formatted,
  not a drawn line.
- **The 13 surface signatures returning `Text`** are display names (`ItemStack::display_name`,
  `EntityRef::custom_name`, `BossBarRef::name`, `DisplayRef::text`), lore, a command error
  message, a login refusal reason, text parsers (`text_from_json/legacy/nbt`, `text_split`) and
  `hover_name_text` - none is the lines a screen drew.
- **The new screen APIs at this pin, checked one by one**: `screen_draw_v2` only adds
  `pos: Option<[i32; 3]>` to the same draw sink; `menu_screen_draw` is another
  `draw: &mut dyn DrawContext`; `screen_init_post_v2` hands
  `ScreenChild { id, label, bounds, active }` (`client/types.rs:1041`) - widget labels, what
  `ctl ui` already reads; `screen_widgets` is a collect hook pushing
  `ScreenWidget { id, label, rect, active }` (`client/types.rs:1082`) into `&mut Vec`;
  `screen_widget_click` gets the widget's own id back; `recipe_book_place/ghost` are mod-menu
  recipe-book actions; `menu_button_click/valid` carry click contexts.
- **`ctl` reads widgets, not drawn text**: `screen` reads "the open screen or title menu, its
  buttons and its slots" and `ui` "every widget ... id, kind, label, bounds, value"
  (`ports/_shared/pins/horizon-c666da0/docs/horizon-ctl-commands.md:41`, `:92`).
  `TextField::value` (`client/widgets.rs:188`) is a text field's own input text, not lines drawn.

**Verdict: `blocked(no-client-text-readout)` stands.** No monitor screen exists in this port
either: the jar's two packets (`PacketGetMonitorLog`/`PacketMonitorLogReady`) are the information
screen's client-data sync (read in pass 10; the jar is unchanged, SHA-256 `5195ba53...dd4b00`),
whose data half this port carries on the pin's own route (the server tick reads the neighbour
`ENERGY` capability, syncs the readout keys, `block_entity_submit` draws the text/bar, and
`/rftoolsbase screen` parses the synced compound). The brief's in-game assertion -
information_screen against the 600 FE machine_infuser, its monitor screen opened with a logged
entry, the drawn line read back parsed as `energy=600 capacity=60000 mode=power`, stone as the
`energy=none` control and `SELFTEST` inverting the 600 - needs the readback that does not exist, so
no new in-game leg ran and nothing was implemented.

### Other standing rows re-measured at c666da0

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | 0 of 938 hook ids contain "energy"; `ModEnergyBuffer` fields `capacity, max_insert, max_extract, insert_faces, extract_faces, facing` (no setter); `ModPhase` order `Packages, Registration, Setup, Config, World, Reloading` - Registration before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `CapabilityKey::new` doc (`item/capability.rs:132`): "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector`/`selectBlock`/`select_block` in the api-source | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book`/`openBook` | stands |
| beacon / lectern / jukebox capture shapes | `BlockEntityDataView` reads as a raw view (id/nbt/item slots), no typed vanilla-container item view | stand |

### Standing hosted run (0.2.33 bytes, unchanged)

`AdLf0208/rftools_base`, branch `test/github-actions-rftoolsbase`, run **51381643924** (head
`bf1dae8`, workflow `test-pipeline`, conclusion `success`): fmt `EXIT:0`; **93 tests passed**, 0
failed; clippy 0 warnings; package x2 byte-identical **114,356 B** `f3e3f5a2...`
(`BUILD_CMP=identical`, both builds equal the delivered file); `CHECK_EXIT:0`; `FITS_EXIT:0`;
e2e A-AN `PASS` + `EXIT:0`; inverted `SELFTEST` `FAIL` + `EXIT:1`; `SHOT_GATE=PASS frames=24`.
No new run was dispatched: no product byte changed.

### Coverage at this pin (0.2.33 unchanged)

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-23 (pass 11): no handle returns the lines a screen drew; the data half is carried and **tested** in AM |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no consumer surface |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 51381643924, unchanged |

### Changelog (no version: evidence-only)

No product bytes changed: version 0.2.33, package 114,356 B `f3e3f5a2...`, no rebuild and no new
hosted run (the standing run 51381643924 is cited). The monitor-log GUI re-check reproduced
`blocked(no-client-text-readout)` at `c666da0`: the screen surface is draw/cancel/input, `ScreenView`
carries no text, `DrawContext` is a draw sink, and `ctl` reads widgets only.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (read; no Rust change)

Visual: headless (evidence-only slice: no in-game leg ran - the monitor-log GUI re-check is blocked(no-client-text-readout) at c666da0 and the 0.2.33 package is unchanged, so there is nothing new to capture; the standing run's shots were already read and deleted in the 0.2.33 slice), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full run=51381643924 runner_label=ubuntu-24.04; standing run, no new dispatch on the unchanged 0.2.33 bytes); single backend: no other backend tried

### Next slice

**No workable family remains in this port at `c666da0`.** Every standing row was re-measured at
the pin again in this pass: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin
grows a `ctl`/handle that returns the lines a screen drew, the provider route is
`blocked(no-cross-mod-api)`, and `capability-reconfigure`, `no-smartwrench-selector-block`,
`no-open-book-handle` and the beacon/lectern/jukebox shapes stand. If one must be named, the
nearest is the **monitor-log GUI**: its in-game assertion, once the readback exists, is placing
the `rftoolsbase:information_screen` against the 600 FE `rftoolsbase:machine_infuser`, opening its
monitor screen with a logged entry and reading the drawn line back parsed
(`energy=600 capacity=60000 mode=power`), with the same screen against plain stone as the
no-entry control (`energy=none`) and `SELFTEST` inverting the 600. Re-gate all rows at the next
pin; until then the next job is the owner's queued row - do not invent one.

## Re-pin re-cut to ee172b7 + monitor-log GUI re-check, twelfth pass (2026-12-24, 0.2.34, GH-primary)

The brief's goal is this file's tail `## Next slice`: re-check the monitor-log GUI family at the new
campaign pin `ee172b7` and implement it only if a parsed client text readback exists; otherwise
record the evidence-only blocked row with exact cites. The pin moved on 2026-12-24 (ARCHITECTURE.md
§5): Horizon `ee172b7b26ebc080a62d0914363e5e3c4de68c84` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.123, game 26.4.1. Gate evidence:
`ports/_shared/evidence/rftoolsbase/topup-gate-2026-12-24-pass12/` (`gate.sh` + `regate.py`
reproduce `gate.log`); hosted evidence:
`ports/_shared/evidence/github-actions-probes/rftoolsbase/run-51654464653/` and
`ports/_shared/evidence/rftoolsbase/repin-ee172b7/`.

### Gate (first, before any judgement)

- `licence-gate.py rftoolsbase` -> exit 0 (`rftoolsbase: MIT  status=ported -> dispatchable`);
  `dispatch-gate.py rftoolsbase` -> exit 0 (`licence -> MIT: ok`; `registry -> OURS on main
  (status=ported): publish an Update, never an Add`).
- `precheck-mod.py rftoolsbase` -> exit 3 (`already ported - not a new dispatch`): the expected
  continuation-slice answer.
- Registry state, observed before any action: main's `mods/rftoolsbase.toml` head is **0.2.33**
  (`kind = "native-mod"`, name `RFTools Base`, sha256 `f3e3f5a2...`; the 0.2.32 record sits below
  it, merged as PR #3782); no open `submit/rftoolsbase-*` PR (`gh pr list --state open --search
  rftoolsbase` -> `[]`). The next product version 0.2.34 was unused; the re-cut used it. Nothing
  was published or opened (a slice never does).
- Pin surface (`ports/_shared/sdk/ee172b7/surface.json`, internal hash
  `c0dd0185d03c1947b1d5f98eeed24890`, `surface.source = breaking`): 961 hooks / 289 traits / 2,656
  handles / 82 functions / 2,275 types / 16 capabilities / 4 macros / 6 parts / 3 behaviours.

### What changed (re-cut + pin adaptation)

- `bash ports/tools/repin-port.sh rftoolsbase --bump patch --apply` (exit 0): `horizon-mod.toml`
  0.2.33 -> **0.2.34**, game 26.3 -> **26.4.1**, horizon `c666da0...` -> `ee172b7...`, mixins
  unchanged `4b21053b...`; `.horizon/sdk` staged from `ports/_shared/sdk/ee172b7/` (`build` =
  `ee172b7b26...`).
- `Cargo.toml` version 0.2.34; `tools/e2e.sh` and `tools/e2e-craft.sh` pin paths
  `ports/_shared/bin/horizon-ee172b7` and `/home/adlf/Desktop/horizon/.local/horizon-client/26.4.1`;
  `README.md` pin line.
- `src/lib.rs` pin adaptation (no product-logic change): the three c666da0-era shapes the ee172b7
  surface changed are adapted to the new SDK:
  - `Screen.slots` is `Vec<Option<[f32; 2]>>` (`client/screen.rs:58`); `ScreenSlot` is no longer an
    exported type (the c666da0 form survives only as `wire::published::ScreenSlot`), so
    `screen()` builds `slots: vec![Some([64.0, 24.0]), Some([118.0, 24.0])]` and the unit test
    `the_screen_keeps_upstreams_slots_and_panel` asserts the same two positions.
  - `ModContainer.facing` and `ModEnergyBuffer.facing` are gone (`item/containers.rs:215`, `:276`);
    the `facing: None` fields are dropped from `container()` and `buffer()`.
- The delivered package `uses.json` at c666da0 was 776 entries (770 same / 1 changed / 5 missing at
  ee172b7: `type:Screen.slots` hash, `ModContainer.facing`, `ModEnergyBuffer.facing`,
  `ScreenSlot`, `ScreenSlot.no_item_icon`, `ScreenSlot.position`); the re-cut package is rebuilt
  against the ee172b7 surface (`verify-sdk-package.py rftoolsbase`: 1/1).

### The re-measure: still no parsed client text readback at ee172b7

The exact greps are in `gate.log` §B; one item each:

- **51 hooks whose id contains `screen`** (listen 20 / replace 7 / cancel 18 / collect 6; the
  narrower `hook:screen*` prefix gives 41). `hook:screen_draw` is a listen hook that only draws
  through `draw: &'a mut dyn DrawContext`.
- **`ScreenView`** (`crates/horizon-mod-vocab/src/client/types.rs:993`) carries exactly
  `id, menu, title, rect, slots, mouse, partial_tick` - no field holds text a screen drew.
- **`DrawContext`** (`crates/horizon-mod-vocab/src/host/draw.rs:66`): 36 methods, 24 with a return
  value - success flags/`Result`s (`TextFormError`, `GuiPaintError`, `GuiClipRefusal`,
  `GuiEntityError`), geometry (`size`, `text_width`, translation, hotbar origin, game time delta),
  clip/translation state and one `TextFieldLayout`. **None returns the text or lines drawn**;
  `text` itself (:118) is `fn text(&mut self, ...)` with no return.
- **Every text-carrying hook argument** (26 fields) is a `&mut` in-parameter a mod pushes into
  (tooltip `lines`, chat `message`/`replies`, sign lines, toast title/description, ...); the only
  non-`&mut` one is `hook:player_name_format.username: &'a text::Text` - the name being formatted,
  not a drawn line.
- **The 13 surface signatures returning `Text`** are display names (`ItemStack::display_name`,
  `EntityRef::custom_name`, `BossBarRef::name`, `DisplayRef::text`), lore, a command error
  message, a login refusal reason, text parsers (`text_from_json/legacy/nbt`, `text_split`) and
  `hover_name_text` - none is the lines a screen drew.
- **The ee172b7 screen APIs, checked one by one**: `screen_draw_v2` only adds
  `pos: Option<[i32; 3]>` to the same draw sink; `menu_screen_draw` is another
  `draw: &mut dyn DrawContext`; `screen_init_post_v2` hands `ScreenChild { id, label, bounds,
  active }` (`client/types.rs:1044`) - widget labels, what `ctl ui` already reads;
  `screen_widgets` is a collect hook pushing `ScreenWidget { id, label, rect, active }`
  (`client/types.rs:1085`) into `&mut Vec`; `screen_widget_click` gets the widget's own id back;
  `recipe_book_place/ghost` are mod-menu recipe-book actions; the new `slot_highlight_draw`,
  `tab_list_players` and `compute_hand_fov` are highlight/tab-list/FOV hooks with no drawn text.
  A grep of the whole api-source for `drawn_text|drawn text|screen_lines|text_drawn|last_text|
  readback` returns 0 hits in the client/vocab code.
- **`ctl` reads widgets, not drawn text**: `screen` reads "the open screen or title menu, its
  buttons and its slots" and `ui` "every widget ... id, kind, label, bounds, value"
  (`ports/_shared/pins/horizon-ee172b7/docs/horizon-ctl-commands.md:41`, `:92`).
  `TextField::value` (`client/widgets.rs:188`) is a text field's own input text, not lines drawn.

**Verdict: `blocked(no-client-text-readout)` stands at ee172b7.** No monitor screen exists in this
port either: the jar's two packets (`PacketGetMonitorLog`/`PacketMonitorLogReady`) are the
information screen's client-data sync (read in pass 10; the jar is unchanged, SHA-256
`5195ba53...dd4b00`), whose data half this port carries on the pin's own route (the server tick
reads the neighbour `ENERGY` capability, syncs the readout keys, `block_entity_submit` draws the
text/bar, and `/rftoolsbase screen` parses the synced compound). The brief's in-game assertion -
information_screen against the 600 FE machine_infuser, its monitor screen opened with a logged
entry, the drawn line read back parsed as `energy=600 capacity=60000 mode=power`, stone as the
`energy=none` control and `SELFTEST` inverting the 600 - needs the readback that does not exist.
The carried data half and the drawn line are re-proved at ee172b7 by phase AM (below): the drawn
line in the frame reads `600/60000 FE` and the parsed synced readout is `energy=600 capacity=60000
mode=power`, stone reads `energy=none`, the wrench toggles to `graph` (`1%` bar) and back, and the
inverted SELFTEST leg exits 1.

### Other standing rows re-measured at ee172b7

| Recorded row | Measurement | Result |
|---|---|---|
| `blocked(capability-reconfigure)` | 0 of 961 hook ids contain "energy"; `ModEnergyBuffer` fields `capacity, max_insert, max_extract, insert_faces, extract_faces` (no setter, `facing` now removed); `ModPhase` order `Packages, Registration, Setup, Config, World, Reloading` - Registration before Config | stands |
| `blocked(no-cross-mod-api)` (provider route) | `CapabilityKey` doc (`item/capability.rs:135`): "A mod's own capability, answered only by the parts registered for it." | stands |
| `blocked(no-smartwrench-selector-block)` | 0 matches for `ISmartWrenchSelector`/`selectBlock`/`select_block` in the api-source | stands |
| `blocked(no-open-book-handle)` | 0 matches for `open_book`/`openBook` | stands |
| beacon / lectern / jukebox capture shapes | `BlockEntityDataView` reads as a raw view (id/nbt/item slots), no typed vanilla-container item view | stand |

### Red / green hosted runs (Tier G primary, author repo `AdLf0208/rftools_base`)

- **ROUTE_DECISION:** `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04` (github
  active 14/20 chosen; sengi backlog 4 >= 4, groundbox quota-exhausted, circle token
  invalid/suspended, cloudflare platform-ineligible). The shared template was already at launcher
  0.2.123 / game 26.4.1 at dispatch time, so no branch-workflow patch was needed.
- **RED run 51653869157** (head `d91020a`, the re-cut 0.2.34 with the first import wrapping):
  ladder `failure`; `fmt --check` diff in `src/lib.rs:27` (rustfmt wraps the `ServerHost` import
  onto the same line), `fmt.log` `EXIT:1`; e2e skipped by `needs: ladder`. Fixed the wrapping to
  rustfmt's exact form.
- **GREEN run 51654464653** (head `843be2a`, the same bytes after the fmt fix): ladder `success`,
  e2e `success`.
  - Unit tests: **93 passed**, 0 failed (`unit.log`, `EXIT:0`).
  - fmt: `EXIT:0`; clippy: `EXIT:0`, 0 warnings.
  - Native build: `EXIT:0`.
  - In-game default e2e: `PASS` + `EXIT:0` (`e2e-human.log`), A-AN all pass; AM read
    `Information Screen at [201, 101, 4]: energy=600 capacity=60000 mode=power` (nonce=1), graph
    (nonce=2), back to power (nonce=3), stone control `energy=none` (nonce=4).
  - Inverted SELFTEST: `FAIL: SELFTEST: the click on the screen toggled the lever behind it, so the
    assertion is alive (observed minecraft:lever[face=floor,facing=north,powered=true]) (selftest,
    must fail)` + `EXIT:1` (`e2e-selftest.log`).
  - Package: two builds byte-identical (`BUILD_CMP=identical`), **114,644 B**, sha256
    `8ce24f2730137972ffc754b58fcf6530dec03da5f3acd201831b9021f13fe294`; mirrored and deployed from
    `hmod-package-51654464653` (`package-deployed.txt`).
  - Registry check: `rftoolsbase 0.2.34 (native-mod, format native-1/ee172b7b.../4b21053b..., for
    26.4.1)`, `CHECK_EXIT=0` (`package-check.log`).
  - Fits the pin: `ee172b7  made for`, `FITS_EXIT=0` (`package-fits.log`).
  - Screenshots: `SHOT_GATE=PASS frames=24`; all 24 read-open against the parsed assertions, verdict
    in `ports/_shared/evidence/rftoolsbase/slice-ee172b7-visual-verdict-51654464653.txt`, PNGs
    deleted locally, manifest kept at `shots-51654464653/shots-manifest.txt`.
  - `verify-sdk-package.py rftoolsbase`: 1/1.

### Coverage at this pin (0.2.34)

| Family | Coverage |
|---|---|
| `information_screen` monitor-log GUI (the jar's two packets + drawn text) | `blocked(no-client-text-readout)` - re-measured 2026-12-24 (pass 12): no handle returns the lines a screen drew; the data half is carried and **tested** in AM (run 51654464653) |
| `information_screen` provider route | `blocked(no-cross-mod-api)` - re-grepped, stands |
| `machine_infuser` config values in the declared energy capability | `blocked(capability-reconfigure)` - re-grepped, stands |
| `smartwrench` select-mode associate / select-master | `blocked(no-smartwrench-selector-block)` - stands |
| `manual` | `blocked(no-open-book-handle)` - stands |
| `filter_module` capture from beacon / lectern / jukebox | `blocked(shape:...)` - stands |
| `tablet`, `tablet_filled` | **not ported** - no consumer surface |
| everything else (machine, filter, card, wrench, screen readout and click-through, carried recipes) | **tested** - standing run 51654464653 at ee172b7 |

### Changelog

0.2.33 -> **0.2.34**: re-cut to Horizon `ee172b7` / mixins `4b21053b` / game 26.4.1 (launcher
0.2.123) and adapted `src/lib.rs` to the ee172b7 surface (`Screen.slots` as
`Vec<Option<[f32; 2]>>`, `ModContainer`/`ModEnergyBuffer` `facing` removed). No product behaviour
changed; the full A-AN e2e suite and the inverted SELFTEST re-proved on the new pin. The
monitor-log GUI re-check reproduced `blocked(no-client-text-readout)` at ee172b7: the screen
surface is draw/cancel/input, `ScreenView` carries no text, `DrawContext` is a draw sink, and
`ctl` reads widgets only.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (read; pin adaptation in `src/lib.rs`)

Visual: screenshots read-open 24 frame(s), sha256 0ed0602c7a099e5f1098072c2edacbe26e1cfe7d0cd44acd152dcd721592ff32, ddb70799e7b854f6ee8e1964334d6d687c2dfb2823fdce66e2157e4087591dce, 01e84065bba5151beaee9fa52fc540040504d2563927d2a9701f72086ea97981, 64f3fa076be74f6edb61c3c4fff40291745e01a06976ec7c9b3e2b7e5c95dc35, 84abc9f13bd5f82451b8aad2fff59f9c81b031af26cd269503709ea25e5a1ece, dd113f1360927c93d69698ce9834537bbbb96dd48f1ba85583164db011559cb1, 8fe93e1a52383489b269375b0ba3688af82a3ca130edf1ab93d073ee460ef4, 5cafee47fc76e774621c13e07c74613c26fd229342f2d9fd039763425e952ff8, 28fac433716c391c218415851805db157f5a553262b982016555a5f6576981ab, 2ffb2a8352803b279aa13e0f04ee691462dea4f15d3edc587ba8f3ad1aa599a7, 58ee940b005b9c2184a66ff89b2644bff0ba75b5be77fc8da75607e4a7f8c345, f289f73ca9cfd629747e42a98fe7a3e158d3ac68ac04d58b03b01ba4da52e64e, 00a2d1009afb4e0fb164cd19e1a82f03e4cb11162e138c353ea850d92fd7d224, 80aebcc662941b54dd5dccb3ef2419d4d68be8d3b4f1d1565794d8d3c9f86516, cc634eeed7b8744b532f87f81df20d84a6cb1f2657ef8ab32cae794b55e593e5, b7e6436527facd6386459063390795c5842ccb94ee8c50bac87237b1a75c3338, d6996ac1f2bb3df3ff3bbfb80fca91443c9ebfa8ce6f9ae9e9573b47c8f41891, fd361e491bec0d282d7189677c3afa3de7f20589c4f2142d60776122307a104d, bb6a8a3180566cb6bb5097e543663b76a912f7144b89617e0afcaadf6dda331d, 370e3d4add1e12d6e08d6d1519516b959e2c4a42ff7ca82bdbe3939036c234c0, e227ac8c049d0e2fe820798b68726a28fa0b562512e0f0f7d5b44a208f2cd32f, 9e74253c6a4453241ebfd4d6c50fe9eb49103f93e46126d14518bb7fc0dd1bbb, fb4e90a56fb8b3f6696ee901dc156615b59d305372855e1be8f55bdda9568869, e24f32adbd643f854531875f22ea20c233313405da926482292af00679284259, verdict recorded (all 24 match their parsed assertions), PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full run=51654464653 runner_label=ubuntu-24.04); single backend: no other backend tried

### Next slice

**No workable family remains in this port at `ee172b7`.** Every standing row was re-measured at
the pin again in this pass: the monitor-log GUI is `blocked(no-client-text-readout)` until the pin
grows a `ctl`/handle that returns the lines a screen drew, the provider route is
`blocked(no-cross-mod-api)`, and `capability-reconfigure`, `no-smartwrench-selector-block`,
`no-open-book-handle` and the beacon/lectern/jukebox shapes stand. If one must be named, the
nearest is the **monitor-log GUI**: its in-game assertion, once the readback exists, is placing
the `rftoolsbase:information_screen` against the 600 FE `rftoolsbase:machine_infuser`, opening its
monitor screen with a logged entry and reading the drawn line back parsed
(`energy=600 capacity=60000 mode=power`), with the same screen against plain stone as the
no-entry control (`energy=none`) and `SELFTEST` inverting the 600. Re-gate all rows at the next
pin; until then the next job is the owner's queued row - do not invent one.
