# How it works

## What counts as a catch

`LOOT_READY` or `LOOT_OPENED` with `IsFishingLoot()` true: every item slot of that loot window is
one catch of its stack size, logged where the player stands. Both events are read because
fast-loot addons (GogoLoot, ElvUI plugins, TweaksForever) loot on `LOOT_READY` and may close the
window before `LOOT_OPENED`, and `LOOT_READY` can come twice with slots the first lacked; each slot
counts once per window (`LOOT_CLOSED`, or a quiet second, starts over). Money and anything the
client hides (secret values) are skipped. `OnLoot` handles each item in a fixed order: whether it is new at the
place, the log, the time of day and season, the records, "New here", the data broker, then the
AceEvent message `FISHCATCHVISUALIZER_CATCH` (itemID, quantity, mapID, area), which also refreshes
the window. `FISHCATCHVISUALIZER_NEW_HERE` (itemID, mapID, area) goes out on an item's first catch
at a place.

## Day and night, seasons

`Core\Times.lua`: each catch is counted in `global.times[itemID]` and `global.times[0]` (all
catches) by `day`/`night` (server time from `GetGameTime`, day from 6 to 18) and by season
(`C_DateAndTime.GetCurrentCalendarTime().month`, northern: winter is December to February). The
tooltip says "Only at night" or "Only in winter and spring" once the item was caught at least 5
times and the other time or season was fished at least 20 times without it.

## Records

`Core\Records.lua`: `global.records.stacks[itemID] = { n, mapID, area, t }`, and
`sessionCatches`/`sessionLength` `{ n, session }` (the session's start, so beating a record set by
another session says so, once per session). A first value is kept quietly.

## Guild

`Core\Share.lua`: AceComm prefix NAME cut to 16 characters, channel GUILD. "H" is a hello (sent
10 s after login); "S" .. Base64(Deflate(CBOR({ id, zones }))) a snapshot of the account's counts,
answered 3 to 15 s after a hello and sent when the pole goes away, at most once every 5 minutes.
`global.shareId` is the account's ID; a snapshot is kept in `global.guild[id] = { name, zones, t }`
after only numeric counts are taken from it. The Guild view and the item tooltips add it.

## Places

A place is a **uiMapID** (`C_Map.GetBestMapForUnit`) and an **area key**. The client only gives
the subzone's name (`GetSubZoneText`); the addon turns it into the AreaTable ID by scanning
`C_Map.GetAreaInfo(1..20000)` once, on the first catch, into a name → ID table. The ID is the
same in every client language, and names are shown live in the client's own. A subzone without
an ID keeps its text as key; no subzone at all is area `0`, the zone itself.

## Saved data (`FishCatchVisualizerDB`, AceDB)

- `global.chars["Name - Realm"].zones[mapID][area][itemID] = count`: every character's catches.
- `global.sessions[]`: `{ char, start, last, zones }` with the same `zones` shape. A session
  starts when a pole comes in hand and goes on when the pole comes back within 15 minutes of the
  last catch or of putting it away (also across a `/reload`). The newest 50 are kept.
- `global.items[itemID]`: the item's name as caught, for when the client has not loaded it.
- `profile`: the settings, and `layouts[layout][window] = { point, x, y, scale, alpha }` for
  Edit Mode, or for the addon that moves the window. ElvUI keeps the position itself.

## Files

| File | |
|---|---|
| `Core\Addon.lua` | the addon object, enums, saved-data defaults, event registration |
| `Core\Debug.lua` | log lines and counts for OAP Debug, log lines for _DebugLog |
| `Core\Place.lua` | map and area key of where the player stands, place names |
| `Core\Log.lua` | recording catches, sessions, counts at a place, an item's places |
| `Core\Times.lua` | day and night, seasons, the tooltip's time notes |
| `Core\NewHere.lua` | "New here!" and its marks |
| `Core\Records.lua` | stack and session records, the rarest catch at a place |
| `Core\Broker.lua` | the data broker object (LibDataBroker-1.1) |
| `Core\Share.lua` | swapping counts with the guild (AceComm) |
| `Core\Detect.lua` | the fishing pole and fishing loot |
| `Core\Appearance.lua` | the windows' font, outline, Slug, colours, shadow and bars (LibSharedMedia, ElvUI-style bar options) |
| `Core\Window.lua` | the bar list window and what moves it (LibPutItThere) |
| `Core\CatchWindow.lua` | the catch window's content |
| `Core\Tooltip.lua` | the item tooltip lines (`TooltipDataProcessor`) |
| `Core\Commands.lua`, `Core\Options.lua` | `/fcv` and the AceConfig options |

## OAP Debug and _DebugLog

`Core\Debug.lua`, the only file that talks to OAP Debug (as in BattleCry): when it is installed
the addon registers under its folder and sends log lines and counts, as much as the "OAP Debug"
level in the options asks (errors only, normal, normal and counts, detailed). Logged: every loot
event (detailed: the event, its slots, whether it is fishing loot), each catch with the event that
counted it, hidden slots, the area name lookup and its milliseconds, sessions starting, going on and
ending, and the guild (hello, counts sent and kept, dropped snapshots). Counted: catches, guild
snapshots sent and received. With _DebugLog (`/dl`) the same log lines go to a tab of the addon's own
there, as text.

## Screenshots while testing in game

`Core\Dev.lua`: in a copy straight from the repository (such as the game worktree) the options
have a Development box with "Dev screenshots", off until switched on. On, the first time each
kind of moment from the in-game checks happens (the window per view, in Edit Mode, for the whole
zone, without a subzone, with nothing caught or with more rows; a fishing loot window with and
without autoloot; an item tooltip with places, per tooltip; the options window; the first "New
here"), a grey
`[<NAME> dev] ...` chat line says which, then one screenshot goes to the game's `Screenshots`
folder, at most one every two seconds. What has a screenshot is kept in the saved data; "Forget
the screenshots taken" starts over. It hooks the addon's own methods and listens to LOOT_OPENED
itself. The whole file is a `--@debug@` block, which the packager comments out of every release;
the specs load the files the same way unless a client asks for `dev`.

## Renaming

Every name the game and other addons see is made from the folder's name, `Addon.NAME`
(`Core\Addon.lua`): the saved variables (`<NAME>DB`), the window's frame (`<NAME>CatchesWindow`),
the slash command (`/<name>` in lower case, plus `SLASH_ALIAS` `/fcv`), the message
(`<NAME>_CATCH`), the locale and the options pages. `tests\names_spec.lua` loads the addon as
"Tester" and checks that all of these follow. The code carries no name: the addon object is
`Addon` (`local Addon = ns`), its types are `Addon...` in `annotations\Addon.lua`.

By hand: the folder and the repository, the `.toc`'s file name, `## Title` and
`## SavedVariables`, `.wowluarc.json`'s global, the rockspec, and the texts (locales, README).
A player's saved data stays under the old `<NAME>DB`: copy `WTF\Account\<account>\SavedVariables\<Old>.lua`
to `<New>.lua` and rename the table inside.

Libraries come from the `.pkgmeta` externals: Ace3 with AceComm (pinned commit, as in
BattleCry), LibEditMode (tag 19, the first with interface 16001), LibSharedMedia-3.0 (svn tag
v12.1.3), LibTakeYourPick-1.0 (our own, by tag: the lists of fonts and textures in the options) and
LibDataBroker-1.1 (pinned commit, as in BattleCry).

## Appearance

`Core\Appearance.lua`: profile fields `font` and `barTexture` (LibSharedMedia font and statusbar names;
none means its default),
`fontSize`, `outline` (`Addon.outlines`: none, thin = `OUTLINE`, thick = `THICKOUTLINE`), `slug`,
`titleColor`, `textColor`, `qualityColors`, `shadow`, `shadowColor` (with alpha), `shadowX` and
`shadowY`. The SetFont flags are the outline's plus `SLUG`, comma-separated (`"OUTLINE, SLUG"`);
the title is two points larger. Colours are set on every font string, so the templates' own
colours (GameFontDisableSmall's grey) never show; the view buttons keep theirs (gold for the
chosen one). Item names carry `ITEM_QUALITY_COLORS[quality].hex`. Both the options and every
window's Edit Mode dialog read and write these same fields (Edit Mode's colour pickers hand over
ColorMixins; its sliders have no typed input, so the offsets go in half pixels there and in tenths
in the options' slider box), and a font an addon registers later (`LibSharedMedia_Registered`) is
applied when it arrives.

The bars (`Window:StyleBar`) work as ElvUI's `UF:SetStatusBarColor`: the bar in `barColor` (or
the by-share colour, against row 1, which is the most caught) at full opacity; the background
texture is the bar's texture, tinted `barBackground` when `barCustomBackdrop` is on, else the
bar's own colour, at `barMultiplier` opacity. `barTransparent` swaps the texture for a flat one,
puts the bar at twice the multiplier and the background at half, and anchors the background to
the fill's edge so it covers only the empty part. `barInvert` swaps the two colours,
`barReverseFill` is `SetReverseFill`, and `barSmooth` passes
`Enum.StatusBarInterpolation.ExponentialEaseOut` to `SetValue` (nothing on a client without that
enum).
