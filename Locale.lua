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
L.TEST_SKIP = "SKIP"
L.TEST_BULK_HOOKS = "Bulk tracking hooks are installed"
L.TEST_STRIP = "Header strip and global control are built as designed"
L.TEST_LAYOUT = "Quest log layout offsets are applied exactly once"
L.TEST_GEOMETRY = "Header strip fits and the checkboxes form one column"
L.TEST_STRIP_TEXT = "Header strip text matches the quest log"
L.TEST_ZONE_PARITY = "One zone control per visible zone header (%s headers, %s controls)"
L.TEST_QUEST_COUNT = "Enumerated quests match the quest log (%s enumerated, %s reported)"
L.TEST_COLLAPSED = "Collapsed zones are enumerated (%s collapsed)"
L.TEST_COLLAPSED_ZONE = "Collapsed zone %s: %d trackable quests enumerated"
L.TEST_MODEL = "Tracking model self-check"

-- Bulk tracking (QLH-002). Copy follows ux_design_spec.md section 5 and
-- AD-02 sections 8.5 and 11.

-- Header strip
L.STRIP_TITLE = "Track All Quests"
L.STRIP_TITLE_SEARCH = "Matching Quests"
L.STRIP_COUNT = "%d / %d tracked"
L.STRIP_COUNT_SEARCH = "%d / %d matching"

-- Tooltip titles (zone tooltips use the zone name)
L.GLOBAL_TITLE = "All Quests"
L.GLOBAL_TITLE_SEARCH = "Matching Quests"

-- Count lines: tracked, total
L.COUNT_LINE = "%d of %d tracked"
L.COUNT_LINE_ZONE = "%d of %d tracked in this zone"
L.COUNT_LINE_SEARCH = "%d of %d matching |4quest:quests; tracked"
L.COUNT_LINE_SEARCH_ZONE = "%d of %d matching |4quest:quests; tracked in this zone"

-- Action lines
L.ACTION_TRACK_ALL = "Click to track all %d quests."
L.ACTION_TRACK_ONE = "Click to track 1 quest."
L.ACTION_TRACK_ZONE = "Click to track this zone's quests."
L.ACTION_TRACK_SEARCH = "Click to track all matching quests."
L.ACTION_TRACK_SEARCH_ZONE = "Click to track matching quests in this zone."
L.ACTION_UNTRACK_ALL = "Click to untrack all quests."
L.ACTION_UNTRACK_ZONE = "Click to untrack this zone's quests."
L.ACTION_UNTRACK_SEARCH = "Click to untrack matching quests."
L.ACTION_UNTRACK_SEARCH_ZONE = "Click to untrack matching quests in this zone."
L.ACTION_SECOND_CLICK = "Click a second time to track all."
L.ACTION_SECOND_CLICK_ZONE = "Click a second time to track them all."
L.ACTION_SECOND_CLICK_SEARCH = "Click a second time to track all matches."
L.SEARCH_NOTE = "Search active: quests hidden by the search will not change."

-- Tracked quest limit
L.CAP_ORDER = "Click to track quests in log order."
L.CAP_ROOM = "Tracked quest limit: only %d more can be tracked."
L.CAP_FULL = "Tracked quest limit (%d) reached. Untrack a quest first."
L.CAP_MSG = "QuestLogHelper: Tracked quest limit (%d) reached. Added %d; %d left untracked."

-- Disabled reasons
L.EMPTY_LOG = "Your quest log is empty."
L.NO_MATCH = "No quests match your search."
L.NO_MATCH_HINT = "Clear the search to use this control."
L.ZONE_NONE_TRACKABLE = "No quests here can be tracked."
L.COMBAT_1 = "Bulk tracking is unavailable in combat."
L.COMBAT_2 = "It returns when combat ends."
L.NO_UNTRACK = "Untracking is not available right now." -- New Player Experience

-- Logged once if the quest log does not look as expected
L.BULK_UNAVAILABLE = "Bulk tracking controls are unavailable on this client."
L.STRIP_UNAVAILABLE = "The Track All Quests bar is unavailable; zone controls still work."

-- Quest filters (QLH-003). Copy follows AD-03 sections 11.1 and 11.5.
L.FILTER_NAME_COMPLETED = "Completed"
L.FILTER_NAME_GREEN = "Green"
L.FILTER_NAME_YELLOW = "Yellow"
L.FILTER_NAME_ORANGE = "Orange"
L.FILTER_NAME_RED = "Red"
L.FILTER_NAME_BELOW = "Below Level"

-- Filter menu. Copy follows AD-03 sections 11.1 to 11.3.
L.FILTER_DEF_COMPLETED = "Quests ready for turn-in (?), including delivery quests. Failed quests never match."
L.FILTER_DEF_GREEN = "Quests with a green title in the quest log."
L.FILTER_DEF_YELLOW = "Quests with a yellow title in the quest log."
L.FILTER_DEF_ORANGE = "Quests with an orange title in the quest log."
L.FILTER_DEF_RED = "Quests with a red title in the quest log."
L.FILTER_DEF_BELOW = "Quests below your level (%d), whatever their colour."
L.FILTER_TITLE = "Quest Filters"
L.FILTER_COMBAT_1 = "Quest filters cannot be changed in combat."
L.FILTER_COMBAT_2 = "Pending filter updates apply when combat ends."

-- Chat window messages; core:Print adds the addon prefix.
L.FILTERS_CLEARED_MANUAL = "Quest filters cleared by your tracking change. No other quests were changed."
L.FILTERS_CLEARED_MODE = "Filter Mode changed. Quest filters cleared; tracked quests were not changed."
L.FILTER_CAP_MSG = "Tracked quest limit (%d) reached. Added %d; %d left untracked."
L.FILTER_REACTIVE_CAP_MSG = "Tracked quest limit (%d) reached. Filter matches are waiting for a free slot."
