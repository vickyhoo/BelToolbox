# Bel Toolbox for EllesmereUI

贝尔工具箱 · Quality-of-life extensions for **EllesmereUI on WoW Forever**.

Author: **Bel** · License: **MIT** · Current version: **1.0.8-dev**

Bel Toolbox adds the small tools EllesmereUI does not cover: Mage and consumable bars, a chat shortcut bar, profession profit, richer tooltips and a set of interface tweaks. All settings live inside EUI, positions use EUI Unlock Mode, and keybinds use EUI Quick Keybind Mode (`/kb`).

[中文说明](#中文说明)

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

## 中文说明

贝尔工具箱为无限服 EllesmereUI 补充 EUI 没有的功能。设置入口：**EUI → 贝尔工具箱**，或输入 `/bel`。位置使用 EUI 解锁模式，按键使用 EUI 快速键位绑定（`/kb`）。

**安装**：先安装 EllesmereUI，把插件文件夹命名为 `BelToolbox` 放进 `Interface/AddOns/`，确认目录内直接包含 `BelToolbox.toc`，然后重启游戏或 `/reload`。

**功能一览**（标注“默认关闭”的需在设置中开启）：

- **法师动作条**：传送／传送门展开、法力宝石、造水造食物，可按等级施放并记住选择；支持拖拽排序、尺寸、间距、每行个数和展开方向。**法师交易助手**（默认关闭）在交易窗口旁显示放水、放食物按钮及背包数量，每次放入一组，不会自动确认交易。
- **消耗品条**（默认关闭）：食物、饮水、红蓝药、治疗石、法力宝石、绷带、合剂、药剂、抗性药水、武器附魔各一个按钮。鼠标移入展开，左键使用，右键设为本角色默认；“自动”可选择普通食物和魔法制造物品，增益食物、合剂、药剂和抗性药水需手动指定。武器附魔脱战后一键用于兼容的武器或鱼竿。战斗中可用，背包变化在脱战后更新。
- **聊天条**：说、喊、公会、小队、团队、战场（/i）、综合、交易、寻求组队、世界、掷骰 1–100、宏、副本手册和金币账本插件快捷键；支持文字、色块、带字色块三种样式及按钮颜色。
- **鼠标提示**：物品／法术标题图标、装备等级、玩家 AFK／DND 状态、职业／阵营／品质颜色；配方材料和遗劫的板条箱材料估价、分解预览（需价格插件）。
- **专业助手**：配方列表显示利润和回报率，可选拍卖或卖店，价格来自 Auctionator、TradeSkillMaster 或 CraftProfit；保留升级箭头，可按难度给配方名着色。另有专业冷却提醒。
- **商人与背包**：增强 EUI 批量购买，按件购买普通金币商品；已学配方在商人、背包、公会银行和拍卖行显示绿色勾。背包快捷操作含自动武器附魔（默认关闭）和法师领悟卷轴；邮箱联系人可一键填入小号、收藏或最近收件人，不会自动发信。
- **界面增强**：地图与窗口移动、地图拖角缩放；解锁模式移动 Roll 点窗口、Roll 点人数统计（默认关闭）；船与飞艇倒计时（默认关闭，乘船站定自动校准）；交易回执密语（默认关闭）；聊天复制窗口拖动、缩放、搜索和颜色保留；数据条贝尔图标；新学技能面板（默认关闭）；动态休息图标；资源条预估治疗（默认关闭）；团队工具背景和标记透明度、重置副本按钮；快速焦点；收纳 ItemRack 小地图按钮；原生任务物品闪光。

跨角色背包统计和四列商人界面请使用 EUI 自带的离线银行／物品计数和扩展商人界面。

## Development

`dev` is for ongoing work; `main` is reserved for releases. Merging a release into `main` publishes the same ZIP and changelog to GitHub Releases and CurseForge. See [docs/RELEASING.md](docs/RELEASING.md).

## License and artwork

Code is licensed under [MIT](LICENSE), copyright © 2026 Bel. The micro-menu artwork is original to Bel Toolbox; the logo was generated for this project. DockWatch ship and zeppelin route data is bundled under its MIT license; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Blizzard assets referenced by in-game paths remain part of the game client.

See [CHANGELOG.md](CHANGELOG.md) for release notes.
