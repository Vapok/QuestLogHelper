local addonName, core = ...

-- All user-facing strings. Copy follows ux_design_spec.md sections 6 and 6.1.
local L = {}
core.L = L

L.CHAT_PREFIX = "|cffffd100QuestLogHelper:|r "

-- Gear menu row (checked = Auto-Track ON)
L.GEAR_LABEL = "Auto-Track Quests"
L.GEAR_TOOLTIP_TITLE = "Auto-Track Quests"
L.GEAR_TOOLTIP_UNCHECKED_STATE = "Accepting or progressing a quest won't track it."
L.GEAR_TOOLTIP_UNCHECKED_ACTION = "Click to allow auto-tracking."
L.GEAR_TOOLTIP_CHECKED_STATE = "The game's normal auto-tracking applies."
L.GEAR_TOOLTIP_CHECKED_ACTION = "Click to stop auto-tracking."
L.GEAR_TOOLTIP_UNAVAILABLE = "Unavailable on this client."
L.GEAR_MODE_LABEL = "AND Filter Mode"
L.GEAR_MODE_OR_STATE = "Matching any checked filter."
L.GEAR_MODE_OR_ACTION = "Click to switch to AND."
L.GEAR_MODE_AND_STATE = "Matching every checked filter."
L.GEAR_MODE_AND_ACTION = "Click to switch to OR."
L.GEAR_MODE_CLEARS = "Clears active filters."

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
L.TEST_GEAR_ROWS = "Gear menu rows match the saved settings"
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
-- Quest filters (QLH-003). Copy follows AD-03 section 11.6.
L.TEST_FILTER_API = "Quest filter client APIs exist"
L.TEST_FILTER_HOOKS = "Manual tracking hooks are installed"
L.TEST_FILTER_MODEL = "Filter model self-check (OR and AND)"
L.TEST_FILTER_ICON = "Filter icon fits the header strip"
L.TEST_FILTER_COUNTS = "Filter matches: %s"
L.TEST_OPTIONS = "Options panel is registered"
L.TEST_FILTER_STATE_UNCHANGED = "Filter state and settings are unchanged"
-- Grey and Exclude Dungeons (QLH-006). Copy follows AD-04 section 11.5.
L.TEST_FILTER_EXCLUDE = "Grey and Exclude Dungeons self-check (dungeon and raid tags)"
L.TEST_FILTER_EXCLUDED = "Dungeon or raid %d"
-- At Level above Below Level (QLH-010). Copy follows AD-07 section 6.1.
L.TEST_FILTER_LEVEL = "At Level and Below Level self-check (level pair)"

-- Shared tooltip lines (AD-06)
L.TIP_COMBAT = "Unavailable in combat."

-- Bulk tracking (QLH-002). Tooltip copy follows AD-06 (QLH-008).

-- Header strip
L.STRIP_TITLE = "Quest Tracking Filters"
L.STRIP_TITLE_SEARCH = "Matching Quests"
L.STRIP_COUNT = "%d / %d tracked"
L.STRIP_COUNT_SEARCH = "%d / %d matching"

-- Tooltip titles (zone tooltips use the zone name)
L.GLOBAL_TITLE = "All Quests"
L.GLOBAL_TITLE_SEARCH = "Matching Quests"

-- Count lines: tracked, total
L.COUNT_LINE = "%d of %d tracked"
L.COUNT_LINE_SEARCH = "%d of %d matching |4quest:quests; tracked"

-- Action lines
L.ACTION_TRACK_ALL = "Click to track all."
L.ACTION_UNTRACK_ALL = "Click to untrack all."
L.ACTION_SECOND_CLICK = "Click again to track all."
L.SEARCH_NOTE = "Searching: this click changes only matching quests."

-- Tracked quest limit
L.CAP_ORDER = "Click to track in log order."
L.CAP_ROOM = "Tracking limit (%d): room for %d more."
L.CAP_FULL = "Tracking limit (%d) reached. Untrack a quest first."
L.CAP_MSG = "QuestLogHelper: Tracked quest limit (%d) reached. Added %d; %d left untracked."

-- Disabled reasons
L.EMPTY_LOG = "Your quest log is empty."
L.NO_MATCH = "No quests match your search."
L.ZONE_NONE_TRACKABLE = "No quests here can be tracked."
L.NO_UNTRACK = "Untracking is not available right now." -- New Player Experience

-- Logged once if the quest log does not look as expected
L.BULK_UNAVAILABLE = "Bulk tracking controls are unavailable on this client."
L.STRIP_UNAVAILABLE = "The Track All Quests bar is unavailable; zone controls still work."

-- Quest filters (QLH-003). Tooltip copy follows AD-06 (QLH-008).
L.FILTER_NAME_COMPLETED = "Completed"
L.FILTER_NAME_GREY = "Grey"
L.FILTER_NAME_GREEN = "Green"
L.FILTER_NAME_YELLOW = "Yellow"
L.FILTER_NAME_ORANGE = "Orange"
L.FILTER_NAME_RED = "Red"
L.FILTER_NAME_AT = "At Level"
L.FILTER_NAME_BELOW = "Below Level"
L.FILTER_NAME_EXCLUDEDUNGEONS = "Exclude Dungeons"

-- Filter menu
L.FILTER_DEF_COMPLETED = "Quests ready to turn in."
L.FILTER_DEF_AT = "At your level (%d), any color."
L.FILTER_DEF_BELOW = "Below your level (%d), any color."
L.FILTER_DEF_EXCLUDEDUNGEONS = "Keeps dungeon and raid quests out of your filters."
L.FILTER_TITLE = "Quest Filters"

-- Filter icon tooltip
L.FILTER_NONE = "No filters active"
L.FILTER_EXCLUDE_WAITING = "Exclude Dungeons is waiting for a filter."
L.FILTER_EXCLUDING = "Excluding dungeon and raid quests."
L.FILTER_ACTIVE = "Active: %s"
L.FILTER_MODE_OR = "Filter Mode: OR"
L.FILTER_MODE_AND = "Filter Mode: AND"
L.FILTER_REPLACE_HINT = "Filters track matches and untrack the rest."
L.FILTER_FOLLOW = "Tracked quests follow your filters."
L.FILTER_AND_COLORS = "AND with two colors never matches any quest."

-- Menu item tooltips: action and following lines
L.FILTER_TIP_CHECK_FIRST = "Click to track matching quests and untrack the rest."
L.FILTER_TIP_OR_CHECK = "Click to also track matching quests and untrack the rest."
L.FILTER_TIP_AND_CHECK = "Click to track only quests matching every filter; untrack the rest."
L.FILTER_TIP_OR_UNCHECK = "Click to untrack quests matching only this filter."
L.FILTER_TIP_AND_UNCHECK = "Click to track quests matching your other filters."
L.FILTER_TIP_AND_REMAIN = "This can track more quests."
L.FILTER_TIP_UNCHECK_LAST = "Click to untrack all matching quests."
L.FILTER_TIP_LAST_NOTE = "No other quests change."
L.FILTER_TIP_AND_NARROW_AT = "Click to untrack quests at your level."
L.FILTER_TIP_AND_NARROW_BELOW = "Click to untrack quests below your level."

-- Menu item tooltips: notes
L.FILTER_TIP_NO_MATCH_SEARCH = "No quests in your search match."
L.FILTER_TIP_NO_MATCH_UNCHECKED = "No matches right now; later ones will be tracked."
L.FILTER_TIP_NO_MATCH_CHECKED = "No matches right now."
L.FILTER_TIP_AND_NO_MATCH = "No quest matches all these filters right now."
L.FILTER_TIP_CAP_WAITING = "Tracking limit (%d) reached; matches wait for free slots."
L.FILTER_TIP_CAP_WILL_LIMIT = "Tracking limit (%d): only some matches fit, in log order."

-- Exclude Dungeons tooltip
L.EXCLUDE_TIP_CHECK_IDLE = "Click to exclude them once a filter is checked."
L.EXCLUDE_TIP_WAITING = "Waiting for a filter."
L.EXCLUDE_TIP_UNCHECK_IDLE = "Click to stop excluding them."
L.EXCLUDE_TIP_CHECK = "Click to untrack dungeon and raid quests."
L.EXCLUDE_TIP_IN_EFFECT = "In effect."
L.EXCLUDE_TIP_UNCHECK = "Click to also track dungeon and raid matches."
L.EXCLUDE_TIP_NO_MATCH = "No dungeon or raid quests match your filters."
L.EXCLUDE_TIP_NO_MATCH_SEARCH = "No dungeon or raid quests in your search match."

-- Positive item tooltips while Exclude Dungeons is checked
L.FILTER_TIP_LAST_NOTE_EXCL = "No other quests change, including dungeon and raid quests."
L.FILTER_TIP_ONLY_EXCLUDED = "The only matches are excluded dungeon and raid quests."

-- Chat window messages; core:Print adds the addon prefix.
L.FILTERS_CLEARED_MANUAL = "Quest filters cleared by your tracking change. No other quests were changed."
L.FILTERS_CLEARED_MODE = "Filter Mode changed. Quest filters cleared; tracked quests were not changed."
L.FILTER_CAP_MSG = "Tracked quest limit (%d) reached. Added %d; %d left untracked."
L.FILTER_REACTIVE_CAP_MSG = "Tracked quest limit (%d) reached. Filter matches are waiting for a free slot."

-- Options panel. Tooltip copy follows AD-06 (QLH-008).
L.OPTIONS_CATEGORY = "QuestLogHelper"
L.OPT_MODE_LABEL = "Filter Mode"
L.MODE_OR = "OR"
L.MODE_AND = "AND"
L.OPT_MODE_TOOLTIP = "How checked quest filters combine.\n"
    .. "Changing this clears filters; tracked quests stay."
L.OPT_OR_TIP = "Match any checked filter."
L.OPT_AND_TIP = "Match every checked filter. Two colors never match."
L.OPT_AUTOTRACK_TIP = "Lets the game track quests you accept or progress."
L.OPT_AUTOTRACK_TIP_FILTERS = "Active quest filters override this setting."
L.OPTIONS_UNAVAILABLE = "The options panel is unavailable on this client; /qlh still works."

-- Abandon All (QLH-007). Copy follows AD-05 section 12.
L.ABANDON_ALL = "Abandon All"
L.ABANDON_MODE_AND = " (AND)"
L.ABANDON_MODE_OR = " (OR)"

-- Button tooltip. Tooltip copy follows AD-06 (QLH-008).
L.ABANDON_TIP_COUNT = "%d |4quest:quests; targeted"
L.ABANDON_TIP_MANUAL = "From your tracking checkboxes."
L.ABANDON_TIP_FILTERS = "From your filters: %s"
L.ABANDON_TIP_SEARCH = "Searching: only matching quests are targeted."
L.ABANDON_TIP_LEFT = "%d left out:"
L.ABANDON_TIP_LEFT_LINE = "  %d %s"
L.ABANDON_TIP_ITEMS = "Quests that destroy items ask one by one."
L.ABANDON_TIP_ACTION = "Click to review and confirm."
L.ABANDON_TIP_NATIVE = "Close the open abandon window first."

-- Summary dialog (copy follows AD-06 §7, QLH-008)
L.ABANDON_SUMMARY_TITLE = "Abandon All Quests"
L.ABANDON_SUMMARY_HEADLINE = "%d |4quest:quests; targeted"
L.ABANDON_SOURCE_MANUAL = "From your tracking checkboxes."
L.ABANDON_SOURCE_FILTERS = "From your filters: %s"
L.ABANDON_SOURCE_EXCLUDE = " \194\183 Exclude Dungeons"
L.ABANDON_SOURCE_SEARCH = "Only quests matching \"%s\" are targeted."
L.ABANDON_LEVEL_TITLE = "[%d] %s"
L.ABANDON_CUE_ITEMS = "asks separately"
L.ABANDON_CUE_COMPLETE = "Complete"
L.ABANDON_CUE_DUNGEON = "Dungeon"
L.ABANDON_CUE_RAID = "Raid"
L.ABANDON_NOTE_BATCH = "%d |4quest:quests; will be abandoned now."
L.ABANDON_NOTE_ITEMS = "%d |4quest that destroys items asks:quests that destroy items ask; you afterwards."
L.ABANDON_NOTE_ITEM_ONLY = "All %d quests destroy items and ask one by one.\nNothing is abandoned yet."
L.ABANDON_NOTE_ITEM_ONLY_ONE = "This quest destroys items and will ask first.\nNothing is abandoned yet."
L.ABANDON_NOTE_COMPLETE = "You will lose the rewards for %d completed |4quest:quests;."
L.ABANDON_NOTE_FINAL = "Quest progress is lost. This cannot be undone."
L.ABANDON_LEFT_HEADER = "Left in your log (%d)"
L.ABANDON_BUTTON_CONTINUE = "Continue"
L.ABANDON_BUTTON_CANCEL = "Cancel"

-- Left-out reasons: summary rows
L.ABANDON_REASON_COMPLETED = "Completed (protected). Check Completed to include."
L.ABANDON_REASON_CANNOT = "Cannot be abandoned."
L.ABANDON_REASON_DISABLED = "Disabled for this session."
L.ABANDON_REASON_DUNGEON = "Dungeon or raid (Exclude Dungeons)."
L.ABANDON_REASON_WAITING = "Waiting for quest data."

-- Reasons: short forms (tooltip and chat)
L.ABANDON_SHORT_COMPLETED = "completed (protected)"
L.ABANDON_SHORT_CANNOT = "cannot be abandoned"
L.ABANDON_SHORT_DISABLED = "disabled for this session"
L.ABANDON_SHORT_DUNGEON = "dungeon or raid"
L.ABANDON_SHORT_WAITING = "waiting for data"
L.ABANDON_SHORT_SKIP = "you chose Skip"
L.ABANDON_SHORT_NOT_TARGETED = "no longer targeted"
L.ABANDON_SHORT_GONE = "no longer in your log"
L.ABANDON_SHORT_NO_ITEMS = "items could not be determined"

-- Item dialog (copy follows AD-06 §7, QLH-008)
L.ABANDON_ITEM_TITLE = "Abandon Quest"
L.ABANDON_ITEM_POSITION = "Quest %d of %d"
L.ABANDON_ITEM_WARNING = "Abandoning will destroy:"
L.ABANDON_ITEM_LOADING = "Loading item name\226\128\166"
L.ABANDON_ITEM_UNKNOWN = "Items could not be determined."
L.ABANDON_ITEM_STATUS_LOADING = "Abandon unlocks when all item names load."
L.ABANDON_ITEM_STATUS_CHANGED = "Items changed. Check the list again."
L.ABANDON_ITEM_STATUS_UNKNOWN = "This quest will not be abandoned."
L.ABANDON_ITEM_STATUS_NONE = "No items will be destroyed."
L.ABANDON_ITEM_FOOTER = "Skip keeps this quest.\nStop (Esc) keeps this and all remaining."
L.ABANDON_BUTTON_ABANDON = "Abandon"
L.ABANDON_BUTTON_SKIP = "Skip"
L.ABANDON_BUTTON_STOP = "Stop"

-- Chat (core:Print adds the prefix)
L.ABANDON_RESULT = "Abandon All: %d abandoned, %d skipped, %d failed, %d not attempted."
L.ABANDON_RESULT_SKIPPED = "Skipped: %s (%s)"
L.ABANDON_RESULT_FAILED = "Failed, still in your log: %s"
L.ABANDON_RESULT_NOT_ATTEMPTED = "Not attempted: %s"
L.ABANDON_NATIVE_REFUSED = "Abandon All did not start: a Blizzard abandon window is open. Close it and try again."
L.ABANDON_NATIVE_STOPPED = "Abandon All stopped: a Blizzard abandon window opened. Remaining quests were kept."
L.ABANDON_INTERRUPTED = "Abandon All stopped: %s. Remaining quests were kept."
L.ABANDON_CLOSED = "Abandon All closed: %s. Nothing was abandoned."
L.ABANDON_WHY_FILTERS = "filters changed"
L.ABANDON_WHY_MODE = "Filter Mode changed"
L.ABANDON_WHY_CLOSED = "quest log closed"
L.ABANDON_WHY_COMBAT = "you entered combat"

-- /qlh test (QLH-007)
L.TEST_ABANDON_API = "Abandon client APIs exist"
L.TEST_ABANDON_MODEL = "Abandon targeting self-check (manual and filter modes)"
L.TEST_ABANDON_TARGETS = "Abandon All: %s mode, %d targeted, %d left out"
L.TEST_ABANDON_BUTTON = "Abandon All button matches its targets and layout"
L.TEST_ABANDON_RUN = "No Abandon All run is open"
L.TEST_ABANDON_SELECTION = "Selected quest and pending abandon are unchanged"
