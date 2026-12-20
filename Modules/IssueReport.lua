local _, ns = ...
local type, ipairs, pcall = type, ipairs, pcall

local function isSecret(value)
    return type(_G.issecretvalue) == "function" and _G.issecretvalue(value) and true or false
end

local function plain(value)
    if isSecret(value) then return nil end
    return value
end

local function stripColors(text)
    if type(text) ~= "string" then return "" end
    return strtrim((text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
end

local ready = false

function ns.ShouldHideIssueReport()
    return ready and ns.db ~= nil and ns.db.hideIssueReport ~= false
end

local function migrateFromTooltip()
    local db = ns.db
    if not db or db.migratedIssueReport then return end
    db.migratedIssueReport = true
    local global = _G.BayzUI_TooltipDB
    if type(global) ~= "table" then return end
    local general = type(global.general) == "table" and global.general or nil
    local value = general and general.hideIssueReport
    local perChar = _G.BayzUI_TooltipPerCharDB
    if general and general.SavedVariablesPerCharacter and type(perChar) == "table" and type(perChar.general) == "table"
        and perChar.general.hideIssueReport ~= nil then
        value = perChar.general.hideIssueReport
    end
    if value == false then db.hideIssueReport = false end
end

local function isBugLine(text)
    if not text or text == "" then return false end
    local lower = string.lower(text)
    if lower:find("to submit an issue", 1, true)
        or lower:find("submit an issue for this", 1, true)
        or lower:find("to submit a bug", 1, true)
        or lower:find("issue report", 1, true)
        or lower:find("bug report", 1, true)
        or lower:match("^press .+ to submit") then
        return true
    end
    if (text:find("이슈", 1, true) or text:find("버그", 1, true) or text:find("오류", 1, true))
        and (text:find("제보", 1, true) or text:find("신고", 1, true)) then
        return true
    end
    return false
end

local reporterHooked = false
local reporterHiddenByUs = false

function ns.UpdateIssueReportState()
    local reporter = _G.PTR_IssueReporter
    if type(reporter) ~= "table" or type(reporter.Hide) ~= "function" then return end
    if not reporterHooked then
        reporterHooked = true
        if type(reporter.Show) == "function" then
            hooksecurefunc(reporter, "Show", function(self)
                if ns.ShouldHideIssueReport() then self:Hide() end
            end)
        end
        if reporter.HookScript then
            pcall(reporter.HookScript, reporter, "OnShow", function(self)
                if ns.ShouldHideIssueReport() then self:Hide() end
            end)
        end
    end
    if ns.ShouldHideIssueReport() then
        reporter:Hide()
        reporterHiddenByUs = true
    elseif reporterHiddenByUs then

        reporterHiddenByUs = false
        if type(reporter.Show) == "function" then pcall(reporter.Show, reporter) end
    end
end

local hiddenRows = setmetatable({}, { __mode = "k" })
local clearHooked = setmetatable({}, { __mode = "k" })

local function restoreRows(tip)
    local rows = tip and hiddenRows[tip]
    if not rows then return end
    hiddenRows[tip] = nil
    for _, row in ipairs(rows) do row:Show() end
end

local function hideRow(tip, row)
    row:SetText(nil)
    row:Hide()
    local rows = hiddenRows[tip]
    if not rows then
        rows = {}
        hiddenRows[tip] = rows
        if not clearHooked[tip] and tip.HasScript and tip:HasScript("OnTooltipCleared") then
            clearHooked[tip] = true
            tip:HookScript("OnTooltipCleared", restoreRows)
        end
    end
    rows[#rows + 1] = row
end

local UI_TOOLTIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "EmbeddedItemTooltip" }
local function isScreenTooltip(tip)
    if type(tip) ~= "table" then return false end
    if tip.IsForbidden and tip:IsForbidden() then return false end
    for _, name in ipairs(UI_TOOLTIPS) do
        if _G[name] == tip then return true end
    end
    local name = tip.GetName and plain(tip:GetName())
    if type(name) == "string" and name:lower():find("scan", 1, true) then return false end
    if type(tip.IsVisible) ~= "function" or not tip:IsVisible() then return false end
    if type(tip.GetNumPoints) == "function" and tip:GetNumPoints() == 0 then return false end
    return true
end

local cleaning = setmetatable({}, { __mode = "k" })

function ns.RemoveBugLine(tip, fromOnShow)
    if not ns.ShouldHideIssueReport() or not isScreenTooltip(tip) or cleaning[tip] then return end
    local tipName = tip.GetName and plain(tip:GetName())
    if type(tipName) ~= "string" or not tip.NumLines then return end
    local okLines, numLines = pcall(tip.NumLines, tip)
    if not okLines or isSecret(numLines) or type(numLines) ~= "number" or numLines < 2 then return end
    local changed = false
    for index = numLines, 2, -1 do
        local left = _G[tipName .. "TextLeft" .. index]
        local okRaw, raw
        if left and left.GetText then
            okRaw, raw = pcall(left.GetText, left)
        end
        if okRaw and not isSecret(raw) and type(raw) == "string" and raw ~= "" and isBugLine(stripColors(raw)) then
            hideRow(tip, left)
            changed = true
            local prev = _G[tipName .. "TextLeft" .. (index - 1)]
            if prev and prev.GetText then
                local okPrev, rawPrev = pcall(prev.GetText, prev)
                if okPrev and not isSecret(rawPrev) then
                    if rawPrev == nil or rawPrev == "" or rawPrev == " " then
                        hideRow(tip, prev)
                    end
                end
            end
        end
    end
    if changed and not fromOnShow and tip.IsShown and tip:IsShown() then
        cleaning[tip] = true
        pcall(tip.Show, tip)
        cleaning[tip] = nil
    end
end

local postCallHooked = false
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and TooltipDataProcessor.AllTypes then
    postCallHooked = pcall(TooltipDataProcessor.AddTooltipPostCall, TooltipDataProcessor.AllTypes, function(tip)
        ns.RemoveBugLine(tip, false)
    end)
end
if not postCallHooked then
    for _, tipName in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
        local tip = _G[tipName]
        if tip and tip.HookScript then
            tip:HookScript("OnShow", function(self) ns.RemoveBugLine(self, true) end)
        end
    end
end

local frame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ADDON_LOADED" }) do
    pcall(frame.RegisterEvent, frame, event)
end
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        migrateFromTooltip()
        ready = true
    end
    if not ready then return end
    ns.UpdateIssueReportState()
    if event ~= "ADDON_LOADED" and C_Timer and C_Timer.After then

        C_Timer.After(0.2, ns.UpdateIssueReportState)
        C_Timer.After(1.0, ns.UpdateIssueReportState)
    end
end)
