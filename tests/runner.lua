-- In-game test runner. Registers /raidledgertest. Loaded only via the packager
-- #@debug@ block in RaidLedger.toc, so users on Curse/Wago never see this.

local _, ADDONSELF = ...

local Print = ADDONSELF.print

-- Pop-up with a single multi-line editbox so the full log can be
-- Ctrl+A / Ctrl+C'd out of the client, no chat-scrollback hunting.
local logFrame
local function show_log(text)
    local f = logFrame
    if not f then
        f = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        f:SetSize(720, 520)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetBackdrop({
            bgFile = "Interface/Tooltips/UI-Tooltip-Background",
            edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
        f:SetBackdropColor(0, 0, 0, 0.92)

        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOP", 0, -14)
        title:SetText("RaidLedger test log  (Ctrl+A then Ctrl+C to copy)")

        local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        close:SetSize(80, 22)
        close:SetPoint("BOTTOMRIGHT", -16, 14)
        close:SetText(CLOSE)
        close:SetScript("OnClick", function() f:Hide() end)

        -- The template names its scroll bar after the frame on some clients.
        local scroll = CreateFrame("ScrollFrame", "RaidLedgerTestLogScroll", f, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 16, -36)
        scroll:SetPoint("BOTTOMRIGHT", -36, 46)

        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true)
        edit:SetAutoFocus(false)
        edit:SetFontObject(ChatFontNormal)
        edit:SetWidth(640)
        edit:SetScript("OnEscapePressed", function() f:Hide() end)
        scroll:SetScrollChild(edit)
        f.edit = edit

        logFrame = f
    end
    f.edit:SetText(text)
    f.edit:HighlightText()
    f.edit:SetFocus()
    f:Show()
end

SLASH_RAIDLEDGERTEST1 = "/raidledgertest"
SlashCmdList["RAIDLEDGERTEST"] = function(msg)
    if InCombatLockdown() then
        Print("|cFFFF6060Tests cannot run in combat|r")
        return
    end

    local filter = strtrim(msg or "")
    local lines = {}
    local function append(line)
        DEFAULT_CHAT_FRAME:AddMessage(line)
        lines[#lines + 1] = line
    end

    append(filter == "" and "Running RaidLedger tests..."
        or ("Running RaidLedger tests matching %q..."):format(filter))

    -- One test per frame; the pop-up opens after all of them have finished.
    ADDONSELF.test.run(append, function(passed, failed, _, selected)
        local skipped = selected - passed - failed
        local summary
        if selected == 0 then
            summary = ("No tests matched %q"):format(filter)
        elseif failed > 0 then
            summary = ("%d test(s) failed"):format(failed)
        elseif passed > 0 then
            summary = ("%d test(s) passed"):format(passed)
        else
            summary = "No tests passed"
        end
        if skipped > 0 then
            summary = summary .. (", %d skipped"):format(skipped)
        end

        local color = failed == 0 and passed > 0 and "|cFF60FF60" or "|cFFFF6060"
        Print(color .. summary .. "|r")
        lines[#lines + 1] = summary
        show_log(table.concat(lines, "\n"))
    end, filter)
end
