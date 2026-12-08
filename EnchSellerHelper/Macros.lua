--[[
	Ench Seller Helper  -  macros for your action bars (0.8.0): one per kind of message (Whisper target, Say, Yell,
	Trade), made from the Macros window (/esh macros, or the Macros button) and put on the cursor to drop on a bar.

	* Each macro is one /esh line: /esh whisper, /esh say, /esh yell, /esh trade. Each sends the ticked list's line
	  (ESH.LIST: one ticked enchant goes out with its own message), as the list bar's buttons do. Clicking the macro
	  on a bar (or its key) is a hardware event and the command runs inside it, so C_ChatInfo.SendChatMessage works
	  there, as in the owner's own whisper macro [game: /run C_ChatInfo.SendChatMessage(...) whispers].
	* /esh whisper whispers your target (Whisper.whisperTarget) with the whisper panel's check: someone already
	  whispered gets the "Whisper again?" box instead, and nothing is sent.
	* From the owner's macro notes (usshadowop/warcraft_macros, "Macro Info"): an addon command instead of /run, so
	  there is no "you are attempting to run a custom script" warning [game, there]; one short line, far under the
	  255-character limit; no /click chaining (blocked since 11.0.2); every macro its own name, since macros are
	  found by name; the game's macro window closed while a macro is changed ("editing a macro while the window is
	  open can confuse the editor", their Pets.md).
	* Making: CreateMacro(name, icon, body, perCharacter) returns the new macro's index; EditMacro(index, name, icon,
	  body) rewrites one; PickupMacro(index) puts it on the cursor; GetMacroInfo(index) gives its name [source:
	  Blizzard_MacroUI.lua and Blizzard_MacroIconSelector.lua, forever branch]. The game's icon picker hands
	  CreateMacro a file ID, so the icon is turned into one first (a texture's GetTextureFileID), the path as it is if
	  that gives nothing. General macros are 1 .. 120, a character's 121 .. 150 (Constants.MacroConsts:
	  MAX_ACCOUNT_MACROS 120, MAX_CHARACTER_MACROS 30 [doc, forever branch]). A macro already there by its name is
	  rewritten, not made twice, so it keeps its place on your bars. They are general macros (every character), or
	  this character's when the general ones are full. Not in combat.
]]

local ESH = _G.EnchSellerHelper
local M = {}
ESH.Macros = M
local Tip, Button = ESH.tip, ESH.button

local ICONS = "Interface\\Icons\\"
M.QUESTION = 134400 -- the red question mark, INV_Misc_QuestionMark
M.LIST = {
	{ kind = "WHISPER", name = "ESH Whisper", body = "/esh whisper", icon = ICONS .. "INV_Letter_15", label = "Whisper target",
		tip = "Target a player, then press it: they are whispered your ticked list and get a check. Someone you already whispered gets the \"Whisper again?\" box instead; nothing is sent." },
	{ kind = "SAY", name = "ESH Say", body = "/esh say", icon = ICONS .. "INV_Misc_Note_01", label = "Say",
		tip = "Says your ticked list (heard around you)." },
	{ kind = "YELL", name = "ESH Yell", body = "/esh yell", icon = ICONS .. "Ability_Warrior_BattleShout", label = "Yell",
		tip = "Yells your ticked list (heard across the zone)." },
	{ kind = "TRADE", name = "ESH Trade", body = "/esh trade", icon = ICONS .. "INV_Misc_Coin_01", label = "Trade",
		tip = "Posts your ticked list in the Trade channel (in cities)." },
}

local function Limits()
	local c = Constants and Constants.MacroConsts
	return (c and c.MAX_ACCOUNT_MACROS) or 120, (c and c.MAX_CHARACTER_MACROS) or 30
end

local function Kind(kind)
	for _, m in ipairs(M.LIST) do if m.kind == kind then return m end end
end

-- the index of the macro with this name, or nil
function M.find(name)
	if not GetMacroInfo then return nil end
	local general, char = Limits()
	for i = 1, general + char do
		if GetMacroInfo(i) == name then return i end
	end
	return nil
end

-- an icon path as the file ID the game's icon picker would hand over (the path itself when the client says nothing)
local probe
local function IconID(path)
	if not probe then
		probe = UIParent:CreateTexture(nil, "BACKGROUND")
		probe:Hide()
	end
	probe:SetTexture(path)
	local id = probe.GetTextureFileID and probe:GetTextureFileID()
	return type(id) == "number" and id > 0 and id or path
end

local function MacroWindowOpen()
	return MacroFrame and MacroFrame.IsShown and MacroFrame:IsShown()
end

-- Makes a kind's macro (or rewrites the one there by its name) and puts it on the cursor, to drop on an action bar.
-- Returns its index, or nil and why not.
function M.make(kind)
	local m = Kind(kind)
	if not m then return nil, "unknown kind" end
	if not (CreateMacro and EditMacro and GetMacroInfo and GetNumMacros) then
		ESH.print("This client does not let addons make macros. Make one yourself (/macro) with this line: %s", m.body)
		return nil, "no macro calls"
	end
	if InCombatLockdown and InCombatLockdown() then
		ESH.print("Macros are not made in combat: try again when it is over.")
		return nil, "combat"
	end
	if MacroWindowOpen() then
		ESH.print("Close the game's macro window first (changing a macro while it is open can confuse it), then click Make again.")
		return nil, "macro window open"
	end
	local index, made = M.find(m.name), false
	local icon = IconID(m.icon)
	if index then
		if not pcall(EditMacro, index, m.name, icon, m.body) then pcall(EditMacro, index, m.name, nil, m.body) end
	else
		local general, char = Limits()
		local numGeneral, numChar = GetNumMacros()
		local perChar = nil
		if (numGeneral or 0) >= general then
			if (numChar or 0) >= char then
				ESH.print("Your macros are full (%d general, %d for this character). Delete one in /macro, then click Make again.", general, char)
				return nil, "full"
			end
			perChar = true
		end
		local ok, i = pcall(CreateMacro, m.name, icon, m.body, perChar)
		if not (ok and type(i) == "number" and i > 0) then
			i = M.find(m.name) -- (made after all, only not reported: do not make it twice)
			if not i then
				ok, i = pcall(CreateMacro, m.name, M.QUESTION, m.body, perChar)
				if not (ok and type(i) == "number" and i > 0) then i = M.find(m.name) end
			end
		end
		if not i then
			ESH.print("The game did not make the macro. Make it yourself (/macro): name %s, line %s", m.name, m.body)
			return nil, "refused"
		end
		index, made = i, true
	end
	if PickupMacro then PickupMacro(index) end
	ESH.print("Macro \"%s\" %s. It is on your cursor: click an action bar slot to put it there (it is in /macro too).", m.name, made and "made" or "updated")
	M.refresh()
	return index
end

-------------------------------------------------------------------------------
-- The Macros window
-------------------------------------------------------------------------------

local WIDTH, ROW_H, ROWS_Y = 460, 32, -96
local HEIGHT = -ROWS_Y + #M.LIST * ROW_H + 40

local frame = CreateFrame("Frame", "EnchSellerHelperMacroFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
frame:SetFrameStrata("DIALOG")
frame:SetToplevel(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)
frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
frame:Hide()
ESH.backdrop(frame)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperMacroFrame") end
M.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperMacroFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
M.body = body
local ui = { rows = {} }
M.ui = ui

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Macros")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	local info = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	info:SetPoint("TOPLEFT", 14, -32)
	info:SetWidth(WIDTH - 28)
	info:SetJustifyH("LEFT")
	info:SetText("Each macro sends your ticked list, like the bar above your enchants. Make puts the macro on your cursor: click an action bar slot to put it there.")
	ui.info = info
	local sends = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	sends:SetPoint("TOPLEFT", 14, -66)
	sends:SetWidth(WIDTH - 28)
	sends:SetJustifyH("LEFT")
	sends:SetWordWrap(false)
	ui.sends = sends
end

for i, m in ipairs(M.LIST) do
	local row = CreateFrame("Frame", nil, body)
	row:SetSize(WIDTH - 24, ROW_H)
	row:SetPoint("TOPLEFT", 12, ROWS_Y - (i - 1) * ROW_H)
	local icon = row:CreateTexture(nil, "ARTWORK")
	icon:SetSize(24, 24)
	icon:SetPoint("LEFT", 2, 0)
	icon:SetTexture(m.icon)
	local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	label:SetWidth(110)
	label:SetJustifyH("LEFT")
	label:SetText(m.label)
	local make = Button(row, "Make", 90, "EnchSellerHelperMacro" .. m.kind)
	make:SetPoint("RIGHT", 0, 0)
	make:SetScript("OnClick", function() M.make(m.kind) end)
	Tip(make, function()
		local there = M.find(m.name)
		return m.tip .. "\n\n|cffffffff" .. m.name .. ":|r " .. m.body .. "\n\n"
			.. (there and "Already made: a click puts it on your cursor again (and puts its line right)." or "A click makes it and puts it on your cursor.")
	end)
	local status = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	status:SetPoint("LEFT", label, "RIGHT", 6, 0)
	status:SetPoint("RIGHT", make, "LEFT", -8, 0)
	status:SetJustifyH("LEFT")
	status:SetWordWrap(false)
	row.make, row.status, row.m = make, status, m
	ui.rows[i] = row
end

function M.refresh()
	if not (ESH.db and frame:IsShown()) then return end
	-- (0.17.0) each macro sends its own button's line: say which one would not send, and why
	local bad, why, fails = nil, nil, 0
	for _, m in ipairs(M.LIST) do
		local msg, w = ESH.buildMessage(ESH.LIST, m.kind)
		if not msg then fails, bad, why = fails + 1, bad or m, why or w end
	end
	if not bad then
		ui.sends:SetText("Sends now: " .. ESH.label(ESH.LIST))
	elseif fails == #M.LIST then
		ui.sends:SetText("|cffff8800Sends nothing yet: " .. tostring(why) .. "|r")
	else
		ui.sends:SetText(("|cffff8800%s sends nothing yet: %s|r"):format(bad.label or ESH.KINDS[bad.kind], tostring(why)))
	end
	for _, row in ipairs(ui.rows) do
		local there = M.find(row.m.name)
		row.status:SetText((there and "|cff66ff66made|r  " or "not made yet  ") .. row.m.body)
		row.make:SetText(there and "Pick up" or "Make")
	end
end
table.insert(ESH.refreshers, M.refresh)

function M.open()
	frame:Show()
	ESH.syncCollapsed(frame)
	M.refresh()
end
function M.close() frame:Hide() end
function M.toggle() if frame:IsShown() then frame:Hide() else M.open() end end
