# FishCatchVisualizer

A WoW: Forever addon that logs every fish you catch in the **subzone** you caught it, per
character and per fishing session.

> [!NOTE]
> **Inspiration:** I wanted to know which fish bite in which lake, river or sea. The fishing
> addons I had kept a log, but none showed it on screen where I stood, so I made my own.

![The catch window at Crystal Lake: a bar per fish with how many and their share, the newest one marked "new", the chat line for that first catch, and Raw Brilliant Smallfish's tooltip with the places it was caught, its biggest stack and that it bites only by day.](media/catches.svg)

- **Catch window.** With a fishing pole in hand, a small see-through window shows what you
  caught where you stand: one bar per item, with how many and their share, and how many kinds
  ("3/5 kinds": in this view, out of every kind your account caught here). Buttons pick whose
  catches it counts: this **session**, this **character**, **all** your characters, or all of
  them plus your **guild**.
- **New here!** The first catch of an item at a place, over your whole account, says so in chat
  and is marked "new" in the window, in front of its numbers, until you leave.
- **Item tooltip.** An item you caught shows where: "Crystal Lake, Elwynn Forest 45% (21)"
  means 45% of what was caught there was this item, 21 of them. Best spots first. Then its
  biggest stack, and when it seems to bite: "Only at night", "Only in winter and spring".
- **Records.** Biggest stack per item, most catches in a session, longest session; beating one
  says so in chat.
- **Data broker.** "12 caught" this session in Titan Panel, ChocolateBar, ElvUI's datatexts; its
  tooltip has the session, the rarest catch where you stand and the records.
- **Guild.** Guildmates with the addon swap their counts (numbers only), so the Guild view and
  the tooltips show where they caught what too. Can be switched off.
- **Subzone or whole zone.** The window covers the subzone you stand in, or the whole zone.

Move the window with what you move the rest with: **ElvUI's** movers (`/moveui`), **EllesmereUI's**
Unlock Mode, **BlizzMove**, or else the game's **Edit Mode**, where each layout keeps its own spot. A
button in the options starts it, and there you choose another. The size and opacity are in the
options too; the background is see-through until you raise the opacity.

**Text:** any font LibSharedMedia knows (ElvUI's and SharedMedia's too), a size, an outline
(none, thin, thick), high quality Slug rendering on top of any outline, a title and a text colour
(gold and pure white), items in their quality's colour, a shadow with its own colour and x/y
offset (fractions too). The same settings are in the options and in the window's Edit Mode dialog.

**Bars**, after ElvUI's unit frame health bar as far as its options fit a list of catches: a
texture (any statusbar LibSharedMedia knows), a colour (light blue), colour by share (ElvUI's
Health By Value: the most caught in the bar colour, half as many yellow, rarer toward red), a
background in its own colour (black by default) or the bar's, its strength (the multiplier, 0.5),
transparent bars, inverted colours, reverse fill and smooth bars. ElvUI's class, reaction, dead
and health-break backdrops have no counterpart here: there is no unit.

## Commands

| Command | Does |
|---|---|
| `/fcv options` (or `config`) | opens the options in their own window |
| `/fcv show pole\|always\|never` | when the catch window shows |
| `/fcv scope area\|zone` | the subzone you stand in, or the whole zone |
| `/fcv view session\|char\|account\|guild` | whose catches the window counts |

The same settings, plus the item tooltip, the guild and clearing the log, are in Esc > Options >
AddOns > FishCatchVisualizer.

## Options

![The options of FishCatchVisualizer: Show; Place; Count the catches of; Bars; Size; Background opacity; Font; Text size; Outline; High quality text; Title colour; Text colour; and more](media/options.svg)

## Read more

- [How it works](docs/01-how-it-works.md): what counts as a catch, seasons, records, the guild, the saved data and files.
- [Development](docs/02-development.md): the tests.

## License

MIT. The libraries it brings keep [their own](https://github.com/Langmans/FishCatchVisualizer/blob/main/Licenses/README.md).
