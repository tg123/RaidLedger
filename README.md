# RaidLedger

A ledger for GDKP raids.

## Special Thanks to [ClassicRaidTracker](https://gitlab.com/wenlock/ClassicRaidTracker)

I would not have been able to build RaidLedger without `ClassicRaidTracker`
Some codes, scrolling ui and loot message parsing, are borrowed from `ClassicRaidTracker`.

## Localization

Translations are in [`locales.lua`](locales.lua), and the addon title and description are in
[`RaidLedger.toc`](RaidLedger.toc). Pull requests to add or improve them are welcome.

 * [中文介绍](README-zhCN.md)

## CI

Pull requests build a package without publishing it and run `luacheck .`.
Lint also runs on pushes to `main`; `v*` tags publish packages.
The Lua 5.1 lint configuration declares WoW globals, excludes bundled libraries,
and baselines existing warnings by file and name.

## Tests

Pull requests run the tests with a stand-in for the WoW client. To run them locally:

```
lua5.1 ci/run.lua            # all tests
lua5.1 ci/run.lua <filter>   # only tests whose name matches <filter>
```

To run them in game, use a git checkout as the addon folder (the tests are stripped from
CurseForge/Wago packages), then type:

```
/raidledgertest
/raidledgertest <filter>
```

The results are shown in a pop-up you can copy with Ctrl+A / Ctrl+C. To also test
splitting an entry, hold Shift from pressing Enter until the pop-up opens. The tests use
a temporary ledger and do not change yours. They cannot run in combat.
### How to open the ledger

 * Type `/raidledger`
 * Click the minimap icon
 * Click the `Raid Ledger` button on the raid frame

### Features

 * Records loot in raids automatically. You can change when and from which quality in the options
 * Reports a summary to raid chat
 * Every price and recipient can be changed at any time
 * Completes player names: type `1` for the members of subgroup 1, or `hunter` for all hunters in the raid
 * Custom income entries, e.g. `Package: all rare loot` for 100 gold
 * Extra pay for players who earned it
    * `%` a percentage of the net profit or total income
    * `*` a multiple of the share per member
    * a fixed amount of gold
 * Works out the share per member
 * Exports as text or CSV to paste elsewhere
## Third Party Licenses
 
 * <https://www.wowace.com/projects/lib-st>

   by gooyit    
   modified by Boshi Lian

   [The GNU General Public License (GPL) Version 2](https://www.wowace.com/project/15433/license)

 * <https://www.wowace.com/projects/deformat>

   by ckknight

   [The GNU General Public License (GPL) Version 2.1](https://www.wowace.com/project/13763/license)

