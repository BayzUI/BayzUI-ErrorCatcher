local _, ns = ...
local type, ipairs, tostring, pcall = type, ipairs, tostring, pcall

local UIKit = ns.UIKit
local WIDTH, HEIGHT = 880, 580
local MIN_W, MIN_H, MAX_W, MAX_H = 780, 480, 1280, 900
local LIST_WIDTH = 268

local window, launcher, optionsPanel, settingsWin
local selected
local markdownEntry
local rankingMode = false
local clearConfirmArmed = false
local clearConfirmToken = 0

-- the popup about one blocked addon names that addon; the "too many errors" warning names the noisiest one
local function warningSummary(warn)
    if warn.blockedAddon then
        return string.format(ns:L("warnBlocked"), tonumber(warn.session) or 0, warn.blockedAddon)
    end
    return string.format(ns:L("warnCur"), tonumber(warn.session) or 0,
        warn.topAddon or ns:L("kpi_none"), tonumber(warn.topHits) or 0, tonumber(warn.totalHits) or 0)
end

local function formatRankingReport()
    local lines = {}
    lines[#lines + 1] = "=== " .. ns:L("rankHeader") .. " ==="
    local rank = ns.GetAddonRanking and ns.GetAddonRanking() or {}
    if #rank == 0 then
        lines[#lines + 1] = ns:L("rankEmpty")
    else
        for i, row in ipairs(rank) do
            lines[#lines + 1] = string.format(ns:L("rankHitsLine"), i, row.addon or "?", row.hits or 0, row.unique or 0)
        end
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "=== " .. ns:L("warnHeader") .. " ==="
    local warn = ns.GetDisableWarning and ns.GetDisableWarning() or nil
    if not warn then
        lines[#lines + 1] = ns:L("warnNone")
    else
        lines[#lines + 1] = string.format(ns:L("warnTrigger"), warn.trigger or "?")
        lines[#lines + 1] = warningSummary(warn)
        if not warn.blockedAddon and (tonumber(warn.prevSession) or 0) > 0 then
            lines[#lines + 1] = string.format(ns:L("warnPrev"), tonumber(warn.prevSession) or 0,
                warn.prevTopAddon or ns:L("kpi_none"), tonumber(warn.prevTopHits) or 0, tonumber(warn.prevTotalHits) or 0)
        end
    end
    return table.concat(lines, "\n")
end
ns.FormatRankingReport = formatRankingReport
local filterState = { search = "", kind = "all", addon = "all" }
local KIND_FILTERS = { "all", "error", "blocked", "warning" }

local function rgba(c) return c[1], c[2], c[3], c[4] or 1 end
local function S() return ns.Style end

local function kindColor(entry)
    if entry.kind == "error" then return S().accent end
    return S().warning
end

local function clockText(t, entry)
    if not t or t == 0 or type(date) ~= "function" then return "" end
    if entry and ns.db and entry.session ~= ns.db.session then
        return date("%m/%d %H:%M:%S", t)
    end
    return date("%H:%M:%S", t)
end

local function fullText(entry)
    local parts = { entry.message or "" }
    if entry.stack and entry.stack ~= "" then
        parts[#parts + 1] = "\n---- " .. ns:L("stack") .. " ----\n" .. entry.stack
    end
    if entry.locals and entry.locals ~= "" then
        parts[#parts + 1] = "\n---- " .. ns:L("locals") .. " ----\n" .. entry.locals
    end
    if entry.context and entry.context ~= "" then
        parts[#parts + 1] = "\n---- " .. ns:L("context") .. " ----\n" .. entry.context
    end
    return table.concat(parts, "\n")
end

local function createRow(list)
    local row = CreateFrame("Button", nil, list, "BackdropTemplate")
    UIKit:ApplyBackdrop(row)
    row.bar = row:CreateTexture(nil, "ARTWORK")
    row.bar:SetPoint("TOPLEFT", 1, -1)
    row.bar:SetPoint("BOTTOMLEFT", 1, 1)
    row.bar:SetWidth(3)
    row.addon = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.addon:SetPoint("TOPLEFT", 10, -5)
    row.count = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.count:SetPoint("TOPRIGHT", -8, -6)
    row.msg = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.msg:SetPoint("BOTTOMLEFT", 10, 6)
    row.msg:SetJustifyH("LEFT")
    row.msg:SetTextColor(rgba(S().textMuted))
    row:SetScript("OnClick", function(self)
        selected = self.entry
        markdownEntry = nil
        rankingMode = false
        ns.RefreshWindow()
    end)
    row:SetScript("OnEnter", function(self) self.hover = true ns.PaintRow(self) end)
    row:SetScript("OnLeave", function(self) self.hover = false ns.PaintRow(self) end)
    return row
end

function ns.PaintRow(row)
    local isSelected = row.entry and row.entry == selected
    if ns.Skin then ns.Skin.Row(row, isSelected or row.hover) end
    if isSelected then
        row:SetBackdropColor(rgba(S().bgAccent))
        row:SetBackdropBorderColor(rgba(S().accent))
    elseif row.hover then
        row:SetBackdropColor(rgba(S().bgHover))
        row:SetBackdropBorderColor(rgba(S().border))
    else
        row:SetBackdropColor(rgba(S().bgSecondary))
        row:SetBackdropBorderColor(rgba(S().border))
    end
end

local function updateRow(row, entry)
    row.entry = entry
    local color = kindColor(entry)
    row.bar:SetColorTexture(rgba(color))
    local width = row:GetWidth() or 0
    if width < 100 then width = LIST_WIDTH - 12 end
    row.count:SetText(((entry.count or 1) > 1 and ("x" .. entry.count .. "  ") or "") .. clockText(entry.last, entry))
    ns.FitText(row.addon, entry.addon or "?", width - 30 - (row.count:GetStringWidth() or 60), 12, 9)
    row.addon:SetTextColor(rgba(color))
    local first = (entry.message or ""):match("^[^\n]*") or ""
    first = first:gsub("^.-[Aa]dd[Oo]ns[/\\][^/\\]+[/\\]", "")
    ns.FitText(row.msg, first, width - 18, 11, 11)
    ns.PaintRow(row)
end

local function createDetail(parent)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UIKit:ApplyBackdrop(box)
    box:SetBackdropColor(rgba(S().bgInput))
    box:SetBackdropBorderColor(rgba(S().border))
    if ns.Skin then ns.Skin.Card(box) end

    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -14, 8)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetTextColor(rgba(S().textBody))
    edit:SetWidth(400)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput and box.text then
            self:SetText(box.text)
            self:HighlightText()
        end
    end)
    edit:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local offset = scroll:GetVerticalScroll()
        local view = scroll:GetHeight()
        y = -y
        if y < offset then
            scroll:SetVerticalScroll(y)
        elseif y + height > offset + view then
            scroll:SetVerticalScroll(math.min(scroll:GetVerticalScrollRange(), y + height - view))
        end
    end)
    scroll:SetScrollChild(edit)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange()
        self:SetVerticalScroll(math.max(0, math.min(range, self:GetVerticalScroll() - delta * 40)))
    end)
    scroll:SetScript("OnSizeChanged", function(self, w) edit:SetWidth(math.max(50, w)) end)
    if ns.GamePad and ns.GamePad.AttachScrollFrameBar then
        box.scrollBar = ns.GamePad.AttachScrollFrameBar(scroll, {
            parent = box, anchor = box, rightOffset = -3, topOffset = -6, bottomOffset = 6, color = S().accent,
        })
    end
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() edit:SetFocus() end)

    function box:SetDetail(text)
        self.text = text or ""
        edit:SetText(self.text)
        edit:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
        if self.scrollBar then
            if C_Timer and C_Timer.After then C_Timer.After(0, function() self.scrollBar:Sync() end) else self.scrollBar:Sync() end
        end
    end
    function box:SelectAll()
        edit:SetFocus()
        edit:HighlightText()
    end
    box.edit = edit
    return box
end

local function sizeFilterChips()
    if not (window and window.kindChips) then return end
    local avail = LIST_WIDTH - (#KIND_FILTERS - 1) * 3
    local rawW, sum = {}, 0
    for idx, chip in ipairs(window.kindChips) do
        local text = ns:L("filter_" .. chip.kind)
        if chip.label.SetTextScale then chip.label:SetTextScale(1) end
        chip.label:SetText(text)
        local tw = (chip.label.GetUnboundedStringWidth and chip.label:GetUnboundedStringWidth())
            or chip.label:GetStringWidth() or 40
        local cw = math.max(44, math.ceil(tw) + 12)
        rawW[idx] = cw
        sum = sum + cw
    end
    local xCursor = 12
    for idx, chip in ipairs(window.kindChips) do
        local cw = sum > 0 and math.floor(rawW[idx] * avail / sum) or math.floor(avail / #KIND_FILTERS)
        if idx == #KIND_FILTERS then
            cw = (12 + LIST_WIDTH) - xCursor
        end
        cw = math.max(36, cw)
        chip:SetWidth(cw)
        chip:ClearAllPoints()
        chip:SetPoint("TOPLEFT", xCursor, -136)
        chip:SetLabel(ns:L("filter_" .. chip.kind))
        xCursor = xCursor + cw + 3
    end
end

local function layoutWindow()
    if not window then return end
    local w = math.max(MIN_W, math.floor((window:GetWidth() or WIDTH) + 0.5))
    if window.subtitle then
        window.subtitle:SetWidth(math.max(200, w - 110))
    end
    if window.kpiChips then
        local gap = 6
        local chipW = math.floor((w - 24 - gap * (#window.kpiChips - 1)) / #window.kpiChips)
        for idx, tile in ipairs(window.kpiChips) do
            tile:SetSize(chipW, 38)
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT", 12 + (idx - 1) * (chipW + gap), -64)
            tile.label:SetWidth(math.max(40, chipW - 16))
            tile.value:SetWidth(math.max(40, chipW - 16))
        end
    end
    sizeFilterChips()
    if window.version then
        local maxVerW = math.max(40, w - 478 - 114 - 46)
        local ver = ns.GetVersion()
        ns.FitText(window.version, (ver ~= "" and ("v" .. ver .. "  ·  ") or "") .. "/bzerr", maxVerW, 11, 8)
    end
end

local function buildWindow()
    window = CreateFrame("Frame", "BayzUIErrorCatcherMain", UIParent, "BackdropTemplate")
    window.__bzHasResizeGrip = true

    if ns.GamePad and ns.GamePad.KeepOnScreen then ns.GamePad.KeepOnScreen(window) end
    local savedSize = ns.db and ns.db.frames and ns.db.frames.mainSize
    local initW = type(savedSize) == "table" and tonumber(savedSize[1]) or WIDTH
    local initH = type(savedSize) == "table" and tonumber(savedSize[2]) or HEIGHT
    initW = math.max(MIN_W, math.min(MAX_W, initW))
    initH = math.max(MIN_H, math.min(MAX_H, initH))
    window:SetSize(initW, initH)
    local pos = ns.db.frames.main
    if type(pos) == "table" and pos[1] then
        window:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        window:SetPoint("CENTER")
    end
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:SetResizable(true)
    if window.SetResizeBounds then
        window:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
    elseif window.SetMinResize then
        window:SetMinResize(MIN_W, MIN_H)
        if window.SetMaxResize then window:SetMaxResize(MAX_W, MAX_H) end
    end
    window:EnableMouse(true)
    UIKit:ApplyBackdrop(window, 1, 1)
    window:SetBackdropColor(rgba(S().bgPrimary))
    window:SetBackdropBorderColor(rgba(S().border))
    if ns.Skin then ns.Skin.Window(window) end
    window.OnMoved = function(self)
        local point, _, relPoint, x, y = self:GetPoint(1)
        ns.db.frames.main = { point, relPoint, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
    end
    if UISpecialFrames then tinsert(UISpecialFrames, "BayzUIErrorCatcherMain") end

    local gp = _G.BayzUI_GamePad or ns.GamePad
    if gp and type(gp.RegisterWindow) == "function" then
        gp.RegisterWindow(window)
    end

    local top = UIKit:CreateHeader(window, ns.TITLE)
    window.subtitle = top.subtitle
    window.subtitle:SetWidth(math.max(200, initW - 110))
    local close = UIKit:CreateCloseButton(top, function() window:Hide() end)
    close:SetPoint("TOPRIGHT", top, "TOPRIGHT", -10, -10)

    -- 4-chip live KPI strip
    window.kpiChips = {}
    local kpiKeys = { "session", "bayzui", "topAddon", "stored" }
    local look = rawget(_G, "BayzUILook")
    for idx, key in ipairs(kpiKeys) do
        local tile = CreateFrame("Frame", nil, window, "BackdropTemplate")
        tile:SetSize(184, 38)
        tile:SetPoint("TOPLEFT", 12 + (idx - 1) * 190, -64)
        if type(look) == "table" and type(look.Panel) == "function" then
            look.Panel(tile, "card")
        else
            UIKit:ApplyBackdrop(tile)
            tile:SetBackdropColor(rgba(S().bgSecondary))
            tile:SetBackdropBorderColor(rgba(S().border))
            if ns.Skin then ns.Skin.Card(tile) end
        end
        tile.label = tile:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        tile.label:SetPoint("TOPLEFT", 8, -5)
        tile.label:SetJustifyH("LEFT")
        tile.label:SetWordWrap(false)
        tile.label:SetTextColor(rgba(S().textMuted))
        tile.value = tile:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        tile.value:SetPoint("BOTTOMLEFT", 8, 5)
        tile.value:SetJustifyH("LEFT")
        tile.value:SetWordWrap(false)
        tile.key = key
        if key == "topAddon" then
            tile:EnableMouse(true)
            tile:SetScript("OnEnter", function(self)
                if not GameTooltip then return end
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                GameTooltip:SetText(ns:L("rankHeader"), 1, 0.85, 0.2, 1, true)
                local rank = ns.GetAddonRanking and ns.GetAddonRanking() or {}
                if #rank == 0 then
                    GameTooltip:AddLine(ns:L("rankEmpty"), 0.72, 0.76, 0.80, true)
                else
                    for i = 1, math.min(5, #rank) do
                        local r = rank[i]
                        GameTooltip:AddDoubleLine(
                            string.format("#%d %s", i, r.addon or "?"),
                            string.format("%d (%d)", r.hits or 0, r.unique or 0),
                            0.92, 0.94, 0.96, 1, 0.78, 0.28)
                    end
                end
                local warn = ns.GetDisableWarning and ns.GetDisableWarning() or nil
                if warn then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine(ns:L("warnHeader"), 1, 0.45, 0.40, true)
                    GameTooltip:AddLine(warningSummary(warn), 0.95, 0.82, 0.78, true)
                    if not warn.blockedAddon and (tonumber(warn.prevSession) or 0) > 0 then
                        GameTooltip:AddLine(string.format(ns:L("warnPrev"), tonumber(warn.prevSession) or 0,
                            warn.prevTopAddon or ns:L("kpi_none"), tonumber(warn.prevTopHits) or 0, tonumber(warn.prevTotalHits) or 0),
                            0.80, 0.84, 0.88, true)
                    end
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(ns:L("rankTipHint"), 0.65, 0.85, 1, true)
                GameTooltip:Show()
            end)
            tile:SetScript("OnLeave", function()
                if GameTooltip then GameTooltip:Hide() end
            end)
            tile:SetScript("OnMouseUp", function(_, btn)
                if btn ~= "LeftButton" then return end
                rankingMode = not rankingMode
                markdownEntry = nil
                ns.RefreshWindow()
            end)
        end
        window.kpiChips[idx] = tile
    end

    -- Filter bar above left error list: Search + Addon dropdown + Kind chips + Scope chips
    local searchBox, searchEdit = UIKit:CreateEditBox(window, 152, 22, function() return ns:L("searchPlaceholder") end, false)
    searchBox:SetPoint("TOPLEFT", 12, -110)
    searchEdit:HookScript("OnTextChanged", function(self)
        local val = self:GetText() or ""
        if val ~= filterState.search then
            filterState.search = val
            ns.RefreshWindow()
        end
    end)
    window.searchBox = searchBox
    window.searchEdit = searchEdit

    window.addonBtn = UIKit:CreateButton(window, 110, 22, "", false, "GameFontHighlightSmall")
    window.addonBtn:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)
    window.addonBtn:SetScript("OnClick", function(self)
        local items = { { value = "all", text = ns:L("addonAll") } }
        for _, info in ipairs(ns.GetKnownAddons()) do
            items[#items + 1] = { value = info.addon, text = info.addon, sub = tostring(info.count) }
        end
        UIKit:ShowMenu(self, items, {
            width = 210,
            current = filterState.addon,
            onSelect = function(val)
                filterState.addon = val or "all"
                ns.RefreshWindow()
            end,
        })
    end)

    window.kindChips = {}
    for idx, kind in ipairs(KIND_FILTERS) do
        local chip = UIKit:CreateButton(window, 64, 20, "", false, "GameFontHighlightSmall")
        chip:SetPoint("TOPLEFT", 12 + (idx - 1) * 67, -136)
        chip.kind = kind
        chip:SetScript("OnClick", function(self)
            filterState.kind = self.kind
            ns.RefreshWindow()
        end)
        window.kindChips[idx] = chip
    end

    window.scopeBayzUI = UIKit:CreateButton(window, 132, 20, "", false, "GameFontHighlightSmall")
    window.scopeBayzUI:SetPoint("TOPLEFT", 12, -160)
    window.scopeBayzUI.tooltip = function() return ns:L("tip_scope_bayzui") end
    window.scopeBayzUI:SetScript("OnClick", function()
        ns.db.onlyBayzUI = not ns.db.onlyBayzUI
        ns.RefreshWindow()
    end)

    window.scopeSession = UIKit:CreateButton(window, 132, 20, "", false, "GameFontHighlightSmall")
    window.scopeSession:SetPoint("LEFT", window.scopeBayzUI, "RIGHT", 4, 0)
    window.scopeSession.tooltip = function() return ns:L("tip_scope_session") end
    window.scopeSession:SetScript("OnClick", function()
        ns.db.showOlder = not ns.db.showOlder
        ns.RefreshWindow()
    end)

    window.list = UIKit:CreateScrollList(window, 40, 3, 2, createRow, updateRow)
    window.list:SetPoint("TOPLEFT", 12, -186)
    window.list:SetPoint("BOTTOMLEFT", 12, 46)
    window.list:SetWidth(LIST_WIDTH)
    window.empty = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    window.empty:SetPoint("CENTER", window.list, "CENTER", 0, 0)
    window.empty:SetWidth(LIST_WIDTH - 24)
    window.empty:SetTextColor(rgba(S().textMuted))

    local left = 12 + LIST_WIDTH + 10

    window.copyBtn = UIKit:CreateButton(window, 104, 24, "", true, "GameFontHighlightSmall")
    window.copyBtn:SetPoint("TOPRIGHT", -12, -110)
    window.copyBtn:SetScript("OnClick", function()
        if selected and markdownEntry == selected then
            markdownEntry = nil
            ns.RefreshWindow()
        end
        window.detail:SelectAll()
    end)

    window.mdBtn = UIKit:CreateButton(window, 104, 24, "", "blue", "GameFontHighlightSmall")
    window.mdBtn:SetPoint("RIGHT", window.copyBtn, "LEFT", -4, 0)
    window.mdBtn:SetScript("OnClick", function()
        if not selected then return end
        markdownEntry = selected
        if rankingMode then
            rankingMode = false
            ns.RefreshWindow()
        end
        local md = ns.FormatMarkdownReport(selected)
        window.detail:SetDetail(md)
        window.detail:SelectAll()
        window.info:SetText(ns:L("markdownReady"))
    end)

    window.muteBtn = UIKit:CreateButton(window, 80, 24, "", false, "GameFontHighlightSmall")
    window.muteBtn:SetPoint("RIGHT", window.mdBtn, "LEFT", -4, 0)
    window.muteBtn.tooltip = function() return ns:L("tip_muteAddon") end
    window.muteBtn:SetScript("OnClick", function()
        if not selected then return end
        local addon = selected.addon
        if not addon or addon == "" or addon == "?" then return end
        selected = nil
        markdownEntry = nil
        ns.SetAddonMuted(addon, true)
        ns.Print(string.format(ns:L("mutedNotice"), addon))
    end)

    window.ignoreBtn = UIKit:CreateButton(window, 80, 24, "", false, "GameFontHighlightSmall")
    window.ignoreBtn:SetPoint("RIGHT", window.muteBtn, "LEFT", -4, 0)
    window.ignoreBtn.tooltip = function() return ns:L("tip_ignoreError") end
    window.ignoreBtn:SetScript("OnClick", function()
        if not selected or not selected.key then return end
        local key = selected.key
        selected = nil
        markdownEntry = nil
        ns.SetKeyIgnored(key, true)
        ns.Print(ns:L("ignoredNotice"))
    end)

    window.removeBtn = UIKit:CreateButton(window, 70, 24, "", "red", "GameFontHighlightSmall")
    window.removeBtn:SetPoint("RIGHT", window.ignoreBtn, "LEFT", -4, 0)
    window.removeBtn:SetScript("OnClick", function()
        if selected then
            local entry = selected
            selected = nil
            markdownEntry = nil
            ns.RemoveEntry(entry)
        end
    end)

    window.info = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    window.info:SetPoint("TOPLEFT", left + 2, -140)
    window.info:SetPoint("RIGHT", window, "RIGHT", -12, 0)
    window.info:SetJustifyH("LEFT")
    window.info:SetWordWrap(false)
    window.info:SetTextColor(rgba(S().textMuted))

    window.detail = createDetail(window)
    window.detail:SetPoint("TOPLEFT", left, -160)
    window.detail:SetPoint("BOTTOMRIGHT", -12, 46)

    local footRule = window:CreateTexture(nil, "ARTWORK")
    footRule:SetColorTexture(S().border[1], S().border[2], S().border[3], 0.7)
    footRule:SetPoint("BOTTOMLEFT", 12, 41)
    footRule:SetPoint("BOTTOMRIGHT", -12, 41)
    footRule:SetHeight(1)

    window.clearBtn = UIKit:CreateButton(window, 94, 24, "", "red", "GameFontHighlightSmall")
    window.clearBtn:SetPoint("BOTTOMLEFT", 12, 10)
    window.clearBtn.tooltip = function() return ns:L("tip_clearConfirm") end
    window.clearBtn:SetScript("OnClick", function()
        if clearConfirmArmed then
            clearConfirmArmed = false
            clearConfirmToken = clearConfirmToken + 1
            selected = nil
            markdownEntry = nil
            ns.ClearLog()
            return
        end
        clearConfirmArmed = true
        clearConfirmToken = clearConfirmToken + 1
        local token = clearConfirmToken
        ns.RefreshWindow()
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(4, function()
                if clearConfirmArmed and clearConfirmToken == token then
                    clearConfirmArmed = false
                    ns.RefreshWindow()
                end
            end)
        end
    end)

    local function makeReloadBtn(secure)
        local tpl = secure and "SecureActionButtonTemplate,BackdropTemplate" or "BackdropTemplate"
        local btn = UIKit:CreateButton(window, 76, 24, "", false, "GameFontHighlightSmall", tpl)
        btn:SetPoint("LEFT", window.clearBtn, "RIGHT", 5, 0)
        btn.tooltip = function() return ns:L("tip_reloadUI") end
        if secure then
            btn._isSecure = true
            if btn.RegisterForClicks then btn:RegisterForClicks("LeftButtonUp") end
            if btn.SetAttribute then
                btn:SetAttribute("useOnKeyDown", false)
                btn:SetAttribute("type", "macro")
                btn:SetAttribute("macrotext", "/stopmacro [combat]\n/reload")
            end
            if btn.HookScript then
                btn:HookScript("PreClick", function()
                    if type(InCombatLockdown) == "function" and InCombatLockdown() then
                        local msg = ns:L("reloadCombatWarn")
                        ns.Print(msg)
                        if window.info then window.info:SetText(msg) end
                    end
                end)
            end
        else
            btn:SetScript("OnClick", function()
                if type(InCombatLockdown) == "function" and InCombatLockdown() then
                    local msg = ns:L("reloadCombatWarn")
                    ns.Print(msg)
                    if window.info then window.info:SetText(msg) end
                end
            end)
        end
        return btn
    end
    -- 보안 버튼이 붙어 있으면 창 전체가 보호되어 전투 중 열기·닫기·이동이 막힌다. 전투가 시작되면 보안 버튼을
    -- 창에서 떼고 일반 버튼을 대신 보이며, 전투가 끝나면 되돌린다.
    local plainBtn, secureBtn = makeReloadBtn(false), nil
    window.reloadBtn = plainBtn
    local function swapReloadBtn(secure)
        if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
        if secure then
            secureBtn = secureBtn or makeReloadBtn(true)
            secureBtn:SetParent(window)
            secureBtn:SetFrameLevel(plainBtn:GetFrameLevel())
            secureBtn:ClearAllPoints()
            secureBtn:SetPoint("LEFT", window.clearBtn, "RIGHT", 5, 0)
            secureBtn:Show()
            plainBtn:Hide()
        else
            plainBtn:Show()
            if secureBtn then
                secureBtn:Hide()
                secureBtn:ClearAllPoints()
                secureBtn:SetParent(UIParent)
            end
        end
        window.reloadBtn = secure and secureBtn or plainBtn
        window.reloadBtn:SetLabel(ns:L("reloadUI"))
    end
    local reloadWatch = CreateFrame("Frame")
    reloadWatch:RegisterEvent("PLAYER_REGEN_DISABLED")
    reloadWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
    reloadWatch:SetScript("OnEvent", function(_, event) swapReloadBtn(event == "PLAYER_REGEN_ENABLED") end)
    plainBtn:SetLabel(ns:L("reloadUI"))
    swapReloadBtn(true)

    window.testBtn = UIKit:CreateButton(window, 82, 24, "", false, "GameFontHighlightSmall")
    window.testBtn:SetPoint("LEFT", plainBtn, "RIGHT", 5, 0)
    window.testBtn:SetScript("OnClick", ns.MakeTestError)

    window.langBtn = UIKit:CreateButton(window, 120, 24, "", false, "GameFontHighlightSmall")
    window.langBtn:SetPoint("LEFT", window.testBtn, "RIGHT", 5, 0)
    local langItems = {}
    for i, v in ipairs(ns.LANGUAGE_OPTIONS) do langItems[i] = { value = v[1], text = v[2] } end
    ns.LanguageDropdown.Attach(window.langBtn, {
        items = langItems,
        colors = { accent = ns.Style.accent },
        get = function() return ns.db.language end,
        set = function(code)
            ns.db.language = code
            ns.RefreshWindow()
        end,
    })

    window.settingsBtn = UIKit:CreateButton(window, 74, 24, "", false, "GameFontHighlightSmall")
    window.settingsBtn:SetPoint("LEFT", window.langBtn, "RIGHT", 5, 0)
    window.settingsBtn:SetScript("OnClick", function() ns.ToggleOptions() end)

    window.donateBtn = UIKit:CreateButton(window, 114, 24, "", "gold", "GameFontHighlightSmall")
    window.donateBtn:SetPoint("BOTTOMRIGHT", -20, 10)
    window.donateBtn:SetScript("OnClick", function() ns.ShowDonatePopup() end)
    window.version = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    window.version:SetPoint("RIGHT", window.donateBtn, "LEFT", -10, 0)

    local grip = CreateFrame("Button", nil, window)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(window:GetFrameLevel() + 10)
    if gp and type(gp.StyleResizeGrip) == "function" then
        gp.StyleResizeGrip(grip, window, -2, 2)
    else
        local dot = grip:CreateTexture(nil, "OVERLAY")
        dot:SetSize(8, 8)
        dot:SetPoint("BOTTOMRIGHT", -2, 2)
        dot:SetColorTexture(rgba(S().border))
    end
    grip:SetScript("OnMouseDown", function(_, btn)
        if btn == "LeftButton" then window:StartSizing("BOTTOMRIGHT") end
    end)
    grip:SetScript("OnMouseUp", function()
        window:StopMovingOrSizing()
        local curW = math.floor((window:GetWidth() or WIDTH) + 0.5)
        local curH = math.floor((window:GetHeight() or HEIGHT) + 0.5)
        if ns.db and ns.db.frames then
            ns.db.frames.mainSize = { curW, curH }
        end
        layoutWindow()
    end)
    window.resizeGrip = grip

    window:HookScript("OnSizeChanged", function() layoutWindow() end)
    window:HookScript("OnShow", function()
        ns.MarkSeen()
        layoutWindow()
        ns.RefreshWindow()
    end)
    window:HookScript("OnHide", function()
        clearConfirmArmed = false
        clearConfirmToken = clearConfirmToken + 1
        if UIKit.HideMenu then UIKit.HideMenu() end
    end)

    layoutWindow()
    window:Hide()
end

function ns.RefreshWindow()
    if ns.RefreshLauncher then ns.RefreshLauncher() end
    if not window or not window:IsShown() then return end
    if filterState.addon ~= "all" and ns.IsAddonMuted(filterState.addon) then
        filterState.addon = "all"
    end
    local entries = ns.GetEntries(filterState)
    local stillThere = false
    for _, e in ipairs(entries) do if e == selected then stillThere = true break end end
    if not stillThere then
        selected = entries[1]
        markdownEntry = nil
    end

    window.subtitle:SetText("/bzerr")
    if window.kpiChips then
        local stats = ns.SessionStats and ns.SessionStats() or {
            sessionCount = ns.SessionCount(),
            bayzuiCount = 0,
            topAddon = nil,
            topCount = 0,
            totalStored = #ns.GetLog(),
            maxEntries = ns.MAX_ENTRIES or 300,
        }
        local green = { 0.34, 0.78, 0.59, 1 }
        for _, tile in ipairs(window.kpiChips) do
            tile.label:SetText(ns:L("kpi_" .. tile.key))
            local maxValW = math.max(40, (tile:GetWidth() or 184) - 16)
            if tile.key == "session" then
                ns.FitText(tile.value, tostring(stats.sessionCount), maxValW, 13, 9)
                tile.value:SetTextColor(rgba(stats.sessionCount > 0 and S().accent or green))
            elseif tile.key == "bayzui" then
                ns.FitText(tile.value, tostring(stats.bayzuiCount), maxValW, 13, 9)
                tile.value:SetTextColor(rgba(stats.bayzuiCount > 0 and S().accent or green))
            elseif tile.key == "topAddon" then
                local warn = ns.GetDisableWarning and ns.GetDisableWarning() or nil
                local suffix = warn and " [!]" or ""
                local topTxt = (stats.topAddon and (stats.topAddon .. " (" .. stats.topCount .. ")") or ns:L("kpi_none")) .. suffix
                ns.FitText(tile.value, topTxt, maxValW, 12, 8)
                tile.value:SetTextColor(rgba((warn or rankingMode) and S().accent or (stats.topAddon and S().warning or S().textMuted)))
                if tile.SetBackdropBorderColor then
                    local bc = rankingMode and S().accent or (warn and S().warning or S().border)
                    tile:SetBackdropBorderColor(bc[1], bc[2], bc[3], 1)
                end
            elseif tile.key == "stored" then
                ns.FitText(tile.value, tostring(stats.totalStored) .. " / " .. tostring(stats.maxEntries), maxValW, 13, 9)
                tile.value:SetTextColor(rgba(S().textBody))
            end
        end
    end
    if window.searchBox and window.searchBox.UpdatePlaceholder then window.searchBox.UpdatePlaceholder() end
    if window.addonBtn then
        local addonLabel = filterState.addon == "all" and ns:L("addonAll") or filterState.addon
        window.addonBtn:SetLabel(addonLabel .. " ▼")
    end
    sizeFilterChips()
    if window.kindChips then
        for _, chip in ipairs(window.kindChips) do
            chip:SetActive(filterState.kind == chip.kind)
        end
    end
    if window.scopeBayzUI then
        window.scopeBayzUI:SetLabel(ns:L("scope_bayzui"))
        window.scopeBayzUI:SetActive(ns.db.onlyBayzUI and true or false)
    end
    if window.scopeSession then
        window.scopeSession:SetLabel(ns:L(ns.db.showOlder and "scope_allSessions" or "scope_thisSession"))
        window.scopeSession:SetActive(ns.db.showOlder and true or false)
    end

    window.list:SetData(entries, true)
    window.empty:SetText(ns:L("empty"))
    window.empty:SetShown(#entries == 0)

    if rankingMode then
        window.info:SetText(ns:L("rankHeader"))
        local report = formatRankingReport()
        if window.detail.text ~= report then window.detail:SetDetail(report) end
    elseif selected then
        if markdownEntry == selected then
            window.info:SetText(ns:L("markdownReady"))
        else
            local kindText = ns:L("kind_" .. (selected.kind or "error"))
            window.info:SetText(string.format("%s  ·  %s  ·  x%d  ·  %s ~ %s", selected.addon or "?", kindText,
                selected.count or 1, clockText(selected.first, selected), clockText(selected.last, selected)))
            local detailText = fullText(selected)
            if window.detail.text ~= detailText then window.detail:SetDetail(detailText) end
        end
    else
        window.info:SetText("")
        if window.detail.text ~= "" then window.detail:SetDetail("") end
    end
    window.copyBtn:SetLabel(ns:L("copyShort"))
    window.copyBtn:SetEnabledState(selected ~= nil or rankingMode == true)
    if window.mdBtn then
        window.mdBtn:SetLabel(ns:L("mdShort"))
        window.mdBtn:SetEnabledState(selected ~= nil)
    end
    -- the ranking covers the selected error: no removing or hiding of an error that is not on screen
    local target = not rankingMode and selected or nil
    if window.ignoreBtn then
        window.ignoreBtn:SetLabel(ns:L("ignoreShort"))
        window.ignoreBtn:SetEnabledState(target ~= nil and type(target.key) == "string" and target.key ~= "")
    end
    if window.muteBtn then
        local canMute = target ~= nil and type(target.addon) == "string" and target.addon ~= "" and target.addon ~= "?"
        window.muteBtn:SetLabel(ns:L("muteAddon"))
        window.muteBtn:SetEnabledState(canMute)
    end
    window.removeBtn:SetLabel(ns:L("removeShort"))
    window.removeBtn:SetEnabledState(target ~= nil)

    window.clearBtn:SetLabel(ns:L(clearConfirmArmed and "clearConfirm" or "clearAll"))
    window.clearBtn:SetTone(clearConfirmArmed and "gold" or "red")
    if window.reloadBtn then
        window.reloadBtn:SetLabel(ns:L("reloadUI"))
    end
    window.testBtn:SetLabel(ns:L("test"))
    window.langBtn:SetLabel(ns:L("language") .. ": " .. ns:GetLanguageDisplayLabel() .. " ▼")
    if window.settingsBtn then
        window.settingsBtn:SetLabel(ns:L("settings"))
    end
    window.donateBtn:SetLabel(ns:L("donate"))
    if settingsWin then settingsWin:Refresh() end
    if optionsPanel and optionsPanel.Refresh then optionsPanel.Refresh() end
    layoutWindow()
end

function ns.ToggleWindow()
    if not ns.db then return end
    if not window then buildWindow() end
    window:SetShown(not window:IsShown())
    if window:IsShown() then window:Raise() end
end

ns.OnNewError(function() ns.RefreshWindow() end)

local function trErr(ko, en)
    return (ns.GetActiveLang and ns:GetActiveLang() == "koKR") and ko or en
end

function ns.ShowDonatePopup()
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.OpenDonate) == "function" then
        lib.OpenDonate({
            url = ns.DONATE_URL,
            icon = ns.MEDIA_PATH .. "Icon",
            text = trErr,
        })
    end
end

local function ensureSettingsWindow()
    if settingsWin then return settingsWin end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) ~= "table" or type(lib.New) ~= "function" then return nil end
    local langOpts = {}
    for i, v in ipairs(ns.LANGUAGE_OPTIONS or {}) do
        langOpts[i] = { value = v[1], text = v[2] }
    end
    settingsWin = lib.New({
        name = "BayzUIErrorCatcherSettings",
        title = ns.TITLE,
        icon = ns.MEDIA_PATH .. "Icon",
        accent = S().accent,
        text = trErr,
        place = function() return ns.db and ns.db.frames and ns.db.frames.settings end,
        onMove = function(p, rp, x, y)
            if ns.db and ns.db.frames then ns.db.frames.settings = { p, rp, x, y } end
        end,
        tabs = {
            {
                key = "general",
                text = function() return ns:L("tab_general") end,
                sections = {
                    {
                        column = 1,
                        text = function() return ns:L("sec_captureDisplay") end,
                        rows = {
                            { kind = "choice", key = "language", list = true, text = function() return ns:L("language") end,
                                options = langOpts,
                                get = function() return ns.db.language end,
                                set = function(code)
                                    ns.db.language = code
                                    ns.RefreshWindow()
                                end },
                            { kind = "toggle", key = "onlyBayzUI", text = function() return ns:L("opt_onlyBayzUI") end,
                                get = function() return ns.db.onlyBayzUI end,
                                set = function(v) ns.db.onlyBayzUI = v; ns.RefreshWindow() end },
                            { kind = "toggle", key = "showOlder", text = function() return ns:L("opt_showOlder") end,
                                get = function() return ns.db.showOlder end,
                                set = function(v) ns.db.showOlder = v; ns.RefreshWindow() end },
                            { kind = "toggle", key = "chatNotice", text = function() return ns:L("opt_chatNotice") end,
                                get = function() return ns.db.chatNotice end,
                                set = function(v) ns.db.chatNotice = v; ns.RefreshWindow() end },
                            { kind = "toggle", key = "showIcon", text = function() return ns:L("opt_showIcon") end,
                                get = function() return ns.db.showIcon end,
                                set = function(v) ns.SetLauncherShown(v); ns.RefreshWindow() end },
                            { kind = "toggle", key = "hideIssueReport", text = function() return ns:L("opt_hideIssueReport") end,
                                tip = function() return ns:L("tip_hideIssueReport") end,
                                get = function() return ns.db.hideIssueReport end,
                                set = function(v)
                                    ns.db.hideIssueReport = v
                                    if ns.UpdateIssueReportState then ns.UpdateIssueReportState() end
                                    ns.RefreshWindow()
                                end },
                        },
                    },
                    {
                        column = 2,
                        text = function() return ns:L("sec_toolsReset") end,
                        rows = {
                            { kind = "action", key = "openLog", text = function() return ns:L("btn_openLog") end,
                                run = function() ns.ToggleWindow() end },
                            { kind = "action", key = "testErr", text = function() return ns:L("test") end,
                                run = function() ns.MakeTestError() end },
                            { kind = "action", key = "clearAll", tone = "red", text = function() return ns:L("clearAll") end,
                                run = function() selected = nil; markdownEntry = nil; ns.ClearLog() end },
                            { kind = "action", key = "resetPos", tone = "steel", text = function() return ns:L("btn_resetPos") end,
                                run = function(w)
                                    ns.db.frames.main = nil
                                    if ns.db.firstLayout then ns.FirstLayout(ns.db) end
                                    ns.db.frames.mainSize = nil
                                    ns.db.frames.icon = nil
                                    ns.db.frames.settings = nil
                                    ns.SetLauncherShown(true)
                                    ns.PlaceLauncherDefault(ns.CreateLauncher())
                                    if window then
                                        window:SetSize(WIDTH, HEIGHT)
                                        local p = ns.db.frames.main or { "CENTER", "CENTER", 0, 0 }
                                        window:ClearAllPoints()
                                        window:SetPoint(p[1], UIParent, p[2], p[3], p[4])
                                        layoutWindow()
                                    end
                                    if w then w:ResetPlace() end
                                end },
                            { kind = "donate", key = "donate" },
                        },
                    },
                },
            },
            {
                key = "muted",
                text = function() return ns:L("mutedTab") end,
                sections = {
                    {
                        column = 1,
                        text = function() return ns:L("mutedSection") end,
                        rows = {
                            { kind = "note", key = "mutedDesc", lines = 2,
                                text = function() return ns:L("mutedDesc") end },
                            { kind = "note", key = "mutedList", lines = 2,
                                text = function()
                                    local muted = ns.MutedAddons()
                                    if #muted == 0 then return ns:L("mutedNone") end
                                    return string.format(ns:L("mutedListLabel"), #muted, table.concat(muted, ", "))
                                end },
                            { kind = "choice", key = "unmutePick", list = true,
                                text = function() return ns:L("mutedPickUnmute") end,
                                enabled = function() return #ns.MutedAddons() > 0 end,
                                options = function()
                                    local out = { { value = "", text = ns:L("mutedSelectPrompt") } }
                                    for _, addon in ipairs(ns.MutedAddons()) do
                                        out[#out + 1] = { value = addon, text = addon }
                                    end
                                    return out
                                end,
                                get = function() return "" end,
                                set = function(addon)
                                    if type(addon) == "string" and addon ~= "" then
                                        ns.SetAddonMuted(addon, false)
                                        ns.Print(string.format(ns:L("unmutedNotice"), addon))
                                    end
                                end },
                            { kind = "action", key = "unmuteAll", tone = "steel",
                                text = function() return ns:L("unmuteAll") end,
                                enabled = function() return #ns.MutedAddons() > 0 end,
                                run = function()
                                    ns.UnmuteAllAddons()
                                    ns.Print(ns:L("unmuteAllDone"))
                                end },
                        },
                    },
                    {
                        column = 2,
                        text = function() return ns:L("mutedQuickSection") end,
                        rows = {
                            { kind = "choice", key = "mutePick", list = true,
                                text = function() return ns:L("mutedPickMute") end,
                                enabled = function() return #ns.GetKnownAddons() > 0 end,
                                options = function()
                                    local out = { { value = "", text = ns:L("mutedSelectPrompt") } }
                                    for _, info in ipairs(ns.GetKnownAddons()) do
                                        if info.addon and info.addon ~= "?" then
                                            out[#out + 1] = { value = info.addon, text = info.addon .. " (" .. info.count .. ")" }
                                        end
                                    end
                                    return out
                                end,
                                get = function() return "" end,
                                set = function(addon)
                                    if type(addon) == "string" and addon ~= "" then
                                        ns.SetAddonMuted(addon, true)
                                        ns.Print(string.format(ns:L("mutedNotice"), addon))
                                    end
                                end },
                            { kind = "note", key = "ignoredInfo", lines = 1,
                                text = function()
                                    local count = ns.IgnoredKeyCount()
                                    if count == 0 then return ns:L("ignoredNone") end
                                    return string.format(ns:L("ignoredCount"), count)
                                end },
                            { kind = "action", key = "clearIgnored", tone = "steel",
                                text = function() return ns:L("clearIgnored") end,
                                enabled = function() return ns.IgnoredKeyCount() > 0 end,
                                run = function()
                                    ns.ClearIgnoredKeys()
                                    ns.Print(ns:L("clearIgnoredDone"))
                                end },
                        },
                    },
                },
            },
        },
    })
    return settingsWin
end

function ns.ToggleOptions()
    if not ns.db then return end
    local w = ensureSettingsWindow()
    if w then w:Toggle() else ns.ToggleWindow() end
end

function ns.PlaceLauncherDefault(btn)
    local gp = _G.BayzUI_GamePad or ns.GamePad
    if gp and gp.PlaceLauncherDefault then
        gp.PlaceLauncherDefault(btn, ns.db and ns.db.firstLayout)
        return
    end
    btn:ClearAllPoints()
    btn:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -258, -95)
end

function ns.CreateLauncher()
    if launcher or not ns.db then return launcher end
    launcher = CreateFrame("Button", "BayzUI_ErrorCatcherIcon", UIParent)
    launcher:SetSize(36, 36)
    launcher:SetFrameStrata("HIGH")
    launcher:SetClampedToScreen(true)
    launcher:SetMovable(true)
    launcher:RegisterForDrag("LeftButton")
    launcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local icon = launcher:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(ns.MEDIA_PATH .. "Icon")
    launcher.icon = icon
    local hl = launcher:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture(ns.MEDIA_PATH .. "Icon")
    hl:SetBlendMode("ADD")
    hl:SetAlpha(0.35)
    launcher.hl = hl
    local gpInit = _G.BayzUI_GamePad or ns.GamePad
    if gpInit and gpInit.RegisterLauncher then
        gpInit.RegisterLauncher(launcher, 2, {
            save = function(x, y)
                if ns.db and ns.db.frames then
                    ns.db.frames.icon = { "CENTER", "BOTTOMLEFT", x, y }
                end
            end,
            reset = function()
                if ns.db and ns.db.frames then ns.db.frames.icon = nil end
            end,
        })
    end

    local badge = CreateFrame("Frame", nil, launcher, "BackdropTemplate")
    badge:SetSize(18, 16)
    badge:SetPoint("TOPRIGHT", 6, 4)
    UIKit:ApplyBackdrop(badge)
    badge:SetBackdropColor(0.55, 0.12, 0.10, 0.95)
    badge:SetBackdropBorderColor(rgba(S().accent))
    badge.text = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    badge.text:SetPoint("CENTER")
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Text) == "function" then
        pcall(look.Text, badge.text, "outline")
        badge.text.__bzOutlined = true
    elseif badge.text.GetFont and badge.text.SetFont then
        local path, height = badge.text:GetFont()
        if path and height then pcall(badge.text.SetFont, badge.text, path, height, "OUTLINE") end
        if badge.text.SetShadowOffset then badge.text:SetShadowOffset(0, 0) end
    end
    launcher.badge = badge

    local pos = ns.db.frames.icon
    if type(pos) == "table" and pos[1] then
        if gpInit and gpInit.MarkLauncherCustom then gpInit.MarkLauncherCustom(launcher) end
        launcher:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        ns.PlaceLauncherDefault(launcher)
    end
    launcher:SetScript("OnDragStart", function(self)
        local gp = _G.BayzUI_GamePad or ns.GamePad
        if gp and gp.BeginLauncherDrag then
            gp.BeginLauncherDrag(self)
        else
            self.dragging = true
            self:StartMoving()
        end
    end)
    launcher:SetScript("OnDragStop", function(self)
        local gp = _G.BayzUI_GamePad or ns.GamePad
        if gp and gp.EndLauncherDrag then
            gp.EndLauncherDrag(self)
        else
            self:StopMovingOrSizing()
            local point, _, relPoint, x, y = self:GetPoint(1)
            if ns.db and ns.db.frames and point then
                ns.db.frames.icon = { point, relPoint, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
            end
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function() self.dragging = false end)
            else
                self.dragging = false
            end
        end
    end)
    launcher:HookScript("OnHide", function(self)
        if self.dragging or self.moving then
            local gp = _G.BayzUI_GamePad or ns.GamePad
            if gp and gp.EndLauncherDrag then
                gp.EndLauncherDrag(self)
            end
        end
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    launcher:SetScript("OnClick", function(self, btn)
        if self.dragging then return end
        if btn == "RightButton" then ns.ToggleOptions() else ns.ToggleWindow() end
    end)
    launcher:SetScript("OnEnter", function(self)
        if self.dragging then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(ns.TITLE, rgba(S().accent))
        GameTooltip:AddLine(string.format(ns:L("iconCount"), ns.SessionCount(), ns.unseen), rgba(S().textBody))
        GameTooltip:AddLine(ns:L("iconHint"), rgba(S().textMuted))
        GameTooltip:Show()
    end)
    launcher:SetScript("OnLeave", function() GameTooltip:Hide() end)
    launcher:SetShown(ns.db.showIcon)
    ns.RefreshLauncher()
    return launcher
end

function ns.RefreshLauncher()
    if not launcher then return end
    local unseen = ns.unseen or 0
    if unseen > 0 then
        if not launcher.badge.text.__bzOutlined then
            local look = rawget(_G, "BayzUILook")
            if type(look) == "table" and type(look.Text) == "function" then
                pcall(look.Text, launcher.badge.text, "outline")
                launcher.badge.text.__bzOutlined = true
            end
        end
        launcher.badge.text:SetText(unseen > 99 and "99+" or tostring(unseen))
        local textW = (launcher.badge.text.GetUnboundedStringWidth and launcher.badge.text:GetUnboundedStringWidth())
            or launcher.badge.text:GetStringWidth() or 0
        launcher.badge:SetWidth(math.max(18, math.ceil(textW + 8)))
        launcher.badge:Show()
        launcher.icon:SetDesaturated(false)
        launcher:SetAlpha(1)
    else
        launcher.badge:Hide()
        local any = ns.SessionCount() > 0
        launcher.icon:SetDesaturated(not any)
        launcher:SetAlpha(any and 1 or 0.6)
    end
end

function ns.SetLauncherShown(show)
    ns.db.showIcon = show and true or false
    local btn = ns.CreateLauncher()
    if btn then btn:SetShown(ns.db.showIcon) end
end

function ns:RegisterBlizzardOptions()
    if optionsPanel then return end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.RegisterCanvas) == "function" then
        optionsPanel = lib.RegisterCanvas({
            name = ns.TITLE,
            frameName = "BayzUIErrorCatcherOptionsPanel",
            icon = ns.MEDIA_PATH .. "Icon",
            accent = S().accent,
            command = "/bzerr settings",
            text = trErr,
            desc = function() return ns:L("panelDesc") end,
            openText = function() return ns:L("canvas_openSettings") end,
            mainText = function() return ns:L("panelOpen") end,
            onOpen = function() ns.ToggleOptions() end,
            onMain = function() ns.ToggleWindow() end,
            hint = function() return ns:L("canvas_hint") end,
        })
    end
end

SLASH_BAYZUIERRORCATCHER1 = "/bzerr"
SLASH_BAYZUIERRORCATCHER2 = "/오류"
SLASH_BAYZUIERRORCATCHER3 = "/bayzuierrors"

SlashCmdList.BAYZUIERRORCATCHER = function(msg)
    if not ns.db then return end
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "clear" or msg == "지우기" then
        selected = nil
        markdownEntry = nil
        ns.ClearLog()
        ns.Print(ns:L("cleared"))
    elseif msg == "test" or msg == "테스트" then
        ns.MakeTestError()
    elseif msg == "config" or msg == "settings" or msg == "options" or msg == "설정" then
        ns.ToggleOptions()
    elseif msg == "donate" or msg == "후원" then
        ns.ShowDonatePopup()
    elseif msg == "icon" or msg == "아이콘" then
        ns.db.frames.icon = nil
        ns.SetLauncherShown(true)
        ns.PlaceLauncherDefault(ns.CreateLauncher())
    else
        ns.ToggleWindow()
    end
end
