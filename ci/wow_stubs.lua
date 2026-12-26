-- Minimal stand-in for the WoW client, enough to load the whole addon and run its tests.
-- Returns newClient(layout, shiftDown), which creates the global environment of one client.

local function noop() end

-- WoW extends the string library, which all environments share.
rawset(string, "join", function(separator, ...)
    return table.concat({ ... }, separator)
end)

local function charset(chars)
    return "[" .. chars:gsub("%W", "%%%0") .. "]"
end

local Widget = {}

local function isVisible(widget)
    while widget do
        if not widget.shown then
            return false
        end
        widget = widget.parent
    end
    return true
end

local function runScript(widget, name)
    if widget.scripts[name] then
        widget.scripts[name](widget)
    end
end

function Widget:SetText(text) self.textValue = tostring(text) end
function Widget:GetText() return self.textValue end
function Widget:SetChecked(checked) self.checked = checked and true or false end
function Widget:GetChecked() return self.checked end
function Widget:SetScript(name, script) self.scripts[name] = script end
function Widget:GetScript(name) return self.scripts[name] end
function Widget:SetParent(parent) self.parent = parent end
function Widget:GetParent() return self.parent end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return isVisible(self) end
function Widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Widget:IsEnabled() return not self.disabled end
function Widget:SetEnabled(enabled) self.disabled = not enabled end
function Widget:GetEffectiveScale() return 1 end
function Widget:GetFrameStrata() return "MEDIUM" end
function Widget:SetFrameStrata() end
function Widget:GetFrameLevel() return 1 end
function Widget:SetFrameLevel() end
function Widget:GetWidth() return 100 end
function Widget:GetHeight() return 100 end
function Widget:GetStringWidth() return 100 end

function Widget:Show()
    local wasVisible = isVisible(self)
    self.shown = true
    if not wasVisible and isVisible(self) then
        runScript(self, "OnShow")
    end
end

function Widget:Hide()
    local wasVisible = isVisible(self)
    self.shown = false
    if wasVisible then
        runScript(self, "OnHide")
    end
end

local function newWidget(parent, strict)
    local widget = { parent = parent, shown = true, checked = false, textValue = "", scripts = {} }
    return setmetatable(widget, {
        __index = function(_, key)
            if Widget[key] then
                return Widget[key]
            end
            -- Layout and styling methods do not matter here. Strict widgets do not fake them,
            -- so that the addon can check which methods exist.
            if not strict and type(key) == "string" and key:match("^%u") then
                return noop
            end
        end,
    })
end

-- The part of DropdownButton that the addon uses. The items of the last menu are in "radios".
function Widget:GenerateMenu()
    local radios = {}
    self.radios = radios
    self.menuGenerator(self, {
        CreateRadio = function(_, text, isSelected, setSelected, data)
            table.insert(radios, { text = text, isSelected = isSelected, setSelected = setSelected, data = data })
        end,
    })
end
function Widget:SetupMenu(generator)
    self.menuGenerator = generator
    self:GenerateMenu()
end

function Widget:CreateTexture() return newWidget(self) end
function Widget:CreateFontString() return newWidget(self) end
function Widget:CreateAnimationGroup() return newWidget(self) end
function Widget:CreateAnimation() return newWidget(self) end

-- "methods": the stack split API is on the frame, as on Retail and 1.60.
-- "globals": it is made of global functions, as on the other Classic clients.
local function addStackSplit(env, layout)
    local frame = newWidget(env.UIParent, true)
    local text = newWidget(frame)
    frame.shown = false

    local function open(maxStack, owner, _, _, minSplit)
        frame.maxStack, frame.owner, frame.split = maxStack, owner, minSplit
        text:SetText(frame.split)
        frame:Show()
    end

    local function update(maxStack)
        frame.maxStack = maxStack
        if frame.split > maxStack then
            frame.split = maxStack
            text:SetText(frame.split)
        end
    end

    local function confirm()
        frame:Hide()
        frame.owner.SplitStack(frame.owner, frame.split)
    end

    env.StackSplitFrame = frame
    if layout == "methods" then
        frame.StackSplitText = text
        frame.OpenStackSplitFrame = function(_, ...) open(...) end
        frame.UpdateStackSplitFrame = function(_, ...) update(...) end
        env.StackSplitOkayButton_OnClick = confirm
    else
        env.StackSplitText = text
        env.OpenStackSplitFrame = open
        env.UpdateStackSplitFrame = update
        env.StackSplitFrameOkay_Click = confirm
    end
end

-- "methods": the Settings panel supports the gamepad, as on Retail and 1.60, so that
-- OpenToCategory reaches code that is blocked for addons.
local function addSettings(env, layout)
    local panel = newWidget(env.UIParent, true)
    local categories, current = {}, nil
    panel.shown = false

    panel.Open = function(self)
        self:Show()
        current = nil
    end
    panel.SelectCategory = function(_, category) current = category end
    panel.GetCurrentCategory = function() return current end
    panel.GetCategoryList = function()
        return { GetCategory = function(_, id) return categories[id] end }
    end
    if layout == "methods" then
        panel.FocusContainer = function() error("Interface action failed because of an AddOn") end
    end

    env.SettingsPanel = panel
    env.HideUIPanel = function(frame) frame:Hide() end
    env.Settings = {
        RegisterCanvasLayoutCategory = function()
            local id = #categories + 1
            return { GetID = function() return id end, SetExpanded = noop }
        end,
        RegisterAddOnCategory = function(category) categories[category:GetID()] = category end,
        OpenToCategory = function(id)
            panel:Open()
            if panel.FocusContainer then
                panel:FocusContainer()
            end
            panel:SelectCategory(categories[id])
        end,
    }
end

return function(layout, shiftDown)
    local env = setmetatable({}, { __index = _G })
    env._G = env

    for _, name in ipairs({
        "AutoCompleteEditBox_SetAutoCompleteSource", "EnumerateFrames", "FauxScrollFrame_Update",
        "GetCurrentKeyBoardFocus", "GetRaidRosterInfo", "HandleModifiedItemClick", "InCombatLockdown",
        "IsInRaid", "RaidFrame_LoadUI", "SetItemRef",
    }) do
        env[name] = noop
    end

    for _, name in ipairs({
        "ACCEPT", "ALL", "CANCEL", "CHANNEL", "CLOSE", "DELETE", "FILTER", "GROUP", "GUILD", "NEW",
        "NONE", "OPTIONS", "RAID", "SAVE", "START",
    }) do
        env[name] = name
    end

    env.floor, env.mod, env.random, env.time, env.date = math.floor, math.fmod, math.random, os.time, os.date
    env.strfind, env.strmatch, env.strbyte, env.tinsert = string.find, string.match, string.byte, table.insert
    env.getn = function(t) return #t end
    env.wipe = function(t)
        for key in pairs(t) do
            t[key] = nil
        end
        return t
    end
    env.strsplit = function(delimiters, text)
        local parts = {}
        for part in (text .. delimiters:sub(1, 1)):gmatch("(.-)" .. charset(delimiters)) do
            table.insert(parts, part)
        end
        return unpack(parts)
    end
    env.strtrim = function(text, chars)
        local set = chars and charset(chars) or "%s"
        return (text:gsub("^" .. set .. "+", ""):gsub(set .. "+$", ""))
    end

    env.COPPER_PER_SILVER, env.SILVER_PER_GOLD = 100, 100
    env.GOLD_AMOUNT_SYMBOL, env.SILVER_AMOUNT_SYMBOL, env.COPPER_AMOUNT_SYMBOL = "g", "s", "c"
    env.GOLD_AMOUNT_TEXTURE_STRING = "%sg"
    env.LOOT_ITEM = "%s receives loot: %s."
    env.LOOT_ITEM_MULTIPLE = "%s receives loot: %sx%d."
    env.LOOT_ITEM_SELF = "You receive loot: %s."
    env.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
    env.MAX_RAID_MEMBERS, env.NUM_RAID_GROUPS = 40, 8
    env.ITEM_QUALITY_COLORS = { [0] = {}, {}, {}, {}, {}, {}, {}, {} }
    env.GREEN_FONT_COLOR = { WrapTextInColorCode = function(_, text) return text end }
    env.LIGHTBLUE_FONT_COLOR = env.GREEN_FONT_COLOR
    env.Enum = { ItemQuality = { Rare = 3 }, AutoCompletePriority = { InGroup = 2 } }
    env.SlashCmdList, env.StaticPopupDialogs = {}, {}

    env.GetLocale = function() return "enUS" end
    env.GetMoneyString = tostring
    env.GetCursorPosition = function() return 0, 0 end
    env.UnitName = function() return "Player" end
    env.IsShiftKeyDown = function() return shiftDown end
    env.FauxScrollFrame_GetOffset = function() return 0 end
    env.C_Timer = { After = noop, NewTimer = noop, NewTicker = noop }
    env.C_ChatInfo = { SendChatMessage = noop }
    env.C_BattleNet = { SendWhisper = noop }
    env.MenuUtil = { CreateContextMenu = noop }

    local link = "|cffffffff|Hitem:2589::::::::|h[Linen Cloth]|h|r"
    local linen = { ["2589"] = true, ["Linen Cloth"] = true, [link] = true }
    env.C_Item = {
        GetItemInfo = function(item)
            if linen[tostring(item)] then
                return "Linen Cloth", link, 1, 5, 0, "Tradeskill", "Cloth", 20
            end
        end,
        GetItemIconByID = function(item)
            return linen[tostring(item)] and 132889 or nil
        end,
    }

    env.hooksecurefunc = function(owner, name, hook)
        if type(owner) == "string" then
            owner, name, hook = env, owner, name
        end
        if type(owner) ~= "table" or type(owner[name]) ~= "function" or type(hook) ~= "function" then
            error('Usage: hooksecurefunc([table,] "function", hookfunc)', 2)
        end
    end

    local listeners = {}
    env.UIParent = newWidget()
    env.CreateFrame = function(_, name, parent)
        local frame = newWidget(parent)
        frame.RegisterEvent = function(self, event)
            listeners[event] = listeners[event] or {}
            listeners[event][self] = true
        end
        if name then
            env[name] = frame
        end
        return frame
    end
    env.Minimap, env.TradeFrame = newWidget(env.UIParent), newWidget(env.UIParent)
    env.DEFAULT_CHAT_FRAME = {
        AddMessage = function(_, message)
            print((message:gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
        end,
    }
    addStackSplit(env, layout)
    addSettings(env, layout)

    local function fire(event, ...)
        for frame in pairs(listeners[event] or {}) do
            frame.scripts.OnEvent(frame, event, ...)
        end
    end

    return env, fire
end
