# Bel Toolbox for EllesmereUI

Quality-of-life extensions for **EllesmereUI on WoW Forever**.

Author: **Bel** · License: **MIT** · Current version: **1.0.9-dev**

Bel Toolbox adds the small tools EllesmereUI does not cover: Mage and consumable bars, a chat shortcut bar, profession profit, richer tooltips and a set of interface tweaks. All settings live inside EUI, positions use EUI Unlock Mode, and keybinds use EUI Quick Keybind Mode (`/kb`).

[简体中文说明 / Chinese README](README.zh-CN.md)

## Requirements

- WoW Forever client (Interface 16001).
- [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui) (required). Some features need the matching EUI module, such as Bags, Chat, Resource Bars or Data Bars.
- Optional: Auctionator, TradeSkillMaster or CraftProfit for prices; OpenMap for dock-icon timers.

## Installation

1. Install EllesmereUI.
2. Extract the release ZIP so that `Interface/AddOns/BelToolbox/BelToolbox.toc` exists. If you used GitHub's **Code → Download ZIP**, rename `BelToolbox-main` to `BelToolbox`.
3. Restart the game or `/reload`.

Open **EUI → Bel Toolbox**, or type `/bel` (`/beltoolbox`).

## Features

Features marked *(off by default)* must be enabled in settings.

### Mage Bar

- Teleport and portal flyouts, mana gems, conjured food and water, with per-spell rank selection and remembered choices.
- Drag ordering, visibility per category, 18–64 px buttons, 0–16 px spacing, buttons per row, growth and flyout direction.
- **Mage trade helper** *(off by default)*: food and water buttons next to the trade window show bag counts and add one conjured stack per click. Existing trade items are kept and trades are never confirmed for you.

### Consumables Bar *(off by default)*

- One button per category: food, drink, healing and mana potions, healthstones, mana gems, bandages, flasks, elixirs, resistance potions and weapon enhancements.
- Hover to expand, left-click to use, right-click an item to make it the default for this character. **Auto** picks known food and conjured items; buff food, flasks, elixirs and resistance potions are chosen manually.
- Weapon enhancements (oils, stones, fishing lures) apply to a compatible equipped item in one click out of combat.
- Hide empty categories, wrap after N buttons, adjust size and spacing, and drag to reorder. Works in combat through secure buttons; bag changes are applied after combat.

### Chat Bar

- Shortcut buttons for Say, Yell, Guild, Party, Raid, Battleground (/i), General, Trade, LookingForGroup, World, Roll 1–100, Macros, Dungeon journal and a gold-ledger addon.
- Text, color-block or labeled-block style; per-button visibility and colors.

### Tooltips

- Item and spell icons beside tooltip titles, and item level on equipment that does not show it.
- AFK/DND status beside player names.
- Class, reaction and item-quality border and text colors.
- Estimated auction costs for recipe materials and Waylaid Crate bundles, and a disenchant preview with chances and prices (needs a price addon).

### Profession Helper

- Profit and return percentage in the recipe list, by auction or vendor sale, from Auctionator, TradeSkillMaster or CraftProfit prices. Skill-up arrows are kept; recipe names can be colored by difficulty.
- Profession cooldown reminders at login and when a cooldown finishes.

### Merchant and Bags

- **Enhance EUI Bulk Buy**: Shift-click an ordinary gold item to buy it by the piece. Currency and unique items keep EUI's behavior.
- Learned recipes get a green tint and check mark at merchants, in bags, the guild bank and the Auction House.
- Bag shortcuts: Auto Weapon Buff *(off by default)* and Mage comprehension scrolls, out of combat.
- Mail contacts at the mailbox: your alts, favorites and recent recipients fill the recipient field. Mail is never sent automatically.

### Interface Enhancements

- **Maps and windows**: move and scale Blizzard windows through EUI Shifter; drag the map corner to resize it in windowed mode.
- **Loot**: move Group Loot in EUI Unlock Mode; show Need, Greed and Pass counts on roll buttons *(off by default)*.
- **Ship and zeppelin timers** *(off by default)*: arrival and departure countdowns under EUI map transport icons and OpenMap dock icons. Stand still aboard to calibrate.
- **Trade receipt whispers** *(off by default)*: after a successful trade, whisper a summary of items and gold to your trade partner.
- **Chat filtering** *(off by default)* covers public channels, Say and Yell. The cog controls channels, Chinese enchanting and Mage service ads, matching speech bubbles and optional comma-separated block words. Your own messages are exempt. Bubbles are matched by text outside instances when readable.
  - Burst filtering works without keywords. It hides the third and subsequent repeats in 15 seconds, combines senders at 4 characters and recognizes minor edits at 12 characters. Prices, quantities and links are compared separately.
  - Optional 60-second filtering keeps only the first copy of identical messages of at least 12 characters across senders and channels.
- **Chat copy window**: drag, resize, search by name or text, keep channel colors and class-colored names.
- **Data bars**: original Bel Toolbox micro-menu icons, optionally class-colored.
- **Newly learned spells** *(off by default)*: a panel listing new spells and ranks, with an option to replace lower ranks on your action bars.
- **Player frame**: animated resting indicator.
- **Resource bars**: incoming-heal prediction on EUI's resource health bar *(off by default)*.
- **Raid tools**: custom background and marker opacity for EUI's compact raid tools, plus a reset-instances button.
- **Quick focus**: set focus with a modifier-click or Alt + F, with an optional raid marker.
- **Minimap**: collect the ItemRack Forever button into EUI's minimap group.
- **Quest item sparkles**: use the native quest-object sparkles instead of outlines.

## Notes

- Use EUI's own **Offline Bank / Item Counts** for cross-character inventory and **Expand Vendor UI** for a four-column merchant. Bel Toolbox no longer duplicates them.
- Profit is an estimate after the AH cut (default 5%). Basic materials are counted; optional reagents, deposits and self-crafted intermediates are not. Missing prices show a dash.
- Built-in transport schedules may drift after a server restart. Ride once to recalibrate.
- Some extensions use guarded EUI internals and may need an update after EUI changes.

## Localization

English, 简体中文 and Русский (by roxlab). Other clients fall back to English. Strings live in `Locales.lua`; translations are welcome as pull requests.

## Reporting problems

Open an issue on [GitHub](https://github.com/vickyhoo/BelToolbox/issues) with the Bel Toolbox, EUI and client versions, steps to reproduce and the Lua error. Read-only diagnostics, safe to run and paste:

- `/belmagedebug`: Mage Bar visibility and layout.
- `/belchatdebug on`, `/belchatdebug`, `/belchatdebug off`: chat-copy colors, without message bodies.
- `/belmerchantdebug`: Bulk Buy text and layout.
- `/belbagdebug`: bag shortcut eligibility.
- `/belmaildebug`: mail recipient APIs.
- `/belprofitdebug on`, `/belprofitdebug`, `/belprofitdebug off`: profession tooltip pricing.

## Development

`dev` is for ongoing work; `main` is reserved for releases. Merging a release into `main` publishes the same ZIP and changelog to GitHub Releases and CurseForge. See [docs/RELEASING.md](docs/RELEASING.md).

## License and artwork

Code is licensed under [MIT](LICENSE), copyright © 2026 Bel. The micro-menu artwork is original to Bel Toolbox; the logo was generated for this project. DockWatch ship and zeppelin route data is bundled under its MIT license; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Blizzard assets referenced by in-game paths remain part of the game client.

See [CHANGELOG.md](CHANGELOG.md) for release notes.
