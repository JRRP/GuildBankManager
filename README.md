# Guild Bank Manager

Generic Retail WoW guild-bank stock manager.

## Tab types

- **SORTED**: user-defined item layouts. Drag an item into the GUI, then set desired stack size and number of slots.
- **STORAGE**: unrestricted dump/source tabs. No per-item setup at all. All Storage tabs are treated as one shared inventory pool.
- **IGNORED**: never intentionally touched.

The addon has no built-in concept of flasks, potions, herbs, ore, consumables, or AH categories. Any item can be configured by the user.

## Install

### WowUp

In WowUp, choose **Get Addons → Install from URL**, paste `https://github.com/JRRP/GuildBankManager`, and click **Import**. WowUp will follow future GitHub releases automatically.

### Manual

Extract the `GuildBankManager` folder to:

`World of Warcraft/_retail_/Interface/AddOns/`

Then enable the addon and use `/gbm`.

## Workflow

1. Open the guild bank.
2. Open Guild Bank Manager with `/gbm` or enable **Auto-open with guild bank**.
3. Mark one or more tabs as **STORAGE**.
4. Mark distribution/layout tabs as **SORTED**.
5. On a Sorted tab, drag items from your bags or guild bank onto the drop area.
6. Set the desired stack size, number of slots, and backup multiplier.
7. Click **Preview Plan**, review the dry run, then click **Run Sort**.

The Quartermaster interface places guild-bank tabs on the left and item rules in a compact table. Edit **Per stack**, **Slots**, or **Backup X**, then press Enter to save. Use the row arrows to change physical item order. **Tools** contains storage sorting, the auction list, profiles, visual layout, activity, and preferences.

The redesigned interface also offers **Preview Plan** for a no-change dry run before **Run Sort**. Use `/gbm preview` while the guild bank is open to jump directly to that analysis.

## Sorting behavior

- Correct Sorted stacks are left alone.
- Incorrect or excess Sorted stacks are returned to available Storage space.
- Sorted slots are filled from the combined inventory of all Storage tabs.
- Rules are stock targets: when supplies run short, sorting fills as much as available and continues with the remaining rules.
- Storage itself has no per-item layout rules.
- Ignored tabs are excluded.

## Additional tools

- **Sort Storage** consolidates partial stacks and orders stored items.
- **Build Auction List** creates a temporary, exact-quality Auctionator restock list.
- Auctionator cached prices are shown as optional per-item and total restock estimates.
- **Manage Profiles** saves, imports, and exports shareable layouts.
- **Visual Layout** maps configured rules to the guild bank's 14×7 slot grid.
- **Activity** keeps a reason-labelled history of moves for the current session.

## Releases

See [CHANGELOG.md](CHANGELOG.md) for the complete version history and the [GitHub Releases page](https://github.com/JRRP/GuildBankManager/releases) for downloadable packages.
