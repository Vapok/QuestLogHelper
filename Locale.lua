local addonName, core = ...

-- All user-facing strings. Copy follows ux_design_spec.md sections 6 and 6.1.
local L = {}
core.L = L

L.CHAT_PREFIX = "|cffffd100QuestLogHelper:|r "

-- Gear menu row (checked = Auto-Track ON)
L.GEAR_LABEL = "Auto-Track Quests"
L.GEAR_TOOLTIP_TITLE = "Auto-Track Quests"
L.GEAR_TOOLTIP_UNCHECKED_STATE = "Unchecked: accepting a quest or progressing an objective will not track it."
L.GEAR_TOOLTIP_UNCHECKED_NOTE = "Manual tracking always works. Quests you already track are not changed."
L.GEAR_TOOLTIP_UNCHECKED_ACTION = "Click to allow automatic tracking."
L.GEAR_TOOLTIP_CHECKED_STATE = "Checked: the game may track quests when you accept them or progress an objective, as it would without this addon."
L.GEAR_TOOLTIP_CHECKED_NOTE = "Quests you already track are not changed."
L.GEAR_TOOLTIP_CHECKED_ACTION = "Click to stop automatic tracking."
L.GEAR_TOOLTIP_FOOTER = "QuestLogHelper \226\128\162 account-wide \226\128\162 /qlh"
L.GEAR_TOOLTIP_UNAVAILABLE = "Unavailable on this client."

-- /qlh
L.STATUS_OFF = "Auto-Track Quests is OFF."
L.STATUS_ON = "Auto-Track Quests is ON."
L.SET_OFF = "Auto-Track Quests is OFF. New quests and objective progress will not be tracked."
L.SET_ON = "Auto-Track Quests is ON. The game's normal tracking behaviour applies."
L.UNAVAILABLE_SUFFIX = " (unavailable on this client)"
L.UNAVAILABLE_FAIL = "FAIL: autoQuestWatch CVar unavailable; auto-track suppression inactive"
-- "||" renders as a single "|" in chat.
L.USAGE = "/qlh autotrack on||off, /qlh test"

-- /qlh test
L.TEST_PASS = "PASS"
L.TEST_WARN = "WARN"
L.TEST_FAIL = "FAIL"
L.TEST_RESULT = "%s: %s"
L.TEST_SUMMARY = "QuestLogHelper self-test: %d passed, %d warnings, %d failed."
L.TEST_NOT_LOADED = "Self-test is not available."
L.TEST_DB_SHAPE = "Saved settings are valid"
L.TEST_CVAR_EXISTS = "autoQuestWatch CVar exists"
L.TEST_CVAR_SCOPE = "autoQuestWatch scope: account=%s, character=%s"
L.TEST_CVAR_CONSISTENT = "autoQuestWatch matches the Auto-Track setting"
L.TEST_GEAR_MENU = "Gear menu row is registered"
L.TEST_WATCH_CAP = "Tracked quest limit is readable (%s)"
L.TEST_GLOBALS = "Only the expected globals exist"
L.TEST_WATCHES_UNCHANGED = "Tracked quests are unchanged"
