--[[
	Ench Seller Helper  -  the whisper panel: the people around you (Nearby.lua), click one to whisper them the
	enchant's message.

	* The panel opens beside the main window from an enchant's Whisper button, for that enchant (its row is
	  highlighted; a click on another enchant's name switches to it while the panel is open), or from the list
	  bar's Whisper, for the ticked list (ESH.LIST: every ticked enchant in one line; the ticked rows are
	  highlighted).
	* A click on a name whispers them at once (ESH.send, inside the click) and puts a check beside them:
	  EnchSellerHelperCharDB.whispered[key] = { t = time(), name, enchant, n }, kept between sessions.
	* Clicking someone with a check does not whisper: a box asks first ("You whispered X 4 min ago ... Whisper
	  again?"). Its Whisper again button sends (that click is the hardware event). So nobody is whispered twice by
	  accident.
	* A check lasts db.forgetAfter minutes (60 to start with; 0 = until cleared). Clear checks, or /esh clear,
	  forgets them all.
	* Order: people not yet whispered first, then whoever has a nameplate up, then the most recently seen.
	* (0.9.0) Each name has its level beside it, when the game has said it: from a nameplate, your target or
	  mouseover (UnitLevel; -1, a level hidden from you, shows "??") or a Scan zone. Someone who only spoke near you
	  has none yet: a chat line carries no level (GetPlayerInfoByGUID gives class, race and name, no level).
	* Scan zone runs a /who of your zone (Nearby.scanZone). The Name box whispers anyone by name, with the same
	  check.
	* (0.8.0) /esh whisper (the whisper macro, Macros.lua) whispers your target, or a name, the ticked list with the
	  same check (Wh.whisperTarget). The target must be a player of your faction, not you.
	* (0.20.0) Someone whose class has a whisper of its own (Classes.lua) gets it instead of the ticked list, from a
	  click on their name, the Name box or the Whisper target macro; a row's own Whisper (one enchant) still sends
	  that enchant.
	* (0.7.0) The panel folds to its title bar like the main window (ESH.collapsible). (0.34.0) It hangs off the
	  main window itself, not its body: folding the main window leaves the panel as it is (open, and unfolded unless
	  you fold it too); closing the main window closes it.
	* (0.25.0) Levels, the owner's call: with its tick box ticked, the list shows only people from the lowest to the
	  highest level typed (db.levelFilter, levelMin, levelMax). Someone whose level is not known yet (only heard in
	  chat) or hidden ("??") stays on it: they may be in range. The Name box and the Whisper target macro ignore it.
	* (0.23.0) Someone you open a trade with gets a check too (the owner: a trade means you have done business), so
	  they are not whispered an offer after it without the box asking. The record keeps traded = time(); the trade
	  partner is the unit "NPC" while the trade window is open (TradeFrame.lua, forever branch: TradeFrame_Update).
	* (0.33.0) While the mouse is over the names, the list keeps its order: someone you just whispered stays where
	  they are (with their check) instead of dropping to the bottom, and newcomers join at the end, so the next
	  name never slides under the cursor and a quick second click cannot whisper someone you did not aim at. The
	  usual order comes back once the mouse leaves the names.
	* (0.33.0) Whisper next: whispers the first person on the list without a check (the row with the green band),
	  one line per click, as a click on their name would. It skips everyone with a check, so it never asks; a
	  second click within NEXT_GAP seconds is ignored (a double click whispers one person, not two).
]]

local ESH = _G.EnchSellerHelper
local Wh = {}
ESH.Whisper = Wh
local Tip, Button = ESH.tip, ESH.button

local WIDTH, ROW_H, ROWS, ROWS_Y = 340, 20, 16, -148 -- (0.25.0: 24 lower, for the level filter; 0.31.0: 40 wider, for Ping; 0.36.0: 24 lower, for the class filter)
local CHECK = "Interface\\RaidFrame\\ReadyCheck-Ready"
Wh.NEXT_GAP = 1 -- (0.33.0) seconds Whisper next ignores a second click for (a double click)

-- (0.35.0) the owner's ask: each class as a three-letter code beside the name ("pal", "wiz"; the owner's word for a
-- mage). By the game's class file name; a class not listed shows its first three letters.
Wh.CLASS_CODE = {
	WARRIOR = "war", PALADIN = "pal", HUNTER = "hun", ROGUE = "rog", PRIEST = "pri", SHAMAN = "sha", MAGE = "wiz",
	WARLOCK = "wlk", DRUID = "dru", DEATHKNIGHT = "dk", MONK = "mnk", DEMONHUNTER = "dh", EVOKER = "evo",
}
function Wh.classCode(class)
	if type(class) ~= "string" or class == "" then return "" end
	return Wh.CLASS_CODE[class] or class:sub(1, 3):lower()
end

-- (0.36.0) the class filter's buttons, in this order (those the game knows: Classes.list)
Wh.CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "DEATHKNIGHT", "MONK", "DEMONHUNTER", "EVOKER" }

-------------------------------------------------------------------------------
-- The checks
-------------------------------------------------------------------------------

local function Records() return ESH.char and ESH.char.whispered or {} end

local function Expired(rec)
	local minutes = ESH.db and tonumber(ESH.db.forgetAfter) or 60
	return minutes > 0 and (time() - (rec.t or 0)) > minutes * 60
end

-- The check for a player's key, or nil when they have none (or it has run out).
function Wh.checked(key)
	local rec = key and Records()[key]
	if type(rec) ~= "table" or Expired(rec) then return nil end
	return rec
end

-- drops the checks that have run out
function Wh.prune()
	local recs = Records()
	for key, rec in pairs(recs) do
		if type(rec) ~= "table" or Expired(rec) then recs[key] = nil end
	end
end

function Wh.clear()
	if ESH.char then ESH.char.whispered = {} end
	ESH.print("Every whisper check is cleared.")
	ESH.refresh()
end

-------------------------------------------------------------------------------
-- Whispering (from a click only)
-------------------------------------------------------------------------------

-- (0.93.1) What the list whispers: what was picked for it, else the ticked enchants. Asked each time, so ticking one while
-- the list is open counts (before, the ticks were only looked at when it opened: "pick an enchant" with one ticked).
function Wh.picked()
	return Wh.recipeID or (#ESH.Enchants.tickedIDs() > 0 and ESH.LIST) or nil
end

-- Whispers a player (a name, "Name-Realm" for another realm) the enchant's message (ESH.LIST: the ticked
-- list's). With a check on them it asks first, unless force. Returns true when the whisper went out.
function Wh.whisper(target, recipeID, force)
	recipeID = recipeID or Wh.picked()
	local key, full = ESH.Nearby.key(target)
	local asked = recipeID
	recipeID = Wh.idFor(key, recipeID)
	if not recipeID then
		ESH.print("Pick an enchant first: the Whisper button on its row, or above the list for the ticked ones.")
		return false, "no enchant"
	end
	if not key then return false, "no name" end
	local msg, why = ESH.buildMessage(recipeID, "WHISPER")
	if not msg then
		if asked == ESH.LIST and ESH.Classes and ESH.Classes.any() and not ESH.autoOf(recipeID) then why = why .. " (and their class has no class whisper)" end
		ESH.print("Not sent: %s", why)
		return false, why
	end
	local rec = Wh.checked(key)
	if rec and not force then
		Wh.ask(full, recipeID, rec)
		return false, "already whispered"
	end
	-- (0.42.0) the check is made when the whisper goes out, also from the no-materials box's Send anyway
	local function Record()
		local old = Records()[key]
		-- (0.34.0) ids: the enchants the line linked, for the answers box's Cast buttons
		Records()[key] = { t = time(), name = full, enchant = ESH.label(recipeID), n = ((type(old) == "table" and old.n) or 0) + 1, ids = ESH.linkIDs(msg) }
		ESH.refresh()
	end
	local ok, why = ESH.send(recipeID, "WHISPER", full, { onSent = Record })
	if ok then Record() end
	return ok, why
end

-- (0.20.0) What someone is whispered: their class's whisper ("class:PALADIN") when it is on and nothing more
-- particular was picked (the ticked list, or nothing), else what was picked.
function Wh.idFor(key, recipeID)
	-- (0.51.0) auto mode: the auto line, fitted to their class when it is known (Auto.lua); wins over class whispers
	if (recipeID == nil or recipeID == ESH.LIST) and ESH.Auto and ESH.Auto.on() then
		local p = key and ESH.Nearby.people[key]
		return ESH.Auto.idFor(p and p.class)
	end
	if key and (recipeID == nil or recipeID == ESH.LIST) and ESH.Classes then
		local p = ESH.Nearby.people[key]
		return ESH.Classes.whisperFor(p and p.class) or recipeID
	end
	return recipeID
end

-- (0.8.0) /esh whisper, the whisper macro: whispers your target (or the name given) the ticked list's line, with the
-- same check as a click on a name. Returns true when the whisper went out.
function Wh.whisperTarget(name)
	name = ESH.trim(name)
	if name == "" then
		if not (UnitExists and UnitExists("target") and UnitIsPlayer and UnitIsPlayer("target")) then
			ESH.print("Target a player first, then press the whisper macro.")
			return false, "no target"
		end
		if UnitIsUnit and UnitIsUnit("target", "player") then
			ESH.print("That is you: target someone else.")
			return false, "you"
		end
		local p = ESH.Nearby.seeUnit("target", "near") -- (and on the whisper list, if not already)
		if not p then
			ESH.print("Your target cannot be whispered from here (the other faction).")
			return false, "other faction"
		end
		name = p.name
		-- (0.64.0, the owner's ask) a /wave at them after the whisper, when ticked (Settings, db.waveOn): only here,
		-- the macro on your target, never from the whisper list. Same key press as the whisper.
		local ok, why = Wh.whisper(name, ESH.LIST)
		if ok and ESH.db and ESH.db.waveOn then Wh.wave() end
		return ok, why
	end
	return Wh.whisper(name, ESH.LIST)
end

-- An emote ("WAVE", "BOW") at a player by name, or with no name at your target. [doc] C_ChatInfo.PerformEmote(
-- emoteName, targetName) is HasRestrictions in the forever branch's ChatInfoDocumentation.lua, so only inside a key
-- press or click; that no targetName means your target is general knowledge, unchecked for Forever. DoEmote is the
-- older global.
function Wh.emote(token, name)
	local perform = C_ChatInfo and C_ChatInfo.PerformEmote or DoEmote
	if not perform then return false end
	perform(token, name)
	ESH.log("sent", "/%s at %s", token:lower(), name or "your target")
	return true
end
-- (0.90.0) The game's token for an emote as you would type it ("bow", "ty"), or nil when there is none. The chat box
-- looks typed emotes up in hash_EmoteTokenList["/BOW"] [source: ChatFrameUtil.lua, ChatFrameEditBox.lua]; without that
-- table the word itself is the token.
function Wh.emoteToken(word)
	word = ESH.trim(word or ""):upper()
	if word == "" then return nil end
	local list = hash_EmoteTokenList
	if type(list) ~= "table" or next(list) == nil then return word end
	return list["/" .. word]
end
-- (0.64.0) /wave at your target, after the Whisper target macro
function Wh.wave() return Wh.emote("WAVE") end

-------------------------------------------------------------------------------
-- "Whisper again?"
-------------------------------------------------------------------------------

local ask = CreateFrame("Frame", "EnchSellerHelperAskFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
ask:SetSize(360, 124)
ask:SetPoint("CENTER", UIParent, "CENTER", 0, 160)
ask:SetFrameStrata("DIALOG")
ask:SetToplevel(true)
ask:EnableMouse(true)
ask:Hide()
ESH.backdrop(ask)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperAskFrame") end
Wh.askFrame = ask
do
	local text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("TOPLEFT", 16, -16)
	text:SetPoint("RIGHT", ask, "RIGHT", -16, 0)
	text:SetJustifyH("LEFT")
	ask.text = text
	local again = Button(ask, "Whisper again", 120, "EnchSellerHelperAskAgain")
	again:SetPoint("BOTTOMRIGHT", ask, "BOTTOM", -4, 14)
	again:SetScript("OnClick", function()
		local name, id = ask.name, ask.recipeID
		ask:Hide()
		if name and id then Wh.whisper(name, id, true) end
	end)
	ask.again = again
	local cancel = Button(ask, "Cancel", 120, "EnchSellerHelperAskCancel")
	cancel:SetPoint("BOTTOMLEFT", ask, "BOTTOM", 4, 14)
	cancel:SetScript("OnClick", function() ask:Hide() end)
	ask.cancel = cancel
	ask:SetScript("OnHide", function() ask.name, ask.recipeID = nil, nil end)
end

-- what a check says happened: "whispered 4 min ago (Enchant ...), 2 times in all", or "traded with 4 min ago"
function Wh.what(rec, name)
	local whispered = (rec.n or 1) > 0
	if rec.traded then
		local s = ("traded with %s %s"):format(name or "them", ESH.ago(time() - rec.traded))
		if whispered then s = s .. (" (whispered %d time%s before)"):format(rec.n or 1, (rec.n or 1) == 1 and "" or "s") end
		return s
	end
	return ("whispered %s %s%s%s"):format(name or "them", ESH.ago(time() - (rec.t or 0)),
		rec.enchant and (" (" .. rec.enchant .. ")") or "",
		(rec.n or 1) > 1 and (", " .. rec.n .. " times in all") or "")
end

function Wh.ask(name, recipeID, rec)
	ask.name, ask.recipeID = name, recipeID
	ask.text:SetText(("You already %s.\n\nWhisper them %s again?"):format(
		Wh.what(rec, "|cffffd100" .. name .. "|r"), ESH.label(recipeID) or "this enchant"))
	ask:Show()
	if ask.Raise then ask:Raise() end
	ESH.print("You already %s: not sent. Click Whisper again in the box to send anyway.", Wh.what(rec, name))
end

-- (0.23.0) A trade opened (by you or them): the person you trade with gets a check, as if whispered.
function Wh.traded()
	if not ESH.char then return end
	local name, realm = UnitName("NPC")
	local key, full = ESH.Nearby.key(name, realm)
	if not key or key == ESH.Nearby.selfKey() then return end
	ESH.Nearby.seeUnit("NPC", "near") -- they are next to you, and the list learns their class and level
	local recs = Records()
	local old = Wh.checked(key)
	recs[key] = { t = time(), name = full, enchant = old and old.enchant, n = old and old.n or 0, traded = time(), ids = old and old.ids }
	if not old then ESH.print("%s is checked off the whisper list (you are trading with them).", full) end
	ESH.refresh()
end
ESH.on("TRADE_SHOW", function() Wh.traded() end)

-------------------------------------------------------------------------------
-- The panel
-------------------------------------------------------------------------------

local main = ESH.Window.frame
-- (0.34.0) a child of the main window itself, not of its body (the owner's ask): folding the main window to its title
-- bar leaves the whisper list open and unfolded beside it; closing the main window still closes it
local panel = CreateFrame("Frame", "EnchSellerHelperWhisperFrame", main, BackdropTemplateMixin and "BackdropTemplate" or nil)
panel:SetSize(WIDTH, ESH.Window.HEIGHT)
panel:SetPoint("TOPLEFT", main, "TOPRIGHT", -2, 0)
panel:EnableMouse(true)
panel:EnableMouseWheel(true)
panel:Hide()
ESH.backdrop(panel)
Wh.panel = panel
local ui = { rows = {}, offset = 0, list = {} }
Wh.ui = ui
-- everything but the title bar (the title, close, - / +): hidden while the panel is folded
local body = CreateFrame("Frame", "EnchSellerHelperWhisperFrameBody", panel)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, ESH.Window.HEIGHT)
Wh.body = body

do
	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Whisper")
	local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() Wh.close() end)
	ESH.collapsible(panel, body, ESH.Window.HEIGHT)

	local enchant = CreateFrame("Button", nil, body)
	enchant:SetPoint("TOPLEFT", 12, -30)
	enchant:SetPoint("RIGHT", panel, "RIGHT", -12, 0)
	enchant:SetHeight(16)
	local et = enchant:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	et:SetAllPoints()
	et:SetJustifyH("LEFT")
	et:SetWordWrap(false)
	enchant.text = et
	Tip(enchant, function()
		local picked = Wh.picked()
		local msg, why = picked and ESH.buildMessage(picked, "WHISPER")
		local costs = msg and Wh.costLines(msg) or {}
		return msg and ("A click on a name whispers:\n|cffffffff" .. msg .. "|r" .. (#costs > 0 and ("\n\n" .. table.concat(costs, "\n")) or "")) or ("Will not send: " .. tostring(why))
	end)
	ui.enchant = enchant

	local scan = Button(body, "Scan zone", 84, "EnchSellerHelperScanButton") -- (0.33.0: 46 narrower, for Whisper next)
	scan:SetPoint("TOPLEFT", 12, -50)
	scan:SetScript("OnClick", function() ESH.Nearby.scanZone() end)
	Tip(scan, function()
		return "Asks the game who is in your zone (/who, at most 50 names) and adds them to this list."
			.. (ESH.Nearby.whoWait() > 0 and ("\n\nReady again in " .. math.ceil(ESH.Nearby.whoWait()) .. " s.") or "")
	end)
	ui.scan = scan
	local clear = Button(body, "Clear checks", 96, "EnchSellerHelperClearButton")
	clear:SetPoint("LEFT", scan, "RIGHT", 6, 0)
	clear:SetScript("OnClick", function() Wh.clear() end)
	Tip(clear, function()
		local m = ESH.db and ESH.db.forgetAfter or 60
		return "Forget who you have whispered: everyone can be whispered again without the warning.\n\nChecks also run out by themselves after "
			.. (m == 0 and "never (/esh forget <minutes> changes it)" or (m .. " min (/esh forget <minutes>)")) .. "."
	end)

	-- (0.33.0) Whisper next: the first person on the list without a check
	local nextB = Button(body, "Whisper next", 124, "EnchSellerHelperWhisperNext")
	nextB:SetPoint("LEFT", clear, "RIGHT", 6, 0)
	nextB:SetScript("OnClick", function() Wh.whisperNext() end)
	Tip(nextB, function()
		local p = Wh.nextPerson()
		if not p then return "Whisper next: nobody on the list is left without a check." end
		local id = Wh.idFor(p.key, Wh.picked())
		local msg, why = id and ESH.buildMessage(id, "WHISPER")
		local lvl = Wh.levelText(p.level)
		return ("Whispers %s%s (the row with the green band): the first person on the list you have not whispered. One line per click, with the check, as a click on their name.\n\n%s"):format(
			p.name, lvl ~= "" and (" (level " .. lvl .. ")") or "", msg and ("|cffffffff" .. msg .. "|r") or ("|cffff6060Will not send: " .. tostring(why or "pick an enchant first") .. "|r"))
	end)
	ui.next = nextB

	-- (0.25.0) the level filter: [x] Levels [ 1] to [60]
	local lv = CreateFrame("CheckButton", "EnchSellerHelperLevelFilter", body, "UICheckButtonTemplate")
	lv:SetSize(22, 22)
	lv:SetPoint("TOPLEFT", 8, -74)
	lv:SetScript("OnClick", function(self)
		ESH.db.levelFilter = self:GetChecked() and true or false
		ui.offset = 0
		ESH.refresh()
	end)
	Tip(lv, "Ticked: the list shows only people from the lowest to the highest level here, the ones likely to want your enchants. Someone whose level is not known yet (heard in chat) or hidden (??) stays on it. The Name box and the Whisper target macro are not filtered.")
	local lvText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	lvText:SetPoint("LEFT", lv, "RIGHT", 0, 1)
	lvText:SetText("Only levels")
	local function LevelBox(name, key, other)
		local e = CreateFrame("EditBox", name, body, "InputBoxTemplate")
		e:SetSize(30, 20)
		e:SetAutoFocus(false)
		e:SetNumeric(true)
		e:SetMaxLetters(3)
		e:SetJustifyH("CENTER")
		local function Keep(self)
			local n = tonumber(self:GetText())
			if n and n >= 1 then ESH.db[key] = math.floor(n) end
			self:SetText(tostring(ESH.db[key]))
			ui.offset = 0
			ESH.refresh()
		end
		e:SetScript("OnEnterPressed", function(self) Keep(self); self:ClearFocus() end)
		e:SetScript("OnEditFocusLost", Keep)
		e:SetScript("OnEscapePressed", function(self) self:SetText(tostring(ESH.db[key])); self:ClearFocus() end)
		Tip(e, ("The %s level the list shows while Only levels is ticked. Enter keeps it."):format(other))
		return e
	end
	local lmin = LevelBox("EnchSellerHelperLevelMin", "levelMin", "lowest")
	lmin:SetPoint("LEFT", lvText, "RIGHT", 8, 0)
	local to = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	to:SetPoint("LEFT", lmin, "RIGHT", 4, 0)
	to:SetText("to")
	local lmax = LevelBox("EnchSellerHelperLevelMax", "levelMax", "highest")
	lmax:SetPoint("LEFT", to, "RIGHT", 8, 0)
	ui.level, ui.levelMin, ui.levelMax = lv, lmin, lmax

	-- (0.36.0) the class filter, the owner's ask: a button per class (its three-letter code, in its colour); lit ones
	-- are shown, none lit = everyone. Laid out in Wh.refresh, once the class list (Classes.lua, loaded later) is known.
	ui.classButtons = {}
	for _, file in ipairs(Wh.CLASS_ORDER) do
		local b = Button(body, Wh.classCode(file), 30, "EnchSellerHelperClassFilter" .. file)
		b:SetHeight(18)
		b:SetNormalFontObject("GameFontNormalSmall")
		b:SetHighlightFontObject("GameFontHighlightSmall")
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b.file = file
		b:SetScript("OnClick", function(self, mouse) Wh.toggleClass(self.file, mouse == "RightButton") end)
		Tip(b, function(self)
			local on = Wh.classFilterOn()
			local name = ESH.Classes and ESH.Classes.name(self.file) or self.file
			return ("%s.\n\nClick: %s %s on the list. Right-click: only %s.\nNo class picked: everyone is listed. Someone whose class is not known yet stays on the list."):format(
				name, (ESH.db and ESH.db.classFilter[self.file]) and "stop showing" or (on and "also show" or "show only"), name, name)
		end)
		b:Hide()
		ui.classButtons[#ui.classButtons + 1] = b
	end
	local allB = Button(body, "All", 30, "EnchSellerHelperClassFilterAll")
	allB:SetHeight(18)
	allB:SetNormalFontObject("GameFontNormalSmall")
	allB:SetHighlightFontObject("GameFontHighlightSmall")
	allB:SetScript("OnClick", function() Wh.clearClasses() end)
	Tip(allB, "Show every class again (no class filter).")
	ui.classAll = allB

	local count = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	count:SetPoint("TOPLEFT", 12, -126) -- (0.36.0: under the class filter)
	count:SetPoint("RIGHT", panel, "RIGHT", -12, 0)
	count:SetJustifyH("LEFT")
	count:SetWordWrap(false)
	ui.count = count

	local empty = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	empty:SetPoint("TOPLEFT", 16, ROWS_Y - 20)
	empty:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
	empty:SetJustifyH("LEFT")
	Wh.EMPTY = "Nobody seen yet.\n\nPeople show up here when their nameplate is up (turn on friendly player nameplates), when you target or mouse over them, when they say something or emote near you, or after Scan zone."
	empty:SetText(Wh.EMPTY)
	ui.empty = empty

	-- whisper anyone by name
	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("BOTTOMLEFT", 12, 16)
	label:SetText("Name:")
	local name = CreateFrame("EditBox", "EnchSellerHelperWhisperName", body, "InputBoxTemplate")
	name:SetSize(150, 20)
	name:SetPoint("BOTTOMLEFT", 52, 12)
	name:SetAutoFocus(false)
	local send = Button(body, "Whisper", 70, "EnchSellerHelperWhisperNameButton")
	send:SetPoint("LEFT", name, "RIGHT", 6, 0)
	local function Send()
		local who = ESH.trim(name:GetText())
		if who == "" then return end
		if Wh.whisper(who) then name:SetText("") end
		name:ClearFocus()
	end
	send:SetScript("OnClick", Send)
	name:SetScript("OnEnterPressed", Send)
	name:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	Tip(name, "Whisper someone who is not on the list: type their name (Name-Realm for another realm) and press Enter.")
	ui.name = name
end

local function ClassColor(class)
	local c = class and ((C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
	if type(c) == "table" and c.r then return c.r, c.g, c.b end
	return 1, 1, 1
end

-- (0.37.1) the classes WoW Forever has (the owner's game: the nine of its era), the class filter's buttons
Wh.FOREVER_CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true }
function Wh.classFilterOn() return ESH.db and type(ESH.db.classFilter) == "table" and next(ESH.db.classFilter) ~= nil or false end
-- true when someone passes the class filter (it is off, or their class is picked, or their class is not known yet)
function Wh.classOK(p)
	if not Wh.classFilterOn() then return true end
	if not p.class or p.class == "" then return true end
	return ESH.db.classFilter[p.class] == true
end
-- a click on a class's button: show it or stop showing it; only: show that class alone
function Wh.toggleClass(file, only)
	if not ESH.db then return end
	local f = ESH.db.classFilter
	if only then
		for k in pairs(f) do f[k] = nil end
		f[file] = true
	else
		f[file] = (not f[file]) or nil
	end
	ui.offset = 0
	ESH.refresh()
end
function Wh.clearClasses()
	if not ESH.db then return end
	for k in pairs(ESH.db.classFilter) do ESH.db.classFilter[k] = nil end
	ui.offset = 0
	ESH.refresh()
end

-- a level as the list shows it: the number, "??" when the game hides it (-1), "" when not known
function Wh.levelText(level)
	level = tonumber(level)
	if not level then return "" end
	if level == -1 then return "??" end
	return level > 0 and tostring(math.floor(level)) or ""
end

-- (0.77.0, the owner's ask) for a tooltip: each enchant a line links, with its mat cost and how many you can make
function Wh.costLines(msg)
	local out = {}
	for _, id in ipairs(ESH.linkIDs(msg)) do
		local e = ESH.Enchants.get(id)
		out[#out + 1] = (ESH.Given and ESH.Given.short(e.name) or e.name) .. ": " .. ESH.Pricing.costAndCount(id)
	end
	return out
end

local function RowTip(row)
	local p = row.person
	if not p then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(p.name, ClassColor(p.class))
	local bits = {}
	local lvl = Wh.levelText(p.level)
	bits[#bits + 1] = lvl ~= "" and ("Level " .. lvl) or "Level not known yet (target them, or Scan zone)"
	if p.guild and p.guild ~= "" then bits[#bits + 1] = "<" .. p.guild .. ">" end
	if p.zone and p.zone ~= "" then bits[#bits + 1] = p.zone end
	if #bits > 0 then GameTooltip:AddLine(table.concat(bits, "  "), 0.8, 0.8, 0.8, true) end
	GameTooltip:AddLine("Seen: " .. ESH.Nearby.sourcesText(p) .. (p.near and " (nameplate up now)" or (", " .. ESH.ago(GetTime() - (p.last or 0)))), 0.8, 0.8, 0.8, true)
	-- (0.34.0) what you gave them (Given.lua)
	local gave = ESH.Given and ESH.Given.text(p.key)
	if gave then GameTooltip:AddLine("Gave: " .. gave, 0.4, 0.8, 1, true) end
	local rec = Wh.checked(p.key)
	if rec then
		local what = Wh.what(rec)
		GameTooltip:AddLine(what:sub(1, 1):upper() .. what:sub(2) .. ". A click asks before whispering them.", 1, 0.82, 0, true)
	else
		local id = Wh.idFor(p.key, Wh.picked())
		local msg, why = id and ESH.buildMessage(id, "WHISPER")
		GameTooltip:AddLine((ESH.classOf(id) or ESH.autoOf(id)) and ("Click to whisper them " .. ESH.label(id) .. ":") or (id == ESH.LIST and "Click to whisper them the ticked list:")
			or (ESH.priceOf(id) and "Click to whisper them the price line:") or "Click to whisper them this enchant's message:", 0.6, 1, 0.6, true)
		if msg then
			GameTooltip:AddLine(msg, 1, 1, 1, true)
			for _, l in ipairs(Wh.costLines(msg)) do GameTooltip:AddLine(l, 0.8, 0.8, 0.8, true) end
		else
			GameTooltip:AddLine("Will not send: " .. tostring(why or "pick an enchant first"), 1, 0.38, 0.38, true)
		end
	end
	GameTooltip:Show()
end

for i = 1, ROWS do
	local row = CreateFrame("Button", nil, body)
	row:SetSize(WIDTH - 24, ROW_H)
	row:SetPoint("TOPLEFT", 12, ROWS_Y - (i - 1) * ROW_H)
	row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
	-- (0.33.0) the green band: the one Whisper next whispers
	local band = row:CreateTexture(nil, "BACKGROUND")
	band:SetAllPoints()
	band:SetColorTexture(0.2, 0.9, 0.3, 0.14)
	band:Hide()
	row.nextBand = band
	local check = row:CreateTexture(nil, "ARTWORK")
	check:SetSize(14, 14)
	check:SetPoint("LEFT", 2, 0)
	check:SetTexture(CHECK)
	row.check = check
	local level = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	level:SetPoint("LEFT", 18, 0)
	level:SetWidth(22)
	level:SetJustifyH("RIGHT")
	row.levelText = level
	-- (0.35.0) the class code, in the class's colour
	local cls = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	cls:SetPoint("LEFT", 44, 0)
	cls:SetWidth(26)
	cls:SetJustifyH("LEFT")
	row.classText = cls
	local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	name:SetPoint("LEFT", 72, 0) -- (0.35.0: 28 further right, for the class code)
	name:SetWidth(108)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	row.nameText = name
	local info = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	info:SetPoint("RIGHT", -42, 0)
	info:SetPoint("LEFT", name, "RIGHT", 4, 0)
	-- (0.31.0) Ping: puts them in the answers box (Find.lua) without whispering them; its Find button there targets
	-- and pings them. Not a secure button here: one inside this panel would lock the whole main window in combat.
	local ping = Button(row, "Ping", 38, "EnchSellerHelperWhisperPing" .. i)
	ping:SetHeight(ROW_H - 2)
	ping:SetPoint("RIGHT", -2, 0)
	ping:SetScript("OnClick", function() if row.person and ESH.Find then ESH.Find.test(row.person) end end)
	Tip(ping, "Test the ping on them: puts them in the answers box, where Find targets and pings them and says whether the game took the ping.\n\nDoes not whisper them, and puts no check beside them.")
	row.ping = ping
	info:SetJustifyH("RIGHT")
	info:SetWordWrap(false)
	row.info = info
	row:SetScript("OnClick", function(self) if self.person then Wh.whisper(self.person.name) end end)
	row:SetScript("OnEnter", RowTip)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	ui.rows[i] = row
end

-- (0.33.0) where the names are: while the mouse is over it, the list keeps its order (Wh.people)
local area = CreateFrame("Frame", "EnchSellerHelperWhisperRows", body)
area:SetPoint("TOPLEFT", 12, ROWS_Y)
area:SetSize(WIDTH - 24, ROWS * ROW_H)
ui.area = area

panel:SetScript("OnMouseWheel", function(_, delta)
	ui.offset = math.max(0, math.min(math.max(0, #ui.list - ROWS), ui.offset - delta * 3))
	Wh.refresh()
end)

-- where someone was seen last (near, say, who)
local function LastSource(p)
	local best, at
	for source, t in pairs(p.seen) do
		if not at or t > at then best, at = source, t end
	end
	return best
end

-- the people in the panel's order: not whispered first, then nameplate up, then most recently seen
-- (0.25.0) true when someone is in the level filter's range (or it is off, or their level is not known)
function Wh.levelOK(p)
	local db = ESH.db
	if not (db and db.levelFilter) then return true end
	local l = tonumber(p.level)
	if not l or l <= 0 then return true end
	return l >= (tonumber(db.levelMin) or 1) and l <= (tonumber(db.levelMax) or 999)
end

-- The people on the list, in its order, and how many the level filter leaves out (0.36.0: then how many the class
-- filter leaves out). (0.33.0) While the mouse is over
-- the names (and not fresh), the order shown last is kept: those already there keep their places, newcomers go after
-- them in the usual order.
function Wh.people(fresh)
	local list, out, outClass = {}, 0, 0
	for _, p in ipairs(ESH.Nearby.list()) do
		if not Wh.levelOK(p) then out = out + 1
		elseif not Wh.classOK(p) then outClass = outClass + 1
		else list[#list + 1] = p end
	end
	local checked = {}
	for _, p in ipairs(list) do checked[p] = Wh.checked(p.key) and true or false end
	local hold = not fresh and panel:IsShown() and ui.area:IsMouseOver() and ui.order
	table.sort(list, function(a, b)
		if hold then
			local ia, ib = hold[a.key], hold[b.key]
			if ia and ib then return ia < ib end
			if ia or ib then return ia ~= nil end
		end
		if checked[a] ~= checked[b] then return not checked[a] end
		if (a.near or false) ~= (b.near or false) then return a.near and true or false end
		if (a.last or 0) ~= (b.last or 0) then return (a.last or 0) > (b.last or 0) end
		return a.key < b.key
	end)
	if not fresh then
		ui.order = {}
		for i, p in ipairs(list) do ui.order[p.key] = i end
	end
	return list, out, outClass
end

-- (0.33.0) The one Whisper next whispers: the first person on the list (the usual order, the level filter applied)
-- without a check.
function Wh.nextPerson()
	for _, p in ipairs((Wh.people(true))) do
		if not Wh.checked(p.key) then return p end
	end
end

-- (0.33.0) Whisper next's click: whispers that person, as a click on their name. Returns true when it went out.
function Wh.whisperNext()
	local now = GetTime()
	if Wh.nextAt and now < Wh.nextAt then return false, "double click" end
	local p = Wh.nextPerson()
	if not p then
		ESH.print("Nobody on the whisper list is left without a check.")
		return false, "nobody"
	end
	local ok, why = Wh.whisper(p.name)
	if ok then Wh.nextAt = now + Wh.NEXT_GAP end
	return ok, why
end

-- (0.33.0) The key binding's toggle: opens the whisper list (for what was picked last, else the ticked list), or
-- closes it.
function Wh.toggle()
	if panel:IsShown() then Wh.close() return end
	Wh.open(Wh.recipeID)
end

function Wh.refresh()
	if not (ESH.db and panel:IsShown()) then return end
	local id = Wh.picked()
	local sends = (id == ESH.LIST and ESH.label(id)) or (id and ESH.Enchants.get(id) and ESH.Enchants.link(id))
		or (ESH.priceOf(id) and ESH.Enchants.get(ESH.priceOf(id)) and (ESH.Enchants.link(ESH.priceOf(id)) .. " (price line)"))
	-- (0.20.0) the classes with a whisper of their own, when the ticked list (or nothing) is picked
	local classes = {}
	if (id == nil or id == ESH.LIST) and ESH.Classes then
		for _, c in ipairs(ESH.Classes.list()) do if ESH.Classes.whisperFor(c.file) then classes[#classes + 1] = c.name end end
	end
	if (id == nil or id == ESH.LIST) and ESH.Auto and ESH.Auto.on() then
		sends, classes = "your auto line (auto mode: fitted to each person's class)", {} -- (0.51.0)
	end
	if #classes > 0 then
		local own = table.concat(classes, ", ") .. ": their own"
		sends = ((id == ESH.LIST and #ESH.Enchants.tickedIDs() > 0) and (sends .. "; ") or "") .. own
	end
	ui.enchant.text:SetText("Sends: " .. (sends or "|cffff6060pick an enchant|r"))
	local wait = ESH.Nearby.whoWait()
	ui.scan:SetEnabled(wait <= 0)
	ui.scan:SetText(ESH.Nearby.whoPending and "Scanning..." or "Scan zone")

	ui.level:SetChecked(ESH.db.levelFilter and true or false)
	if not ui.levelMin:HasFocus() then ui.levelMin:SetText(tostring(ESH.db.levelMin)) end
	if not ui.levelMax:HasFocus() then ui.levelMax:SetText(tostring(ESH.db.levelMax)) end
	ui.levelMin:SetAlpha(ESH.db.levelFilter and 1 or 0.5)
	ui.levelMax:SetAlpha(ESH.db.levelFilter and 1 or 0.5)

	-- (0.36.0) the class filter's buttons, lit when picked. (0.37.1) Forever's nine classes (Wh.FOREVER_CLASSES), not
	-- the game's class list: the owner saw no Druid when it came from GetNumClasses / GetClassInfo.
	local shown = {}
	for _, b in ipairs(ui.classButtons) do
		if Wh.FOREVER_CLASSES[b.file] then shown[#shown + 1] = b else b:Hide() end
	end
	local w = math.max(20, math.min(30, math.floor((WIDTH - 24 - 32) / math.max(1, #shown)) - 2))
	local filterOn = Wh.classFilterOn()
	for i, b in ipairs(shown) do
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", 12 + (i - 1) * (w + 2), -100)
		b:SetWidth(w)
		local r, g, bl = ClassColor(b.file)
		local lit = ESH.db.classFilter[b.file]
		local dim = (filterOn and not lit) and 0.35 or 1
		b:SetText(("|cff%02x%02x%02x%s|r"):format(r * 255 * dim, g * 255 * dim, bl * 255 * dim, Wh.classCode(b.file)))
		b:SetAlpha((filterOn and not lit) and 0.6 or 1)
		b:Show()
	end
	ui.classAll:ClearAllPoints()
	ui.classAll:SetPoint("TOPLEFT", 12 + #shown * (w + 2) + 2, -100)
	ui.classAll:SetEnabled(filterOn)

	local list, outside, outClass = Wh.people()
	ui.list = list
	ui.offset = math.max(0, math.min(ui.offset, math.max(0, #list - ROWS)))
	local done = 0
	for _, p in ipairs(list) do if Wh.checked(p.key) then done = done + 1 end end
	local hidden = (outside > 0 and (", %d outside the levels"):format(outside) or "") .. ((outClass or 0) > 0 and (", %d other classes"):format(outClass) or "")
	local more = #list > ROWS and (" Showing %d-%d, scroll for more."):format(ui.offset + 1, math.min(#list, ui.offset + ROWS)) or " Click a name to whisper."
	ui.count:SetText(("%d around you%s, %d checked off.%s"):format(#list, hidden, done, more))
	local nextP = Wh.nextPerson()
	ui.next:SetEnabled(nextP ~= nil)
	ui.empty:SetShown(#list == 0)
	if #list == 0 and (outClass or 0) > 0 then
		ui.empty:SetText(("Nobody of the classes picked around you (%d of other classes). Click All to see every class."):format(outClass))
	elseif #list == 0 and outside > 0 then
		ui.empty:SetText(("Nobody in levels %d to %d around you (%d outside them). Untick Only levels to see everyone."):format(ESH.db.levelMin, ESH.db.levelMax, outside))
	else
		ui.empty:SetText(Wh.EMPTY)
	end

	local now = GetTime()
	for i, row in ipairs(ui.rows) do
		local p = list[ui.offset + i]
		row.person = p
		row.nextBand:SetShown(p ~= nil and p == nextP)
		if p then
			local rec = Wh.checked(p.key)
			row.check:SetShown(rec ~= nil)
			row.nameText:SetText(p.name)
			row.levelText:SetText(Wh.levelText(p.level))
			local dim = rec and 0.55 or 0.9
			row.levelText:SetTextColor(dim, dim, dim)
			local r, g, b = ClassColor(p.class)
			if rec then r, g, b = r * 0.55, g * 0.55, b * 0.55 end
			row.nameText:SetTextColor(r, g, b)
			row.classText:SetText(Wh.classCode(p.class))
			row.classText:SetTextColor(r, g, b)
			local seen = p.near and "nearby" or ((ESH.Nearby.SOURCES[LastSource(p)] or "seen") .. " " .. ESH.ago(now - (p.last or now)))
			row.info:SetText(rec and ((rec.traded and "traded " or "whispered ") .. ESH.ago(time() - rec.t)) or seen)
			row:Show()
		else
			row:Hide()
		end
	end
end
table.insert(ESH.refreshers, Wh.refresh)

do -- the ages in the list move on, and new people come in: redraw a couple of times a second while open
	local nextAt = 0
	panel:SetScript("OnUpdate", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		local now = GetTime()
		if now < nextAt then return end
		nextAt = now + 0.5
		Wh.refresh()
	end)
end
panel:SetScript("OnHide", function() ask:Hide(); ESH.Window.refresh() end)

-- Opens the panel for an enchant (from its Whisper button), or for the ticked list (ESH.LIST).
function Wh.open(recipeID)
	if recipeID then Wh.recipeID = recipeID end
	if not main:IsShown() then ESH.Window.show() end
	panel:Show()
	ESH.syncCollapsed(panel)
	Wh.refresh()
	ESH.Window.refresh()
end
function Wh.close() panel:Hide() end
-- (0.69.0, S30) the Whisper buttons: a second click on the same one closes the list; another enchant's switches it
function Wh.toggleFor(recipeID)
	if panel:IsShown() and (recipeID == nil or Wh.recipeID == recipeID) then Wh.close() else Wh.open(recipeID) end
end
function Wh.isOpen() return panel:IsShown() and true or false end
