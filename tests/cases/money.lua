local _, ADDONSELF = ...
local T = ADDONSELF.test
local L = ADDONSELF.L
local Database = ADDONSELF.db
local calcavg = ADDONSELF.calcavg

T.describe("gold split", function()
    T.it("handles all cost types", function()
        local entries = {
            { type = "CREDIT", cost = 100 },
            { type = "CREDIT", cost = 50 },
            { type = "DEBIT", cost = 10, costtype = "GOLD" },
            { type = "DEBIT", cost = 10, costtype = "REVENUE_PERCENT" },
            { type = "DEBIT", cost = 20, costtype = "PROFIT_PERCENT" },
            { type = "DEBIT", cost = 1, costtype = "MUL_AVG" },
        }

        local profit, avg, revenue, expense = calcavg(entries, 4)
        T.assert.equal(150 * 10000, revenue, "revenue")
        T.assert.equal(15 * 10000, entries[4]["costcache"], "10% of revenue")
        T.assert.equal(25 * 10000, entries[5]["costcache"], "20% of the 125 gold left")
        T.assert.equal(20 * 10000, avg, "average for 4 members and 1 extra share")
        T.assert.equal(20 * 10000, entries[6]["costcache"], "extra share")
        T.assert.equal(70 * 10000, expense, "expense")
        T.assert.equal(80 * 10000, profit, "profit")
    end)

    T.it("handles rounding, no members and a loss", function()
        local entries = { { type = "CREDIT", cost = 10 } }
        T.assert.equal(33333, (select(2, calcavg(entries, 3))), "average")
        T.assert.equal(30000, (select(2, calcavg(entries, 3, nil, nil, { rounddown = true }))), "rounded down")
        T.assert.equal(0, (select(2, calcavg(entries, 0))), "average without members")

        table.insert(entries, { type = "DEBIT", cost = 25 })
        local profit, avg = calcavg(entries, 3)
        T.assert.equal(0, profit, "profit after a loss")
        T.assert.equal(0, avg, "average after a loss")
    end)
end)

T.describe("export", function()
    T.it_with_ledger("writes csv and text", function()
        Database:AddCredit("Sold", "Bob", 5)
        Database:AddDebit("Repair", "Amy", 20, "PROFIT_PERCENT")

        T.assert.equal(
            L["Income"] .. ",[Sold],1,Bob,5,\r\n"
                .. L["Expense"] .. ",[Repair],1,Amy,1,20 % " .. L["Net profit"] .. "\r\n",
            ADDONSELF.genexport(T.items(), 2, { format = "csv" }), "csv")

        local text = ADDONSELF.genexport(T.items(), 2, {})
        local average = L["Share per member"] .. ":" .. ADDONSELF.GetMoneyStringL(20000)
        T.assert.is_true(text:find(average, 1, true), "average in the text export")
    end)
end)
