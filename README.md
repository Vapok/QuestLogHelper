<img src="https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-Logo.png" alt="QuestLogHelper logo" width="160">

# QuestLogHelper

You decide which quests are tracked. QuestLogHelper stops the game from tracking new quests on its own, and lets you track or untrack quests in bulk or by filter from the Quest Log.

![Quest Tracking Filters bar with the filter menu open](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-FilterMenu.png)

*The **Quest Tracking Filters** bar with its `5 / 14 tracked` counter, a checkbox on each zone line, and the filter menu that opens when you hover the funnel icon.*

## What it does

### Stops quests from tracking themselves

- Newly accepted quests are not tracked.
- Making progress on an objective doesn't start tracking that quest either.
- Tracking a quest by hand always works.
- Installing the addon, logging in or reloading doesn't change which quests you already track.

This is on by default. If you want the game to auto-track again, check **Auto-Track Quests** (it starts unchecked) in the Quest Log gear menu or under **Options → AddOns → QuestLogHelper**, or type `/qlh autotrack on`. All three change the same setting, which applies to your whole account.

![Quest Log gear menu with Show Quest Objectives and Auto-Track Quests](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-GearMenu.png)

*The Quest Log gear menu, with **Auto-Track Quests** below the game's own **Show Quest Objectives**.*

Under the hood, the addon sets the hidden game setting `autoQuestWatch` to `0` only while you're playing, and only while Auto-Track Quests is unchecked or a quest filter is checked. Your own value is put back when neither applies, and also at logout, `/reload`, or when you disable the addon (which takes effect on reload). If Auto-Track Quests is still unchecked at your next login, the addon sets it to `0` again.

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

Hover over the funnel icon next to the **All Quests** checkbox to open the filter menu, then check the kinds of quests you want tracked.

| Filter | Which quests match |
|---|---|
| **Completed** | Quests ready for turn-in (`?`), including delivery quests with no objectives. Failed quests never match |
| **Green**, **Yellow**, **Orange**, **Red** | Quests with that title colour in the Quest Log. Grey quests match none of these |
| **Below Level** | Quests with a level lower than yours, whatever their colour |

- **Filters replace your tracking:** while a filter is checked, matching quests are tracked and all other quests are untracked.
- **They keep up as you play:** a quest that starts matching (for example, you finish it, accept it or level up) is tracked, and one that stops matching is untracked. While a filter is checked, this also decides what happens to newly accepted quests, whether Auto-Track Quests is on or off.
- **Unchecking:** if other filters are still checked, your tracking is updated to match them. Unchecking the last one untracks the quests that match it, including any you had tracked before checking it, and leaves the rest alone.
- **Tracked quest limit:** matches are tracked in log order up to 25. You get a chat message if some don't fit, and those are tracked as slots free up.
- **Collapsed zones and searching:** collapsed zones are included and stay collapsed. While searching, checking or unchecking a filter only changes quests that match the search. Automatic updates still cover the whole log.
- **Taking over by hand:** if you change tracking yourself (a single quest, a zone checkbox or the **All Quests** checkbox), all filters turn off. Your click works as usual, your other tracked quests stay as they are, and a notice appears in chat. A tracking change made by another addon also turns filters off.
- **Not saved between sessions:** filters start unchecked after you log in, `/reload` or switch characters. Your tracked quests aren't changed when that happens.

## Options

Open **Options → AddOns → QuestLogHelper**. Both settings apply to your whole account.

| Setting | What it does |
|---|---|
| **Auto-Track Quests** | The same setting as the gear menu item and `/qlh autotrack`. Unchecked by default |
| **Filter Mode: OR** (default) | A quest matches if it meets *any* checked filter. For example, Completed plus Green tracks everything that is completed or green |
| **Filter Mode: AND** | A quest matches only if it meets *every* checked filter. For example, Completed plus Below Level tracks only completed quests below your level. A quest has only one colour, so two colour filters together never match anything |

Switching Filter Mode turns all filters off and prints a notice in chat. Your tracked quests stay as they are.

![QuestLogHelper options panel with the Filter Mode tooltip](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-Options.png)

*The options panel, with **Auto-Track Quests**, **Filter Mode** and its tooltip.*

## Slash commands

| Command | What it does |
|---|---|
| `/qlh` | Shows whether Auto-Track Quests is on or off, and lists the commands |
| `/qlh autotrack on` | Lets the game auto-track quests as it normally would |
| `/qlh autotrack off` | Stops quests from auto-tracking (the default) |
| `/qlh test` | Runs a self-test and prints the results. It doesn't change your tracked quests, filters or settings |

## Installation

**CurseForge App**

1. Choose your World of Warcraft: Forever installation.
2. Search for **QuestLogHelper** and click **Install**.

**Manual**

1. Download the zip from [CurseForge](https://www.curseforge.com/wow/addons/questloghelper).
2. Extract it into `World of Warcraft/_forever_/Interface/AddOns/`. You should end up with `_forever_/Interface/AddOns/QuestLogHelper/QuestLogHelper.toc`.
3. Restart the game, and make sure QuestLogHelper is enabled in the AddOns list.

## FAQ and troubleshooting

**The game crashed, I removed the addon, and now quests never auto-track. How do I fix it?**
This can only happen if the game crashes while the addon is holding auto-tracking off (Auto-Track Quests unchecked, or a filter checked) and you then uninstall the addon without logging in again. Type this in chat once to restore the default auto-tracking:

```
/console autoQuestWatch 1
```

**Do I need to do anything before disabling or uninstalling the addon?**
No. Your own setting is put back when you log out or reload.

**I typed `/console autoQuestWatch 1` and it switched back to 0.**
That's expected while Auto-Track Quests is unchecked or a filter is checked. To let the game auto-track, check **Auto-Track Quests** (in the gear menu or options panel, or with `/qlh autotrack on`) and uncheck your filters.

**I checked a filter and some of my quests were untracked.**
That's how filters work: only matching quests stay tracked while a filter is checked.

**My filters turned themselves off.**
They clear when you or another addon changes tracking, when you switch Filter Mode, and when you log in, `/reload` or switch characters. Check them again when you want them back.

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
