# Notes for Claude sessions

**The rules shared by every addon repository are kept once, in `CLAUDE.md` of `usshadowop/wow_addon_notes`, section
"Rules for every addon repository" (S27):** latest code first, start at `ADDON-MAP.md` and read by need (S26), Forever
is not Classic, never the whisper sound, the Pause switch, ask before altering a feature (S22), commit locally and
push rarely with a Drive copy after each addon commit (S24), versions and changelog, tests. They apply here in full.
If that file is not in the chat, read that section first. This file holds only what is particular to Ench Seller Helper.

Names for those rules: `<Addon>` is `EnchSellerHelper` (`EnchSellerHelper/EnchSellerHelper.toc`), `<repo>` is `Ench_seller_helper`, the slash command is
`/esh`, the Drive folder is `G:\My Drive\Wow Add Ons\EnchSellerHelper`.

The addon lists the player's enchants and announces them with a click (say, yell, Trade chat, or a whisper to the
people around them, with a check so nobody is whispered twice).

**Notes read up to: S30**, and S34 (show and hide columns, built in 0.95.0; S31 to S33 not gone through yet) (`usshadowop/wow_addon_notes`, `STANDARDS.md`; 23 Dec 2026; S29 Close all and S30 second click closes were built in 0.69.0). A chat starting here compares
this with the newest entry there, lists the newer ones to the owner, and asks which to adopt before changing
anything; then moves this marker. The owner's answers on S1..S22: adopted all but S14/S18 (saved and default window
layouts, not taken up for now); S20: chat scanning (Requests) and auto invite keep running with every window closed
(they say nothing in chat), and both stop while the addon is paused (S13). S23 (red X on the minimap button while
paused) and S25 (the log window) adopted 21 Dec 2026, built in 0.68.0. S24 (commit locally, copy to the Drive folder
after each addon commit, push at the end of the session or when the owner says "push") was adopted 18 Dec 2026.

## Particular to this repository

- **Chat only from a click.** `C_ChatInfo.SendChatMessage` and `C_FriendList.SendWho` are `HasRestrictions` on
  Forever: they work only inside a hardware event. Every send goes straight from a button click (or Enter in an
  edit box); never from a timer or an event. The tests fail on any such call outside a click.
- **Every purchase is one press (0.74.0, the Restock window).** The addon never buys on its own: one Buy click or key
  press per purchase, never over the line's Pay at most, the restricted call only inside the press. Every request of
  `Restock.lua` goes through `Restock.busy()` (the gate, Item Sniper's scan, the addon's own scan); never add a path
  that sends without it.
- **No spam.** This addon talks to other players for the owner. Nothing it does may send more than the one line the
  owner clicked for, and a whisper to someone already whispered always asks first.
- **Reading here (S26):** `docs/HANDOFF.md` (short), then `grep -n` in `docs/CODE-OVERVIEW.md` (36 KB) for the file in
  hand. `docs/HANDOFF-ARCHIVE.md` is history to `grep`. `docs/WOW-ADDON-QUICKSTART.md` here is only a pointer.
- **Main flows** whose change updates `docs/CODE-OVERVIEW.md`: reading enchants, sending, the whisper checks, buying (Restock).
- **Tests:** `python3 tests/run.py` fails when `EnchSellerHelper/` differs from `origin/main` without a higher
  version, when the `.toc` and the newest changelog entry disagree, and when an entry other than the newest has no
  hash on its `Build:` line. The fake client is cut down from Item Sniper's: a function the addon calls that the
  stub lacks shows up as "attempt to call a nil value"; add it to the stub, as close to the game as you know it,
  with a comment on where that knowledge came from. There is no speed benchmark: nothing here is time-critical.
