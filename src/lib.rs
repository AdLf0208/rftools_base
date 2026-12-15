//! RFToolsBase for Horizon — the Machine Infuser and the machine family.
//!
//! [`runtime`] is the port's pure logic (the shard cost curve, the five-tick infusion cycle and
//! the menu's data slots) and carries its own tests; this file is only the game glue.
//!
//! The machine is a block entity with a 60,000 FE buffer, two slots (a dimensional shard in slot
//! 0, one infusable machine in slot 1) and a server tick: a shard costs
//! `600 * (2 - infused/256) / 2` FE, where `infused` is the **block's** own level, and five ticks
//! later the item in slot 1 gains one level, up to 256. The block's level is seeded from the item
//! it was placed from, so an infused machine infuses more cheaply. The block, its item and the
//! machine family are the carried content in `assets/` and `data/` of this same package.
pub mod runtime;

use std::array;
use std::collections::BTreeMap;
use std::sync::Mutex;

use mod_api::{
    self, BlockEntityPart, BlockEntityRef, BlockEntityTickEvent, BlockEntityTickReply,
    BlockEntityTicksEvent, BlockPart, BlockUpdateFlags, ClientHost, Command, CommandArgumentValue,
    CommandSource, ComponentTypesEvent, Compound, DimensionKey, Flow, Hand, Hooks, Host,
    HostBlockStates, HostSide, HostTransaction, Identifier, InteractionResult, ItemPart, ItemPlace,
    ItemStack, LevelRef, MenuClickedEvent, MenuClosedEvent, MenuReplace, MenuSlotBacking,
    ModContainer, ModEnergyBuffer, OnBlockPlacedByEvent, OnItemUseFirstEvent, PlayerRef,
    RecipeInput, RegisterCommandsEvent, Registrar, RegistrationContext, RightClickBlockEvent,
    RunModCommandEvent, Screen, ScreenDrawEvent, ScreenEvent, ServerHost, StationClosingEvent, Tag,
    Text, TooltipEvent, UseItemEvent,
};

use runtime::{
    CAPACITY, CARD_GRID_CELLS, CraftingCardData, FILTER_COMPONENTS_SLOT, FILTER_DAMAGE_SLOT,
    FILTER_MENU_ROWS, FILTER_MENU_SLOTS, FILTER_MOD_SLOT, FILTER_MODE_SLOT, FilterAction,
    FilterData, FilterEntry, FilterMode, FilterTarget, INFUSING_TICKS, MAX_INFUSE, MAX_INSERT,
    Machine, MachineSnapshot, WrenchMode, add_filter_entry, add_filter_stack, add_filter_tags,
    card_store, expand_filter_entry, pickup_applies, remove_filter_entry, toggle_components_match,
    toggle_damage_ignore, toggle_filter_mode, toggle_mod_match, wrench_toggle,
};

/// The machine block and its item (`MachineInfuserModule.MACHINE_INFUSER`).
const MACHINE_INFUSER: &str = "rftoolsbase:machine_infuser";
/// The block entity type this mod declares for the machine, in its own namespace. It is the
/// same string as the block id because the machine is the family's only block entity.
const MACHINE_TYPE: &str = "machine_infuser";
/// The item tag `MachineInfuserTileEntity.isShard` tests (`VariousModule.SHARDS`).
const SHARD_TAG: &str = "rftoolsbase:shards";
/// mcjtylib's `mcjtylib:infusable` component in the pin's own form.
const COMPONENT_INFUSED: &str = "rftoolsbase:infused";
/// The component a sneak pickup's saved machine state travels in (upstream's
/// `copy_components` set in this port's own form, like `rftoolsbase:infused`):
/// `{id, energy, infusing, infused, Items}`. Vanilla's
/// `minecraft:block_entity_data` was measured dropped by this item's direct
/// inventory write (phase P red run), so the payload rides here and the
/// placement seeding restores it manually.
const COMPONENT_MACHINE_DATA: &str = "rftoolsbase:machine_data";
/// The menu the content declares (`data/rftoolsbase/horizon/menu/machine_infuser_menu.json`).
const MENU: &str = "rftoolsbase:machine_infuser_menu";
/// Upstream's slot order (`MachineInfuserTileEntity.SLOT_SHARDINPUT/…OUTPUT`).
const SHARD_SLOT: usize = 0;
const TARGET_SLOT: usize = 1;
const SLOT_COUNT: usize = 2;
/// Upstream's saved keys; the FE amount is the engine's `energy` int.
const KEY_ENERGY: &str = "energy";
const KEY_INFUSING: &str = "infusing";
const KEY_INFUSED: &str = "infused";
/// The tooltip's colour, opaque yellow as `BaseBlock.intAddInformation` adds it.
const TOOLTIP_YELLOW: u32 = 0xFFFF_FF55;
/// The screen's text colour, the same grey the retired port drew.
const SCREEN_GREY: u32 = 0xFF40_4040;
/// The Smart Wrench item (`SmartWrenchItem`, `MODE_WRENCH`).
const SMARTWRENCH: &str = "rftoolsbase:smartwrench";
/// The select-mode Smart Wrench item (`SmartWrenchItem`, `MODE_SELECT`):
/// reached only by toggling the normal wrench in air (the jar has no recipe).
const SMARTWRENCH_SELECT: &str = "rftoolsbase:smartwrench_select";
/// The component the selected master block travels in (jar `WrenchData`,
/// upstream component `rftoolsbase:wrench_data`): a port-chosen flat shape
/// `{dimension, x, y, z}` — nothing in this port writes a selection yet (no
/// block implements `ISmartWrenchSelector`), but a toggle carries it over.
const COMPONENT_WRENCH_DATA: &str = "rftoolsbase:wrench_data";
/// The Filter Module item (`FilterModuleItem`); carried as capture + read view.
const FILTER_MODULE: &str = "rftoolsbase:filter_module";
/// The Crafting Card item (`CraftingCardItem`); carried as craft + store + read.
const CRAFTING_CARD: &str = "rftoolsbase:crafting_card";
/// The component the stored recipe travels in (jar `CraftingCardData`).
const COMPONENT_CARD: &str = "rftoolsbase:crafting_card";
/// The station menu the card GUI opens: vanilla's blockless crafting table.
const CRAFTING_MENU: &str = "minecraft:crafting";
/// The component the captured filter travels in (jar `FilterModuleData`).
const COMPONENT_FILTER: &str = "rftoolsbase:filter";
/// The inventory this slice captures from: a vanilla chest.
const CHEST: &str = "minecraft:chest";
/// The wrench tooltip's header line, jar lang
/// `message.rftoolsbase.smartwrench.header` (the select item's header is the
/// same string).
const WRENCH_HEADER: &str = "General Smart Wrench. Right-click on air to change mode";
/// The normal-mode gold line, jar lang `message.rftoolsbase.smartwrench.gold`.
const WRENCH_GOLD: &str =
    "Use as a normal wrench: sneak-right-click to pick up and right-click to rotate";
/// The select-mode gold line, jar lang `message.rftoolsbase.smartwrench_select.gold`.
const WRENCH_SELECT_GOLD: &str = "Use as a block selector: sneak-right-click to select master block and right-click to associate blocks with master";

// ---------------------------------------------------------------------------
// The declarations: the block entity type, its energy and slots, and the item
// ---------------------------------------------------------------------------

/// The machine's Part: its tick, its menu layout and its readouts.
struct MachinePart;

/// The machine item's Part: its tooltip and the level a placed item seeds.
struct MachineItem;

/// The Smart Wrench's Part: its tooltip lines and the normal-mode rotation.
#[derive(Clone, Copy, Debug, Default)]
struct SmartWrenchItem;

/// The Filter Module's Part: its tooltip lines, the sneak-click capture on a
/// chest and the plain-use read view.
#[derive(Clone, Copy, Debug, Default)]
struct FilterItem;

/// The Crafting Card's Part: its tooltip lines and the plain-use station GUI
/// the stored recipe is read from and written through.
#[derive(Clone, Copy, Debug, Default)]
struct CraftingCardItem;

/// The item domain: two slots — a shard in 0, the machine in 1 — with every face reaching both
/// and automation allowed to take the finished machine out of slot 1
/// (`MachineInfuserTileEntity`'s `WorldlyContainer`).
fn container() -> ModContainer {
    ModContainer {
        slots: SLOT_COUNT,
        faces: array::from_fn(|_| vec![SHARD_SLOT, TARGET_SLOT]),
        inputs: vec![SHARD_SLOT, TARGET_SLOT],
        outputs: vec![TARGET_SLOT],
        menu: Some(MENU.to_owned()),
    }
}

/// The energy domain (`GenericEnergyStorage(this, true, 60000, 600)`): 60,000 FE, 600 a call,
/// inserts only on every face. The amount is the `energy` int in the saved compound.
fn buffer() -> ModEnergyBuffer {
    ModEnergyBuffer {
        capacity: CAPACITY,
        max_insert: MAX_INSERT,
        max_extract: 0,
        insert_faces: [true; 6],
        extract_faces: [false; 6],
    }
}

/// The machine's two slots in its 180 x 152 panel, at upstream's `CONTAINER_FACTORY` pixels
/// (`GuiMachineInfuser`), with the player inventory at (10, 70).
fn screen() -> Screen {
    Screen {
        width: 180.0,
        height: 152.0,
        slots: vec![Some([64.0, 24.0]), Some([118.0, 24.0])],
        inventory_y: 70.0,
        inventory_x: 10.0,
        own_labels: false,
        own_background: false,
        ..Screen::default()
    }
}

// A block entity Part is also the block's Part (the same type answers both), so the trait bound
// needs an implementation; every `BlockPart` method has its default here.
#[mod_api::horizon_part]
impl BlockPart for MachinePart {}

#[mod_api::horizon_part]
impl BlockEntityPart for MachinePart {
    /// The machine ticks on the server (`EntityBlock.getTicker`).
    fn block_entity_ticks(&self, _host: &dyn Host, event: &mut BlockEntityTicksEvent<'_>) {
        event.ticks = true;
    }

    /// One server tick: count an infusion down, or start one.
    fn block_entity_tick(&self, host: &mut dyn ServerHost, event: &mut BlockEntityTickEvent<'_>) {
        infusion_tick(host, event);
    }

    /// The machine's two slots, at upstream's pixels.
    fn screen(&self, _host: &dyn Host, _event: &mut ScreenEvent<'_>) -> Option<Screen> {
        Some(screen())
    }

    /// The buffer, the block's infused level and the countdown, from the menu's data slots
    /// `[energy/32, capacity/32, infusing, infused]`.
    fn screen_draw(&self, _host: &dyn ClientHost, event: &mut ScreenDrawEvent<'_>) {
        let (energy, infused, infusing) = screen_texts(event.data);
        let origin = event.origin;
        event.draw.text(
            &energy,
            [origin[0] + 8.0, origin[1] + 6.0],
            SCREEN_GREY,
            false,
        );
        event.draw.text(
            &infused,
            [origin[0] + 8.0, origin[1] + 16.0],
            SCREEN_GREY,
            false,
        );
        if let Some(infusing) = infusing {
            event.draw.text(
                &infusing,
                [origin[0] + 8.0, origin[1] + 26.0],
                SCREEN_GREY,
                false,
            );
        }
    }
}

#[mod_api::horizon_part]
impl ItemPart for MachineItem {
    /// The item's `Infused: N%` line (`BaseBlock.intAddInformation`), once it has a level.
    fn tooltip(&self, _host: &dyn ClientHost, event: &mut TooltipEvent<'_>) {
        let level = infused_level(event.stack);
        if level == 0 {
            return;
        }
        let percent = level * 100 / MAX_INFUSE;
        event.lines.push((
            Text::literal(format!("Infused: {percent}%")),
            TOOLTIP_YELLOW,
        ));
    }

    /// A placed infused machine seeds the block it becomes (`applyImplicitComponents` →
    /// `DefaultInfusable.load`), so the new machine infuses more cheaply. A machine
    /// item a sneak pickup returned instead carries its whole saved state as
    /// `rftoolsbase:machine_data` (upstream's copied energy/inventory/
    /// infusing/infusable components): this seeding restores that payload —
    /// the three ints and every saved slot stack —
    /// so a picked-up machine comes back with its exact pre-pickup numbers.
    fn on_block_placed_by(&self, host: &mut dyn ServerHost, event: &mut OnBlockPlacedByEvent<'_>) {
        let pos = event.pos;
        let Some(level_ref) = placed_level(&*host, pos) else {
            return;
        };
        let Some(entity) = host.block_entity(level_ref, pos) else {
            return;
        };
        if let Some(payload) = pickup_payload_of(event.stack) {
            let snapshot = payload_snapshot(&payload);
            if let Some(mut data) = entity.data(&*host) {
                write_int(&mut data, KEY_ENERGY, snapshot.energy);
                write_int(&mut data, KEY_INFUSING, snapshot.infusing);
                write_int(&mut data, KEY_INFUSED, snapshot.infused);
                let _ = entity.replace_data(&mut *host, data);
            }
            let restored = payload_slots(&*host, &payload);
            if !restored.is_empty() {
                let _ = host.transaction(|host, tx| -> Result<bool, ()> {
                    let mut placed = true;
                    for (slot, stack) in restored {
                        placed &= entity
                            .set_item_slot(host, tx, slot, Some(stack))
                            .unwrap_or(false);
                    }
                    Ok(placed)
                });
            }
            return;
        }
        let level = infused_level(event.stack);
        if level == 0 {
            return;
        }
        let Some(mut data) = entity.data(&*host) else {
            return;
        };
        write_int(&mut data, KEY_INFUSED, level);
        let _ = entity.replace_data(host, data);
    }
}

#[mod_api::horizon_part]
impl ItemPart for SmartWrenchItem {
    /// The jar's tooltip lines for the held stack's mode
    /// (`SmartWrenchItem.addInformation`): the shared header, the mode's gold
    /// line, then `Mode: <name>` (lang `.info1`) and `Block: <selected>` (lang
    /// `.info2`, `<not selected>` while no master block is stored).
    fn tooltip(&self, host: &dyn ClientHost, event: &mut TooltipEvent<'_>) {
        let mode = WrenchMode::from_item(&event.stack.item().id(host)).unwrap_or_default();
        let gold = match mode {
            WrenchMode::Wrench => WRENCH_GOLD,
            WrenchMode::Select => WRENCH_SELECT_GOLD,
        };
        event.lines.push((Text::literal(WRENCH_HEADER), u32::MAX));
        event.lines.push((Text::literal(gold), u32::MAX));
        event
            .lines
            .push((Text::literal(format!("Mode: {}", mode.name())), u32::MAX));
        event.lines.push((
            Text::literal(format!("Block: {}", selected_block_text(event.stack))),
            u32::MAX,
        ));
    }

    /// The wrench's first say on a block click, before the block's own use.
    fn on_item_use_first(
        &self,
        host: &mut dyn ServerHost,
        event: &mut OnItemUseFirstEvent<'_>,
    ) -> Option<InteractionResult> {
        let mode = WrenchMode::from_item(&event.stack.item().id(&*host))?;
        wrench_block_click(host, event.click.player, event.click.pos, mode)
    }

    /// An air use (`SmartWrenchItem.use`): swap the held stack to the other
    /// mode's item, carry any selected-block component over, and announce the
    /// new mode. Block clicks never reach here: the `right_click_block`
    /// broadcast swallows them on both sides, as upstream's `useOn` returns
    /// SUCCESS for every block click.
    fn use_item(
        &self,
        host: HostSide<'_>,
        event: &mut UseItemEvent<'_>,
    ) -> Option<InteractionResult> {
        let HostSide::Server(server) = host else {
            return None;
        };
        if event.hand != Hand::Main {
            return None;
        }
        let player = server.player(event.player)?;
        if player.is_spectator(&*server) == Some(true) {
            return None;
        }
        let mode = toggle_held_wrench(server, player)?;
        let _ = player.tell(server, Text::literal(mode.announce()));
        Some(InteractionResult::Success)
    }
}

#[mod_api::horizon_part]
impl ItemPart for FilterItem {
    /// The jar's tooltip lines (`FilterModuleItem` lang `.header/.gold/.info`):
    /// the header and gold lines verbatim, then the carried mode.
    fn tooltip(&self, _host: &dyn ClientHost, event: &mut TooltipEvent<'_>) {
        event.lines.push((Text::literal(FILTER_HEADER), u32::MAX));
        event.lines.push((Text::literal(FILTER_GOLD), u32::MAX));
        let mode = filter_from_stack(event.stack).mode;
        event
            .lines
            .push((Text::literal(format!("Mode: {}", mode.name())), u32::MAX));
    }

    /// The module's first say on a block click, before the block's own use
    /// (the chest would otherwise swallow the click and open): a sneak click
    /// on a chest captures its contents into the held module, and a sneak
    /// click on any other block adds that block as one entry; both open the
    /// read view with the click consumed, the block itself untouched. Every
    /// other click falls through untouched.
    fn on_item_use_first(
        &self,
        host: &mut dyn ServerHost,
        event: &mut OnItemUseFirstEvent<'_>,
    ) -> Option<InteractionResult> {
        filter_capture(host, event.click.player, event.click.pos)
    }

    /// A plain use (right-click held, in air or past a block that let the
    /// click through) opens the read view of what the module already holds.
    fn use_item(
        &self,
        host: HostSide<'_>,
        event: &mut UseItemEvent<'_>,
    ) -> Option<InteractionResult> {
        let HostSide::Server(server) = host else {
            return None;
        };
        if event.hand != Hand::Main {
            return None;
        }
        let player = server.player(event.player)?;
        if player.is_spectator(&*server) == Some(true)
            || player.is_secondary_use_active(&*server).unwrap_or(false)
        {
            return None;
        }
        let data = filter_from_stack(event.stack);
        let bound_slot = u32::try_from(player.selected_slot(&*server)?).ok()?;
        open_filter_view(
            server,
            event.player,
            &data,
            bound_slot,
            MenuReplace::CloseFirst,
        )?;
        Some(InteractionResult::Success)
    }
}

#[mod_api::horizon_part]
impl ItemPart for CraftingCardItem {
    /// The jar's tooltip line (`CraftingCardItem` lang `.header`), then the
    /// stored result as the jar's `.info` line (`Item: `) names it.
    fn tooltip(&self, _host: &dyn ClientHost, event: &mut TooltipEvent<'_>) {
        event.lines.push((Text::literal(CARD_HEADER), u32::MAX));
        let data = card_from_stack(event.stack);
        if !data.is_empty() {
            event.lines.push((Text::literal(data.title()), u32::MAX));
        }
    }

    /// A plain use opens the card GUI: vanilla's crafting station with no
    /// block, kept open while the inventory holds a card. Closing it stores
    /// the grid's recipe on the card (`Hooks::station_closing`); the grid's
    /// items return to the inventory, so storing consumes nothing.
    fn use_item(
        &self,
        host: HostSide<'_>,
        event: &mut UseItemEvent<'_>,
    ) -> Option<InteractionResult> {
        let HostSide::Server(server) = host else {
            return None;
        };
        if event.hand != Hand::Main {
            return None;
        }
        let player = server.player(event.player)?;
        if player.is_spectator(&*server) == Some(true)
            || player.is_secondary_use_active(&*server).unwrap_or(false)
        {
            return None;
        }
        open_card_station(server, event.player)?;
        Some(InteractionResult::Success)
    }
}

/// The Crafting Card tooltip's line, jar lang
/// `message.rftoolsbase.crafting_card.header`.
const CARD_HEADER: &str =
    "This item can be used for crafting. It stores ingredients and end result for a recipe";

/// Open the card's crafting station for `player_id`: the vanilla crafting
/// menu with an empty grid, valid while the inventory holds a card. A
/// refusal is told to the player rather than swallowed: the GUI not opening
/// is otherwise indistinguishable from the use never arriving.
fn open_card_station(host: &mut dyn ServerHost, player_id: u128) -> Option<i32> {
    let player = host.player(player_id)?;
    let tell = |host: &mut dyn ServerHost, line: String| {
        let _ = player.tell(host, Text::literal(line));
    };
    let Some(menu) = host
        .menu_keys()
        .into_iter()
        .find(|key| key.id(&*host) == CRAFTING_MENU)
    else {
        tell(
            host,
            "Crafting card: the crafting menu was not found.".into(),
        );
        return None;
    };
    let Some(keep) = Identifier::parse(CRAFTING_CARD)
        .ok()
        .and_then(|id| host.item_key(&id))
    else {
        tell(
            host,
            "Crafting card: its own item key was not found.".into(),
        );
        return None;
    };
    match player.open_station(host, menu, vec![None; CARD_GRID_CELLS], vec![keep]) {
        Ok(Some(window)) => Some(window),
        Ok(None) => {
            tell(
                host,
                "Crafting card: the crafting GUI open was cancelled.".into(),
            );
            None
        }
        Err(error) => {
            tell(
                host,
                format!("Crafting card: the crafting GUI could not open ({error:?})."),
            );
            None
        }
    }
}

/// One closed card GUI: match its grid through the engine's crafting lookup
/// and, when a recipe matches, store it on the player's card stack. An empty
/// or unmatched grid stores nothing (the card keeps what it held).
fn store_card_from_grid(host: &mut dyn ServerHost, player_id: u128, inputs: &[Option<ItemStack>]) {
    let grid: Vec<Option<String>> = inputs
        .iter()
        .map(|stack| stack.as_ref().map(|stack| stack.item().id(&*host)))
        .collect();
    let cells: Vec<Option<&str>> = grid.iter().map(|cell| cell.as_deref()).collect();
    if cells.iter().all(|cell| cell.is_none()) {
        return;
    }
    // Recipe matching is dimension-independent; any open level answers it.
    let Some(level) = host.levels().list_levels().into_iter().next() else {
        return;
    };
    let Ok(kind) = Identifier::parse(CRAFTING_MENU) else {
        return;
    };
    let input = RecipeInput::Crafting {
        width: 3,
        height: 3,
        slots: inputs.to_vec(),
    };
    let matched = level.recipe_for(&*host, &kind, &input).ok().flatten();
    let matched = matched.as_ref().map(|matched| {
        (
            matched.recipe.to_string(),
            matched.output.item().id(&*host),
            matched.output.count(),
        )
    });
    let Some(data) = matched
        .as_ref()
        .and_then(|(recipe, result, count)| card_store(&cells, Some((recipe, result, *count))))
    else {
        return;
    };
    if write_card_to_inventory(host, player_id, &data)
        && let Some(player) = host.player(player_id)
    {
        let _ = player.tell(host, Text::literal(data.store_line()));
    }
}

/// Store `data` on the first crafting-card stack in the player's inventory,
/// through its `PlayerSlot` place (the by-UUID write path), in a transaction.
fn write_card_to_inventory(
    host: &mut dyn ServerHost,
    player_id: u128,
    data: &CraftingCardData,
) -> bool {
    let mut target = None;
    for slot in 0..36_i32 {
        let place = ItemPlace::PlayerSlot {
            player: player_id,
            slot,
        };
        if let Some(stack) = place.stack(&mut *host)
            && stack.item().id(&*host) == CRAFTING_CARD
        {
            target = Some(slot);
            break;
        }
    }
    let Some(slot) = target else {
        return false;
    };
    let place = ItemPlace::PlayerSlot {
        player: player_id,
        slot,
    };
    let applied = std::cell::Cell::new(false);
    let edited = host.transaction(|host, tx| -> Result<bool, ()> {
        Ok(place.edit(host, tx, |stack| {
            applied.set(write_card_component(stack, data));
        }))
    });
    edited.unwrap_or(false) && applied.get()
}

/// Store `data` on a card stack as the `rftoolsbase:crafting_card` component
/// (`{recipe, result, result_count, grid: [ids]}`); false when refused.
fn write_card_component(stack: &mut ItemStack, data: &CraftingCardData) -> bool {
    let grid: Vec<Tag> = data
        .grid
        .iter()
        .map(|id| Tag::String(id.as_str().into()))
        .collect();
    let value: Compound = [
        ("recipe".into(), Tag::String(data.recipe.as_str().into())),
        ("result".into(), Tag::String(data.result.as_str().into())),
        (
            "result_count".into(),
            Tag::Int(i32::try_from(data.result_count).unwrap_or(i32::MAX)),
        ),
        ("grid".into(), Tag::List(grid)),
    ]
    .into_iter()
    .collect();
    let patch: Compound = [(COMPONENT_CARD.into(), Tag::Compound(value))]
        .into_iter()
        .collect();
    stack.apply_components(&patch).is_ok()
}

/// The recipe a card stack carries; a fresh card reads as empty.
fn card_from_stack(stack: &ItemStack) -> CraftingCardData {
    let Some(Tag::Compound(value)) = stack
        .components()
        .and_then(|patch| patch.as_nbt().get(&COMPONENT_CARD.into()))
    else {
        return CraftingCardData::default();
    };
    let text = |name: &str| match tag_field(value, name) {
        Some(Tag::String(text)) => text.to_string_lossy(),
        _ => String::new(),
    };
    let result_count = match tag_field(value, "result_count") {
        Some(Tag::Int(count)) => (*count).max(0) as u32,
        _ => 0,
    };
    let grid = match tag_field(value, "grid") {
        Some(Tag::List(cells)) => cells
            .iter()
            .filter_map(|cell| match cell {
                Tag::String(text) => Some(text.to_string_lossy()),
                _ => None,
            })
            .collect(),
        _ => Vec::new(),
    };
    CraftingCardData::new(text("recipe"), text("result"), result_count, grid)
}

/// The Filter Module tooltip's two lines, jar lang
/// `message.rftoolsbase.filter_module.header/.gold`.
const FILTER_HEADER: &str = "This filter module is used in various situations (XNet, storage, builder, crafter, ...). It can make sure the block only accepts certain items";
const FILTER_GOLD: &str = "Sneak-right click on an inventory to configure based on contents or sneak-right click on a block to add that block to the filter";

/// Sneak-click a block with the module (jar patchouli `tools/filtermodule`):
/// on the chest, read its contents and store them on the held stack; on any
/// other block, add that block's id as one entry of the held stack's
/// existing filter. Either way the player gets the capture line and the
/// read view, and the click is consumed before the block's own use, so the
/// clicked block is never opened, turned or removed by it. `None` leaves
/// the click to its normal path (the chest opens, the machine's menu opens).
fn filter_capture(
    host: &mut dyn ServerHost,
    player_id: u128,
    pos: [i32; 3],
) -> Option<InteractionResult> {
    let player = host.player(player_id)?;
    if player.is_spectator(&*host) == Some(true) {
        return None;
    }
    let level = player.level(&*host)?;
    let block = level.block(&*host, pos)?;
    let block_id = block.id(&*host);
    let target = if block_id == CHEST {
        FilterTarget::Chest
    } else if block_id == "minecraft:air" {
        FilterTarget::Air
    } else {
        FilterTarget::Block
    };
    let sneaking = player.is_secondary_use_active(&*host).unwrap_or(false);
    let (slot, mut stack) = held_filter_stack(host, player)?;
    let data = match runtime::filter_action(sneaking, target) {
        FilterAction::Capture => {
            FilterData::new(FilterMode::Whitelist, chest_entries(host, level, pos))
        }
        FilterAction::AddBlock => add_filter_entry(&filter_from_stack(&stack), &block_id),
        FilterAction::NoEffect => return None,
    };
    if !write_filter(&mut stack, &data) {
        return None;
    }
    player.set_inventory_slot(host, slot, Some(stack)).ok()?;
    let _ = player.tell(host, Text::literal(data.capture_line()));
    open_filter_view(host, player_id, &data, slot, MenuReplace::CloseFirst)?;
    Some(InteractionResult::Success)
}

/// The chest at `pos` as captured entries: its saved `Items` list first
/// (slot order), falling back to the block entity's declared item slots.
fn chest_entries(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> Vec<FilterEntry> {
    let entity = host.block_entity(level, pos);
    let mut slots: Vec<(i32, String, u32)> = Vec::new();
    if let Some(entity) = entity
        && let Some(saved) = entity.data(host)
        && let Some(Tag::List(items)) = tag_field(&saved, "Items")
    {
        for (index, item) in items.iter().enumerate() {
            let Tag::Compound(entry) = item else { continue };
            let (Some(Tag::String(id)), count) =
                (tag_field(entry, "id"), tag_field(entry, "count"))
            else {
                continue;
            };
            let count = match count {
                Some(Tag::Int(count)) => (*count).max(0) as u32,
                _ => 1,
            };
            let slot = match tag_field(entry, "Slot") {
                Some(Tag::Int(slot)) => *slot,
                _ => i32::try_from(index).unwrap_or(i32::MAX),
            };
            slots.push((slot, id.to_string_lossy(), count));
        }
    }
    if slots.is_empty()
        && let Some(entity) = entity
    {
        for index in 0..27_u32 {
            if let Ok(Some(stack)) = entity.item_slot(host, index) {
                slots.push((
                    i32::try_from(index).unwrap_or(i32::MAX),
                    stack.item().id(host),
                    stack.count(),
                ));
            }
        }
    }
    slots.sort_by_key(|(slot, _, _)| *slot);
    let views: Vec<Option<(&str, u32)>> = slots
        .iter()
        .map(|(_, id, count)| Some((id.as_str(), *count)))
        .collect();
    runtime::capture_filter(&views)
}

/// The filter views this mod has open, by player UUID: the window id and
/// the inventory slot of the module stack the view edits. `menu_clicked`
/// routes only clicks in a tracked window to that stack (the framedblocks
/// applicator precedent); `menu_closed` forgets it.
static FILTER_MENUS: Mutex<BTreeMap<u128, (i32, u32)>> = Mutex::new(BTreeMap::new());

fn filter_menus() -> &'static Mutex<BTreeMap<u128, (i32, u32)>> {
    &FILTER_MENUS
}

/// The display menu for a captured filter: the mode and entry count as its
/// title, one count-1 stack per entry. The pin's native menus move nothing
/// on a click themselves; `menu_clicked` hears them, and a click on the
/// mode slot (the last display slot) toggles the bound module's mode while
/// a click on an entry display slot removes that entry. The view is
/// tracked before it returns so that click finds its stack.
fn open_filter_view(
    host: &mut dyn ServerHost,
    player: u128,
    data: &FilterData,
    bound_slot: u32,
    replace: MenuReplace,
) -> Option<i32> {
    let mut slots: Vec<Option<ItemStack>> = vec![None; FILTER_MENU_SLOTS];
    for (index, (id, _)) in data.entries.iter().enumerate() {
        slots[index] = stack_of(&*host, id, 1);
    }
    let window = host
        .open_menu(
            player,
            FILTER_MENU_ROWS,
            Text::literal(data.title()),
            slots,
            replace,
        )
        .ok()
        .flatten()?;
    filter_menus()
        .lock()
        .expect("the filter menu lock is held for one track")
        .insert(player, (window, bound_slot));
    Some(window)
}

/// A click in a tracked filter view edits only the module stack the view
/// was opened for (upstream `GuiFilterModule` writes the held stack and
/// syncs): the mode slot toggles the mode (`updateSettings`), an entry
/// display slot removes that entry (`removeSelection`), and a filled
/// player-inventory slot adds its stack (`slotClicked`, copy semantics —
/// the clicked stack stays with the player). Every other click — an
/// empty display or player slot, the module's own slot, another mod's
/// window — leaves everything untouched.
fn filter_menu_clicked(host: &mut dyn ServerHost, event: &MenuClickedEvent) {
    let Some((window, bound_slot)) = filter_menus()
        .lock()
        .expect("the filter menu lock is held for one read")
        .get(&event.uuid)
        .copied()
    else {
        return;
    };
    if window != event.window {
        return;
    }
    let Ok(slot) = usize::try_from(event.slot) else {
        return;
    };
    let Some(menu) = host.menu(event.uuid, window) else {
        return;
    };
    let Some(backing) = menu.slot_backing(host, slot) else {
        return;
    };
    let Some(player) = host.player(event.uuid) else {
        return;
    };
    let Some(inventory) = player.inventory_slots(&*host) else {
        return;
    };
    let Some((_, mut stack)) = inventory
        .iter()
        .find(|(at, _)| *at == bound_slot)
        .map(|(_, stack)| (bound_slot, stack.clone()))
    else {
        return;
    };
    if stack.item().id(&*host) != FILTER_MODULE {
        return;
    }
    let data = filter_from_stack(&stack);
    let (edited, line) = match backing {
        MenuSlotBacking::Native(index) if index == FILTER_MODE_SLOT => {
            let Some(toggled) = toggle_filter_mode(&data) else {
                return;
            };
            let line = format!("Filter mode: {}", toggled.mode.name());
            (toggled, line)
        }
        MenuSlotBacking::Native(index) if index == FILTER_DAMAGE_SLOT => {
            let Some(toggled) = toggle_damage_ignore(&data) else {
                return;
            };
            let line = if toggled.damage {
                "Filter damage mode: match"
            } else {
                "Filter damage mode: ignore"
            };
            (toggled, line.to_owned())
        }
        MenuSlotBacking::Native(index) if index == FILTER_COMPONENTS_SLOT => {
            let Some(toggled) = toggle_components_match(&data) else {
                return;
            };
            let line = if toggled.components {
                "Filter component mode: match"
            } else {
                "Filter component mode: ignore"
            };
            (toggled, line.to_owned())
        }
        MenuSlotBacking::Native(index) if index == FILTER_MOD_SLOT => {
            let Some(toggled) = toggle_mod_match(&data) else {
                return;
            };
            let line = if toggled.mod_match {
                "Filter mod mode: match"
            } else {
                "Filter mod mode: ignore"
            };
            (toggled, line.to_owned())
        }
        MenuSlotBacking::Native(index) => {
            let Some(entry_id) = data.entries.get(index).map(|(id, _)| id.clone()) else {
                return;
            };
            if player.is_secondary_use_active(&*host).unwrap_or(false) || event.mode == 1 {
                // Sneak branch on an entry slot (upstream Expand):
                // replace the stack entry by its item's tags.
                if entry_id.starts_with('#') {
                    return;
                }
                let Some(key) = Identifier::parse(&entry_id)
                    .ok()
                    .and_then(|id| host.item_key(&id))
                else {
                    return;
                };
                let tags_service = host.tags();
                let Some(tag_keys) = tags_service.item_tags(key) else {
                    return;
                };
                let tag_names: Vec<String> = tag_keys
                    .iter()
                    .filter_map(|key| tags_service.name(*key))
                    .map(|id| id.to_string())
                    .collect();
                let Some(edited) = expand_filter_entry(&data, index, &tag_names) else {
                    return;
                };
                let added_tags: Vec<String> = edited
                    .entries
                    .iter()
                    .filter(|(id, _)| id.starts_with('#'))
                    .filter(|(id, _)| !data.entries.iter().any(|(seen, _)| *seen == *id))
                    .map(|(id, _)| id.clone())
                    .collect();
                (
                    edited,
                    format!(
                        "Filter entry expanded: {entry_id} -> {}",
                        added_tags.join(", ")
                    ),
                )
            } else {
                let Some(edited) = remove_filter_entry(&data, index) else {
                    return;
                };
                (edited, format!("Filter entry removed: {entry_id}"))
            }
        }
        MenuSlotBacking::Player(at) => {
            if at > 35 || at == usize::try_from(bound_slot).unwrap_or(usize::MAX) {
                return;
            }
            let at = u32::try_from(at).unwrap_or(u32::MAX);
            let Some(clicked) = inventory.iter().find(|(slot, _)| *slot == at) else {
                return;
            };
            let clicked_id = clicked.1.item().id(&*host);
            if clicked_id == FILTER_MODULE {
                return;
            }
            // Sneak branch (upstream slotClicked): the clicked item's
            // tags join the filter instead of its stack. A shift-click
            // in a container arrives as a QUICK_MOVE click (mode 1,
            // measured in game: the shift-key flag alone does not reach
            // the server while a screen is open), so it counts too.
            if player.is_secondary_use_active(&*host).unwrap_or(false) || event.mode == 1 {
                let tags_service = host.tags();
                let Some(tag_keys) = tags_service.item_tags(clicked.1.item()) else {
                    return;
                };
                let tag_names: Vec<String> = tag_keys
                    .iter()
                    .filter_map(|key| tags_service.name(*key))
                    .map(|id| id.to_string())
                    .collect();
                let Some(edited) = add_filter_tags(&data, &tag_names) else {
                    return;
                };
                let added_tags: Vec<String> = edited
                    .entries
                    .iter()
                    .filter(|(id, _)| id.starts_with('#'))
                    .filter(|(id, _)| !data.entries.iter().any(|(seen, _)| *seen == *id))
                    .map(|(id, _)| id.clone())
                    .collect();
                (
                    edited,
                    format!("Filter entry added: {}", added_tags.join(", ")),
                )
            } else {
                let clicked_count = clicked.1.count();
                let Some(edited) = add_filter_stack(&data, &clicked_id, clicked_count) else {
                    return;
                };
                (
                    edited,
                    format!("Filter entry added: {clicked_id} x{clicked_count}"),
                )
            }
        }
        _ => return,
    };
    if !write_filter(&mut stack, &edited) {
        return;
    }
    if player
        .set_inventory_slot(host, bound_slot, Some(stack))
        .is_err()
    {
        return;
    }
    let _ = player.tell(host, Text::literal(line));
    let _ = open_filter_view(host, event.uuid, &edited, bound_slot, MenuReplace::InPlace);
}

/// An item stack of `id` x `count`, or `None` when the game knows no such item.
fn stack_of(host: &dyn Host, id: &str, count: u32) -> Option<ItemStack> {
    let key = Identifier::parse(id).ok()?;
    let key = host.item_key(&key)?;
    ItemStack::new(key, count)
}

/// The module stack in the player's selected slot (the click's own stack),
/// with its slot index, for writing the capture back through the inventory.
fn held_filter_stack(host: &dyn ServerHost, player: PlayerRef) -> Option<(u32, ItemStack)> {
    let slot = u32::try_from(player.selected_slot(host)?).ok()?;
    let stack = player
        .inventory_slots(host)?
        .into_iter()
        .find(|(at, _)| *at == slot)
        .map(|(_, stack)| stack)?;
    (stack.item().id(host) == FILTER_MODULE).then_some((slot, stack))
}

/// Store `data` on a module stack as the `rftoolsbase:filter` component
/// (`{mode, items: [{id, count}]}`); false when the stack refused the patch.
fn write_filter(stack: &mut ItemStack, data: &FilterData) -> bool {
    let items: Vec<Tag> = data
        .entries
        .iter()
        .map(|(id, count)| {
            Tag::Compound(
                [
                    ("id".into(), Tag::String(id.as_str().into())),
                    (
                        "count".into(),
                        Tag::Int(i32::try_from(*count).unwrap_or(i32::MAX)),
                    ),
                ]
                .into_iter()
                .collect(),
            )
        })
        .collect();
    let mut fields = vec![
        ("mode".into(), Tag::String(data.mode.name().into())),
        ("items".into(), Tag::List(items)),
    ];
    if data.damage {
        // Java booleans ride as bytes; absent means false, so toggling
        // back off restores the exact capture component.
        fields.push(("damage".into(), Tag::Byte(1)));
    }
    if data.components {
        fields.push(("components".into(), Tag::Byte(1)));
    }
    if data.mod_match {
        fields.push(("mod".into(), Tag::Byte(1)));
    }
    let value: Compound = fields.into_iter().collect();
    let patch: Compound = [(COMPONENT_FILTER.into(), Tag::Compound(value))]
        .into_iter()
        .collect();
    stack.apply_components(&patch).is_ok()
}

/// The filter a module stack carries; a fresh module reads as the whitelist
/// default with no entries.
fn filter_from_stack(stack: &ItemStack) -> FilterData {
    let Some(Tag::Compound(value)) = stack
        .components()
        .and_then(|patch| patch.as_nbt().get(&COMPONENT_FILTER.into()))
    else {
        return FilterData::default();
    };
    let mode = match tag_field(value, "mode") {
        Some(Tag::String(name)) => FilterMode::from_name(&name.to_string_lossy()),
        _ => FilterMode::Whitelist,
    };
    let mut entries = Vec::new();
    if let Some(Tag::List(items)) = tag_field(value, "items") {
        for item in items {
            let Tag::Compound(entry) = item else { continue };
            let Some(Tag::String(id)) = tag_field(entry, "id") else {
                continue;
            };
            let count = match tag_field(entry, "count") {
                Some(Tag::Int(count)) => (*count).max(0) as u32,
                _ => 1,
            };
            entries.push((id.to_string_lossy(), count));
        }
    }
    let flag = |name: &str| match tag_field(value, name) {
        Some(Tag::Byte(flag)) => *flag != 0,
        Some(Tag::Int(flag)) => *flag != 0,
        _ => false,
    };
    let mut data = FilterData::new(mode, entries);
    data.damage = flag("damage");
    data.components = flag("components");
    data.mod_match = flag("mod");
    data
}

/// One field of a saved compound, by its Java key (the lookup `read_int` uses).
fn tag_field<'a>(compound: &'a Compound, name: &str) -> Option<&'a Tag> {
    let units: Vec<u16> = name.encode_utf16().collect();
    compound
        .iter()
        .find(|(key, _)| key.0 == units)
        .map(|(_, value)| value)
}

/// One block click with a wrench in hand, in `mode`.
///
/// Upstream's `useOn` answers SUCCESS for every server block click (both
/// modes), so a block click never toggles the mode — only an air use does.
/// This pin's `use_item` also fires after a block click nothing consumed, so
/// the swallow lives here: normal mode on the machine rotates it (the 0.2.4
/// behaviour, unchanged), a sneak click in normal mode picks the machine up
/// (McJtyLib `wrenchSneak` → `breakAndRemember`), a sneak click in select
/// mode still falls through to the block's own use (its associate action has
/// no implementing block in this port), and every other block click is
/// consumed untouched.
/// The server-side half of the block-click swallow: whether this wrench
/// click is swallowed, reading the target and the sneak state the broadcast
/// event does not carry. A spectator's clicks are never swallowed; a click
/// whose target cannot be read falls through untouched.
fn wrench_click_swallowed_by(
    host: &mut dyn ServerHost,
    player_id: u128,
    pos: [i32; 3],
    mode: WrenchMode,
) -> bool {
    let Some(player) = host.player(player_id) else {
        return false;
    };
    if player.is_spectator(&*host) == Some(true) {
        return false;
    }
    let Some(level) = player.level(&*host) else {
        return false;
    };
    let Some(block) = level.block(&*host, pos) else {
        return false;
    };
    let sneaking = player.is_secondary_use_active(&*host).unwrap_or(false);
    runtime::wrench_click_swallowed(mode, sneaking, block.id(&*host) == MACHINE_INFUSER)
}

/// The saved-state payload a sneak pickup puts on the returned machine
/// item: the block entity's saved compound (its ints plus the `Items` slot
/// entries below), tagged with this type's id and with position/identity
/// keys stripped (`saveCustomOnly`, as vanilla's `pick` builds it). The
/// placement seeding restores only a same-type payload.
fn pickup_payload(saved: &Compound, items: Vec<Tag>) -> Compound {
    let mut payload = saved.clone();
    for key in ["id", "x", "y", "z", "keepPacked", "components"] {
        payload.remove(&key.into());
    }
    payload.insert("id".into(), Tag::String(MACHINE_INFUSER.into()));
    payload.insert("Items".into(), Tag::List(items));
    payload
}

/// The three saved ints a payload carries, clamped to the machine's ranges.
fn payload_snapshot(payload: &Compound) -> MachineSnapshot {
    MachineSnapshot::new(
        read_int(payload, KEY_ENERGY),
        read_int(payload, KEY_INFUSING),
        read_int(payload, KEY_INFUSED),
    )
}

/// The saved-state compound (`rftoolsbase:machine_data`) an item stack
/// carries, when it is tagged with this machine's block entity type id.
fn pickup_payload_of(stack: &ItemStack) -> Option<Compound> {
    let Some(Tag::Compound(payload)) = stack
        .components()
        .and_then(|patch| patch.as_nbt().get(&COMPONENT_MACHINE_DATA.into()))
    else {
        return None;
    };
    match tag_field(payload, "id") {
        Some(Tag::String(id)) if id.to_string_lossy() == MACHINE_INFUSER => Some(payload.clone()),
        _ => None,
    }
}

/// The slot stacks a pickup payload saved, as `(slot, stack)` pairs decoded
/// from its vanilla `Items` entries (id/count/components per entry).
fn payload_slots(host: &dyn Host, payload: &Compound) -> Vec<(u32, ItemStack)> {
    let Some(Tag::List(entries)) = tag_field(payload, "Items") else {
        return Vec::new();
    };
    let mut restored = Vec::new();
    for entry in entries {
        let Tag::Compound(entry) = entry else {
            continue;
        };
        let slot = match tag_field(entry, "Slot") {
            Some(Tag::Byte(slot)) if *slot >= 0 => u32::from(*slot as u8),
            Some(Tag::Int(slot)) if *slot >= 0 => slot.unsigned_abs(),
            _ => continue,
        };
        if slot >= SLOT_COUNT as u32 {
            continue;
        }
        if let Some(stack) = ItemStack::from_nbt(host, entry) {
            restored.push((slot, stack));
        }
    }
    restored
}

/// Sneak-pickup the machine at `pos` (`breakAndRemember`, server only): the
/// machine's item — saved state carried as `rftoolsbase:machine_data`
/// plus its `rftoolsbase:infused` level — goes to the player first
/// (upstream `playerDestroy` before the air), and only then is the block
/// set to air. If the item cannot be given (no inventory slot and the drop
/// spawn refused) the block stays and the click falls through untouched.
/// Returns whether the pickup happened.
fn pickup_machine(
    host: &mut dyn ServerHost,
    player: PlayerRef,
    level: LevelRef,
    pos: [i32; 3],
) -> bool {
    let Some(entity) = host.block_entity(level, pos) else {
        return false;
    };
    let Some(saved) = entity.data(&*host) else {
        return false;
    };
    let snapshot = MachineSnapshot::new(
        read_int(&saved, KEY_ENERGY),
        read_int(&saved, KEY_INFUSING),
        read_int(&saved, KEY_INFUSED),
    );
    let mut items = Vec::new();
    for slot in 0..SLOT_COUNT as u32 {
        if let Ok(Some(stack)) = entity.item_slot(&*host, slot)
            && let Some(mut entry) = stack.to_nbt(&*host)
        {
            entry.insert(
                "Slot".into(),
                Tag::Byte(i8::try_from(slot).unwrap_or(i8::MAX)),
            );
            items.push(Tag::Compound(entry));
        }
    }
    let mut payload = pickup_payload(&saved, items);
    write_int(&mut payload, KEY_ENERGY, snapshot.energy);
    write_int(&mut payload, KEY_INFUSING, snapshot.infusing);
    write_int(&mut payload, KEY_INFUSED, snapshot.infused);
    let Some(mut stack) = stack_of(&*host, MACHINE_INFUSER, 1) else {
        return false;
    };
    let patch: Compound = [
        (COMPONENT_MACHINE_DATA.into(), Tag::Compound(payload)),
        (COMPONENT_INFUSED.into(), Tag::Int(snapshot.infused)),
    ]
    .into_iter()
    .collect();
    if stack.apply_components(&patch).is_err() {
        return false;
    }
    // The item leaves first (upstream `playerDestroy` precedes the air):
    // the first empty main-inventory slot, else the drop at the block.
    let mut given = false;
    if let Some(slot) = first_empty_slot(host, player) {
        given = player
            .set_inventory_slot(host, slot, Some(stack.clone()))
            .is_ok();
    }
    if !given
        && matches!(
            level.spawn_item(
                host,
                f64::from(pos[0]) + 0.5,
                f64::from(pos[1]) + 0.5,
                f64::from(pos[2]) + 0.5,
                stack,
                0,
            ),
            Ok(Some(_))
        )
    {
        given = true;
    }
    if !given {
        return false;
    }
    // The slot contents already ride the returned item; clear them so
    // removing the block cannot spill them as loose items (measured at
    // `7ec3f5b`: a spilled slot-1 stack was picked straight back up, phase P
    // run 1). Upstream's `playerDestroy` likewise drops only the carried
    // item, never the contents loose.
    let _ = host.transaction(|host, tx| -> Result<bool, ()> {
        let mut cleared = true;
        for slot in 0..SLOT_COUNT as u32 {
            cleared &= entity.set_item_slot(host, tx, slot, None).unwrap_or(false);
        }
        Ok(cleared)
    });
    let Some(air) = host.block_state_id("minecraft:air") else {
        return false;
    };
    let flags = BlockUpdateFlags::NEIGHBORS | BlockUpdateFlags::CLIENTS;
    level.set_block(host, pos, air, flags).unwrap_or(false)
}

/// The first empty main-inventory slot (0..36) of `player`, by the
/// `inventory_slots` numbers `set_inventory_slot` takes.
fn first_empty_slot(host: &dyn ServerHost, player: PlayerRef) -> Option<u32> {
    let occupied: Vec<u32> = player
        .inventory_slots(host)?
        .into_iter()
        .map(|(slot, _)| slot)
        .collect();
    (0..36_u32).find(|slot| !occupied.contains(slot))
}

fn wrench_block_click(
    host: &mut dyn ServerHost,
    player_id: u128,
    pos: [i32; 3],
    mode: WrenchMode,
) -> Option<InteractionResult> {
    let player = host.player(player_id)?;
    if player.is_spectator(&*host) == Some(true) {
        return None;
    }
    let level = player.level(&*host)?;
    let block = level.block(&*host, pos)?;
    let is_machine = block.id(&*host) == MACHINE_INFUSER;
    let sneaking = player.is_secondary_use_active(&*host).unwrap_or(false);
    if mode == WrenchMode::Wrench {
        match runtime::wrench_action(sneaking, is_machine) {
            runtime::WrenchAction::Rotate => {
                let state = level.block_state(&*host, pos)?;
                let states = host.block_states();
                let facing = state.property(&states, "facing").ok()??;
                let next = runtime::next_facing(facing)?;
                let rotated = state.with(&states, "facing", next).ok()?;
                let flags = BlockUpdateFlags::NEIGHBORS | BlockUpdateFlags::CLIENTS;
                let _ = level.set_block(host, pos, rotated, flags);
            }
            // Sneak on the machine in normal mode: pick it up
            // (`breakAndRemember`). If the item cannot be given the block
            // stays and the click falls through to the machine's own use.
            runtime::WrenchAction::Pickup => {
                if !pickup_applies(mode, sneaking, is_machine)
                    || !pickup_machine(host, player, level, pos)
                {
                    return None;
                }
            }
            runtime::WrenchAction::NoEffect => {}
        }
    } else if sneaking && is_machine {
        return None;
    }
    Some(InteractionResult::SuccessServer)
}

/// Swap the wrench in the player's selected slot to the other mode's item
/// (`SmartWrenchItem.use`): a fresh stack of the other item at the held count,
/// the selected-block component carried verbatim when present, written back
/// through the inventory slot. Returns the new mode.
fn toggle_held_wrench(host: &mut dyn ServerHost, player: PlayerRef) -> Option<WrenchMode> {
    let slot = u32::try_from(player.selected_slot(&*host)?).ok()?;
    let held = player
        .inventory_slots(&*host)?
        .into_iter()
        .find(|(at, _)| *at == slot)
        .map(|(_, stack)| stack)?;
    let (mode, item) = wrench_toggle(&held.item().id(&*host))?;
    let mut next = stack_of(&*host, item, held.count())?;
    if let Some(tag) = held
        .components()
        .and_then(|patch| patch.as_nbt().get(&COMPONENT_WRENCH_DATA.into()))
        .cloned()
    {
        let patch: Compound = [(COMPONENT_WRENCH_DATA.into(), tag)].into_iter().collect();
        if next.apply_components(&patch).is_err() {
            return None;
        }
    }
    player.set_inventory_slot(host, slot, Some(next)).ok()?;
    Some(mode)
}

/// The selected master block a wrench stack carries, as the tooltip's
/// `Block:` line reads it (`<not selected>` while none is stored). The flat
/// `{dimension, x, y, z}` shape is this port's; no writer exists yet.
fn selected_block_text(stack: &ItemStack) -> String {
    let Some(Tag::Compound(value)) = stack
        .components()
        .and_then(|patch| patch.as_nbt().get(&COMPONENT_WRENCH_DATA.into()))
    else {
        return "<not selected>".to_owned();
    };
    let dimension = match tag_field(value, "dimension") {
        Some(Tag::String(text)) => text.to_string_lossy(),
        _ => return "<not selected>".to_owned(),
    };
    let coord = |name: &str| match tag_field(value, name) {
        Some(Tag::Int(coord)) => Some(*coord),
        _ => None,
    };
    match (coord("x"), coord("y"), coord("z")) {
        (Some(x), Some(y), Some(z)) => format!("{dimension} {x}, {y}, {z}"),
        _ => "<not selected>".to_owned(),
    }
}

// ---------------------------------------------------------------------------
// The infusion tick (`MachineInfuserTileEntity.tickServer`)
// ---------------------------------------------------------------------------

/// One server tick of the machine: read its state, let [`runtime`] decide, and write back only
/// what moved (the tick answers `Changed` only then, so an idle machine never dirties the chunk).
fn infusion_tick(host: &mut dyn ServerHost, event: &mut BlockEntityTickEvent<'_>) {
    let mut items_changed = false;
    if event.entity.items.len() < SLOT_COUNT {
        event.entity.items.resize(SLOT_COUNT, None);
        items_changed = true;
    }
    let own_infused = read_int(&event.entity.nbt, KEY_INFUSED).clamp(0, MAX_INFUSE);
    let mut machine = Machine::new();
    machine.energy = read_int(&event.entity.nbt, KEY_ENERGY).clamp(0, CAPACITY);
    machine.infusing = read_int(&event.entity.nbt, KEY_INFUSING).clamp(0, INFUSING_TICKS);
    let before = machine;
    let has_shard = event.entity.items[SHARD_SLOT]
        .as_ref()
        .is_some_and(|stack| stack.count() > 0 && is_shard(&*host, stack));
    let target = target_level(&*host, &event.entity.items);
    let tick = machine.tick(has_shard, target, own_infused);
    if tick.consumed_shard {
        take_shard(&mut event.entity.items);
        items_changed = true;
    }
    if tick.finished {
        items_changed |= raise_target(&*host, &mut event.entity.items);
    }
    if machine != before {
        write_int(&mut event.entity.nbt, KEY_ENERGY, machine.energy);
        write_int(&mut event.entity.nbt, KEY_INFUSING, machine.infusing);
    }
    let mut data = machine.data_slots().to_vec();
    data.push(own_infused);
    let data_changed = event.entity.data != data;
    if data_changed {
        event.entity.data = data;
    }
    if machine == before && !data_changed && !items_changed {
        *event.reply = BlockEntityTickReply::Unchanged;
    }
}

/// Is the item in slot 0 a `rftoolsbase:shards` entry (`TagTools.hasTag`)?
fn is_shard(host: &dyn Host, stack: &ItemStack) -> bool {
    let Ok(tag) = Identifier::parse(SHARD_TAG) else {
        return false;
    };
    let Some(key) = host.tags().key(&tag) else {
        return false;
    };
    host.tags().is_in_tag(stack.item(), key).unwrap_or(false)
}

/// An infusable machine block item (`BaseBlock.isInfusable`), at any level: the runtime refuses
/// 256 itself. Other RFTools mods' machines are not in this port.
fn is_infusable(host: &dyn Host, stack: &ItemStack) -> bool {
    stack.count() > 0 && stack.item().id(host) == MACHINE_INFUSER
}

/// The infused level of the machine in slot 1, or `None` when the slot holds nothing this port
/// can infuse (`getStackIfInfusable`).
fn target_level(host: &dyn Host, items: &[Option<ItemStack>]) -> Option<i32> {
    let stack = items.get(TARGET_SLOT)?.as_ref()?;
    is_infusable(host, stack).then(|| infused_level(stack))
}

/// `items.getStackInSlot(0).split(1)`.
fn take_shard(items: &mut [Option<ItemStack>]) {
    let Some(Some(stack)) = items.get_mut(SHARD_SLOT) else {
        return;
    };
    let count = stack.count();
    if count > 1 {
        let _ = stack.set_count(count - 1);
    } else {
        items[SHARD_SLOT] = None;
    }
}

/// `finishInfusing`: raise the machine in slot 1 by one level, unless it left or reached 256.
fn raise_target(host: &dyn Host, items: &mut [Option<ItemStack>]) -> bool {
    let Some(stack) = items.get_mut(TARGET_SLOT).and_then(Option::as_mut) else {
        return false;
    };
    if !is_infusable(host, stack) {
        return false;
    }
    let level = infused_level(stack);
    if level >= MAX_INFUSE {
        return false;
    }
    write_infused(stack, level + 1)
}

/// The `rftoolsbase:infused` component, 0 when absent.
fn infused_level(stack: &ItemStack) -> i32 {
    match stack
        .components()
        .and_then(|patch| patch.as_nbt().get(&COMPONENT_INFUSED.into()))
    {
        Some(Tag::Int(level)) => (*level).clamp(0, MAX_INFUSE),
        _ => 0,
    }
}

/// Store an infused level on a machine stack; false when the stack refused the patch.
fn write_infused(stack: &mut ItemStack, level: i32) -> bool {
    let patch: Compound = [(COMPONENT_INFUSED.into(), Tag::Int(level))]
        .into_iter()
        .collect();
    stack.apply_components(&patch).is_ok()
}

// ---------------------------------------------------------------------------
// The commands (`/rftoolsbase info|energy|infused|level|held`)
// ---------------------------------------------------------------------------

/// The five harness controls. Upstream has none: they let the in-game check read and set a
/// machine without a GUI (precedent `/quarryplus info|energy`, `/powah info|set`).
fn commands() -> Vec<Command> {
    vec![
        Command::new("rftoolsbase info <pos:block_pos> [nonce:word]"),
        Command::op("rftoolsbase energy <pos:block_pos> <amount:integer>", 2),
        Command::op("rftoolsbase infused <pos:block_pos> <amount:integer>", 2),
        Command::op("rftoolsbase level <pos:block_pos> <amount:integer>", 2),
        Command::op("rftoolsbase held <amount:integer>", 2),
    ]
}

/// Print a line as the command's own source does (the player, the console, a command block).
fn feedback(host: &mut dyn ServerHost, line: &str) {
    let _ = host.commands().feedback(Text::literal(line));
}

/// Run a parsed `/rftoolsbase` command.
fn run_command(host: &mut dyn ServerHost, event: &mut RunModCommandEvent<'_>) -> Flow {
    let invocation = event.command;
    let literals: Vec<&str> = invocation.literals.iter().map(String::as_str).collect();
    match literals.as_slice() {
        ["rftoolsbase", "info"] => {
            let Some(CommandArgumentValue::BlockPos(pos)) = invocation.argument("pos") else {
                return Flow::Continue;
            };
            let nonce = match invocation.argument("nonce") {
                Some(CommandArgumentValue::String(nonce)) => Some(nonce.as_str()),
                _ => None,
            };
            // The readout names both slots' items and counts and the target's infused level:
            // machine contents, not public state. An operator reads any machine; a player only
            // one within ordinary interaction reach; any other non-operator source nothing.
            let (operator, reader) = reader(host, event.source);
            if !runtime::may_read(operator, reader, *pos) {
                feedback(host, "That machine is out of reach.");
                return Flow::Cancel;
            }
            let Some(level) = dimension_level(host, invocation.dimension) else {
                feedback(host, "That dimension is not open.");
                return Flow::Cancel;
            };
            let Some(entity) = machine_at(&*host, level, *pos) else {
                feedback(host, &format!("{pos:?} is not a machine infuser."));
                return Flow::Cancel;
            };
            let line = readout(&*host, level, entity, *pos, nonce);
            feedback(host, &line);
        }
        ["rftoolsbase", "energy" | "level"] => {
            let Some(CommandArgumentValue::BlockPos(pos)) = invocation.argument("pos") else {
                return Flow::Continue;
            };
            let Some(CommandArgumentValue::Integer(amount)) = invocation.argument("amount") else {
                feedback(host, "The amount must be a whole number.");
                return Flow::Cancel;
            };
            let Some(level) = dimension_level(host, invocation.dimension) else {
                feedback(host, "That dimension is not open.");
                return Flow::Cancel;
            };
            let Some(entity) = machine_at(&*host, level, *pos) else {
                feedback(host, &format!("{pos:?} is not a machine infuser."));
                return Flow::Cancel;
            };
            let (key, value) = if literals[1] == "energy" {
                (KEY_ENERGY, (*amount).clamp(0, CAPACITY))
            } else {
                (KEY_INFUSED, (*amount).clamp(0, MAX_INFUSE))
            };
            let Some(mut data) = entity.data(&*host) else {
                feedback(host, &format!("{pos:?} is not a machine infuser."));
                return Flow::Cancel;
            };
            write_int(&mut data, key, value);
            if entity.replace_data(host, data).is_err() {
                feedback(host, &format!("{pos:?} is not a machine infuser."));
                return Flow::Cancel;
            }
            feedback(host, &set_line(key, *pos, value));
        }
        ["rftoolsbase", "infused"] => {
            let Some(CommandArgumentValue::BlockPos(pos)) = invocation.argument("pos") else {
                return Flow::Continue;
            };
            let Some(CommandArgumentValue::Integer(amount)) = invocation.argument("amount") else {
                feedback(host, "The amount must be a whole number.");
                return Flow::Cancel;
            };
            let Some(level) = dimension_level(host, invocation.dimension) else {
                feedback(host, "That dimension is not open.");
                return Flow::Cancel;
            };
            let Some(entity) = machine_at(&*host, level, *pos) else {
                feedback(host, &format!("{pos:?} is not a machine infuser."));
                return Flow::Cancel;
            };
            match set_target_level(host, entity, (*amount).clamp(0, MAX_INFUSE)) {
                Some(level) => feedback(
                    host,
                    &format!(
                        "Machine Infuser at {pos:?}: the machine in slot 1 is infused {level}/{MAX_INFUSE}."
                    ),
                ),
                None => feedback(
                    host,
                    &format!("{pos:?} has no infusable machine in slot 1."),
                ),
            }
        }
        ["rftoolsbase", "held"] => {
            let CommandSource::Player { player, .. } = event.source else {
                // The held item is a player's; the console holds none.
                return Flow::Continue;
            };
            let player = *player;
            let Some(CommandArgumentValue::Integer(amount)) = invocation.argument("amount") else {
                feedback(host, "The amount must be a whole number.");
                return Flow::Cancel;
            };
            match set_held_level(host, player, (*amount).clamp(0, MAX_INFUSE)) {
                Some(level) => feedback(
                    host,
                    &format!("Machine Infuser held item: infused {level}/{MAX_INFUSE}."),
                ),
                None => feedback(host, "Hold a Machine Infuser item first."),
            }
        }
        _ => return Flow::Continue,
    }
    Flow::Cancel
}

/// What `/rftoolsbase energy|level` answers after a write.
fn set_line(key: &str, pos: [i32; 3], value: i32) -> String {
    if key == KEY_ENERGY {
        format!("Machine Infuser at {pos:?}: {value}/{CAPACITY} FE.")
    } else {
        format!("Machine Infuser at {pos:?}: block infused {value}/{MAX_INFUSE}.")
    }
}

/// The source's right to read machine contents: whether its permission reaches the operator
/// level (2, the level every other `/rftoolsbase` subcommand requires), and the player's
/// position when the source is a player.
fn reader(host: &dyn ServerHost, source: &CommandSource) -> (bool, Option<[f64; 3]>) {
    let operator = source.permission().level() >= 2;
    let player = match source {
        CommandSource::Player { player, .. } => player.entity().position(host),
        _ => None,
    };
    (operator, player)
}

/// The open level the invocation executes in (after `execute in`).
fn dimension_level(host: &mut dyn ServerHost, dimension: DimensionKey) -> Option<LevelRef> {
    host.levels()
        .list_levels()
        .into_iter()
        .find(|level| level.dimension() == dimension)
}

/// The machine's block entity at `pos`, if the block there is ours.
fn machine_at(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> Option<BlockEntityRef> {
    let block = level.block(host, pos)?;
    if block.id(host) != MACHINE_INFUSER {
        return None;
    }
    host.block_entity(level, pos)
}

/// The open level the machine at `pos` just went into, found by the block standing there (a
/// placement happens in the acting level, which the item's Part is not told directly).
fn placed_level(host: &dyn ServerHost, pos: [i32; 3]) -> Option<LevelRef> {
    host.levels().list_levels().into_iter().find(|level| {
        level
            .block(host, pos)
            .is_some_and(|b| b.id(host) == MACHINE_INFUSER)
    })
}

/// The machine's state, as `/rftoolsbase info` prints it, with the harness's nonce when given.
fn readout(
    host: &dyn Host,
    level: LevelRef,
    entity: BlockEntityRef,
    pos: [i32; 3],
    nonce: Option<&str>,
) -> String {
    let Some(data) = entity.data(host) else {
        return format!("{pos:?} is not a mod block entity.");
    };
    let energy = read_int(&data, KEY_ENERGY).clamp(0, CAPACITY);
    let infusing = read_int(&data, KEY_INFUSING).clamp(0, INFUSING_TICKS);
    let infused = read_int(&data, KEY_INFUSED).clamp(0, MAX_INFUSE);
    let shard = slot_text(
        host,
        entity.item_slot(host, SHARD_SLOT as u32).ok().flatten(),
    );
    let target = match entity.item_slot(host, TARGET_SLOT as u32).ok().flatten() {
        Some(stack) => format!(
            "{} x{} infused {}",
            stack.item().id(host),
            stack.count(),
            infused_level(&stack)
        ),
        None => "empty".to_owned(),
    };
    let time = level.game_time(host).unwrap_or(0);
    readout_line(
        pos,
        (energy, infusing, infused),
        &shard,
        &target,
        time,
        nonce,
    )
}

/// The `info` line's exact shape, kept separate so it is testable without a game. `state` is the
/// machine's `(energy, infusing, infused)`.
fn readout_line(
    pos: [i32; 3],
    state: (i32, i32, i32),
    shard: &str,
    target: &str,
    time: i64,
    nonce: Option<&str>,
) -> String {
    let (energy, infusing, infused) = state;
    let suffix = nonce.map_or(String::new(), |nonce| format!(" nonce={nonce}"));
    format!(
        "Machine Infuser at {pos:?}: {energy}/{CAPACITY} FE, infusing {infusing}/{INFUSING_TICKS}, block infused {infused}/{MAX_INFUSE}, shard {shard}, target {target}, t={time}{suffix}"
    )
}

/// One slot as `item xN`, or `empty`.
fn slot_text(host: &dyn Host, stack: Option<ItemStack>) -> String {
    match stack {
        Some(stack) => format!("{} x{}", stack.item().id(host), stack.count()),
        None => "empty".to_owned(),
    }
}

/// Set the machine in the machine's slot 1 to `target` infused levels.
fn set_target_level(host: &mut dyn ServerHost, entity: BlockEntityRef, target: i32) -> Option<i32> {
    let stack = entity
        .item_slot(&*host, TARGET_SLOT as u32)
        .ok()
        .flatten()?;
    if !is_infusable(&*host, &stack) {
        return None;
    }
    let mut edited = stack;
    if !write_infused(&mut edited, target) {
        return None;
    }
    let written = host
        .transaction(|host, tx| entity.set_item_slot(host, tx, TARGET_SLOT as u32, Some(edited)))
        .ok()?;
    written.then_some(target)
}

/// Set the machine item the acting player holds to `target` infused levels (the harness's way
/// to make an infused item).
fn set_held_level(host: &mut dyn ServerHost, player: PlayerRef, target: i32) -> Option<i32> {
    // The selected slot's stack, written back through `set_inventory_slot`: the inventory is what
    // the placement reads, so the level has to be on the real stack (an edit of a hand's copy
    // answered success and left the item unchanged at the 0.2.1 e2e).
    let slot = u32::try_from(player.selected_slot(&*host)?).ok()?;
    let mut stack = player
        .inventory_slots(&*host)?
        .into_iter()
        .find(|(at, _)| *at == slot)
        .map(|(_, stack)| stack)?;
    if !is_infusable(&*host, &stack) {
        return None;
    }
    if !write_infused(&mut stack, target) {
        return None;
    }
    player.set_inventory_slot(host, slot, Some(stack)).ok()?;
    Some(target)
}

// ---------------------------------------------------------------------------
// Saved-compound reads and the menu's data slots
// ---------------------------------------------------------------------------

/// One integer of the saved compound, by its Java key. `Compound` is a map keyed by Java's
/// lossless UTF-16 strings, which the SDK does not export by name, so the lookup compares the
/// stored units.
fn read_int(nbt: &Compound, name: &str) -> i32 {
    let units: Vec<u16> = name.encode_utf16().collect();
    match nbt.iter().find(|(key, _)| key.0 == units) {
        Some((_, Tag::Int(value))) => *value,
        _ => 0,
    }
}

fn write_int(nbt: &mut Compound, name: &str, value: i32) {
    nbt.insert(name.into(), Tag::Int(value));
}

/// The screen's three readouts from the menu's data slots
/// `[energy/32, capacity/32, infusing, infused]`.
fn screen_texts(data: &[i32]) -> (String, String, Option<String>) {
    let energy = data.first().copied().unwrap_or(0) * 32;
    let capacity = data.get(1).copied().unwrap_or(0) * 32;
    let infusing = data.get(2).copied().unwrap_or(0);
    let infused = data.get(3).copied().unwrap_or(0);
    (
        format!("{energy}/{capacity} FE"),
        format!("infused {infused}/{MAX_INFUSE}"),
        (infusing > 0).then(|| format!("infusing {infusing}")),
    )
}

// ---------------------------------------------------------------------------
// The mod
// ---------------------------------------------------------------------------

#[derive(Default)]
struct Mod;

#[mod_api::horizon_mod]
impl Hooks for Mod {
    /// Declare the machine's block entity type, its two slots, its FE buffer and its item Part.
    fn register(&self, r: &mut dyn Registrar, _context: &RegistrationContext) {
        let machine = r.block_key(MACHINE_INFUSER);
        let kind = r
            .block_entity_type(MACHINE_TYPE)
            .blocks(&[MACHINE_INFUSER])
            .build();
        let _ = r.block_entity_part(&kind, MachinePart);
        r.block_container(&machine, container());
        r.block_energy(&machine, buffer());
        let item = r.item_key(MACHINE_INFUSER);
        r.item_part(item, MachineItem);
        let wrench = r.item_key(SMARTWRENCH);
        r.item_part(wrench, SmartWrenchItem);
        let wrench_select = r.item_key(SMARTWRENCH_SELECT);
        r.item_part(wrench_select, SmartWrenchItem);
        let filter = r.item_key(FILTER_MODULE);
        r.item_part(filter, FilterItem);
        let card = r.item_key(CRAFTING_CARD);
        r.item_part(card, CraftingCardItem);
    }

    /// Register `rftoolsbase:infused`, the item component the machine's level travels in,
    /// `rftoolsbase:machine_data`, the component a picked-up machine's saved state travels in,
    /// `rftoolsbase:filter`, the component a captured filter travels in,
    /// `rftoolsbase:crafting_card`, the component a stored recipe travels in, and
    /// `rftoolsbase:wrench_data`, the component a wrench's selected master block travels in.
    /// The content is refused at load when an id is unknown, so all must be pushed here.
    fn component_types(&self, _context: &RegistrationContext, event: &mut ComponentTypesEvent<'_>) {
        event.types.push(COMPONENT_INFUSED.to_owned());
        event.types.push(COMPONENT_MACHINE_DATA.to_owned());
        event.types.push(COMPONENT_FILTER.to_owned());
        event.types.push(COMPONENT_CARD.to_owned());
        event.types.push(COMPONENT_WRENCH_DATA.to_owned());
    }

    /// A right click on a block with a wrench in hand, on both sides before
    /// anything else runs: swallow it (upstream `useOn` SUCCESS) so the
    /// click can never fall through to the air use that toggles the mode.
    /// The broadcast is the only point both sides share — the client
    /// prediction sends its air use on a Pass block result before the
    /// server's `on_item_use_first` answer could retract it (measured in
    /// phase L) — so the client cancels every wrench click, while the
    /// server exempts the two clicks the machine must still hear (rotate,
    /// sneak pickup/activation; [`runtime::wrench_click_swallowed`]). The click
    /// packet still reaches the server either way; its exemption there is
    /// authoritative. Spectators are left alone.
    fn right_click_block(&self, host: HostSide<'_>, event: &mut RightClickBlockEvent<'_>) -> Flow {
        let Some(stack) = event.click.stack else {
            return Flow::Continue;
        };
        let mode = match &host {
            HostSide::Server(server) => WrenchMode::from_item(&stack.item().id(&**server)),
            HostSide::Client(client) => WrenchMode::from_item(&stack.item().id(&**client)),
        };
        let Some(mode) = mode else {
            return Flow::Continue;
        };
        if let HostSide::Server(server) = host
            && !wrench_click_swallowed_by(server, event.click.player, event.click.pos, mode)
        {
            return Flow::Continue;
        }
        *event.cancellation_result = InteractionResult::SuccessServer;
        Flow::Cancel
    }

    /// A card GUI station closing: store its grid's recipe on the card, when
    /// the grid matched one. Other stations (opened by the game on a block)
    /// never fire this hook, and other mod stations are not ours to store.
    fn station_closing(&self, host: &mut dyn ServerHost, event: &mut StationClosingEvent<'_>) {
        if event.menu == CRAFTING_MENU {
            store_card_from_grid(host, event.player, event.inputs);
        }
    }

    /// A click in a menu a mod opened, which moved nothing itself: a click
    /// on the filter view's mode slot toggles the bound module's mode
    /// (upstream `GuiFilterModule.updateSettings` by click route).
    fn menu_clicked(&self, host: &mut dyn ServerHost, event: &mut MenuClickedEvent) {
        filter_menu_clicked(host, event);
    }

    /// The filter view closed (or was replaced): forget its window so a
    /// later click in another menu cannot edit through it.
    fn menu_closed(&self, _host: &mut dyn ServerHost, event: &mut MenuClosedEvent) {
        let mut menus = filter_menus()
            .lock()
            .expect("the filter menu lock is held for one forget");
        if menus
            .get(&event.uuid)
            .is_some_and(|(window, _)| *window == event.window)
        {
            menus.remove(&event.uuid);
        }
    }

    /// `/rftoolsbase info|energy|infused|level|held`: the harness controls.
    fn register_commands(&self, _host: &mut dyn ServerHost, event: &mut RegisterCommandsEvent<'_>) {
        event.commands.extend(commands());
    }

    /// The bodies of those commands, on the already-parsed invocation.
    fn run_mod_command(
        &self,
        host: &mut dyn ServerHost,
        event: &mut RunModCommandEvent<'_>,
    ) -> Flow {
        run_command(host, event)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_container_is_two_slots_on_every_face_with_slot_one_out() {
        let container = container();
        assert_eq!(container.slots, SLOT_COUNT);
        assert_eq!(
            container.faces,
            array::from_fn::<Vec<usize>, 6, _>(|_| vec![SHARD_SLOT, TARGET_SLOT])
        );
        assert_eq!(container.inputs, vec![SHARD_SLOT, TARGET_SLOT]);
        assert_eq!(container.outputs, vec![TARGET_SLOT]);
        assert_eq!(container.menu.as_deref(), Some(MENU));
    }

    #[test]
    fn the_buffer_takes_energy_on_every_face_and_gives_none() {
        let energy = buffer();
        assert_eq!(energy.capacity, CAPACITY);
        assert_eq!(energy.max_insert, MAX_INSERT);
        assert_eq!(energy.max_extract, 0);
        assert_eq!(energy.insert_faces, [true; 6]);
        assert_eq!(energy.extract_faces, [false; 6]);
    }

    #[test]
    fn the_screen_keeps_upstreams_slots_and_panel() {
        let screen = screen();
        assert_eq!([screen.width, screen.height], [180.0, 152.0]);
        assert_eq!(screen.slots, vec![Some([64.0, 24.0]), Some([118.0, 24.0])]);
        assert_eq!([screen.inventory_x, screen.inventory_y], [10.0, 70.0]);
        assert!(!screen.own_labels && !screen.own_background);
    }

    #[test]
    fn the_saved_ints_round_trip_and_an_absent_key_reads_zero() {
        let mut nbt = Compound::new();
        write_int(&mut nbt, KEY_ENERGY, 60_000);
        write_int(&mut nbt, KEY_INFUSED, 255);
        assert_eq!(read_int(&nbt, KEY_ENERGY), 60_000);
        assert_eq!(read_int(&nbt, KEY_INFUSED), 255);
        assert_eq!(read_int(&nbt, KEY_INFUSING), 0);
    }

    #[test]
    fn the_info_line_names_the_machine_and_its_numbers() {
        let line = readout_line(
            [202, 101, 0],
            (299, 0, 255),
            "empty",
            "rftoolsbase:machine_infuser x1 infused 1",
            460,
            Some("5"),
        );
        assert_eq!(
            line,
            "Machine Infuser at [202, 101, 0]: 299/60000 FE, infusing 0/5, block infused 255/256, shard empty, target rftoolsbase:machine_infuser x1 infused 1, t=460 nonce=5"
        );
    }

    #[test]
    fn the_screen_reads_its_data_slots_as_thirty_two_fe_units() {
        let (energy, infused, infusing) = screen_texts(&[1875, 1875, 5, 100]);
        assert_eq!(energy, "60000/60000 FE");
        assert_eq!(infused, "infused 100/256");
        assert_eq!(infusing.as_deref(), Some("infusing 5"));
        let (energy, _, infusing) = screen_texts(&[]);
        assert_eq!(energy, "0/0 FE");
        assert_eq!(infusing, None);
    }

    #[test]
    fn a_pickup_payload_carries_the_type_id_and_no_position() {
        // The saved-state payload a sneak pickup puts on the
        // returned machine item: the BE's own saved ints + Items, tagged with
        // this BE type's id (placement merges only a same-type payload) and
        // with x/y/z stripped (saveCustomOnly).
        let mut saved = Compound::new();
        write_int(&mut saved, KEY_ENERGY, 600);
        write_int(&mut saved, KEY_INFUSED, 100);
        saved.insert("x".into(), Tag::Int(202));
        saved.insert("y".into(), Tag::Int(101));
        saved.insert("z".into(), Tag::Int(0));
        let items = vec![Tag::Compound(Compound::new())];
        let payload = pickup_payload(&saved, items);
        match tag_field(&payload, "id") {
            Some(Tag::String(id)) => assert_eq!(id.to_string_lossy(), MACHINE_INFUSER),
            other => panic!("payload id is not the BE type id: {other:?}"),
        }
        assert!(tag_field(&payload, "x").is_none());
        assert!(tag_field(&payload, "y").is_none());
        assert!(tag_field(&payload, "z").is_none());
        match tag_field(&payload, "Items") {
            Some(Tag::List(entries)) => assert_eq!(entries.len(), 1),
            other => panic!("payload Items is not the one-entry list: {other:?}"),
        }
        let snapshot = payload_snapshot(&payload);
        assert_eq!(
            (snapshot.energy, snapshot.infusing, snapshot.infused),
            (600, 0, 100)
        );
    }

    #[test]
    fn the_five_harness_commands_keep_their_usage_and_levels() {
        let commands = commands();
        assert_eq!(commands.len(), 5);
        assert_eq!(
            commands[0].usage,
            "rftoolsbase info <pos:block_pos> [nonce:word]"
        );
        assert_eq!(commands[0].level, 0);
        assert!(commands[1..].iter().all(|command| command.level == 2));
    }
}
