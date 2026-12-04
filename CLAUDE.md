# QuestLogHelper (`QuestLogHelper`)

Addon-specific domain rules and architecture invariants for **QuestLogHelper**, targeting **World of Warcraft: Forever (`1.60.1`, Interface `16001`, `AllowLoadGameType: standard, camelot`)**.

## Identity
- **Ticket Prefix**: `QLH` (branches: `feat/qlh-XXX-<slug>` or `fix/qlh-XXX-<slug>`)
- **GitHub Repo**: `Vapok/QuestLogHelper`
- **In-Game Self-Test**: `/qlh test`

## Conventions
- Never pollute `_G`; use the addon namespace table (`local addonName, core = ...`).
- Account for WoW Forever `"First Last"` character names and Midnight `12.1.5` UI engine APIs.
