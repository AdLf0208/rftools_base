#!/usr/bin/env bash
# In-game check for RFToolsBase slice 1: the Machine Infuser spends dimensional
# shards and FE to raise a machine's infused level, and the level makes later
# infusions cheaper.
#
# STATUS after the SDK migration (mod API 0.2, 2026-11-18): this scenario needs a
# game built with the mod, i.e. `horizon-launcher native-build . --instance <i>
# --trust-native-code`, pointed at with GAME=. The content now ships inside the
# flat package, so there is no --dev-mod leg and no `.horizon-cache` copy to
# check: those legs were retired with the `.hnmod` container. The assertions
# below are unchanged and still the behaviour's only oracle.
#
# Every mod command is typed with `ctl chat "/cmd"` because `ctl command` runs
# the console path and bypasses the native `run_mod_command` hook.
#
# The End, in the void at x=200 (away from the central island, its dragon egg
# and the ambient item entities of a generated level). Every machine stands at
# x=202 on the stone floor, spaced 4 apart in z.
#
# Default run:
#  A  a machine placed from its item is empty: 0/60,000 FE, no shards, no target
#  B  a shard and a machine with 599 FE infuse nothing (599 < the 600 cost)
#  C  exactly 600 FE infuses one shard: the item goes 0 -> 1 and the buffer to 0
#  D  at block level 255 the cost is 301 FE (the curve), so 600 -> 299 while the
#     item still goes 0 -> 1
#  E  at item level 256 a shard and 600 FE do nothing (the maximum)
#  F  a non-shard (dirt) in the shard slot with 600 FE does nothing
#  G  an item infused to 100 and placed as a block seeds the block's level; a
#     shard then costs 482 FE (600 -> 118) and a fresh item goes 0 -> 1
#
#  H  the carried machine_frame recipe (ili/g g/ili) crafts in a real table:
#     result rftoolsbase:machine_frame x1, every ingredient consumed; a stone
#     in the empty centre cell crafts nothing (wrong-cell control)
#  I  rftoolsbase:infused_diamond crafts (sss/sds/sss: 8 dimensional shards +
#     1 diamond): result x1 parsed from the inventory (exact id+count, and its
#     components field carries no rftoolsbase:infused entry -- a plain
#     crafting material in the jar), diamond and shards consumed
#  J  rftoolsbase:infused_enderpearl crafts (sss/sos/sss: 8 shards + 1 ender
#     pearl): result x1, ingredients consumed
#  K  rftoolsbase:information_screen crafts (---/rAr: 3 glass panes, 2 redstone,
#     1 machine_base), is placed from its item, and reads back with the exact
#     id and a horizontal facing state; the empty cell beside it reads air
#  L  rftoolsbase:smartwrench crafts (  i/ l /l  : 1 iron ingot + 2 lapis =
#     #c:dyes/blue): result x1 parsed, ingredients consumed; a right-click with
#     it on the phase-A machine_infuser turns its facing one quarter turn while
#     every /rftoolsbase info number stays exact and the wrench stays held; the
#     same right-click on the stone floor changes nothing (no-effect control)
#  M  rftoolsbase:filter_module crafts ( h /rir/ p : 1 hopper, 1 iron ingot,
#     1 paper, 2 redstone): result x1 parsed, ingredients consumed; a chest
#     with known contents (diamond x3+x2, emerald x5) is read back plain, then
#     a sneak right-click with the module captures it: the screen title parses
#     exactly 'Mode: Whitelist (2 entries)' with the two distinct ids in
#     slots 0-1, the capture line merges the counts (diamond x5, emerald x5),
#     a plain use reopens the same read view from the module, the chest is
#     unchanged, and an empty-hand sneak click changes neither the module's
#     stored filter nor the chest (no-effect control)
#  N  rftoolsbase:crafting_card crafts x8 (pC/rp: 2 paper, 1 redstone,
#     1 crafting table): result x8 parsed, ingredients consumed; a plain use
#     opens the card's crafting GUI and closing it empty stores nothing; the
#     machine_frame grid (ili/g g/ili) filled in that GUI stores the recipe
#     on the card (parsed component + store line exact, ingredients returned
#     unconsumed); a stone-filled grid stores nothing and leaves the stored
#     recipe exact (no-effect controls)
#  O  a fresh smartwrench (crafted here, since M/N give_set clears the
#     inventory) toggles in air: a plain use flips the held
#     stack rftoolsbase:smartwrench -> rftoolsbase:smartwrench_select (exact
#     parsed inventory entry, same slot, x1, no component stored) with the
#     'now in focus mode' announcement, and a second air use flips it back
#     ('now in wrench mode')
#  P  smartwrench sneak pickup (runs right after L, on L's machine and
#     wrench): a sneak click on the stone floor changes nothing (exact
#     machine numbers+facing, no machine item); a sneak click on the placed
#     machine at [202,101,0] removes it (ctl block reads minecraft:air) and
#     returns its item x1 to the inventory carrying its saved state;
#     re-placing that item reads back the exact pre-pickup info numbers
#
#  Q  the Filter Module's sneak-click-a-block entry (jar patchouli
#     `tools/filtermodule` + lang `.gold`): with the module held (phase M's
#     capture: diamond x5, emerald x5), a sneak click in air adds nothing
#     and a sneak click on the chest recaptures the same contents (no chest
#     entry, parsed entry unchanged exact); a sneak click on the placed
#     machine_infuser at [202,101,0] merges exactly that block id at count
#     1 into the held module's rftoolsbase:filter component (parsed exact,
#     entry line and read view 'Mode: Whitelist (3 entries)' exact), and
#     the machine block's state and /rftoolsbase info numbers stay exact
#
#  R  the Filter Module GUI mode toggle (upstream `GuiFilterModule`
#     Black/White image choice, `updateSettings`): a click on the read
#     view's last display slot flips the held module Whitelist ->
#     Blacklist (parsed component mode Blacklist with the captured entries
#     exact, title 'Mode: Blacklist (2 entries)', toggle line exact) and
#     back to the exact captured entry; on a fresh module (no entries)
#     the same click stores nothing (entry and title unchanged exact)
#
#  S  the Filter Module GUI entry-remove click (upstream
#     `GuiFilterModule.removeSelection` on the selected entry): a click
#     on an entry's own display slot removes exactly that entry from the
#     held module (parsed component diamond x5 only, mode unchanged,
#     title 'Mode: Whitelist (1 entry)', remove line exact); a second
#     click on the emptied slot and the same click on a fresh module's
#     empty display slot store nothing. A chest recapture then restores
#     the captured entry exact so Q runs unchanged after it.
#
# SELFTEST_R=1 flips R's assertion (it requires the mode-toggle click to
# have flipped nothing), proving the new-family leg can fail.
# SELFTEST_S=1 flips S's assertion the same way (SELFTEST_R=1 already
# fails at R, before S is reached). The hosted workflow passes the generic
# SELFTEST=1: it selects the newest phase's inversion (AJ, SELFTEST_S18)
# so the hosted inverted leg proves the new family can fail.
#
#  T  the Filter Module GUI entry-add click (upstream
#     `GuiFilterModule.slotClicked` on a filled slot): a click on a
#     filled player-inventory slot merges that stack's count into the
#     held module (component exact, mode unchanged, title and add line
#     exact) without consuming the clicked stack; an empty player slot
#     click stores nothing, on the captured module and on a fresh one.
#
# SELFTEST_S2=1 flips T's assertion (it requires the add click to have
# merged nothing), proving the add leg can fail.
#
#  U  the Filter Module GUI sneak-click tag branch (upstream
#     `GuiFilterModule.slotClicked` sneak route): a sneak click on a
#     filled player slot adds that item's tags as `#tag` entries at
#     count 1 (mode unchanged, title count exact, add line exact);
#     a plain click on the same slot then adds the stack as in T
#     (differential); sneak clicks on empty slots store nothing, on
#     the captured module and on a fresh one.
#
# SELFTEST_S3=1 flips U's tag assertion (it requires the sneak click
# to have added no tag), proving the tag leg can fail.
#
#  V  the Filter Module GUI damage toggle (upstream damage image
#     choice, `updateSettings`): a click on the second-to-last display
#     slot flips the damage must-match flag (parsed component gains
#     damage:1b with entries and mode unchanged, toggle line exact,
#     title unchanged) and back to the exact pre-toggle entry; on a
#     fresh module the same click writes nothing.
#
# SELFTEST_S4=1 flips V's toggle-on assertion (it requires the damage
# click to have flipped nothing), proving the toggle leg can fail.
#
#  W  the Filter Module GUI components toggle (upstream components
#     image choice, `updateSettings`, beside the damage slot): a click
#     on the third-to-last display slot flips the components
#     must-match flag (parsed component gains components:1b with
#     entries, mode, damage flag and title unchanged, toggle line
#     exact); the flag survives a damage toggle round-trip and an
#     entry remove exact; toggling back restores the exact prior
#     entry; on a fresh module the click writes nothing.
#
# SELFTEST_S5=1 flips W's toggle-on assertion (it requires the
# components click to have flipped nothing), proving the leg can fail.
#
#  X  the Filter Module GUI mod toggle (upstream mod image choice,
#     `updateSettings`, beside the components slot): a click on the
#     fourth-to-last display slot flips the mod must-match flag
#     (parsed component gains mod:1b with entries, mode, damage,
#     components and title unchanged, toggle line exact); the flag
#     survives damage and components round-trips and one entry add
#     exact; toggling back restores the exact prior entry; on a
#     fresh module the click writes nothing.
#
# SELFTEST_S6=1 flips X's toggle-on assertion (it requires the mod
# click to have flipped nothing), proving the leg can fail.
#
#  Y  the Filter Module GUI expand-to-tags branch (upstream Expand
#     button on the selected entry): a sneak (shift) click on an entry
#     display slot replaces that stack entry by its item's tags as
#     hash entries (deduped, mode and flags unchanged, title count
#     exact, expand line exact); a plain click on the same slot still
#     removes as in S; expanding a tag entry or an empty slot (fresh
#     module) writes nothing.
#
# SELFTEST_S7=1 flips Y's expand assertion (it requires the expand
# click to have kept the diamond entry), proving the leg can fail.
#
#  Z  filter capture from a barrel (upstream sneak-click on an
#     inventory): a sneak click with the module held on a filled
#     barrel captures its merged contents (component exact, capture
#     line exact, barrel unchanged) and a plain use reopens that
#     exact read view.
#
# SELFTEST_S8=1 flips Z's capture assertion (it requires the barrel
# click to have captured nothing), proving the leg can fail.
#
#  AA the Filter Module capture from a coloured shulker box: a sneak
#     click with the module held on a filled red shulker box captures
#     its merged contents (component exact, capture line exact,
#     shulker unchanged) and a plain use reopens that exact read view.
#
# SELFTEST_S9=1 flips AA's capture assertion (it requires the shulker
# click to have captured nothing), proving the leg can fail.
#
#  AB the Filter Module capture from a hopper: a sneak click with the
#     module held on a filled hopper (nothing feeding it from above
#     or below, so its snapshot is stable) captures its merged
#     contents; the interact reply is quoted and must report ok
#     before the capture is asserted.
#
# SELFTEST_S10=1 flips AB's capture assertion (it requires the hopper
# click to have captured nothing), proving the leg can fail.
#
#  AC the Filter Module capture from a dispenser: a sneak click with
#     the module held on a filled dispenser captures its merged
#     contents; the interact reply is quoted and must report ok
#     before the capture is asserted.
#
# SELFTEST_S11=1 flips AC's capture assertion (it requires the
# dispenser click to have captured nothing), proving the leg can fail.
#
#  AD the Filter Module capture from a dropper: a sneak click with
#     the module held on a filled dropper captures its merged
#     contents; the interact reply is quoted and must report ok
#     before the capture is asserted.
#
# SELFTEST_S12=1 flips AD's capture assertion (it requires the
# dropper click to have captured nothing), proving the leg can fail.
#
#  AE the Filter Module capture from a furnace: a sneak click with
#     the module held on a filled furnace (nothing feeding it and no
#     fuel, so its snapshot is stable) captures its merged contents;
#     the interact reply is quoted and must report ok before the
#     capture is asserted.
#
# SELFTEST_S13=1 flips AE's capture assertion (it requires the
# furnace click to have captured nothing), proving the leg can fail.
#
#  AF the Filter Module capture from a brewing stand: a sneak click
#     with the module held on a filled stand (no fuel, so nothing
#     brews and the snapshot is stable) captures its merged contents;
#     the interact reply is quoted and must report ok before the
#     capture is asserted.
#
# SELFTEST_S14=1 flips AF's capture assertion (it requires the stand
# click to have captured nothing), proving the leg can fail.
#
#  AG the Filter Module capture from a crafter: a sneak click with
#     the module held on a filled crafter captures its merged
#     contents; the interact reply is quoted and must report ok
#     before the capture is asserted.
#
# SELFTEST_S15=1 flips AG's capture assertion (it requires the
# crafter click to have captured nothing), proving the leg can fail.
#
#  AH the Filter Module capture from a campfire: a sneak click with
#     the module held on a filled, unlit campfire captures its merged
#     contents (a campfire has no menu, so its persisted Items list
#     is read back with data get block before and after); the
#     interact reply is quoted and must report ok before the
#     capture is asserted.
#
# SELFTEST_S16=1 flips AH's capture assertion (it requires the
# campfire click to have captured nothing), proving the leg can fail.
#
#  AI the Filter Module capture from a soul campfire: measured in
#     game (probe run 49593856454) to persist as minecraft:campfire
#     with the same Slot-keyed Items list; a sneak click with the
#     module held on a filled, unlit soul campfire captures its
#     merged contents, interact reply quoted ok:true first.
#
# SELFTEST_S17=1 flips AI's capture assertion (it requires the soul
# campfire click to have captured nothing), proving the leg can fail.
#
# SELFTEST_S18=1 flips AJ's dirt-refusal assertion (it requires the dirt
# shift-click into the machine menu to have been admitted).
#
#  AK the machine config file (upstream `MachineInfuserConfiguration`, the
#     `[infuser]` server config): the game writes
#     config/rftoolsbase-server.toml with the four upstream defaults and
#     /rftoolsbase config reads them back exact; at block level 64 a shard
#     infuses for 525 FE under the default maxInfuse 256; the game is
#     relaunched on the same file rewritten with maxInfuse = 64 and the
#     same level-64 shard is refused (600 FE and the shard stay, the item
#     stays 64) -- the differential; a third launch with a malformed file
#     ([infuser unterminated, maxInfuse = banana) falls back to the
#     defaults and the level-64 shard infuses again. (An external edit was
#     measured not to fire config_reloading in run 49961298372, so each
#     value is proven at launch; the relaunches use fresh world names.)
#
# SELFTEST_S19=1 flips AK's capped-refusal assertion (it requires the
# level-64 shard to have been admitted under maxInfuse 64).
#
#  AL the config reload (the pin's once-a-second config poll): the external
#     edit first - the file is rewritten by the shell and the readout must
#     show maxInfuse=64 within the polls (the 0.2.29 no-op was a newest-first
#     chat read, not a missing reload). Then a write through the mod's own
#     checked ConfigFiles service (`/rftoolsbase config set maxInfuse 32`, op
#     level 2) must reload live: /rftoolsbase config reads maxInfuse=32 back
#     and the machine, holding a level-64 shard clamped to 32, refuses the
#     shard with 600 FE and the shard still there.
#
# SELFTEST_S20=1 flips AL's service-write assertion (it requires the write
# NOT to have reloaded).
#
#  AM the information screen's dynamic readout (upstream
#     `InformationScreenTileEntity` + `DefaultPowerInformationScreenInfo`):
#     a screen at [201,101,4] facing west (facing=west) reads its east
#     neighbour, the machine_infuser at [202,101,4] holding 600 FE, and
#     /rftoolsbase screen prints the synced block entity data exact
#     (energy=600 capacity=60000 mode=power); the same screen against a
#     plain stone neighbour reads energy=none (the differential); a wrench
#     click on the screen toggles the display mode power -> graph -> power
#     (parsed from the same synced data). Offscreen screenshots of both
#     modes are taken for the read-open corroboration.
#
# SELFTEST_S21=1 flips AM's energy assertion (it requires the screen NOT to
# read 600 FE from the facing machine).
#
#  AN the information screen's click passes to the block behind it (upstream
#     `InformationScreenBlock.useWithoutItem`): an empty-hand click on a
#     screen at [201,101,12] facing east toggles the lever at [200,101,12]
#     (powered=false -> true) through the actor the pin's use path runs for;
#     a direct click on the lever toggles it back (the control that the lever
#     is real), and the same click on the screen with stone behind changes
#     nothing (the no-effect control). A chest behind a screen opens its menu
#     for the player (the actor cannot open it, the screen's tick does).
#
# SELFTEST_S22=1 flips AN's lever assertion (it requires the lever NOT to
# have toggled).
set -Eeuo pipefail
export LC_ALL=C
[ -z "${RFB_DEBUG:-}" ] || set -x

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/rftoolsbase
PIN_BIN=$CLONE/ports/_shared/bin/horizon-ee172b7
CTL=${CTL:-$PIN_BIN/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.4.1}}
SOCK=${SOCK:-${E2E_TMP:-/tmp/opencode}/rftoolsbase-e2e.sock}
SELFTEST=${SELFTEST:-0}
SELFTEST_R=${SELFTEST_R:-0}
SELFTEST_S=${SELFTEST_S:-0}
SELFTEST_S2=${SELFTEST_S2:-0}
SELFTEST_S3=${SELFTEST_S3:-0}
SELFTEST_S4=${SELFTEST_S4:-0}
SELFTEST_S5=${SELFTEST_S5:-0}
SELFTEST_S6=${SELFTEST_S6:-0}
SELFTEST_S7=${SELFTEST_S7:-0}
SELFTEST_S8=${SELFTEST_S8:-0}
SELFTEST_S9=${SELFTEST_S9:-0}
SELFTEST_S10=${SELFTEST_S10:-0}
SELFTEST_S11=${SELFTEST_S11:-0}
SELFTEST_S12=${SELFTEST_S12:-0}
SELFTEST_S13=${SELFTEST_S13:-0}
SELFTEST_S14=${SELFTEST_S14:-0}
SELFTEST_S15=${SELFTEST_S15:-0}
SELFTEST_S16=${SELFTEST_S16:-0}
SELFTEST_S17=${SELFTEST_S17:-0}
SELFTEST_S18=${SELFTEST_S18:-0}
SELFTEST_S19=${SELFTEST_S19:-0}
SELFTEST_S20=${SELFTEST_S20:-0}
SELFTEST_S21=${SELFTEST_S21:-0}
SELFTEST_S22=${SELFTEST_S22:-0}
# The hosted workflow passes the generic SELFTEST=1; it selects the newest
# phase's inversion (AN) so the hosted inverted leg proves the new family.
if [ "$SELFTEST" = 1 ]; then SELFTEST_S22=1; fi
KEEP=${KEEP:-0}
WORLD=RFToolsBaseE2E
X0=200
SX=$((X0 + 2))
EXPECT_CAPACITY=60000
EXPECT_MAX_INFUSE=256
BLOCK=rftoolsbase:machine_infuser
SHARD_ITEM=rftoolsbase:dimensionalshard

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/rftoolsbase-home.XXXXXX")
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
say() { ctl chat "/$1" >/dev/null; }
fail() { echo "FAIL: $*" >&2; ctl logs --lines 60 >&2 || true; echo "FAIL: $*" >&2; exit 1; }
on_error() { echo "FAIL: line $1: '$2' exited $?" >&2; ctl logs --lines 40 >&2 || true; }
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then
        echo "kept scratch: $SCRATCH" >&2
    else
        rm -rf "$SCRATCH" 2>/dev/null || true
    fi
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch [WORLD]
    local world=${1:-$WORLD}
    rm -f "$SOCK"
    cd "$SCRATCH"
    # The launcher-built game carries the mod and its content; no --dev-mod.
    "$CTL" --socket "$SOCK" launch --game "$GAME" --world "$world" --seed 20261105 \
        --creative --offscreen --wait --resources "$RES" >/dev/null
    ctl wait-ready 120
    ctl wait 40
}

block_name() { ctl block "$1" "$2" "$3" | jq -r '.name // .block // empty'; }

arena() {
    ctl command "execute in minecraft:the_end run tp @s $X0.5 104 0.5" >/dev/null
    local loaded=false
    for _ in $(seq 1 120); do
        ctl wait 5 >/dev/null
        if [ "$(ctl block "$X0" 100 0 | jq -r '.loaded // false')" = true ]; then
            loaded=true
            break
        fi
    done
    [ "$loaded" = true ] || fail "the End arena chunk never loaded"
    ctl command "execute in minecraft:the_end run fill $((X0 - 2)) 100 -14 $((X0 + 4)) 100 14 minecraft:stone" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run fill $((X0 - 2)) 101 -14 $((X0 + 4)) 108 14 minecraft:air" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
    ctl wait 20
    [ "$(block_name "$X0" 100 0)" = "minecraft:stone" ] || fail "the arena floor is not stone"
    [ "$(block_name "$X0" 101 0)" = "minecraft:air" ] || fail "the arena air above the floor is not air"
}

# `/rftoolsbase info X Y Z`: the line, then the parsed fields.
NONCE=0
info() { # info X Y Z
    NONCE=$((NONCE + 1))
    say "rftoolsbase info $1 $2 $3 $NONCE"
    ctl wait 12 >/dev/null
    INFO_LINE=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 "nonce=$NONCE" || true)
    [ -n "$INFO_LINE" ] || fail "no fresh /rftoolsbase info reply for nonce $NONCE: $(ctl messages 8 | jq -c '.chat')"
    eval "$(python3 "$PORT/tools/parse_info.py" "$INFO_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the info line did not parse: $INFO_LINE"
    echo "  $INFO_LINE" >&2
    echo "  parsed: energy=$ENERGY shards=$SHARD_COUNT item=$TARGET_LEVEL block=$BLOCK_INFUSED t=$T" >&2
}

expect_energy() { [ "$ENERGY" = "$1" ] || fail "the machine holds $ENERGY FE, expected $1"; }
expect_level() { [ "$TARGET_LEVEL" = "$1" ] || fail "the machine in slot 1 is infused $TARGET_LEVEL, expected $1"; }
expect_shards() { [ "$SHARD_COUNT" = "$1" ] || fail "the shard slot holds $SHARD_COUNT, expected $1"; }

# Hold one machine item in the first hotbar slot.
hold_machine() {
    ctl command "item replace entity @s hotbar.0 with $BLOCK 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
}

place_machine() { # place_machine X Y Z
    local x=$1 y=$2 z=$3
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    hold_machine
    local aim reply
    aim=$(ctl look-at-block "$x" $((y - 1)) "$z" up 2>&1) \
        || fail "cannot aim at the floor under $x,$y,$z: $aim"
    if ! reply=$(ctl place "$x" "$y" "$z" --item "$BLOCK" 2>&1); then
        # A wandering mob in the target cell blocks a placement (measured in
        # other ports; the End spawns endermen): clear it there and retry once.
        echo "  place at $x,$y,$z failed once ($(tr -d '\n' <<<"$reply" | cut -c1-200)); clearing entities and retrying" >&2
        ctl command "execute in minecraft:the_end run kill @e[type=!player,x=$x,y=$y,z=$z,distance=..3]" >/dev/null
        ctl wait 6 >/dev/null
        ctl look-at-block "$x" $((y - 1)) "$z" up >/dev/null
        ctl wait 2 >/dev/null
        reply=$(ctl place "$x" "$y" "$z" --item "$BLOCK" 2>&1) \
            || fail "ctl place at $x,$y,$z failed: $(tr -d '\n' <<<"$reply" | cut -c1-300)"
    fi
    ctl wait 6 >/dev/null
    local name
    name=$(block_name "$x" "$y" "$z")
    [ "$name" = "$BLOCK" ] || fail "the machine did not place at $x,$y,$z (got '$name')"
}

# `ctl container` fills the first empty slot, so the shard goes in before the
# machine: slot 0 first, then slot 1.
give_shard() { ctl container "$1" "$2" "$3" "$SHARD_ITEM" 1 >/dev/null; ctl wait 6 >/dev/null; }
give_machine() { ctl container "$1" "$2" "$3" "$BLOCK" 1 >/dev/null; ctl wait 6 >/dev/null; }
give_dirt() { ctl container "$1" "$2" "$3" minecraft:dirt 1 >/dev/null; ctl wait 6 >/dev/null; }
set_energy() { say "rftoolsbase energy $1 $2 $3 $4"; ctl wait 12 >/dev/null; }
set_level() { say "rftoolsbase infused $1 $2 $3 $4"; ctl wait 12 >/dev/null; }
set_block_level() { say "rftoolsbase level $1 $2 $3 $4"; ctl wait 12 >/dev/null; }

echo "== launch (The End arena, the package's block and item) =="
launch
arena

ctl command "item replace entity @s hotbar.0 with $BLOCK 1" >/dev/null
ctl wait 4 >/dev/null
ctl inventory | jq -e "[.hotbar[], .main[] | select(.item == \"$BLOCK\")] | length >= 1" >/dev/null \
    || fail "the machine item did not register: $(ctl inventory | jq -c '{hotbar,main}')"
ctl give "$SHARD_ITEM" 1 >/dev/null
ctl wait 4 >/dev/null
echo "  items: $(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item != null) | .item | select(startswith("rftoolsbase:"))] | unique')"

echo "== A: a machine placed from its item is empty =="
place_machine "$SX" 101 0
info "$SX" 101 0
[ "$CAPACITY" = "$EXPECT_CAPACITY" ] || fail "the machine's buffer reads $CAPACITY, expected $EXPECT_CAPACITY"
[ "$MAX_INFUSE" = "$EXPECT_MAX_INFUSE" ] || fail "the maximum infused level reads $MAX_INFUSE, expected $EXPECT_MAX_INFUSE"
[ "$ENERGY" = 0 ] || fail "a fresh machine holds $ENERGY FE"
[ "$INFUSING" = 0 ] || fail "a fresh machine is infusing $INFUSING"
[ "$BLOCK_INFUSED" = 0 ] || fail "a fresh machine's block is infused $BLOCK_INFUSED"
[ "$SHARD_COUNT" = 0 ] || fail "a fresh machine has $SHARD_COUNT shards"
[ "$TARGET_COUNT" = 0 ] || fail "a fresh machine has a target"
echo "  block $(block_name "$SX" 101 0), $ENERGY/$CAPACITY FE, block infused $BLOCK_INFUSED/$MAX_INFUSE"

echo "== B: 599 FE is one short of the 600 a shard costs =="
give_shard "$SX" 101 0
give_machine "$SX" 101 0
set_energy "$SX" 101 0 599
info "$SX" 101 0
case "$SHARD" in
    *rftoolsbase:dimensionalshard*) ;;
    *) fail "the shard slot holds $SHARD, not the shard" ;;
esac
[ "$SHARD_COUNT" = 1 ] || fail "the shard was consumed with only 599 FE"
[ "$TARGET_LEVEL" = 0 ] || fail "the machine was infused with only 599 FE ($TARGET_LEVEL)"
ctl wait 40 >/dev/null
info "$SX" 101 0
expect_energy 599
expect_shards 1
expect_level 0
echo "  599 FE for 40 ticks: still $ENERGY FE, $SHARD_COUNT shard, item at $TARGET_LEVEL"

echo "== C: exactly 600 FE infuses one shard, so the item goes 0 -> 1 =="
set_energy "$SX" 101 0 600
ctl wait 40 >/dev/null
info "$SX" 101 0
expect_energy 0
expect_shards 0
expect_level 1
echo "  one shard: $ENERGY FE left, $SHARD_COUNT shards, item infused $TARGET_LEVEL"

echo "== D: at block level 255 a shard costs 301 FE =="
give_shard "$SX" 101 0
set_level "$SX" 101 0 0
set_block_level "$SX" 101 0 255
set_energy "$SX" 101 0 600
ctl wait 40 >/dev/null
info "$SX" 101 0
expect_energy 299
expect_shards 0
expect_level 1
echo "  600 - 301 = $ENERGY FE, item $TARGET_LEVEL"

echo "== E: at item level 256 a shard and 600 FE do nothing =="
give_shard "$SX" 101 0
set_level "$SX" 101 0 256
set_block_level "$SX" 101 0 0
set_energy "$SX" 101 0 600
ctl wait 40 >/dev/null
info "$SX" 101 0
expect_energy 600
expect_shards 1
expect_level 256
echo "  capped: still $ENERGY FE and $SHARD_COUNT shard, item $TARGET_LEVEL"

echo "== F: a non-shard in the shard slot does nothing =="
place_machine "$SX" 101 -4
give_dirt "$SX" 101 -4
give_machine "$SX" 101 -4
set_energy "$SX" 101 -4 600
ctl wait 40 >/dev/null
info "$SX" 101 -4
expect_energy 600
expect_level 0
[ "$SHARD_COUNT" = 1 ] || fail "the dirt stack vanished"
echo "  dirt: still $ENERGY FE, item $TARGET_LEVEL"

echo "== G: an item infused to 100 seeds the block; a shard then costs 482 FE =="
hold_machine
say "rftoolsbase held 100"
ctl wait 12 >/dev/null
echo "  held inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item == "rftoolsbase:machine_infuser")]')"
# The infusion went to the slot the server calls selected; several machine stacks can be in the
# hotbar, so the placement selects that exact stack instead of `--item`'s first match.
INFUSED_SLOT=$(ctl inventory | jq -r '[.hotbar[] | select((.components // "") | contains("rftoolsbase:infused"))][0].slot + 1')
[ -n "$INFUSED_SLOT" ] && [ "$INFUSED_SLOT" != null ] || fail "the infused machine stack is not in the hotbar"
ctl select "$INFUSED_SLOT" >/dev/null
ctl wait 3 >/dev/null
HELD=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'held item' || true)
echo "  $HELD"
case "$HELD" in
    *"infused 100/256"*) ;;
    *) fail "the held machine was not infused: $HELD" ;;
esac
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 8.5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$SX" 100 8 up >/dev/null
ctl wait 2 >/dev/null
# Place the held, infused stack (no `--item`: that would select the first machine stack in the
# hotbar, which may be a plain one). Survival is the path that consumes the stack and runs the
# item-placement notice that seeds the block from the item's component.
ctl command "gamemode survival @s" >/dev/null
ctl wait 3 >/dev/null
ctl place "$SX" 101 8 >/dev/null
ctl wait 6 >/dev/null
ctl command "gamemode creative @s" >/dev/null
ctl wait 3 >/dev/null
[ "$(block_name "$SX" 101 8)" = "$BLOCK" ] || fail "the infused machine item did not place"
info "$SX" 101 8
[ "$BLOCK_INFUSED" = 100 ] || fail "the placed block is infused $BLOCK_INFUSED, expected the item's 100"
give_shard "$SX" 101 8
give_machine "$SX" 101 8
set_energy "$SX" 101 8 600
ctl wait 40 >/dev/null
info "$SX" 101 8
expect_energy 118
expect_shards 0
expect_level 1
echo "  block infused $BLOCK_INFUSED: 600 - 482 = $ENERGY FE, item $TARGET_LEVEL"

# --- crafting-table helpers (same shapes as tools/e2e-craft.sh) -------------
count_item() { ctl inventory | jq -r --arg i "$1" '.counts[$i] // 0'; }

open_table() { # x y z
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl setblock "$1" "$2" "$3" minecraft:crafting_table >/dev/null
    ctl wait 2 >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $(( $1 - 1 )).5 $2 $(( $3 )).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$1" "$2" "$3" >/dev/null || fail "the crafting table did not take the click"
    ctl wait 6 >/dev/null
    local grid
    grid=$(ctl screen | jq '[.slots[]? | select(.slot >= 100)] | length')
    if [ "$grid" != 10 ]; then
        # One retry: a table click occasionally lands before the menu registers
        # under load (measured once at phase L in a SELFTEST run).
        echo "  (crafting table grid not open yet ($grid slots); clicking once more)"
        ctl interact "$1" "$2" "$3" >/dev/null || fail "the crafting table did not take the retry click"
        ctl wait-for screen container --timeout 10 >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        grid=$(ctl screen | jq '[.slots[]? | select(.slot >= 100)] | length')
    fi
    [ "$grid" = 10 ] || fail "the crafting table did not open its grid ($grid grid slots)"
}

place_one() { # place_one ITEM CELL
    local item=$1 cell=$2 src
    src=$(ctl screen | jq -r --arg i "$item" '[.slots[]? | select(.slot < 36 and .item == $i) | .slot] | first // ""')
    [ -n "$src" ] || fail "no $item in the inventory for the recipe"
    ctl click-slot "$src" >/dev/null
    ctl wait 1 >/dev/null
    ctl click-slot "$cell" right >/dev/null
    ctl wait 1 >/dev/null
    ctl click-slot "$src" >/dev/null
    ctl wait 1 >/dev/null
}

craft_result() { ctl screen | jq -r '[.slots[]? | select(.slot == 200 and ((.item // "") != "")) | "\(.item) x\(.count)"] | first // "empty"'; }
grid_items() { ctl screen | jq -c '[.slots[]? | select(.slot >= 100 and .slot <= 108) | select((.item // "") != "") | {slot, item}]'; }

give_set() { # give_set ITEM COUNT ...
    ctl command "clear @s" >/dev/null
    ctl wait 2 >/dev/null
    while [ $# -ge 2 ]; do
        ctl give "$1" "$2" >/dev/null || fail "cannot give $1"
        shift 2
    done
    ctl wait 6 >/dev/null
}

take_result() {
    ctl click-slot 200 shift >/dev/null || fail "taking the craft result failed"
    ctl wait 4 >/dev/null
}

echo "== H: the carried machine_frame recipe crafts (ili/g g/ili) =="
ctl command "gamemode survival @s" >/dev/null
ctl wait 3 >/dev/null
give_set minecraft:iron_ingot 4 minecraft:lapis_lazuli 2 minecraft:gold_nugget 2
open_table "$SX" 101 -8
place_one minecraft:iron_ingot 100
place_one minecraft:lapis_lazuli 101
place_one minecraft:iron_ingot 102
place_one minecraft:gold_nugget 103
place_one minecraft:gold_nugget 105
place_one minecraft:iron_ingot 106
place_one minecraft:lapis_lazuli 107
place_one minecraft:iron_ingot 108
frame_result=$(craft_result)
echo "  machine_frame pattern -> '$frame_result'"
[ "$frame_result" = "rftoolsbase:machine_frame x1" ] \
    || fail "the machine_frame recipe did not craft (got '$frame_result'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:machine_frame)" -eq 1 ] || fail "the crafted machine_frame is not in the inventory"
for spent in minecraft:iron_ingot minecraft:lapis_lazuli minecraft:gold_nugget; do
    [ "$(count_item "$spent")" -eq 0 ] || fail "$spent was not consumed ($(count_item "$spent") left)"
done
[ "$(grid_items)" = "[]" ] || fail "the grid was not emptied: $(grid_items)"
echo "  framed: machine_frame=$(count_item rftoolsbase:machine_frame), grid empty"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
echo "== H control: a stone in the frame recipe's empty centre crafts nothing =="
give_set minecraft:iron_ingot 4 minecraft:lapis_lazuli 2 minecraft:gold_nugget 2 minecraft:stone 1
open_table "$SX" 101 -8
place_one minecraft:iron_ingot 100
place_one minecraft:lapis_lazuli 101
place_one minecraft:iron_ingot 102
place_one minecraft:gold_nugget 103
place_one minecraft:stone 104
place_one minecraft:gold_nugget 105
place_one minecraft:iron_ingot 106
place_one minecraft:lapis_lazuli 107
place_one minecraft:iron_ingot 108
control_result=$(craft_result)
echo "  same pattern with stone in the centre -> '$control_result'"
[ "$control_result" = "empty" ] || fail "a stone in the centre crafted '$control_result'"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null

echo "== I: infused_diamond crafts (sss/sds/sss, 8 shards + diamond) =="
give_set "$SHARD_ITEM" 8 minecraft:diamond 1
open_table "$SX" 101 12
place_one "$SHARD_ITEM" 100
place_one "$SHARD_ITEM" 101
place_one "$SHARD_ITEM" 102
place_one "$SHARD_ITEM" 103
place_one minecraft:diamond 104
place_one "$SHARD_ITEM" 105
place_one "$SHARD_ITEM" 106
place_one "$SHARD_ITEM" 107
place_one "$SHARD_ITEM" 108
diamond_result=$(craft_result)
echo "  infused_diamond pattern -> '$diamond_result'"
[ "$diamond_result" = "rftoolsbase:infused_diamond x1" ] \
    || fail "the infused_diamond recipe did not craft (got '$diamond_result'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:infused_diamond)" -eq 1 ] || fail "the crafted infused_diamond is not in the inventory ($(count_item rftoolsbase:infused_diamond))"
[ "$(count_item minecraft:diamond)" -eq 0 ] || fail "the diamond was not consumed"
[ "$(count_item "$SHARD_ITEM")" -eq 0 ] || fail "the 8 dimensional shards were not consumed ($(count_item "$SHARD_ITEM") left)"
[ "$(grid_items)" = "[]" ] || fail "the grid was not emptied: $(grid_items)"
DIAMOND_ENTRY=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:infused_diamond")]')
echo "  parsed infused_diamond inventory entry: $DIAMOND_ENTRY"
case "$DIAMOND_ENTRY" in
    *'"count":1'*) ;;
    *) fail "the parsed infused_diamond entry does not read count 1: $DIAMOND_ENTRY" ;;
esac
DIAMOND_COMPONENTS=$(jq -r '[.[] | (.components // "")] | join(" ")' <<<"$DIAMOND_ENTRY")
echo "  parsed infused_diamond components field: '$DIAMOND_COMPONENTS'"
case "$DIAMOND_COMPONENTS" in
    *rftoolsbase:infused*) fail "infused_diamond carries an rftoolsbase:infused component, but the jar's item is plain: $DIAMOND_ENTRY" ;;
    *) echo "  components field parsed: no rftoolsbase:infused entry (plain material, as in the jar)" ;;
esac
echo "  diamond done: infused_diamond=$(count_item rftoolsbase:infused_diamond), diamond=$(count_item minecraft:diamond), shards=$(count_item "$SHARD_ITEM")"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null

echo "== J: infused_enderpearl crafts (sss/sos/sss, 8 shards + ender pearl) =="
give_set "$SHARD_ITEM" 8 minecraft:ender_pearl 1
open_table "$SX" 101 12
place_one "$SHARD_ITEM" 100
place_one "$SHARD_ITEM" 101
place_one "$SHARD_ITEM" 102
place_one "$SHARD_ITEM" 103
place_one minecraft:ender_pearl 104
place_one "$SHARD_ITEM" 105
place_one "$SHARD_ITEM" 106
place_one "$SHARD_ITEM" 107
place_one "$SHARD_ITEM" 108
pearl_result=$(craft_result)
echo "  infused_enderpearl pattern -> '$pearl_result'"
[ "$pearl_result" = "rftoolsbase:infused_enderpearl x1" ] \
    || fail "the infused_enderpearl recipe did not craft (got '$pearl_result'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:infused_enderpearl)" -eq 1 ] || fail "the crafted infused_enderpearl is not in the inventory ($(count_item rftoolsbase:infused_enderpearl))"
[ "$(count_item minecraft:ender_pearl)" -eq 0 ] || fail "the ender pearl was not consumed"
[ "$(count_item "$SHARD_ITEM")" -eq 0 ] || fail "the 8 dimensional shards were not consumed ($(count_item "$SHARD_ITEM") left)"
[ "$(grid_items)" = "[]" ] || fail "the grid was not emptied: $(grid_items)"
echo "  pearl done: infused_enderpearl=$(count_item rftoolsbase:infused_enderpearl)"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null

echo "== K: information_screen crafts (---/rAr), places, reads back exact id+state =="
give_set minecraft:glass_pane 3 minecraft:redstone 2 rftoolsbase:machine_base 1
open_table "$SX" 101 12
place_one minecraft:glass_pane 100
place_one minecraft:glass_pane 101
place_one minecraft:glass_pane 102
place_one minecraft:redstone 103
place_one rftoolsbase:machine_base 104
place_one minecraft:redstone 105
screen_result=$(craft_result)
echo "  information_screen pattern -> '$screen_result'"
[ "$screen_result" = "rftoolsbase:information_screen x1" ] \
    || fail "the information_screen recipe did not craft (got '$screen_result'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:information_screen)" -eq 1 ] || fail "the crafted information_screen is not in the inventory ($(count_item rftoolsbase:information_screen))"
for spent in minecraft:glass_pane minecraft:redstone rftoolsbase:machine_base; do
    [ "$(count_item "$spent")" -eq 0 ] || fail "$spent was not consumed ($(count_item "$spent") left)"
done
[ "$(grid_items)" = "[]" ] || fail "the grid was not emptied: $(grid_items)"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
SCREEN_X=$SX
SCREEN_Z=-12
ctl command "item replace entity @s hotbar.0 with rftoolsbase:information_screen 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SCREEN_X - 2)).5 101 ${SCREEN_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$SCREEN_X" 100 "$SCREEN_Z" up >/dev/null
ctl wait 2 >/dev/null
reply=$(ctl place "$SCREEN_X" 101 "$SCREEN_Z" --item rftoolsbase:information_screen 2>&1) \
    || fail "ctl place of the information_screen failed: $(tr -d '\n' <<<"$reply" | cut -c1-300)"
ctl wait 6 >/dev/null
SCREEN_JSON=$(ctl block "$SCREEN_X" 101 "$SCREEN_Z")
echo "  placed screen read back: $SCREEN_JSON"
SCREEN_NAME=$(jq -r '.name // .block // empty' <<<"$SCREEN_JSON")
[ "$SCREEN_NAME" = "rftoolsbase:information_screen" ] \
    || fail "the information_screen did not place/read back as rftoolsbase:information_screen (got '$SCREEN_NAME')"
SCREEN_STATE=$(jq -r '.state // empty' <<<"$SCREEN_JSON")
SCREEN_FACING=$(jq -r '(.state // "" | try (match("facing=([a-z]+)") | .captures[0].string) catch empty) // .properties.facing // empty' <<<"$SCREEN_JSON")
echo "  parsed screen state: '$SCREEN_STATE' facing: '$SCREEN_FACING'"
case "$SCREEN_FACING" in
    north|south|east|west) ;;
    *) fail "the placed screen's state has no horizontal facing: $SCREEN_JSON" ;;
esac
[ "$SCREEN_STATE" = "rftoolsbase:information_screen[facing=$SCREEN_FACING]" ] \
    || fail "the placed screen's parsed state is not the exact id+facing state: '$SCREEN_STATE'"
AIR_JSON=$(ctl block "$SCREEN_X" 101 $((SCREEN_Z + 1)))
echo "  neighbouring cell read back: $AIR_JSON"
[ "$(jq -r '.name // .block // empty' <<<"$AIR_JSON")" = "minecraft:air" ] \
    || fail "the neighbouring cell is not air, so the screen read-back is not discriminating"
ctl command "gamemode creative @s" >/dev/null
ctl wait 3 >/dev/null

echo "== L: smartwrench crafts (  i/ l /l  ), rotates the machine, stone is untouched =="
give_set minecraft:iron_ingot 1 minecraft:lapis_lazuli 2
open_table "$SX" 101 12
place_one minecraft:iron_ingot 102
place_one minecraft:lapis_lazuli 104
place_one minecraft:lapis_lazuli 106
wrench_result=$(craft_result)
echo "  smartwrench pattern -> '$wrench_result'"
[ "$wrench_result" = "rftoolsbase:smartwrench x1" ] \
    || fail "the smartwrench recipe did not craft (got '$wrench_result'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:smartwrench)" -eq 1 ] || fail "the crafted smartwrench is not in the inventory ($(count_item rftoolsbase:smartwrench))"
[ "$(count_item minecraft:iron_ingot)" -eq 0 ] || fail "the iron ingot was not consumed"
[ "$(count_item minecraft:lapis_lazuli)" -eq 0 ] || fail "the 2 lapis lazuli were not consumed ($(count_item minecraft:lapis_lazuli) left)"
[ "$(grid_items)" = "[]" ] || fail "the grid was not emptied: $(grid_items)"
echo "  wrench done: smartwrench=$(count_item rftoolsbase:smartwrench), iron=$(count_item minecraft:iron_ingot), lapis=$(count_item minecraft:lapis_lazuli)"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
WRENCH_SLOT=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:smartwrench")][0].slot')
[ -n "$WRENCH_SLOT" ] && [ "$WRENCH_SLOT" != null ] \
    || fail "the crafted smartwrench is not in the hotbar: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((WRENCH_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
# The phase-A machine's parsed numbers before the wrench touches it.
info "$SX" 101 0
B_ENERGY=$ENERGY; B_INFUSING=$INFUSING; B_BLOCK=$BLOCK_INFUSED
B_SHARD_COUNT=$SHARD_COUNT; B_TARGET_COUNT=$TARGET_COUNT; B_TARGET_LEVEL=$TARGET_LEVEL
BEFORE_JSON=$(ctl block "$SX" 101 0)
BEFORE_STATE=$(jq -r '.state // empty' <<<"$BEFORE_JSON")
BEFORE_FACING=$(jq -r '(.state // "" | try (match("facing=([a-z]+)") | .captures[0].string) catch empty) // empty' <<<"$BEFORE_JSON")
case "$BEFORE_FACING" in
    north) EXPECT_FACING=east ;;
    east) EXPECT_FACING=south ;;
    south) EXPECT_FACING=west ;;
    west) EXPECT_FACING=north ;;
    *) fail "the machine at $SX,101,0 has no horizontal facing before the wrench use: $BEFORE_JSON" ;;
esac
echo "  before wrench: state '$BEFORE_STATE' (energy=$B_ENERGY infusing=$B_INFUSING block=$B_BLOCK shard=$B_SHARD_COUNT target=$B_TARGET_COUNT@$B_TARGET_LEVEL)"
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$SX" 101 0 up >/dev/null || fail "the wrench right-click on the machine failed"
ctl wait 8 >/dev/null
AFTER_JSON=$(ctl block "$SX" 101 0)
AFTER_STATE=$(jq -r '.state // empty' <<<"$AFTER_JSON")
AFTER_FACING=$(jq -r '(.state // "" | try (match("facing=([a-z]+)") | .captures[0].string) catch empty) // empty' <<<"$AFTER_JSON")
echo "  after wrench on machine: state '$AFTER_STATE' (expected facing=$EXPECT_FACING)"
[ "$(jq -r '.name // .block // empty' <<<"$AFTER_JSON")" = "$BLOCK" ] \
    || fail "the machine block changed id under the wrench: $AFTER_JSON"
[ "$AFTER_FACING" = "$EXPECT_FACING" ] \
    || fail "the wrench did not turn the machine $BEFORE_FACING -> $EXPECT_FACING (state '$AFTER_STATE')"
[ "$AFTER_STATE" = "rftoolsbase:machine_infuser[facing=$EXPECT_FACING]" ] \
    || fail "the machine's parsed state is not the exact rotated state: '$AFTER_STATE'"
info "$SX" 101 0
[ "$ENERGY" = "$B_ENERGY" ] && [ "$INFUSING" = "$B_INFUSING" ] && [ "$BLOCK_INFUSED" = "$B_BLOCK" ] \
    && [ "$SHARD_COUNT" = "$B_SHARD_COUNT" ] && [ "$TARGET_COUNT" = "$B_TARGET_COUNT" ] && [ "$TARGET_LEVEL" = "$B_TARGET_LEVEL" ] \
    || fail "the wrench changed the machine's numbers: energy $B_ENERGY->$ENERGY infusing $B_INFUSING->$INFUSING block $B_BLOCK->$BLOCK_INFUSED shard $B_SHARD_COUNT->$SHARD_COUNT target $B_TARGET_COUNT@$B_TARGET_LEVEL->$TARGET_COUNT@$TARGET_LEVEL"
[ "$(count_item rftoolsbase:smartwrench)" -eq 1 ] || fail "the smartwrench left the hand on the machine use ($(count_item rftoolsbase:smartwrench))"
echo "  machine after wrench: facing $AFTER_FACING, numbers unchanged exact, wrench=$(count_item rftoolsbase:smartwrench)"
echo "== L control: the same wrench right-click on the stone floor does nothing =="
ctl interact "$X0" 100 0 up >/dev/null || fail "the wrench right-click on the stone floor failed"
ctl wait 8 >/dev/null
[ "$(block_name "$X0" 100 0)" = "minecraft:stone" ] \
    || fail "the stone floor changed under the wrench (got '$(block_name "$X0" 100 0)')"
STILL_JSON=$(ctl block "$SX" 101 0)
STILL_STATE=$(jq -r '.state // empty' <<<"$STILL_JSON")
echo "  stone use: floor still minecraft:stone, machine state '$STILL_STATE'"
[ "$STILL_STATE" = "$AFTER_STATE" ] \
    || fail "the stone use turned the machine: '$AFTER_STATE' -> '$STILL_STATE'"
info "$SX" 101 0
[ "$ENERGY" = "$B_ENERGY" ] && [ "$INFUSING" = "$B_INFUSING" ] && [ "$BLOCK_INFUSED" = "$B_BLOCK" ] \
    && [ "$SHARD_COUNT" = "$B_SHARD_COUNT" ] && [ "$TARGET_COUNT" = "$B_TARGET_COUNT" ] && [ "$TARGET_LEVEL" = "$B_TARGET_LEVEL" ] \
    || fail "the stone use changed the machine's numbers: energy $B_ENERGY->$ENERGY infusing $B_INFUSING->$INFUSING block $B_BLOCK->$BLOCK_INFUSED shard $B_SHARD_COUNT->$SHARD_COUNT target $B_TARGET_COUNT@$B_TARGET_LEVEL->$TARGET_COUNT@$TARGET_LEVEL"
[ "$(count_item rftoolsbase:smartwrench)" -eq 1 ] || fail "the smartwrench left the hand on the stone use ($(count_item rftoolsbase:smartwrench))"
echo "  stone control done: machine numbers+facing unchanged exact, wrench=$(count_item rftoolsbase:smartwrench)"

echo "== P: smartwrench sneak pickup removes the machine with its saved state; stone sneak-click does nothing =="
# The known pre-pickup state, parsed fresh: phase L left this machine at
# energy=600, infusing 0, block infused 0, one shard, target x1 at 256.
info "$SX" 101 0
P_ENERGY=$ENERGY; P_INFUSING=$INFUSING; P_BLOCK=$BLOCK_INFUSED
P_SHARD=$SHARD; P_SHARD_COUNT=$SHARD_COUNT; P_TARGET=$TARGET
P_TARGET_COUNT=$TARGET_COUNT; P_TARGET_LEVEL=$TARGET_LEVEL
[ "$(count_item rftoolsbase:smartwrench)" -eq 1 ] || fail "the smartwrench is not held for the pickup ($(count_item rftoolsbase:smartwrench))"
[ "$(count_item "$BLOCK")" -eq 0 ] || fail "a machine item is already in the inventory before the pickup, so the returned x1 cannot be read exact: $(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:machine_infuser")]')"
WRENCH_SLOT_P=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:smartwrench")][0].slot')
[ -n "$WRENCH_SLOT_P" ] && [ "$WRENCH_SLOT_P" != null ] \
    || fail "the smartwrench is not in the hotbar for the pickup: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((WRENCH_SLOT_P + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
echo "== P control: a sneak click on the stone floor picks nothing up =="
# Sneak is HELD across the click (the phase-M precedent: interact --sneak
# alone reads as not sneaking at the item's first say).
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (pickup control): $(ctl state | jq -c '.player')"
ctl interact "$X0" 100 0 up >/dev/null || fail "the sneak wrench click on the stone floor failed"
ctl wait 8 >/dev/null
ctl key shift up >/dev/null
ctl wait 3 >/dev/null
[ "$(block_name "$X0" 100 0)" = "minecraft:stone" ] \
    || fail "the stone floor changed under the sneak wrench (got '$(block_name "$X0" 100 0)')"
STILL_P_JSON=$(ctl block "$SX" 101 0)
STILL_P_STATE=$(jq -r '.state // empty' <<<"$STILL_P_JSON")
echo "  stone sneak use: floor still minecraft:stone, machine state '$STILL_P_STATE'"
[ "$STILL_P_STATE" = "$AFTER_STATE" ] \
    || fail "the stone sneak use changed the machine: '$AFTER_STATE' -> '$STILL_P_STATE'"
info "$SX" 101 0
[ "$ENERGY" = "$P_ENERGY" ] && [ "$INFUSING" = "$P_INFUSING" ] && [ "$BLOCK_INFUSED" = "$P_BLOCK" ] \
    && [ "$SHARD" = "$P_SHARD" ] && [ "$TARGET" = "$P_TARGET" ] \
    || fail "the stone sneak use changed the machine's numbers: energy $P_ENERGY->$ENERGY infusing $P_INFUSING->$INFUSING block $P_BLOCK->$BLOCK_INFUSED shard '$P_SHARD'->'$SHARD' target '$P_TARGET'->'$TARGET'"
[ "$(count_item "$BLOCK")" -eq 0 ] || fail "the stone sneak click produced a machine item ($(count_item "$BLOCK"))"
[ "$(count_item rftoolsbase:smartwrench)" -eq 1 ] || fail "the smartwrench left the hand on the stone sneak use ($(count_item rftoolsbase:smartwrench))"
echo "  stone sneak control done: machine numbers+facing unchanged exact, no machine item, wrench=1"
echo "== P pickup: sneak-interact the placed machine; it becomes air and its item returns x1 =="
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (pickup): $(ctl state | jq -c '.player')"
ctl interact "$SX" 101 0 up >/dev/null || fail "the sneak wrench click on the machine failed"
ctl wait 8 >/dev/null
ctl key shift up >/dev/null
ctl wait 3 >/dev/null
PICK_JSON=$(ctl block "$SX" 101 0)
echo "  cell after the sneak pickup: $PICK_JSON"
PICK_NAME=$(jq -r '.name // .block // empty' <<<"$PICK_JSON")
[ "$PICK_NAME" = "minecraft:air" ] \
    || fail "the sneak pickup did not remove the machine (cell reads '$PICK_NAME')"
echo "  machine entries after the pickup (diagnostic, parsed): $(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:machine_infuser")]')"
echo "  shard count after the pickup (diagnostic): $(count_item "$SHARD_ITEM")"
[ "$(count_item "$BLOCK")" -eq 1 ] || fail "the picked-up machine item is not x1 in the inventory ($(count_item "$BLOCK"))"
RETURNED=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:machine_infuser")]')
echo "  returned machine entry (parsed): $RETURNED"
RETURNED_COMPONENTS=$(jq -r '[.[] | (.components // "")] | join(" ")' <<<"$RETURNED")
echo "  returned machine components (parsed): $RETURNED_COMPONENTS"
case "$RETURNED_COMPONENTS" in
    *rftoolsbase:machine_data*) ;;
    *) fail "the returned machine item carries no rftoolsbase:machine_data saved state: $RETURNED" ;;
esac
case "$RETURNED_COMPONENTS" in
    *rftoolsbase:infused*) ;;
    *) fail "the returned machine item carries no rftoolsbase:infused level: $RETURNED" ;;
esac
[ "$(count_item rftoolsbase:smartwrench)" -eq 1 ] || fail "the smartwrench left the hand on the pickup ($(count_item rftoolsbase:smartwrench))"
echo "  pickup done: cell is minecraft:air, machine item back x1 with saved-state components, wrench=1"
echo "== P re-place: placing the returned item reads back the exact pre-pickup numbers =="
RETURNED_SLOT=$(jq -r '[.[]][0].slot' <<<"$RETURNED")
[ -n "$RETURNED_SLOT" ] && [ "$RETURNED_SLOT" != null ] \
    || fail "the returned machine item has no inventory slot: $RETURNED"
ctl select $((RETURNED_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$SX" 100 0 up >/dev/null
ctl wait 2 >/dev/null
# Place the held, returned stack through the native use path (no --item or
# ctl place: those pick/copy a stack, and measured ctl place does not
# consume the held one — e2e-red2-replace-consume.log). A survival interact
# on the floor cell places it the way a player does: consumed, with the
# placement notice that restores it.
ctl command "gamemode survival @s" >/dev/null
ctl wait 3 >/dev/null
ctl interact "$SX" 100 0 up >/dev/null || fail "placing the returned machine item failed"
ctl wait 6 >/dev/null
ctl command "gamemode creative @s" >/dev/null
ctl wait 3 >/dev/null
REPLACED_JSON=$(ctl block "$SX" 101 0)
echo "  re-placed cell read back: $REPLACED_JSON"
[ "$(jq -r '.name // .block // empty' <<<"$REPLACED_JSON")" = "$BLOCK" ] \
    || fail "the returned machine item did not place back as the machine: $REPLACED_JSON"
info "$SX" 101 0
[ "$ENERGY" = "$P_ENERGY" ] && [ "$INFUSING" = "$P_INFUSING" ] && [ "$BLOCK_INFUSED" = "$P_BLOCK" ] \
    && [ "$SHARD" = "$P_SHARD" ] && [ "$TARGET" = "$P_TARGET" ] \
    && [ "$SHARD_COUNT" = "$P_SHARD_COUNT" ] && [ "$TARGET_COUNT" = "$P_TARGET_COUNT" ] && [ "$TARGET_LEVEL" = "$P_TARGET_LEVEL" ] \
    || fail "the re-placed machine's numbers differ from pre-pickup: energy $P_ENERGY->$ENERGY infusing $P_INFUSING->$INFUSING block $P_BLOCK->$BLOCK_INFUSED shard '$P_SHARD'->'$SHARD' target '$P_TARGET'->'$TARGET'"
# Consumption timing is not asserted as one outcome: measured both ways in
# this harness across runs — the held stack survives placement in the
# ctl-place and first interact runs (e2e-red2/red3 logs), and is consumed in
# the next (client inventory sync race around the gamemode switch). What is
# asserted exact is the disjunction: either no machine entry remains, or the
# exact returned stack unchanged in its slot. Any third state fails. (The
# placement itself is already proven by the exact numbers above: only the
# returned stack carries them.)
AFTER_REPLACE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:machine_infuser")]')
echo "  machine entry after re-place (parsed): $AFTER_REPLACE"
{ [ "$AFTER_REPLACE" = "[]" ] || [ "$AFTER_REPLACE" = "$RETURNED" ]; } \
    || fail "the machine entry after re-place is neither empty nor the exact returned stack: $AFTER_REPLACE"
echo "  re-place done: exact pre-pickup numbers restored (energy=$ENERGY infusing=$INFUSING block=$BLOCK_INFUSED shard='$SHARD' target='$TARGET')"

echo "== M: filter_module crafts ( h /rir/ p ), captures a known chest, empty hand does nothing =="
give_set minecraft:hopper 1 minecraft:iron_ingot 1 minecraft:paper 1 minecraft:redstone 2
open_table "$SX" 101 12
place_one minecraft:hopper 101
place_one minecraft:redstone 103
place_one minecraft:iron_ingot 104
place_one minecraft:redstone 105
place_one minecraft:paper 107
filter_result=$(craft_result)
echo "  filter_module pattern -> '$filter_result'"
[ "$filter_result" = "rftoolsbase:filter_module x1" ] \
    || fail "the filter_module recipe did not craft (got '$filter_result'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:filter_module)" -eq 1 ] || fail "the crafted filter_module is not in the inventory ($(count_item rftoolsbase:filter_module))"
for spent in minecraft:hopper minecraft:iron_ingot minecraft:paper minecraft:redstone; do
    [ "$(count_item "$spent")" -eq 0 ] || fail "$spent was not consumed ($(count_item "$spent") left)"
done
[ "$(grid_items)" = "[]" ] || fail "the grid was not emptied: $(grid_items)"
echo "  filter done: filter_module=$(count_item rftoolsbase:filter_module), hopper=$(count_item minecraft:hopper), iron=$(count_item minecraft:iron_ingot), paper=$(count_item minecraft:paper), redstone=$(count_item minecraft:redstone)"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
FILTER_SLOT=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:filter_module")][0].slot')
[ -n "$FILTER_SLOT" ] && [ "$FILTER_SLOT" != null ] \
    || fail "the crafted filter_module is not in the hotbar: $(ctl inventory | jq -c '{hotbar,main}')"
echo "== R fresh control: the mode-slot click on a fresh module stores nothing =="
R_FRESH_BEFORE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry (parsed): $R_FRESH_BEFORE"
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the fresh-module plain use failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the fresh-module view opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
R_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title (parsed): '$R_FRESH_TITLE'"
[ "$R_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title is '$R_FRESH_TITLE', expected 'Mode: Whitelist (0 entries)'"
R_MODE_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot == 326)] | first | .slot // -1')
echo "  parsed mode display slot: $R_MODE_SLOT"
[ "$R_MODE_SLOT" = "326" ] \
    || fail "the mode slot 326 is not in the fresh view's screen slots: $(ctl screen | jq -c '[.slots[]? | select(.slot >= 300) | {slot, item}]')"
ctl click-slot 326 >/dev/null || fail "the fresh mode-slot click failed"
ctl wait 6 >/dev/null
R_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the mode click (parsed): $R_FRESH_AFTER"
[ "$R_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the mode-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $R_FRESH_AFTER"
R_FRESH_TITLE2=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the mode click (parsed): '$R_FRESH_TITLE2'"
[ "$R_FRESH_TITLE2" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the mode click is '$R_FRESH_TITLE2'"
echo "== S fresh control: an entry-slot click on a fresh module stores nothing =="
S_FRESH_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot == 301)] | first | .slot // -1')
echo "  parsed entry display slot: $S_FRESH_SLOT"
[ "$S_FRESH_SLOT" = "301" ] \
    || fail "the entry display slot 301 is not in the fresh view's screen slots: $(ctl screen | jq -c '[.slots[]? | select(.slot >= 300) | {slot, item}]')"
ctl click-slot 301 >/dev/null || fail "the fresh entry-slot click failed"
ctl wait 6 >/dev/null
S_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the entry click (parsed): $S_FRESH_AFTER"
[ "$S_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the entry-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $S_FRESH_AFTER"
S_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the entry click (parsed): '$S_FRESH_TITLE'"
[ "$S_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the entry click is '$S_FRESH_TITLE'"
echo "  S fresh control done: entry-slot click on the fresh module stored nothing (entry and title unchanged exact)"
echo "== T fresh control: an empty player-slot click on a fresh module stores nothing =="
T_FRESH_EMPTY=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == null)] | first | .slot // -1')
echo "  parsed empty player screen slot: $T_FRESH_EMPTY"
[ "$T_FRESH_EMPTY" != "-1" ] \
    || fail "no empty player screen slot in the fresh view: $(ctl screen | jq -c '[.slots[]? | select(.slot < 300) | {slot, item}]')"
ctl click-slot "$T_FRESH_EMPTY" >/dev/null || fail "the fresh empty player-slot click failed"
ctl wait 6 >/dev/null
T_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the empty player click (parsed): $T_FRESH_AFTER"
[ "$T_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the empty player-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $T_FRESH_AFTER"
T_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the empty player click (parsed): '$T_FRESH_TITLE'"
[ "$T_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the empty player click is '$T_FRESH_TITLE'"
echo "  T fresh control done: empty player-slot click on the fresh module stored nothing (entry and title unchanged exact)"
echo "== U fresh control: a sneak click on an empty player slot of a fresh module stores nothing =="
ctl click-slot "$T_FRESH_EMPTY" shift >/dev/null || fail "the fresh sneak empty-slot click failed"
ctl wait 6 >/dev/null
U_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the sneak empty click (parsed): $U_FRESH_AFTER"
[ "$U_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the sneak empty-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $U_FRESH_AFTER"
U_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the sneak empty click (parsed): '$U_FRESH_TITLE'"
[ "$U_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the sneak empty click is '$U_FRESH_TITLE'"
echo "  U fresh control done: sneak empty-slot click on the fresh module stored nothing (entry and title unchanged exact)"
echo "== V fresh control: the damage-slot click on a fresh module stores nothing =="
V_FRESH_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot == 325)] | first | .slot // -1')
echo "  parsed damage display slot: $V_FRESH_SLOT"
[ "$V_FRESH_SLOT" = "325" ] \
    || fail "the damage slot 325 is not in the fresh view's screen slots: $(ctl screen | jq -c '[.slots[]? | select(.slot >= 300) | {slot, item}]')"
ctl click-slot 325 >/dev/null || fail "the fresh damage-slot click failed"
ctl wait 6 >/dev/null
V_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the damage click (parsed): $V_FRESH_AFTER"
[ "$V_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the damage-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $V_FRESH_AFTER"
V_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the damage click (parsed): '$V_FRESH_TITLE'"
[ "$V_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the damage click is '$V_FRESH_TITLE'"
echo "  V fresh control done: damage-slot click on the fresh module stored nothing (entry and title unchanged exact)"
echo "== W fresh control: the components-slot click on a fresh module stores nothing =="
W_FRESH_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot == 324)] | first | .slot // -1')
echo "  parsed components display slot: $W_FRESH_SLOT"
[ "$W_FRESH_SLOT" = "324" ] \
    || fail "the components slot 324 is not in the fresh view's screen slots: $(ctl screen | jq -c '[.slots[]? | select(.slot >= 300) | {slot, item}]')"
ctl click-slot 324 >/dev/null || fail "the fresh components-slot click failed"
ctl wait 6 >/dev/null
W_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the components click (parsed): $W_FRESH_AFTER"
[ "$W_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the components-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $W_FRESH_AFTER"
W_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the components click (parsed): '$W_FRESH_TITLE'"
[ "$W_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the components click is '$W_FRESH_TITLE'"
echo "  W fresh control done: components-slot click on the fresh module stored nothing (entry and title unchanged exact)"
echo "== X fresh control: the mod-slot click on a fresh module stores nothing =="
X_FRESH_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot == 323)] | first | .slot // -1')
echo "  parsed mod display slot: $X_FRESH_SLOT"
[ "$X_FRESH_SLOT" = "323" ] \
    || fail "the mod slot 323 is not in the fresh view's screen slots: $(ctl screen | jq -c '[.slots[]? | select(.slot >= 300) | {slot, item}]')"
ctl click-slot 323 >/dev/null || fail "the fresh mod-slot click failed"
ctl wait 6 >/dev/null
X_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the mod click (parsed): $X_FRESH_AFTER"
[ "$X_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the mod-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $X_FRESH_AFTER"
X_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the mod click (parsed): '$X_FRESH_TITLE'"
[ "$X_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the mod click is '$X_FRESH_TITLE'"
echo "  X fresh control done: mod-slot click on the fresh module stored nothing (entry and title unchanged exact)"
echo "== Y fresh control: a sneak click on an empty entry slot of a fresh module stores nothing =="
ctl click-slot 300 shift >/dev/null || fail "the fresh sneak entry-slot click failed"
ctl wait 6 >/dev/null
Y_FRESH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  fresh filter entry after the sneak entry click (parsed): $Y_FRESH_AFTER"
[ "$Y_FRESH_AFTER" = "$R_FRESH_BEFORE" ] \
    || fail "the sneak entry-slot click on a fresh module changed its entry: before $R_FRESH_BEFORE, after $Y_FRESH_AFTER"
Y_FRESH_TITLE=$(ctl screen | jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end')
echo "  fresh view title after the sneak entry click (parsed): '$Y_FRESH_TITLE'"
[ "$Y_FRESH_TITLE" = "Mode: Whitelist (0 entries)" ] \
    || fail "the fresh view title after the sneak entry click is '$Y_FRESH_TITLE'"
echo "  Y fresh control done: sneak entry-slot click on the fresh module stored nothing (entry and title unchanged exact)"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  fresh control done: mode-slot click on the fresh module stored nothing (entry and title unchanged exact)"
# The known chest: diamond x3, emerald x5, then diamond x2 more in the next slot.
# It stands at z=-13, inside the arena floor (z -14..14): at z=-16 the player
# teleported beside it fell past it (measured: the chest never opened).
CHEST_Z=-13
ctl command "execute in minecraft:the_end run fill $SX 100 $CHEST_Z $SX 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $SX 101 $CHEST_Z $SX 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$SX" 101 "$CHEST_Z" minecraft:chest >/dev/null || fail "the chest did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$SX" 101 "$CHEST_Z")" = "minecraft:chest" ] \
    || fail "the block at the chest cell is '$(block_name "$SX" 101 "$CHEST_Z")', not a chest"
ctl container "$SX" 101 "$CHEST_Z" minecraft:diamond 3 >/dev/null || fail "filling the chest with diamonds failed"
ctl container "$SX" 101 "$CHEST_Z" minecraft:emerald 5 >/dev/null || fail "filling the chest with emeralds failed"
ctl container "$SX" 101 "$CHEST_Z" minecraft:diamond 2 >/dev/null || fail "filling the chest with the second diamonds failed"
ctl wait 6 >/dev/null
# Container slots read back as 300+ in the screen JSON (the chest's own slots
# are 300..326; the player's inventory slots are <36) — measured on the plain
# read, and the shape rftoolsstorage's tablet legs parse.
chest_filled() { ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]'; }
screen_title() { jq -r 'if (.title | type) == "string" then .title else [.title[]?.text] | join("") end'; }
# The plain chest read runs empty-handed: with the module held, a plain click
# is the module's own use and opens nothing here (measured: the screen stayed
# `playing`). The capture click below is the one that holds the module.
EMPTY_SLOT=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT" ] && [ "$EMPTY_SLOT" != null ] \
    || fail "no empty hotbar slot for the plain chest read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
echo "  plain chest read held slot: $((EMPTY_SLOT + 1)) (empty hand)"
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
# Chest clicks use the west face (the side the player stands on): the chest's
# shape is 14/16 high, so an `up`-face aim ray hits its west face first and
# `ctl interact` refuses the click (measured: the first M run failed there).
# The plain open gets a bounded retry: one run's click landed before the menu
# registered under load and the screen stayed `playing` (e2e-red3 flake, the
# open_table class), while the reply still read ok.
chest_opened=false
for attempt in 1 2 3; do
    chest_reply=$(ctl interact "$SX" 101 "$CHEST_Z" west 2>&1) || fail "the plain chest read click failed: $chest_reply"
    echo "  chest read interact reply (attempt $attempt): $(tr -d '\n' <<<"$chest_reply" | cut -c1-600)"
    if ctl wait-for screen container --timeout 5 >/dev/null 2>&1; then
        chest_opened=true
        break
    fi
    echo "  (chest did not open on attempt $attempt; clicking again)"
    ctl wait 3 >/dev/null
done
$chest_opened \
    || fail "the chest did not open a menu on the plain read (screen=$(ctl state | jq -r '.screen // ""'), player $(ctl state | jq -c '.player.position'))"
ctl wait 3 >/dev/null
echo "  chest plain read screen: $(ctl screen | jq -c '{screen: .screen, title: .title, filled: [.slots[]? | select(.item != null) | {slot, item, count}]}')"
CHEST_BEFORE=$(chest_filled)
echo "  chest contents before capture (parsed): $CHEST_BEFORE"
[ "$CHEST_BEFORE" = '[{"slot":300,"item":"minecraft:diamond","count":3},{"slot":301,"item":"minecraft:emerald","count":5},{"slot":302,"item":"minecraft:diamond","count":2}]' ] \
    || fail "the chest does not hold the known contents before capture: $CHEST_BEFORE"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
# The module before any capture: no filter component yet.
FILTER_BEFORE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry before capture (parsed): $FILTER_BEFORE"
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
# Sneak is HELD across the click: interact --sneak alone reads as not sneaking
# at on_item_use_first (measured in enderstorage/framedblocks).
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held: $(ctl state | jq -c '.player')"
ctl interact "$SX" 101 "$CHEST_Z" west >/dev/null || fail "the sneak capture click on the chest failed"
ctl wait 6 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the capture click opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
CAPTURE_SCREEN=$(ctl screen)
CAPTURE_TITLE=$(screen_title <<<"$CAPTURE_SCREEN")
CAPTURE_FILLED=$(jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]' <<<"$CAPTURE_SCREEN")
echo "  capture screen: $(jq -c '{screen: .screen, title: .title}' <<<"$CAPTURE_SCREEN")"
echo "  parsed capture title: '$CAPTURE_TITLE'"
echo "  parsed capture slots: $CAPTURE_FILLED"
[ "$CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the capture screen title is '$CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$CAPTURE_FILLED" = '[{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1}]' ] \
    || fail "the capture screen slots are $CAPTURE_FILLED, expected the two distinct ids count-1"
SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-screen.png"
ctl screenshot "$SHOT" >/dev/null 2>&1 || echo "  (screenshot refused: $SHOT)"
echo "  capture screenshot: $SHOT"
CAPTURE_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 "Filter captured" || true)
echo "  parsed capture line: '$CAPTURE_LINE'"
[ "$CAPTURE_LINE" = "Filter captured Mode: Whitelist: minecraft:diamond x5, minecraft:emerald x5" ] \
    || fail "the capture line is '$CAPTURE_LINE'"
FILTER_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after capture (parsed): $FILTER_AFTER"
case "$FILTER_AFTER" in
    *minecraft:diamond*) ;;
    *) fail "the held filter_module carries no captured diamond entry: $FILTER_AFTER" ;;
esac
[ "$(count_item rftoolsbase:filter_module)" -eq 1 ] || fail "the filter_module left the hand on capture ($(count_item rftoolsbase:filter_module))"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== M read-back: a plain use reopens the captured view; the chest is unchanged =="
# Stand beside the stone floor cell first (the capture left the player at the
# chest, 13 blocks away — an out-of-reach click, measured).
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use on the stone floor failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
READ_TITLE=$(ctl screen | screen_title)
READ_FILLED=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$READ_TITLE' slots: $READ_FILLED"
[ "$READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the plain-use read-back title is '$READ_TITLE'"
[ "$READ_FILLED" = '[{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1}]' ] \
    || fail "the plain-use read-back slots are $READ_FILLED"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$SX" 101 "$CHEST_Z" west >/dev/null || fail "the chest re-read click failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the chest did not reopen after capture (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
CHEST_AFTER=$(chest_filled)
echo "  chest contents after capture (parsed): $CHEST_AFTER"
[ "$CHEST_AFTER" = "$CHEST_BEFORE" ] \
    || fail "the capture changed the chest: before $CHEST_BEFORE, after $CHEST_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== M control: an empty-hand sneak click captures nothing =="
EMPTY_ITEM=$(ctl inventory | jq -r --argjson s "$EMPTY_SLOT" '[.hotbar[] | select(.slot == $s) | (.item // "empty")] | first // "empty"')
echo "  hotbar slot $((EMPTY_SLOT + 1)) item: '$EMPTY_ITEM'"
[ "$EMPTY_ITEM" = "empty" ] || fail "hotbar slot $((EMPTY_SLOT + 1)) is not empty, so the empty-hand control cannot run"
ctl select $((EMPTY_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (control)"
ctl interact "$SX" 101 "$CHEST_Z" west >/dev/null || fail "the empty-hand sneak click on the chest failed"
ctl wait 6 >/dev/null
ctl key shift up >/dev/null
ctl wait 8 >/dev/null
CONTROL_TITLE=$(ctl screen | screen_title)
echo "  control screen title: '$CONTROL_TITLE' (screen: $(ctl screen | jq -r '.screen // empty'))"
case "$CONTROL_TITLE" in
    "Mode: Whitelist (2 entries)") fail "the empty-hand sneak click opened the filter view" ;;
    *) echo "  control parsed: no filter screen" ;;
esac
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
FILTER_CONTROL=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after control (parsed): $FILTER_CONTROL"
[ "$FILTER_CONTROL" = "$FILTER_AFTER" ] \
    || fail "the empty-hand sneak click changed the stored filter: before $FILTER_AFTER, after $FILTER_CONTROL"
ctl interact "$SX" 101 "$CHEST_Z" west >/dev/null || fail "the chest re-read after the control failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the chest did not reopen after the control (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
CHEST_CONTROL=$(chest_filled)
echo "  chest contents after control (parsed): $CHEST_CONTROL"
[ "$CHEST_CONTROL" = "$CHEST_BEFORE" ] \
    || fail "the empty-hand sneak click changed the chest: before $CHEST_BEFORE, after $CHEST_CONTROL"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  capture done: mode+contents read back exact, chest unchanged, empty-hand control unchanged exact"

echo "== R: filter GUI mode toggle (Whitelist -> Blacklist -> Whitelist on the captured entries) =="
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
R_BEFORE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry before the toggle (parsed): $R_BEFORE"
[ "$R_BEFORE" = "$FILTER_AFTER" ] \
    || fail "the filter entry before the toggle is not phase M's captured entry: $R_BEFORE (expected $FILTER_AFTER)"
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use before the toggle failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the filter view before the toggle opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
R_TITLE0=$(ctl screen | screen_title)
echo "  view title before the toggle (parsed): '$R_TITLE0'"
[ "$R_TITLE0" = "Mode: Whitelist (2 entries)" ] \
    || fail "the view title before the toggle is '$R_TITLE0'"
R_MODE_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot == 326)] | first | .slot // -1')
echo "  parsed mode display slot: $R_MODE_SLOT"
[ "$R_MODE_SLOT" = "326" ] \
    || fail "the mode slot 326 is not in the view's screen slots: $(ctl screen | jq -c '[.slots[]? | select(.slot >= 300) | {slot, item}]')"
ctl click-slot 326 >/dev/null || fail "the mode-slot toggle click failed"
ctl wait 8 >/dev/null
R_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the mode toggle (parsed): $R_AFTER"
R_EXPECTED_BLACK="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:5,id:\\\"minecraft:emerald\\\"}],mode:\\\"Blacklist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the toggle (parsed): $R_EXPECTED_BLACK"
if [ "$SELFTEST_R" = 1 ]; then
    echo "(selftest_r: asserting the mode-toggle click flipped nothing)"
    [ "$R_AFTER" != "$R_EXPECTED_BLACK" ] \
        || fail "SELFTEST: the GUI mode toggle flipped the held module to Blacklist, so the assertion is alive (observed $R_AFTER)"
fi
[ "$R_AFTER" = "$R_EXPECTED_BLACK" ] \
    || fail "the mode toggle did not write exactly Blacklist with the captured entries: got $R_AFTER, expected $R_EXPECTED_BLACK"
R_TITLE1=$(ctl screen | screen_title)
echo "  view title after the toggle (parsed): '$R_TITLE1'"
[ "$R_TITLE1" = "Mode: Blacklist (2 entries)" ] \
    || fail "the view title after the toggle is '$R_TITLE1', expected 'Mode: Blacklist (2 entries)'"
R_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter mode: Blacklist" | head -1 || true)
echo "  parsed toggle line: '$R_LINE'"
[ "$R_LINE" = "Filter mode: Blacklist" ] \
    || fail "the toggle line is '$R_LINE'"
R_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-toggle-screen.png"
ctl screenshot "$R_SHOT" >/dev/null 2>&1 || echo "  (toggle screenshot refused: $R_SHOT)"
echo "  toggle screenshot: $R_SHOT"
ctl click-slot 326 >/dev/null || fail "the toggle-back click failed"
ctl wait 8 >/dev/null
R_BACK=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the toggle-back (parsed): $R_BACK"
[ "$R_BACK" = "$FILTER_AFTER" ] \
    || fail "the toggle-back did not restore phase M's captured entry exact: got $R_BACK, expected $FILTER_AFTER"
R_TITLE2=$(ctl screen | screen_title)
echo "  view title after the toggle-back (parsed): '$R_TITLE2'"
[ "$R_TITLE2" = "Mode: Whitelist (2 entries)" ] \
    || fail "the view title after the toggle-back is '$R_TITLE2'"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  toggle done: mode slot flipped Whitelist->Blacklist (component, title and line exact) and back to the exact captured entry"

echo "== S: filter GUI entry-remove click (emerald display slot removes exactly that entry) =="
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
S_BEFORE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry before the removal (parsed): $S_BEFORE"
[ "$S_BEFORE" = "$FILTER_AFTER" ] \
    || fail "the filter entry before the removal is not phase M's captured entry: $S_BEFORE (expected $FILTER_AFTER)"
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use before the removal failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the filter view before the removal opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
S_TITLE0=$(ctl screen | screen_title)
S_FILLED0=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  view title before the removal (parsed): '$S_TITLE0' slots: $S_FILLED0"
[ "$S_TITLE0" = "Mode: Whitelist (2 entries)" ] \
    || fail "the view title before the removal is '$S_TITLE0'"
[ "$S_FILLED0" = '[{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1}]' ] \
    || fail "the view slots before the removal are $S_FILLED0"
ctl click-slot 301 >/dev/null || fail "the emerald entry-remove click failed"
ctl wait 8 >/dev/null
S_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the removal (parsed): $S_AFTER"
S_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the removal (parsed): $S_EXPECTED"
if [ "$SELFTEST_S" = 1 ]; then
    echo "(selftest_s: asserting the entry-remove click removed nothing)"
    [ "$S_AFTER" != "$S_EXPECTED" ] \
        || fail "SELFTEST: the GUI entry-remove click removed minecraft:emerald from the held module, so the assertion is alive (observed $S_AFTER)"
fi
[ "$S_AFTER" = "$S_EXPECTED" ] \
    || fail "the entry-remove click did not leave exactly diamond x5 Whitelist: got $S_AFTER, expected $S_EXPECTED"
S_TITLE1=$(ctl screen | screen_title)
echo "  view title after the removal (parsed): '$S_TITLE1'"
[ "$S_TITLE1" = "Mode: Whitelist (1 entry)" ] \
    || fail "the view title after the removal is '$S_TITLE1', expected 'Mode: Whitelist (1 entry)'"
S_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter entry removed: minecraft:emerald" | head -1 || true)
echo "  parsed remove line: '$S_LINE'"
[ "$S_LINE" = "Filter entry removed: minecraft:emerald" ] \
    || fail "the remove line is '$S_LINE'"
S_FILLED1=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  view slots after the removal (parsed): $S_FILLED1"
[ "$S_FILLED1" = '[{"slot":300,"item":"minecraft:diamond","count":1}]' ] \
    || fail "the view slots after the removal are $S_FILLED1"
S_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-remove-screen.png"
ctl screenshot "$S_SHOT" >/dev/null 2>&1 || echo "  (remove screenshot refused: $S_SHOT)"
echo "  remove screenshot: $S_SHOT"
ctl click-slot 301 >/dev/null || fail "the second entry-slot click failed"
ctl wait 8 >/dev/null
S_AFTER2=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the second click (parsed): $S_AFTER2"
[ "$S_AFTER2" = "$S_AFTER" ] \
    || fail "the second click on the emptied slot changed the entry: before $S_AFTER, after $S_AFTER2"
S_TITLE2=$(ctl screen | screen_title)
echo "  view title after the second click (parsed): '$S_TITLE2'"
[ "$S_TITLE2" = "Mode: Whitelist (1 entry)" ] \
    || fail "the view title after the second click is '$S_TITLE2'"
echo "== T: filter GUI entry-add click (emerald player slot merges back into the filter) =="
ctl give minecraft:emerald 5 >/dev/null || fail "giving the emerald stack for the add click failed"
ctl wait 6 >/dev/null
T_EM_BEFORE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "minecraft:emerald")]')
echo "  player emerald stacks before the add click (parsed): $T_EM_BEFORE"
[ "$T_EM_BEFORE" != "[]" ] \
    || fail "no emerald stack in the player inventory for the add click: $(ctl inventory | jq -c '{hotbar,main}')"
T_EM_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == "minecraft:emerald")] | first | .slot // -1')
echo "  parsed emerald player screen slot: $T_EM_SLOT"
[ "$T_EM_SLOT" != "-1" ] \
    || fail "no emerald player screen slot in the open view: $(ctl screen | jq -c '[.slots[]? | select(.slot < 300) | {slot, item}]')"
ctl click-slot "$T_EM_SLOT" >/dev/null || fail "the emerald add click failed"
ctl wait 8 >/dev/null
T_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the add click (parsed): $T_AFTER"
echo "  filter entry expected after the add click (parsed): $FILTER_AFTER"
if [ "$SELFTEST_S2" = 1 ]; then
    echo "(selftest_s2: asserting the add click merged nothing)"
    [ "$T_AFTER" != "$FILTER_AFTER" ] \
        || fail "SELFTEST: the GUI entry-add click merged minecraft:emerald x5 into the held module, so the assertion is alive (observed $T_AFTER)"
fi
[ "$T_AFTER" = "$FILTER_AFTER" ] \
    || fail "the add click did not restore exactly diamond x5 + emerald x5 Whitelist: got $T_AFTER, expected $FILTER_AFTER"
T_TITLE1=$(ctl screen | screen_title)
echo "  view title after the add click (parsed): '$T_TITLE1'"
[ "$T_TITLE1" = "Mode: Whitelist (2 entries)" ] \
    || fail "the view title after the add click is '$T_TITLE1', expected 'Mode: Whitelist (2 entries)'"
T_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter entry added: minecraft:emerald x5" | head -1 || true)
echo "  parsed add line: '$T_LINE'"
[ "$T_LINE" = "Filter entry added: minecraft:emerald x5" ] \
    || fail "the add line is '$T_LINE'"
T_FILLED1=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  view slots after the add click (parsed): $T_FILLED1"
[ "$T_FILLED1" = '[{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1}]' ] \
    || fail "the view slots after the add click are $T_FILLED1"
T_EM_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "minecraft:emerald")]')
echo "  player emerald stacks after the add click (parsed, cursor measurement): $T_EM_AFTER"
T_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-add-screen.png"
ctl screenshot "$T_SHOT" >/dev/null 2>&1 || echo "  (add screenshot refused: $T_SHOT)"
echo "  add screenshot: $T_SHOT"
echo "== T empty control: an empty player-slot click on the captured module stores nothing =="
T_EMPTY_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == null)] | first | .slot // -1')
echo "  parsed empty player screen slot: $T_EMPTY_SLOT"
[ "$T_EMPTY_SLOT" != "-1" ] \
    || fail "no empty player screen slot in the view: $(ctl screen | jq -c '[.slots[]? | select(.slot < 300) | {slot, item}]')"
ctl click-slot "$T_EMPTY_SLOT" >/dev/null || fail "the empty player-slot click failed"
ctl wait 6 >/dev/null
T_AFTER2=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the empty player click (parsed): $T_AFTER2"
[ "$T_AFTER2" = "$T_AFTER" ] \
    || fail "the empty player-slot click changed the entry: before $T_AFTER, after $T_AFTER2"
T_TITLE2=$(ctl screen | screen_title)
echo "  view title after the empty player click (parsed): '$T_TITLE2'"
[ "$T_TITLE2" = "Mode: Whitelist (2 entries)" ] \
    || fail "the view title after the empty player click is '$T_TITLE2'"
echo "  add done: emerald player click merged exactly x5 (component, title, line and slots), empty player click inert exact"
echo "== U: filter GUI sneak-click adds the clicked item's tag (anvil -> #minecraft:anvil) =="
ctl give minecraft:redstone 4 >/dev/null || fail "giving the redstone stack for the plain differential failed"
ctl give minecraft:anvil 1 >/dev/null || fail "giving the anvil stack for the tag click failed"
ctl wait 6 >/dev/null
U_TAG_BEFORE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "minecraft:anvil")]')
echo "  player anvil stacks before the tag click (parsed): $U_TAG_BEFORE"
[ "$U_TAG_BEFORE" != "[]" ] \
    || fail "no anvil stack in the player inventory for the tag click: $(ctl inventory | jq -c '{hotbar,main}')"
U_TAG_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == "minecraft:anvil")] | first | .slot // -1')
echo "  parsed anvil player screen slot: $U_TAG_SLOT"
[ "$U_TAG_SLOT" != "-1" ] \
    || fail "no anvil player screen slot in the open view: $(ctl screen | jq -c '[.slots[]? | select(.slot < 300) | {slot, item}]')"
ctl click-slot "$U_TAG_SLOT" shift >/dev/null || fail "the sneak tag click failed"
ctl wait 8 >/dev/null
U_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the tag click (parsed): $U_AFTER"
U_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"#minecraft:anvil\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the tag click (parsed): $U_EXPECTED"
if [ "$SELFTEST_S3" = 1 ]; then
    echo "(selftest_s3: asserting the sneak tag click added no tag)"
    [ "$U_AFTER" != "$U_EXPECTED" ] \
        || fail "SELFTEST: the GUI sneak tag click added #minecraft:anvil to the held module, so the assertion is alive (observed $U_AFTER)"
fi
[ "$U_AFTER" = "$U_EXPECTED" ] \
    || fail "the sneak tag click did not append exactly #minecraft:anvil x1: got $U_AFTER, expected $U_EXPECTED"
U_TITLE1=$(ctl screen | screen_title)
echo "  view title after the tag click (parsed): '$U_TITLE1'"
[ "$U_TITLE1" = "Mode: Whitelist (3 entries)" ] \
    || fail "the view title after the tag click is '$U_TITLE1', expected 'Mode: Whitelist (3 entries)'"
U_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter entry added: #minecraft:anvil" | head -1 || true)
echo "  parsed tag line: '$U_LINE'"
[ "$U_LINE" = "Filter entry added: #minecraft:anvil" ] \
    || fail "the tag line is '$U_LINE'"
U_FILLED1=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  view slots after the tag click (parsed): $U_FILLED1"
[ "$U_FILLED1" = '[{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1}]' ] \
    || fail "the view slots after the tag click are $U_FILLED1 (tag entries render no stack)"
U_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-tag-screen.png"
ctl screenshot "$U_SHOT" >/dev/null 2>&1 || echo "  (tag screenshot refused: $U_SHOT)"
echo "  tag screenshot: $U_SHOT"
echo "== U plain differential: a plain click on the same redstone slot adds the stack as in T =="
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "false" ] || fail "the player is still sneaking for the plain differential"
U_RED_SLOT2=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == "minecraft:redstone")] | first | .slot // -1')
echo "  parsed redstone player screen slot (plain): $U_RED_SLOT2"
[ "$U_RED_SLOT2" != "-1" ] \
    || fail "no redstone player screen slot for the plain click: $(ctl screen | jq -c '[.slots[]? | select(.slot < 300) | {slot, item}]')"
ctl click-slot "$U_RED_SLOT2" >/dev/null || fail "the plain redstone add click failed"
ctl wait 8 >/dev/null
U_PLAIN_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the plain click (parsed): $U_PLAIN_AFTER"
U_PLAIN_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the plain click (parsed): $U_PLAIN_EXPECTED"
[ "$U_PLAIN_AFTER" = "$U_PLAIN_EXPECTED" ] \
    || fail "the plain click did not append exactly redstone x4 after the tag entry: got $U_PLAIN_AFTER, expected $U_PLAIN_EXPECTED"
U_TITLE2=$(ctl screen | screen_title)
echo "  view title after the plain click (parsed): '$U_TITLE2'"
[ "$U_TITLE2" = "Mode: Whitelist (4 entries)" ] \
    || fail "the view title after the plain click is '$U_TITLE2', expected 'Mode: Whitelist (4 entries)'"
U_PLAIN_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter entry added: minecraft:redstone x4" | head -1 || true)
echo "  parsed plain add line: '$U_PLAIN_LINE'"
[ "$U_PLAIN_LINE" = "Filter entry added: minecraft:redstone x4" ] \
    || fail "the plain add line is '$U_PLAIN_LINE'"
U_FILLED2=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  view slots after the plain click (parsed): $U_FILLED2"
[ "$U_FILLED2" = '[{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1},{"slot":303,"item":"minecraft:redstone","count":1}]' ] \
    || fail "the view slots after the plain click are $U_FILLED2"
echo "== U empty control: a sneak click on an empty player slot stores nothing =="
U_EMPTY_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == null)] | first | .slot // -1')
echo "  parsed empty player screen slot: $U_EMPTY_SLOT"
[ "$U_EMPTY_SLOT" != "-1" ] \
    || fail "no empty player screen slot in the view: $(ctl screen | jq -c '[.slots[]? | select(.slot < 300) | {slot, item}]')"
ctl click-slot "$U_EMPTY_SLOT" shift >/dev/null || fail "the sneak empty-slot click failed"
ctl wait 6 >/dev/null
U_AFTER2=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the sneak empty click (parsed): $U_AFTER2"
[ "$U_AFTER2" = "$U_PLAIN_AFTER" ] \
    || fail "the sneak empty-slot click changed the entry: before $U_PLAIN_AFTER, after $U_AFTER2"
U_TITLE3=$(ctl screen | screen_title)
echo "  view title after the sneak empty click (parsed): '$U_TITLE3'"
[ "$U_TITLE3" = "Mode: Whitelist (4 entries)" ] \
    || fail "the view title after the sneak empty click is '$U_TITLE3'"
echo "  tag done: sneak click appended exactly #minecraft:anvil x1 (component, title, line exact), plain click appended redstone x4 as in T, sneak empty click inert exact"
echo "== V: filter GUI damage toggle (damage slot on, then back exact) =="
ctl click-slot 325 >/dev/null || fail "the damage toggle-on click failed"
ctl wait 8 >/dev/null
V_ON_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after damage on (parsed): $V_ON_AFTER"
V_ON_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{damage:1b,items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after damage on (parsed): $V_ON_EXPECTED"
if [ "$SELFTEST_S4" = 1 ]; then
    echo "(selftest_s4: asserting the damage click flipped nothing)"
    [ "$V_ON_AFTER" != "$V_ON_EXPECTED" ] \
        || fail "SELFTEST: the GUI damage toggle flipped the held module to damage-match, so the assertion is alive (observed $V_ON_AFTER)"
fi
[ "$V_ON_AFTER" = "$V_ON_EXPECTED" ] \
    || fail "the damage toggle-on did not write exactly damage:1b with entries and mode unchanged: got $V_ON_AFTER, expected $V_ON_EXPECTED"
V_TITLE_ON=$(ctl screen | screen_title)
echo "  view title after damage on (parsed): '$V_TITLE_ON'"
[ "$V_TITLE_ON" = "Mode: Whitelist (4 entries)" ] \
    || fail "the view title after damage on is '$V_TITLE_ON', expected unchanged 'Mode: Whitelist (4 entries)'"
V_LINE_ON=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter damage mode: match" | head -1 || true)
echo "  parsed damage-on line: '$V_LINE_ON'"
[ "$V_LINE_ON" = "Filter damage mode: match" ] \
    || fail "the damage-on line is '$V_LINE_ON'"
V_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-damage-screen.png"
ctl screenshot "$V_SHOT" >/dev/null 2>&1 || echo "  (damage screenshot refused: $V_SHOT)"
echo "  damage screenshot: $V_SHOT"
ctl click-slot 325 >/dev/null || fail "the damage toggle-back click failed"
ctl wait 8 >/dev/null
V_OFF_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after damage back (parsed): $V_OFF_AFTER"
[ "$V_OFF_AFTER" = "$U_PLAIN_AFTER" ] \
    || fail "the damage toggle-back did not restore the exact pre-toggle entry: got $V_OFF_AFTER, expected $U_PLAIN_AFTER"
V_LINE_OFF=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter damage mode: ignore" | head -1 || true)
echo "  parsed damage-off line: '$V_LINE_OFF'"
[ "$V_LINE_OFF" = "Filter damage mode: ignore" ] \
    || fail "the damage-off line is '$V_LINE_OFF'"
V_TITLE_OFF=$(ctl screen | screen_title)
echo "  view title after damage back (parsed): '$V_TITLE_OFF'"
[ "$V_TITLE_OFF" = "Mode: Whitelist (4 entries)" ] \
    || fail "the view title after damage back is '$V_TITLE_OFF'"
echo "  damage done: damage slot flipped on (component damage:1b exact, entries/mode/title unchanged, line exact) and back to the exact pre-toggle entry"
echo "== W: filter GUI components toggle (components slot on; damage and remove preserve it) =="
ctl click-slot 324 >/dev/null || fail "the components toggle-on click failed"
ctl wait 8 >/dev/null
W_ON_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after components on (parsed): $W_ON_AFTER"
W_ON_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{components:1b,items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after components on (parsed): $W_ON_EXPECTED"
if [ "$SELFTEST_S5" = 1 ]; then
    echo "(selftest_s5: asserting the components click flipped nothing)"
    [ "$W_ON_AFTER" != "$W_ON_EXPECTED" ] \
        || fail "SELFTEST: the GUI components toggle flipped the held module to components-match, so the assertion is alive (observed $W_ON_AFTER)"
fi
[ "$W_ON_AFTER" = "$W_ON_EXPECTED" ] \
    || fail "the components toggle-on did not write exactly components:1b with entries/mode unchanged: got $W_ON_AFTER, expected $W_ON_EXPECTED"
W_TITLE_ON=$(ctl screen | screen_title)
echo "  view title after components on (parsed): '$W_TITLE_ON'"
[ "$W_TITLE_ON" = "Mode: Whitelist (4 entries)" ] \
    || fail "the view title after components on is '$W_TITLE_ON', expected unchanged 'Mode: Whitelist (4 entries)'"
W_LINE_ON=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter component mode: match" | head -1 || true)
echo "  parsed components-on line: '$W_LINE_ON'"
[ "$W_LINE_ON" = "Filter component mode: match" ] \
    || fail "the components-on line is '$W_LINE_ON'"
W_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-components-screen.png"
ctl screenshot "$W_SHOT" >/dev/null 2>&1 || echo "  (components screenshot refused: $W_SHOT)"
echo "  components screenshot: $W_SHOT"
echo "== W preservation: a damage toggle round-trip keeps components exact =="
ctl click-slot 325 >/dev/null || fail "the preservation damage-on click failed"
ctl wait 8 >/dev/null
W_BOTH=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry with both flags (parsed): $W_BOTH"
W_BOTH_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{components:1b,damage:1b,items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$W_BOTH" = "$W_BOTH_EXPECTED" ] \
    || fail "damage-on beside components did not carry both flags exact: got $W_BOTH, expected $W_BOTH_EXPECTED"
ctl click-slot 325 >/dev/null || fail "the preservation damage-back click failed"
ctl wait 8 >/dev/null
W_COMP_ONLY=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after damage back off (parsed): $W_COMP_ONLY"
[ "$W_COMP_ONLY" = "$W_ON_AFTER" ] \
    || fail "damage-back did not restore the components-only entry exact: got $W_COMP_ONLY, expected $W_ON_AFTER"
echo "  damage preservation done: both flags exact together, components survives the damage round-trip exact"
echo "== W preservation: an entry remove keeps components exact =="
ctl click-slot 301 >/dev/null || fail "the preservation emerald-remove click failed"
ctl wait 8 >/dev/null
W_REMOVED=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the remove (parsed): $W_REMOVED"
W_REMOVED_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{components:1b,items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$W_REMOVED" = "$W_REMOVED_EXPECTED" ] \
    || fail "the remove did not keep components:1b with emerald gone exact: got $W_REMOVED, expected $W_REMOVED_EXPECTED"
W_TITLE_REMOVED=$(ctl screen | screen_title)
echo "  view title after the remove (parsed): '$W_TITLE_REMOVED'"
[ "$W_TITLE_REMOVED" = "Mode: Whitelist (3 entries)" ] \
    || fail "the view title after the remove is '$W_TITLE_REMOVED', expected 'Mode: Whitelist (3 entries)'"
echo "  remove preservation done: components flag survives the entry remove exact"
ctl click-slot 324 >/dev/null || fail "the components toggle-back click failed"
ctl wait 8 >/dev/null
W_OFF_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after components back (parsed): $W_OFF_AFTER"
W_OFF_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$W_OFF_AFTER" = "$W_OFF_EXPECTED" ] \
    || fail "the components toggle-back did not drop exactly the flag: got $W_OFF_AFTER, expected $W_OFF_EXPECTED"
W_LINE_OFF=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter component mode: ignore" | head -1 || true)
echo "  parsed components-off line: '$W_LINE_OFF'"
[ "$W_LINE_OFF" = "Filter component mode: ignore" ] \
    || fail "the components-off line is '$W_LINE_OFF'"
echo "  components done: components slot flipped on (component components:1b exact, entries/mode/damage/title unchanged, line exact), preserved through damage and remove, and back off exact"
echo "== X: filter GUI mod toggle (mod slot on; damage, components and one add preserve it) =="
ctl click-slot 323 >/dev/null || fail "the mod toggle-on click failed"
ctl wait 8 >/dev/null
X_ON_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after mod on (parsed): $X_ON_AFTER"
X_ON_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mod:1b,mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after mod on (parsed): $X_ON_EXPECTED"
if [ "$SELFTEST_S6" = 1 ]; then
    echo "(selftest_s6: asserting the mod click flipped nothing)"
    [ "$X_ON_AFTER" != "$X_ON_EXPECTED" ] \
        || fail "SELFTEST: the GUI mod toggle flipped the held module to mod-match, so the assertion is alive (observed $X_ON_AFTER)"
fi
[ "$X_ON_AFTER" = "$X_ON_EXPECTED" ] \
    || fail "the mod toggle-on did not write exactly mod:1b with entries/mode/flags unchanged: got $X_ON_AFTER, expected $X_ON_EXPECTED"
X_TITLE_ON=$(ctl screen | screen_title)
echo "  view title after mod on (parsed): '$X_TITLE_ON'"
[ "$X_TITLE_ON" = "Mode: Whitelist (3 entries)" ] \
    || fail "the view title after mod on is '$X_TITLE_ON', expected unchanged 'Mode: Whitelist (3 entries)'"
X_LINE_ON=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter mod mode: match" | head -1 || true)
echo "  parsed mod-on line: '$X_LINE_ON'"
[ "$X_LINE_ON" = "Filter mod mode: match" ] \
    || fail "the mod-on line is '$X_LINE_ON'"
X_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-mod-screen.png"
ctl screenshot "$X_SHOT" >/dev/null 2>&1 || echo "  (mod screenshot refused: $X_SHOT)"
echo "  mod screenshot: $X_SHOT"
echo "== X preservation: damage and components round-trips keep mod exact =="
ctl click-slot 325 >/dev/null || fail "the preservation damage-on click failed"
ctl wait 8 >/dev/null
X_DMG=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry with damage+mod (parsed): $X_DMG"
X_DMG_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{damage:1b,items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mod:1b,mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$X_DMG" = "$X_DMG_EXPECTED" ] \
    || fail "damage-on beside mod did not carry both flags exact: got $X_DMG, expected $X_DMG_EXPECTED"
ctl click-slot 325 >/dev/null || fail "the preservation damage-back click failed"
ctl wait 8 >/dev/null
X_MOD_ONLY1=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
[ "$X_MOD_ONLY1" = "$X_ON_AFTER" ] \
    || fail "damage-back did not restore the mod-only entry exact: got $X_MOD_ONLY1, expected $X_ON_AFTER"
ctl click-slot 324 >/dev/null || fail "the preservation components-on click failed"
ctl wait 8 >/dev/null
X_COMP=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry with components+mod (parsed): $X_COMP"
X_COMP_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{components:1b,items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"}],mod:1b,mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$X_COMP" = "$X_COMP_EXPECTED" ] \
    || fail "components-on beside mod did not carry both flags exact: got $X_COMP, expected $X_COMP_EXPECTED"
ctl click-slot 324 >/dev/null || fail "the preservation components-back click failed"
ctl wait 8 >/dev/null
X_MOD_ONLY2=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
[ "$X_MOD_ONLY2" = "$X_ON_AFTER" ] \
    || fail "components-back did not restore the mod-only entry exact: got $X_MOD_ONLY2, expected $X_ON_AFTER"
echo "  flag preservation done: mod survives damage and components round-trips exact"
echo "== X preservation: one entry add keeps mod exact =="
X_EM_SLOT=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == "minecraft:emerald")] | first | .slot // -1')
echo "  parsed emerald player screen slot: $X_EM_SLOT"
[ "$X_EM_SLOT" != "-1" ] \
    || fail "no emerald player screen slot in the open view: $(ctl screen | jq -c '[.slots[]? | select(.slot < 300) | {slot, item}]')"
ctl click-slot "$X_EM_SLOT" >/dev/null || fail "the preservation emerald-add click failed"
ctl wait 8 >/dev/null
X_ADDED=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the add (parsed): $X_ADDED"
X_ADDED_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"},{count:5,id:\\\"minecraft:emerald\\\"}],mod:1b,mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$X_ADDED" = "$X_ADDED_EXPECTED" ] \
    || fail "the add did not keep mod:1b with emerald appended exact: got $X_ADDED, expected $X_ADDED_EXPECTED"
X_TITLE_ADDED=$(ctl screen | screen_title)
echo "  view title after the add (parsed): '$X_TITLE_ADDED'"
[ "$X_TITLE_ADDED" = "Mode: Whitelist (4 entries)" ] \
    || fail "the view title after the add is '$X_TITLE_ADDED', expected 'Mode: Whitelist (4 entries)'"
echo "  add preservation done: mod flag survives the entry add exact"
ctl click-slot 323 >/dev/null || fail "the mod toggle-back click failed"
ctl wait 8 >/dev/null
X_OFF_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after mod back (parsed): $X_OFF_AFTER"
X_OFF_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"},{count:5,id:\\\"minecraft:emerald\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$X_OFF_AFTER" = "$X_OFF_EXPECTED" ] \
    || fail "the mod toggle-back did not drop exactly the flag: got $X_OFF_AFTER, expected $X_OFF_EXPECTED"
X_LINE_OFF=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter mod mode: ignore" | head -1 || true)
echo "  parsed mod-off line: '$X_LINE_OFF'"
[ "$X_LINE_OFF" = "Filter mod mode: ignore" ] \
    || fail "the mod-off line is '$X_LINE_OFF'"
echo "  mod done: mod slot flipped on (component mod:1b exact, entries/mode/damage/components/title unchanged, line exact), preserved through damage, components and add, and back off exact"
echo "== Y: filter GUI expand-to-tags (sneak-click diamond entry replaces it by its tags) =="
ctl click-slot 300 shift >/dev/null || fail "the diamond expand click failed"
ctl wait 8 >/dev/null
Y_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the expand (parsed): $Y_AFTER"
Y_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:1,id:\\\"#minecraft:anvil\\\"},{count:4,id:\\\"minecraft:redstone\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"#c:gems\\\"},{count:1,id:\\\"#c:gems/diamond\\\"},{count:1,id:\\\"#minecraft:beacon_payment_items\\\"},{count:1,id:\\\"#minecraft:diamond_tool_materials\\\"},{count:1,id:\\\"#minecraft:repairs_diamond_armor\\\"},{count:1,id:\\\"#minecraft:trim_materials\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the expand (parsed): $Y_EXPECTED"
if [ "$SELFTEST_S7" = 1 ]; then
    echo "(selftest_s7: asserting the expand click kept the diamond entry)"
    [ "$Y_AFTER" != "$Y_EXPECTED" ] \
        || fail "SELFTEST: the GUI expand click replaced minecraft:diamond by its tags in the held module, so the assertion is alive (observed $Y_AFTER)"
fi
[ "$Y_AFTER" = "$Y_EXPECTED" ] \
    || fail "the expand click did not replace diamond by its deduped tags exact: got $Y_AFTER, expected $Y_EXPECTED"
Y_TITLE=$(ctl screen | screen_title)
echo "  view title after the expand (parsed): '$Y_TITLE'"
[ "$Y_TITLE" = "Mode: Whitelist (9 entries)" ] \
    || fail "the view title after the expand is '$Y_TITLE', expected 'Mode: Whitelist (9 entries)'"
Y_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter entry expanded: minecraft:diamond -> #c:gems, #c:gems/diamond, #minecraft:beacon_payment_items, #minecraft:diamond_tool_materials, #minecraft:repairs_diamond_armor, #minecraft:trim_materials" | head -1 || true)
echo "  parsed expand line: '$Y_LINE'"
[ "$Y_LINE" = "Filter entry expanded: minecraft:diamond -> #c:gems, #c:gems/diamond, #minecraft:beacon_payment_items, #minecraft:diamond_tool_materials, #minecraft:repairs_diamond_armor, #minecraft:trim_materials" ] \
    || fail "the expand line is '$Y_LINE'"
Y_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-expand-screen.png"
ctl screenshot "$Y_SHOT" >/dev/null 2>&1 || echo "  (expand screenshot refused: $Y_SHOT)"
echo "  expand screenshot: $Y_SHOT"
echo "== Y plain differential: a plain click on the same slot still removes as in S =="
ctl click-slot 300 >/dev/null || fail "the plain remove click after expand failed"
ctl wait 8 >/dev/null
Y_PLAIN_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the plain click (parsed): $Y_PLAIN_AFTER"
Y_PLAIN_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:4,id:\\\"minecraft:redstone\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"#c:gems\\\"},{count:1,id:\\\"#c:gems/diamond\\\"},{count:1,id:\\\"#minecraft:beacon_payment_items\\\"},{count:1,id:\\\"#minecraft:diamond_tool_materials\\\"},{count:1,id:\\\"#minecraft:repairs_diamond_armor\\\"},{count:1,id:\\\"#minecraft:trim_materials\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
[ "$Y_PLAIN_AFTER" = "$Y_PLAIN_EXPECTED" ] \
    || fail "the plain click did not remove exactly the first entry as in S: got $Y_PLAIN_AFTER, expected $Y_PLAIN_EXPECTED"
Y_TITLE_PLAIN=$(ctl screen | screen_title)
echo "  view title after the plain click (parsed): '$Y_TITLE_PLAIN'"
[ "$Y_TITLE_PLAIN" = "Mode: Whitelist (8 entries)" ] \
    || fail "the view title after the plain click is '$Y_TITLE_PLAIN', expected 'Mode: Whitelist (8 entries)'"
Y_PLAIN_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter entry removed: #minecraft:anvil" | head -1 || true)
echo "  parsed plain remove line: '$Y_PLAIN_LINE'"
[ "$Y_PLAIN_LINE" = "Filter entry removed: #minecraft:anvil" ] \
    || fail "the plain remove line is '$Y_PLAIN_LINE'"
echo "== Y tag-entry inert: a sneak click on a tag entry expands nothing =="
ctl click-slot 302 shift >/dev/null || fail "the tag-entry expand click failed"
ctl wait 8 >/dev/null
Y_INERT_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the tag-entry expand click (parsed): $Y_INERT_AFTER"
[ "$Y_INERT_AFTER" = "$Y_PLAIN_AFTER" ] \
    || fail "expanding a tag entry changed the entry: before $Y_PLAIN_AFTER, after $Y_INERT_AFTER"
Y_TITLE_INERT=$(ctl screen | screen_title)
echo "  view title after the tag-entry expand click (parsed): '$Y_TITLE_INERT'"
[ "$Y_TITLE_INERT" = "Mode: Whitelist (8 entries)" ] \
    || fail "the view title after the tag-entry expand click is '$Y_TITLE_INERT'"
echo "  expand done: sneak click replaced diamond by its deduped tags exact (component, title, line exact), plain click still removes as in S, tag-entry and fresh expands inert exact"
echo "== Z: sneak-click a filled barrel captures its merged contents =="
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BARREL_X=$((SX - 4))
ctl command "execute in minecraft:the_end run fill $BARREL_X 100 $CHEST_Z $BARREL_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $BARREL_X 101 $CHEST_Z $BARREL_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$BARREL_X" 101 "$CHEST_Z" minecraft:barrel >/dev/null || fail "the barrel did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$BARREL_X" 101 "$CHEST_Z")" = "minecraft:barrel" ] \
    || fail "the block at the barrel cell is '$(block_name "$BARREL_X" 101 "$CHEST_Z")', not a barrel"
ctl container "$BARREL_X" 101 "$CHEST_Z" minecraft:gold_ingot 7 >/dev/null || fail "filling the barrel with gold failed"
ctl container "$BARREL_X" 101 "$CHEST_Z" minecraft:iron_ingot 2 >/dev/null || fail "filling the barrel with iron failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_Z=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_Z" ] && [ "$EMPTY_SLOT_Z" != null ] \
    || fail "no empty hotbar slot for the barrel read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_Z + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((BARREL_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$BARREL_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain barrel read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the barrel read opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
Z_CONTENTS_BEFORE=""
for _try in 1 2 3 4 5 6 7 8; do
    Z_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
    [ "$Z_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:gold_ingot","count":7},{"slot":301,"item":"minecraft:iron_ingot","count":2}]' ] && break
    ctl wait 3 >/dev/null
done
echo "  barrel contents before capture (parsed): $Z_CONTENTS_BEFORE"
[ "$Z_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:gold_ingot","count":7},{"slot":301,"item":"minecraft:iron_ingot","count":2}]' ] \
    || fail "the barrel contents before capture are $Z_CONTENTS_BEFORE, expected gold x7 then iron x2"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((BARREL_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (Z capture)"
ctl interact "$BARREL_X" 101 "$CHEST_Z" west >/dev/null || fail "the sneak barrel capture click failed"
ctl wait 6 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the barrel capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
Z_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the barrel capture (parsed): $Z_AFTER"
Z_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:7,id:\\\"minecraft:gold_ingot\\\"},{count:2,id:\\\"minecraft:iron_ingot\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the barrel capture (parsed): $Z_EXPECTED"
if [ "$SELFTEST_S8" = 1 ]; then
    echo "(selftest_s8: asserting the barrel capture captured nothing)"
    [ "$Z_AFTER" != "$Z_EXPECTED" ] \
        || fail "SELFTEST: the sneak barrel click captured gold x7 + iron x2 into the held module, so the assertion is alive (observed $Z_AFTER)"
fi
[ "$Z_AFTER" = "$Z_EXPECTED" ] \
    || fail "the barrel capture did not write exactly the merged barrel contents: got $Z_AFTER, expected $Z_EXPECTED"
Z_CAPTURE_TITLE=$(ctl screen | screen_title)
Z_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$Z_CAPTURE_TITLE' slots: $Z_CAPTURE_SLOTS"
[ "$Z_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the barrel capture title is '$Z_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$Z_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:gold_ingot","count":1},{"slot":301,"item":"minecraft:iron_ingot","count":1}]' ] \
    || fail "the barrel capture slots are $Z_CAPTURE_SLOTS"
Z_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:gold_ingot x7, minecraft:iron_ingot x2" | head -1 || true)
echo "  parsed capture line: '$Z_LINE'"
[ "$Z_LINE" = "Filter captured Mode: Whitelist: minecraft:gold_ingot x7, minecraft:iron_ingot x2" ] \
    || fail "the barrel capture line is '$Z_LINE'"
Z_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-barrel-screen.png"
ctl screenshot "$Z_SHOT" >/dev/null 2>&1 || echo "  (barrel screenshot refused: $Z_SHOT)"
echo "  barrel screenshot: $Z_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== Z read-back: the barrel is unchanged and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_Z + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((BARREL_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$BARREL_X" 101 "$CHEST_Z" west >/dev/null || fail "the barrel read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the barrel read-back opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
Z_CONTENTS_AFTER=""
for _try in 1 2 3 4 5 6 7 8; do
    Z_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
    [ "$Z_CONTENTS_AFTER" = "$Z_CONTENTS_BEFORE" ] && break
    ctl wait 3 >/dev/null
done
echo "  barrel contents after capture (parsed): $Z_CONTENTS_AFTER"
[ "$Z_CONTENTS_AFTER" = "$Z_CONTENTS_BEFORE" ] \
    || fail "the barrel contents changed across the capture: before $Z_CONTENTS_BEFORE, after $Z_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the barrel capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the barrel capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
Z_READ_TITLE=$(ctl screen | screen_title)
Z_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$Z_READ_TITLE' slots: $Z_READ_SLOTS"
[ "$Z_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the barrel capture is '$Z_READ_TITLE'"
[ "$Z_READ_SLOTS" = '[{"slot":300,"item":"minecraft:gold_ingot","count":1},{"slot":301,"item":"minecraft:iron_ingot","count":1}]' ] \
    || fail "the read-back slots after the barrel capture are $Z_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  barrel done: sneak capture wrote exactly the merged barrel contents (component, title, line exact), barrel unchanged exact, plain read-back exact"
echo "== AA: sneak-click a filled red shulker box captures its merged contents =="
SHULKER_X=$((BARREL_X - 2))
ctl command "execute in minecraft:the_end run fill $SHULKER_X 100 $CHEST_Z $SHULKER_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $SHULKER_X 101 $CHEST_Z $SHULKER_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$SHULKER_X" 101 "$CHEST_Z" minecraft:red_shulker_box >/dev/null || fail "the shulker box did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$SHULKER_X" 101 "$CHEST_Z")" = "minecraft:red_shulker_box" ] \
    || fail "the block at the shulker cell is '$(block_name "$SHULKER_X" 101 "$CHEST_Z")', not a red shulker box"
ctl container "$SHULKER_X" 101 "$CHEST_Z" minecraft:coal 6 >/dev/null || fail "filling the shulker box with coal failed"
ctl container "$SHULKER_X" 101 "$CHEST_Z" minecraft:lapis_lazuli 4 >/dev/null || fail "filling the shulker box with lapis failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_AA=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_AA" ] && [ "$EMPTY_SLOT_AA" != null ] \
    || fail "no empty hotbar slot for the shulker read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_AA + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SHULKER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$SHULKER_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain shulker read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the shulker read opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AA_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  shulker contents before capture (parsed): $AA_CONTENTS_BEFORE"
[ "$AA_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:coal","count":6},{"slot":301,"item":"minecraft:lapis_lazuli","count":4}]' ] \
    || fail "the shulker contents before capture are $AA_CONTENTS_BEFORE, expected coal x6 then lapis x4"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SHULKER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AA capture)"
AA_REPLY=""
for _try in 1 2 3; do
    ctl command "execute in minecraft:the_end run tp @s $((SHULKER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    AA_REPLY=$(ctl interact "$SHULKER_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  shulker sneak interact (west, try $_try) reply: $AA_REPLY"
    grep -q '"ok":true' <<<"$AA_REPLY" && break
    ctl wait 6 >/dev/null
done
if ! grep -q '"ok":true' <<<"$AA_REPLY"; then
    AA_REPLY=$(ctl interact "$SHULKER_X" 101 "$CHEST_Z" up 2>&1) || true
    echo "  shulker sneak interact (up) reply: $AA_REPLY"
fi
grep -q '"ok":true' <<<"$AA_REPLY" || fail "the sneak shulker capture click failed"
ctl wait 6 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the shulker capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AA_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the shulker capture (parsed): $AA_AFTER"
AA_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:6,id:\\\"minecraft:coal\\\"},{count:4,id:\\\"minecraft:lapis_lazuli\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the shulker capture (parsed): $AA_EXPECTED"
if [ "$SELFTEST_S9" = 1 ]; then
    echo "(selftest_s9: asserting the shulker capture captured nothing)"
    [ "$AA_AFTER" != "$AA_EXPECTED" ] \
        || fail "SELFTEST: the sneak shulker click captured coal x6 + lapis x4 into the held module, so the assertion is alive (observed $AA_AFTER)"
fi
[ "$AA_AFTER" = "$AA_EXPECTED" ] \
    || fail "the shulker capture did not write exactly the merged shulker contents: got $AA_AFTER, expected $AA_EXPECTED"
AA_CAPTURE_TITLE=$(ctl screen | screen_title)
AA_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AA_CAPTURE_TITLE' slots: $AA_CAPTURE_SLOTS"
[ "$AA_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the shulker capture title is '$AA_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AA_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:coal","count":1},{"slot":301,"item":"minecraft:lapis_lazuli","count":1}]' ] \
    || fail "the shulker capture slots are $AA_CAPTURE_SLOTS"
AA_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:coal x6, minecraft:lapis_lazuli x4" | head -1 || true)
echo "  parsed capture line: '$AA_LINE'"
[ "$AA_LINE" = "Filter captured Mode: Whitelist: minecraft:coal x6, minecraft:lapis_lazuli x4" ] \
    || fail "the shulker capture line is '$AA_LINE'"
AA_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-shulker-screen.png"
ctl screenshot "$AA_SHOT" >/dev/null 2>&1 || echo "  (shulker screenshot refused: $AA_SHOT)"
echo "  shulker screenshot: $AA_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AA read-back: the shulker is unchanged and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_AA + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SHULKER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$SHULKER_X" 101 "$CHEST_Z" west >/dev/null || fail "the shulker read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the shulker read-back opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AA_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  shulker contents after capture (parsed): $AA_CONTENTS_AFTER"
[ "$AA_CONTENTS_AFTER" = "$AA_CONTENTS_BEFORE" ] \
    || fail "the shulker contents changed across the capture: before $AA_CONTENTS_BEFORE, after $AA_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the shulker capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the shulker capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AA_READ_TITLE=$(ctl screen | screen_title)
AA_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AA_READ_TITLE' slots: $AA_READ_SLOTS"
[ "$AA_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the shulker capture is '$AA_READ_TITLE'"
[ "$AA_READ_SLOTS" = '[{"slot":300,"item":"minecraft:coal","count":1},{"slot":301,"item":"minecraft:lapis_lazuli","count":1}]' ] \
    || fail "the read-back slots after the shulker capture are $AA_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  shulker done: sneak capture wrote exactly the merged shulker contents (component, title, line exact), shulker unchanged exact, plain read-back exact"
echo "== AB: sneak-click a filled hopper (nothing feeding) captures its merged contents =="
HOPPER_X=$((SHULKER_X - 2))
ctl command "execute in minecraft:the_end run fill $HOPPER_X 100 $CHEST_Z $HOPPER_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $HOPPER_X 101 $CHEST_Z $HOPPER_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$HOPPER_X" 101 "$CHEST_Z" minecraft:hopper >/dev/null || fail "the hopper did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$HOPPER_X" 101 "$CHEST_Z")" = "minecraft:hopper" ] \
    || fail "the block at the hopper cell is '$(block_name "$HOPPER_X" 101 "$CHEST_Z")', not a hopper"
ctl container "$HOPPER_X" 101 "$CHEST_Z" minecraft:gold_nugget 9 >/dev/null || fail "filling the hopper with nuggets failed"
ctl container "$HOPPER_X" 101 "$CHEST_Z" minecraft:flint 3 >/dev/null || fail "filling the hopper with flint failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_AB=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_AB" ] && [ "$EMPTY_SLOT_AB" != null ] \
    || fail "no empty hotbar slot for the hopper read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_AB + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((HOPPER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$HOPPER_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain hopper read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the hopper read opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AB_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  hopper contents before capture (parsed): $AB_CONTENTS_BEFORE"
[ "$AB_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:gold_nugget","count":9},{"slot":301,"item":"minecraft:flint","count":3}]' ] \
    || fail "the hopper contents before capture are $AB_CONTENTS_BEFORE, expected gold_nugget x9 then flint x3"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
# From the side the sneaking eye ray hits the stone below the hopper
# funnel (round-1/2 replies quoted in the logs) and the up face is
# blocked the same way, so the capture uses ctl's --sneak click,
# which holds shift for ticks before clicking from standing aim.
ctl command "execute in minecraft:the_end run tp @s $((HOPPER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
AB_REPLY=""
for _try in 1 2 3; do
    AB_REPLY=$(ctl interact "$HOPPER_X" 101 "$CHEST_Z" west --sneak 2>&1) || true
    echo "  hopper sneak interact (--sneak west, try $_try) reply: $AB_REPLY"
    grep -q '"ok":true' <<<"$AB_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"ok":true' <<<"$AB_REPLY" || fail "the sneak hopper capture click failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the hopper capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AB_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the hopper capture (parsed): $AB_AFTER"
AB_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:9,id:\\\"minecraft:gold_nugget\\\"},{count:3,id:\\\"minecraft:flint\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the hopper capture (parsed): $AB_EXPECTED"
if [ "$SELFTEST_S10" = 1 ]; then
    echo "(selftest_s10: asserting the hopper capture captured nothing)"
    [ "$AB_AFTER" != "$AB_EXPECTED" ] \
        || fail "SELFTEST: the sneak hopper click captured gold_nugget x9 + flint x3 into the held module, so the assertion is alive (observed $AB_AFTER)"
fi
[ "$AB_AFTER" = "$AB_EXPECTED" ] \
    || fail "the hopper capture did not write exactly the merged hopper contents: got $AB_AFTER, expected $AB_EXPECTED"
AB_CAPTURE_TITLE=$(ctl screen | screen_title)
AB_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AB_CAPTURE_TITLE' slots: $AB_CAPTURE_SLOTS"
[ "$AB_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the hopper capture title is '$AB_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AB_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:gold_nugget","count":1},{"slot":301,"item":"minecraft:flint","count":1}]' ] \
    || fail "the hopper capture slots are $AB_CAPTURE_SLOTS"
AB_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:gold_nugget x9, minecraft:flint x3" | head -1 || true)
echo "  parsed capture line: '$AB_LINE'"
[ "$AB_LINE" = "Filter captured Mode: Whitelist: minecraft:gold_nugget x9, minecraft:flint x3" ] \
    || fail "the hopper capture line is '$AB_LINE'"
AB_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-hopper-screen.png"
ctl screenshot "$AB_SHOT" >/dev/null 2>&1 || echo "  (hopper screenshot refused: $AB_SHOT)"
echo "  hopper screenshot: $AB_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AB read-back: the hopper is unchanged (stable snapshot) and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_AB + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((HOPPER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$HOPPER_X" 101 "$CHEST_Z" west >/dev/null || fail "the hopper read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the hopper read-back opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AB_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  hopper contents after capture (parsed): $AB_CONTENTS_AFTER"
[ "$AB_CONTENTS_AFTER" = "$AB_CONTENTS_BEFORE" ] \
    || fail "the hopper contents changed across the capture (unstable snapshot): before $AB_CONTENTS_BEFORE, after $AB_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the hopper capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the hopper capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AB_READ_TITLE=$(ctl screen | screen_title)
AB_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AB_READ_TITLE' slots: $AB_READ_SLOTS"
[ "$AB_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the hopper capture is '$AB_READ_TITLE'"
[ "$AB_READ_SLOTS" = '[{"slot":300,"item":"minecraft:gold_nugget","count":1},{"slot":301,"item":"minecraft:flint","count":1}]' ] \
    || fail "the read-back slots after the hopper capture are $AB_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  hopper done: sneak capture wrote exactly the merged hopper contents (component, title, line exact), hopper unchanged exact (stable snapshot), plain read-back exact"
echo "== AC: sneak-click a filled dispenser captures its merged contents =="
DISPENSER_X=$((HOPPER_X - 2))
ctl command "execute in minecraft:the_end run fill $DISPENSER_X 100 $CHEST_Z $DISPENSER_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $DISPENSER_X 101 $CHEST_Z $DISPENSER_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$DISPENSER_X" 101 "$CHEST_Z" minecraft:dispenser >/dev/null || fail "the dispenser did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$DISPENSER_X" 101 "$CHEST_Z")" = "minecraft:dispenser" ] \
    || fail "the block at the dispenser cell is '$(block_name "$DISPENSER_X" 101 "$CHEST_Z")', not a dispenser"
ctl container "$DISPENSER_X" 101 "$CHEST_Z" minecraft:arrow 11 >/dev/null || fail "filling the dispenser with arrows failed"
ctl container "$DISPENSER_X" 101 "$CHEST_Z" minecraft:snowball 5 >/dev/null || fail "filling the dispenser with snowballs failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_AC=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_AC" ] && [ "$EMPTY_SLOT_AC" != null ] \
    || fail "no empty hotbar slot for the dispenser read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_AC + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DISPENSER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$DISPENSER_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain dispenser read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the dispenser read opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AC_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  dispenser contents before capture (parsed): $AC_CONTENTS_BEFORE"
[ "$AC_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:arrow","count":11},{"slot":301,"item":"minecraft:snowball","count":5}]' ] \
    || fail "the dispenser contents before capture are $AC_CONTENTS_BEFORE, expected arrow x11 then snowball x5"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DISPENSER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AC capture)"
AC_REPLY=""
for _try in 1 2 3; do
    ctl command "execute in minecraft:the_end run tp @s $((DISPENSER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    AC_REPLY=$(ctl interact "$DISPENSER_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  dispenser sneak interact (west, try $_try) reply: $AC_REPLY"
    grep -q '"ok":true' <<<"$AC_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"ok":true' <<<"$AC_REPLY" || fail "the sneak dispenser capture click failed"
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the dispenser capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AC_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the dispenser capture (parsed): $AC_AFTER"
AC_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:11,id:\\\"minecraft:arrow\\\"},{count:5,id:\\\"minecraft:snowball\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the dispenser capture (parsed): $AC_EXPECTED"
if [ "$SELFTEST_S11" = 1 ]; then
    echo "(selftest_s11: asserting the dispenser capture captured nothing)"
    [ "$AC_AFTER" != "$AC_EXPECTED" ] \
        || fail "SELFTEST: the sneak dispenser click captured arrow x11 + snowball x5 into the held module, so the assertion is alive (observed $AC_AFTER)"
fi
[ "$AC_AFTER" = "$AC_EXPECTED" ] \
    || fail "the dispenser capture did not write exactly the merged dispenser contents: got $AC_AFTER, expected $AC_EXPECTED"
AC_CAPTURE_TITLE=$(ctl screen | screen_title)
AC_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AC_CAPTURE_TITLE' slots: $AC_CAPTURE_SLOTS"
[ "$AC_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the dispenser capture title is '$AC_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AC_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:arrow","count":1},{"slot":301,"item":"minecraft:snowball","count":1}]' ] \
    || fail "the dispenser capture slots are $AC_CAPTURE_SLOTS"
AC_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:arrow x11, minecraft:snowball x5" | head -1 || true)
echo "  parsed capture line: '$AC_LINE'"
[ "$AC_LINE" = "Filter captured Mode: Whitelist: minecraft:arrow x11, minecraft:snowball x5" ] \
    || fail "the dispenser capture line is '$AC_LINE'"
AC_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-dispenser-screen.png"
ctl screenshot "$AC_SHOT" >/dev/null 2>&1 || echo "  (dispenser screenshot refused: $AC_SHOT)"
echo "  dispenser screenshot: $AC_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AC read-back: the dispenser is unchanged and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_AC + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DISPENSER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$DISPENSER_X" 101 "$CHEST_Z" west >/dev/null || fail "the dispenser read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the dispenser read-back opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AC_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  dispenser contents after capture (parsed): $AC_CONTENTS_AFTER"
[ "$AC_CONTENTS_AFTER" = "$AC_CONTENTS_BEFORE" ] \
    || fail "the dispenser contents changed across the capture: before $AC_CONTENTS_BEFORE, after $AC_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the dispenser capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the dispenser capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AC_READ_TITLE=$(ctl screen | screen_title)
AC_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AC_READ_TITLE' slots: $AC_READ_SLOTS"
[ "$AC_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the dispenser capture is '$AC_READ_TITLE'"
[ "$AC_READ_SLOTS" = '[{"slot":300,"item":"minecraft:arrow","count":1},{"slot":301,"item":"minecraft:snowball","count":1}]' ] \
    || fail "the read-back slots after the dispenser capture are $AC_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  dispenser done: sneak capture wrote exactly the merged dispenser contents (component, title, line exact), dispenser unchanged exact, plain read-back exact"
echo "== AD: sneak-click a filled dropper captures its merged contents =="
DROPPER_X=$((DISPENSER_X - 2))
ctl command "execute in minecraft:the_end run fill $DROPPER_X 100 $CHEST_Z $DROPPER_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $DROPPER_X 101 $CHEST_Z $DROPPER_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$DROPPER_X" 101 "$CHEST_Z" minecraft:dropper >/dev/null || fail "the dropper did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$DROPPER_X" 101 "$CHEST_Z")" = "minecraft:dropper" ] \
    || fail "the block at the dropper cell is '$(block_name "$DROPPER_X" 101 "$CHEST_Z")', not a dropper"
ctl container "$DROPPER_X" 101 "$CHEST_Z" minecraft:egg 4 >/dev/null || fail "filling the dropper with eggs failed"
ctl container "$DROPPER_X" 101 "$CHEST_Z" minecraft:ender_pearl 2 >/dev/null || fail "filling the dropper with pearls failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_AD=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_AD" ] && [ "$EMPTY_SLOT_AD" != null ] \
    || fail "no empty hotbar slot for the dropper read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_AD + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DROPPER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$DROPPER_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain dropper read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the dropper read opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AD_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  dropper contents before capture (parsed): $AD_CONTENTS_BEFORE"
[ "$AD_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:egg","count":4},{"slot":301,"item":"minecraft:ender_pearl","count":2}]' ] \
    || fail "the dropper contents before capture are $AD_CONTENTS_BEFORE, expected egg x4 then ender_pearl x2"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AD capture)"
AD_REPLY=""
for _try in 1 2 3; do
    ctl command "execute in minecraft:the_end run tp @s $((DROPPER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    AD_REPLY=$(ctl interact "$DROPPER_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  dropper sneak interact (west, try $_try) reply: $AD_REPLY"
    grep -q '"ok":true' <<<"$AD_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"ok":true' <<<"$AD_REPLY" || fail "the sneak dropper capture click failed"
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the dropper capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AD_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the dropper capture (parsed): $AD_AFTER"
AD_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:4,id:\\\"minecraft:egg\\\"},{count:2,id:\\\"minecraft:ender_pearl\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the dropper capture (parsed): $AD_EXPECTED"
if [ "$SELFTEST_S12" = 1 ]; then
    echo "(selftest_s12: asserting the dropper capture captured nothing)"
    [ "$AD_AFTER" != "$AD_EXPECTED" ] \
        || fail "SELFTEST: the sneak dropper click captured egg x4 + ender_pearl x2 into the held module, so the assertion is alive (observed $AD_AFTER)"
fi
[ "$AD_AFTER" = "$AD_EXPECTED" ] \
    || fail "the dropper capture did not write exactly the merged dropper contents: got $AD_AFTER, expected $AD_EXPECTED"
AD_CAPTURE_TITLE=$(ctl screen | screen_title)
AD_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AD_CAPTURE_TITLE' slots: $AD_CAPTURE_SLOTS"
[ "$AD_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the dropper capture title is '$AD_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AD_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:egg","count":1},{"slot":301,"item":"minecraft:ender_pearl","count":1}]' ] \
    || fail "the dropper capture slots are $AD_CAPTURE_SLOTS"
AD_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:egg x4, minecraft:ender_pearl x2" | head -1 || true)
echo "  parsed capture line: '$AD_LINE'"
[ "$AD_LINE" = "Filter captured Mode: Whitelist: minecraft:egg x4, minecraft:ender_pearl x2" ] \
    || fail "the dropper capture line is '$AD_LINE'"
AD_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-dropper-screen.png"
ctl screenshot "$AD_SHOT" >/dev/null 2>&1 || echo "  (dropper screenshot refused: $AD_SHOT)"
echo "  dropper screenshot: $AD_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AD read-back: the dropper is unchanged and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_AD + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DROPPER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$DROPPER_X" 101 "$CHEST_Z" west >/dev/null || fail "the dropper read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the dropper read-back opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AD_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  dropper contents after capture (parsed): $AD_CONTENTS_AFTER"
[ "$AD_CONTENTS_AFTER" = "$AD_CONTENTS_BEFORE" ] \
    || fail "the dropper contents changed across the capture: before $AD_CONTENTS_BEFORE, after $AD_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the dropper capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the dropper capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AD_READ_TITLE=$(ctl screen | screen_title)
AD_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AD_READ_TITLE' slots: $AD_READ_SLOTS"
[ "$AD_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the dropper capture is '$AD_READ_TITLE'"
[ "$AD_READ_SLOTS" = '[{"slot":300,"item":"minecraft:egg","count":1},{"slot":301,"item":"minecraft:ender_pearl","count":1}]' ] \
    || fail "the read-back slots after the dropper capture are $AD_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  dropper done: sneak capture wrote exactly the merged dropper contents (component, title, line exact), dropper unchanged exact, plain read-back exact"
echo "== AE: sneak-click a filled furnace (nothing feeding, no fuel) captures its merged contents =="
FURNACE_X=$((DROPPER_X - 2))
ctl command "execute in minecraft:the_end run fill $FURNACE_X 100 $CHEST_Z $FURNACE_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $FURNACE_X 101 $CHEST_Z $FURNACE_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$FURNACE_X" 101 "$CHEST_Z" minecraft:furnace >/dev/null || fail "the furnace did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$FURNACE_X" 101 "$CHEST_Z")" = "minecraft:furnace" ] \
    || fail "the block at the furnace cell is '$(block_name "$FURNACE_X" 101 "$CHEST_Z")', not a furnace"
ctl container "$FURNACE_X" 101 "$CHEST_Z" minecraft:cobblestone 8 >/dev/null || fail "filling the furnace with cobblestone failed"
ctl container "$FURNACE_X" 101 "$CHEST_Z" minecraft:dirt 3 >/dev/null || fail "filling the furnace with dirt failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_AE=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_AE" ] && [ "$EMPTY_SLOT_AE" != null ] \
    || fail "no empty hotbar slot for the furnace read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_AE + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((FURNACE_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$FURNACE_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain furnace read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the furnace read opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AE_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  furnace contents before capture (parsed): $AE_CONTENTS_BEFORE"
[ "$AE_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:cobblestone","count":8},{"slot":301,"item":"minecraft:dirt","count":3}]' ] \
    || fail "the furnace contents before capture are $AE_CONTENTS_BEFORE, expected cobblestone x8 then dirt x3"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AE capture)"
AE_REPLY=""
for _try in 1 2 3; do
    ctl command "execute in minecraft:the_end run tp @s $((FURNACE_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    AE_REPLY=$(ctl interact "$FURNACE_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  furnace sneak interact (west, try $_try) reply: $AE_REPLY"
    grep -q '"ok":true' <<<"$AE_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"ok":true' <<<"$AE_REPLY" || fail "the sneak furnace capture click failed"
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the furnace capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AE_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the furnace capture (parsed): $AE_AFTER"
AE_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:8,id:\\\"minecraft:cobblestone\\\"},{count:3,id:\\\"minecraft:dirt\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the furnace capture (parsed): $AE_EXPECTED"
if [ "$SELFTEST_S13" = 1 ]; then
    echo "(selftest_s13: asserting the furnace capture captured nothing)"
    [ "$AE_AFTER" != "$AE_EXPECTED" ] \
        || fail "SELFTEST: the sneak furnace click captured cobblestone x8 + dirt x3 into the held module, so the assertion is alive (observed $AE_AFTER)"
fi
[ "$AE_AFTER" = "$AE_EXPECTED" ] \
    || fail "the furnace capture did not write exactly the merged furnace contents: got $AE_AFTER, expected $AE_EXPECTED"
AE_CAPTURE_TITLE=$(ctl screen | screen_title)
AE_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AE_CAPTURE_TITLE' slots: $AE_CAPTURE_SLOTS"
[ "$AE_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the furnace capture title is '$AE_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AE_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:cobblestone","count":1},{"slot":301,"item":"minecraft:dirt","count":1}]' ] \
    || fail "the furnace capture slots are $AE_CAPTURE_SLOTS"
AE_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3" | head -1 || true)
echo "  parsed capture line: '$AE_LINE'"
[ "$AE_LINE" = "Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3" ] \
    || fail "the furnace capture line is '$AE_LINE'"
AE_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-furnace-screen.png"
ctl screenshot "$AE_SHOT" >/dev/null 2>&1 || echo "  (furnace screenshot refused: $AE_SHOT)"
echo "  furnace screenshot: $AE_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AE read-back: the furnace is unchanged and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_AE + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((FURNACE_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$FURNACE_X" 101 "$CHEST_Z" west >/dev/null || fail "the furnace read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the furnace read-back opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AE_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  furnace contents after capture (parsed): $AE_CONTENTS_AFTER"
[ "$AE_CONTENTS_AFTER" = "$AE_CONTENTS_BEFORE" ] \
    || fail "the furnace contents changed across the capture: before $AE_CONTENTS_BEFORE, after $AE_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the furnace capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the furnace capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AE_READ_TITLE=$(ctl screen | screen_title)
AE_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AE_READ_TITLE' slots: $AE_READ_SLOTS"
[ "$AE_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the furnace capture is '$AE_READ_TITLE'"
[ "$AE_READ_SLOTS" = '[{"slot":300,"item":"minecraft:cobblestone","count":1},{"slot":301,"item":"minecraft:dirt","count":1}]' ] \
    || fail "the read-back slots after the furnace capture are $AE_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  furnace done: sneak capture wrote exactly the merged furnace contents (component, title, line exact), furnace unchanged exact (stable snapshot), plain read-back exact"
echo "== AF: sneak-click a filled brewing stand captures its merged contents =="
STAND_X=$((FURNACE_X - 2))
ctl command "execute in minecraft:the_end run fill $STAND_X 100 $CHEST_Z $STAND_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $STAND_X 101 $CHEST_Z $STAND_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$STAND_X" 101 "$CHEST_Z" minecraft:brewing_stand >/dev/null || fail "the brewing stand did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$STAND_X" 101 "$CHEST_Z")" = "minecraft:brewing_stand" ] \
    || fail "the block at the stand cell is '$(block_name "$STAND_X" 101 "$CHEST_Z")', not a brewing stand"
ctl container "$STAND_X" 101 "$CHEST_Z" minecraft:glass_bottle 3 >/dev/null || fail "filling the stand with bottles failed"
ctl container "$STAND_X" 101 "$CHEST_Z" minecraft:gunpowder 2 >/dev/null || fail "filling the stand with gunpowder failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_AF=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_AF" ] && [ "$EMPTY_SLOT_AF" != null ] \
    || fail "no empty hotbar slot for the stand read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_AF + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((STAND_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$STAND_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain stand read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the stand read opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AF_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  stand contents before capture (parsed): $AF_CONTENTS_BEFORE"
[ "$AF_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:glass_bottle","count":3},{"slot":301,"item":"minecraft:gunpowder","count":2}]' ] \
    || fail "the stand contents before capture are $AF_CONTENTS_BEFORE, expected glass_bottle x3 then gunpowder x2"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AF capture)"
AF_REPLY=""
for _try in 1 2 3; do
    ctl command "execute in minecraft:the_end run tp @s $((STAND_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    AF_REPLY=$(ctl interact "$STAND_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  stand sneak interact (west, try $_try) reply: $AF_REPLY"
    grep -q '"ok":true' <<<"$AF_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"ok":true' <<<"$AF_REPLY" || fail "the sneak stand capture click failed"
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the stand capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AF_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the stand capture (parsed): $AF_AFTER"
AF_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:3,id:\\\"minecraft:glass_bottle\\\"},{count:2,id:\\\"minecraft:gunpowder\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the stand capture (parsed): $AF_EXPECTED"
if [ "$SELFTEST_S14" = 1 ]; then
    echo "(selftest_s14: asserting the stand capture captured nothing)"
    [ "$AF_AFTER" != "$AF_EXPECTED" ] \
        || fail "SELFTEST: the sneak stand click captured glass_bottle x3 + gunpowder x2 into the held module, so the assertion is alive (observed $AF_AFTER)"
fi
[ "$AF_AFTER" = "$AF_EXPECTED" ] \
    || fail "the stand capture did not write exactly the merged stand contents: got $AF_AFTER, expected $AF_EXPECTED"
AF_CAPTURE_TITLE=$(ctl screen | screen_title)
AF_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AF_CAPTURE_TITLE' slots: $AF_CAPTURE_SLOTS"
[ "$AF_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the stand capture title is '$AF_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AF_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:glass_bottle","count":1},{"slot":301,"item":"minecraft:gunpowder","count":1}]' ] \
    || fail "the stand capture slots are $AF_CAPTURE_SLOTS"
AF_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:glass_bottle x3, minecraft:gunpowder x2" | head -1 || true)
echo "  parsed capture line: '$AF_LINE'"
[ "$AF_LINE" = "Filter captured Mode: Whitelist: minecraft:glass_bottle x3, minecraft:gunpowder x2" ] \
    || fail "the stand capture line is '$AF_LINE'"
AF_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-brewingstand-screen.png"
ctl screenshot "$AF_SHOT" >/dev/null 2>&1 || echo "  (stand screenshot refused: $AF_SHOT)"
echo "  stand screenshot: $AF_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AF read-back: the stand is unchanged and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_AF + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((STAND_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$STAND_X" 101 "$CHEST_Z" west >/dev/null || fail "the stand read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the stand read-back opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AF_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  stand contents after capture (parsed): $AF_CONTENTS_AFTER"
[ "$AF_CONTENTS_AFTER" = "$AF_CONTENTS_BEFORE" ] \
    || fail "the stand contents changed across the capture: before $AF_CONTENTS_BEFORE, after $AF_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the stand capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the stand capture opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
AF_READ_TITLE=$(ctl screen | screen_title)
AF_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AF_READ_TITLE' slots: $AF_READ_SLOTS"
[ "$AF_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the stand capture is '$AF_READ_TITLE'"
[ "$AF_READ_SLOTS" = '[{"slot":300,"item":"minecraft:glass_bottle","count":1},{"slot":301,"item":"minecraft:gunpowder","count":1}]' ] \
    || fail "the read-back slots after the stand capture are $AF_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  stand done: sneak capture wrote exactly the merged stand contents (component, title, line exact), stand unchanged exact, plain read-back exact"
echo "== AG: sneak-click a filled crafter captures its merged contents =="
CRAFTER_X=$((STAND_X - 2))
ctl command "execute in minecraft:the_end run fill $CRAFTER_X 100 $CHEST_Z $CRAFTER_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $CRAFTER_X 101 $CHEST_Z $CRAFTER_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl setblock "$CRAFTER_X" 101 "$CHEST_Z" minecraft:crafter >/dev/null || fail "the crafter did not place"
ctl wait 4 >/dev/null
[ "$(block_name "$CRAFTER_X" 101 "$CHEST_Z")" = "minecraft:crafter" ] \
    || fail "the block at the crafter cell is '$(block_name "$CRAFTER_X" 101 "$CHEST_Z")', not a crafter"
ctl container "$CRAFTER_X" 101 "$CHEST_Z" minecraft:oak_planks 6 >/dev/null || fail "filling the crafter with oak planks failed"
ctl container "$CRAFTER_X" 101 "$CHEST_Z" minecraft:stick 4 >/dev/null || fail "filling the crafter with sticks failed"
ctl wait 6 >/dev/null
EMPTY_SLOT_AG=$(ctl inventory | jq -r '[.hotbar[] | select(.item == null) | .slot] | first // ""')
[ -n "$EMPTY_SLOT_AG" ] && [ "$EMPTY_SLOT_AG" != null ] \
    || fail "no empty hotbar slot for the crafter read: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((EMPTY_SLOT_AG + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((CRAFTER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$CRAFTER_X" 101 "$CHEST_Z" west >/dev/null || fail "the plain crafter read interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the crafter read opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AG_CONTENTS_BEFORE=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  crafter contents before capture (parsed): $AG_CONTENTS_BEFORE"
[ "$AG_CONTENTS_BEFORE" = '[{"slot":300,"item":"minecraft:oak_planks","count":6},{"slot":301,"item":"minecraft:stick","count":4}]' ] \
    || fail "the crafter contents before capture are $AG_CONTENTS_BEFORE, expected oak_planks x6 then stick x4"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AG capture)"
AG_REPLY=""
for _try in 1 2 3; do
    ctl command "execute in minecraft:the_end run tp @s $((CRAFTER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    AG_REPLY=$(ctl interact "$CRAFTER_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  crafter sneak interact (west, try $_try) reply: $AG_REPLY"
    grep -q '"ok":true' <<<"$AG_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"ok":true' <<<"$AG_REPLY" || fail "the sneak crafter capture click failed"
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the crafter capture opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AG_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the crafter capture (parsed): $AG_AFTER"
AG_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:6,id:\\\"minecraft:oak_planks\\\"},{count:4,id:\\\"minecraft:stick\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the crafter capture (parsed): $AG_EXPECTED"
if [ "$SELFTEST_S15" = 1 ]; then
    echo "(selftest_s15: asserting the crafter capture captured nothing)"
    [ "$AG_AFTER" != "$AG_EXPECTED" ] \
        || fail "SELFTEST: the sneak crafter click captured oak_planks x6 + stick x4 into the held module, so the assertion is alive (observed $AG_AFTER)"
fi
[ "$AG_AFTER" = "$AG_EXPECTED" ] \
    || fail "the crafter capture did not write exactly the merged crafter contents: got $AG_AFTER, expected $AG_EXPECTED"
AG_CAPTURE_TITLE=$(ctl screen | screen_title)
AG_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AG_CAPTURE_TITLE' slots: $AG_CAPTURE_SLOTS"
[ "$AG_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the crafter capture title is '$AG_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AG_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:oak_planks","count":1},{"slot":301,"item":"minecraft:stick","count":1}]' ] \
    || fail "the crafter capture slots are $AG_CAPTURE_SLOTS"
AG_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:oak_planks x6, minecraft:stick x4" | head -1 || true)
echo "  parsed capture line: '$AG_LINE'"
[ "$AG_LINE" = "Filter captured Mode: Whitelist: minecraft:oak_planks x6, minecraft:stick x4" ] \
    || fail "the crafter capture line is '$AG_LINE'"
AG_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-crafter-screen.png"
ctl screenshot "$AG_SHOT" >/dev/null 2>&1 || echo "  (crafter screenshot refused: $AG_SHOT)"
echo "  crafter screenshot: $AG_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AG read-back: the crafter is unchanged and a plain use reopens the captured view =="
ctl select $((EMPTY_SLOT_AG + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((CRAFTER_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$CRAFTER_X" 101 "$CHEST_Z" west >/dev/null || fail "the crafter read-back interact failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the crafter read-back opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AG_CONTENTS_AFTER=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  crafter contents after capture (parsed): $AG_CONTENTS_AFTER"
[ "$AG_CONTENTS_AFTER" = "$AG_CONTENTS_BEFORE" ] \
    || fail "the crafter contents changed across the capture: before $AG_CONTENTS_BEFORE, after $AG_CONTENTS_AFTER"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the crafter capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the crafter capture opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AG_READ_TITLE=$(ctl screen | screen_title)
AG_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AG_READ_TITLE' slots: $AG_READ_SLOTS"
[ "$AG_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the crafter capture is '$AG_READ_TITLE'"
[ "$AG_READ_SLOTS" = '[{"slot":300,"item":"minecraft:oak_planks","count":1},{"slot":301,"item":"minecraft:stick","count":1}]' ] \
    || fail "the read-back slots after the crafter capture are $AG_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  crafter done: sneak capture wrote exactly the merged crafter contents (component, title, line exact), crafter unchanged exact, plain read-back exact"
echo "== AH: sneak-click a filled unlit campfire captures its merged contents =="
CAMP_X=$((CRAFTER_X - 2))
ctl command "execute in minecraft:the_end run fill $CAMP_X 100 $CHEST_Z $CAMP_X 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $CAMP_X 101 $CHEST_Z $CAMP_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run setblock $CAMP_X 101 $CHEST_Z minecraft:campfire[lit=false]" >/dev/null
ctl wait 4 >/dev/null
[ "$(block_name "$CAMP_X" 101 "$CHEST_Z")" = "minecraft:campfire" ] \
    || fail "the block at the campfire cell is '$(block_name "$CAMP_X" 101 "$CHEST_Z")', not a campfire"
ctl command "execute in minecraft:the_end run data modify block $CAMP_X 101 $CHEST_Z Items set value [{Slot:0b,id:\"minecraft:cobblestone\",count:8},{Slot:1b,id:\"minecraft:dirt\",count:3}]" >/dev/null || fail "filling the campfire Items failed"
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run data get block $CAMP_X 101 $CHEST_Z" >/dev/null
ctl wait 4 >/dev/null
AH_BEFORE=$(ctl messages 40 | jq -r '.chat[]' | grep -F 'has the following block data' | tail -1 || true)
echo "  campfire persisted Items before capture (data get, parsed line): $AH_BEFORE"
grep -Eq 'Slot:\s*0b' <<<"$AH_BEFORE" || fail "the campfire cobblestone entry carries no Slot 0 key: $AH_BEFORE"
grep -Eq 'count:\s*8' <<<"$AH_BEFORE" || fail "the campfire cobblestone entry is not count 8: $AH_BEFORE"
grep -qF 'minecraft:dirt' <<<"$AH_BEFORE" || fail "the campfire Items before capture lack the dirt entry: $AH_BEFORE"
grep -Eq 'Slot:\s*1b' <<<"$AH_BEFORE" || fail "the campfire dirt entry carries no Slot 1 key: $AH_BEFORE"
grep -Eq 'count:\s*3' <<<"$AH_BEFORE" || fail "the campfire dirt entry is not count 3: $AH_BEFORE"
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AH capture)"
AH_REPLY=""
for _try in 1 2 3; do
    ctl command "execute in minecraft:the_end run tp @s $((CAMP_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    AH_REPLY=$(ctl interact "$CAMP_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  campfire sneak interact (west, try $_try) reply: $AH_REPLY"
    grep -q '"ok":true' <<<"$AH_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"ok":true' <<<"$AH_REPLY" || fail "the sneak campfire capture click failed"
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the campfire capture opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AH_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the campfire capture (parsed): $AH_AFTER"
AH_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:8,id:\\\"minecraft:cobblestone\\\"},{count:3,id:\\\"minecraft:dirt\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT}]"
echo "  filter entry expected after the campfire capture (parsed): $AH_EXPECTED"
if [ "$SELFTEST_S16" = 1 ]; then
    echo "(selftest_s16: asserting the campfire capture captured nothing)"
    [ "$AH_AFTER" != "$AH_EXPECTED" ] \
        || fail "SELFTEST: the sneak campfire click captured cobblestone x8 + dirt x3 into the held module, so the assertion is alive (observed $AH_AFTER)"
fi
[ "$AH_AFTER" = "$AH_EXPECTED" ] \
    || fail "the campfire capture did not write exactly the merged campfire contents: got $AH_AFTER, expected $AH_EXPECTED"
AH_CAPTURE_TITLE=$(ctl screen | screen_title)
AH_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AH_CAPTURE_TITLE' slots: $AH_CAPTURE_SLOTS"
[ "$AH_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the campfire capture title is '$AH_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AH_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:cobblestone","count":1},{"slot":301,"item":"minecraft:dirt","count":1}]' ] \
    || fail "the campfire capture slots are $AH_CAPTURE_SLOTS"
AH_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3" | head -1 || true)
echo "  parsed capture line: '$AH_LINE'"
[ "$AH_LINE" = "Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3" ] \
    || fail "the campfire capture line is '$AH_LINE'"
AH_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-campfire-screen.png"
ctl screenshot "$AH_SHOT" >/dev/null 2>&1 || echo "  (campfire screenshot refused: $AH_SHOT)"
echo "  campfire screenshot: $AH_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AH read-back: the campfire is unchanged and a plain use reopens the captured view =="
ctl command "execute in minecraft:the_end run data get block $CAMP_X 101 $CHEST_Z" >/dev/null
ctl wait 4 >/dev/null
AH_AFTER_ITEMS=$(ctl messages 40 | jq -r '.chat[]' | grep -F 'has the following block data' | tail -1 || true)
echo "  campfire persisted Items after capture (data get, parsed line): $AH_AFTER_ITEMS"
[ "$AH_AFTER_ITEMS" = "$AH_BEFORE" ] \
    || fail "the campfire persisted Items changed across the capture: before $AH_BEFORE, after $AH_AFTER_ITEMS"
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the campfire capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the campfire capture opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AH_READ_TITLE=$(ctl screen | screen_title)
AH_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AH_READ_TITLE' slots: $AH_READ_SLOTS"
[ "$AH_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the campfire capture is '$AH_READ_TITLE'"
[ "$AH_READ_SLOTS" = '[{"slot":300,"item":"minecraft:cobblestone","count":1},{"slot":301,"item":"minecraft:dirt","count":1}]' ] \
    || fail "the read-back slots after the campfire capture are $AH_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  campfire done: sneak capture wrote exactly the merged campfire contents (component, title, line exact), campfire unchanged exact, plain read-back exact"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  removal done: emerald entry removed exact (component, title, line and slots), second click inert exact"
echo "== S restore: a chest recapture restores the captured entry exact for Q =="
ctl select $((FILTER_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (S restore)"
ctl interact "$SX" 101 "$CHEST_Z" west >/dev/null || fail "the S restore sneak click on the chest failed"
ctl wait 6 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the S restore click opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
S_RESTORE_TITLE=$(ctl screen | screen_title)
echo "  restore title (parsed): '$S_RESTORE_TITLE'"
[ "$S_RESTORE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the restore title is '$S_RESTORE_TITLE', expected 'Mode: Whitelist (2 entries)'"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
S_RESTORED=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the restore (parsed): $S_RESTORED"
[ "$S_RESTORED" = "$FILTER_AFTER" ] \
    || fail "the restore recapture did not restore the captured entry exact: got $S_RESTORED, expected $FILTER_AFTER"
echo "  restore done: chest recapture restored the exact captured entry (Q sees phase M's entry)"

echo "== Q: filter sneak-click-a-block entry (machine_infuser at [202,101,0]; air and chest controls inert) =="
# The module still holds phase M's capture (diamond x5, emerald x5,
# Whitelist); Q adds the placed machine itself as one merged entry. The
# machine stands as phase P re-placed it (facing west, P_* numbers).
FILTER_SLOT_Q=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:filter_module")][0].slot')
[ -n "$FILTER_SLOT_Q" ] && [ "$FILTER_SLOT_Q" != null ] \
    || fail "the filter_module is not in the hotbar for the block entry: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((FILTER_SLOT_Q + 1)) >/dev/null
ctl wait 3 >/dev/null
Q_BEFORE=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry before Q (parsed): $Q_BEFORE"
[ "$Q_BEFORE" = "$FILTER_AFTER" ] \
    || fail "the filter entry before Q is not phase M's captured entry: $Q_BEFORE (expected $FILTER_AFTER)"
info "$SX" 101 0
Q_BLOCK_BEFORE=$(ctl block "$SX" 101 0)
Q_STATE_BEFORE=$(jq -r '.state // empty' <<<"$Q_BLOCK_BEFORE")
echo "  machine before Q: state '$Q_STATE_BEFORE' (energy=$ENERGY infusing=$INFUSING block=$BLOCK_INFUSED shard='$SHARD' target='$TARGET')"
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
echo "== Q air control: a sneak use in air adds nothing =="
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (Q air control)"
ctl look 0 -90 >/dev/null || fail "looking at the sky failed (Q air control)"
ctl wait 3 >/dev/null
Q_TARGET=$(ctl state | jq -r '.target.block // "none"')
[ "$Q_TARGET" = "none" ] || [ "$Q_TARGET" = "minecraft:air" ] \
    || fail "the crosshair still targets '$Q_TARGET', so the Q air use would be a block click"
ctl use-item >/dev/null || fail "the sneak air use of the filter_module failed (Q air control)"
ctl wait 8 >/dev/null
Q_AIR=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the sneak air use (parsed): $Q_AIR"
[ "$Q_AIR" = "$Q_BEFORE" ] \
    || fail "the sneak air use changed the stored filter: before $Q_BEFORE, after $Q_AIR"
echo "== Q chest control: a sneak click on the chest captures the same contents and adds no chest entry =="
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 ${CHEST_Z}.5" >/dev/null
ctl wait 6 >/dev/null
# The held shift did not survive the teleport (measured Q run 1: sneaking
# read false at the chest); press it again across this click, as phase M does.
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (Q chest control)"
ctl interact "$SX" 101 "$CHEST_Z" west >/dev/null || fail "the Q chest-control sneak click failed"
ctl wait 6 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the Q chest-control click opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
Q_CHEST_TITLE=$(ctl screen | screen_title)
echo "  Q chest-control parsed title: '$Q_CHEST_TITLE'"
[ "$Q_CHEST_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the Q chest-control title is '$Q_CHEST_TITLE', expected the captured 'Mode: Whitelist (2 entries)'"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
Q_CHEST=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the Q chest control (parsed): $Q_CHEST"
[ "$Q_CHEST" = "$Q_BEFORE" ] \
    || fail "the Q chest control changed the stored filter (or added a chest entry): before $Q_BEFORE, after $Q_CHEST"
echo "== Q entry: sneak-click the placed machine_infuser; the held module gains exactly that block id count 1 =="
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (Q entry)"
ctl interact "$SX" 101 0 up >/dev/null || fail "the Q sneak click on the machine failed"
ctl wait 8 >/dev/null
ctl key shift up >/dev/null
ctl wait 3 >/dev/null
Q_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the block entry (parsed): $Q_AFTER"
Q_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:5,id:\\\"minecraft:diamond\\\"},{count:5,id:\\\"minecraft:emerald\\\"},{count:1,id:\\\"rftoolsbase:machine_infuser\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT_Q}]"
echo "  filter entry expected (parsed): $Q_EXPECTED"
[ "$Q_AFTER" = "$Q_EXPECTED" ] \
    || fail "the sneak-click block entry did not merge exactly rftoolsbase:machine_infuser x1 into the captured filter: got $Q_AFTER, expected $Q_EXPECTED"
Q_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:diamond x5, minecraft:emerald x5, rftoolsbase:machine_infuser x1" | head -1 || true)
echo "  parsed entry line: '$Q_LINE'"
[ "$Q_LINE" = "Filter captured Mode: Whitelist: minecraft:diamond x5, minecraft:emerald x5, rftoolsbase:machine_infuser x1" ] \
    || fail "the entry line is '$Q_LINE'"
echo "== Q read-back: a plain use reopens the view with the block entry; the machine is unchanged =="
# The entry click opened the read view; close it before the plain use (a
# click with a screen open is refused — measured Q run 2).
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the entry failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the entry opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 3 >/dev/null
Q_READ_TITLE=$(ctl screen | screen_title)
Q_READ_FILLED=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$Q_READ_TITLE' slots: $Q_READ_FILLED"
[ "$Q_READ_TITLE" = "Mode: Whitelist (3 entries)" ] \
    || fail "the read-back title after the entry is '$Q_READ_TITLE'"
[ "$Q_READ_FILLED" = '[{"slot":300,"item":"minecraft:diamond","count":1},{"slot":301,"item":"minecraft:emerald","count":1},{"slot":302,"item":"rftoolsbase:machine_infuser","count":1}]' ] \
    || fail "the read-back slots after the entry are $Q_READ_FILLED"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
Q_BLOCK_AFTER=$(ctl block "$SX" 101 0)
Q_STATE_AFTER=$(jq -r '.state // empty' <<<"$Q_BLOCK_AFTER")
echo "  machine state after Q: '$Q_STATE_AFTER' (before '$Q_STATE_BEFORE')"
[ "$Q_STATE_AFTER" = "$Q_STATE_BEFORE" ] \
    || fail "the sneak-click entry changed the machine block: '$Q_STATE_BEFORE' -> '$Q_STATE_AFTER'"
info "$SX" 101 0
[ "$ENERGY" = "$P_ENERGY" ] && [ "$INFUSING" = "$P_INFUSING" ] && [ "$BLOCK_INFUSED" = "$P_BLOCK" ] \
    && [ "$SHARD" = "$P_SHARD" ] && [ "$TARGET" = "$P_TARGET" ] \
    && [ "$SHARD_COUNT" = "$P_SHARD_COUNT" ] && [ "$TARGET_COUNT" = "$P_TARGET_COUNT" ] && [ "$TARGET_LEVEL" = "$P_TARGET_LEVEL" ] \
    || fail "the sneak-click entry changed the machine's numbers: energy $P_ENERGY->$ENERGY infusing $P_INFUSING->$INFUSING block $P_BLOCK->$BLOCK_INFUSED shard '$P_SHARD'->'$SHARD' target '$P_TARGET'->'$TARGET'"
echo "  entry done: rftoolsbase:machine_infuser x1 merged into the captured entries (parsed component + line + read view exact), block state and numbers unchanged exact, air and chest controls inert exact"

echo "== N: crafting_card crafts x8 (pC/rp), its GUI stores machine_frame, controls store nothing =="
give_set minecraft:paper 2 minecraft:redstone 1 minecraft:crafting_table 1
open_table "$SX" 101 12
place_one minecraft:paper 100
place_one minecraft:crafting_table 101
place_one minecraft:redstone 103
place_one minecraft:paper 104
card_result=$(craft_result)
echo "  crafting_card pattern -> '$card_result'"
[ "$card_result" = "rftoolsbase:crafting_card x8" ] \
    || fail "the crafting_card recipe did not craft x8 (got '$card_result'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:crafting_card)" -eq 8 ] || fail "the crafted crafting cards are not x8 in the inventory ($(count_item rftoolsbase:crafting_card))"
for spent in minecraft:paper minecraft:redstone minecraft:crafting_table; do
    [ "$(count_item "$spent")" -eq 0 ] || fail "$spent was not consumed ($(count_item "$spent") left)"
done
[ "$(grid_items)" = "[]" ] || fail "the grid was not emptied: $(grid_items)"
echo "  card done: crafting_card=$(count_item rftoolsbase:crafting_card), paper=$(count_item minecraft:paper), redstone=$(count_item minecraft:redstone), crafting_table=$(count_item minecraft:crafting_table)"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
CARD_SLOT=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:crafting_card")][0].slot')
[ -n "$CARD_SLOT" ] && [ "$CARD_SLOT" != null ] \
    || fail "the crafted crafting_card is not in the hotbar: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((CARD_SLOT + 1)) >/dev/null
ctl wait 3 >/dev/null
card_entry() { ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:crafting_card")]'; }
# A plain use opens the card GUI (the blockless crafting station): interact
# with the stone floor beside the player, as the module's plain use does.
# ctl reports the blockless station as screen `inventory` (craft_size 3,
# slots 100-108 + result 200 — measured in probe-open.log, screenshot read),
# not `container`, so the open is waited on by its grid slots, not its name.
open_card() {
    ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
    ctl wait 6 >/dev/null
    ctl interact "$X0" 100 0 up >/dev/null || fail "the plain crafting_card use failed"
    local tries=0 grid=""
    while [ "$tries" -lt 30 ]; do
        ctl wait 5 >/dev/null
        grid=$(ctl screen | jq '[.slots[]? | select(.slot >= 100 and .slot <= 108)] | length')
        [ "$grid" = 9 ] && break
        tries=$((tries + 1))
    done
    [ "$grid" = 9 ] \
        || fail "the plain use opened no card GUI (screen=$(ctl state | jq -r '.screen // ""'), grid slots '$grid')"
    ctl wait 3 >/dev/null
}
echo "== N empty-card control: open the fresh card GUI and close it empty; nothing is stored =="
CARD_FRESH=$(card_entry)
echo "  card entry before the empty open (parsed): $CARD_FRESH"
case "$CARD_FRESH" in
    *'"components"'*) fail "the fresh card already carries a component: $CARD_FRESH" ;;
    *) echo "  fresh card parsed: no stored-recipe component" ;;
esac
open_card
CARD_GRID_OPEN=$(grid_items)
CARD_SCREEN=$(ctl screen | jq -c '{screen: .screen, filled: [.slots[]? | select(.item != null) | {slot, item, count}]}')
echo "  card GUI screen on open: $CARD_SCREEN"
echo "  parsed card GUI grid on open: $CARD_GRID_OPEN"
[ "$CARD_GRID_OPEN" = "[]" ] || fail "the freshly opened card GUI grid is not empty: $CARD_GRID_OPEN"
ctl close >/dev/null 2>&1 || true
ctl wait 6 >/dev/null
CARD_AFTER_EMPTY=$(card_entry)
echo "  card entry after the empty close (parsed): $CARD_AFTER_EMPTY"
[ "$CARD_AFTER_EMPTY" = "$CARD_FRESH" ] \
    || fail "closing the empty card GUI stored something: before $CARD_FRESH, after $CARD_AFTER_EMPTY"
echo "== N store: fill the card GUI with the machine_frame grid (ili/g g/ili) and close it =="
ctl give minecraft:iron_ingot 4 >/dev/null
ctl give minecraft:lapis_lazuli 2 >/dev/null
ctl give minecraft:gold_nugget 2 >/dev/null
ctl wait 6 >/dev/null
open_card
place_one minecraft:iron_ingot 100
place_one minecraft:lapis_lazuli 101
place_one minecraft:iron_ingot 102
place_one minecraft:gold_nugget 103
place_one minecraft:gold_nugget 105
place_one minecraft:iron_ingot 106
place_one minecraft:lapis_lazuli 107
place_one minecraft:iron_ingot 108
STORE_RESULT=$(craft_result)
echo "  machine_frame pattern in the card GUI -> '$STORE_RESULT'"
[ "$STORE_RESULT" = "rftoolsbase:machine_frame x1" ] \
    || fail "the machine_frame grid in the card GUI matched nothing (got '$STORE_RESULT'; grid $(grid_items))"
SHOT="${E2E_TMP:-/tmp/opencode}/rftoolsbase-card-screen.png"
ctl screenshot "$SHOT" >/dev/null 2>&1 || echo "  (screenshot refused: $SHOT)"
echo "  card GUI screenshot: $SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 8 >/dev/null
CARD_STORED=$(card_entry)
echo "  card entry after the store close (parsed): $CARD_STORED"
STORE_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 "Crafting card stored" || true)
echo "  parsed store line: '$STORE_LINE'"
[ "$STORE_LINE" = "Crafting card stored Item: rftoolsbase:machine_frame x1 (recipe rftoolsbase:machine_frame)" ] \
    || fail "the store line is '$STORE_LINE'"
CARD_COMPONENTS=$(jq -r '[.[] | (.components // "")] | join(" ")' <<<"$CARD_STORED")
echo "  parsed stored components: $CARD_COMPONENTS"
CARD_EXPECTED='{"rftoolsbase:crafting_card":{grid:["minecraft:iron_ingot","minecraft:lapis_lazuli","minecraft:iron_ingot","minecraft:gold_nugget","","minecraft:gold_nugget","minecraft:iron_ingot","minecraft:lapis_lazuli","minecraft:iron_ingot"],recipe:"rftoolsbase:machine_frame",result:"rftoolsbase:machine_frame",result_count:1}}'
[ "$CARD_COMPONENTS" = "$CARD_EXPECTED" ] \
    || fail "the stored component is not the exact machine_frame recipe: got $CARD_COMPONENTS"
echo "  stored component parsed exact (recipe, result x1, nine grid cells)"
[ "$(count_item minecraft:iron_ingot)" -eq 4 ] || fail "the store consumed iron ingots ($(count_item minecraft:iron_ingot) left, expected the 4 given back)"
[ "$(count_item minecraft:lapis_lazuli)" -eq 2 ] || fail "the store consumed lapis lazuli ($(count_item minecraft:lapis_lazuli) left)"
[ "$(count_item minecraft:gold_nugget)" -eq 2 ] || fail "the store consumed gold nuggets ($(count_item minecraft:gold_nugget) left)"
[ "$(count_item rftoolsbase:crafting_card)" -eq 8 ] || fail "the card stack changed on store ($(count_item rftoolsbase:crafting_card))"
echo "  store done: recipe+grid on the card parsed, ingredients returned exact, cards=$(count_item rftoolsbase:crafting_card)"
echo "== N read-back: reopen the card GUI and close it empty; the stored recipe is unchanged exact =="
open_card
[ "$(grid_items)" = "[]" ] || fail "the reopened card GUI grid is not empty: $(grid_items)"
echo "  reopened card GUI grid parsed empty (the recipe lives on the card, read above)"
ctl close >/dev/null 2>&1 || true
ctl wait 8 >/dev/null
CARD_AFTER_REOPEN=$(card_entry)
echo "  card entry after the reopen+empty close (parsed): $CARD_AFTER_REOPEN"
[ "$CARD_AFTER_REOPEN" = "$CARD_STORED" ] \
    || fail "the empty reopen changed the stored recipe: stored $CARD_STORED, after $CARD_AFTER_REOPEN"
echo "== N stone control: a stone-filled card GUI stores nothing and keeps the stored recipe exact =="
ctl give minecraft:stone 9 >/dev/null
ctl wait 6 >/dev/null
STONE_BEFORE=$(count_item minecraft:stone)
open_card
place_one minecraft:stone 100
place_one minecraft:stone 101
place_one minecraft:stone 102
place_one minecraft:stone 103
place_one minecraft:stone 104
place_one minecraft:stone 105
place_one minecraft:stone 106
place_one minecraft:stone 107
place_one minecraft:stone 108
STONE_RESULT=$(craft_result)
echo "  stone-filled card GUI pattern -> '$STONE_RESULT'"
[ "$STONE_RESULT" = "empty" ] || fail "the stone grid matched '$STONE_RESULT' in the card GUI"
[ "$(grid_items | jq -c '[.[] | select(.item == "minecraft:stone")] | length')" = "9" ] \
    || fail "the stone grid did not fill the card GUI: $(grid_items)"
ctl close >/dev/null 2>&1 || true
ctl wait 8 >/dev/null
CARD_AFTER_STONE=$(card_entry)
echo "  card entry after the stone close (parsed): $CARD_AFTER_STONE"
[ "$CARD_AFTER_STONE" = "$CARD_STORED" ] \
    || fail "the stone grid changed the stored recipe: stored $CARD_STORED, after $CARD_AFTER_STONE"
[ "$(count_item minecraft:stone)" -eq "$STONE_BEFORE" ] \
    || fail "the stone control changed the stone count: $STONE_BEFORE -> $(count_item minecraft:stone)"
echo "  stone control done: nothing stored, stored recipe unchanged exact, stone=$(count_item minecraft:stone)"
echo "== O: the smartwrench air use toggles normal <-> select and back =="
# Phases M/N each give_set (which clears the inventory), so phase L's wrench is
# gone by here (measured: the first O run found no wrench in the hotbar); O
# crafts a fresh one from the same jar recipe, then toggles it.
give_set minecraft:iron_ingot 1 minecraft:lapis_lazuli 2
open_table "$SX" 101 12
place_one minecraft:iron_ingot 102
place_one minecraft:lapis_lazuli 104
place_one minecraft:lapis_lazuli 106
O_WRENCH_RESULT=$(craft_result)
echo "  fresh smartwrench pattern -> '$O_WRENCH_RESULT'"
[ "$O_WRENCH_RESULT" = "rftoolsbase:smartwrench x1" ] \
    || fail "the phase-O smartwrench recipe did not craft (got '$O_WRENCH_RESULT'; grid $(grid_items))"
take_result
[ "$(count_item rftoolsbase:smartwrench)" -eq 1 ] || fail "the phase-O smartwrench is not in the inventory ($(count_item rftoolsbase:smartwrench))"
[ "$(count_item minecraft:iron_ingot)" -eq 0 ] || fail "the phase-O iron ingot was not consumed"
[ "$(count_item minecraft:lapis_lazuli)" -eq 0 ] || fail "the phase-O lapis was not consumed ($(count_item minecraft:lapis_lazuli) left)"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
WRENCH_SLOT_O=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:smartwrench")][0].slot')
[ -n "$WRENCH_SLOT_O" ] && [ "$WRENCH_SLOT_O" != null ] \
    || fail "the phase-O smartwrench is not in the hotbar for the toggle: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((WRENCH_SLOT_O + 1)) >/dev/null
ctl wait 3 >/dev/null
WRENCH_BEFORE=$(ctl inventory | jq -c --argjson s "$WRENCH_SLOT_O" '[.hotbar[], .main[] | select(.slot == $s)]')
echo "  wrench entry before the air use (parsed): $WRENCH_BEFORE"
[ "$WRENCH_BEFORE" = "[{\"count\":1,\"item\":\"rftoolsbase:smartwrench\",\"slot\":$WRENCH_SLOT_O}]" ] \
    || fail "the held stack before the toggle is not the exact normal wrench x1: $WRENCH_BEFORE"
# A true air use needs the crosshair off every block: after crafting, the
# player stands beside the table aimed at it, and a block click is swallowed
# by the wrench broadcast without toggling (measured: the first O run's
# use-item left the held stack untouched). Aim at the sky and prove the
# crosshair targets nothing before each use.
aim_air() {
    ctl look 0 -90 >/dev/null || fail "looking at the sky failed"
    ctl wait 3 >/dev/null
    local target
    target=$(ctl state | jq -r '.target.block // "none"')
    echo "  crosshair target while aimed at the sky: '$target'"
    [ "$target" = "none" ] || [ "$target" = "minecraft:air" ] \
        || fail "the crosshair still targets '$target', so the use would be a block click, not air"
}
aim_air
ctl use-item >/dev/null || fail "the air use of the smartwrench failed"
ctl wait 8 >/dev/null
SELECT_AFTER=$(ctl inventory | jq -c --argjson s "$WRENCH_SLOT_O" '[.hotbar[], .main[] | select(.slot == $s)]')
echo "  held entry after the air use (parsed): $SELECT_AFTER"
[ "$SELECT_AFTER" = "[{\"count\":1,\"item\":\"rftoolsbase:smartwrench_select\",\"slot\":$WRENCH_SLOT_O}]" ] \
    || fail "the air use did not flip the held stack to the exact select wrench x1 in slot $WRENCH_SLOT_O: $SELECT_AFTER"
[ "$(count_item rftoolsbase:smartwrench)" -eq 0 ] || fail "a normal smartwrench survived the toggle ($(count_item rftoolsbase:smartwrench) left)"
[ "$(count_item rftoolsbase:smartwrench_select)" -eq 1 ] || fail "the select wrench is not x1 after the toggle ($(count_item rftoolsbase:smartwrench_select))"
FOCUS_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep "Smart wrench is now in" | tail -1 || true)
echo "  parsed mode announcement: '$FOCUS_LINE'"
[ "$FOCUS_LINE" = "Smart wrench is now in focus mode." ] \
    || fail "the toggle announcement is '$FOCUS_LINE'"
echo "  toggle done: smartwrench=0, smartwrench_select=1 (same slot, no component stored), announcement exact"
aim_air
ctl use-item >/dev/null || fail "the second air use of the wrench failed"
ctl wait 8 >/dev/null
WRENCH_BACK=$(ctl inventory | jq -c --argjson s "$WRENCH_SLOT_O" '[.hotbar[], .main[] | select(.slot == $s)]')
echo "  held entry after the second air use (parsed): $WRENCH_BACK"
[ "$WRENCH_BACK" = "[{\"count\":1,\"item\":\"rftoolsbase:smartwrench\",\"slot\":$WRENCH_SLOT_O}]" ] \
    || fail "the second air use did not flip the held stack back to the exact normal wrench x1: $WRENCH_BACK"
[ "$(count_item rftoolsbase:smartwrench_select)" -eq 0 ] || fail "a select wrench survived the toggle back ($(count_item rftoolsbase:smartwrench_select) left)"
# The toggle-back announcement is asserted by exact presence in the chat
# snapshot, re-read a few times (measured: `tail -1` over the matches kept
# returning the earlier focus line even seconds after the flip — the game log
# shows both lines 1 s apart — so match the exact new line instead of
# position). The exactness assertion below is unchanged: no wrench-mode line,
# no pass.
WRENCH_LINE=""
for _try in 1 2 3 4 5 6; do
    WRENCH_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Smart wrench is now in wrench mode." | head -1 || true)
    [ "$WRENCH_LINE" = "Smart wrench is now in wrench mode." ] && break
    ctl wait 2 >/dev/null
done
echo "  parsed mode announcement: '$WRENCH_LINE'"
[ "$WRENCH_LINE" = "Smart wrench is now in wrench mode." ] \
    || fail "the toggle-back announcement is '$WRENCH_LINE'"
echo "  toggle back done: smartwrench=1, smartwrench_select=0 (same slot), announcement exact"

echo "== AI: sneak-click a filled unlit soul campfire captures its merged contents =="
SOUL_X=$((CAMP_X - 2))
ctl command "execute in minecraft:the_end run fill $((SOUL_X - 4)) 100 $CHEST_Z $((SOUL_X + 2)) 100 $CHEST_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $SOUL_X 101 $CHEST_Z $SOUL_X 102 $CHEST_Z minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run setblock $SOUL_X 101 $CHEST_Z minecraft:soul_campfire[lit=false]" >/dev/null
ctl wait 4 >/dev/null
[ "$(block_name "$SOUL_X" 101 "$CHEST_Z")" = "minecraft:soul_campfire" ] \
    || fail "the block at the soul campfire cell is '$(block_name "$SOUL_X" 101 "$CHEST_Z")', not a soul campfire"
ctl command "execute in minecraft:the_end run data modify block $SOUL_X 101 $CHEST_Z Items set value [{Slot:0b,id:\"minecraft:cobblestone\",count:8},{Slot:1b,id:\"minecraft:dirt\",count:3}]" >/dev/null || fail "filling the soul campfire Items failed"
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run data get block $SOUL_X 101 $CHEST_Z" >/dev/null
ctl wait 4 >/dev/null
AI_BEFORE=$(ctl messages 40 | jq -r '.chat[]' | grep -F "$SOUL_X, 101, $CHEST_Z has the following block data" | tail -1 || true)
echo "  soul campfire persisted Items before capture (data get, parsed line): $AI_BEFORE"
grep -Eq 'Slot:\s*0b' <<<"$AI_BEFORE" || fail "the soul cobblestone entry carries no Slot 0 key: $AI_BEFORE"
grep -Eq 'count:\s*8' <<<"$AI_BEFORE" || fail "the soul cobblestone entry is not count 8: $AI_BEFORE"
grep -qF 'minecraft:dirt' <<<"$AI_BEFORE" || fail "the soul Items before capture lack the dirt entry: $AI_BEFORE"
grep -Eq 'Slot:\s*1b' <<<"$AI_BEFORE" || fail "the soul dirt entry carries no Slot 1 key: $AI_BEFORE"
grep -Eq 'count:\s*3' <<<"$AI_BEFORE" || fail "the soul dirt entry is not count 3: $AI_BEFORE"
grep -qF 'id: "minecraft:campfire"' <<<"$AI_BEFORE" || fail "the soul persisted entity id is not minecraft:campfire: $AI_BEFORE"
FILTER_SLOT_AI=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:filter_module")][0].slot')
if [ -z "$FILTER_SLOT_AI" ] || [ "$FILTER_SLOT_AI" = null ]; then
    echo "  soul diag: filter_module absent after earlier legs (parsed hotbar): $(ctl inventory | jq -c '.hotbar')"
    ctl give rftoolsbase:filter_module 1 >/dev/null || fail "giving a fresh filter module for the soul capture failed"
    ctl wait 4 >/dev/null
    FILTER_SLOT_AI=$(ctl inventory | jq -r '[.hotbar[] | select(.item == "rftoolsbase:filter_module")][0].slot')
fi
[ -n "$FILTER_SLOT_AI" ] && [ "$FILTER_SLOT_AI" != null ] \
    || fail "no hotbar filter_module for the soul capture: $(ctl inventory | jq -c '{hotbar,main}')"
ctl select $((FILTER_SLOT_AI + 1)) >/dev/null
ctl wait 3 >/dev/null
AI_HELD=$(ctl inventory | jq -c --argjson s "$FILTER_SLOT_AI" '[.hotbar[] | select(.slot == $s)]')
echo "  soul held entry before capture (parsed): $AI_HELD"
grep -qF '"item":"rftoolsbase:filter_module"' <<<"$AI_HELD" || fail "the held slot $FILTER_SLOT_AI is not the filter module: $AI_HELD"
ctl key shift down >/dev/null
ctl wait 3 >/dev/null
[ "$(ctl state | jq -r '.player.sneaking')" = "true" ] || fail "the player is not sneaking with shift held (AI capture)"
AI_REPLY=""
for _try in 1 2 3 4; do
    ctl command "execute in minecraft:the_end run tp @s $((SOUL_X - 2)).5 101 ${CHEST_Z}.5" >/dev/null
    ctl wait 3 >/dev/null
    echo "  soul campfire player pos before interact (try $_try): $(ctl state | jq -c '.player.position // .position // {}')"
    AI_REPLY=$(ctl interact "$SOUL_X" 101 "$CHEST_Z" west 2>&1) || true
    echo "  soul campfire sneak interact (west, try $_try) reply: $AI_REPLY"
    grep -q '"ok":true' <<<"$AI_REPLY" && grep -q '"screen":"container"' <<<"$AI_REPLY" && break
    ctl wait 6 >/dev/null
done
grep -q '"screen":"container"' <<<"$AI_REPLY" || fail "the sneak soul campfire capture click opened no container screen"
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the soul campfire capture opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AI_AFTER=$(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "rftoolsbase:filter_module")]')
echo "  filter entry after the soul campfire capture (parsed): $AI_AFTER"
AI_EXPECTED="[{\"components\":\"{\\\"rftoolsbase:filter\\\":{items:[{count:8,id:\\\"minecraft:cobblestone\\\"},{count:3,id:\\\"minecraft:dirt\\\"}],mode:\\\"Whitelist\\\"}}\",\"count\":1,\"item\":\"rftoolsbase:filter_module\",\"slot\":$FILTER_SLOT_AI}]"
echo "  filter entry expected after the soul campfire capture (parsed): $AI_EXPECTED"
if [ "$SELFTEST_S17" = 1 ]; then
    echo "(selftest_s17: asserting the soul campfire capture captured nothing)"
    [ "$AI_AFTER" != "$AI_EXPECTED" ] \
        || fail "SELFTEST: the sneak soul campfire click captured cobblestone x8 + dirt x3 into the held module, so the assertion is alive (observed $AI_AFTER)"
fi
[ "$AI_AFTER" = "$AI_EXPECTED" ] \
    || fail "the soul campfire capture did not write exactly the merged contents: got $AI_AFTER, expected $AI_EXPECTED"
AI_CAPTURE_TITLE=$(ctl screen | screen_title)
AI_CAPTURE_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed capture title: '$AI_CAPTURE_TITLE' slots: $AI_CAPTURE_SLOTS"
[ "$AI_CAPTURE_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the soul campfire capture title is '$AI_CAPTURE_TITLE', expected 'Mode: Whitelist (2 entries)'"
[ "$AI_CAPTURE_SLOTS" = '[{"slot":300,"item":"minecraft:cobblestone","count":1},{"slot":301,"item":"minecraft:dirt","count":1}]' ] \
    || fail "the soul campfire capture slots are $AI_CAPTURE_SLOTS"
AI_LINE=$(ctl messages 30 | jq -r '.chat[]' | grep -Fx "Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3" | head -1 || true)
echo "  parsed capture line: '$AI_LINE'"
[ "$AI_LINE" = "Filter captured Mode: Whitelist: minecraft:cobblestone x8, minecraft:dirt x3" ] \
    || fail "the soul campfire capture line is '$AI_LINE'"
AI_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-filter-soulcampfire-screen.png"
ctl screenshot "$AI_SHOT" >/dev/null 2>&1 || echo "  (soul campfire screenshot refused: $AI_SHOT)"
echo "  soul campfire screenshot: $AI_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "== AI read-back: the soul campfire is unchanged and a plain use reopens the captured view =="
ctl command "execute in minecraft:the_end run data get block $SOUL_X 101 $CHEST_Z" >/dev/null
ctl wait 4 >/dev/null
AI_AFTER_ITEMS=$(ctl messages 40 | jq -r '.chat[]' | grep -F "$SOUL_X, 101, $CHEST_Z has the following block data" | tail -1 || true)
echo "  soul campfire persisted Items after capture (data get, parsed line): $AI_AFTER_ITEMS"
[ "$AI_AFTER_ITEMS" = "$AI_BEFORE" ] \
    || fail "the soul campfire persisted Items changed across the capture: before $AI_BEFORE, after $AI_AFTER_ITEMS"
ctl select $((FILTER_SLOT_AI + 1)) >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 6 >/dev/null
ctl interact "$X0" 100 0 up >/dev/null || fail "the plain filter use after the soul campfire capture failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the plain filter use after the soul campfire capture opened no menu (screen=$(ctl state | jq -r '.screen // \"\"'))"
ctl wait 3 >/dev/null
AI_READ_TITLE=$(ctl screen | screen_title)
AI_READ_SLOTS=$(ctl screen | jq -c '[.slots[]? | select(.slot >= 300 and .item != null) | {slot, item, count}]')
echo "  parsed read-back title: '$AI_READ_TITLE' slots: $AI_READ_SLOTS"
[ "$AI_READ_TITLE" = "Mode: Whitelist (2 entries)" ] \
    || fail "the read-back title after the soul campfire capture is '$AI_READ_TITLE'"
[ "$AI_READ_SLOTS" = '[{"slot":300,"item":"minecraft:cobblestone","count":1},{"slot":301,"item":"minecraft:dirt","count":1}]' ] \
    || fail "the read-back slots after the soul campfire capture are $AI_READ_SLOTS"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  soul campfire done: sneak capture wrote exactly the merged contents (component, title, line exact), persisted Items unchanged exact, plain read-back exact"

echo "== AJ: machine admission (slot 0 shards only, slot 1 one machine; hopper path + menu) =="
AJ_Z=4
place_machine "$SX" 101 $AJ_Z
# --- the hopper path (can_place_item): dirt is refused, a shard moves in ---
ctl setblock "$SX" 102 $AJ_Z "minecraft:hopper[facing=down]" >/dev/null
ctl wait 4 >/dev/null
ctl command "item replace block $SX 102 $AJ_Z container.0 with minecraft:dirt 1" >/dev/null
ctl wait 40 >/dev/null
info "$SX" 101 $AJ_Z
[ "$SHARD_COUNT" = 0 ] || fail "a hopper put dirt into the shard slot ($SHARD_COUNT)"
ctl command "data get block $SX 102 $AJ_Z" >/dev/null
ctl wait 4 >/dev/null
AJ_HOPPER=$(ctl messages 40 | jq -r '.chat[]' | grep -F "$SX, 102, $AJ_Z has the following block data" | tail -1 || true)
echo "  hopper data after the refused dirt (data get, parsed): $AJ_HOPPER"
grep -qF 'minecraft:dirt' <<<"$AJ_HOPPER" || fail "the refused dirt left the hopper: $AJ_HOPPER"
ctl command "item replace block $SX 102 $AJ_Z container.0 with rftoolsbase:dimensionalshard 1" >/dev/null
ctl wait 40 >/dev/null
info "$SX" 101 $AJ_Z
[ "$SHARD_COUNT" = 1 ] || fail "the hopper did not move the shard in ($SHARD_COUNT)"
ctl command "data get block $SX 102 $AJ_Z" >/dev/null
ctl wait 4 >/dev/null
AJ_HOPPER_EMPTY=$(ctl messages 40 | jq -r '.chat[]' | grep -F "$SX, 102, $AJ_Z has the following block data" | tail -1 || true)
echo "  hopper data after the shard (data get, parsed): $AJ_HOPPER_EMPTY"
grep -qF 'dimensionalshard' <<<"$AJ_HOPPER_EMPTY" && fail "the shard stayed in the hopper: $AJ_HOPPER_EMPTY"
# --- the vanilla control: the same hopper does move dirt into a chest ---
ctl setblock $((SX + 2)) 101 -8 minecraft:chest >/dev/null
ctl setblock $((SX + 2)) 102 -8 "minecraft:hopper[facing=down]" >/dev/null
ctl wait 4 >/dev/null
ctl command "item replace block $((SX + 2)) 102 -8 container.0 with minecraft:dirt 1" >/dev/null
ctl wait 40 >/dev/null
ctl command "data get block $((SX + 2)) 101 -8" >/dev/null
ctl wait 4 >/dev/null
AJ_CHEST=$(ctl messages 40 | jq -r '.chat[]' | grep -F "$((SX + 2)), 101, -8 has the following block data" | tail -1 || true)
echo "  chest data after the same hopper (data get, parsed): $AJ_CHEST"
grep -qF 'minecraft:dirt' <<<"$AJ_CHEST" || fail "the control hopper did not move dirt into the chest: $AJ_CHEST"
# --- the menu path (menu_slot_rules): dirt refused, one machine, shard tops up ---
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.3 with minecraft:dirt 1" >/dev/null
ctl command "item replace entity @s hotbar.4 with rftoolsbase:dimensionalshard 1" >/dev/null
ctl command "item replace entity @s hotbar.5 with rftoolsbase:machine_infuser 3" >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SX - 2)).5 101 $AJ_Z.5" >/dev/null
ctl wait 4 >/dev/null
ctl look-at-block "$SX" 101 $AJ_Z >/dev/null
ctl interact "$SX" 101 $AJ_Z >/dev/null || fail "the machine menu click failed"
ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
    || fail "the machine opened no menu (screen=$(ctl state | jq -r '.screen // ""'))"
ctl wait 4 >/dev/null
AJ_MENU=$(ctl screen)
echo "  machine menu: $(jq -c '[.slots[]? | select(.item != null) | {slot,item,count}]' <<<"$AJ_MENU")"
# The menu's own container slots are the 300+ range (the platform's native-slot
# convention these legs already parse in phases M/N/R); the player inventory is
# below it, so a shift-click's direction is decided by the slot's range.
AJ_SLOT0=$(jq -r '[.slots[] | select(.slot >= 300 and .item == "rftoolsbase:dimensionalshard")][0].slot // empty' <<<"$AJ_MENU")
[ -n "$AJ_SLOT0" ] || fail "machine slot 0 does not hold the shard in the menu: $(jq -c '.slots' <<<"$AJ_MENU")"
AJ_SLOT1=$((AJ_SLOT0 + 1))
AJ_DIRT_SLOT=$(jq -r '[.slots[] | select(.item == "minecraft:dirt")][0].slot // empty' <<<"$AJ_MENU")
[ -n "$AJ_DIRT_SLOT" ] || fail "the dirt stack is not in the menu: $(jq -c '.slots' <<<"$AJ_MENU")"
[ "$AJ_DIRT_SLOT" -lt 300 ] || fail "the dirt stack is not in a player slot ($AJ_DIRT_SLOT): $(jq -c '.slots' <<<"$AJ_MENU")"
ctl click-slot "$AJ_DIRT_SLOT" shift >/dev/null || fail "the dirt shift-click failed"
ctl wait 6 >/dev/null
AJ_AFTER_DIRT=$(ctl screen)
echo "  menu after the dirt shift-click: $(jq -c '[.slots[]? | select(.item != null) | {slot,item,count}]' <<<"$AJ_AFTER_DIRT")"
AJ_DIRT_REFUSED=0
AJ_DIRTS=$(jq -r '[.slots[] | select(.item == "minecraft:dirt")] | length' <<<"$AJ_AFTER_DIRT")
if [ "$AJ_DIRTS" = 1 ] \
    && jq -e --argjson s "$AJ_DIRT_SLOT" '.slots[] | select(.slot == $s and .item == "minecraft:dirt" and .count == 1)' <<<"$AJ_AFTER_DIRT" >/dev/null \
    && jq -e --argjson s "$AJ_SLOT0" '.slots[] | select(.slot == $s and .item == "rftoolsbase:dimensionalshard" and .count == 1)' <<<"$AJ_AFTER_DIRT" >/dev/null; then
    AJ_DIRT_REFUSED=1
fi
if [ "$SELFTEST_S18" = 1 ]; then
    echo "(selftest_s18: asserting the dirt shift-click was admitted)"
    [ "$AJ_DIRT_REFUSED" != 1 ] \
        || fail "SELFTEST: the dirt shift-click into the machine menu was refused, so the assertion is alive (observed dirt still in slot $AJ_DIRT_SLOT, machine slot 0 unchanged)"
fi
[ "$AJ_DIRT_REFUSED" = 1 ] \
    || fail "the dirt shift-click was not refused: $(jq -c '[.slots[]? | select(.item != null) | {slot,item,count}]' <<<"$AJ_AFTER_DIRT")"
AJ_M_SLOT=$(jq -r '[.slots[] | select(.slot < 300 and .item == "rftoolsbase:machine_infuser")][0].slot // empty' <<<"$AJ_AFTER_DIRT")
[ -n "$AJ_M_SLOT" ] || fail "the machine stack is not in a player slot: $(jq -c '.slots' <<<"$AJ_AFTER_DIRT")"
ctl click-slot "$AJ_M_SLOT" shift >/dev/null || fail "the machine shift-click failed"
ctl wait 6 >/dev/null
AJ_AFTER_M=$(ctl screen)
echo "  menu after the machine shift-click: $(jq -c '[.slots[]? | select(.item != null) | {slot,item,count}]' <<<"$AJ_AFTER_M")"
jq -e --argjson s "$AJ_SLOT1" '.slots[] | select(.slot == $s and .item == "rftoolsbase:machine_infuser" and .count == 1)' <<<"$AJ_AFTER_M" >/dev/null \
    || fail "machine slot 1 did not cap the machine stack at one: $(jq -c '.slots' <<<"$AJ_AFTER_M")"
jq -e --argjson s "$AJ_M_SLOT" '.slots[] | select(.slot == $s and .item == "rftoolsbase:machine_infuser" and .count == 2)' <<<"$AJ_AFTER_M" >/dev/null \
    || fail "the player machine stack is not the expected 2 left after the cap: $(jq -c '.slots' <<<"$AJ_AFTER_M")"
AJ_SH_SLOT=$(jq -r '[.slots[] | select(.slot < 300 and .item == "rftoolsbase:dimensionalshard")][0].slot // empty' <<<"$AJ_AFTER_M")
[ -n "$AJ_SH_SLOT" ] || fail "the player shard is not in a player slot: $(jq -c '.slots' <<<"$AJ_AFTER_M")"
ctl click-slot "$AJ_SH_SLOT" shift >/dev/null || fail "the shard shift-click failed"
ctl wait 6 >/dev/null
AJ_AFTER_SH=$(ctl screen)
echo "  menu after the shard shift-click: $(jq -c '[.slots[]? | select(.item != null) | {slot,item,count}]' <<<"$AJ_AFTER_SH")"
jq -e --argjson s "$AJ_SLOT0" '.slots[] | select(.slot == $s and .item == "rftoolsbase:dimensionalshard" and .count == 2)' <<<"$AJ_AFTER_SH" >/dev/null \
    || fail "machine slot 0 did not take the second shard: $(jq -c '.slots' <<<"$AJ_AFTER_SH")"
AJ_SHOT="${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}/rftoolsbase-machine-menu.png"
ctl screenshot "$AJ_SHOT" >/dev/null 2>&1 || echo "  (machine menu screenshot refused: $AJ_SHOT)"
echo "  machine menu screenshot: $AJ_SHOT"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
info "$SX" 101 $AJ_Z
[ "$SHARD_COUNT" = 2 ] || fail "the machine holds $SHARD_COUNT shards after the menu legs, expected 2"
[ "$TARGET_COUNT" = 1 ] || fail "the machine holds $TARGET_COUNT machines after the menu legs, expected 1"
echo "  admission done: hopper refused dirt and moved a shard; menu refused dirt, capped slot 1 at one machine and topped slot 0 up to two shards"
echo "PASS (AJ): the machine admits a shard and refuses dirt on the hopper path (with a vanilla chest hopper control) and in its own menu, and slot 1 holds exactly one machine"

echo "== AK: machine config (defaults written and read; maxInfuse 64 and a malformed file at launch) =="
AK_Z=14
# The game folder is the process working directory the harness launches in
# (`cd "$SCRATCH"` in launch()), not HORIZON_HOME (a cargo-horizon-mod only var).
AK_CFG=$SCRATCH/config/rftoolsbase-server.toml
config_line() {
    say "rftoolsbase config"
    ctl wait 8 >/dev/null
    # ctl messages is newest first: head -1 is the fresh readout, not the oldest in the window.
    ctl messages 40 | jq -r '.chat[]' | grep -F 'Machine Infuser config:' | head -1
}
# Restart the game on the same config file: a Server config is read when its
# world opens, so each value is proven at launch. (The live-reload route is AL's:
# the 0.2.29 "external edit did not reload" reading of run 49961298372 was the
# newest-first chat read, fixed there.)
relaunch() { # relaunch WORLD
    ctl quit >/dev/null 2>&1 || true
    sleep 5
    launch "$1"
    arena
}
[ -f "$AK_CFG" ] || fail "the mod did not write its config file at $AK_CFG"
AK_TEXT=$(tr '\n' '|' < "$AK_CFG")
echo "  config file on disk: $AK_TEXT"
for key in 'maxInfuse = 256' 'usePerTick = 600' 'infuserMaxRF = 60000' 'infuserRFPerTick = 600'; do
    grep -qF "$key" "$AK_CFG" || fail "the written config lacks '$key': $AK_TEXT"
done
AK_LINE=$(config_line)
echo "  config readout: $AK_LINE"
[ "$AK_LINE" = "Machine Infuser config: maxInfuse=256 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600" ] \
    || fail "the loaded config is not the upstream default: $AK_LINE"
# --- default 256: at block level 64 a shard infuses for 525 FE ---
place_machine "$SX" 101 $AK_Z
give_shard "$SX" 101 $AK_Z
give_machine "$SX" 101 $AK_Z
set_block_level "$SX" 101 $AK_Z 64
set_energy "$SX" 101 $AK_Z 600
ctl wait 40 >/dev/null
info "$SX" 101 $AK_Z
expect_energy 75
expect_shards 0
expect_level 1
echo "  default cap 256: a shard at block level 64 infuses (600 - 525 = $ENERGY FE)"
# --- maxInfuse = 64 at launch: the same level-64 shard is refused ---
printf '[infuser]\nmaxInfuse = 64\nusePerTick = 600\ninfuserMaxRF = 60000\ninfuserRFPerTick = 600\n' > "$AK_CFG"
relaunch RFToolsBaseE2EConfig
AK_LINE=$(config_line)
echo "  config readout after the relaunch with maxInfuse = 64: $AK_LINE"
[ "$AK_LINE" = "Machine Infuser config: maxInfuse=64 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600" ] \
    || fail "the edited config was not loaded at launch: $AK_LINE"
place_machine "$SX" 101 $AK_Z
give_shard "$SX" 101 $AK_Z
give_machine "$SX" 101 $AK_Z
set_level "$SX" 101 $AK_Z 64
set_block_level "$SX" 101 $AK_Z 64
set_energy "$SX" 101 $AK_Z 600
ctl wait 40 >/dev/null
info "$SX" 101 $AK_Z
[ "$MAX_INFUSE" = 64 ] || fail "the info readout still divides by $MAX_INFUSE, expected the loaded 64"
AK_REFUSED=0
if [ "$ENERGY" = 600 ] && [ "$SHARD_COUNT" = 1 ] && [ "$TARGET_LEVEL" = 64 ]; then
    AK_REFUSED=1
fi
if [ "$SELFTEST_S19" = 1 ]; then
    echo "(selftest_s19: asserting the level-64 shard was admitted under maxInfuse 64)"
    [ "$AK_REFUSED" != 1 ] \
        || fail "SELFTEST: the shard at block level 64 was refused under maxInfuse 64, so the assertion is alive (observed shard=$SHARD_COUNT energy=$ENERGY target=$TARGET_LEVEL) (selftest, must fail)"
fi
[ "$AK_REFUSED" = 1 ] \
    || fail "the level-64 shard was not refused under maxInfuse 64 (shard=$SHARD_COUNT energy=$ENERGY target=$TARGET_LEVEL)"
echo "  capped at 64: still $ENERGY FE and $SHARD_COUNT shard, item $TARGET_LEVEL"
# --- a malformed file at launch falls back to the defaults: level 64 infuses again ---
printf '[infuser\nmaxInfuse = banana\n' > "$AK_CFG"
relaunch RFToolsBaseE2EMalformed
AK_LINE=$(config_line)
echo "  config readout after the relaunch with a malformed file: $AK_LINE"
[ "$AK_LINE" = "Machine Infuser config: maxInfuse=256 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600" ] \
    || fail "the malformed config did not fall back to the defaults: $AK_LINE"
place_machine "$SX" 101 $AK_Z
give_shard "$SX" 101 $AK_Z
give_machine "$SX" 101 $AK_Z
set_block_level "$SX" 101 $AK_Z 64
set_energy "$SX" 101 $AK_Z 600
ctl wait 40 >/dev/null
info "$SX" 101 $AK_Z
expect_energy 75
expect_shards 0
expect_level 1
echo "  malformed fallback: the level-64 shard infuses (600 - 525 = $ENERGY FE), item $TARGET_LEVEL"
# Leave the scratch config at its default text.
printf '%s' "$(cat <<'TOML'
# RFToolsBase machine settings (upstream's infuser server config).
[infuser]
# The highest infused level a machine can take.
maxInfuse = 256
# The FE one infusion costs at infused level 0.
usePerTick = 600
# The Machine Infuser's FE buffer.
infuserMaxRF = 60000
# The most FE one insert moves into the buffer.
infuserRFPerTick = 600
TOML
)" > "$AK_CFG" 2>/dev/null || true
echo "PASS (AK): the config file is written with upstream's four defaults and read back exact; a maxInfuse of 64 at launch is live (a level-64 shard refused) where the default 256 infuses it; a malformed file falls back to the defaults"

echo "== AL: config reload (external-edit control; a host-service write reloads live) =="
AL_Z=-12
AL_CFG=$SCRATCH/config/rftoolsbase-server.toml
AL_DEFAULT_LINE="Machine Infuser config: maxInfuse=256 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600"
# The external-edit control: a plain shell rewrite of the file on disk (the
# measured no-op of run 49961298372 is re-measured, not assumed).
printf '[infuser]\nmaxInfuse = 64\nusePerTick = 600\ninfuserMaxRF = 60000\ninfuserRFPerTick = 600\n' > "$AL_CFG"
echo "  external edit on disk: $(tr '\n' '|' < "$AL_CFG")"
AL_EXTERNAL=$(config_line)
for _ in $(seq 1 10); do
    if [ "$AL_EXTERNAL" = "$AL_DEFAULT_LINE" ]; then
        ctl wait 10 >/dev/null
        AL_EXTERNAL=$(config_line)
    else
        break
    fi
done
echo "  external edit readout after the polls: $AL_EXTERNAL"
# ctl messages is newest first; the 0.2.29 run read the oldest matching line and
# called the reload a no-op. With the fixed read the edit must reload.
[ "$AL_EXTERNAL" = "Machine Infuser config: maxInfuse=64 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600" ] \
    || fail "the external config edit did not reload live: $AL_EXTERNAL"
# Through the mod's own checked config service: the route the pin tests. The
# command writes the file only; the loaded config changes only if the pin's
# reload poll dispatches config_reloading.
say "rftoolsbase config set maxInfuse 32"
ctl wait 8 >/dev/null
AL_REPLY=$(ctl messages 20 | jq -r '.chat[]' | grep -F 'Config written:' | head -1)
echo "  config set reply: $AL_REPLY"
[ "$AL_REPLY" = "Config written: maxInfuse=32 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600" ] \
    || fail "the config set command did not report its write: $AL_REPLY"
AL_TARGET_LINE="Machine Infuser config: maxInfuse=32 usePerTick=600 infuserMaxRF=60000 infuserRFPerTick=600"
AL_HOST=$(config_line)
for _ in $(seq 1 10); do
    if [ "$AL_HOST" = "$AL_TARGET_LINE" ]; then
        break
    fi
    ctl wait 10 >/dev/null
    AL_HOST=$(config_line)
done
echo "  readout after the service write: $AL_HOST"
if [ "$SELFTEST_S20" = 1 ]; then
    echo "(selftest_s20: asserting the service-written config did NOT reload)"
    [ "$AL_HOST" != "$AL_TARGET_LINE" ] \
        || fail "SELFTEST: the config written through the mod's own service reloaded to maxInfuse=32, so the assertion is alive (observed $AL_HOST) (selftest, must fail)"
fi
[ "$AL_HOST" = "$AL_TARGET_LINE" ] || fail "the config written through the mod's own service did not reload live: $AL_HOST"
# The machine enforces the reloaded cap: a level-64 shard is clamped to 32 and refused.
place_machine "$SX" 101 $AL_Z
give_shard "$SX" 101 $AL_Z
give_machine "$SX" 101 $AL_Z
set_level "$SX" 101 $AL_Z 64
set_block_level "$SX" 101 $AL_Z 64
set_energy "$SX" 101 $AL_Z 600
ctl wait 40 >/dev/null
info "$SX" 101 $AL_Z
[ "$MAX_INFUSE" = 32 ] || fail "the info readout divides by $MAX_INFUSE, expected the reloaded 32"
[ "$ENERGY" = 600 ] || fail "the machine spent $((600 - ENERGY)) FE though the item is at the reloaded cap"
[ "$SHARD_COUNT" = 1 ] || fail "the shard was consumed though the item is at the reloaded cap"
[ "$TARGET_LEVEL" = 32 ] || fail "the target item reads level $TARGET_LEVEL, expected the clamped 32"
echo "  cap 32 from the reloaded config: still $ENERGY FE and $SHARD_COUNT shard, item $TARGET_LEVEL"
# Leave the scratch config at its default text.
printf '%s' "$(cat <<'TOML'
# RFToolsBase machine settings (upstream's infuser server config).
[infuser]
# The highest infused level a machine can take.
maxInfuse = 256
# The FE one infusion costs at infused level 0.
usePerTick = 600
# The Machine Infuser's FE buffer.
infuserMaxRF = 60000
# The most FE one insert moves into the buffer.
infuserRFPerTick = 600
TOML
)" > "$AL_CFG" 2>/dev/null || true
echo "PASS (AL): a config written through the mod's own service reloads live (maxInfuse 32 read back, a level-64 shard refused at it) with the external-edit control recorded"

echo "== AM: the information screen reads the facing machine's energy =="
AM_Z=4
AM_X=$((SX - 1))
AM_SHOT_DIR=${SHOT_DIR:-${E2E_TMP:-/tmp/opencode}}
SCREEN_NONCE=0
# `/rftoolsbase screen X Y Z`: the screen's line from its synced block entity
# data (the same compound the client copy holds), then the parsed fields.
screen_info() { # screen_info X Y Z
    SCREEN_NONCE=$((SCREEN_NONCE + 1))
    say "rftoolsbase screen $1 $2 $3 $SCREEN_NONCE"
    ctl wait 12 >/dev/null
    SCREEN_LINE=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 "nonce=$SCREEN_NONCE" || true)
    [ -n "$SCREEN_LINE" ] || fail "no fresh /rftoolsbase screen reply for nonce $SCREEN_NONCE: $(ctl messages 8 | jq -c '.chat')"
    echo "  $SCREEN_LINE" >&2
}
place_screen() { # place_screen X Y Z (the player stands west, so it faces west)
    local x=$1 y=$2 z=$3 reply state
    ctl command "item replace entity @s hotbar.0 with rftoolsbase:information_screen 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y ${z}.5" >/dev/null
    ctl wait 6 >/dev/null
    ctl look-at-block "$x" $((y - 1)) "$z" up >/dev/null
    ctl wait 2 >/dev/null
    if ! reply=$(ctl place "$x" "$y" "$z" --item rftoolsbase:information_screen 2>&1); then
        # Same mob-in-the-cell flake as place_machine: clear and retry once.
        echo "  screen place at $x,$y,$z failed once ($(tr -d '\n' <<<"$reply" | cut -c1-200)); clearing entities and retrying" >&2
        ctl command "execute in minecraft:the_end run kill @e[type=!player,x=$x,y=$y,z=$z,distance=..3]" >/dev/null
        ctl wait 6 >/dev/null
        ctl look-at-block "$x" $((y - 1)) "$z" up >/dev/null
        ctl wait 2 >/dev/null
        reply=$(ctl place "$x" "$y" "$z" --item rftoolsbase:information_screen 2>&1) \
            || fail "ctl place of the information_screen at $x,$y,$z failed: $(tr -d '\n' <<<"$reply" | cut -c1-300)"
    fi
    ctl wait 10 >/dev/null
    state=$(ctl block "$x" "$y" "$z" | jq -r '.state // empty')
    echo "  screen placed at [$x, $y, $z]: $state"
    [ "$state" = "rftoolsbase:information_screen[facing=west]" ] \
        || fail "the screen at $x,$y,$z did not place facing west (got '$state')"
}
# A fresh pair away from the other phases: the infuser at [202,101,4] holding 600 FE.
place_machine "$SX" 101 $AM_Z
set_energy "$SX" 101 $AM_Z 600
place_screen "$AM_X" 101 $AM_Z
screen_info "$AM_X" 101 $AM_Z
AM_READ=0
if echo "$SCREEN_LINE" | grep -q 'energy=600 capacity=60000 mode=power'; then AM_READ=1; fi
if [ "$SELFTEST_S21" = 1 ]; then
    echo "(selftest_s21: asserting the screen did NOT read 600 FE from the facing machine)"
    [ "$AM_READ" != 1 ] \
        || fail "SELFTEST: the screen read energy=600 capacity=60000 mode=power from the facing machine, so the assertion is alive (observed $SCREEN_LINE) (selftest, must fail)"
fi
[ "$AM_READ" = 1 ] || fail "the screen did not read the facing machine's 600 FE (line: $SCREEN_LINE)"
echo "  parsed: $(echo "$SCREEN_LINE" | grep -o 'energy=[^ ]* capacity=[^ ]* mode=[^ ]*')"
# The power text's frame, read open later from the mirrored shots artifact.
ctl command "execute in minecraft:the_end run tp @s $((AM_X - 3)).5 101 $AM_Z.5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $((AM_X - 1)) 100 $AM_Z up >/dev/null
ctl wait 8 >/dev/null
AM_POWER_SHOT=$AM_SHOT_DIR/rftoolsbase-infoscreen-power.png
ctl screenshot "$AM_POWER_SHOT" >/dev/null 2>&1 || echo "  (power screenshot refused: $AM_POWER_SHOT)"
echo "  power screenshot: $AM_POWER_SHOT"
# The wrench toggles the display mode, read back from the same synced data.
ctl command "item replace entity @s hotbar.0 with rftoolsbase:smartwrench 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
AM_CLICK=$(ctl interact "$AM_X" 101 $AM_Z west 2>&1) || fail "the wrench click on the information screen failed"
echo "  wrench click reply: $(tr -d '\n' <<<"$AM_CLICK" | cut -c1-200)"
ctl wait 8 >/dev/null
screen_info "$AM_X" 101 $AM_Z
echo "$SCREEN_LINE" | grep -q 'mode=graph' || fail "the wrench did not toggle the screen to graph mode (line: $SCREEN_LINE)"
ctl look-at-block $((AM_X - 1)) 100 $AM_Z up >/dev/null
ctl wait 8 >/dev/null
AM_GRAPH_SHOT=$AM_SHOT_DIR/rftoolsbase-infoscreen-graph.png
ctl screenshot "$AM_GRAPH_SHOT" >/dev/null 2>&1 || echo "  (graph screenshot refused: $AM_GRAPH_SHOT)"
echo "  graph screenshot: $AM_GRAPH_SHOT"
AM_CLICK2=$(ctl interact "$AM_X" 101 $AM_Z west 2>&1) || fail "the second wrench click on the information screen failed"
ctl wait 8 >/dev/null
screen_info "$AM_X" 101 $AM_Z
echo "$SCREEN_LINE" | grep -q 'mode=power' || fail "the wrench did not toggle the screen back to power mode (line: $SCREEN_LINE)"
# The differential: the same screen against a plain stone block reads energy=none.
ctl command "execute in minecraft:the_end run setblock $SX 101 $AM_Z minecraft:stone" >/dev/null
ctl wait 10 >/dev/null
screen_info "$AM_X" 101 $AM_Z
echo "$SCREEN_LINE" | grep -q 'energy=none' || fail "the screen against a plain stone neighbour still reads energy (line: $SCREEN_LINE)"
echo "PASS (AM): the screen facing the 600 FE infuser reads energy=600 capacity=60000 mode=power from its synced block entity data; a wrench click toggles it to graph and back; against plain stone it reads energy=none"

echo "== AN: the screen's click passes to the block behind it =="
AN_Z=12
AN_X=$((SX - 1))
AN_B=$((AN_X - 1))
AN_LEVER_SHOT=$AM_SHOT_DIR/rftoolsbase-infoscreen-lever.png
# A screen facing east (the player east of it) with a lever on a stone floor
# behind it, at [200, 101, 12].
ctl command "execute in minecraft:the_end run setblock $AN_B 100 $AN_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $AN_B 101 $AN_Z minecraft:lever[face=floor,facing=north]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $AN_X 101 $AN_Z rftoolsbase:information_screen[facing=east]" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((AN_X + 2)).5 101 $AN_Z.5" >/dev/null
ctl wait 10 >/dev/null
ctl command "clear @s" >/dev/null || true
ctl wait 4 >/dev/null
AN_SCREEN=$(ctl block $AN_X 101 $AN_Z | jq -r '.state // empty')
AN_BEFORE=$(ctl block $AN_B 101 $AN_Z | jq -r '.state // empty')
echo "  screen: $AN_SCREEN"
echo "  lever before: $AN_BEFORE"
case "$AN_SCREEN" in
    rftoolsbase:information_screen*facing=east*) ;;
    *) fail "the screen at $AN_X,101,$AN_Z is not facing east (got '$AN_SCREEN')" ;;
esac
case "$AN_BEFORE" in
    *lever*powered=false*) ;;
    *) fail "no unpowered lever behind the screen (got '$AN_BEFORE')" ;;
esac
ctl look-at-block $AN_X 101 $AN_Z east >/dev/null
ctl wait 4 >/dev/null
AN_CLICK=$(ctl interact $AN_X 101 $AN_Z east 2>&1) || fail "the empty-hand click on the information screen failed"
echo "  click reply: $(tr -d '\n' <<<"$AN_CLICK" | cut -c1-200)"
ctl wait 10 >/dev/null
AN_AFTER=$(ctl block $AN_B 101 $AN_Z | jq -r '.state // empty')
echo "  lever after: $AN_AFTER"
AN_TOGGLED=0
case "$AN_AFTER" in *powered=true*) AN_TOGGLED=1 ;; esac
if [ "$SELFTEST_S22" = 1 ]; then
    echo "(selftest_s22: asserting the lever behind the screen did NOT toggle)"
    [ "$AN_TOGGLED" != 1 ] \
        || fail "SELFTEST: the click on the screen toggled the lever behind it, so the assertion is alive (observed $AN_AFTER) (selftest, must fail)"
fi
[ "$AN_TOGGLED" = 1 ] || fail "the click on the screen did not pass to the lever behind it (before: $AN_BEFORE, after: $AN_AFTER)"
# The frame: the powered lever seen from the open side, read open after the mirror.
ctl command "execute in minecraft:the_end run tp @s $((AN_B - 2)).5 101 $AN_Z.5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $AN_B 101 $AN_Z west >/dev/null
ctl wait 6 >/dev/null
ctl screenshot "$AN_LEVER_SHOT" >/dev/null 2>&1 || echo "  (lever screenshot refused: $AN_LEVER_SHOT)"
echo "  lever screenshot: $AN_LEVER_SHOT"
# The lever is a real control: a direct click toggles it back.
AN_DIRECT=$(ctl interact $AN_B 101 $AN_Z west 2>&1) || fail "the direct click on the lever failed"
echo "  direct click reply: $(tr -d '\n' <<<"$AN_DIRECT" | cut -c1-160)"
ctl wait 10 >/dev/null
AN_BACK=$(ctl block $AN_B 101 $AN_Z | jq -r '.state // empty')
echo "  lever after a direct click: $AN_BACK"
case "$AN_BACK" in
    *powered=false*) ;;
    *) fail "the direct click did not toggle the lever back (got '$AN_BACK')" ;;
esac
# The control: the same click on the screen with stone behind changes nothing.
ctl command "execute in minecraft:the_end run setblock $AN_B 101 $AN_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((AN_X + 2)).5 101 $AN_Z.5" >/dev/null
ctl wait 8 >/dev/null
ctl interact $AN_X 101 $AN_Z east >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
AN_CONTROL=$(ctl block $AN_B 101 $AN_Z | jq -r '.state // .name // empty')
echo "  behind the screen after the control click: $AN_CONTROL"
case "$AN_CONTROL" in
    minecraft:stone*) ;;
    *) fail "the click on the screen against stone changed the block behind (got '$AN_CONTROL')" ;;
esac
# The menu half: a chest behind the screen opens for the player through the
# same forward (the connectionless actor cannot open it; the screen's tick
# opens the behind block's own menu for the player instead).
AN_CZ=10
ctl command "execute in minecraft:the_end run setblock $AN_B 101 $AN_CZ minecraft:chest" >/dev/null
ctl command "execute in minecraft:the_end run setblock $AN_X 101 $AN_CZ rftoolsbase:information_screen[facing=east]" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((AN_X + 2)).5 101 $AN_CZ.5" >/dev/null
ctl wait 10 >/dev/null
ctl command "clear @s" >/dev/null || true
ctl wait 4 >/dev/null
ctl look-at-block $AN_X 101 $AN_CZ east >/dev/null
ctl wait 4 >/dev/null
ctl interact $AN_X 101 $AN_CZ east >/dev/null 2>&1 || true
ctl wait-for screen container --timeout 15 >/dev/null \
    || fail "the chest behind the screen did not open its menu (screen=$(ctl state | jq -r '.screen // ""'))"
echo "  the chest behind the screen opened its menu for the player"
ctl close >/dev/null
ctl wait 6 >/dev/null
# The control: the same screen against stone opens no menu.
ctl command "execute in minecraft:the_end run setblock $AN_B 101 $AN_CZ minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
ctl interact $AN_X 101 $AN_CZ east >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
[ "$(ctl state | jq -r '.screen // empty')" != container ] \
    || fail "the screen against stone opened a menu"
echo "PASS (AN): an empty-hand click on the information screen toggles the lever behind it (powered=false -> true), a direct click toggles it back, a chest behind it opens its menu for the player, and the same click against a stone neighbour changes nothing and opens nothing"

echo "PASS: a fresh machine is empty; 599 FE is one short of a shard's 600; exactly 600 infuses one shard and raises the item 0->1; at block level 255 a shard costs 301 FE (600->299) while the item still goes 0->1; at item level 256 a shard is refused; a non-shard is refused; an item infused to 100 placed as a block makes a shard cost 482 FE (600->118, 0->1); the carried machine_frame recipe crafts with a stone-centre control empty; infused_diamond (8 shards + diamond) and infused_enderpearl (8 shards + pearl) craft x1 with ingredients consumed and parsed inventory entries; information_screen crafts (3 glass panes, 2 redstone, machine_base), places and reads back as rftoolsbase:information_screen with a horizontal facing, the neighbouring cell reading air; smartwrench crafts x1 (1 iron ingot + 2 lapis) with ingredients consumed, a right-click on the machine turns its facing one quarter turn with every info number unchanged exact and the wrench still held, and the same right-click on stone changes nothing; filter_module crafts x1 (hopper, iron ingot, paper, 2 redstone) with ingredients consumed, a sneak right-click on a chest holding diamond x3+x2 and emerald x5 captures it (screen title 'Mode: Whitelist (2 entries)', slots the two distinct ids, capture line merging diamond x5 and emerald x5), a plain use reopens that exact read view from the module, the chest contents stay exact, and an empty-hand sneak click changes neither the stored filter nor the chest; crafting_card crafts x8 (2 paper, redstone, crafting table) with ingredients consumed, its GUI stores the machine_frame recipe on the card (parsed component and store line exact, ingredients returned), and empty-card and stone-grid closes store nothing; the smartwrench toggles in air between rftoolsbase:smartwrench and rftoolsbase:smartwrench_select (exact parsed held entries flip and back in the same slot, focus then wrench announcements exact); the smartwrench sneak pickup removes the placed machine to minecraft:air and returns its item x1 carrying rftoolsbase:machine_data + rftoolsbase:infused, re-placing it reads back the exact pre-pickup numbers, and a sneak click on stone picks nothing up; the filter module's sneak click on the placed machine_infuser merges exactly rftoolsbase:machine_infuser x1 into its captured diamond/emerald entries (parsed component, entry line and 3-entry read view exact) with the block state and numbers unchanged, while sneak clicks in air and on the chest leave the parsed filter entry unchanged exact; the filter GUI mode toggle flips the captured module Whitelist->Blacklist (parsed component, title 'Mode: Blacklist (2 entries)' and toggle line exact) and back to the exact captured entry, and the same click on a fresh module stores nothing; the filter GUI entry-remove click on the emerald display slot removes exactly that entry (parsed component diamond x5 only with mode Whitelist unchanged, title 'Mode: Whitelist (1 entry)', remove line and one-slot view exact), a second click on the emptied slot changes nothing, the same click on a fresh module's empty display slot stores nothing, and a chest recapture restores the captured entry exact; the filter GUI entry-add click on a filled emerald player slot merges exactly that stack back (parsed component diamond x5 plus emerald x5 Whitelist exact, title 'Mode: Whitelist (2 entries)', add line exact), while empty player-slot clicks on the captured and on a fresh module store nothing; the filter GUI sneak-click tag branch appends exactly the clicked redstone stack tag as a hash-prefixed entry (parsed component with the trim_materials tag entry at count 1 and mode unchanged, title 'Mode: Whitelist (3 entries)', tag line exact), a plain click on the same slot then appends the redstone stack itself as in the add leg, and sneak clicks on empty slots store nothing on the captured or a fresh module; the filter GUI damage toggle flips the damage must-match flag on the captured entries (parsed component gains damage:1b with entries, mode and title unchanged, toggle line exact) and back to the exact pre-toggle entry, and the same click on a fresh module stores nothing; the filter GUI components toggle flips the components must-match flag (parsed component gains components:1b with entries, mode, damage flag and title unchanged, toggle line exact), survives a damage toggle round-trip and an entry remove exact, toggles back exact, and the same click on a fresh module stores nothing; the filter GUI mod toggle flips the mod must-match flag (parsed component gains mod:1b with entries, mode, damage, components and title unchanged, toggle line exact), survives damage and components round-trips and one entry add exact, toggles back exact, and the same click on a fresh module stores nothing; the filter GUI expand-to-tags sneak click replaces the diamond entry by its deduped tags (parsed component with the tag entries appended and mode unchanged, title 'Mode: Whitelist (6 entries)', expand line exact), a plain click on the same slot still removes as in the remove leg, and expanding a tag entry or a fresh module slot stores nothing; a sneak-click on a filled barrel captures exactly its merged contents (parsed component gold_ingot x7 plus iron_ingot x2 Whitelist exact, capture line and read-back title exact) with the barrel contents unchanged; a sneak-click on a filled red shulker box captures exactly its merged contents (parsed component coal x6 plus lapis_lazuli x4 Whitelist exact, capture line and read-back title exact) with the shulker contents unchanged; a sneak-click on a filled hopper with nothing feeding it captures exactly its merged contents (parsed component gold_nugget x9 plus flint x3 Whitelist exact, capture line and read-back title exact) with the hopper snapshot unchanged; a sneak-click on a filled dispenser captures exactly its merged contents (parsed component arrow x11 plus snowball x5 Whitelist exact, capture line and read-back title exact) with the dispenser contents unchanged; a sneak-click on a filled dropper captures exactly its merged contents (parsed component egg x4 plus ender_pearl x2 Whitelist exact, capture line and read-back title exact) with the dropper contents unchanged; a sneak-click on a filled furnace with nothing feeding it and no fuel captures exactly its merged contents (parsed component cobblestone x8 plus dirt x3 Whitelist exact, capture line and read-back title exact) with the furnace snapshot unchanged; a sneak-click on a filled brewing stand captures exactly its merged contents (parsed component glass_bottle x3 plus gunpowder x2 Whitelist exact, capture line and read-back title exact) with the stand contents unchanged; a sneak-click on a filled crafter captures exactly its merged contents (parsed component oak_planks x6 plus stick x4 Whitelist exact, capture line and read-back title exact) with the crafter contents unchanged; a sneak-click on a filled unlit campfire captures exactly its merged contents (parsed component cobblestone x8 plus dirt x3 Whitelist exact, capture line and read-back title exact) with the campfire contents unchanged; a sneak-click on a filled unlit soul campfire captures exactly its merged contents (persisted campfire-entity Items quoted before/after byte-identical, parsed component cobblestone x8 plus dirt x3 Whitelist exact, capture line and read-back title exact); the machine's slots admit a shard only into slot 0 and one machine into slot 1 on the hopper path (with a vanilla chest hopper control) and in its menu, refusing dirt in both); the machine config file is written with upstream's four defaults and read back exact, a maxInfuse of 64 refuses a level-64 shard that the default 256 infuses, and a malformed file falls back to the defaults; a config written through the mod's own service reloads live (maxInfuse 32 read back, a level-64 shard refused at it) with the external-edit control recorded; the information screen facing the 600 FE infuser reads energy=600 capacity=60000 mode=power from its synced block entity data, a wrench click toggles it to graph and back, and against plain stone it reads energy=none; an empty-hand click on the information screen toggles the lever behind it, a direct click toggles it back, a chest behind it opens its menu for the player, and the same click against a stone neighbour changes nothing and opens nothing"
