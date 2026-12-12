<img src="https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-Logo.png" alt="QuestLogHelper logo" width="160">

# QuestLogHelper

You decide which quests are tracked. QuestLogHelper lets you track or untrack quests in bulk or by filter from the Quest Log, and can stop the game from tracking new quests on its own if you turn **Auto-Track Quests** off. You can also abandon the quests you've checked or filtered, after confirming the list.

![Quest Log with the Abandon All button under the Quest Tracking Filters bar, the filter menu open with Exclude Dungeons and Green checked, and the funnel icon lit gold](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-FilterMenu-v1.3.png)

*The filter menu with **Exclude Dungeons** and **Green** checked, and the funnel icon lit gold. The green quests in Hillsbrad Foothills are tracked, the dungeon quests in City of Dalaran are skipped, and the **Abandon All** button is showing under the **Quest Tracking Filters** bar.*

## What it does

### Controls auto-tracking

**Auto-Track Quests** is on by default on a fresh install, the same as the game. While it's on and no filter is checked, the game auto-tracks as it normally would, and the addon leaves your game setting alone.

You can turn it off at any time: uncheck **Auto-Track Quests** in the Quest Log gear menu or under **Options → AddOns → QuestLogHelper**, or type `/qlh autotrack off`. All three change the same setting, which applies to your whole account.

**Upgrading from an earlier version?** Your saved setting is kept. Earlier versions started with Auto-Track Quests off, so if you want it on, check it in the gear menu or options panel, or type `/qlh autotrack on`.

While it's off:

- Newly accepted quests are not tracked.
- Making progress on an objective doesn't start tracking that quest either.
- Tracking a quest by hand always works.

Installing the addon, logging in or reloading doesn't change which quests you already track.

![Quest Log gear menu with Show Quest Objectives and Auto-Track Quests](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-GearMenu.png)

*The Quest Log gear menu, with **Auto-Track Quests** (turned off here) below the game's own **Show Quest Objectives**. This screenshot is from before the **AND Filter Mode** checkbox was added.*

The gear menu also has an **AND Filter Mode** checkbox directly below **Auto-Track Quests**. Checked means `AND`, unchecked means `OR` (the default). It's the same setting as **Filter Mode** in the options panel, and each one updates the other right away. Switching it works the same as in the options panel: if a filter is checked, all filters and **Exclude Dungeons** turn off and a notice appears in chat.

Under the hood, the addon sets the hidden game setting `autoQuestWatch` to `0` only while you're playing, and only while Auto-Track Quests is off or a quest filter is checked. Your own value is put back when neither applies, and also at logout, `/reload`, or when you disable the addon (which takes effect on reload). If Auto-Track Quests is still off at your next login, the addon sets it to `0` again.

### Tracks and untracks in bulk

- **Quest Tracking Filters bar:** sits above the quest list, shows `X / Y tracked`, and has the **All Quests** checkbox for the whole log, with the filter icon next to it.
- **Zone checkboxes:** each zone line has its own checkbox that only affects that zone. They line up in one column with the checkbox on the bar.

| Checkbox shows | Meaning | Clicking it |
|---|---|---|
| Empty box | Nothing is tracked | Tracks everything it covers |
| Gold dash | Some are tracked | Untracks everything it covers (click again to track all) |
| Gold checkmark | Everything is tracked | Untracks everything it covers |

- **Tracked quest limit:** the game allows 25 tracked quests. Quests are added in log order until you reach it, and you get one message saying how many were left out. Nothing is untracked to make room.
- **Collapsed zones:** they're included, and their checkboxes work without opening them.
- **Searching:** while you have text in the search box, the bar reads **Matching Quests** with `X / Y matching`, and the checkboxes only change quests that match. Everything else is left alone.
- **Other addons:** QuestLogHelper adds nothing to the quest rows, so it stays out of the way of row addons such as **Spoken**.

Hover over any of these checkboxes to see what a click will do.

![All Quests tooltip showing 14 of 14 tracked](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-Tooltip.png)

*The **All Quests** tooltip shows how many quests are tracked and what a click will do.*

### Tracks by filter

Hover over the funnel icon next to the **All Quests** checkbox to open the filter menu, then check the kinds of quests you want tracked. The menu has these rows, from top to bottom:

| Menu row | What it does |
|---|---|
| **Exclude Dungeons** | Not a filter on its own. Leaves dungeon and raid quests out of what your checked filters match, and out of **Abandon All** |
| **Completed** | Matches quests ready for turn-in (`?`), including delivery quests with no objectives. Failed quests never match |
| **Grey** | Matches quests with a grey (trivial) title in the Quest Log |
| **Green** | Matches quests with a green title |
| **Yellow** | Matches quests with a yellow title |
| **Orange** | Matches quests with an orange title |
| **Red** | Matches quests with a red title |
| **At Level** | Matches quests at your level, whatever their colour |
| **Below Level** | Matches quests with a level lower than yours, whatever their colour |

**Grey** works like the other colour filters. In `OR` mode you can check as many colours as you like, and a quest matches if it has any of them. In `AND` mode only one colour can be checked at a time, because a quest only has one colour. Clicking another colour unchecks the first and checks the new one. **Completed**, **At Level**, **Below Level** and **Exclude Dungeons** are left as they are. **Grey** and **Below Level** are separate checks: Grey looks at the title colour, and Below Level looks at the quest's level.

**At Level** and **Below Level** work as a pair. Check both and they count as one group that matches quests at your level or lower, in both `OR` and `AND` mode. That group is then combined with your other checked filters using your Filter Mode. For example, in `AND` mode, Green plus At Level plus Below Level tracks green quests at your level or lower. **Abandon All** counts the pair as one group too, so its list only shows `(AND)` or `(OR)` when two or more groups are checked.

#### Exclude Dungeons

- It excludes quests tagged `(Dungeon)` or `(Raid)`, including completed ones. Elite, Group and PvP quests are not excluded.
- It applies in both `OR` and `AND` mode. While a filter is checked, checking it untracks your dungeon and raid quests, and unchecking it tracks the ones that match your filters (up to the tracked quest limit).
- Checked on its own, it doesn't change your tracking. The funnel icon stays inactive, and it stays checked if you change tracking by hand or switch Filter Mode. It affects tracking as soon as you check a filter. **Abandon All** respects it even with no filter checked.
- If you uncheck your last filter, it stays checked, and your dungeon and raid quests are not changed.
- If a filter is checked when you change tracking by hand or switch Filter Mode, **Exclude Dungeons** is unchecked along with the filters.
- It resets when you `/reload` or relog.

#### How filters behave

- **Filters replace your tracking:** while a filter is checked, matching quests are tracked and all other quests are untracked.
- **They keep up as you play:** a quest that starts matching (for example, you finish it, accept it or level up) is tracked, and one that stops matching is untracked. While a filter is checked, this also decides what happens to newly accepted quests, whether Auto-Track Quests is on or off.
- **Unchecking:** if other filters are still checked, your tracking is updated to match them. Unchecking the last one untracks the quests that match it, including any you had tracked before checking it, and leaves the rest alone. With **Exclude Dungeons** checked, that doesn't include dungeon or raid quests.
- **Tracked quest limit:** matches are tracked in log order up to 25. You get a chat message if some don't fit, and those are tracked as slots free up.
- **Collapsed zones and searching:** collapsed zones are included and stay collapsed. While searching, checking or unchecking a filter only changes quests that match the search. Automatic updates still cover the whole log.
- **Taking over by hand:** if you change tracking yourself (a single quest, a zone checkbox or the **All Quests** checkbox) while a filter is checked, all filters and **Exclude Dungeons** turn off. Your click works as usual, your other tracked quests stay as they are, and a notice appears in chat. A tracking change made by another addon also turns filters off.
- **Not saved between sessions:** filters and **Exclude Dungeons** start unchecked after you log in, `/reload` or switch characters. Your tracked quests aren't changed when that happens.

### Abandons quests in bulk

An **Abandon All** button appears directly under the **Quest Tracking Filters** bar whenever at least one quest that can be abandoned is targeted. When nothing qualifies, the button is gone and takes up no space. Clicking it only opens a list to review.

**Abandoning a quest can't be undone**, so read the list before you confirm.

#### Which quests it targets

| You have | **Abandon All** targets |
|---|---|
| No filter checked | The quests checked for tracking, whether you used a quest's own checkbox, a zone checkbox or **All Quests** |
| One or more filters checked | Every quest matching your filters, tracked or not, including matches past the 25 tracked quest limit |

Collapsed zones are included in both cases. While you're searching, only quests that match the search are targeted. Hover over the button to see how many quests are targeted and how many are left out.

#### What it leaves alone

- **Completed (`?`) quests**, unless the **Completed** filter is checked. A completed quest you've only checked for tracking is protected. With **Completed** checked, matching completed quests can be abandoned and their rewards are lost.
- **Quests that can't be abandoned** and quests disabled for the session.
- **Dungeon and raid quests** while **Exclude Dungeons** is checked, with or without a filter. Quests whose data hasn't loaded yet are also held back until it arrives.

#### Confirming

Clicking the button opens the **Abandon All Quests** window. It lists every targeted quest by zone in a scrollable list, marks the ones that destroy items as **asks separately**, and shows anything left out with the reason. **Cancel** or `Esc` closes only this window (the World Map stays open) and nothing is abandoned.

Clicking **Abandon All** in the window abandons all the quests that don't destroy items in one go. If every targeted quest destroys items, the button reads **Continue** instead and abandons nothing by itself.

#### Quests that destroy items

These are asked about one at a time (**Quest 1 of 3**, and so on), with every item that will be destroyed listed by name. **Abandon** stays greyed out until all the item names have loaded. If the game can't say which items would be destroyed, **Abandon** stays unavailable for that quest. If a quest stops destroying items before you confirm it, the window says `No items will be destroyed.` and you still choose what to do.

| Button | What it does |
|---|---|
| **Abandon** | Abandons this quest and destroys the listed items |
| **Skip** | Keeps this quest and moves to the next one |
| **Stop** (or `Esc`) | Keeps this quest and all the remaining ones |

#### Safety and what happens afterwards

- The button is disabled in combat.
- It won't start while the game's own abandon quest popup is open, and it stops if that popup opens partway through.
- Entering combat, closing the Quest Log, opening a quest's details, or changing filters or Filter Mode cancels whatever is left. Quests already abandoned stay abandoned, and it doesn't resume later.
- Each quest is checked again just before it's abandoned. If it no longer qualifies, it's skipped.
- Your filters and **Exclude Dungeons** stay checked.
- Other addons that react to abandoned quests, such as **Spoken_Quests**, can still do their cleanup.
- A summary is printed to chat: how many quests were abandoned, skipped, failed or not attempted, followed by the names of any that weren't abandoned. Cancelling the first window prints nothing.

## Options

Open **Options → AddOns → QuestLogHelper**. Both settings apply to your whole account.

| Setting | What it does |
|---|---|
| **Auto-Track Quests** | The same setting as the gear menu item and `/qlh autotrack`. Checked by default on a fresh install |
| **Filter Mode: OR** (default) | A quest matches if it meets *any* checked filter. For example, Completed plus Green tracks everything that is completed or green. You can check several colours |
| **Filter Mode: AND** | A quest matches only if it meets *every* checked filter. For example, Completed plus Below Level tracks only completed quests below your level. A quest has only one colour, so only one colour can be checked at a time: clicking another colour replaces the one that was checked |

The gear menu's **AND Filter Mode** checkbox changes the same setting.

While a filter is checked, the filters decide whether newly accepted quests are tracked, whatever **Auto-Track Quests** says. **Exclude Dungeons** on its own doesn't override **Auto-Track Quests**.

Switching Filter Mode while a filter is checked turns all filters and **Exclude Dungeons** off and prints a notice in chat. Your tracked quests stay as they are. If **Exclude Dungeons** is the only box checked, it stays checked.

![QuestLogHelper options panel with the Filter Mode tooltip](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-Options.png)

*The options panel, with **Auto-Track Quests** turned off and the **Filter Mode** tooltip open. The tooltip text is shorter in the current version.*

## Slash commands

| Command | What it does |
|---|---|
| `/qlh` | Shows whether Auto-Track Quests is on or off, and lists the commands |
| `/qlh autotrack on` | Lets the game auto-track quests as it normally would (the default) |
| `/qlh autotrack off` | Stops quests from auto-tracking |
| `/qlh test` | Runs a self-test and prints the results. It doesn't abandon quests or change your tracked quests, filters or settings |

## Installation

**CurseForge App**

1. Choose your World of Warcraft: Forever installation.
2. Search for **QuestLogHelper** and click **Install**.

**Manual**

1. Download the zip from [CurseForge](https://www.curseforge.com/wow/addons/questloghelper).
2. Extract it into `World of Warcraft/_forever_/Interface/AddOns/`. You should end up with `_forever_/Interface/AddOns/QuestLogHelper/QuestLogHelper.toc`.
3. Restart the game, and make sure QuestLogHelper is enabled in the AddOns list.

## FAQ and troubleshooting

**How do I stop new quests from being tracked?**
Turn **Auto-Track Quests** off in the Quest Log gear menu or under **Options → AddOns → QuestLogHelper**, or type `/qlh autotrack off`.

**I updated the addon and Auto-Track Quests is still off.**
Upgrading keeps your saved setting, and earlier versions started with it off. Turn it on in the gear menu or options panel, or type `/qlh autotrack on`.

**The game crashed, I removed the addon, and now quests never auto-track. How do I fix it?**
This can only happen if the game crashes while the addon is holding auto-tracking off (Auto-Track Quests off, or a filter checked) and you then uninstall the addon without logging in again. Type this in chat once to restore the default auto-tracking:

```
/console autoQuestWatch 1
```

**Do I need to do anything before disabling or uninstalling the addon?**
No. Your own setting is put back when you log out or reload.

**I typed `/console autoQuestWatch 1` and it switched back to 0.**
That's expected while Auto-Track Quests is unchecked or a filter is checked. To let the game auto-track, check **Auto-Track Quests** (in the gear menu or options panel, or with `/qlh autotrack on`) and uncheck your filters.

**I checked a filter and some of my quests were untracked.**
That's how filters work: only matching quests stay tracked while a filter is checked.

**I checked Exclude Dungeons and nothing happened.**
To change your tracking, it needs a filter. Check at least one other row in the menu, such as **Completed** or a colour. On its own it only keeps dungeon and raid quests out of **Abandon All**.

**My filters turned themselves off.**
They clear when you or another addon changes tracking, when you switch Filter Mode, and when you log in, `/reload` or switch characters. Check them again when you want them back.

**I checked some quests but there's no Abandon All button.**
Nothing you've checked qualifies. A common reason is that the quests are completed, which are protected unless the **Completed** filter is checked. Quests that can't be abandoned, and dungeon or raid quests with **Exclude Dungeons** checked, don't count either.

**Can I undo Abandon All?**
No. You'd have to pick the quests up again where that's possible, and any progress is lost.

**I clicked an empty checkbox and not everything got tracked.**
You've reached the limit of 25 tracked quests. Untrack a few and try again.

**Why is the total on the bar different from `Quests: X/40`?**
The bar only counts quests that can be tracked from the log, so its number can be lower.

**A checkbox next to a zone or on the bar is greyed out.**
There's nothing for it to act on: your log is empty, your search has no matches, or the zone has no quests that can be tracked.

**Something looks wrong. What should I send?**
Run `/qlh test` and include the output in a [GitHub issue](https://github.com/Vapok/QuestLogHelper/issues), along with a screenshot and a list of other quest or map addons you're using.

## More

- [Changelog](https://github.com/Vapok/QuestLogHelper/blob/main/CHANGELOG.md)
- [Source code](https://github.com/Vapok/QuestLogHelper)
- Released under the [MIT License](https://github.com/Vapok/QuestLogHelper/blob/main/LICENSE).
