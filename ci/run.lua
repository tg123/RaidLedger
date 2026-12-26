-- CI entry point. Loads the addon and its tests as listed in RaidLedger.toc, on top of
-- a stand-in for the WoW client, and exits nonzero if anything failed.
--
-- Run from the repository root:    lua5.1 ci/run.lua [filter]

local newClient = dofile("ci/wow_stubs.lua")

-- The #@debug@ markers are comments here, as in a git checkout running in game.
local function loadAddon(env)
    local addon = {}
    for line in io.lines("RaidLedger.toc") do
        line = line:gsub("%s+$", "")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local chunk = assert(loadfile((line:gsub("\\", "/"))))
            setfenv(chunk, env)("RaidLedger", addon)
        end
    end
    return addon
end

local function run(layout, shiftDown, filter)
    local env, fire = newClient(layout, shiftDown)
    local entry = { type = "CREDIT", detail = { displayname = "Mine" }, beneficiary = "Player", cost = 77 }
    env.RaidLedgerDatabase = { current = 1, ledgers = { { time = 1, items = { entry } } } }

    local addon = loadAddon(env)
    fire("ADDON_LOADED", "RaidLedger")
    fire("VARIABLES_LOADED")

    -- Shown for real, this frame can reach protected functions on clients with the gamepad UI.
    local shownForReal = false
    env.StackSplitFrame:SetScript("OnShow", function() shownForReal = true end)

    local _, failed, _, selected = addon.test.run(print, nil, filter)

    local ledgers = env.RaidLedgerDatabase.ledgers
    assert(#ledgers == 1 and #ledgers[1].items == 1 and ledgers[1].items[1] == entry and entry.cost == 77,
        "the tests changed the player's ledger")
    assert(not shownForReal, "the tests showed the stack split window")
    assert(env.StackSplitFrame.parent == env.UIParent, "the tests did not restore the stack split window")
    assert(selected > 0, "no test was selected")
    return failed == 0
end

local succeeded = true
for _, layout in ipairs({ "methods", "globals" }) do
    for _, shiftDown in ipairs({ false, true }) do
        print(("== stack split %s, Shift %s"):format(layout, shiftDown and "held" or "not held"))
        local ok, result = xpcall(function() return run(layout, shiftDown, arg[1]) end, debug.traceback)
        if not ok then
            print("ERROR " .. tostring(result))
        end
        succeeded = succeeded and ok and result
    end
end

os.exit(succeeded and 0 or 1)
