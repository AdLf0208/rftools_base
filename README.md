# RFToolsBase — Horizon port (slice 1: the machine family and the Machine Infuser)

A native Horizon port of **RFToolsBase 1.21-6.0.11**
(`McJtyMods/RFToolsBase`, **MIT**): the machine frame/base family, the
dimensional shard, and the Machine Infuser — a 60,000 FE machine that spends
one shard and `600 * (2 - infused/256) / 2` FE to raise a machine's infused
level by one, up to 256, which makes its own later infusions cheaper.

**LOCAL-ONLY** until the maintainer approves publishing (ARCHITECTURE.md §8).
MIT is licence rank 0 (permissive); approval is still required.

Provenance, hashes and the upstream commit are in
`ports/_shared/carry-work/rftoolsbase/SOURCE.md`; the jar inventory and the
behaviour reading are in `FINDINGS.md`; the ladder, deviations, gaps and the
migration are in `notes.md`; the content decisions are in `CONTENT.md`.

## Layout (flat SDK package, mod API 0.2)

```
horizon-mod.toml                   the only manifest and identity: id rftoolsbase, 0.2.33,
                                   api 0.2, [native] ee172b7 / 4b21053b
Cargo.toml                         one crate; horizon-mod-api from .horizon/sdk/
src/lib.rs                         the one impl Hooks (register, component_types, commands,
                                   station_closing), the machine, screen and item Parts, and
                                   8 glue tests
src/runtime.rs                     pure: the shard cost curve, the infusion cycle, data slots,
                                   the wrench facing cycle and click decision, the filter
                                   capture/mode/title rules, the crafting-card store decision,
                                   the information screen's readout and click-forward rules
assets/rftoolsbase/**              carried: blockstate, models, textures, item definitions, lang
data/rftoolsbase/**                carried: block, items, menu, tab, recipes, loot,
                                   advancements, the rftoolsbase:shards tag
rftoolsbase.hmod                   the delivered package: code and content in one file
tools/e2e.sh                       the in-game scenario (needs a launcher-built game)
tools/e2e-craft.sh                 the three-package differential: the two recipes that
                                   name rftoolsbase:machine_frame craft in one game
```

The retired `.hnmod`, its `mixins/` tree, the old `content/` package and their
build tools are kept as evidence in
`ports/_shared/evidence/rftoolsbase/retired-hnmod-0.1.0/`.

## What slice 1 does

- `rftoolsbase:machine_infuser`: an insert-only 60,000 FE buffer (600 a call),
  two slots (shards, one infusable machine), a five-tick infusion that spends
  one shard and 600 FE at level 0 (301 at 255, 300 at 256) and raises the item's
  `rftoolsbase:infused` component by one; the placed block carries that level
  and infuses more cheaply. A 180×152 screen with the two slots, an FE line and
  the infusion readouts.
- `rftoolsbase:machine_frame`, `rftoolsbase:machine_base`,
  `rftoolsbase:dimensionalshard` and the four recipes that build the chain.
- `rftoolsbase:information_screen` (the flat facing panel: its block entity
  reads the facing neighbour's energy and draws it as text or a bar, a wrench
  click toggles the two modes, and a click passes through to the block behind
  the screen), and the `rftoolsbase:infused_diamond` /
  `rftoolsbase:infused_enderpearl` materials (8 shards around a diamond or an
  ender pearl).
- `rftoolsbase:smartwrench` (normal mode: a right-click turns a machine one
  quarter turn; a sneak right-click picks a machine up with its saved
  energy, contents and infused level on the returned item; a right-click in
  air toggles the held stack to `rftoolsbase:smartwrench_select` and back,
  carrying any selected-block component) and `rftoolsbase:filter_module` (a sneak right-click on a
  chest captures its contents into the module, a sneak right-click on a block
  adds that block as one entry, a click on its view's last slot toggles the
  mode; a plain use shows the captured Mode and entries).
- `rftoolsbase:crafting_card` (crafted x8; a plain use opens its crafting
  GUI, and closing it with a recipe in the grid stores that recipe's
  ingredients and result on the card).

## Build

Hosted only (owner ruling 2026-12-17): the whole slice pipeline runs on GitHub
Actions through `ports/tools/gh-slice.sh` on the branch
`test/github-actions-rftoolsbase` of `AdLf0208/rftools_base`, from the campaign
root:

```sh
ports/tools/gh-slice.sh prepare rftoolsbase
ports/tools/gh-slice.sh dispatch rftoolsbase
ports/tools/gh-slice.sh watch-bg rftoolsbase <run-id>
ports/tools/gh-slice.sh await rftoolsbase <run-id>
ports/tools/gh-slice.sh mirror rftoolsbase <run-id>   # logs, shots, delivered .hmod
```

The workflow runs fmt, clippy and the 93 unit tests (85 runtime + 8 glue), builds
the package twice (byte-identical), runs `cargo horizon-mod check` and
`fits --build ee172b7`, and runs the full in-game e2e with the inverted
`SELFTEST` leg; `mirror` deploys the delivered `rftoolsbase.hmod`. No local
cargo/build/test/e2e runs on the dev host.
