<img src="https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-Logo.png" alt="QuestLogHelper logo" width="160">

# QuestLogHelper

You decide which quests are tracked. QuestLogHelper stops the game from tracking new quests on its own, and lets you track or untrack quests in bulk from the Quest Log.

**For World of Warcraft: Forever** (client `1.60.1`, Interface `16001`)

**Download:** [QuestLogHelper on CurseForge](https://www.curseforge.com/wow/addons/questloghelper) (Project ID `1850638`)

![QuestLogHelper in-game Quest Log](https://raw.githubusercontent.com/Vapok/QuestLogHelper/main/Media/QuestLogHelper-InGame.png)

*The **Track All Quests** bar above the list, a checkbox on each zone line (empty, dash or checkmark), and the **Auto-Track Quests** item in the gear menu.*

## What it does

### Stops quests from tracking themselves

- Newly accepted quests are not tracked.
- Making progress on an objective doesn't start tracking that quest either.
- Tracking a quest by hand always works.
- Installing the addon, logging in or reloading doesn't change which quests you already track.

This is on by default. If you want the game to auto-track again, open the Quest Log gear menu and check **Auto-Track Quests** (it starts unchecked), or type `/qlh autotrack on`. The setting applies to your whole account.

Under the hood, the addon sets the hidden game setting `autoQuestWatch` to `0` only while you're playing. Your own value is put back when you turn suppression off, and also at logout, `/reload`, or when you disable the addon (which takes effect on reload). If suppression is still on at your next login, it is applied again.

### Tracks and untracks in bulk

- **Track All Quests bar:** sits above the quest list, shows `N / M tracked`, and has one checkbox for the whole log.
- **Zone checkboxes:** each zone line has its own checkbox that only affects that zone. They line up in one column with the checkbox on the bar.

| Checkbox shows | Meaning | Clicking it |
|---|---|---|
| Empty box | Nothing is tracked | Tracks everything it covers |
| Gold dash | Some are tracked | Untracks everything it covers (click again to track all) |
| Gold checkmark | Everything is tracked | Untracks everything it covers |

- **Tracked quest limit:** the game allows 25 tracked quests. Quests are added in log order until you reach it, and you get one message saying how many were left out. Nothing is untracked to make room.
- **Collapsed zones:** they're included, and their checkboxes work without opening them.
- **Searching:** while you have text in the search box, the bar reads **Matching Quests** with `N / M matching`, and the checkboxes only change quests that match. Everything else is left alone.
- **Other addons:** QuestLogHelper adds nothing to the quest rows, so it stays out of the way of row addons such as **Spoken**.

Hover over any of these checkboxes to see what a click will do.

## Slash commands

| Command | What it does |
|---|---|
| `/qlh` | Shows whether Auto-Track Quests is on or off, and lists the commands |
| `/qlh autotrack on` | Lets the game auto-track quests as it normally would |
| `/qlh autotrack off` | Stops quests from auto-tracking (the default) |
| `/qlh test` | Runs a self-test and prints the results. It doesn't change your tracked quests |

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
This can only happen if the game crashes while suppression is on and you then uninstall the addon without logging in again. Type this in chat once to restore the default auto-tracking:

```
/console autoQuestWatch 1
```

**Do I need to do anything before disabling or uninstalling the addon?**
No. Your own setting is put back when you log out or reload.

**I typed `/console autoQuestWatch 1` and it switched back to 0.**
That's expected while suppression is on. Use `/qlh autotrack on` or the gear menu item instead.

**I clicked an empty checkbox and not everything got tracked.**
You've reached the limit of 25 tracked quests. Untrack a few and try again.

**Why is the total on the bar different from `Quests: X/40`?**
The bar only counts quests that can be tracked from the log, so its number can be lower.

**A checkbox is greyed out.**
There's nothing for it to act on: your log is empty, your search has no matches, or the zone has no quests that can be tracked.

**Something looks wrong. What should I send?**
Run `/qlh test` and include the output in a [GitHub issue](https://github.com/Vapok/QuestLogHelper/issues), along with a screenshot and a list of other quest or map addons you're using.

## More

- [Changelog](https://github.com/Vapok/QuestLogHelper/blob/main/CHANGELOG.md)
- [Source code](https://github.com/Vapok/QuestLogHelper)
- Released under the [MIT License](https://github.com/Vapok/QuestLogHelper/blob/main/LICENSE).
