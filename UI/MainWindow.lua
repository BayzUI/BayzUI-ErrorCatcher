local _, ns = ...
local type, ipairs, tostring, pcall = type, ipairs, tostring, pcall

local UIKit = ns.UIKit
local WIDTH, HEIGHT = 820, 520
local LIST_WIDTH = 300

local window, launcher, optionsPanel, settingsWin
local selected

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

local function buildWindow()
    window = CreateFrame("Frame", "BayzUIErrorCatcherMain", UIParent, "BackdropTemplate")

    if ns.GamePad and ns.GamePad.KeepOnScreen then ns.GamePad.KeepOnScreen(window) end
    window:SetSize(WIDTH, HEIGHT)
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

    local top = UIKit:CreateHeader(window, ns.TITLE)
    window.subtitle = top.subtitle
    window.subtitle:SetWidth(560)
    local close = UIKit:CreateCloseButton(top, function() window:Hide() end)
    close:SetPoint("TOPRIGHT", top, "TOPRIGHT", -10, -10)

    window.list = UIKit:CreateScrollList(window, 40, 3, 2, createRow, updateRow)
    window.list:SetPoint("TOPLEFT", 12, -70)
    window.list:SetPoint("BOTTOMLEFT", 12, 76)
    window.list:SetWidth(LIST_WIDTH)
    window.empty = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    window.empty:SetPoint("CENTER", window.list, "CENTER", 0, 0)
    window.empty:SetWidth(LIST_WIDTH - 30)
    window.empty:SetTextColor(rgba(S().textMuted))

    local left = 12 + LIST_WIDTH + 10

    window.info = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    window.info:SetPoint("TOPLEFT", left + 2, -102)
    window.info:SetPoint("RIGHT", window, "RIGHT", -12, 0)
    window.info:SetJustifyH("LEFT")
    window.info:SetWordWrap(false)
    window.info:SetTextColor(rgba(S().textMuted))
    window.copyBtn = UIKit:CreateButton(window, 120, 24, "", true, "GameFontHighlightSmall")
    window.copyBtn:SetPoint("TOPRIGHT", -12, -70)
    window.copyBtn:SetScript("OnClick", function() window.detail:SelectAll() end)
    window.removeBtn = UIKit:CreateButton(window, 100, 24, "", false, "GameFontHighlightSmall")
    window.removeBtn:SetPoint("RIGHT", window.copyBtn, "LEFT", -6, 0)
    window.removeBtn:SetScript("OnClick", function()
        if selected then

            local entry = selected
            selected = nil
            ns.RemoveEntry(entry)
        end
    end)
    window.detail = createDetail(window)
    window.detail:SetPoint("TOPLEFT", left, -120)
    window.detail:SetPoint("BOTTOMRIGHT", -12, 76)

    local function check(x, key, after)
        local c, t = UIKit:CreateCheck(window, function(value)
            ns.db[key] = value
            if after then after(value) end
            ns.RefreshWindow()
        end)
        c:SetPoint("BOTTOMLEFT", x, 40)
        return { check = c, label = t, key = key }
    end
    window.checks = {
        check(12, "onlyBayzUI"),
        check(172, "showOlder"),
        check(332, "chatNotice"),
        check(492, "showIcon", function(value) ns.SetLauncherShown(value) end),
        check(652, "hideIssueReport", function() if ns.UpdateIssueReportState then ns.UpdateIssueReportState() end end),
    }

    local issueCheck = window.checks[5].check
    issueCheck:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local accent = S().accent
        GameTooltip:AddLine(ns:L("opt_hideIssueReport"), accent[1], accent[2], accent[3])
        GameTooltip:AddLine(ns:L("tip_hideIssueReport"), 0.929, 0.957, 0.969, true)
        GameTooltip:Show()
    end)
    issueCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)

    window.clearBtn = UIKit:CreateButton(window, 130, 24, "", false, "GameFontHighlightSmall")
    window.clearBtn:SetPoint("BOTTOMLEFT", 12, 10)
    window.clearBtn:SetScript("OnClick", function()
        selected = nil
        ns.ClearLog()
    end)
    window.testBtn = UIKit:CreateButton(window, 130, 24, "", false, "GameFontHighlightSmall")
    window.testBtn:SetPoint("LEFT", window.clearBtn, "RIGHT", 6, 0)
    window.testBtn:SetScript("OnClick", ns.MakeTestError)
    window.langBtn = UIKit:CreateButton(window, 160, 24, "", false, "GameFontHighlightSmall")
    window.langBtn:SetPoint("LEFT", window.testBtn, "RIGHT", 6, 0)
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
    window.settingsBtn = UIKit:CreateButton(window, 96, 24, "", false, "GameFontHighlightSmall")
    window.settingsBtn:SetPoint("LEFT", window.langBtn, "RIGHT", 6, 0)
    window.settingsBtn:SetScript("OnClick", function() ns.ToggleOptions() end)
    window.donateBtn = UIKit:CreateButton(window, 130, 24, "", true, "GameFontHighlightSmall")
    window.donateBtn:SetPoint("BOTTOMRIGHT", -12, 10)
    if window.donateBtn.SetBackdropColor then
        window.donateBtn:SetBackdropColor(0.212, 0.165, 0.094, 0.98)
        window.donateBtn:SetBackdropBorderColor(0.898, 0.690, 0.290, 1)
    end
    window.donateBtn:SetScript("OnClick", function() ns.ShowDonatePopup() end)
    window.version = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    window.version:SetPoint("RIGHT", window.donateBtn, "LEFT", -10, 0)

    window:SetScript("OnShow", function()
        ns.MarkSeen()
        ns.RefreshWindow()
    end)

    window:Hide()
end

function ns.RefreshWindow()
    if ns.RefreshLauncher then ns.RefreshLauncher() end
    if not window or not window:IsShown() then return end
    local entries = ns.GetEntries()
    local stillThere = false
    for _, e in ipairs(entries) do if e == selected then stillThere = true break end end
    if not stillThere then selected = entries[1] end

    window.subtitle:SetText(string.format(ns:L("subtitle"), ns.SessionCount(), #ns.GetLog()))
    window.list:SetData(entries, true)
    window.empty:SetText(ns:L("empty"))
    window.empty:SetShown(#entries == 0)

    if selected then
        local kindText = ns:L("kind_" .. (selected.kind or "error"))
        window.info:SetText(string.format("%s  ·  %s  ·  x%d  ·  %s ~ %s", selected.addon or "?", kindText,
            selected.count or 1, clockText(selected.first, selected), clockText(selected.last, selected)))
        if window.detail.text ~= fullText(selected) then window.detail:SetDetail(fullText(selected)) end
    else
        window.info:SetText("")
        window.detail:SetDetail("")
    end
    window.copyBtn:SetLabel(ns:L("selectAll"))
    window.copyBtn:SetEnabledState(selected ~= nil)
    window.removeBtn:SetLabel(ns:L("remove"))
    window.removeBtn:SetEnabledState(selected ~= nil)

    for _, item in ipairs(window.checks) do
        item.check:SetChecked(ns.db[item.key] and true or false)
        ns.FitText(item.label, ns:L("opt_" .. item.key), 128, 12, 9)
    end
    window.clearBtn:SetLabel(ns:L("clearAll"))
    window.testBtn:SetLabel(ns:L("test"))
    window.langBtn:SetLabel(ns:L("language") .. ": " .. ns:GetLanguageDisplayLabel() .. " ▼")
    if window.settingsBtn then
        window.settingsBtn:SetLabel(ns:GetActiveLang() == "koKR" and "설정" or "Settings")
    end
    window.donateBtn:SetLabel(ns:L("donate"))
    if settingsWin then settingsWin:Refresh() end
    if optionsPanel and optionsPanel.Refresh then optionsPanel.Refresh() end
    local ver = ns.GetVersion()
    window.version:SetText((ver ~= "" and ("v" .. ver .. "  ·  ") or "") .. "/bzerr")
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
                text = { "일반", "General" },
                sections = {
                    {
                        column = 1,
                        text = { "오류 수집과 표시", "Capture & Display" },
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
                        text = { "도구·초기화·후원", "Tools, Reset & Support" },
                        rows = {
                            { kind = "action", key = "openLog", text = { "오류 기록 창 열기 (/bzerr)", "Open Error Log (/bzerr)" },
                                run = function() ns.ToggleWindow() end },
                            { kind = "action", key = "testErr", text = function() return ns:L("test") end,
                                run = function() ns.MakeTestError() end },
                            { kind = "action", key = "clearAll", tone = "red", text = function() return ns:L("clearAll") end,
                                run = function() selected = nil; ns.ClearLog() end },
                            { kind = "action", key = "resetPos", tone = "steel", text = { "창·아이콘 위치 초기화", "Reset Window & Icon Position" },
                                run = function(w)
                                    ns.db.frames.main = nil
                                    ns.db.frames.icon = nil
                                    ns.db.frames.settings = nil
                                    ns.SetLauncherShown(true)
                                    ns.PlaceLauncherDefault(ns.CreateLauncher())
                                    if window then window:ClearAllPoints(); window:SetPoint("CENTER") end
                                    if w then w:ResetPlace() end
                                end },
                            { kind = "donate", key = "donate" },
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
        gp.PlaceLauncherDefault(btn)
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
        end
    end)
    launcher:SetScript("OnDragStop", function(self)
        local gp = _G.BayzUI_GamePad or ns.GamePad
        if gp and gp.EndLauncherDrag then
            gp.EndLauncherDrag(self)
        end
    end)
    launcher:SetScript("OnClick", function(self, btn)
        if self.dragging then return end
        if btn == "RightButton" then ns.ToggleOptions() else ns.ToggleWindow() end
    end)
    launcher:SetScript("OnEnter", function(self)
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
        launcher.badge.text:SetText(unseen > 99 and "99+" or tostring(unseen))
        launcher.badge:SetWidth(math.max(18, launcher.badge.text:GetStringWidth() + 8))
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
            command = "/bzerr config",
            text = trErr,
            desc = function() return ns:L("panelDesc") end,
            openText = { "설정 (/bzerr config)", "Settings (/bzerr config)" },
            mainText = function() return ns:L("panelOpen") end,
            onOpen = function() ns.ToggleOptions() end,
            onMain = function() ns.ToggleWindow() end,
            hint = { "채팅창에 /bzerr (오류 기록) 또는 /bzerr config (설정)를 입력해도 열립니다.",
                "Type /bzerr (error log) or /bzerr config (settings) in chat." },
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
