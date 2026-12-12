# Changelog

All notable changes to QuestLogHelper are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.4.0] - 2026-12-12

### Added

- **At Level** filter in the Filter Menu, directly above **Below Level**. It matches quests at your current level (QLH-010). If you check both **At Level** and **Below Level**, they count as one group that matches quests at your level or lower, in both `OR` and `AND` mode. **Abandon All** also counts the pair as one group when it decides whether to add `(AND)` or `(OR)` to its filter list.
- **AND Filter Mode** checkbox in the Quest Log gear menu, directly below **Auto-Track Quests** (QLH-011). It changes the same Filter Mode setting as **Options → AddOns → QuestLogHelper**, the two stay in sync while both are open, and switching modes clears active filters the same way.

### Changed

- In `AND` mode, difficulty colours are now single-select (QLH-012). Clicking another colour replaces the one that's checked, and leaves **Completed**, **At Level**, **Below Level** and **Exclude Dungeons** as they are. `OR` mode still lets you check several colours.
- The `AND` tooltips are shorter, and the two-colour warning is gone because that combination can no longer happen.

## [1.3.1] - 2026-12-05

### Changed

- Shorter hover tooltips on the Quest Log controls, filter menu rows, options panel and **Abandon All**, and tighter text in the **Abandon All** summary and item-destruction confirmation windows (QLH-008).
- **Auto-Track Quests** is now **on** by default on fresh installs, matching the game default (QLH-009). **If you're upgrading, your saved setting is kept.** To turn it on, use the Quest Log gear menu or **Options → AddOns → QuestLogHelper**, or type `/qlh autotrack on`.

### Fixed

- The **Abandon All** summary now uses correct singular wording when 1 quest that destroys items is waiting to be asked about (QLH-008).
- If a quest no longer destroys items before you confirm it, the empty item box and red destruction warning are hidden, and the window says `No items will be destroyed.` (QLH-008).

## [1.3.0] - 2026-12-04

### Added

**Abandon All (QLH-007)**

- **Abandon All** button under the **Quest Tracking Filters** bar, shown while at least one quest that can be abandoned is targeted. It takes no space otherwise.
- With a filter checked it targets every matching quest, including those in collapsed zones and past the 25 tracked quest limit. With no filter checked it targets the quests checked for tracking. A search limits both.
- **Abandon All Quests** confirmation window with a scrollable list of targets grouped by zone, and the reasons for any quests left out. **Abandon All** abandons the quests that destroy no items in one click, and reads **Continue** when every target destroys items. `Esc` closes only the window.
- Quests that destroy items are confirmed one at a time (**Quest X of Y**), naming every destroyed item, with **Abandon**, **Skip** and **Stop**. **Abandon** waits until the item names have loaded.
- Completed quests are protected unless the **Completed** filter is checked. Quests that can't be abandoned or are disabled for the session are left out. With **Exclude Dungeons** checked, with or without a filter, dungeon and raid quests are left out, as are quests still waiting for quest data.
- The button is disabled in combat and won't start while the game's own abandon popup is open. A run stops on combat, that popup, closing the Quest Log, opening quest details, or changing filters or Filter Mode.
- Filters stay checked afterwards, other addons such as Spoken_Quests can still react to each abandon, and the results are printed to chat.
- `/qlh test` now also checks Abandon All, without abandoning any quest.

### Fixed

- Abandoning every quest in the log no longer leaves old filter matches and waiting counts behind (QLH-007).

## [1.2.0] - 2026-12-04

### Added

**Grey filter and Exclude Dungeons (QLH-006)**

- **Grey** difficulty filter in the filter menu, above **Green**. It matches quests with a grey title and follows the same `OR` / `AND` rules as the other colours.
- **Exclude Dungeons** option at the top of the filter menu, above **Completed**. It keeps dungeon and raid quests, including completed ones, out of filter matches in both `OR` and `AND`. Elite, Group and PvP quests are not excluded.
- **Exclude Dungeons** does nothing without a filter checked, and stays checked if you uncheck the last filter. While a filter is checked, changing tracking by hand or switching Filter Mode clears it along with the filters. It is not saved between sessions.
- `/qlh test` now also checks Grey and the dungeon and raid exclusion.
- Filtered tracking also updates when quest data finishes loading (`QUEST_DATA_LOAD_RESULT`).

### Fixed

- The filter menu now has even padding at the top and bottom, so the last row no longer sits on the bottom border (QLH-005).

## [1.1.0] - 2026-12-04

### Added

**Quest filters (QLH-003)**

- Filter icon on the header bar. Hover over it to open a menu with **Completed**, **Green**, **Yellow**, **Orange**, **Red** and **Below Level**.
- **Completed** covers quests ready for turn-in, including delivery quests with no objectives. Failed quests never match.
- While a filter is checked, matching quests are tracked and all others are untracked. Tracking updates as quests are accepted, completed or failed, and as you level up.
- Unchecking one of several filters applies the ones still checked. Unchecking the last one untracks the quests matching it.
- Matches are tracked in log order up to the limit of 25, with a chat message if some don't fit. Waiting matches are tracked as slots free up.
- Collapsed zones are included. While searching, checking or unchecking a filter only changes quests that match the search.
- Changing tracking by hand turns all filters off without touching your other quests, and prints a chat notice.
- Filter selections are not saved: they start unchecked after login, `/reload` or a character switch.

**Options panel (QLH-003)**

- New panel under **Options → AddOns → QuestLogHelper**.
- **Filter Mode:** `OR` (default) tracks quests matching any checked filter, and `AND` only those matching every checked filter. Switching modes turns filters off and leaves tracked quests as they are.
- **Auto-Track Quests**, kept in sync with the gear menu and `/qlh autotrack`.

### Changed

- The header bar is now titled **Quest Tracking Filters** instead of **Track All Quests** (QLH-004).
- While a filter is checked, the filters decide whether newly accepted quests are tracked, whatever the Auto-Track Quests setting says (QLH-003).
- `/qlh test` now also checks the quest filters and the options panel (QLH-003).

## [1.0.0] - 2026-12-04

First release, for World of Warcraft: Forever (`1.60.1`, Interface `16001`).

### Added

**Auto-track control (QLH-001)**

- New quests and objective progress no longer track quests on their own. This is on by default and applies to your whole account.
- **Auto-Track Quests** item in the Quest Log gear menu, unchecked by default. Check it to let the game auto-track again.
- `/qlh` shows the current setting, and `/qlh autotrack on|off` changes it.
- The addon manages the hidden `autoQuestWatch` setting only while you play, and puts your own value back when you turn suppression off, `/reload`, log out or disable the addon.
- Manual tracking works as before, and quests you already track are left alone.
- `/qlh test` runs an in-game self-test without changing your tracked quests.

**Bulk tracking (QLH-002)**

- **Track All Quests** bar above the quest list, with an `N / M tracked` count and one checkbox for the whole log.
- A checkbox on each zone line, lined up with the one on the bar.
- Checkboxes show an empty box (none tracked), a gold dash (some) or a gold checkmark (all). Clicking an empty box tracks everything it covers; clicking a dash or checkmark untracks it.
- Quests are tracked in log order up to the game's limit of 25, with one message if some are left out. Nothing is untracked to make room.
- Collapsed zones are included and stay collapsed.
- While searching, the bar reads **Matching Quests** with `N / M matching`, and only matching quests are changed.
- Tooltips explain what each click will do.
- Quest rows are not modified, so row addons such as Spoken are not interfered with.
