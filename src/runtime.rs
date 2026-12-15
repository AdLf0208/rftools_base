// Pure RFToolsBase slice-1 arithmetic (standalone crate lib, injected as
// `crate::game::rftoolsbase`). No game access lives here: the Machine Infuser's
// shard cost, its five-tick infusion cycle, and the numbers its menu shows.
//
// Upstream (`MachineInfuserTileEntity.tickServer/startInfusing/finishInfusing`,
// read from RFToolsBase 1.21-6.0.11) holds a 60,000 FE buffer that only takes
// energy (600 FE per insert call), two slots — 0 takes dimensional shards, 1
// takes one infusable machine — and an `infusing` countdown. Starting an
// infusion spends one shard and `600 * (2 - infused/256) / 2` FE, where
// `infused` is the machine block's own level (0..=256); five ticks later the
// machine item in slot 1 gains one infused level, up to 256.

/// `MachineInfuserConfiguration.MAXENERGY`: the FE buffer's size.
pub const CAPACITY: i32 = 60_000;
/// `MachineInfuserConfiguration.RECEIVEPERTICK`: the most one insert moves.
pub const MAX_INSERT: i32 = 600;
/// `MachineInfuserConfiguration.RFPERTICK`: the base FE an infusion costs at
/// infused level 0.
pub const BASE_COST: i32 = 600;
/// `MachineInfuserConfiguration.MAX_INFUSE`: infused levels a machine can take
/// (and the divisor of `getInfusedFactor`).
pub const MAX_INFUSE: i32 = 256;
/// `startInfusing`: the `infusing` countdown one shard sets.
pub const INFUSING_TICKS: i32 = 5;

/// How far from a machine a player without operator rights may still read its contents: the
/// vanilla block-interaction reach (4.5 blocks) plus a block of slack, measured from the
/// player's position to the block's centre. The harness `/rftoolsbase info` command prints item
/// ids, counts and the target's infusion level, so a remote read has to be an operator's.
pub const READ_REACH: f64 = 6.0;

/// Whether a command source may read the machine at `pos`.
///
/// `operator` is the source's permission level being at least 2 (an operator, the console, a
/// command block at that level, or an operator-level function). A player below it may read only
/// a machine within [`READ_REACH`] — the ordinary "you can touch it" rule — and any other
/// non-operator source (a `None` player) reads nothing.
#[must_use]
pub fn may_read(operator: bool, player: Option<[f64; 3]>, pos: [i32; 3]) -> bool {
    if operator {
        return true;
    }
    player.is_some_and(|player| {
        let centre = [
            f64::from(pos[0]) + 0.5,
            f64::from(pos[1]) + 0.5,
            f64::from(pos[2]) + 0.5,
        ];
        let distance_squared: f64 = (0..3)
            .map(|axis| (player[axis] - centre[axis]).powi(2))
            .sum();
        distance_squared <= READ_REACH * READ_REACH
    })
}

/// `startInfusing`'s cost: `(int) (RFPERTICK * (2.0f - infusedFactor) / 2.0f)`
/// with `infusedFactor = infused / MAX_INFUSE`, so 600 FE at level 0, 301 at
/// 255 and 300 at 256. Java's float arithmetic truncates toward zero; the same
/// expression in `f32` keeps every step identical.
#[must_use]
pub fn shard_cost(infused: i32) -> i32 {
    let factor = infused.clamp(0, MAX_INFUSE) as f32 / MAX_INFUSE as f32;
    (BASE_COST as f32 * (2.0 - factor) / 2.0) as i32
}

/// What one server tick of the machine did.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Tick {
    /// An infusion started: the FE and the shard were spent.
    pub started: bool,
    /// The tick took one shard out of slot 0 (`started` implies this).
    pub consumed_shard: bool,
    /// The countdown reached zero: the item in slot 1 gains one level.
    pub finished: bool,
    /// The FE `started` spent (0 otherwise).
    pub cost: i32,
}

/// The machine's saved state, under upstream's keys (`energy`, and the
/// attachment's `infusing`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Machine {
    /// Stored FE (upstream's `GenericEnergyStorage.energy`).
    pub energy: i32,
    /// Infusing ticks left; 0 is idle.
    pub infusing: i32,
}

impl Machine {
    /// An empty machine.
    #[must_use]
    pub fn new() -> Self {
        Self::default()
    }

    /// `MachineInfuserTileEntity.tickServer`, in one tick. `has_shard` is slot
    /// 0 holding a `rftoolsbase:shards` item; `target_infused` is the level of
    /// the infusable machine in slot 1 (`None` when that slot holds nothing it
    /// can infuse, or holds one already at 256); `block_infused` is the
    /// machine block's own level, which sets the cost (`startInfusing` reads
    /// `this.infusable`, not the item's).
    ///
    /// The tick that starts an infusion only sets the countdown (upstream's
    /// `else` branch); the following `INFUSING_TICKS` ticks count it down, and
    /// the last one reports `finished`.
    #[must_use]
    pub fn tick(
        &mut self,
        has_shard: bool,
        target_infused: Option<i32>,
        block_infused: i32,
    ) -> Tick {
        let mut tick = Tick::default();
        if self.infusing > 0 {
            self.infusing -= 1;
            tick.finished = self.infusing == 0;
            return tick;
        }
        let Some(infused) = target_infused else {
            return tick;
        };
        if !has_shard || infused >= MAX_INFUSE {
            return tick;
        }
        let cost = shard_cost(block_infused);
        if self.energy < cost {
            return tick;
        }
        self.energy -= cost;
        self.infusing = INFUSING_TICKS;
        tick.started = true;
        tick.consumed_shard = true;
        tick.cost = cost;
        tick
    }

    /// The menu's data slots: the buffer and its size in 32-FE units (so both
    /// fit a 16-bit value) and the countdown. Upstream draws an energy bar from
    /// the first two; the third is this port's readout.
    #[must_use]
    pub fn data_slots(&self) -> [i32; 3] {
        [self.energy / 32, CAPACITY / 32, self.infusing]
    }
}

/// The placed machine's saved numbers a sneak pickup carries onto the
/// returned item (upstream's `item_energy` + `infuser_data` + `infusable`
/// copies) and reads back when that item is placed again. Each field is
/// clamped to the range the machine validates everywhere else.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct MachineSnapshot {
    /// Stored FE (`energy` int of the saved compound).
    pub energy: i32,
    /// Infusing ticks left (`infusing` int; 0 is idle).
    pub infusing: i32,
    /// The block's own infused level (`infused` int, 0..=256).
    pub infused: i32,
}

impl MachineSnapshot {
    /// A snapshot of `(energy, infusing, infused)`, each clamped to its range.
    #[must_use]
    pub fn new(energy: i32, infusing: i32, infused: i32) -> Self {
        Self {
            energy: energy.clamp(0, CAPACITY),
            infusing: infusing.clamp(0, INFUSING_TICKS),
            infused: infused.clamp(0, MAX_INFUSE),
        }
    }
}

/// The next horizontal facing a quarter turn clockwise (`north -> east ->
/// south -> west -> north`): the turn the Smart Wrench's right-click makes in
/// its normal mode. A vertical or unknown facing has no next turn.
#[must_use]
pub fn next_facing(facing: &str) -> Option<&'static str> {
    match facing {
        "north" => Some("east"),
        "east" => Some("south"),
        "south" => Some("west"),
        "west" => Some("north"),
        _ => None,
    }
}

/// What one click with the Smart Wrench (normal mode) does to the clicked
/// block: right-click rotates it, sneak-right-click picks it up (jar patchouli
/// entry `tools/smartwrench`, lang `message.rftoolsbase.smartwrench.gold`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WrenchAction {
    /// Turn the block one quarter turn.
    Rotate,
    /// Pick the block up (`breakAndRemember`: the item with its saved state
    /// goes to the player, then the block becomes air).
    Pickup,
    /// The wrench has nothing to do with this target.
    NoEffect,
}

/// The wrench's decision for one click: only the machine this port ships is a
/// rotatable/pickup target here; every other block is left alone.
#[must_use]
pub fn wrench_action(sneaking: bool, target_is_machine: bool) -> WrenchAction {
    match (sneaking, target_is_machine) {
        (false, true) => WrenchAction::Rotate,
        (true, true) => WrenchAction::Pickup,
        _ => WrenchAction::NoEffect,
    }
}

/// The normal-mode Smart Wrench item (`VariousModule.SMARTWRENCH`).
pub const SMARTWRENCH_ITEM: &str = "rftoolsbase:smartwrench";
/// The select-mode Smart Wrench item (`VariousModule.SMARTWRENCH_SELECT`): no
/// recipe of its own, reached only by toggling the normal wrench in air.
pub const SMARTWRENCH_SELECT_ITEM: &str = "rftoolsbase:smartwrench_select";

/// One Smart Wrench mode. Upstream carries the mode as item identity — two
/// registered items built with a `SmartWrenchMode` each — never as stack
/// data; the `rftoolsbase:wrench_data` component holds the selected block.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum WrenchMode {
    /// `MODE_WRENCH`: right-click rotates, sneak-right-click picks up.
    #[default]
    Wrench,
    /// `MODE_SELECT`: right-click associates blocks with the selected master.
    Select,
}

impl WrenchMode {
    /// The mode's display name, McJtyLib `SmartWrenchMode.getName()`.
    #[must_use]
    pub const fn name(self) -> &'static str {
        match self {
            Self::Wrench => "wrench",
            Self::Select => "focus",
        }
    }

    /// The item id that carries this mode.
    #[must_use]
    pub const fn item(self) -> &'static str {
        match self {
            Self::Wrench => SMARTWRENCH_ITEM,
            Self::Select => SMARTWRENCH_SELECT_ITEM,
        }
    }

    /// The other mode.
    #[must_use]
    pub const fn other(self) -> Self {
        match self {
            Self::Wrench => Self::Select,
            Self::Select => Self::Wrench,
        }
    }

    /// The line `SmartWrenchItem.use` tells the player after a toggle.
    #[must_use]
    pub fn announce(self) -> String {
        format!("Smart wrench is now in {} mode.", self.name())
    }

    /// The mode an item id carries, or `None` for an item that is no wrench.
    #[must_use]
    pub fn from_item(item: &str) -> Option<Self> {
        match item {
            SMARTWRENCH_ITEM => Some(Self::Wrench),
            SMARTWRENCH_SELECT_ITEM => Some(Self::Select),
            _ => None,
        }
    }
}

/// The air-use toggle (`SmartWrenchItem.use`): the mode the held wrench
/// becomes and the item id of that mode's stack, or `None` when the held
/// item is none of the wrench's two.
#[must_use]
pub fn wrench_toggle(item: &str) -> Option<(WrenchMode, &'static str)> {
    let next = WrenchMode::from_item(item)?.other();
    Some((next, next.item()))
}

/// Whether a block click made with a wrench in hand is swallowed (the
/// upstream `useOn` SUCCESS that keeps a block click from ever becoming the
/// air use that toggles the mode). The two clicks that must still reach the
/// machine are exempt: a plain normal-mode click (rotate) and a sneak click
/// in either mode (normal mode: the pickup itself; select mode: falls
/// through to the block's own activation, its associate action still being
/// the `blocked(no-smartwrench-selector-block)` gap).
#[must_use]
pub const fn wrench_click_swallowed(
    mode: WrenchMode,
    sneaking: bool,
    target_is_machine: bool,
) -> bool {
    !(target_is_machine && (sneaking || matches!(mode, WrenchMode::Wrench)))
}

/// Whether one wrench click picks the target up (McJtyLib `BaseBlock`
/// `testWrenchUsage` + `useWithoutItem`): only a sneak click in normal mode
/// on a BaseBlock reaches `wrenchSneak`/`breakAndRemember`. Select mode with
/// shift held is `SNEAK_SELECT` (associate the selected master), a plain
/// click rotates, and any other target is swallowed untouched.
#[must_use]
pub fn pickup_applies(mode: WrenchMode, sneaking: bool, target_is_machine: bool) -> bool {
    matches!(mode, WrenchMode::Wrench)
        && matches!(
            wrench_action(sneaking, target_is_machine),
            WrenchAction::Pickup
        )
}

/// The Filter Module's display menu: three rows of nine, the chest-menu shape
/// the read view opens with.
pub const FILTER_MENU_ROWS: u8 = 3;
/// The display slots in that menu.
pub const FILTER_MENU_SLOTS: usize = 27;
/// The display slot whose click toggles the mode in the read view: the
/// menu's last slot, empty in every captured view, so no entry display or
/// asserted slot changes (upstream's Black/White image choice has no
/// labelled-button equivalent in a native menu; see the gate log).
pub const FILTER_MODE_SLOT: usize = FILTER_MENU_SLOTS - 1;
/// The display slot whose click toggles the damage flag in the read view:
/// the second-to-last slot, beside the mode slot and empty in every
/// captured view (upstream's damage image choice has no labelled-button
/// equivalent in a native menu; see the gate log). A filter with 26+
/// entries renders an entry there and its remove click is shadowed by
/// the toggle, the same cap class as the mode slot at 27 entries.
pub const FILTER_DAMAGE_SLOT: usize = FILTER_MENU_SLOTS - 2;
/// The display slot whose click toggles the components flag in the read
/// view: the third-to-last slot, beside damage (upstream's components
/// image choice has no labelled-button equivalent in a native menu;
/// see the gate log). A filter with 25+ entries renders an entry there
/// and its remove click is shadowed by the toggle, the same cap class
/// as the damage slot at 26 entries.
pub const FILTER_COMPONENTS_SLOT: usize = FILTER_MENU_SLOTS - 3;
/// The display slot whose click toggles the mod flag in the read view:
/// the fourth-to-last slot, beside components (upstream's mod image
/// choice has no labelled-button equivalent in a native menu; see the
/// gate log). A filter with 24+ entries renders an entry there and
/// its remove click is shadowed by the toggle, the same cap class as
/// the components slot at 25 entries.
pub const FILTER_MOD_SLOT: usize = FILTER_MENU_SLOTS - 4;

/// How a captured filter set is read by the machines that consume it (jar
/// patchouli `tools/filtermodule`: whitelist or blacklist, optionally with
/// tag/NBT/damage matching — matching is not part of this slice).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum FilterMode {
    /// Only the entered items pass (the jar's capture default).
    #[default]
    Whitelist,
    /// The entered items are refused.
    Blacklist,
}

impl FilterMode {
    /// The mode's display name, as the jar lang `message.rftoolsbase.filter_module.info`
    /// (`Mode: `) prefixes it.
    #[must_use]
    pub const fn name(self) -> &'static str {
        match self {
            Self::Whitelist => "Whitelist",
            Self::Blacklist => "Blacklist",
        }
    }

    /// The mode a stored name reads back; an unknown name is the whitelist
    /// default, never a blacklist a player did not choose.
    #[must_use]
    pub fn from_name(name: &str) -> Self {
        match name {
            "Blacklist" => Self::Blacklist,
            _ => Self::Whitelist,
        }
    }
}

/// What a Filter Module click lands on (jar patchouli `tools/filtermodule`):
/// an inventory block whose contents can be captured, any other block, or
/// air (no clicked block at all).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilterTarget {
    /// An inventory the module reads contents from (the chest phase M reads).
    Chest,
    /// A barrel inventory, captured exactly like the chest.
    Barrel,
    /// A shulker box inventory (plain or any colour), captured exactly
    /// like the chest.
    Shulker,
    /// A hopper inventory, captured exactly like the chest.
    Hopper,
    /// A dispenser inventory, captured exactly like the chest.
    Dispenser,
    /// Any other clicked block: upstream adds that block itself.
    Block,
    /// No block under the click: nothing can be captured or added.
    Air,
}

/// The target one clicked block id names: the capture inventories this
/// port lands (chest, barrel, the shulker box family, hopper,
/// dispenser), any other block, or air. Other inventory blocks stay
/// `Block` until their own gate lands them.
#[must_use]
pub fn filter_target(block_id: &str) -> FilterTarget {
    match block_id {
        "minecraft:chest" => FilterTarget::Chest,
        "minecraft:barrel" => FilterTarget::Barrel,
        "minecraft:shulker_box" => FilterTarget::Shulker,
        "minecraft:hopper" => FilterTarget::Hopper,
        "minecraft:dispenser" => FilterTarget::Dispenser,
        "minecraft:air" => FilterTarget::Air,
        _ if block_id.ends_with("_shulker_box") => FilterTarget::Shulker,
        _ => FilterTarget::Block,
    }
}

/// What one click with the Filter Module does before the block's own use
/// (jar patchouli `tools/filtermodule` + lang `.gold`): a sneak click on an
/// inventory captures its contents, a sneak click on a block adds that
/// block, and every other click falls through (a plain click opens the
/// read view through the item's use).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilterAction {
    /// Capture the clicked inventory's contents into the held module.
    Capture,
    /// Add the clicked block as one entry of the held module.
    AddBlock,
    /// The module has nothing to do with this click.
    NoEffect,
}

/// The module's decision for one click: sneak held on the chest captures,
/// sneak held on any other block adds it, and air or a plain click (held
/// or not) does neither.
#[must_use]
pub const fn filter_action(sneaking: bool, target: FilterTarget) -> FilterAction {
    match (sneaking, target) {
        (
            true,
            FilterTarget::Chest
            | FilterTarget::Barrel
            | FilterTarget::Shulker
            | FilterTarget::Hopper
            | FilterTarget::Dispenser,
        ) => FilterAction::Capture,
        (true, FilterTarget::Block) => FilterAction::AddBlock,
        _ => FilterAction::NoEffect,
    }
}

/// One captured filter entry: an item id and how many of it the source
/// inventory held in total.
pub type FilterEntry = (String, u32);

/// Capture an inventory's slots into filter entries: distinct item ids in
/// first-seen order with their counts merged, empty/air/zero slots skipped,
/// capped at [`FILTER_MENU_SLOTS`] distinct entries (the display size).
#[must_use]
pub fn capture_filter(slots: &[Option<(&str, u32)>]) -> Vec<FilterEntry> {
    let mut entries: Vec<FilterEntry> = Vec::new();
    for slot in slots {
        let Some((id, count)) = slot else { continue };
        if id.is_empty() || *id == "minecraft:air" || *count == 0 {
            continue;
        }
        if let Some((_, total)) = entries.iter_mut().find(|(seen, _)| seen == id) {
            *total += *count;
        } else if entries.len() < FILTER_MENU_SLOTS {
            entries.push(((*id).to_owned(), *count));
        }
    }
    entries
}

/// Add one clicked block to a filter (jar patchouli `tools/filtermodule`):
/// the block enters at count 1, merged like a capture — the same id already
/// present gains one instead of a second slot — capped at
/// [`FILTER_MENU_SLOTS`] distinct entries, with the mode and every existing
/// entry preserved. Air and the empty id add nothing.
#[must_use]
pub fn add_filter_entry(data: &FilterData, block_id: &str) -> FilterData {
    if block_id.is_empty() || block_id == "minecraft:air" {
        return data.clone();
    }
    let mut merged = data.clone();
    if let Some((_, total)) = merged.entries.iter_mut().find(|(seen, _)| seen == block_id) {
        *total += 1;
    } else if merged.entries.len() < FILTER_MENU_SLOTS {
        merged.entries.push((block_id.to_owned(), 1));
    }
    merged
}

/// Flip a filter's mode (upstream `GuiFilterModule.updateSettings`:
/// whitelist becomes blacklist and back, entries untouched). An empty
/// filter has no mode worth storing — a capture always writes the
/// whitelist default — so it toggles to `None` and the click writes
/// nothing.
#[must_use]
pub fn toggle_filter_mode(data: &FilterData) -> Option<FilterData> {
    if data.entries.is_empty() {
        return None;
    }
    let mut toggled = data.clone();
    toggled.mode = match data.mode {
        FilterMode::Whitelist => FilterMode::Blacklist,
        FilterMode::Blacklist => FilterMode::Whitelist,
    };
    Some(toggled)
}

/// Flip the damage flag (upstream `GuiFilterModule.updateSettings` with
/// the damage choice: `true` makes damage value must-match, `false`
/// ignores it; entries and mode untouched). An empty filter has no
/// entries to match on, so it toggles to `None` and writes nothing,
/// like the mode toggle.
#[must_use]
pub fn toggle_damage_ignore(data: &FilterData) -> Option<FilterData> {
    if data.entries.is_empty() {
        return None;
    }
    let mut toggled = data.clone();
    toggled.damage = !toggled.damage;
    Some(toggled)
}

/// Flip the components flag (upstream `GuiFilterModule.updateSettings`
/// with the components choice: `true` makes components value
/// must-match, `false` ignores them; entries, mode and the damage flag
/// untouched). An empty filter has no entries to match on, so it
/// toggles to `None` and writes nothing, like the other toggles.
#[must_use]
pub fn toggle_components_match(data: &FilterData) -> Option<FilterData> {
    if data.entries.is_empty() {
        return None;
    }
    let mut toggled = data.clone();
    toggled.components = !toggled.components;
    Some(toggled)
}

/// Flip the mod flag (upstream `GuiFilterModule.updateSettings` with
/// the mod choice: `true` makes only the mod must-match, `false` does
/// not match on mod; entries, mode and the other flags untouched). An
/// empty filter has no entries to match on, so it toggles to `None`
/// and writes nothing, like the other toggles.
#[must_use]
pub fn toggle_mod_match(data: &FilterData) -> Option<FilterData> {
    if data.entries.is_empty() {
        return None;
    }
    let mut toggled = data.clone();
    toggled.mod_match = !toggled.mod_match;
    Some(toggled)
}

/// Remove the entry at a display-slot index (upstream
/// `GuiFilterModule.removeSelection`: the selected entry leaves the held
/// stack's data, mode and every other entry untouched). An index past the
/// last entry — a click on an empty display slot, a second click where an
/// entry just was, any click on a fresh module — removes nothing and
/// returns `None`, so the click writes nothing.
#[must_use]
pub fn remove_filter_entry(data: &FilterData, index: usize) -> Option<FilterData> {
    if index >= data.entries.len() {
        return None;
    }
    let mut edited = data.clone();
    edited.entries.remove(index);
    Some(edited)
}

/// Add a clicked player-inventory stack to a filter (upstream
/// `GuiFilterModule.slotClicked`: a filled slot clicked in the GUI
/// enters the held module's data, the player stack itself unconsumed;
/// this port merges the clicked count like a capture instead of
/// upstream's count-1 copy — see the gate log). An empty slot — no id,
/// air, or a zero count — and a new id on a full filter add nothing and
/// return `None`, so the click writes nothing.
#[must_use]
pub fn add_filter_stack(data: &FilterData, id: &str, count: u32) -> Option<FilterData> {
    if id.is_empty() || id == "minecraft:air" || count == 0 {
        return None;
    }
    let mut merged = data.clone();
    if let Some((_, total)) = merged.entries.iter_mut().find(|(seen, _)| seen == id) {
        *total += count;
    } else if merged.entries.len() < FILTER_MENU_SLOTS {
        merged.entries.push((id.to_owned(), count));
    } else {
        return None;
    }
    Some(merged)
}

/// Add a sneaked click's tags to a filter (upstream
/// `GuiFilterModule.slotClicked` sneak branch: every tag of the clicked
/// item enters the data, set semantics — a tag already present changes
/// nothing). This port stores each tag as a `#id` entry at count 1 in
/// the same items list (see the gate log). Nothing new to add — no
/// tags, only duplicates, or a full filter — returns `None`.
#[must_use]
pub fn add_filter_tags(data: &FilterData, tags: &[String]) -> Option<FilterData> {
    let mut merged = data.clone();
    let mut added = false;
    for tag in tags {
        if tag.is_empty() {
            continue;
        }
        let entry_id = format!("#{tag}");
        if merged.entries.iter().any(|(id, _)| *id == entry_id) {
            continue;
        }
        if merged.entries.len() >= FILTER_MENU_SLOTS {
            continue;
        }
        merged.entries.push((entry_id, 1));
        added = true;
    }
    added.then_some(merged)
}

/// Expand one entry to its item's tags (upstream
/// `GuiFilterModule.expandToTags`: the selected stack entry is
/// replaced by the item's tags, appended deduped; a stack in no tag
/// keeps its entry — upstream returns before removing — and a tag
/// entry cannot expand). Mode and every flag are preserved; an
/// out-of-range index (empty display slot, fresh module) returns
/// `None`.
#[must_use]
pub fn expand_filter_entry(data: &FilterData, index: usize, tags: &[String]) -> Option<FilterData> {
    let (entry_id, _) = data.entries.get(index)?;
    if entry_id.starts_with('#') {
        return None;
    }
    if tags.iter().all(|tag| tag.is_empty()) {
        return None;
    }
    let fresh_tags: Vec<String> = tags
        .iter()
        .filter(|tag| {
            !tag.is_empty() && !data.entries.iter().any(|(id, _)| *id == format!("#{tag}"))
        })
        .cloned()
        .collect();
    let mut expanded = data.clone();
    expanded.entries.remove(index);
    for tag in fresh_tags {
        let entry_id = format!("#{tag}");
        if expanded.entries.len() >= FILTER_MENU_SLOTS
            || expanded.entries.iter().any(|(id, _)| *id == entry_id)
        {
            continue;
        }
        expanded.entries.push((entry_id, 1));
    }
    Some(expanded)
}

/// What a Filter Module item carries: its mode and its captured entries
/// (jar `FilterModuleData`, reduced to the id set this slice captures).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct FilterData {
    /// Whitelist or blacklist.
    pub mode: FilterMode,
    /// The captured entries, first-seen order.
    pub entries: Vec<FilterEntry>,
    /// Damage must match (`true`) or is ignored (`false`, the default;
    /// upstream `FilterModuleData.damage`).
    pub damage: bool,
    /// Components must match (`true`) or are ignored (`false`, the
    /// default; upstream `FilterModuleData.components`).
    pub components: bool,
    /// Only the mod must match (`true`) or the mod is not matched on
    /// (`false`, the default; upstream `FilterModuleData.mod`).
    pub mod_match: bool,
}

impl FilterData {
    /// A module in `mode` holding `entries`, damage ignored.
    #[must_use]
    pub fn new(mode: FilterMode, entries: Vec<FilterEntry>) -> Self {
        Self {
            mode,
            entries,
            damage: false,
            components: false,
            mod_match: false,
        }
    }

    /// The read view's title: the jar's `Mode: ` line with the entry count.
    #[must_use]
    pub fn title(&self) -> String {
        let noun = if self.entries.len() == 1 {
            "entry"
        } else {
            "entries"
        };
        format!(
            "Mode: {} ({} {})",
            self.mode.name(),
            self.entries.len(),
            noun
        )
    }

    /// The line the capture tells the player, with every merged count.
    #[must_use]
    pub fn capture_line(&self) -> String {
        if self.entries.is_empty() {
            return format!("Filter captured Mode: {}: nothing", self.mode.name());
        }
        let list = self
            .entries
            .iter()
            .map(|(id, count)| format!("{id} x{count}"))
            .collect::<Vec<_>>()
            .join(", ");
        format!("Filter captured Mode: {}: {list}", self.mode.name())
    }
}

/// The Crafting Card GUI grid: the vanilla 3x3 crafting cells its station
/// shows (jar patchouli `tools/craftingcard`: regular 3x3 recipes).
pub const CARD_GRID_CELLS: usize = 9;

/// What a Crafting Card carries (jar `CraftingCardData`, reduced to the
/// recipe this slice stores): the recipe id, its result and the ingredient
/// grid row by row (`""` is an empty cell).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct CraftingCardData {
    /// The stored recipe's id (`rftoolsbase:machine_frame` in the proof).
    pub recipe: String,
    /// The stored recipe's result item id.
    pub result: String,
    /// The stored recipe's result count.
    pub result_count: u32,
    /// The nine grid cells' item ids, row by row; `""` where the cell is empty.
    pub grid: Vec<String>,
}

impl CraftingCardData {
    /// A card holding `recipe`'s `result` x`result_count` over `grid` (padded
    /// or trimmed to the nine cells).
    #[must_use]
    pub fn new(
        recipe: impl Into<String>,
        result: impl Into<String>,
        result_count: u32,
        grid: Vec<String>,
    ) -> Self {
        let mut grid = grid;
        grid.resize(CARD_GRID_CELLS, String::new());
        grid.truncate(CARD_GRID_CELLS);
        Self {
            recipe: recipe.into(),
            result: result.into(),
            result_count,
            grid,
        }
    }

    /// Whether the card holds no recipe yet (a freshly crafted card).
    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.result.is_empty()
    }

    /// The read-back name, jar lang `message.rftoolsbase.crafting_card.info`
    /// (`Item: `) over the stored result; a fresh card is the item's name.
    #[must_use]
    pub fn title(&self) -> String {
        if self.is_empty() {
            "Crafting Card".to_owned()
        } else {
            format!("Item: {}", self.result)
        }
    }

    /// The line closing the card GUI tells the player after a store.
    #[must_use]
    pub fn store_line(&self) -> String {
        format!(
            "Crafting card stored {} x{} (recipe {})",
            self.title(),
            self.result_count,
            self.recipe
        )
    }
}

/// The card's store decision for one closed GUI grid: `grid` is the nine
/// cells' item ids (`None` empty) and `matched` the recipe the game matched
/// the grid against, as `(recipe id, result id, result count)`. A grid with
/// no match — stone cells crafting nothing — and an empty grid store
/// nothing; upstream also saves invalid grids, which this slice records as
/// a gap rather than faking.
#[must_use]
pub fn card_store(
    grid: &[Option<&str>],
    matched: Option<(&str, &str, u32)>,
) -> Option<CraftingCardData> {
    let cells: Vec<String> = grid
        .iter()
        .take(CARD_GRID_CELLS)
        .map(|cell| cell.unwrap_or("").to_owned())
        .collect();
    if cells.iter().all(|cell| cell.is_empty()) {
        return None;
    }
    let (recipe, result, result_count) = matched?;
    if result.is_empty() {
        return None;
    }
    Some(CraftingCardData::new(recipe, result, result_count, cells))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_uninfused_machine_pays_the_base_600_fe() {
        assert_eq!(shard_cost(0), 600);
    }

    #[test]
    fn the_cost_falls_by_about_one_fe_per_two_levels() {
        // (int)(600 * (2 - 1/256) / 2) = (int)598.828 = 598
        assert_eq!(shard_cost(1), 598);
        assert_eq!(shard_cost(100), 482);
        assert_eq!(shard_cost(255), 301);
        assert_eq!(shard_cost(256), 300);
    }

    #[test]
    fn a_level_outside_the_range_is_clamped() {
        assert_eq!(shard_cost(-5), 600);
        assert_eq!(shard_cost(9999), 300);
    }

    #[test]
    fn a_tick_without_a_shard_does_nothing() {
        let mut machine = Machine {
            energy: 60_000,
            infusing: 0,
        };
        assert_eq!(machine.tick(false, Some(0), 0), Tick::default());
        assert_eq!(machine.energy, 60_000);
        assert_eq!(machine.infusing, 0);
    }

    #[test]
    fn a_tick_without_an_infusable_target_does_nothing() {
        let mut machine = Machine {
            energy: 60_000,
            infusing: 0,
        };
        assert_eq!(machine.tick(true, None, 0), Tick::default());
        assert_eq!(machine.energy, 60_000);
    }

    #[test]
    fn less_fe_than_the_cost_does_not_start() {
        let mut machine = Machine {
            energy: 599,
            infusing: 0,
        };
        assert_eq!(machine.tick(true, Some(0), 0), Tick::default());
        assert_eq!(machine.energy, 599);
        assert_eq!(machine.infusing, 0);
    }

    #[test]
    fn exactly_the_cost_starts_and_spends_one_shard() {
        let mut machine = Machine {
            energy: 600,
            infusing: 0,
        };
        let tick = machine.tick(true, Some(0), 0);
        assert!(tick.started);
        assert!(tick.consumed_shard);
        assert!(!tick.finished);
        assert_eq!(tick.cost, 600);
        assert_eq!(machine.energy, 0);
        assert_eq!(machine.infusing, INFUSING_TICKS);
    }

    #[test]
    fn a_started_infusion_finishes_five_ticks_later() {
        let mut machine = Machine {
            energy: 600,
            infusing: 0,
        };
        let _ = machine.tick(true, Some(0), 0);
        for remaining in (1..=4).rev() {
            let tick = machine.tick(true, Some(0), 0);
            assert!(!tick.finished);
            assert_eq!(machine.infusing, remaining);
        }
        let tick = machine.tick(true, Some(0), 0);
        assert!(tick.finished);
        assert_eq!(machine.infusing, 0);
        assert_eq!(machine.energy, 0, "a countdown spends no more FE");
    }

    #[test]
    fn a_countdown_does_not_start_a_second_infusion() {
        let mut machine = Machine {
            energy: 60_000,
            infusing: 0,
        };
        let _ = machine.tick(true, Some(0), 0);
        let tick = machine.tick(true, Some(0), 0);
        assert!(!tick.started);
        assert!(!tick.consumed_shard);
        assert_eq!(machine.energy, 59_400);
    }

    #[test]
    fn a_machine_at_the_maximum_takes_no_more_shards() {
        let mut machine = Machine {
            energy: 60_000,
            infusing: 0,
        };
        assert_eq!(machine.tick(true, Some(MAX_INFUSE), 0), Tick::default());
        assert_eq!(machine.energy, 60_000);
    }

    #[test]
    fn a_level_255_block_costs_301_fe() {
        let mut machine = Machine {
            energy: 600,
            infusing: 0,
        };
        let tick = machine.tick(true, Some(0), 255);
        assert!(tick.started);
        assert_eq!(tick.cost, 301);
        assert_eq!(machine.energy, 299);
    }

    #[test]
    fn the_cost_comes_from_the_block_not_the_item() {
        // `startInfusing` reads the block's own `infusable`; the item's level
        // only decides whether it can still be raised.
        let mut machine = Machine {
            energy: 600,
            infusing: 0,
        };
        let tick = machine.tick(true, Some(255), 0);
        assert!(tick.started);
        assert_eq!(tick.cost, 600);
        assert_eq!(machine.energy, 0);
    }

    #[test]
    fn the_menu_slots_are_thirty_two_fe_units_and_the_countdown() {
        let machine = Machine {
            energy: 60_000,
            infusing: 5,
        };
        assert_eq!(machine.data_slots(), [1875, 1875, 5]);
        assert_eq!(Machine::new().data_slots(), [0, 1875, 0]);
    }

    #[test]
    fn a_finished_tick_leaves_the_level_to_the_caller() {
        // The runtime never changes the item; it only says the level is due, so
        // a removed item or one at 256 cannot be raised here.
        let mut machine = Machine {
            energy: 0,
            infusing: 1,
        };
        assert!(machine.tick(false, None, 0).finished);
        assert_eq!(machine.energy, 0);
    }

    #[test]
    fn only_an_operator_or_a_nearby_player_reads_a_machine() {
        let pos = [10, 64, 10];
        // An operator reads it from anywhere.
        assert!(may_read(true, Some([500.0, 64.0, 500.0]), pos));
        // A player reads it from normal interaction range...
        assert!(may_read(false, Some([13.0, 64.5, 10.5]), pos));
        assert!(may_read(false, Some([10.5, 64.5, 10.5]), pos));
        // ...but not from across the level.
        assert!(!may_read(false, Some([10.5, 64.5, 16.6]), pos));
        assert!(!may_read(false, Some([-200.0, 64.5, 10.5]), pos));
        // A non-player source without the operator permission (a function, a
        // command block below level 2) never reads machine contents remotely.
        assert!(!may_read(false, None, pos));
        // Exactly at the reach boundary is still reach.
        assert!(may_read(false, Some([10.5 + READ_REACH, 64.5, 10.5]), pos));
    }

    #[test]
    fn a_wrench_turns_a_horizontal_facing_through_the_full_cycle() {
        assert_eq!(next_facing("north"), Some("east"));
        assert_eq!(next_facing("east"), Some("south"));
        assert_eq!(next_facing("south"), Some("west"));
        assert_eq!(next_facing("west"), Some("north"));
    }

    #[test]
    fn a_vertical_or_unknown_facing_has_no_next_turn() {
        assert_eq!(next_facing("up"), None);
        assert_eq!(next_facing("down"), None);
        assert_eq!(next_facing(""), None);
        assert_eq!(next_facing("NORTH"), None);
    }

    #[test]
    fn a_plain_right_click_rotates_and_a_sneak_right_click_picks_up() {
        // The Smart Wrench in its normal mode (patchouli entry `tools/smartwrench`):
        // right-click rotates, sneak-right-click picks the block up.
        assert_eq!(wrench_action(false, true), WrenchAction::Rotate);
        assert_eq!(wrench_action(true, true), WrenchAction::Pickup);
    }

    #[test]
    fn a_wrench_on_anything_else_does_nothing() {
        assert_eq!(wrench_action(false, false), WrenchAction::NoEffect);
        assert_eq!(wrench_action(true, false), WrenchAction::NoEffect);
    }

    #[test]
    fn an_air_use_toggles_the_wrench_between_its_two_items() {
        // `SmartWrenchItem.use` (jar): a plain air use swaps the held stack
        // to the other mode's item, normal -> select -> normal.
        assert_eq!(
            wrench_toggle(SMARTWRENCH_ITEM),
            Some((WrenchMode::Select, SMARTWRENCH_SELECT_ITEM))
        );
        assert_eq!(
            wrench_toggle(SMARTWRENCH_SELECT_ITEM),
            Some((WrenchMode::Wrench, SMARTWRENCH_ITEM))
        );
        assert_eq!(
            WrenchMode::from_item(SMARTWRENCH_ITEM),
            Some(WrenchMode::Wrench)
        );
        assert_eq!(
            WrenchMode::from_item(SMARTWRENCH_SELECT_ITEM),
            Some(WrenchMode::Select)
        );
        assert_eq!(SMARTWRENCH_ITEM, "rftoolsbase:smartwrench");
        assert_eq!(SMARTWRENCH_SELECT_ITEM, "rftoolsbase:smartwrench_select");
    }

    #[test]
    fn the_mode_names_are_the_jars_wrench_and_focus() {
        // McJtyLib `SmartWrenchMode.getName()`; the announcement `use` tells
        // the player is "Smart wrench is now in <name> mode." verbatim.
        assert_eq!(WrenchMode::Wrench.name(), "wrench");
        assert_eq!(WrenchMode::Select.name(), "focus");
        assert_eq!(
            WrenchMode::Select.announce(),
            "Smart wrench is now in focus mode."
        );
        assert_eq!(
            WrenchMode::Wrench.announce(),
            "Smart wrench is now in wrench mode."
        );
    }

    #[test]
    fn a_block_click_is_swallowed_except_rotate_and_activation() {
        // Only an air use toggles the mode, so a block click with a wrench in
        // hand is swallowed — except the two clicks the machine must still
        // hear: a plain normal-mode click (rotate) and a sneak click on it
        // (normal mode: pickup; select mode: activation fallthrough).
        assert!(!wrench_click_swallowed(WrenchMode::Wrench, false, true));
        assert!(!wrench_click_swallowed(WrenchMode::Wrench, true, true));
        assert!(!wrench_click_swallowed(WrenchMode::Select, true, true));
        assert!(wrench_click_swallowed(WrenchMode::Wrench, false, false));
        assert!(wrench_click_swallowed(WrenchMode::Wrench, true, false));
        assert!(wrench_click_swallowed(WrenchMode::Select, false, true));
        assert!(wrench_click_swallowed(WrenchMode::Select, false, false));
        assert!(wrench_click_swallowed(WrenchMode::Select, true, false));
    }

    #[test]
    fn a_non_wrench_item_has_no_mode_to_toggle() {
        assert_eq!(wrench_toggle("minecraft:stone"), None);
        assert_eq!(wrench_toggle("rftoolsbase:filter_module"), None);
        assert_eq!(wrench_toggle(""), None);
        assert_eq!(
            WrenchMode::from_item("rftoolsbase:smartwrench_select"),
            Some(WrenchMode::Select)
        );
        assert_eq!(WrenchMode::from_item("minecraft:stick"), None);
    }

    #[test]
    fn a_sneak_click_on_a_chest_captures_and_other_clicks_do_not() {
        // Jar patchouli `tools/filtermodule`: sneak right-click on an inventory
        // adds its contents to the filter; a plain click is the GUI open.
        assert_eq!(
            filter_action(true, FilterTarget::Chest),
            FilterAction::Capture
        );
        assert_eq!(
            filter_action(false, FilterTarget::Chest),
            FilterAction::NoEffect
        );
        assert_eq!(
            filter_action(false, FilterTarget::Block),
            FilterAction::NoEffect
        );
        assert_eq!(
            filter_action(false, FilterTarget::Air),
            FilterAction::NoEffect
        );
    }

    #[test]
    fn a_barrel_is_a_capture_target_like_the_chest() {
        // Upstream FilterModuleItem.useOn: any inventory block entity
        // captures; this slice lands the barrel beside the chest.
        // Other blocks still add as one entry, air does nothing, and
        // only a sneak click captures.
        assert_eq!(filter_target("minecraft:chest"), FilterTarget::Chest);
        assert_eq!(filter_target("minecraft:barrel"), FilterTarget::Barrel);
        assert_eq!(filter_target("minecraft:stone"), FilterTarget::Block);
        assert_eq!(
            filter_target("rftoolsbase:machine_infuser"),
            FilterTarget::Block
        );
        assert_eq!(filter_target("minecraft:air"), FilterTarget::Air);
        assert_eq!(
            filter_action(true, FilterTarget::Barrel),
            FilterAction::Capture
        );
        assert_eq!(
            filter_action(false, FilterTarget::Barrel),
            FilterAction::NoEffect
        );
    }

    #[test]
    fn a_shulker_box_family_is_a_capture_target() {
        // Upstream FilterModuleItem.useOn: any inventory block entity
        // captures, shulker boxes included in every colour. The plain
        // id and all sixteen colour ids route Capture; lookalikes do
        // not, and only a sneak click captures.
        assert_eq!(
            filter_target("minecraft:shulker_box"),
            FilterTarget::Shulker
        );
        assert_eq!(
            filter_target("minecraft:red_shulker_box"),
            FilterTarget::Shulker
        );
        assert_eq!(
            filter_target("minecraft:light_blue_shulker_box"),
            FilterTarget::Shulker
        );
        assert_eq!(
            filter_target("minecraft:black_shulker_box"),
            FilterTarget::Shulker
        );
        assert_eq!(
            filter_target("minecraft:shulker_shell"),
            FilterTarget::Block
        );
        assert_eq!(
            filter_action(true, FilterTarget::Shulker),
            FilterAction::Capture
        );
        assert_eq!(
            filter_action(false, FilterTarget::Shulker),
            FilterAction::NoEffect
        );
    }

    #[test]
    fn a_hopper_is_a_capture_target() {
        // Upstream FilterModuleItem.useOn: any inventory block entity
        // captures, the hopper included. Only the block id routes
        // Capture; lookalikes (the minecart entity's item id) do not,
        // and only a sneak click captures.
        assert_eq!(filter_target("minecraft:hopper"), FilterTarget::Hopper);
        assert_eq!(
            filter_target("minecraft:hopper_minecart"),
            FilterTarget::Block
        );
        assert_eq!(
            filter_action(true, FilterTarget::Hopper),
            FilterAction::Capture
        );
        assert_eq!(
            filter_action(false, FilterTarget::Hopper),
            FilterAction::NoEffect
        );
    }

    #[test]
    fn a_dispenser_is_a_capture_target() {
        // Upstream FilterModuleItem.useOn: any inventory block entity
        // captures, the nine-slot dispenser included. The dropper
        // stays a gated row this slice (still AddBlock), and only a
        // sneak click captures.
        assert_eq!(
            filter_target("minecraft:dispenser"),
            FilterTarget::Dispenser
        );
        assert_eq!(filter_target("minecraft:dropper"), FilterTarget::Block);
        assert_eq!(
            filter_action(true, FilterTarget::Dispenser),
            FilterAction::Capture
        );
        assert_eq!(
            filter_action(false, FilterTarget::Dispenser),
            FilterAction::NoEffect
        );
    }

    #[test]
    fn a_sneak_click_on_a_block_adds_it_and_air_does_not() {
        // Jar patchouli `tools/filtermodule` + lang `.gold`: sneak right-click
        // on a block in the world adds that block to the filter; a sneak
        // click on air (no block) adds nothing.
        assert_eq!(
            filter_action(true, FilterTarget::Block),
            FilterAction::AddBlock
        );
        assert_eq!(
            filter_action(true, FilterTarget::Air),
            FilterAction::NoEffect
        );
    }

    #[test]
    fn adding_a_block_merges_one_entry_into_the_captured_set() {
        // The block enters at count 1 after the captured entries, and the
        // module's mode is preserved (an entry is not a fresh capture).
        let captured = FilterData::new(
            FilterMode::Blacklist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        let merged = add_filter_entry(&captured, "rftoolsbase:machine_infuser");
        assert_eq!(merged.mode, FilterMode::Blacklist);
        assert_eq!(
            merged.entries,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
                ("rftoolsbase:machine_infuser".to_owned(), 1),
            ]
        );
        assert_eq!(merged.title(), "Mode: Blacklist (3 entries)");
        assert_eq!(
            merged.capture_line(),
            "Filter captured Mode: Blacklist: minecraft:diamond x5, minecraft:emerald x5, rftoolsbase:machine_infuser x1"
        );
    }

    #[test]
    fn adding_the_same_block_again_merges_its_count() {
        // The capture merge rule applied to entries: a repeated block adds
        // one to its existing count instead of taking a second slot.
        let once = add_filter_entry(&FilterData::default(), "minecraft:stone");
        assert_eq!(once.entries, vec![("minecraft:stone".to_owned(), 1)]);
        let twice = add_filter_entry(&once, "minecraft:stone");
        assert_eq!(twice.entries, vec![("minecraft:stone".to_owned(), 2)]);
    }

    #[test]
    fn adding_a_block_to_a_full_filter_or_air_changes_nothing() {
        // The display-size cap the capture already applies, and air (no
        // clicked block) never becomes an entry.
        let full = FilterData::new(
            FilterMode::Whitelist,
            (0..FILTER_MENU_SLOTS)
                .map(|index| (format!("minecraft:item{index}"), 1))
                .collect(),
        );
        assert_eq!(add_filter_entry(&full, "minecraft:stone"), full);
        assert_eq!(
            add_filter_entry(&full, "minecraft:item0"),
            FilterData::new(
                FilterMode::Whitelist,
                (0..FILTER_MENU_SLOTS)
                    .map(|index| {
                        (
                            format!("minecraft:item{index}"),
                            if index == 0 { 2 } else { 1 },
                        )
                    })
                    .collect(),
            )
        );
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![("minecraft:diamond".to_owned(), 5)],
        );
        assert_eq!(add_filter_entry(&captured, "minecraft:air"), captured);
        assert_eq!(add_filter_entry(&captured, ""), captured);
    }

    #[test]
    fn capture_merges_duplicate_stacks_in_first_seen_order() {
        let slots: [Option<(&str, u32)>; 7] = [
            Some(("minecraft:diamond", 3)),
            Some(("minecraft:emerald", 5)),
            Some(("minecraft:diamond", 2)),
            None,
            Some(("minecraft:air", 4)),
            Some(("", 1)),
            Some(("minecraft:stone", 0)),
        ];
        assert_eq!(
            capture_filter(&slots),
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ]
        );
    }

    #[test]
    fn capture_caps_the_distinct_entries_at_the_menu_size() {
        const NAMES: [&str; 30] = [
            "i0", "i1", "i2", "i3", "i4", "i5", "i6", "i7", "i8", "i9", "i10", "i11", "i12", "i13",
            "i14", "i15", "i16", "i17", "i18", "i19", "i20", "i21", "i22", "i23", "i24", "i25",
            "i26", "i27", "i28", "i29",
        ];
        let slots: Vec<Option<(&str, u32)>> = NAMES.iter().map(|name| Some((*name, 1))).collect();
        let captured = capture_filter(&slots);
        assert_eq!(captured.len(), FILTER_MENU_SLOTS);
        assert_eq!(captured[0], ("i0".to_owned(), 1));
        assert_eq!(captured[FILTER_MENU_SLOTS - 1], ("i26".to_owned(), 1));
    }

    #[test]
    fn the_filter_title_names_the_mode_and_the_entry_count() {
        let data = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        assert_eq!(data.title(), "Mode: Whitelist (2 entries)");
        assert_eq!(FilterData::default().title(), "Mode: Whitelist (0 entries)");
        let one = FilterData::new(
            FilterMode::Blacklist,
            vec![("minecraft:stone".to_owned(), 1)],
        );
        assert_eq!(one.title(), "Mode: Blacklist (1 entry)");
        assert_eq!(FilterMode::from_name("Blacklist"), FilterMode::Blacklist);
        assert_eq!(FilterMode::from_name("nonsense"), FilterMode::Whitelist);
        assert_eq!(FilterMode::Whitelist.name(), "Whitelist");
    }

    #[test]
    fn the_mode_toggle_flips_whitelist_to_blacklist_and_back_preserving_entries() {
        // Upstream GuiFilterModule.java:261-271 `updateSettings` rebuilds the
        // held stack's data with the flipped blacklist flag, entries intact.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        let toggled = toggle_filter_mode(&captured).expect("a captured filter toggles its mode");
        assert_eq!(toggled.mode, FilterMode::Blacklist);
        assert_eq!(toggled.entries, captured.entries);
        assert_eq!(toggled.title(), "Mode: Blacklist (2 entries)");
        assert_eq!(
            toggled.capture_line(),
            "Filter captured Mode: Blacklist: minecraft:diamond x5, minecraft:emerald x5"
        );
        let back = toggle_filter_mode(&toggled).expect("the mode toggles back");
        assert_eq!(back, captured);
    }

    #[test]
    fn the_mode_toggle_on_an_empty_filter_changes_nothing() {
        // A fresh module carries no entries and its mode is meaningless (a
        // capture always writes Whitelist): the toggle click is inert, so
        // no component is written for an empty filter.
        assert_eq!(toggle_filter_mode(&FilterData::default()), None);
        assert_eq!(
            toggle_filter_mode(&FilterData::new(FilterMode::Blacklist, Vec::new())),
            None
        );
        // The toggle click target is the read view's last display slot.
        assert_eq!(FILTER_MODE_SLOT, FILTER_MENU_SLOTS - 1);
    }

    #[test]
    fn an_entry_click_removes_that_entry_and_preserves_the_mode() {
        // Upstream GuiFilterModule.java:153-165 `removeSelection` deletes
        // the selected entry from the held stack's data, mode intact.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        let removed =
            remove_filter_entry(&captured, 1).expect("the emerald display slot holds an entry");
        assert_eq!(removed.mode, FilterMode::Whitelist);
        assert_eq!(removed.entries, vec![("minecraft:diamond".to_owned(), 5)]);
        assert_eq!(removed.title(), "Mode: Whitelist (1 entry)");
        let first =
            remove_filter_entry(&captured, 0).expect("the diamond display slot holds an entry");
        assert_eq!(first.entries, vec![("minecraft:emerald".to_owned(), 5)]);
        let blacklisted = FilterData::new(FilterMode::Blacklist, captured.entries.clone());
        let kept_mode = remove_filter_entry(&blacklisted, 1).expect("a blacklisted entry removes");
        assert_eq!(kept_mode.mode, FilterMode::Blacklist);
        assert_eq!(kept_mode.title(), "Mode: Blacklist (1 entry)");
    }

    #[test]
    fn a_player_slot_click_adds_the_clicked_stack_count_to_the_filter() {
        // Upstream GuiFilterModule.java:231-245 `slotClicked` adds the
        // clicked filled slot's stack; this port merges the clicked
        // count into the entry (its capture model), mode intact.
        let one = FilterData::new(
            FilterMode::Whitelist,
            vec![("minecraft:diamond".to_owned(), 5)],
        );
        let added = add_filter_stack(&one, "minecraft:emerald", 5)
            .expect("a clicked emerald stack joins the filter");
        assert_eq!(added.mode, FilterMode::Whitelist);
        assert_eq!(
            added.entries,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ]
        );
        assert_eq!(added.title(), "Mode: Whitelist (2 entries)");
        let merged = add_filter_stack(&added, "minecraft:emerald", 2)
            .expect("a second emerald click merges into the same entry");
        assert_eq!(
            merged.entries,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 7),
            ]
        );
        let fresh = add_filter_stack(&FilterData::default(), "minecraft:diamond", 1)
            .expect("a filled slot click on a fresh filter still adds at the pure level");
        assert_eq!(fresh.entries, vec![("minecraft:diamond".to_owned(), 1)]);
    }

    #[test]
    fn a_player_slot_click_on_an_empty_slot_changes_nothing() {
        // An empty clicked slot (no stack), air, or a zero count adds
        // nothing; a full filter takes no new distinct entry but still
        // merges into an existing one.
        let one = FilterData::new(
            FilterMode::Whitelist,
            vec![("minecraft:diamond".to_owned(), 5)],
        );
        assert_eq!(add_filter_stack(&one, "", 0), None);
        assert_eq!(add_filter_stack(&one, "minecraft:air", 3), None);
        assert_eq!(add_filter_stack(&one, "minecraft:emerald", 0), None);
        let full = FilterData::new(
            FilterMode::Whitelist,
            (0..FILTER_MENU_SLOTS)
                .map(|index| (format!("minecraft:item{index}"), 1))
                .collect(),
        );
        assert_eq!(add_filter_stack(&full, "minecraft:emerald", 1), None);
        assert!(add_filter_stack(&full, "minecraft:item0", 2).is_some());
    }

    #[test]
    fn a_sneak_player_slot_click_adds_the_clicked_items_tags() {
        // Upstream GuiFilterModule.java:236-240: sneaking on a filled
        // slot adds every tag of the clicked item (set semantics);
        // this port stores a tag as a "#id" entry at count 1.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        let tagged = add_filter_tags(&captured, &["minecraft:trim_materials".to_owned()])
            .expect("the clicked item's tag joins the filter");
        assert_eq!(tagged.mode, FilterMode::Whitelist);
        assert_eq!(
            tagged.entries,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
                ("#minecraft:trim_materials".to_owned(), 1),
            ]
        );
        assert_eq!(tagged.title(), "Mode: Whitelist (3 entries)");
        // A second sneak click adds no duplicate tag (upstream set).
        assert_eq!(
            add_filter_tags(&tagged, &["minecraft:trim_materials".to_owned()]),
            None
        );
        // Mixed duplicates and a new tag: only the new tag is appended.
        let mixed = add_filter_tags(
            &tagged,
            &[
                "minecraft:trim_materials".to_owned(),
                "minecraft:planks".to_owned(),
            ],
        )
        .expect("the new tag joins beside the duplicate");
        assert_eq!(mixed.entries.len(), 4);
        assert_eq!(mixed.entries[3], ("#minecraft:planks".to_owned(), 1));
    }

    #[test]
    fn a_sneak_click_with_no_tags_changes_nothing() {
        // An item in no tag (or an empty read) adds nothing, and a full
        // filter takes no new tag entry.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![("minecraft:diamond".to_owned(), 5)],
        );
        assert_eq!(add_filter_tags(&captured, &[]), None);
        assert_eq!(add_filter_tags(&captured, &["".to_owned()]), None);
        let full = FilterData::new(
            FilterMode::Whitelist,
            (0..FILTER_MENU_SLOTS)
                .map(|index| (format!("minecraft:item{index}"), 1))
                .collect(),
        );
        assert_eq!(
            add_filter_tags(&full, &["minecraft:planks".to_owned()]),
            None
        );
    }

    #[test]
    fn the_damage_toggle_flips_and_back_preserving_entries_and_mode() {
        // Upstream GuiFilterModule.java:83-86 damageMode choice, :261-271
        // updateSettings rebuilds the data keeping stacks/tags/mode;
        // damage=true is the must-match choice (index 1).
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        assert!(!captured.damage);
        let on = toggle_damage_ignore(&captured).expect("a captured filter toggles damage");
        assert!(on.damage);
        assert_eq!(on.mode, captured.mode);
        assert_eq!(on.entries, captured.entries);
        assert_eq!(on.title(), captured.title());
        let back = toggle_damage_ignore(&on).expect("the damage toggle flips back");
        assert_eq!(back, captured);
        // The damage click target is the second-to-last display slot.
        assert_eq!(FILTER_DAMAGE_SLOT, FILTER_MENU_SLOTS - 2);
        assert_eq!(FILTER_DAMAGE_SLOT + 1, FILTER_MODE_SLOT);
    }

    #[test]
    fn the_damage_toggle_on_an_empty_filter_changes_nothing() {
        // A fresh module has no entries to match on (as the mode
        // toggle): the click writes nothing.
        assert_eq!(toggle_damage_ignore(&FilterData::default()), None);
        assert_eq!(
            toggle_damage_ignore(&FilterData::new(FilterMode::Blacklist, Vec::new())),
            None
        );
    }

    #[test]
    fn the_damage_flag_survives_the_other_filter_edits() {
        // Mode toggle, entry remove, stack add and tag add all preserve
        // the damage flag (updateSettings keeps the other choices).
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        let on = toggle_damage_ignore(&captured).expect("damage on");
        let flipped = toggle_filter_mode(&on).expect("mode toggles");
        assert!(flipped.damage);
        assert_eq!(flipped.mode, FilterMode::Blacklist);
        let removed = remove_filter_entry(&on, 1).expect("entry removes");
        assert!(removed.damage);
        let added = add_filter_stack(&on, "minecraft:redstone", 4).expect("stack adds");
        assert!(added.damage);
        let tagged =
            add_filter_tags(&on, &["minecraft:trim_materials".to_owned()]).expect("tag adds");
        assert!(tagged.damage);
    }

    #[test]
    fn the_components_toggle_flips_and_back_preserving_everything() {
        // Upstream GuiFilterModule.java:87-90 componentMode choice,
        // :261-271 updateSettings keeps stacks/tags/mode/damage;
        // components=true is the must-match choice (index 1).
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        assert!(!captured.components);
        let on = toggle_components_match(&captured).expect("a captured filter toggles components");
        assert!(on.components);
        assert!(!on.damage);
        assert_eq!(on.mode, captured.mode);
        assert_eq!(on.entries, captured.entries);
        assert_eq!(on.title(), captured.title());
        let back = toggle_components_match(&on).expect("the components toggle flips back");
        assert_eq!(back, captured);
        // The components click target sits beside damage and mode.
        assert_eq!(FILTER_COMPONENTS_SLOT, FILTER_MENU_SLOTS - 3);
        assert_eq!(FILTER_COMPONENTS_SLOT + 1, FILTER_DAMAGE_SLOT);
        assert_eq!(FILTER_COMPONENTS_SLOT + 2, FILTER_MODE_SLOT);
    }

    #[test]
    fn the_components_toggle_on_an_empty_filter_changes_nothing() {
        assert_eq!(toggle_components_match(&FilterData::default()), None);
        assert_eq!(
            toggle_components_match(&FilterData::new(FilterMode::Blacklist, Vec::new())),
            None
        );
    }

    #[test]
    fn the_components_flag_survives_the_other_filter_edits() {
        // Damage toggle, mode toggle, entry remove, stack add and tag
        // add all preserve the components flag, and the components
        // toggle preserves a damage flag already on.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        let on = toggle_components_match(&captured).expect("components on");
        let damaged = toggle_damage_ignore(&on).expect("damage toggles beside components");
        assert!(damaged.components && damaged.damage);
        let undamaged = toggle_damage_ignore(&damaged).expect("damage back off");
        assert!(undamaged.components && !undamaged.damage);
        let flipped = toggle_filter_mode(&on).expect("mode toggles");
        assert!(flipped.components);
        let removed = remove_filter_entry(&on, 1).expect("entry removes");
        assert!(removed.components);
        let added = add_filter_stack(&on, "minecraft:redstone", 4).expect("stack adds");
        assert!(added.components);
        let tagged =
            add_filter_tags(&on, &["minecraft:trim_materials".to_owned()]).expect("tag adds");
        assert!(tagged.components);
    }

    #[test]
    fn the_mod_toggle_flips_and_back_preserving_everything() {
        // Upstream GuiFilterModule.java:91-94 modMode choice,
        // :261-271 updateSettings keeps stacks/tags/mode/damage/
        // components; mod=true is the only-mod-must-match choice.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        assert!(!captured.mod_match);
        let on = toggle_mod_match(&captured).expect("a captured filter toggles mod");
        assert!(on.mod_match);
        assert!(!on.damage && !on.components);
        assert_eq!(on.mode, captured.mode);
        assert_eq!(on.entries, captured.entries);
        assert_eq!(on.title(), captured.title());
        let back = toggle_mod_match(&on).expect("the mod toggle flips back");
        assert_eq!(back, captured);
        // The mod click target sits beside components, damage, mode.
        assert_eq!(FILTER_MOD_SLOT, FILTER_MENU_SLOTS - 4);
        assert_eq!(FILTER_MOD_SLOT + 1, FILTER_COMPONENTS_SLOT);
        assert_eq!(FILTER_MOD_SLOT + 2, FILTER_DAMAGE_SLOT);
        assert_eq!(FILTER_MOD_SLOT + 3, FILTER_MODE_SLOT);
    }

    #[test]
    fn the_mod_toggle_on_an_empty_filter_changes_nothing() {
        assert_eq!(toggle_mod_match(&FilterData::default()), None);
        assert_eq!(
            toggle_mod_match(&FilterData::new(FilterMode::Blacklist, Vec::new())),
            None
        );
    }

    #[test]
    fn the_mod_flag_survives_the_other_filter_edits() {
        // Damage and components round-trips, mode toggle, entry
        // remove, stack add and tag add all preserve the mod flag,
        // and the mod toggle preserves flags already on.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        let on = toggle_mod_match(&captured).expect("mod on");
        let damaged = toggle_damage_ignore(&on).expect("damage toggles beside mod");
        assert!(damaged.mod_match && damaged.damage);
        let undamaged = toggle_damage_ignore(&damaged).expect("damage back off");
        assert!(undamaged.mod_match && !undamaged.damage);
        let compounded = toggle_components_match(&on).expect("components toggle beside mod");
        assert!(compounded.mod_match && compounded.components);
        let uncompounded = toggle_components_match(&compounded).expect("components back off");
        assert!(uncompounded.mod_match && !uncompounded.components);
        let flipped = toggle_filter_mode(&on).expect("mode toggles");
        assert!(flipped.mod_match);
        let removed = remove_filter_entry(&on, 1).expect("entry removes");
        assert!(removed.mod_match);
        let added = add_filter_stack(&on, "minecraft:redstone", 4).expect("stack adds");
        assert!(added.mod_match);
        let tagged =
            add_filter_tags(&on, &["minecraft:trim_materials".to_owned()]).expect("tag adds");
        assert!(tagged.mod_match);
    }

    #[test]
    fn a_sneak_entry_click_expands_the_entry_to_its_tags() {
        // Upstream GuiFilterModule.java:131-149 expandToTags: the
        // selected stack entry is replaced by its item's tags
        // (deduped, appended), flags and mode preserved.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
                ("#minecraft:trim_materials".to_owned(), 1),
            ],
        );
        let expanded = expand_filter_entry(
            &captured,
            0,
            &[
                "minecraft:beacon_payment_items".to_owned(),
                "minecraft:diamond_tool_materials".to_owned(),
                "minecraft:repairs_diamond_armor".to_owned(),
                "minecraft:trim_materials".to_owned(),
            ],
        )
        .expect("the diamond entry expands to its tags");
        assert_eq!(
            expanded.entries,
            vec![
                ("minecraft:emerald".to_owned(), 5),
                ("#minecraft:trim_materials".to_owned(), 1),
                ("#minecraft:beacon_payment_items".to_owned(), 1),
                ("#minecraft:diamond_tool_materials".to_owned(), 1),
                ("#minecraft:repairs_diamond_armor".to_owned(), 1),
            ]
        );
        assert_eq!(expanded.title(), "Mode: Whitelist (5 entries)");
        assert_eq!(expanded.mode, captured.mode);
        // Every flag rides through the expansion.
        let flagged = toggle_mod_match(
            &toggle_components_match(&toggle_damage_ignore(&captured).expect("damage on"))
                .expect("components on"),
        )
        .expect("mod on");
        let expanded_flagged =
            expand_filter_entry(&flagged, 0, &["minecraft:beacon_payment_items".to_owned()])
                .expect("a flagged entry still expands");
        assert!(
            expanded_flagged.damage && expanded_flagged.components && expanded_flagged.mod_match
        );
        // Duplicate tags in one read append once.
        let deduped = expand_filter_entry(
            &captured,
            1,
            &["minecraft:planks".to_owned(), "minecraft:planks".to_owned()],
        )
        .expect("the emerald entry expands");
        assert_eq!(
            deduped
                .entries
                .iter()
                .filter(|(id, _)| id == "#minecraft:planks")
                .count(),
            1
        );
    }

    #[test]
    fn an_expand_click_that_changes_nothing_writes_nothing() {
        // Upstream early returns: a tag entry cannot expand
        // (canExpand), an item in no tag keeps its entry, and an
        // empty display slot (fresh module) has nothing to expand.
        let captured = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("#minecraft:trim_materials".to_owned(), 1),
            ],
        );
        assert_eq!(
            expand_filter_entry(&captured, 1, &["minecraft:planks".to_owned()]),
            None
        );
        assert_eq!(expand_filter_entry(&captured, 0, &[]), None);
        assert_eq!(
            expand_filter_entry(&captured, 2, &["minecraft:planks".to_owned()]),
            None
        );
        assert_eq!(
            expand_filter_entry(&FilterData::default(), 0, &["minecraft:planks".to_owned()]),
            None
        );
    }

    #[test]
    fn an_entry_click_on_an_empty_display_slot_changes_nothing() {
        // Clicking again where an entry just was (or anywhere on a fresh
        // module) addresses no entry: the click writes nothing.
        let one = FilterData::new(
            FilterMode::Whitelist,
            vec![("minecraft:diamond".to_owned(), 5)],
        );
        assert_eq!(remove_filter_entry(&one, 1), None);
        assert_eq!(remove_filter_entry(&FilterData::default(), 0), None);
        assert_eq!(
            remove_filter_entry(&FilterData::default(), FILTER_MENU_SLOTS - 2),
            None
        );
    }

    #[test]
    fn a_matched_recipe_grid_stores_on_the_card() {
        // The machine_frame grid (ili/g g/ili) with its recipe matched: the
        // card holds the recipe id, the result and the nine cells row by row.
        let grid: [Option<&str>; 9] = [
            Some("minecraft:iron_ingot"),
            Some("minecraft:lapis_lazuli"),
            Some("minecraft:iron_ingot"),
            Some("minecraft:gold_nugget"),
            None,
            Some("minecraft:gold_nugget"),
            Some("minecraft:iron_ingot"),
            Some("minecraft:lapis_lazuli"),
            Some("minecraft:iron_ingot"),
        ];
        let matched = Some(("rftoolsbase:machine_frame", "rftoolsbase:machine_frame", 1));
        let data = card_store(&grid, matched).expect("a matched grid stores");
        assert_eq!(data.recipe, "rftoolsbase:machine_frame");
        assert_eq!(data.result, "rftoolsbase:machine_frame");
        assert_eq!(data.result_count, 1);
        assert_eq!(
            data.grid,
            vec![
                "minecraft:iron_ingot",
                "minecraft:lapis_lazuli",
                "minecraft:iron_ingot",
                "minecraft:gold_nugget",
                "",
                "minecraft:gold_nugget",
                "minecraft:iron_ingot",
                "minecraft:lapis_lazuli",
                "minecraft:iron_ingot",
            ]
        );
        assert!(!data.is_empty());
        assert_eq!(data.title(), "Item: rftoolsbase:machine_frame");
        assert_eq!(
            data.store_line(),
            "Crafting card stored Item: rftoolsbase:machine_frame x1 (recipe rftoolsbase:machine_frame)"
        );
    }

    #[test]
    fn a_stone_grid_and_an_empty_grid_store_nothing() {
        // A grid no recipe matches (stone everywhere) stores nothing, and an
        // empty grid stores nothing even beside a match: closing the card
        // GUI with either leaves a fresh card fresh.
        let stone: [Option<&str>; 9] = [Some("minecraft:stone"); 9];
        assert_eq!(card_store(&stone, None), None);
        let empty: [Option<&str>; 9] = [None; 9];
        assert_eq!(
            card_store(
                &empty,
                Some(("rftoolsbase:machine_frame", "rftoolsbase:machine_frame", 1))
            ),
            None
        );
        assert!(CraftingCardData::default().is_empty());
        assert_eq!(CraftingCardData::default().title(), "Crafting Card");
    }

    #[test]
    fn a_sneak_pickup_applies_only_to_a_sneaking_normal_wrench_on_the_machine() {
        // Upstream (McJtyLib BaseBlock testWrenchUsage/useWithoutItem): only
        // NORMAL mode upgraded by shift (SNEAKING) picks up; SELECT+shift is
        // SNEAK_SELECT, a plain click rotates, and a non-BaseBlock target
        // (stone here) is never picked up.
        assert!(pickup_applies(WrenchMode::Wrench, true, true));
        assert!(!pickup_applies(WrenchMode::Wrench, false, true));
        assert!(!pickup_applies(WrenchMode::Wrench, true, false));
        assert!(!pickup_applies(WrenchMode::Select, true, true));
        assert!(!pickup_applies(WrenchMode::Select, true, false));
        assert!(!pickup_applies(WrenchMode::Select, false, true));
    }

    #[test]
    fn a_pickup_snapshot_clamps_to_the_machines_own_ranges() {
        // The numbers a sneak pickup carries onto the returned item and reads
        // back on placing: FE buffer, countdown and block level, each clamped
        // to the range the machine itself validates everywhere else.
        let snapshot = MachineSnapshot::new(999_999, 99, 999);
        assert_eq!(snapshot.energy, CAPACITY);
        assert_eq!(snapshot.infusing, INFUSING_TICKS);
        assert_eq!(snapshot.infused, MAX_INFUSE);
        let negative = MachineSnapshot::new(-1, -1, -1);
        assert_eq!(negative.energy, 0);
        assert_eq!(negative.infusing, 0);
        assert_eq!(negative.infused, 0);
        let exact = MachineSnapshot::new(600, 0, 0);
        assert_eq!((exact.energy, exact.infusing, exact.infused), (600, 0, 0));
    }

    #[test]
    fn the_capture_line_lists_the_merged_contents() {
        let data = FilterData::new(
            FilterMode::Whitelist,
            vec![
                ("minecraft:diamond".to_owned(), 5),
                ("minecraft:emerald".to_owned(), 5),
            ],
        );
        assert_eq!(
            data.capture_line(),
            "Filter captured Mode: Whitelist: minecraft:diamond x5, minecraft:emerald x5"
        );
        assert_eq!(
            FilterData::default().capture_line(),
            "Filter captured Mode: Whitelist: nothing"
        );
    }
}
