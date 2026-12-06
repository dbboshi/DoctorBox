# DoctorBox

DoctorBox is a modular addon bundle. It exists to collect my own addons in one place, and to rescue addons that are no longer maintained. Currently included: Light Damage Rebuild and DoctorLoot.

- Loot Handbook: from **DoctorLoot** (author: 大饼博士)
- Damage Meter: from **Light Damage** (author: Yishi). It had not been updated for a long time, so the version bundled here is Light Damage Rebuild.

## Requirements

| Item | Value |
|---|---|
| Client | World of Warcraft Retail |

## Included modules

### Loot Handbook (ported from DoctorLoot)

A quick loot reference for Mythic+ dungeons and raids.

- Browse the pool in three ways — **by slot / by dungeon / by raid** — with drops and stats listed on the right
- **Watchlist**: mark the items you are after; when a party member loots one, the addon whispers them automatically to ask whether they would trade it
- **Bonus-roll log**: keeps track of which items you have already rolled from each loot pool, so you do not waste a coin on a duplicate
- **Class / spec filter**: only show loot your current spec can actually use
- Interface language switch (Chinese / English) in the header, either following the client or set by hand

### Damage Meter (ported from Light Damage)

A standalone floating meter. It does not live inside the DoctorBox window.

- Live damage / healing / damage taken, with current and total shown side by side
- Optional bottom row for deaths, interrupts, dispels and similar figures
- Combat history and detail view: click any entry to see the ability breakdown
- Death log, Mythic+ run summary, profiles and layout editing (the current profile can be reset to the addon defaults)
- **Its settings page lives inside DoctorBox**: the gear icon in the meter's title bar opens the Damage Meter tab directly
- **One-click report**: the speaker button opens a menu — channels on top (say / guild / party / raid / instance), and a **data source** row below that expands rightwards on hover into a second-level panel: “total / current” × “damage / healing / damage taken / enemy damage taken / avoidable damage / interrupts / dispels / deaths” — 16 combinations. It then posts that total, the duration and **every player's** figure, one line each, with numbers formatted exactly like the panel. Channels that are unavailable right now are greyed out

## Features

**Modular**
Each module is its own tab. Register a module and it just works; modules know nothing about one another.

**Individually disableable**
Toggles live on the Settings page. A disabled module builds no frames and hooks no events; everything else keeps working as usual.

**Account-wide memory**
Window position, window size, the Loot Handbook hotkey and the meter's geometry are all kept in the account-wide save, so switching characters, relogging or reloading the UI never loses them.

**Works with button collectors**
The minimap button registers through LibDBIcon-1.0, so addons like HidingBar pick it up and file it into their button stack automatically. The Blizzard addon-compartment entry is registered as well.

**Looks**
Dark glass background with a muted gold border, matching DoctorLoot. The window resizes freely (from 960×640).

## Loot data cache

The Loot Handbook fetches every drop of the current patch and stores it in the **account-wide** saved variables:

- one copy per account — fetched once, then read straight from the save on later logins, with no further Encounter Journal scanning;
- every fetch records a **data version** built from four parts: game version + game build + client language + addon version;
- all four match → the save is reused, and neither `/reload` nor restarting the game triggers a refetch; any mismatch → one automatic refetch on that login;
- `/reload` on its own never triggers a refetch;
- to force a resync, use Settings → Rebuild item data. That is also how a new season or new dungeons are picked up immediately, without waiting for an addon update.

## Installation

1. Drop the whole `DoctorBox` folder into
   `World of Warcraft\_retail_\Interface\AddOns\`
2. **Disable the standalone DoctorLoot and LightDamage** (untick them in the addon list).
   Their saved variables are separate, so running both will not overwrite each other, but you would get duplicate event handlers and extra buttons.
3. Type `/reload` in game.

## Usage

| Command | Action |
|---|---|
| `/db` | Open / close the main window |
| `/db loot` | Open the Loot Handbook |
| `/db damage` | Open the Damage Meter settings page |
| `/db settings` | Open global settings |
| `/db icon` | Show / hide the minimap button |
| `/db reset` | Reset window position and size |
| `]` | Loot Handbook hotkey (changeable on its Settings tab) |

In the UI: drag the title bar to move the window, drag the striped grip in the bottom-right corner to resize. Left-click the minimap button to toggle the window, right-click to jump straight to settings.

## Saved variables

| Variable | Scope | Contents |
|---|---|---|
| `DoctorBoxDB` | Account | Shell settings, module toggles, window geometry, hotkeys |
| `DoctorBoxLootShared` | Account | Item pool, instance cache, spec loot marks |
| `DoctorBoxLootChar` | Character | Watchlist, bonus-roll log, handbook preferences |
| `DoctorBoxDamageGlobal` | Account | Damage Meter profiles |
| `DoctorBoxDamageChar` | Character | Combat history, death log |

## Known limitations

- Retail only.
- The item pool is rebuilt once after a game update or an addon upgrade; the first open may wait a few seconds while it loads.
- Damage figures come from Blizzard's built-in meter API. If that API changes, some figures may be temporarily unavailable — nothing crashes, and the last known values are kept.

## Credits and statement

- Loot Handbook: **DoctorLoot** by 大饼博士
- Damage Meter: **Light Damage** by Yishi

The original implementations of both modules remain the property of their respective authors; what happens here is a port and an integration. This addon only rebuilds addons that are already out of date or have gone unmaintained for a long time, and involves no commercial activity of any kind. If there is any problem, please get in touch directly.

## Feedback

- For in-game issues or suggestions, email the author 大饼博士 at 188997452@qq.com.
