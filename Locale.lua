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

-- Bulk tracking (QLH-002). Copy follows ux_design_spec.md section 5 and
-- AD-02 sections 8.5 and 11.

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
L.FILTER_NAME_GREY = "Grey"
L.FILTER_NAME_GREEN = "Green"
L.FILTER_NAME_YELLOW = "Yellow"
L.FILTER_NAME_ORANGE = "Orange"
L.FILTER_NAME_RED = "Red"
L.FILTER_NAME_BELOW = "Below Level"
L.FILTER_NAME_EXCLUDEDUNGEONS = "Exclude Dungeons"

-- Filter menu. Copy follows AD-03 sections 11.1 to 11.3.
L.FILTER_DEF_COMPLETED = "Quests ready for turn-in (?), including delivery quests. Failed quests never match."
L.FILTER_DEF_GREY = "Quests with a grey title in the quest log."
L.FILTER_DEF_GREEN = "Quests with a green title in the quest log."
L.FILTER_DEF_YELLOW = "Quests with a yellow title in the quest log."
L.FILTER_DEF_ORANGE = "Quests with an orange title in the quest log."
L.FILTER_DEF_RED = "Quests with a red title in the quest log."
L.FILTER_DEF_BELOW = "Quests below your level (%d), whatever their colour."
L.FILTER_DEF_EXCLUDEDUNGEONS = "Keeps dungeon and raid quests out of your filters, including completed ones. Elite, Group and PvP quests are not excluded."
L.FILTER_TITLE = "Quest Filters"
L.FILTER_COMBAT_1 = "Quest filters cannot be changed in combat."
L.FILTER_COMBAT_2 = "Pending filter updates apply when combat ends."

-- Filter icon tooltip
L.FILTER_NONE = "No filters active"
L.FILTER_EXCLUDE_WAITING = "Exclude Dungeons is checked and waiting for a filter."
L.FILTER_EXCLUDING = "Excluding dungeon and raid quests."
L.FILTER_ACTIVE = "Active: %s"
L.FILTER_MODE_OR = "Filter Mode: OR (match any checked filter)"
L.FILTER_MODE_AND = "Filter Mode: AND (match every checked filter)"
L.FILTER_HOVER_HINT = "Hover to choose which quests are tracked."
L.FILTER_REPLACE_HINT = "Checking a filter tracks matching quests and untracks all others."
L.FILTER_FOLLOW = "Tracked quests follow the active filters: new matches are tracked, quests that stop matching are untracked."
L.FILTER_AND_COLORS = "Warning: a quest has only one colour. In AND mode, two colour filters never match any quest."
L.FILTER_ICON_WAITING = "Tracked quest limit (%d) reached. Some matching quests are waiting."
L.FILTER_HINT_UNCHECK = "To clear, uncheck each filter. Unchecking the last one untracks its quests."
L.FILTER_HINT_MANUAL = "Or change any quest's tracking by hand: all filters clear and no other quest changes."
L.FILTER_HINT_UNCHECK_EXCL = "To clear, uncheck each filter. Unchecking the last one untracks its quests. Exclude Dungeons stays checked."
L.FILTER_HINT_MANUAL_EXCL = "Or change any quest's tracking by hand: every box clears and no other quest changes."
L.FILTER_OPTIONS_HINT = "Change Filter Mode in Options > AddOns > QuestLogHelper."
L.FILTER_OPTIONS_HINT_ACTIVE = "Change Filter Mode in Options > AddOns > QuestLogHelper. Changing it clears filters and keeps your tracked quests."

-- Menu item tooltips: action and following lines
L.FILTER_TIP_CHECK_FIRST = "Click to check: track matching quests and untrack all others."
L.FILTER_TIP_WHILE = "While checked, new matches are tracked and quests that stop matching are untracked."
L.FILTER_TIP_OR_CHECK = "Click to check: also track these quests (OR)."
L.FILTER_TIP_OR_RESULT = "Quests matching any checked filter are tracked; all others are untracked."
L.FILTER_TIP_AND_CHECK = "Click to check: narrow to quests that also match this filter (AND)."
L.FILTER_TIP_AND_RESULT = "Only quests matching every checked filter are tracked; all others are untracked."
L.FILTER_TIP_OR_UNCHECK = "Click to uncheck: untrack quests that match only this filter."
L.FILTER_TIP_OR_REMAIN = "Quests matching any other checked filter are tracked; all others are untracked."
L.FILTER_TIP_AND_UNCHECK = "Click to uncheck: widen to quests matching all your other checked filters (AND)."
L.FILTER_TIP_AND_REMAIN = "This can track more quests. All others are untracked."
L.FILTER_TIP_UNCHECK_LAST = "Click to uncheck: untrack the quests matching this filter."
L.FILTER_TIP_LAST_NOTE = "This is the last active filter. No other quest changes."
L.FILTER_TIP_INCLUDES_PRIOR = "Includes matching quests that were tracked before you checked it."

-- Menu item tooltips: notes
L.FILTER_TIP_NO_MATCH_SEARCH = "No quests matching your search match this filter."
L.FILTER_TIP_NO_MATCH_UNCHECKED = "No quests match right now. The filter stays checked and tracks later matches."
L.FILTER_TIP_NO_MATCH_CHECKED = "No quests match right now."
L.FILTER_TIP_AND_NO_MATCH = "No quest matches all of these filters together right now. The filters stay checked for later matches."
L.FILTER_TIP_SEARCH_1 = "Search active: this click changes only quests that match your search."
L.FILTER_TIP_SEARCH_2 = "Automatic updates still cover the whole log."
L.FILTER_TIP_CAP_WAITING = "Tracked quest limit (%d) reached. Some matches are waiting and are tracked in log order as slots free up."
L.FILTER_TIP_CAP_WILL_LIMIT = "Tracked quest limit (%d): not every match can be tracked. Quests fill in quest log order."

-- Exclude Dungeons tooltip. Copy follows AD-04 section 11.3.
L.EXCLUDE_TIP_CHECK_IDLE = "Click to check: it waits until you check a filter."
L.EXCLUDE_TIP_ALONE = "On its own it changes no quest tracking."
L.EXCLUDE_TIP_WAITING = "Checked, not in effect: waiting for a filter below."
L.EXCLUDE_TIP_UNCHECK_IDLE = "Click to uncheck."
L.EXCLUDE_TIP_CHECK = "Click to check: untrack dungeon and raid quests."
L.EXCLUDE_TIP_CHECK_RESULT = "Your checked filters will skip them."
L.EXCLUDE_TIP_IN_EFFECT = "In effect: dungeon and raid quests are excluded."
L.EXCLUDE_TIP_UNCHECK = "Click to uncheck: also track dungeon and raid quests that match your filters."
L.EXCLUDE_TIP_UNCHECK_RESULT = "Quests that match no checked filter stay untracked."
L.EXCLUDE_TIP_NO_MATCH = "No dungeon or raid quests match your filters right now."
L.EXCLUDE_TIP_NO_MATCH_SEARCH = "No dungeon or raid quests matching your search match your filters."

-- Positive item tooltips while Exclude Dungeons is checked
L.FILTER_TIP_EXCLUDING = "Exclude Dungeons is checked: dungeon and raid quests do not match."
L.FILTER_TIP_LAST_NOTE_EXCL = "This is the last active filter. Dungeon and raid quests are not changed, and Exclude Dungeons stays checked."
L.FILTER_TIP_ONLY_EXCLUDED = "Only dungeon or raid quests match this filter right now, and they are excluded."

-- Chat window messages; core:Print adds the addon prefix.
L.FILTERS_CLEARED_MANUAL = "Quest filters cleared by your tracking change. No other quests were changed."
L.FILTERS_CLEARED_MODE = "Filter Mode changed. Quest filters cleared; tracked quests were not changed."
L.FILTER_CAP_MSG = "Tracked quest limit (%d) reached. Added %d; %d left untracked."
L.FILTER_REACTIVE_CAP_MSG = "Tracked quest limit (%d) reached. Filter matches are waiting for a free slot."

-- Options panel. Copy follows AD-03 section 11.4.
L.OPTIONS_CATEGORY = "QuestLogHelper"
L.OPT_MODE_LABEL = "Filter Mode"
L.MODE_OR = "OR"
L.MODE_AND = "AND"
L.OPT_MODE_TOOLTIP = "Chooses how checked quest filters combine. The default is OR.\n"
    .. "Tracking is always Replace: while a filter is checked, matching quests are tracked and all others are untracked.\n"
    .. "Changing this turns all filters off. Tracked quests are not changed.\n"
    .. "Account-wide."
L.OPT_OR_TIP = "A quest matches if it meets any checked filter."
L.OPT_AND_TIP = "A quest matches only if it meets every checked filter. Two colour filters never match together."
L.OPT_AUTOTRACK_TIP_1 = "Unchecked (default): accepting a quest or progressing an objective will not track it."
L.OPT_AUTOTRACK_TIP_2 = "Checked: the game may track quests when you accept them or progress an objective, as it would without this addon."
L.OPT_AUTOTRACK_TIP_3 = "Manual tracking always works. Quests you already track are not changed."
L.OPT_AUTOTRACK_TIP_4 = "While a quest filter is checked (Exclude Dungeons alone does not count), the filters decide: newly accepted matches are tracked and non-matches are not, whatever this setting says."
L.OPT_AUTOTRACK_TIP_5 = "Same setting as the quest log gear menu and /qlh autotrack. Account-wide."
L.OPTIONS_UNAVAILABLE = "The options panel is unavailable on this client; /qlh still works."

-- Abandon All (QLH-007). Copy follows AD-05 section 12.
L.ABANDON_ALL = "Abandon All"
L.ABANDON_MODE_AND = " (AND)"
L.ABANDON_MODE_OR = " (OR)"

-- Button tooltip
L.ABANDON_TIP_COUNT = "%d |4quest:quests; targeted"
L.ABANDON_TIP_MANUAL = "From your tracking checkboxes."
L.ABANDON_TIP_FILTERS = "From your checked filters: %s."
L.ABANDON_TIP_EXCLUDE = "Dungeon and raid quests are excluded."
L.ABANDON_TIP_SEARCH = "Search active: only matching quests are targeted."
L.ABANDON_TIP_LEFT = "%d left out:"
L.ABANDON_TIP_LEFT_LINE = "  %d %s"
L.ABANDON_TIP_ITEMS = "Quests that destroy items are asked one at a time."
L.ABANDON_TIP_ACTION = "Click to review the list. Nothing is abandoned until you confirm."
L.ABANDON_TIP_COMBAT_1 = "Unavailable in combat."
L.ABANDON_TIP_COMBAT_2 = "You can abandon quests after combat."
L.ABANDON_TIP_NATIVE = "Close the open Blizzard abandon window first."

-- Summary dialog
L.ABANDON_SUMMARY_TITLE = "Abandon All Quests"
L.ABANDON_SUMMARY_HEADLINE = "%d |4quest:quests; targeted"
L.ABANDON_SOURCE_MANUAL = "From your tracking checkboxes (no filter checked)"
L.ABANDON_SOURCE_FILTERS = "From your filters: %s"
L.ABANDON_SOURCE_EXCLUDE = " \194\183 Exclude Dungeons"
L.ABANDON_SOURCE_SEARCH = "Search \"%s\" limits this list."
L.ABANDON_LEVEL_TITLE = "[%d] %s"
L.ABANDON_CUE_ITEMS = "asks separately"
L.ABANDON_CUE_COMPLETE = "Complete"
L.ABANDON_CUE_DUNGEON = "Dungeon"
L.ABANDON_CUE_RAID = "Raid"
L.ABANDON_NOTE_BATCH = "Abandon All abandons %d |4quest:quests; now."
L.ABANDON_NOTE_ITEMS = "%d |4quest destroys:quests destroy; items and will each ask you afterwards."
L.ABANDON_NOTE_ITEM_ONLY = "All %d targeted quests destroy items. Continue abandons nothing yet: each one asks you first."
L.ABANDON_NOTE_ITEM_ONLY_ONE = "The targeted quest destroys items. Continue abandons nothing yet: it asks you first."
L.ABANDON_NOTE_COMPLETE = "%d |4quest is:quests are; complete and not turned in. Rewards will be lost."
L.ABANDON_NOTE_FINAL = "Abandoned quests lose their progress. This cannot be undone."
L.ABANDON_LEFT_HEADER = "Left out (%d): these stay in your log"
L.ABANDON_BUTTON_CONTINUE = "Continue"
L.ABANDON_BUTTON_CANCEL = "Cancel"

-- Left-out reasons: summary rows
L.ABANDON_REASON_COMPLETED = "Completed, protected. Check Completed to abandon it."
L.ABANDON_REASON_CANNOT = "Cannot be abandoned."
L.ABANDON_REASON_DISABLED = "Disabled for this session."
L.ABANDON_REASON_DUNGEON = "Dungeon or raid quest (Exclude Dungeons)."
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

-- Item dialog
L.ABANDON_ITEM_TITLE = "Abandon Quest"
L.ABANDON_ITEM_POSITION = "Quest %d of %d"
L.ABANDON_ITEM_WARNING = "Abandoning this quest destroys:"
L.ABANDON_ITEM_LOADING = "Loading item name\226\128\166"
L.ABANDON_ITEM_UNKNOWN = "Items could not be determined."
L.ABANDON_ITEM_STATUS_LOADING = "Abandon unlocks once every item is named."
L.ABANDON_ITEM_STATUS_CHANGED = "The item list changed. Check it before accepting."
L.ABANDON_ITEM_STATUS_UNKNOWN = "This quest will not be abandoned."
L.ABANDON_ITEM_STATUS_NONE = "This quest no longer destroys any items." -- O-1: pending ux-designer sign-off
L.ABANDON_ITEM_FOOTER = "Skip keeps this quest. Stop (Esc) keeps it and all remaining ones."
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
