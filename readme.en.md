# DoctorBox

DoctorBox is a modular addon bundle: it puts self-made or discontinued addons into a single shell with one window, one settings page and one set of saved variables. Three modules are bundled today:

- **DoctorLoot** — loot handbook (author: 大饼博士)
- **LightDamageRebuild** — damage meter, rebuilt from **Light Damage** (author: Yishi)
- **TinyInspectRebuild** — item level everywhere, based on **TinyInspect-Remake** (author: 星野绫-罗宁)

## Requirements

| Item | Value |
|---|---|
| Client | World of Warcraft Retail |
| Supported build | 12.1.7 (build 71423 / interface 120107) |
| Addon version | 0.2.4 |

## Included modules

### DoctorLoot (loot handbook, ported from DoctorLoot)

A quick loot reference for Mythic+ dungeons and raids.

- Browse the pool in three ways — **by slot / by dungeon / by raid** — with drops and stats listed on the right
- **Watchlist**: mark the items you are after; when a party member loots one, the addon whispers them automatically to ask whether they would trade it
- **Bonus-roll log**: keeps track of which items you have already rolled from each loot pool, so you do not waste a coin on a duplicate
- **Class / spec filter**: only show loot your current spec can actually use
- Interface language switch (Chinese / English) in the header, either following the client or set by hand
- The standalone window is now embedded; the `]` hotkey still opens it (rebindable in the module's settings page)

### LightDamageRebuild (damage meter, ported from Light Damage)

The meter docks into the module area by default and can still be dragged out as a floating window.

- Live damage / healing / damage taken, with current and total shown side by side
- Optional bottom row for deaths, interrupts, dispels and similar figures
- Combat history and detail view: click any entry to see the ability breakdown
- Death log, Mythic+ run summary, profiles and layout editing (the "Default" profile can be reset in one click)
- **Layout library**: one layout per scene (outdoor / dungeon / Mythic+ / raid / arena / battleground); clicking a scene's dropdown button a second time closes the popup
- **Full-run segment**: on leaving an instance the whole run can be merged into a single `XX [full run]` summary (raids aggregate boss fights only); trash segments can be auto-cleaned separately
- **One-click report**: the speaker button opens a menu — channels on top (guild / party / raid / instance), and a **data source** row below that expands rightwards on hover into a second-level panel: “total / current” × “damage / healing / damage taken / enemy damage taken / avoidable damage / interrupts / dispels / deaths” — 16 combinations. It then posts that total, the duration and **every player's** figure, one line each, with numbers formatted exactly like the panel
- Its settings page lives inside DoctorBox (the gear in the meter's title bar opens it directly)

### TinyInspectRebuild (item level everywhere, ported from TinyInspect-Remake)

- **Item level** shown in bags / bank / merchant / trade / guild bank / auction house / character sheet / guild news / chat / loot and more, each toggleable
- **Inspect panel**: the target's gear list, gems and enchants, tier set summary, upgrade path and stat summary; item level and durability anchors are configurable
- **Party / raid item level**: optionally shows specs, and can broadcast item levels to the party channel
- **Mouseover tooltips**: item level, spec, weapon level
- **Appearance**: item level text tinted by quality, slot text, green-stat prefixes, inspect border and orange labels, selectable fonts
- Its settings page lives inside DoctorBox, split into **General / Inspect Panel / Item Level** tabs

## Features

**Modular**
Every module is an entry in the left rail, registered through `RegisterModule` — plug and play, with no coupling between modules. Modules keep their original addon names, and long names wrap instead of shrinking.

**Individually disableable**
Toggles live on the Settings page. A disabled module builds no frames, hooks nothing and leaves the rail; everything else keeps working as usual.

**Account-wide memory**
Window position, window size, the DoctorLoot hotkey, the meter's geometry and every module's settings are kept in the account-wide save, so switching characters, relogging or reloading the UI never loses them.

**Works with button collectors**
The minimap button registers through LibDBIcon-1.0, so addons like HidingBar pick it up and file it into their button stack automatically. The Blizzard addon-compartment entry is registered as well.

**Looks**
Dark glass background with a muted gold border. The window resizes freely (from 960×640). The three title-bar buttons are, left to right: **Reload UI**, **Settings** (gear) and **Close**.

## Loot data cache

The loot handbook fetches every drop of the current patch and stores it in the **account-wide** saved variables:

- one copy per account — fetched once, then read straight from the save on later logins, with no further Encounter Journal scanning;
- every fetch records a **data version** built from four parts: game version + game build + client language + addon version;
- all four match → the save is reused, and neither `/reload` nor restarting the game triggers a refetch; any mismatch → one automatic refetch on that login;
- because the addon version is one of the four parts, **every addon upgrade causes exactly one refetch** — that is expected;
- to force a sync, use "DoctorLoot → Settings → Refresh loot data": a new season or a new dungeon can be pulled immediately without waiting for an addon update.

## Installation

1. Drop the whole `DoctorBox` folder into
   `World of Warcraft\_retail_\Interface\AddOns\`
2. **Disable the standalone `DoctorLoot`, `LightDamage` and `TinyInspect-Remake`** (uncheck them in the addon list).
   The saved variables are separate, so running both will not overwrite anything, but it duplicates event handlers and renders the same information twice.
3. Type `/reload` in game.

> Settings from the standalone TinyInspect-Remake are **not** migrated into `TinyInspectRebuild`; tick the options once in the new module page.

## Usage

| Command | Effect |
|---|---|
| `/db` | Toggle the main window |
| `/db loot` | Open DoctorLoot |
| `/db damage` | Open the LightDamageRebuild settings page |
| `/db ti` | Open TinyInspectRebuild |
| `/ti` | Same as above (the original addon command is kept) |
| `/ti raid` | Open the raid item-level frame (original command) |
| `/db settings` | Open global settings |
| `/db icon` | Show / hide the minimap button |
| `/db reset` | Reset window position and size |
| `]` | DoctorLoot hotkey (rebindable in the module's settings page) |

In the UI: drag the title bar to move the window, drag the bottom-right grip to resize; the "Reload UI" button in the title bar is the same as `/reload`; left-click the minimap button to toggle the window, right-click to open Settings.

## Saved variables

| Variable | Scope | Contents |
|---|---|---|
| `DoctorBoxDB` | Account | Shell settings, module switches, window geometry, hotkeys |
| `DoctorBoxLootShared` | Account | Loot pool, instance caches, per-spec loot flags |
| `DoctorBoxLootChar` | Character | Watchlist, bonus-roll records, handbook preferences |
| `DoctorBoxLootLoop` | Character | Legacy LifaMpLoop data (one-time migration only) |
| `DoctorBoxDamageGlobal` | Account | Damage meter config profiles |
| `DoctorBoxDamageChar` | Character | Combat history, death records |
| `DoctorBoxTinyInspect` | Account | All TinyInspectRebuild settings |

## Known limitations

- Retail only (currently targeting 12.1.7 / interface 120107).
- The loot pool is rebuilt after a game patch or an addon upgrade; the first open may take a few seconds.
- The meter reads Blizzard's built-in damage-meter API; if that API changes, some metrics may be unavailable for a while (nothing crashes, the previous values are kept).
- After leaving an instance, "Total" first shows that run's full-run summary and reverts to the new rolling total once the next fight starts — this is intended.
- After disabling TinyInspectRebuild, a few already-rendered labels disappear only on the next UI refresh (the original addon has no global refresh event); `/reload` clears them immediately.

## Credits & license

- Loot handbook: **DoctorLoot** by 大饼博士
- Damage meter: **Light Damage** by Yishi
- Item level: **TinyInspect-Remake** by 星野绫-罗宁

The original implementations remain the property of their respective authors; what happens here is porting and integration. This bundle only rebuilds addons that are abandoned or long unmaintained, and is not commercial in any way. For anything else, just get in touch.

## Feedback

- Bug reports and suggestions: mail 大饼博士 at 188997452@qq.com
