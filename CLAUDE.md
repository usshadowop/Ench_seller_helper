# Notes for Claude sessions

Ench Seller Helper: a World of Warcraft: Forever addon for selling enchants. It lists the player's enchants and
announces them with a click (say, yell, Trade chat, or a whisper to the people around them, with a check so nobody
is whispered twice). Modelled on the owner's Item Sniper (`usshadowop/item_sniper`), whose ways of working are
copied here.

## First: always work on the latest code

Before you read code to answer a question, investigate a bug, plan a change, run the tests or build the zip, bring
your branch up to the newest `main`:

1. `git fetch origin main`
2. If `origin/main` is not an ancestor of `HEAD`: fast-forward (`git merge --ff-only origin/main`) when your branch
   has no commits of its own, otherwise `git rebase origin/main`.
3. Check: `git log -1 --oneline` and the `## Version:` in `EnchSellerHelper/EnchSellerHelper.toc` match the newest
   `main`.

Do it again before each of those steps, not only once at the start: other chats move `main` while you work. When
you tell the owner what you looked at, name the version.

**Start at `ADDON-MAP.md` in `usshadowop/wow_addon_notes` (S26):** one page on what each of the owner's addons does
and what to read for the job. The client and API findings that hold for any addon are in that repository's
`WOW-ADDON-QUICKSTART.md`, read by section as the map's section 5 says (`docs/WOW-ADDON-QUICKSTART.md` here is an
old copy from Item Sniper: do not read it). `docs/CODE-OVERVIEW.md` maps the code (files, saved data, main flows):
`grep -n` for the file in hand rather than reading the page.
**Notes read up to: S25** (`usshadowop/wow_addon_notes`, `STANDARDS.md`; 21 Dec 2026). A chat starting here compares
this with the newest entry there, lists the newer ones to the owner, and asks which to adopt before changing
anything; then moves this marker. The owner's answers on S1..S22: adopted all but S14/S18 (saved and default window
layouts, not taken up for now); S20: chat scanning (Requests) and auto invite keep running with every window closed
(they say nothing in chat), and both stop while the addon is paused (S13). S23 (red X on the minimap button while
paused) and S25 (the log window) adopted 21 Dec 2026, built in 0.68.0. S24 (commit locally, copy to the Drive folder
after each addon commit, push at the end of the session or when the owner says "push") was adopted 18 Dec 2026.

`docs/HANDOFF.md` is where the last chat left off: what it shipped, what is not tested in game yet, open threads.
A chat that ends a stretch of work brings it up to date.

## Keep `main` in sync

Several chats can work on this repo at the same time, each on its own `claude/...` branch. `main` is the shared
line every chat starts from, so it must always hold every finished commit. `main` is the repository's default
branch. The owner has approved fast-forwarding `main` this way; it is expected, not a push to the wrong branch.

Before starting work:

1. `git fetch origin main`
2. Base your session branch on `origin/main` (rebase onto it if the branch is behind).
3. Read `docs/CODE-OVERVIEW.md` before changing the addon.

After every commit you push to your session branch:

1. `git fetch origin main`
2. If `origin/main` is not an ancestor of your `HEAD` (another chat moved it): `git rebase origin/main`, run the
   tests again, then push your branch (`--force-with-lease` is fine on your own session branch).
3. Fast-forward `main`: `git push origin HEAD:main`.

Never force-push `main` and never merge over someone else's commits. If the push to `main` is rejected, another
chat moved it in the meantime: start again from step 1.

## Versions and changelog

The owner rolls back by version number, so every change to the addon gets one.

A commit that changes anything under `EnchSellerHelper/`:

1. Raises `## Version:` in `EnchSellerHelper/EnchSellerHelper.toc` (`MAJOR.MINOR.PATCH`): PATCH for a fix that adds
   nothing, MINOR for a new feature, option or changed behaviour, MAJOR only when saved settings stop working with
   older builds.
2. Adds an entry for that version to `CHANGELOG.md`, above the previous one, written for the owner in plain words:
   what changed, what to watch for, what was not tested in game, whether saved settings changed.
3. Starts its commit subject with the version: `v0.2.0: ...`.

Each entry has a `Build:` line with the commit it was built from and the zip link for that commit; that is what the
owner downloads to go back. Tags are not used: these sessions may not push them. A commit cannot name its own hash,
so the newest entry's line reads `Build: newest on main` with the `archive/refs/heads/main.zip` link, and whoever
adds the next entry first replaces the line of the entry below with the fixed one: the hash from
`git log -1 --format=%H origin/main -- EnchSellerHelper/EnchSellerHelper.toc` and
`https://github.com/usshadowop/Ench_seller_helper/archive/<hash>.zip`. The tests fail when an entry other than the
newest has no hash.

If a rebase onto `origin/main` conflicts in the `.toc` or in `CHANGELOG.md`, another chat took the number: keep its
entry, give yours the next number.

A change that adds or removes a file or a saved table, or changes a main flow (reading enchants, sending, the
whisper checks), updates `docs/CODE-OVERVIEW.md` in the same commit.

Commits that touch only tests or documentation keep the version. `python3 tests/run.py` fails when
`EnchSellerHelper/` differs from `origin/main` without a higher version, and when the `.toc` and the newest changelog
entry disagree.

The zip for the owner: `git archive --format=zip -o EnchSellerHelper.zip HEAD EnchSellerHelper CHANGELOG.md`.

## Owner's standing rules

- **This game is World of Warcraft: Forever, not WoW Classic.** (Interface 16001, the `_forever_` folder, the modern
  client API; see `docs/WOW-ADDON-QUICKSTART.md`.) Its items are vanilla-era, but it is not Classic, Classic Era,
  Season of Discovery or any other Classic flavour. Do not search for, read, cite or reason from Classic
  documentation, Classic forum posts or Classic addon guides, and never present them as how this game works. Go by
  this repo's code and docs, the `forever` branch of `Gethe/wow-ui-source`, and what the owner reports from the
  game. When outside material is the only source, name it as general and unchecked for Forever.
- **Never use the whisper / "pst" sound (`SOUNDKIT.TELL_MESSAGE`) for any feature of the addon.** It makes the owner
  think a whisper came in. Use another sound. The tests fail if any addon file names it.
- **Chat only from a click.** `C_ChatInfo.SendChatMessage` and `C_FriendList.SendWho` are `HasRestrictions` on
  Forever: they work only inside a hardware event. Every send goes straight from a button click (or Enter in an
  edit box); never from a timer or an event. The tests fail on any such call outside a click.
- **No spam.** This addon talks to other players for the owner. Nothing it does may send more than the one line the
  owner clicked for, and a whisper to someone already whispered always asks first.

## Tests

`python3 tests/run.py` runs the headless suite under Lua 5.1 (needs `lua5.1` on PATH or `pip install lupa`) on a
fake client (`tests/wow_stub.lua`, cut down from Item Sniper's). Run it before every push. A function the addon
calls that the stub lacks shows up as "attempt to call a nil value": add it to the stub, as close to the game as you
know it, with a comment on where that knowledge came from.

There is no speed benchmark: nothing in this addon is time-critical the way Item Sniper's scanning is.
