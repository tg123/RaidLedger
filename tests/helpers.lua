-- Helpers shared by the test cases. They work the same in game and in CI.
local _, ADDONSELF = ...

local T = ADDONSELF.test
local Database = ADDONSELF.db
local GetItemInfo = ADDONSELF.compat.GetItemInfo

local LINEN_CLOTH = 2589
GetItemInfo(LINEN_CLOTH) -- ask the client to load it before the tests run

-- Returns the link and name of a common, stackable item.
function T.linen()
    local name, link = GetItemInfo(LINEN_CLOTH)
    if not link then
        error("item data is not loaded yet, run the tests again", 2)
    end
    return link, name, LINEN_CLOTH
end

function T.items()
    return Database:GetCurrentLedger()["items"]
end

-- Like T.it, with an empty temporary database.
--
-- Without callbacks the loot table is not refreshed. Its edit boxes write to the entries
-- they show, so showing test entries could change the player's own ledger.
function T.it_with_ledger(name, fn)
    T.it(name, function()
        local savedDatabase, savedCallbacks = RaidLedgerDatabase, Database.ledgerItemsChangedCallback
        RaidLedgerDatabase = {}
        Database.ledgerItemsChangedCallback = {}
        local ok, err = pcall(fn)
        RaidLedgerDatabase = savedDatabase
        Database.ledgerItemsChangedCallback = savedCallbacks

        if not ok then
            error(err, 0)
        end
    end)
end
