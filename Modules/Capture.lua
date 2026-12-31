local _, ns = ...
local type, ipairs, tostring, pcall, select = type, ipairs, tostring, pcall, select

local pending = {}
local pendingByKey = {}
local listeners = {}
local chatNotice
ns.unseen = 0

local MAX_MESSAGE, MAX_STACK, MAX_LOCALS = 1000, 4000, 2000

local NOTIFY_INTERVAL = 0.3

local function now() return time and time() or 0 end

local function safeString(value)
    if type(_G.issecretvalue) == "function" then
        local ok, secret = pcall(_G.issecretvalue, value)
        if ok and secret then return "<secret>" end
    end
    if value == nil then return nil end
    local ok, text = pcall(tostring, value)
    return ok and text or "?"
end

local function addonFromText(text)
    if type(text) ~= "string" then return nil end
    return text:match("[Aa]dd[Oo]ns[/\\]([^/\\]+)[/\\]")
end

local function normalizeKey(text)
    if type(text) ~= "string" then return "?" end
    return (text:gsub("0[xX]%x+", "0x..."))
end
ns.NormalizeErrorKey = normalizeKey

local function sortByLastDesc(a, b)
    return (a.last or 0) > (b.last or 0)
end

local function sortByAddonAsc(a, b)
    return a.addon < b.addon
end

local cachedSessionCount, cachedSessionId, cachedLogRef, cachedLogLen = 0, nil, nil, -1
local sessionCountDirty = true

local function invalidateSessionCount()
    sessionCountDirty = true
end

function ns.IsAddonMuted(addon)
    if type(addon) ~= "string" or addon == "" or addon == "?" then return false end
    local muted = ns.db and ns.db.mutedAddons
    return type(muted) == "table" and muted[addon] == true
end

function ns.SetAddonMuted(addon, state)
    if type(addon) ~= "string" or addon == "" or addon == "?" or not ns.db then return false end
    if type(ns.db.mutedAddons) ~= "table" then ns.db.mutedAddons = {} end
    ns.db.mutedAddons[addon] = state and true or nil
    invalidateSessionCount()
    if ns.RefreshWindow then ns.RefreshWindow() end
    return true
end

function ns.MutedAddons()
    local out = {}
    local muted = ns.db and ns.db.mutedAddons
    if type(muted) == "table" then
        for name, on in pairs(muted) do
            if on and type(name) == "string" and name ~= "" then
                out[#out + 1] = name
            end
        end
    end
    table.sort(out)
    return out
end

function ns.UnmuteAllAddons()
    if ns.db and type(ns.db.mutedAddons) == "table" then
        wipe(ns.db.mutedAddons)
    end
    invalidateSessionCount()
    if ns.RefreshWindow then ns.RefreshWindow() end
end

function ns.IsKeyIgnored(key)
    if type(key) ~= "string" or key == "" then return false end
    local ignored = ns.db and ns.db.ignoredKeys
    return type(ignored) == "table" and ignored[key] == true
end

function ns.SetKeyIgnored(key, state)
    if type(key) ~= "string" or key == "" or not ns.db then return false end
    if type(ns.db.ignoredKeys) ~= "table" then ns.db.ignoredKeys = {} end
    ns.db.ignoredKeys[key] = state and true or nil
    invalidateSessionCount()
    if ns.RefreshWindow then ns.RefreshWindow() end
    return true
end

function ns.IgnoredKeyCount()
    local ignored = ns.db and ns.db.ignoredKeys
    if type(ignored) ~= "table" then return 0 end
    local n = 0
    for _, on in pairs(ignored) do
        if on then n = n + 1 end
    end
    return n
end

function ns.ClearIgnoredKeys()
    if ns.db and type(ns.db.ignoredKeys) == "table" then
        wipe(ns.db.ignoredKeys)
    end
    invalidateSessionCount()
    if ns.RefreshWindow then ns.RefreshWindow() end
end

function ns.OnNewError(fn)
    listeners[#listeners + 1] = fn
end

local notifyQueued, lastNotify = false, -1

local function flushNotify()
    notifyQueued = false
    lastNotify = GetTime and GetTime() or 0
    for _, fn in ipairs(listeners) do pcall(fn) end
end

local function notify()
    if notifyQueued then return end
    local wait = NOTIFY_INTERVAL - ((GetTime and GetTime() or 0) - lastNotify)
    if wait <= 0 or not (C_Timer and C_Timer.After) then
        flushNotify()
        return
    end
    notifyQueued = true
    C_Timer.After(wait, flushNotify)
end

local function getLog()
    local log = _G.BayzUI_ErrorCatcherLog
    if type(log) ~= "table" then
        log = {}
        _G.BayzUI_ErrorCatcherLog = log
    end
    return log
end
ns.GetLog = getLog

local index, indexSession, indexLog = {}, nil, nil
local function findEntry(key, session)
    local log = getLog()
    if indexSession ~= session or indexLog ~= log then
        index, indexSession, indexLog = {}, session, log
        for _, e in ipairs(log) do
            if e.session == session and e.key then index[e.key] = e end
        end
    end
    local e = index[key]
    if e and e.session == session then return e end
    return nil
end

local function removeOldest(log)
    local oldest = 1
    for i = 2, #log do
        if (log[i].last or 0) < (log[oldest].last or 0) then oldest = i end
    end
    return table.remove(log, oldest)
end

local function prune(log)
    while #log > ns.MAX_ENTRIES do
        local e = removeOldest(log)
        if e and e.key and index[e.key] == e then index[e.key] = nil end
    end
end

ns.api = 1
local subscribers, subscriberCount = {}, 0
local rowIds = setmetatable({}, { __mode = "k" })
local nextRowId = 0
local lastSent = setmetatable({}, { __mode = "k" })
local waiting = setmetatable({}, { __mode = "k" })
local flushQueued, delivering = false, false
local queueFlush

local function rowView(entry, isNew)
    local id = rowIds[entry]
    if not id then
        nextRowId = nextRowId + 1
        id = nextRowId
        rowIds[entry] = id
    end
    return { kind = entry.kind, id = id, n = entry.count or 1, new = isNew and true or false, msg = entry.message,
        stack = entry.stack, addon = entry.addon, context = entry.context, session = entry.session, t = entry.last }
end

local function sendNow(entry, isNew)
    if delivering then

        waiting[entry] = true
        queueFlush()
        return
    end
    delivering = true
    lastSent[entry] = GetTime and GetTime() or 0
    waiting[entry] = nil
    for _, fn in pairs(subscribers) do pcall(fn, rowView(entry, isNew)) end
    delivering = false
end

local function flushWaiting()
    flushQueued = false
    local now = GetTime and GetTime() or 0
    local later = false
    local due = {}
    for entry in pairs(waiting) do
        if now - (lastSent[entry] or -10) >= 1 then due[#due + 1] = entry else later = true end
    end
    for _, entry in ipairs(due) do sendNow(entry, false) end
    if later then queueFlush() end
end

queueFlush = function()
    if flushQueued then return end
    if not (C_Timer and C_Timer.After) then return end
    flushQueued = true
    C_Timer.After(1, flushWaiting)
end

local function deliver(entry, isNew)
    if subscriberCount == 0 then return end
    local now = GetTime and GetTime() or 0
    if isNew or entry.kind == "blocked" or now - (lastSent[entry] or -10) >= 1 then
        sendNow(entry, isNew)
    else
        waiting[entry] = true
        queueFlush()
    end
end

function ns.Subscribe(id, fn)
    if fn == nil and type(id) == "function" then fn = id end
    if id == nil or type(fn) ~= "function" then return false end
    if subscribers[id] == nil then subscriberCount = subscriberCount + 1 end
    subscribers[id] = fn
    return true
end

function ns.Unsubscribe(id)
    if id ~= nil and subscribers[id] ~= nil then
        subscribers[id] = nil
        subscriberCount = subscriberCount - 1
    end
end

function ns.Session()
    return ns.db and ns.db.session or 0
end

function ns.SessionRows()
    local out = {}
    local session = ns.db and ns.db.session
    if not session then return out end
    for _, e in ipairs(getLog()) do
        if e.session == session then out[#out + 1] = rowView(e, false) end
    end
    return out
end

local function mergeEntry(old, entry)
    old.count = (old.count or 1) + (entry.count or 1)
    old.first = math.min(old.first or entry.first, entry.first)
    old.last = math.max(old.last or entry.last, entry.last)
    if entry.kind == "blocked" and entry.stack then
        old.stack, old.context = entry.stack, entry.context
    end
    if (not old.stack or old.stack == "") and entry.stack then old.stack = entry.stack end
    if (not old.locals or old.locals == "") and entry.locals then old.locals = entry.locals end
end

local function store(entry)
    if ns.IsAddonMuted(entry.addon) or ns.IsKeyIgnored(entry.key) then return end
    local log = getLog()
    local session = ns.db and ns.db.session or 0
    local old = findEntry(entry.key, session)
    if old then
        mergeEntry(old, entry)
        notify()
        deliver(old, false)
        return
    end
    entry.session = session
    log[#log + 1] = entry
    if indexSession == session and indexLog == log and entry.key then index[entry.key] = entry end
    prune(log)
    invalidateSessionCount()
    ns.unseen = ns.unseen + 1
    if chatNotice then pcall(chatNotice, entry) end
    notify()
    deliver(entry, true)
end

local function clip(text, maxLen)
    if not text or #text <= maxLen then return text end
    local stop = maxLen - 2
    while stop > 1 do
        local byte = text:byte(stop)
        if byte < 128 or byte >= 192 then break end
        stop = stop - 1
    end
    return text:sub(1, stop - 1) .. "..."
end

local function record(kind, message, stack, locals, addon, context)
    message = clip(safeString(message) or "?", MAX_MESSAGE)
    stack = stack and clip(safeString(stack), MAX_STACK) or nil
    local entry = {
        kind = kind,
        message = message,
        stack = stack,
        locals = locals and clip(safeString(locals), MAX_LOCALS) or nil,
        context = context and clip(safeString(context), MAX_LOCALS) or nil,
        addon = safeString(addon) or addonFromText(message) or addonFromText(stack) or "?",
        count = 1,
        first = now(),
        last = now(),
    }
    entry.key = kind .. "\001" .. normalizeKey(message)
    if ns.db then
        store(entry)
    elseif pendingByKey[entry.key] then
        mergeEntry(pendingByKey[entry.key], entry)
    else
        pending[#pending + 1] = entry
        pendingByKey[entry.key] = entry
        if #pending > ns.MAX_ENTRIES then pendingByKey[removeOldest(pending).key] = nil end
    end
end
ns.Record = record

local function countKnownError(message)
    local key = "error\001" .. normalizeKey(clip(safeString(message) or "?", MAX_MESSAGE))
    local old
    if ns.db then old = findEntry(key, ns.db.session or 0) else old = pendingByKey[key] end
    if not old or not old.stack or old.stack == "" then return false end
    if ns.IsAddonMuted(old.addon) or ns.IsKeyIgnored(old.key) then return true end
    if (not old.locals or old.locals == "") and type(debuglocals) == "function" then return false end
    old.count = (old.count or 1) + 1
    old.last = now()
    if ns.db then
        notify()
        deliver(old, false)
    end
    return true
end

local inHandler = false
local previousHandler
local outerHandler
local inChain = false

local function errorHandler(message, ...)

    if inHandler then return end
    inHandler = true
    if type(geterrorhandler) == "function" and geterrorhandler() ~= errorHandler then inChain = true end
    local okKnown, known = pcall(countKnownError, message)
    if not (okKnown and known) then
        local okStack, stack = pcall(debugstack, 3)
        local okLocals, locals = false, nil
        if type(debuglocals) == "function" then okLocals, locals = pcall(debuglocals, 4) end
        pcall(record, "error", message, okStack and stack or nil, okLocals and locals or nil)
    end

    if outerHandler then pcall(outerHandler, message, ...) end
    local result

    local padUI = ns.GamePad and ns.GamePad.IsActive and ns.GamePad.IsActive()
    if previousHandler and not padUI then
        local ok, value = pcall(previousHandler, message, ...)
        if ok then result = value end
    end
    inHandler = false
    return result
end

local function installHandler()
    if type(seterrorhandler) ~= "function" or type(geterrorhandler) ~= "function" then return end
    local current = geterrorhandler()
    if current == errorHandler or inChain then return end
    if previousHandler == nil then
        previousHandler = current
    elseif current ~= previousHandler then

        outerHandler = current
    end
    seterrorhandler(errorHandler)
end

installHandler()

function ns.Status()
    local active = inChain
    if not active and type(geterrorhandler) == "function" then
        local ok, current = pcall(geterrorhandler)
        active = ok and current == errorHandler
    end
    return { api = ns.api, handlerActive = active and true or false, dropped = 0, session = ns.db and ns.db.session or 0 }
end

local OWN_FILE = "BayzUI%-ErrorCatcher[/\\]Modules[/\\]Capture%.lua"
local function blockedStack()
    if type(debugstack) ~= "function" then return nil end
    local ok, stack = pcall(debugstack, 1)
    if not ok or type(stack) ~= "string" then return nil end
    local lines = {}
    for line in stack:gmatch("[^\n]+") do
        if not line:find(OWN_FILE) then lines[#lines + 1] = line end
    end
    if #lines == 0 then return nil end
    return table.concat(lines, "\n")
end

local CONTEXT_WINDOWS = { "MerchantFrame", "AuctionHouseFrame", "BankFrame", "MailFrame", "TradeFrame",
    "LootFrame", "GossipFrame", "QuestFrame", "ContainerFrameCombinedBags", "StaticPopup1" }
local function frameName(f)
    if type(f) ~= "table" then return nil end
    local ok, name = pcall(function()
        if type(f.GetDebugName) == "function" then return f:GetDebugName() end
        return f:GetName()
    end)
    name = ok and safeString(name) or nil
    if not name or name == "" then return nil end
    if #name > 200 then
        local start = #name - 199
        while start <= #name do
            local byte = name:byte(start)
            if byte < 128 or byte >= 192 then break end
            start = start + 1
        end
        name = "..." .. name:sub(start)
    end
    return name
end
local function blockedContext()
    local parts = {}
    local okC, combat = pcall(InCombatLockdown)
    parts[#parts + 1] = "combat=" .. ((okC and combat) and "yes" or "no")
    local shown = {}
    for _, name in ipairs(CONTEXT_WINDOWS) do
        local f = _G[name]
        if type(f) == "table" and type(f.IsShown) == "function" then
            local ok, visible = pcall(f.IsShown, f)
            if ok and visible == true then shown[#shown + 1] = name end
        end
    end
    if #shown > 0 then parts[#parts + 1] = "shown=" .. table.concat(shown, ",") end
    local focus
    if type(GetMouseFoci) == "function" then
        local ok, list = pcall(GetMouseFoci)
        if ok and type(list) == "table" then focus = list[1] end
    elseif type(GetMouseFocus) == "function" then
        local ok, f = pcall(GetMouseFocus)
        if ok then focus = f end
    end
    local mouse = frameName(focus)
    if mouse then parts[#parts + 1] = "mouse=" .. mouse end
    if type(SpellIsTargeting) == "function" then
        local ok, targeting = pcall(SpellIsTargeting)
        if ok and targeting == true then parts[#parts + 1] = "targeting" end
    end
    local pad = ns.GamePad and ns.GamePad.IsActive
    if pad then
        local ok, on = pcall(pad)
        if ok and on then parts[#parts + 1] = "gamepadUI" end
    end
    return table.concat(parts, " | ")
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "MACRO_ACTION_BLOCKED", "LUA_WARNING", "TOO_MANY_LUA_ERRORS", "PLAYER_REGEN_ENABLED" }) do
    pcall(frame.RegisterEvent, frame, event)
end

local pendingDisableTrigger, pendingBlockedAddon
local function sortRankingDesc(a, b)
    if a.hits ~= b.hits then return a.hits > b.hits end
    if a.unique ~= b.unique then return a.unique > b.unique end
    return (a.addon or "") < (b.addon or "")
end

-- everyAddon: leave the "only BayzUI" view setting out (who caused a warning does not depend on what is shown)
function ns.GetAddonRanking(scope, everyAddon)
    local byAddon = {}
    local db = ns.db
    local curSession = db and db.session or 0
    for _, entry in ipairs(getLog()) do
        local addon = entry.addon or "?"
        local include = false
        if scope == "current" or scope == true then
            include = (entry.session == curSession)
        elseif scope == "previous" then
            include = (curSession > 1 and entry.session == (curSession - 1))
        elseif scope == "all" then
            include = true
        else
            include = (db and db.showOlder) or (entry.session == curSession)
        end
        if include
            and (not ns.IsAddonMuted(addon))
            and (not ns.IsKeyIgnored(entry.key))
            and (everyAddon or not (db and db.onlyBayzUI) or addon:find("^BayzUI")) then
            local row = byAddon[addon]
            if not row then
                row = { addon = addon, unique = 0, hits = 0, blocked = 0, latest = 0 }
                byAddon[addon] = row
            end
            row.unique = row.unique + 1
            row.hits = row.hits + (tonumber(entry.count) or 1)
            if entry.kind == "blocked" then row.blocked = row.blocked + (tonumber(entry.count) or 1) end
            if (tonumber(entry.last) or 0) > row.latest then row.latest = tonumber(entry.last) or 0 end
        end
    end
    local out = {}
    for _, row in pairs(byAddon) do out[#out + 1] = row end
    table.sort(out, sortRankingDesc)
    return out
end

function ns.RecordDisableWarning(trigger, blockedAddon)
    if not ns.db then
        pendingDisableTrigger, pendingBlockedAddon = trigger or "TOO_MANY_LUA_ERRORS", blockedAddon
        return nil
    end
    local curRank = ns.GetAddonRanking("current", true)
    local prevRank = ns.GetAddonRanking("previous", true)
    local curTotal, prevTotal = 0, 0
    local topList = {}
    for i, row in ipairs(curRank) do
        curTotal = curTotal + row.hits
        if i <= 5 then
            topList[#topList + 1] = { addon = row.addon, hits = row.hits, unique = row.unique }
        end
    end
    for _, row in ipairs(prevRank) do prevTotal = prevTotal + row.hits end
    local rec = {
        trigger = safeString(trigger) or "TOO_MANY_LUA_ERRORS",
        time = now(),
        session = ns.db.session or 0,
        blockedAddon = blockedAddon,
        topAddon = curRank[1] and curRank[1].addon or nil,
        topHits = curRank[1] and curRank[1].hits or 0,
        topUnique = curRank[1] and curRank[1].unique or 0,
        totalHits = curTotal,
        prevSession = (ns.db.session or 0) > 1 and ((ns.db.session or 0) - 1) or 0,
        prevTopAddon = prevRank[1] and prevRank[1].addon or nil,
        prevTopHits = prevRank[1] and prevRank[1].hits or 0,
        prevTotalHits = prevTotal,
        top = topList,
    }
    ns.db.disableWarning = rec
    notify()
    return rec
end

function ns.GetDisableWarning()
    return ns.db and ns.db.disableWarning or nil
end

function ns.ClearDisableWarning()
    if ns.db then
        ns.db.disableWarning = nil
        flushNotify()
    end
end

if type(hooksecurefunc) == "function" and type(_G.StaticPopup_Show) == "function" then
    pcall(hooksecurefunc, "StaticPopup_Show", function(which, addonName)
        if type(_G.issecretvalue) == "function" and _G.issecretvalue(which) then return end
        if which == "TOO_MANY_LUA_ERRORS" then
            ns.RecordDisableWarning("POPUP:" .. which)
        elseif which == "ADDON_ACTION_FORBIDDEN" then
            -- this popup is about the one addon it names, however many errors the others have
            if type(_G.issecretvalue) == "function" and _G.issecretvalue(addonName) then addonName = nil end
            if type(addonName) ~= "string" or addonName == "" then addonName = nil end
            ns.RecordDisableWarning("POPUP:" .. which, addonName)
        end
    end)
end

frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if (...) == ns.ADDON_NAME then
            ns:InitDB()
            for _, entry in ipairs(pending) do store(entry) end
            pending, pendingByKey = {}, {}
            if pendingDisableTrigger then
                local trig, blocked = pendingDisableTrigger, pendingBlockedAddon
                pendingDisableTrigger, pendingBlockedAddon = nil, nil
                ns.RecordDisableWarning(trig, blocked)
            end
        end
        return
    end
    if event == "PLAYER_LOGIN" then
        installHandler()
        if ns.CreateLauncher then ns.CreateLauncher() end
        if ns.RegisterBlizzardOptions then ns:RegisterBlizzardOptions() end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        if ns.FlushCombatNotice then ns.FlushCombatNotice() end
        return
    end
    if event == "TOO_MANY_LUA_ERRORS" then
        ns.RecordDisableWarning("TOO_MANY_LUA_ERRORS")
        record("warning", "[TOO_MANY_LUA_ERRORS] Blizzard addon error threshold warning triggered", nil, nil)
        return
    end
    if event == "LUA_WARNING" then
        local parts = {}
        for i = 1, select("#", ...) do
            local value = select(i, ...)

            if type(value) == "string" then parts[#parts + 1] = safeString(value) end
        end
        record("warning", table.concat(parts, " "), nil, nil)
        return
    end

    local addonName, functionName = ...
    local text = string.format("[%s] %s: %s()", event, safeString(addonName) or "?", safeString(functionName) or "?")
    record("blocked", text, blockedStack(), nil, safeString(addonName), blockedContext())
end)

local function addonVersionOf(addonName)
    if type(addonName) ~= "string" or addonName == "" or addonName == "?" then return nil end
    local getter = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
    if type(getter) ~= "function" then return nil end
    local ok, ver = pcall(getter, addonName, "Version")
    if ok and not (type(_G.issecretvalue) == "function" and _G.issecretvalue(ver))
        and type(ver) == "string" and ver ~= "" and not ver:find("^@") then
        return ver
    end
    return nil
end

function ns.FormatMarkdownReport(entry)
    if type(entry) ~= "table" then return "" end
    local addon = entry.addon or "?"
    local addonVer = addonVersionOf(addon)
    local kindLabel = ns.L and ns:L("kind_" .. (entry.kind or "error")) or (entry.kind or "error")
    local wowVer, wowBuild, _, tocVer = "", "", "", ""
    if type(_G.GetBuildInfo) == "function" then
        local ok, v, b, _, t = pcall(_G.GetBuildInfo)
        if ok then
            wowVer = safeString(v) or ""
            wowBuild = safeString(b) or ""
            tocVer = safeString(t) or ""
        end
    end
    local locale = (type(_G.GetLocale) == "function" and safeString(_G.GetLocale())) or "unknown"
    local buildLine = wowVer ~= "" and string.format("%s (%s, TOC %s)", wowVer, wowBuild, tocVer) or "unknown"
    local headerAddon = addonVer and (addon .. " (v" .. addonVer .. ")") or addon
    local lines = {
        string.format("### [%s] %s", kindLabel, headerAddon),
        string.format("- **WoW Build**: %s | **Locale**: %s", buildLine, locale),
        string.format("- **Count**: x%d | **Session**: #%d", tonumber(entry.count) or 1, tonumber(entry.session) or 0),
    }
    if entry.context and entry.context ~= "" then
        lines[#lines + 1] = "- **Context**: " .. entry.context
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "**Message**"
    lines[#lines + 1] = "```lua"
    lines[#lines + 1] = entry.message or ""
    lines[#lines + 1] = "```"
    if entry.stack and entry.stack ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "**Stack Trace**"
        lines[#lines + 1] = "```lua"
        lines[#lines + 1] = entry.stack
        lines[#lines + 1] = "```"
    end
    if entry.locals and entry.locals ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "**Locals**"
        lines[#lines + 1] = "```lua"
        lines[#lines + 1] = entry.locals
        lines[#lines + 1] = "```"
    end
    return table.concat(lines, "\n")
end

local function matchesSearch(entry, needle)
    if not needle or needle == "" then return true end
    local addon = (entry.addon or ""):lower()
    if addon:find(needle, 1, true) then return true end
    local msg = (entry.message or ""):lower()
    if msg:find(needle, 1, true) then return true end
    if entry.stack and entry.stack:lower():find(needle, 1, true) then return true end
    if entry.context and entry.context:lower():find(needle, 1, true) then return true end
    return false
end

function ns.GetEntries(filter)
    local out = {}
    local db = ns.db
    if not db then return out end
    local wantKind = filter and filter.kind
    if wantKind == "all" or wantKind == "" then wantKind = nil end
    local wantAddon = filter and filter.addon
    if wantAddon == "all" or wantAddon == "" then wantAddon = nil end
    local needle = filter and type(filter.search) == "string" and filter.search:lower():gsub("^%s+", ""):gsub("%s+$", "") or nil
    if needle == "" then needle = nil end

    for _, entry in ipairs(getLog()) do
        local inSession = entry.session == db.session
        local addon = entry.addon or "?"
        if (db.showOlder or inSession)
            and (not ns.IsAddonMuted(addon))
            and (not ns.IsKeyIgnored(entry.key))
            and (not db.onlyBayzUI or addon:find("^BayzUI"))
            and (not wantKind or (entry.kind or "error") == wantKind)
            and (not wantAddon or addon == wantAddon)
            and matchesSearch(entry, needle) then
            out[#out + 1] = entry
        end
    end
    table.sort(out, sortByLastDesc)
    return out
end

function ns.GetKnownAddons()
    local counts = {}
    local db = ns.db
    if db then
        for _, entry in ipairs(getLog()) do
            local inSession = entry.session == db.session
            local addon = entry.addon or "?"
            if (db.showOlder or inSession)
                and (not ns.IsAddonMuted(addon))
                and (not ns.IsKeyIgnored(entry.key))
                and (not db.onlyBayzUI or addon:find("^BayzUI")) then
                counts[addon] = (counts[addon] or 0) + 1
            end
        end
    end
    local out = {}
    for name, count in pairs(counts) do
        out[#out + 1] = { addon = name, count = count }
    end
    table.sort(out, sortByAddonAsc)
    return out
end

function ns.SessionCount()
    if not ns.db then return 0 end
    local log = getLog()
    local session = ns.db.session
    if not sessionCountDirty and cachedSessionId == session and cachedLogRef == log and cachedLogLen == #log then
        return cachedSessionCount
    end
    local count = 0
    for _, entry in ipairs(log) do
        if entry.session == session and not ns.IsAddonMuted(entry.addon) and not ns.IsKeyIgnored(entry.key) then count = count + 1 end
    end
    cachedSessionCount, cachedSessionId, cachedLogRef, cachedLogLen = count, session, log, #log
    sessionCountDirty = false
    return count
end

function ns.SessionStats()
    local log = getLog()
    local stats = {
        sessionCount = 0,
        bayzuiCount = 0,
        topAddon = nil,
        topCount = 0,
        totalStored = #log,
        maxEntries = ns.MAX_ENTRIES or 300,
    }
    if not ns.db then return stats end
    local session = ns.db.session
    for _, entry in ipairs(log) do
        if entry.session == session and not ns.IsAddonMuted(entry.addon) and not ns.IsKeyIgnored(entry.key) then
            stats.sessionCount = stats.sessionCount + 1
            local addon = entry.addon or "?"
            if addon:find("^BayzUI") then
                stats.bayzuiCount = stats.bayzuiCount + 1
            end
        end
    end
    local top = ns.GetAddonRanking("current", true)[1]
    if top then stats.topAddon, stats.topCount = top.addon, top.hits end
    return stats
end

function ns.RemoveEntry(entry)
    local log = getLog()
    for i, e in ipairs(log) do
        if e == entry then table.remove(log, i) break end
    end
    if entry and entry.key and index[entry.key] == entry then index[entry.key] = nil end
    invalidateSessionCount()
    flushNotify()
end

function ns.ClearLog()
    wipe(getLog())
    index, indexSession = {}, nil
    invalidateSessionCount()
    if ns.db then ns.db.disableWarning = nil end
    ns.unseen = 0
    flushNotify()
end

function ns.MarkSeen()
    ns.unseen = 0
    flushNotify()
end

function ns.MakeTestError()
    C_Timer.After(0, function() error(ns:L("testError")) end)
end

local lastNotice, held = 0, 0
local combatNotice
chatNotice = function(entry)
    if not entry or not ns.db or not ns.db.chatNotice then return end

    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        if combatNotice then
            held = held + 1
        else
            combatNotice = entry
        end
        return
    end
    local t = GetTime and GetTime() or 0
    if t - lastNotice < 5 then
        held = held + 1
        return
    end
    lastNotice = t
    local first = (entry.message or ""):match("^[^\n]*") or ""
    first = clip(first, 120)
    local more = held > 0 and string.format(ns:L("noticeMore"), held) or ""
    held = 0
    ns.Print(string.format(ns:L("notice"), entry.addon or "?", first) .. more)
end

local function flushCombatNotice()
    local entry = combatNotice
    if not entry then return end
    combatNotice = nil
    lastNotice = -5
    chatNotice(entry)
end
ns.FlushCombatNotice = flushCombatNotice
