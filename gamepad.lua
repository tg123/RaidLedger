local _, ADDONSELF = ...

-- On the gamepad UI (WoW Forever), the Settings panel, menus and static popups change the
-- gamepad bindings in the context of whoever opened them. When that is an addon, Blizzard
-- later blocks SetPreferredGamepadInteractTarget and blames the addon. The plain frames in
-- this file replace them there, and never touch the bindings.
local Gamepad = {}
ADDONSELF.gamepad = Gamepad

Gamepad.IsActive = function()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() or false
end

local function CreateWindow(parent, strata)
    local w = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    w:SetFrameStrata(strata)
    w:SetClampedToScreen(true)
    w:EnableMouse(true)
    w:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = {left = 8, right = 8, top = 10, bottom = 10}
    })
    w:SetBackdropColor(0, 0, 0)

    -- the dialog background is see-through
    local bg = w:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetPoint("TOPLEFT", 8, -8)
    bg:SetPoint("BOTTOMRIGHT", -8, 8)
    bg:SetColorTexture(0, 0, 0, 1)

    w:Hide()
    return w
end

-- Escape calls close, all other keys reach the game. Whether keys reach the game cannot be
-- changed in combat, so a frame shown there ignores the keyboard instead of blocking it.
local function CloseOnEscape(frame, close)
    frame:SetScript("OnShow", function()
        local canChange = not InCombatLockdown()
        frame:EnableKeyboard(canChange)
        if canChange then
            frame:SetPropagateKeyboardInput(true)
        end
    end)

    frame:SetScript("OnKeyDown", function(_, key)
        if not InCombatLockdown() then
            frame:SetPropagateKeyboardInput(key ~= "ESCAPE")
        end
        if key == "ESCAPE" then
            close()
        end
    end)
end

-- A window for a page of the Settings panel, which borrows the page while it is open
Gamepad.CreatePageWindow = function(page)
    local w = CreateWindow(UIParent, "DIALOG")
    CloseOnEscape(w, function() w:Hide() end)
    w:SetSize(630, 590)
    w:SetPoint("CENTER")
    w:SetMovable(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", w.StopMovingOrSizing)

    local b = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    b:SetPoint("TOPRIGHT", -5, -5)
    b:SetScript("OnClick", function() w:Hide() end)

    w:SetScript("OnHide", function()
        -- still shown when only the whole UI is hidden
        if not w:IsShown() and page:GetParent() == w then
            page:Hide()
            page:SetParent(nil)
        end
    end)

    -- The Settings panel takes the page back when the player opens it there
    hooksecurefunc(page, "SetParent", function(_, parent)
        if parent ~= w then
            w:Hide()
        end
    end)

    w.Open = function()
        page:SetParent(w)
        page:ClearAllPoints()
        page:SetPoint("TOPLEFT", 10, -10)
        page:SetPoint("BOTTOMRIGHT", -10, 10)
        page:Show()
        w:Show()
    end

    return w
end

local ROW_HEIGHT = 18
local list

local function CreateList()
    -- Covers the screen, so that a click outside of the list closes it
    local cover = CreateFrame("Button", nil, UIParent)
    cover:SetAllPoints()
    cover:SetFrameStrata("FULLSCREEN_DIALOG")
    cover:RegisterForClicks("AnyUp")
    cover:SetScript("OnClick", cover.Hide)
    cover:SetScript("OnUpdate", function()
        if list.owner and not list.owner:IsVisible() then
            cover:Hide()
        end
    end)
    cover:Hide()

    list = CreateWindow(cover, "FULLSCREEN_DIALOG")
    CloseOnEscape(list, function() cover:Hide() end)
    list:Show()
    list.cover = cover
    list.rows = {}
end

local function GetRow(i)
    local row = list.rows[i]
    if not row then
        row = CreateFrame("Button", nil, list)
        local y = -14 - (i - 1) * ROW_HEIGHT
        row:SetHeight(ROW_HEIGHT)
        row:SetPoint("TOPLEFT", 14, y)
        row:SetPoint("TOPRIGHT", -14, y)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

        row.check = row:CreateTexture(nil, "ARTWORK")
        row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        row.check:SetSize(16, 16)
        row.check:SetPoint("LEFT")

        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", 20, 0)
        list.rows[i] = row
    end
    return row
end

-- entries: list of { text, checked, func }. Entries without func are titles.
-- Opens below owner, or at the cursor without one.
Gamepad.ShowList = function(owner, entries)
    if not list then
        CreateList()
    end
    list.owner = owner

    local width = owner and owner:GetWidth() - 48 or 80
    for i, entry in ipairs(entries) do
        local row = GetRow(i)
        row.text:SetFontObject(entry.func and "GameFontHighlightSmall" or "GameFontNormalSmall")
        row.text:SetText(entry.text)
        row.check:SetShown(entry.checked and true or false)
        row:SetEnabled(entry.func ~= nil)
        row:SetScript("OnClick", function()
            list.cover:Hide()
            entry.func()
        end)
        row:Show()
        width = math.max(width, row.text:GetStringWidth())
    end
    for i = #entries + 1, #list.rows do
        list.rows[i]:Hide()
    end

    list:SetSize(width + 48, #entries * ROW_HEIGHT + 28)
    list:ClearAllPoints()
    if owner then
        list:SetPoint("TOPLEFT", owner, "BOTTOMLEFT")
    else
        local x, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        list:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    end
    list.cover:Show()
    return list
end

-- Shows an EasyMenu style menu at the cursor. Submenus are put below their entry.
Gamepad.ShowMenu = function(settings)
    local entries = {}

    local function Add(menu, indent)
        for _, m in ipairs(menu) do
            local checked = m.checked
            if type(checked) == "function" then
                checked = checked(m)
            end

            table.insert(entries, {
                text = indent .. (m.text or ""),
                checked = checked,
                func = not m.isTitle and m.func and function()
                    m.func(m, { arg1 = m.arg1, arg2 = m.arg2 })
                end or nil,
            })

            if m.menuList then
                Add(m.menuList, indent .. "    ")
            end
        end
    end

    Add(settings, "")
    return Gamepad.ShowList(nil, entries)
end

local POPUP_HEIGHT = 130
local popups = {}

local function CreatePopup(info)
    local popup = CreateWindow(UIParent, "FULLSCREEN_DIALOG")
    CloseOnEscape(popup, function() popup:Hide() end)

    popup.message = popup:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    popup.message:SetPoint("TOP", 0, -22)
    popup.message:SetWidth(290)

    popup.accept = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
    popup.accept:SetSize(128, 22)
    popup.accept:SetPoint("BOTTOMRIGHT", popup, "BOTTOM", -6, 16)
    popup.accept:SetScript("OnClick", function()
        if not info.OnAccept(popup) then
            popup:Hide()
        end
    end)

    popup.cancel = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
    popup.cancel:SetSize(128, 22)
    popup.cancel:SetPoint("BOTTOMLEFT", popup, "BOTTOM", 6, 16)
    popup.cancel:SetScript("OnClick", function() popup:Hide() end)

    popup.EditBox = CreateFrame("EditBox", nil, popup, "InputBoxTemplate")
    popup.EditBox:SetSize(180, 24)
    popup.EditBox:SetPoint("BOTTOM", 0, 46)
    popup.EditBox:SetAutoFocus(false)
    popup.EditBox:SetScript("OnEnterPressed", function() popup.accept:Click() end)
    popup.EditBox:SetScript("OnEscapePressed", function() popup:Hide() end)
    return popup
end

-- The highest place on screen without another open popup
local function FindFreeSlot(popup)
    local used = {}
    for _, other in pairs(popups) do
        if other ~= popup and other:IsShown() then
            used[other.slot] = true
        end
    end

    local slot = 0
    while used[slot] do
        slot = slot + 1
    end
    return slot
end

-- info: an entry of StaticPopupDialogs. Only the fields used by this addon are supported.
-- Each entry has a popup of its own, so that different ones can be open together.
Gamepad.ShowPopup = function(info)
    local popup = popups[info] or CreatePopup(info)
    popups[info] = popup

    popup.slot = FindFreeSlot(popup)
    popup:ClearAllPoints()
    popup:SetPoint("TOP", 0, -135 - popup.slot * POPUP_HEIGHT)

    popup.message:SetText(info.text)
    popup.accept:SetText(info.button1)
    popup.cancel:SetText(info.button2)
    popup.EditBox:SetText("")
    popup.EditBox:SetShown(info.hasEditBox and true or false)
    popup:SetSize(340, info.hasEditBox and 125 or 95)
    popup:Show()

    if info.OnShow then
        info.OnShow(popup)
    end
    if info.hasEditBox then
        popup.EditBox:SetFocus()
        popup.EditBox:HighlightText()
    end
    return popup
end

ADDONSELF.ShowPopup = function(name)
    if Gamepad.IsActive() then
        Gamepad.ShowPopup(StaticPopupDialogs[name])
    else
        StaticPopup_Show(name)
    end
end

-- Like DropdownButton:SetupMenu. The generator may only use CreateRadio.
ADDONSELF.SetupDropdown = function(dropdown, generator)
    dropdown:SetupMenu(generator)

    local OpenMenu = dropdown.OpenMenu
    dropdown.OpenMenu = function(self)
        if not Gamepad.IsActive() then
            return OpenMenu(self)
        end
        if not self:IsEnabled() then
            return
        end

        local entries = {}
        generator(self, {
            CreateRadio = function(_, text, isSelected, setSelected, data)
                table.insert(entries, {
                    text = text,
                    checked = isSelected(data),
                    func = function()
                        setSelected(data)
                        self:GenerateMenu() -- updates the text, does not open the menu
                    end,
                })
            end,
        })
        Gamepad.ShowList(self, entries)
    end
end
