local _, ADDONSELF = ...
local T = ADDONSELF.test
local Database = ADDONSELF.db
local items, linen = T.items, T.linen

T.describe("ledger", function()
    T.it("is connected to the loot table", function()
        -- registered right after GUI:Init, so it is missing if Init failed
        T.assert.is_true(#Database.ledgerItemsChangedCallback > 0, "change callback registered")
    end)

    T.it_with_ledger("adds and removes entries and starts a new ledger", function()
        Database:AddCredit("Sold", "Bob", 5)
        Database:AddDebit("Repair", "Amy", 10, "PROFIT_PERCENT")
        T.assert.equal("CREDIT", items()[1]["type"])
        T.assert.equal("GOLD", items()[1]["costtype"], "default cost type")
        T.assert.equal("DEBIT", items()[2]["type"])
        T.assert.equal("PROFIT_PERCENT", items()[2]["costtype"])

        Database:RemoveEntry(1)
        T.assert.equal(1, #items(), "entries after remove")
        T.assert.equal("Repair", items()[1]["detail"]["displayname"])

        Database:NewLedger()
        T.assert.equal(0, #items(), "entries in the new ledger")
    end)
end)

T.describe("loot", function()
    T.it_with_ledger("is filtered by quality unless forced", function()
        local link = linen()
        Database:AddLoot(link, 1, "Bob", 0)
        T.assert.equal(0, #items(), "common item with the default filter")

        Database:AddLoot(link, 1, "Bob", 0, true)
        T.assert.equal(1, #items(), "forced item")
    end)

    T.it_with_ledger("merges unpaid stacks per beneficiary", function()
        local link = linen()
        Database:SetConfig("filterlevel", 0)
        Database:AddLoot(link, 2, "Bob", 0)
        Database:AddLoot(link, 3, "Bob", 0)
        Database:AddLoot(link, 1, "Amy", 0)
        T.assert.equal(2, #items(), "entries")
        T.assert.equal(5, items()[1]["detail"]["count"], "merged count")

        items()[1]["cost"] = 7
        Database:AddLoot(link, 1, "Bob", 0)
        T.assert.equal(3, #items(), "entries after payment")
    end)

    T.it_with_ledger("can be blacklisted by name, link text and id", function()
        local link, name, id = linen()
        Database:SetConfig("filterlevel", 0)

        for _, line in ipairs({ name, "[" .. name .. "]", tostring(id) }) do
            Database:SetConfig("filteritems", "# comment\n" .. line .. "\n")
            Database:AddLoot(link, 1, "Bob", 0)
            T.assert.equal(0, #items(), "entries with " .. line)
        end

        Database:SetConfig("filteritems", "# " .. name .. "\n")
        Database:AddLoot(link, 1, "Bob", 0)
        T.assert.equal(1, #items(), "entries with the name commented out")
    end)

    T.it("messages of this client can be parsed", function()
        local link = linen()
        local player, item, count = ADDONSELF.deformat(LOOT_ITEM_MULTIPLE:format("Bob", link, 3), LOOT_ITEM_MULTIPLE)
        T.assert.equal("Bob", player)
        T.assert.equal(link, item)
        T.assert.equal(3, tonumber(count))

        item, count = ADDONSELF.deformat(LOOT_ITEM_SELF_MULTIPLE:format(link, 3), LOOT_ITEM_SELF_MULTIPLE)
        T.assert.equal(link, item, "own item")
        T.assert.equal(3, tonumber(count), "own count")
    end)
end)

T.describe("trade", function()
    T.it_with_ledger("payment updates only the matching unpaid entry", function()
        local link = linen()
        Database:AddLoot(link, 3, "", 0, true)
        Database:AddOrUpdateLoot(link, 3, "Bob", 20, false)
        T.assert.equal(1, #items(), "entries")
        T.assert.equal("Bob", items()[1]["beneficiary"])
        T.assert.equal(20, items()[1]["cost"])

        Database:AddOrUpdateLoot(link, 3, "Amy", 30, false)
        T.assert.equal(2, #items(), "entries after a second trade")

        Database:AddLoot(link, 5, "", 0, true)
        Database:AddOrUpdateLoot(link, 2, "Amy", 30, false)
        T.assert.equal(4, #items(), "entries after a trade with another count")
        T.assert.equal(0, items()[3]["cost"], "cost of the entry with another count")
    end)
end)
