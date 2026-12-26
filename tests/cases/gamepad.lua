local _, ADDONSELF = ...
local T = ADDONSELF.test
local Gamepad = ADDONSELF.gamepad

local hidden = CreateFrame("Frame")
hidden:Hide()

local function click(button)
    button:GetScript("OnClick")(button, "LeftButton")
end

-- Like T.it, as if the gamepad UI was enabled
local function itOnGamepad(name, fn)
    T.it(name, function()
        local IsActive = Gamepad.IsActive
        Gamepad.IsActive = function() return true end
        local ok, err = pcall(fn)
        Gamepad.IsActive = IsActive

        if not ok then
            error(err, 0)
        end
    end)
end

T.describe("gamepad UI", function()
    itOnGamepad("shows a page in a window and gives it back", function()
        local page = CreateFrame("Frame", nil, hidden)
        local window = Gamepad.CreatePageWindow(page)
        window:Open()
        T.assert.is_true(window:IsShown() and page:IsShown(), "shown")
        T.assert.equal(window, page:GetParent(), "parent")

        window:Hide()
        T.assert.is_false(page:IsShown(), "page after closing")
        T.assert.equal(nil, page:GetParent(), "parent after closing")
    end)

    itOnGamepad("dropdowns use the plain list", function()
        local selected = "a"
        local dropdown = CreateFrame("DropdownButton", nil, UIParent, "WowStyle1DropdownTemplate")
        dropdown:SetPoint("CENTER")
        ADDONSELF.SetupDropdown(dropdown, function(_, root)
            for _, value in ipairs({ "a", "b" }) do
                root:CreateRadio(value, function(v) return v == selected end, function(v) selected = v end, value)
            end
        end)

        dropdown:OpenMenu()
        local list = Gamepad.ShowList(dropdown, {})
        list.cover:Hide()
        dropdown:OpenMenu()
        T.assert.is_true(list.cover:IsShown(), "list is open")
        T.assert.is_true(list.rows[1].check:IsShown(), "a is checked")
        T.assert.is_false(list.rows[2].check:IsShown(), "b is checked")

        click(list.rows[2])
        dropdown:Hide()
        T.assert.equal("b", selected)
        T.assert.is_false(list.cover:IsShown(), "list is closed")
    end)

    itOnGamepad("menus are flattened and run their entries", function()
        local got
        local list = Gamepad.ShowMenu({
            { text = "title", isTitle = true, func = function() got = "title" end },
            { text = "parent", menuList = {
                { text = "child", arg1 = 7, checked = function(m) return m.arg1 == 7 end, func = function(m) got = m.arg1 end },
            } },
        })
        T.assert.is_false(list.rows[1]:IsEnabled(), "title can be clicked")
        T.assert.is_false(list.rows[2]:IsEnabled(), "parent can be clicked")
        T.assert.is_true(list.rows[3].check:IsShown(), "child is checked")
        click(list.rows[3])
        T.assert.equal(7, got)
    end)

    itOnGamepad("list rows are below each other", function()
        local entries = {}
        for i = 1, 5 do
            entries[i] = { text = "row " .. i, func = function() end }
        end
        local list = Gamepad.ShowList(nil, entries)
        local tops, heights = {}, {}
        for i = 1, 5 do
            tops[i], heights[i] = list.rows[i]:GetTop(), list.rows[i]:GetHeight()
        end
        list.cover:Hide()

        if not tops[1] then
            T.skip("needs the layout of a real client")
        end
        for i = 1, 5 do
            T.assert.is_true(math.abs(heights[i] - heights[1]) < 0.5 and heights[i] > 10, "height of row " .. i)
            T.assert.is_true(i == 1 or tops[i] < tops[i - 1] - 10, "position of row " .. i)
        end
    end)

    itOnGamepad("different popups can be open together", function()
        local accepted = {}
        local function info(name)
            return { text = name, button1 = "OK", button2 = "Cancel", OnAccept = function() table.insert(accepted, name) end }
        end
        local first, second = Gamepad.ShowPopup(info("first")), Gamepad.ShowPopup(info("second"))
        T.assert.is_true(first:IsShown() and second:IsShown(), "both are open")
        T.assert.is_true(first.slot ~= second.slot, "different places")

        click(first.accept)
        T.assert.same({ "first" }, accepted)
        T.assert.is_true(second:IsShown(), "second stays open")
        second:GetScript("OnKeyDown")(second, "A")
        T.assert.is_true(second:IsShown(), "other keys keep it open")
        second:GetScript("OnKeyDown")(second, "ESCAPE")
        T.assert.is_false(second:IsShown(), "Escape closes it")
        T.assert.same({ "first" }, accepted, "Escape does not accept")
    end)

    itOnGamepad("popups pass their text on", function()
        local got
        local popup = Gamepad.ShowPopup({
            text = "Name", button1 = "OK", button2 = "Cancel", hasEditBox = true,
            OnShow = function(self) ADDONSELF.compat.GetPopupEditBox(self):SetText("old") end,
            OnAccept = function(self) got = ADDONSELF.compat.GetPopupEditBox(self):GetText() end,
        })
        T.assert.equal("old", popup.EditBox:GetText(), "prefilled")
        popup.EditBox:SetText("new")
        click(popup.accept)
        T.assert.equal("new", got)
        T.assert.is_false(popup:IsShown(), "popup is closed")
    end)
end)
