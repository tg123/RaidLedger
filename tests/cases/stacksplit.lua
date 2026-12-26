local _, ADDONSELF = ...
local T = ADDONSELF.test
local GUI = ADDONSELF.gui
local Database = ADDONSELF.db
local OpenStackSplit = ADDONSELF.compat.OpenStackSplit
local items, linen = T.items, T.linen

local hidden = CreateFrame("Frame")
hidden:Hide()

-- Under a hidden parent OnShow and OnHide do not fire. On clients with the gamepad UI those
-- handlers can reach protected functions, which would be blocked when called from here.
local function withStackSplit(fn)
    local frame = StackSplitFrame
    if frame:IsShown() then
        error("close the stack split window first", 2)
    end

    local parent, strata, level = frame:GetParent(), frame:GetFrameStrata(), frame:GetFrameLevel()
    frame:SetParent(hidden)
    local ok, err = pcall(fn, frame, StackSplitOkayButton_OnClick or StackSplitFrameOkay_Click)
    frame:Hide()
    frame:SetParent(parent)
    frame:SetFrameStrata(strata)
    frame:SetFrameLevel(level)

    if not ok then
        error(err, 0)
    end
end

-- Runs the real icon column code on a private cell, so the visible loot table is not touched.
local function createIconCell(idx)
    local cell = CreateFrame("Button", nil, hidden)
    local row = { cols = { cell } }
    local rowdata = { cols = { { value = idx } } }
    local st = {
        GetRow = function() return rowdata end,
        GetCell = function() end,
    }

    GUI.lootLogFrame.cols[2].DoCellUpdate(row, cell, nil, nil, 1, 1, 2, true, st)
    return cell
end

local function clickIconAndConfirm(count)
    local cell = createIconCell(1)
    withStackSplit(function(frame, confirm)
        cell:GetScript("OnClick")(cell, "LeftButton")
        T.assert.equal(items()[1]["detail"]["count"], frame.split, "count offered")
        frame.split = count
        confirm()
    end)
end

T.describe("stack split", function()
    T.it("opens with the count and confirms it", function()
        withStackSplit(function(frame, confirm)
            local text = frame.StackSplitText or StackSplitText
            for count, expected in pairs({ [1] = 1, [42] = 42, [999] = 999, [1200] = 999 }) do
                local owner = CreateFrame("Frame", nil, hidden)
                local confirmed
                owner.SplitStack = function(_, split) confirmed = split end

                OpenStackSplit(owner, 999, count)
                T.assert.equal(expected, tonumber(text:GetText()), "text for " .. count)
                confirm()
                T.assert.equal(expected, confirmed, "confirmed for " .. count)
            end
        end)
    end)

    T.it_with_ledger("from the loot icon sets the count", function()
        if IsShiftKeyDown() then
            T.skip("Shift is held")
        end

        Database:AddLoot(linen(), 10, "Bob", 0, true)
        clickIconAndConfirm(4)
        T.assert.equal(1, #items(), "entries")
        T.assert.equal(4, items()[1]["detail"]["count"], "count")
    end)

    T.it_with_ledger("from the loot icon with Shift splits the entry", function()
        if not IsShiftKeyDown() then
            T.skip("hold Shift while running the tests")
        end

        Database:AddLoot(linen(), 10, "Bob", 0, true)
        clickIconAndConfirm(4)
        T.assert.equal(2, #items(), "entries")
        T.assert.equal(6, items()[1]["detail"]["count"], "count left")
        T.assert.equal(4, items()[2]["detail"]["count"], "count split off")
        T.assert.equal("Bob", items()[2]["beneficiary"])
    end)
end)
