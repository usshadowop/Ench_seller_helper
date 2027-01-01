# Ench Seller Helper

A World of Warcraft: Forever addon for selling enchants. It lists every enchant you know and announces any of them
with one click: say, yell, Trade chat, or a whisper to the people around you, with a check beside everyone you
have whispered so you never whisper anyone twice by accident.

## Install

1. Download the zip (the newest build is in [CHANGELOG.md](CHANGELOG.md); older builds there too, to go back).
2. Copy the `EnchSellerHelper` folder into `World of Warcraft\_forever_\Interface\AddOns\` (delete an older copy
   first).
3. In game: `/reload`, or log in.

## Use

- **`/esh`**, or a click on the **minimap button** (the Enchanting icon), opens the window. The first time, open your Enchanting window once (the **Open Enchanting** button):
  your enchants are read from it and kept.
- **The lines** at the top are what gets sent: **All**, then one for each button, **Say**, **Yell**, **Trade** and
  **Whisper**. Each button sends its own line; an empty one sends the All line. Tick the box left of **All** and every
  button sends the All line. `{enchant}` is where the enchant's link goes, for example
  `WTS {enchant} - your mats, tips welcome!`. The **1**, **2**, **3** beside each line put `{enchant1}`,
  `{enchant2}`, `{enchant3}` in it where your cursor is; **All** puts one for every ticked enchant. A line need not
  hold every ticked enchant: the ones without a place are left out. A line is kept as you type; Escape puts it back. Right of
  each line, its length; under them, exactly what goes out.
- **Next to each enchant:**
  - **Say**, **Yell**, **Trade**: send its message there.
  - **Whisper**: opens the whisper list beside the window: the people around you. Click a name to whisper them;
    they get a check. Clicking someone with a check asks before whispering them again. Anyone you open a trade with
    gets a check too ("traded"): you have already done business. **Only levels** (under Scan zone): tick it and type
    the lowest and highest level to list only people in that range (unknown levels stay on the list).
  - **Msg**: a message for that enchant alone, used by every button instead of the lines (a gold * shows it has
    one).
  - **Price** (left of Say): the enchant's price, worked out from its materials' auction house prices (the scans of
    your Disenchant Flips addon, else TSM, else a price you type) and your percent over or under that. A click opens
    the **Price box**: each material's price and where it came from, the raw mat cost, a box for your percent (`-25`
    or `+10`), the price line (to start with `{enchant} {price} my mats {diff} raw AH mat cost.`, which reads
    "[Enchant] 4s my mats 25% less than raw AH mat cost."), and **Say**, **Yell**, **Trade**, **Whisper** to send it.
    Tick "This enchant's own buttons ... send the price line" and the row's buttons and the macros send it too (the
    price turns green). `{price}`, `{matcost}`, `{diff}` and `{pct}` work in any line; with several ticked enchants,
    `{price1}`, `{price2}` ...
  - **Universal cut** (0.27.0, in Settings): one over- or undercut for every enchant without its own (`-25`, `+10`),
    and `{cut}` or `[cut]` in a line (the **Cut** button beside each line puts it in) is the enchant's price at that
    cut, then the cut: `Get {enchant} now for {cut}` sends "Get [Enchant] now for 20s (25% under AH mat cost)".
  - **`{bracer1}`** (left of the price): the enchant's own variable. A click puts it where you are typing, or in the line
    you last clicked into. Any line, Msg message or class whisper with `{bracer1}` in it sends that enchant's link
    there, ticked or not; a line that names its enchants this way needs nothing ticked. The numbers go A to Z within
    each slot and stay put; an enchant learned later gets the next number.
- **Several enchants in one line:** tick the box at the left of each enchant you want, then use **Say**, **Yell**,
  **Trade** or **Whisper** on the bar above the list. They all go out in one message: that button's line with every
  ticked link where `{enchant}` is, a / between them. To put words between them, use `{enchant1}`, `{enchant2}` ...:
  the first, second ... ticked (each ticked enchant shows its number on its icon), e.g.
  `WTS {enchant1} 5g, {enchant2} 3g, your mats`. Chat takes 255 characters and each link is about 60, so three or so fit; a
  line that is too long shows in red and is not sent. **Untick all** empties the list.
- **Restock** (main window, or `/esh restock`): type how many casts of each enchant you want to hold the materials
  for. The window lists what that takes, what you have (bags and bank), what is in the mail and what is short, and
  prices it when the auction house is open. **Buy** (or its key) buys the next short material, one purchase per
  press, never over **Pay at most** (a price you type per material, or the usual price plus the percent at the
  bottom). It waits while Item Sniper scans. An orange line under the enchants says when
  some that are not on screen have casts; **Show them** lists only those with a number.
- **Macro buttons:** **Macros** (beside Open Enchanting) makes an action-bar macro for each kind of message: Whisper
  target, Say, Yell, Trade. **Make** puts it on your cursor; click an action bar slot to drop it there. They send your
  ticked list (one ticked enchant: its own message). **Whisper target:** target a player and press it: they are
  whispered and checked off; press it on someone already whispered and the "Whisper again?" box asks first.
- **Class whispers:** **Classes** (main window, or `/esh classes`) gives a class a whisper of its own, with its own
  enchants: pick the class, tick its enchants in the main window and click **Use ticked**, and write its message
  (`{enchant1}` ... are its enchants; empty: your Whisper line). Or click enchants in the list on the right of the
  Classes window to put their variables (`{bracer1}`) in the message: then it needs no enchants of its own.
  (0.28.0) Beside the class's name: the stats it wants, by spec; the enchants that give one are gold.
  Whispering someone of that class from the whisper list or the Whisper target macro then sends theirs instead of
  the ticked list.
- **When someone answers** (whispers you back after your whisper, or whispers you soon after a Say, Yell or Trade
  post), a box pops up with them: **Find** targets them, pings them and puts a star over them so you can see where
  they are (they must be near enough to be in sight); **Reply** opens a whisper to them. `/esh find` opens it again.
- **Before each name, the skill-up arrow** (orange, yellow, green), as in the game's Enchanting list; **after it,
  `[n]`**: how many you can make with what is in your bags. Hover the name for the materials. Open your Enchanting
  window once so they can be read.
- **Cast** (at the left of each row, before the tick box) casts the enchant: then click the customer's item in the trade window's "Will not be
  traded" slot, or an item in your bags. The game casts it only with Enchanting open, so Cast opens it for you and
  closes it again once the enchant is on (or you cancel); a window you opened yourself stays open. If the addon says
  "click Cast again", the game wanted a click of its own: one more click casts it.
- **Shift-click** an enchant's name to put its link in your chat box.
- **Settings** (the cog in the main window's title bar, the button beside Macros, a right-click on the minimap
  button, or `/esh settings`): open the whisper list whenever the window opens, the minimap button, how long whisper
  checks last, how long people stay on the whisper list, the Trade channel. The same settings are in the game's
  menu: **Options**, the **AddOns** tab, **Ench Seller Helper**.
- **Minimize** a window with the **-** beside its close button: it shrinks to its title bar and keeps working; **+**
  brings it back. Each window remembers it.

Each name in the whisper list has the player's level beside it once the game has shown it (nameplate, target,
mouseover or Scan zone; someone who only spoke near you has none until then).

Who is "around you": players whose nameplates are up (turn on friendly player nameplates in the game's options),
your target and mouseover, anyone who says something or emotes near you, and everyone a **Scan zone** (/who) finds.
People who only yell or post in Trade chat are not added: those reach far beyond where you stand.

## Commands

| Command | What it does |
|---|---|
| `/esh` | open or close the window |
| `/esh message <text>` | the All line (`{enchant}` = the link) |
| `/esh channel <name or number>` | the channel the Trade button posts in (`Trade`) |
| `/esh forget <minutes>` | how long a whisper check lasts (60; 0 = until cleared) |
| `/esh nearby <minutes>` | how long someone stays on the whisper list after last seen (15) |
| `/esh clear` | clear every whisper check |
| `/esh read` | read the open Enchanting window now |
| `/esh forgetenchants` | forget this character's enchant list |
| `/esh settings` | the settings window |
| `/esh macros` | the Macros window (action-bar macros for each kind of message) |
| `/esh say`, `/esh yell`, `/esh trade` | send your ticked list there (what the macros run) |
| `/esh whisper [name]` | whisper your target (or that name) your ticked list, with the check |
| `/esh classes` | class whispers: a whisper of its own for each class |
| `/esh find` | the answers box: who answered your offers, with Find and Reply |
| `/esh price <name>` | the Price box for the first enchant with that in its name |
| `/esh pricepct <+n or -n>` | the percent for enchants without one of their own (0); the same as Settings' Universal cut |
| `/esh minimap [on or off]` | show or hide the minimap button (drag it along the edge to move it) |
| `/esh version` | the version you are running |

## For developers

`CLAUDE.md` has the rules for changes (versions, changelog, tests). `docs/CODE-OVERVIEW.md` maps the code;
What is known about the Forever client is in the shared notes (`usshadowop/wow_addon_notes`). Tests: `python3 tests/run.py`.
