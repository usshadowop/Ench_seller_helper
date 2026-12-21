--[[
	Ench Seller Helper  -  the Pause switch (0.61.0): the owner's standard S13 for every addon (wow_addon_notes
	research/OFF-SWITCH.md, templates/Pause.lua). Loaded right after the core.

	* "Pause Ench Seller Helper", the first option in Settings (and in Options > AddOns), and /esh pause [on | off].
	  Ticked, the addon does nothing and no window of it opens, until it is unticked; no AddOns list, no /reload.
	  Kept in db.paused, so it stays paused over a /reload and says so in chat when you log in.
	* Nothing runs: the core's one event frame (ESH.on) and the Enchanting reader's frame let only ESH.PAUSE_OK
	  through (loading, saving, and the game saying something closed); every OnUpdate ticker returns at once; the hook
	  on the trade window's Trade button (the thank-you whisper) does nothing. So chat scanning for enchant requests
	  and auto invite stop too (the owner's ask, 18 Dec 2026: they run with every window closed, but not paused).
	* Every window but the settings and the Feature explanations (pauseExempt) closes when the pause begins, and none
	  opens while it lasts: each window's OnShow hides it again (hooked at PLAYER_LOGIN through ESH.windows()); the
	  main window's show, a bare /esh and a click on the minimap button open the settings instead. The answers box
	  (secure buttons) is closed through Find.close, which waits for the end of combat when it must, and Find.open
	  refuses while paused. Resuming brings back the windows that were open.
	* An AH scan under way stops. The slash command answers only pause, settings, help, ? and version; anything else
	  (the action-bar macros' /esh say ... too) says it is paused. Key bindings but the window's do nothing.
	* The test: tests/run_tests.lua, "Pause": every OnEvent / OnUpdate handler and hook carries the guard within its
	  first three lines or a "pause-exempt" comment, and a paused addon reads, sends and opens nothing.
]]

local ESH = _G.EnchSellerHelper

ESH.paused = false
-- events a paused addon still takes: loading and saving, and the game saying something closed or ended
ESH.PAUSE_OK = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LOGOUT = true,
	AUCTION_HOUSE_CLOSED = true, TRADE_SKILL_CLOSE = true, TRADE_CLOSED = true, TRADE_REQUEST_CANCEL = true,
	PLAYER_REGEN_ENABLED = true }

ESH.PAUSE_LINE = "paused. /esh pause off (or untick Pause in the settings) resumes it."

-- every window of the addon that closes for the pause (all but the settings and the Feature explanations)
local function Windows()
	local list = {}
	for _, f in ipairs(ESH.windows and ESH.windows() or {}) do
		if not f.pauseExempt then list[#list + 1] = f end
	end
	return list
end

local held = {} -- open when the pause began, opened again when it ends
function ESH.setPaused(on, quiet)
	on = on and true or false
	if ESH.db then ESH.db.paused = on end
	if ESH.paused == on then ESH.refresh() return end
	ESH.paused = on
	if quiet then ESH.log("pause", on and "paused" or "resumed") end -- (0.68.0, S25: the printed line is logged otherwise)
	local Find = ESH.Find
	if on then
		if ESH.Scan and ESH.Scan.busy and ESH.Scan.busy() then ESH.Scan.stop("paused") end
		held = {}
		for _, f in ipairs(Windows()) do
			if f:IsShown() then
				held[#held + 1] = f
				if Find and f == Find.frame then Find.close() else f:Hide() end
			end
		end
		if not quiet then ESH.print("paused: nothing runs (no chat scanning, no auto invite) and no window opens until Pause is unticked (the settings, or /esh pause off).") end
	else
		for _, f in ipairs(held) do
			if ESH.Window and f == ESH.Window.frame then ESH.Window.show()
			elseif Find and f == Find.frame then Find.open()
			else
				f:Show()
				ESH.syncCollapsed(f)
			end
		end
		held = {}
		if not quiet then ESH.print("resumed.") end
	end
	ESH.refresh() -- the Pause boxes in both places show the new value
end

-- /esh pause [on | off]
function ESH.pauseCommand(rest)
	local a = (rest or ""):lower():match("^%s*(%S*)")
	if a == "on" then ESH.setPaused(true)
	elseif a == "off" then ESH.setPaused(false)
	elseif a == "" then ESH.setPaused(not ESH.paused)
	else ESH.print("/esh pause [on | off]  (now %s)", ESH.paused and "paused" or "running") end
end

ESH.on("ADDON_LOADED", function(name) -- (pause-exempt: reading the switch itself)
	if name == ESH.name and ESH.db then ESH.paused = ESH.db.paused and true or false end
end)

-- no window opens while paused: each one closes again as it shows (the answers box refuses in Find.open instead,
-- since it cannot be hidden in combat)
local said = 0
ESH.on("PLAYER_LOGIN", function()
	for _, f in ipairs(Windows()) do
		if not f.secureInside and not f.pauseHooked then
			f.pauseHooked = true
			f:HookScript("OnShow", function(self)
				if not ESH.paused then return end
				self:Hide()
				if GetTime() - said > 2 then said = GetTime(); ESH.print(ESH.PAUSE_LINE) end
			end)
		end
	end
end)

local told = false
ESH.on("PLAYER_ENTERING_WORLD", function()
	if not ESH.paused or told then return end
	told = true
	for _, f in ipairs(Windows()) do if f:IsShown() and not f.secureInside then f:Hide() end end
	ESH.print("is paused: nothing runs until Pause is unticked (the minimap button opens the settings; /esh pause off).")
end)
