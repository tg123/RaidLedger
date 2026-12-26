local _, ADDONSELF = ...
local L = ADDONSELF.L
local RegEvent = ADDONSELF.regevent
local Database = ADDONSELF.db
local LE_ITEM_QUALITY_RARE = ADDONSELF.compat.LE_ITEM_QUALITY_RARE
local GetPopupEditBox = ADDONSELF.compat.GetPopupEditBox
local OpenSettings = ADDONSELF.compat.OpenSettings
local Gamepad = ADDONSELF.gamepad
local SetupDropdown = ADDONSELF.SetupDropdown
local ShowPopup = ADDONSELF.ShowPopup

local f = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)


local category = Settings.RegisterCanvasLayoutCategory(f, L["Raid Ledger"])
ADDONSELF.settingcategory = category
Settings.RegisterAddOnCategory(category)

local pageWindow
ADDONSELF.OpenOptions = function()
    if Gamepad.IsActive() then
        pageWindow = pageWindow or Gamepad.CreatePageWindow(f)
        pageWindow:Open()
    else
        OpenSettings(category)
    end
end

do
    local t = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    t:SetText(L["Raid Ledger"])
    t:SetPoint("TOPLEFT", f, 20, -15)
end

do
    local t = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    t:SetText(L["Feedback"] .. "  farmer1992@gmail.com")
    t:SetPoint("TOPLEFT", f, 20, -50)
end

local function CreateDropdown(label, x, y)
    local t = CreateFrame("DropdownButton", nil, f, "WowStyle1DropdownTemplate")
    t:SetPoint("TOPLEFT", f, x, y)
    t:SetWidth(135)

    local tt = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tt:SetPoint("BOTTOMLEFT", t, "TOPLEFT", 0, 3)
    tt:SetText(label)

    return t
end

-- choices: list of { text, value }
local function CreateConfigDropdown(label, x, y, key, default, choices)
    local function isSelected(value)
        return Database:GetConfigOrDefault(key, default) == value
    end

    local function setSelected(value)
        Database:SetConfig(key, value)
    end

    SetupDropdown(CreateDropdown(label, x, y), function(_, root)
        for _, choice in ipairs(choices) do
            root:CreateRadio(choice[1], isSelected, setSelected, choice[2])
        end
    end)
end

RegEvent("ADDON_LOADED", function()
    do
        local qualities = { { ALL, -1 } }
        for i = 0, getn(ITEM_QUALITY_COLORS)-4  do
            table.insert(qualities, { _G["ITEM_QUALITY"..i.."_DESC"], i })
        end

        CreateConfigDropdown(L["Minimum loot quality"], 20, -100, "filterlevel", LE_ITEM_QUALITY_RARE, qualities)
    end

    do
        -- TODO const, the same values are used in cli.lua and trade.lua
        local TYPE_ALL = 0
        local TYPE_RAID = 1
        local TYPE_DISABLE = 2

        local choices = {
            { ALL, TYPE_ALL },
            { L["In raid only"], TYPE_RAID },
            { NONE, TYPE_DISABLE },
        }

        CreateConfigDropdown(L["Auto-record loot"], 165, -100, "autoaddloot", TYPE_RAID, choices)
        CreateConfigDropdown(L["Ask for unpaid amount"], 315, -100, "popupoutstanding", TYPE_RAID, choices)
    end

    do
        local b = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
        b:SetPoint("TOPLEFT", f, 20, -145)

        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.text:SetPoint("LEFT", b, "RIGHT", 0, 1)
        b.text:SetText(L["Minimap icon"])
        b:SetChecked(Database:GetConfigOrDefault("minimapicon", true))
        b:SetScript("OnClick", function()
            Database:SetConfig("minimapicon", b:GetChecked())

            local icon = LibStub("LibDBIcon-1.0")
            if b:GetChecked() then
                icon:Show("RaidLedger")
            else
                icon:Hide("RaidLedger")
            end
        end)
    end

    do
        local raidbutton = nil

        local createbtn = function()
            if raidbutton then
                return
            end

            if _G.RaidFrame then
                local b = CreateFrame("Button", nil, _G.RaidFrame, "UIPanelButtonTemplate")
                b:SetWidth(100)
                b:SetHeight(20)
                b:SetPoint("TOPRIGHT", -25, 0)
                b:SetText(L["Raid Ledger"])
                b:SetScript("OnClick", function()
                    local GUI = ADDONSELF.gui
                    if GUI.mainframe:IsShown() then
                        GUI.mainframe:Hide()
                    else
                        GUI.mainframe:Show()
                    end
                end)

                raidbutton = b
            end
        end


        local b = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
        b:SetPoint("TOPLEFT", f, 150, -145)

        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.text:SetPoint("LEFT", b, "RIGHT", 0, 1)
        b.text:SetText(L["Raid frame button"])
        b:SetChecked(Database:GetConfigOrDefault("raidbutton", true))

        local showorhide = function()
            createbtn()
            if not raidbutton then
                return
            end

            if b:GetChecked() then
                raidbutton:Show()
            else
                raidbutton:Hide()
            end

        end

        showorhide()

        b:SetScript("OnClick", function()
            Database:SetConfig("raidbutton", b:GetChecked())
            showorhide()
        end)

    end

    local editDebitTemplate
    do
        local t = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
        t:SetPoint("TOPLEFT", f, 25, -230)
        t:SetWidth(550)
        t:SetHeight(200)
        t:SetBackdrop({ 
            bgFile = "Interface/Tooltips/UI-Tooltip-Background",
            edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
            tile = true,
            tileEdge = true,
            tileSize = 16,
            edgeSize = 16,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },    
        })
        t:SetBackdropColor(0, 0, 0);
    
        local s = CreateFrame("ScrollFrame", nil, t, "UIPanelScrollFrameTemplate")
        s:SetWidth(510)
        s:SetHeight(175)
        s:SetPoint("TOPLEFT", 10, -10)        

        local edit = CreateFrame("EditBox", nil, s)
        edit.cursorOffset = 0
        edit:SetWidth(500)
        edit:SetHeight(150)
        edit:SetAutoFocus(false)
        edit:EnableMouse(true)
        edit:SetMaxLetters(99999999)
        edit:SetMultiLine(true)
        edit:SetFontObject(GameTooltipText)
        edit:SetScript("OnTextChanged", function(self)
            ScrollingEdit_OnTextChanged(self, s)
        end)
        edit:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
        edit:SetScript("OnEscapePressed", edit.ClearFocus)

        s:SetScrollChild(edit)

        editDebitTemplate = edit
    end    

    do
        local t = CreateDropdown(L["Expense template"], 20, -200)
        t:SetDefaultText(NONE)

        local templates = Database:GetConfigOrDefault("debittemplates", {})
        local selected = Database:GetConfigOrDefault("debittemplateidx", nil)

        -- Call after changing the templates or the selection from outside the menu
        local refresh = function()
            t:SetEnabled(#templates > 0)
            t:GenerateMenu()
        end

        ADDONSELF.GetDebitTemplate = function(idx)
            local idx = idx or selected or "NOTEXISTS"
            local s = templates[idx] and templates[idx].value or ""
            local output = {}

            s = string.gsub(s,"(#.[^\n]*\n)", "")

            for _, line in ipairs({strsplit("\n", s)}) do
                line = strtrim(line)
                if line ~= nil and line ~= "" then
                    local x = {strsplit(" ", line)}
                    if #x >= 3 then
                        (function()
                            local costtype = x[#x]
                            table.remove(x, #x)
                            local cost = tonumber(x[#x])
                            table.remove(x, #x)
                            local reason = strtrim(table.concat(x, " "))

                            if costtype == "G" then
                                costtype = "GOLD"
                            elseif costtype == "%" then
                                costtype = "PROFIT_PERCENT"
                            elseif costtype == "%%" then
                                costtype = "REVENUE_PERCENT"
                            elseif costtype == "*" then
                                costtype = "MUL_AVG"
                            else
                                return
                            end

                            if not cost then
                                return
                            end

                            if reason == "" then
                                return
                            end

                            table.insert( output, 1, {
                                costtype = costtype,
                                cost = cost,
                                reason = reason,
                            } )
                        end)()
                    end

                end

            end

            return output
        end

        local selectTemplate = function(idx)
            selected = idx
            Database:SetConfig("debittemplateidx", idx)

            local v = templates[idx] and templates[idx].value or ""
            editDebitTemplate:SetText(v)
        end

        local create = function(name)
            table.insert(templates, { name = name })
        end

        local save = function(force)
            local v = editDebitTemplate:GetText()
            if not force and v == "" then
                return
            end
            if (not selected) or (not templates[selected]) then
                create(date())
                selected = #templates
                refresh()
            end

            templates[selected].value = v
        end
        editDebitTemplate:SetScript("OnTextChanged", function() save(false) end)

        local isSelected = function(idx) return idx == selected end
        SetupDropdown(t, function(_, root)
            for i, template in ipairs(templates) do
                root:CreateRadio(template.name, isSelected, selectTemplate, i)
            end
        end)

        selectTemplate(selected)
        refresh()

        local popctx = {}

        StaticPopupDialogs["RAIDLEDGER_DEBIT_TEMPLATE_NAME"].OnShow = function(self)
            local c = popctx.current

            if c and templates[c] then
                GetPopupEditBox(self):SetText(templates[c].name or "")
            end
        end


        StaticPopupDialogs["RAIDLEDGER_DEBIT_TEMPLATE_NAME"].OnAccept = function(self)
            local c = popctx.current

            -- if c then rename
            if c and templates[c] then
                local n = GetPopupEditBox(self):GetText()
                if n ~= "" then
                    templates[c].name = n
                    refresh()
                end
                return
            end

            create(GetPopupEditBox(self):GetText())
            selectTemplate(#templates)
            refresh()
        end

        do
            local b = CreateFrame("Button", nil, f, "GameMenuButtonTemplate")
            b:SetWidth(70)
            b:SetHeight(25)
            b:SetPoint("TOPLEFT", t, 145, 0)
            b:SetText(NEW)
            b:SetScript("OnClick", function()
                popctx.current = nil
                ShowPopup("RAIDLEDGER_DEBIT_TEMPLATE_NAME")
            end)
        end

        do
            local b = CreateFrame("Button", nil, f, "GameMenuButtonTemplate")
            b:SetWidth(70)
            b:SetHeight(25)
            b:SetPoint("TOPLEFT", t, 220, 0)
            b:SetText(SAVE)
            b:SetScript("OnClick", function() save(true) end)
        end

        do
            local b = CreateFrame("Button", nil, f, "GameMenuButtonTemplate")
            b:SetWidth(70)
            b:SetHeight(25)
            b:SetPoint("TOPLEFT", t, 295, 0)
            b:SetText(DELETE)
            b:SetScript("OnClick", function()
                if selected then
                    table.remove(templates, selected)
                end

                selectTemplate(#templates > 0 and #templates or nil)
                refresh()
            end)
        end
       
        do
            local b = CreateFrame("Button", nil, f, "GameMenuButtonTemplate")
            b:SetWidth(70)
            b:SetHeight(25)
            b:SetPoint("TOPLEFT", t, 370, 0)
            b:SetText(L["Rename"])
            b:SetScript("OnClick", function()
                if selected and templates[selected] then
                    popctx.current = selected
                    ShowPopup("RAIDLEDGER_DEBIT_TEMPLATE_NAME")
                end
            end)
        end

        do
            local b = CreateFrame("Button", nil, f, "GameMenuButtonTemplate")
            b:SetWidth(125)
            b:SetHeight(25)
            b:SetPoint("TOPLEFT", t, 445, 0)
            b:SetText(L["Import from ledger"])
            b:SetScript("OnClick", function()
                local items = Database:GetCurrentLedger()["items"]
                local all = {}
                local s = ""

                for _, item in pairs(items or {}) do
                    local c = item["cost"] or 0
                    local t = item["type"]
                    local ct = item["costtype"] or "GOLD"
                    local d = item["detail"]["displayname"] or ""

                    if t == "DEBIT" then
                        local x
                        if ct == "GOLD" then
                            x = d .. " " .. c .. " G"
                        elseif ct == "PROFIT_PERCENT" then
                            x = d .. " " .. c .. " %"
                        elseif ct == "REVENUE_PERCENT" then
                            x = d .. " " .. c .. " %%"
                        elseif ct == "MUL_AVG" then
                            x = d .. " " .. c .. " *"
                        end
                        s = x .. "\r\n" .. s
                        all[x] = true
                    end
                end

                editDebitTemplate:SetText(strtrim(editDebitTemplate:GetText() .. "\r\n" .. s))
                save()
            end)
        end

        local editDebitTemplate
        do
            local t = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)

            local tt = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            tt:SetPoint("BOTTOMLEFT", t, "TOPLEFT", 10, 0)
            tt:SetText(L["Auto-record blacklist"])

            t:SetPoint("TOPLEFT", f, 25, -450)
            t:SetWidth(550)
            t:SetHeight(100)
            t:SetBackdrop({ 
                bgFile = "Interface/Tooltips/UI-Tooltip-Background",
                edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
                tile = true,
                tileEdge = true,
                tileSize = 16,
                edgeSize = 16,
                insets = { left = 2, right = 2, top = 2, bottom = 2 },    
            })
            t:SetBackdropColor(0, 0, 0);
        
            local s = CreateFrame("ScrollFrame", nil, t, "UIPanelScrollFrameTemplate")
            s:SetWidth(510)
            s:SetHeight(75)
            s:SetPoint("TOPLEFT", 10, -10)        
    
            local edit = CreateFrame("EditBox", nil, s)
            edit.cursorOffset = 0
            edit:SetWidth(500)
            edit:SetHeight(150)
            edit:SetAutoFocus(false)
            edit:EnableMouse(true)
            edit:SetMaxLetters(99999999)
            edit:SetMultiLine(true)
            edit:SetFontObject(GameTooltipText)
            edit:SetScript("OnTextChanged", function(self)
                ScrollingEdit_OnTextChanged(self, s)
                Database:SetConfig("filteritems", edit:GetText())
            end)
            edit:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
            edit:SetScript("OnEscapePressed", edit.ClearFocus)
    
            s:SetScrollChild(edit)
            edit:SetText(Database:GetConfigOrDefault("filteritems", L["# One item per line: item name or item ID"] .. "\n" .. L["# Lines starting with # are ignored"] .. "\n"))
        end    
    
          
    end

end)



StaticPopupDialogs["RAIDLEDGER_DEBIT_TEMPLATE_NAME"] = {
    text = L["Expense template name"],
    button1 = ACCEPT,
    button2 = CANCEL,
    hasEditBox = true,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    multiple = 0,
    OnAccept = function()
    end,
    OnShow = function()
    end,
}
