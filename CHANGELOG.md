# Changelog

All notable changes to QuestLogHelper are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-04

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
