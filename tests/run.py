#!/usr/bin/env python3
"""Runs the headless Ench Seller Helper tests under Lua 5.1 (the game's Lua version).

Needs either a `lua5.1` binary on PATH or the `lupa` Python package (pip install lupa).
    python3 tests/run.py

Adapted from Item Sniper's tests/run.py. It also fails when EnchSellerHelper/ differs from origin/main without a
higher version in the .toc (see CLAUDE.md, "Versions and changelog"); with no origin/main yet, that check is skipped.
"""
import os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ADDON = os.path.join(ROOT, "EnchSellerHelper")
TOC = "EnchSellerHelper.toc"


def toc_version(text):
    m = re.search(r"^## Version:\s*(\d+)\.(\d+)\.(\d+)\s*$", text, re.M)
    return tuple(int(x) for x in m.groups()) if m else None


def version_problem():
    def git(*args):
        return subprocess.run(["git", "-C", ROOT] + list(args), capture_output=True, text=True)
    try:
        base = git("show", "origin/main:EnchSellerHelper/" + TOC)
        if base.returncode != 0:
            return None  # no git, or no origin/main here: nothing to compare with
        changed = git("diff", "--quiet", "origin/main", "--", "EnchSellerHelper").returncode == 1
    except OSError:
        return None
    if not changed:
        return None
    with open(os.path.join(ADDON, TOC)) as f:
        mine = toc_version(f.read())
    theirs = toc_version(base.stdout)
    if mine and theirs and mine <= theirs:
        return ("VERSION CHECK FAILED: EnchSellerHelper/ differs from origin/main but the version is %s (main has %s). "
                "Raise '## Version:' in %s and add a CHANGELOG.md entry (see CLAUDE.md)."
                % (".".join(map(str, mine)), ".".join(map(str, theirs)), TOC))
    return None


def finish(failed):
    problem = version_problem()
    if problem:
        print(problem)
    sys.exit(1 if failed or problem else 0)


if shutil.which("lua5.1"):
    finish(subprocess.call(["lua5.1", os.path.join(HERE, "run_tests.lua"), HERE, ADDON]) != 0)

try:
    from lupa import lua51
except ImportError:
    sys.exit("need lua5.1 on PATH or `pip install lupa`")

L = lua51.LuaRuntime()
run = L.eval('function(h, a) local f, err = loadfile(h .. "/run_tests.lua"); if not f then error(err) end; return f(h, a) end')
finish(bool(run(HERE, ADDON)))
