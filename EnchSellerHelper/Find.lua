--[[
	Ench Seller Helper  -  the finder (0.15.0): a box that pops up when someone answers your offer, with a Find button
	that targets them and pings them, so you can see where they stand.

	* An answer is a whisper (CHAT_MSG_WHISPER) from someone with a whisper check (Whisper.checked: you whispered them
	  an offer and the check has not run out), or from anyone within F.POST_MINUTES of a Say, Yell or Trade post the
	  addon sent (ESH.lastSent), or (0.32.1) from someone you sent any whisper to in the last F.TOLD_MINUTES, or (0.32.0) from anyone at all while the main window is open. db.findPopup turns it off. Whispers are not "near you": nobody is added to the whisper
	  list by one.
	* (0.91.0) Someone you whispered who opens a trade with you, or you with them, counts too (F.onTrade).
	* Up to F.ROWS answers, newest on top; someone who whispers again moves to the top with their newest line.
	* Find is a secure button (the forever branch's SecureActionButtonTemplate, type "macro", its "macrotext" run by
	  C_Macro.RunMacroText, SecureTemplates.lua): an addon may not target anyone itself, but a click on such a button
	  runs these slash commands as a macro would (F.macro):
	      /cleartarget
	      /targetexact Name
	      /tm [@target,exists] !1           (db.findMark: the star over them; "!" never takes a star off)
	      /ping [@target,exists] 3          (On My Way; a number, so it does not depend on the client's language)
	  That is the "/tar Name, then press the ping key" trick in one click. All four are in the forever branch's own
	  SlashCommands.lua (/ping in Mainline/SlashCommandsOverrides.lua, through C_Ping.SendMacroPing), allowed in the
	  Standard game mode and loaded for Forever (Blizzard_PingUI loads for the mainline family). /targetexact never
	  picks a look-alike name the way /tar can, and it only finds someone the game has in sight; the target is cleared
	  first, so when they are not near nobody else gets pinged or starred. A ping and a star show to you and your
	  group only. Whether the server lets you ping or mark with no group is not in the client's code: check in game.
	  The button acts on the mouse button's release (useOnKeyDown false), so its PostClick sees the result.
* (0.30.0) Whether the ping went out. /ping hands nothing back, but the game's own PingManager (Blizzard_PingUI/
  Blizzard_PingManager.lua, SendMacroPing -> SendPing) gets the result at once and, when it is not Success, shows
  the reason through C_PingSecure.DisplayError; PING_SYSTEM_ERROR (PingManagerDocumentation.lua, for every addon)
  carries that text. So: targeted and no PING_SYSTEM_ERROR during the click (or F.ERROR_SECONDS after it) = pinged;
  otherwise the row shows the game's reason, and how long the ping cooldown (C_Ping.GetCooldownInfo) still runs.
  Once someone is found their button reads Re-ping: every ping is one click (C_Ping.SendMacroPing is
  HasRestrictions, so no timer may ping again by itself). Not checked in game: that the event fires for a refused
  macro ping.
	* (0.31.0) F.test(person): the whisper list's Ping button puts someone in the box with no whisper, to try Find on.
* Reply opens your chat box with a whisper to them (ChatFrameUtil.SendTell): nothing is sent until you press Enter.
* (0.34.0) The owner's asks: what you gave them shows on the row ("Gave: ...", Given.lua). (0.39.0) Found from
  your trades only, the owner's call: no Gave button; a right-click on the Gave line opens the Gave box to correct it. Under it, a Cast button for each enchant (up to 3) your whisper to them linked
  (F.offered: the ids the last whisper you sent them carried, typed or the addon's, from CHAT_MSG_WHISPER_INFORM,
  else the whisper check's ids). Cast is Enchants.cast, the main window's Cast: a plain button, since CraftRecipe is
  not restricted, so the row's buttons stay usable and nothing secure is added.
	* In combat the game locks secure buttons and the frames that hold them (no attribute, show, hide or size changes
	  from an addon). Answers that come in then are said in chat at once and laid out when combat ends; the box's
	  close buttons wait for the end of combat too.
]]

local ESH = _G.EnchSellerHelper
local F = {}
ESH.Find = F
local Tip, Button = ESH.tip, ESH.button

F.ROWS = 4
F.POST_MINUTES = 10 -- a whisper this soon after a Say, Yell or Trade post counts as an answer to it
F.TOLD_MINUTES = 30 -- (0.32.1) a whisper this soon after any whisper you sent them (typed by hand too) is an answer
F.told = {}         -- [key] = time() of your last whisper to them (CHAT_MSG_WHISPER_INFORM)
F.MARK = 1          -- the star
F.PING = "3"        -- /ping's "On My Way" (SlashCommandsOverrides.lua: "3" = Enum.PingSubjectType.OnMyWay)
F.ERROR_SECONDS = 2 -- a PING_SYSTEM_ERROR this soon after a Find click belongs to that click
F.list = {}         -- { key, name, short, text, why, class, at, found, pings, pingError, pingRetry }

local WIDTH, ROW_H, TOP = 520, 106, -30 -- (0.34.0: 40 wider for Gave, 40 taller for the Gave line and Cast buttons;
                                        -- 0.63.0: 100 wider, so three Cast buttons with their skill-up arrows fit;
                                        -- 0.77.0: 14 taller, for the cost and count under each Cast button)
F.CASTS = 3         -- (0.34.0) Cast buttons per row
F.CAST_W, F.CAST_X, F.CAST_GAP = 150, 34, 4 -- (0.63.0) each Cast button's width, the first one's x, the gap between
F.toldIDs = {}      -- (0.34.0) [key] = the enchants (ids) your whispers to them linked, newest offer first (F.offer)
local KIND_NAME = { SAY = "/say", YELL = "yell", TRADE = "Trade" }

local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end
local function Locked() return InCombatLockdown and InCombatLockdown() end

-------------------------------------------------------------------------------
-- Who is answering
-------------------------------------------------------------------------------

-- Why a whisper from this key counts as an answer (the text the box shows), or nil when it does not.
function F.why(key)
	local rec = ESH.Whisper and ESH.Whisper.checked(key)
	-- (0.23.0) a check from a trade alone (never whispered) is no offer to answer
	if rec and (rec.n or 1) > 0 then return "answered your whisper" .. (rec.enchant and (" (" .. rec.enchant .. ")") or "") end
	local told = F.told[key]
	if told and time() - told <= F.TOLD_MINUTES * 60 then return "answered your whisper" end
	local at, kind
	for k in pairs(KIND_NAME) do
		local t = ESH.lastSent[k]
		if t and (not at or t > at) then at, kind = t, k end
	end
	if at and time() - at <= F.POST_MINUTES * 60 then return ("answered your %s post"):format(KIND_NAME[kind]) end
	-- (0.32.0) the owner's rule: while the main window is open (you are selling), every whisper counts
	local win = ESH.Window and ESH.Window.frame
	if win and win:IsShown() then return "whispered you" end
	return nil
end

-- The slash commands the Find button runs for this name.
-- (0.31.1) Forever has surnames: UnitName gives name, surname (Blizzard_FrameXMLUtil/Camelot/NameUtil.lua), the
-- nameplate shows "Pub Axe", and the addon keeps them as "Pub-Axe" (the form a whisper takes). /targetexact Pub-Axe
-- finds nobody (the owner's screenshot, 0.31.0), so someone with a surname is tried as "Pub Axe" first, then
-- "Pub-Axe", then "Pub"; each later try only when nothing is targeted yet. Which form the game takes is not known.
function F.macro(name)
	local lines = { "/cleartarget" }
	local first, sur = name:match("^([^%-]+)%-(.+)$")
	if first then
		lines[#lines + 1] = "/targetexact " .. first .. " " .. sur
		lines[#lines + 1] = "/targetexact [noexists] " .. name
		lines[#lines + 1] = "/targetexact [noexists] " .. first
	else
		lines[#lines + 1] = "/targetexact " .. name
	end
	if ESH.db and ESH.db.findMark then lines[#lines + 1] = "/tm [@target,exists] !" .. F.MARK end
	lines[#lines + 1] = "/ping [@target,exists] " .. F.PING
	return table.concat(lines, "\n")
end

-- (0.71.0, the owner's ask) "On my way to you!": the whisper to someone Find has just found (targeted, so in
-- sight), sent from the Find button's PostClick, which is still inside the click (C_ChatInfo.SendChatMessage is
-- HasRestrictions; the Trade button's thank-you goes the same way, Given.lua). Once per person in the box (a.told:
-- Re-ping never whispers again), never to someone the whisper list's Ping button put there (a.test: they were never
-- whispered and asked for nothing), and not when db.findOmw is off or db.findOmwLine is empty. A refused ping
-- still whispers: they are in sight and you are on your way. Returns true when the line went out.
F.omw = {} -- [key] = time() the line went to them: someone who drops out of the box and answers again is not told twice
F.OMW_MINUTES = 30
local function Tell(a, line)
	line = ESH.trim(line or "")
	if line == "" then return false end
	if #line > ESH.MAX_CHAT then line = line:sub(1, ESH.MAX_CHAT) end
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage
	if not send then return false end
	send(line, "WHISPER", nil, a.name)
	a.told, F.omw[a.key] = true, time()
	if ESH.Log then ESH.Log.sent("WHISPER", line, a.name) end
	return true
end
function F.onMyWay(a)
	if not (a and a.name and ESH.db) then return false end
	-- (0.72.0) someone whose party invite was declined (F.onInvite) is told so by the first Find click, in sight
	-- or not, whatever they were told before: db.findInviteLine instead of the plain line, once per invite
	if a.invite and not a.inviteTold then
		a.inviteTold = true
		return Tell(a, ESH.db.findInviteLine)
	end
	if not (a.found and ESH.db.findOmw) or a.test or a.told then return false end
	local at = F.omw[a.key]
	if at and time() - at <= F.OMW_MINUTES * 60 then a.told = true return false end
	return Tell(a, ESH.db.findOmwLine)
end

-- (0.72.0, the owner's ask) Someone you whispered invites you to a party: decline it, and put them on top of the
-- answers box, where one Find click whispers them db.findInviteLine and pings them. Only the decline can go by
-- itself: C_ChatInfo.SendChatMessage and C_Ping.SendMacroPing are HasRestrictions, and targeting takes the secure
-- button. DeclineGroup is the plain global the game's own PARTY_INVITE pop-up calls (Blizzard_StaticPopup_Game/
-- GameDialogDefs.lua, forever branch; not in the API documentation, so no restriction is listed): not seen in
-- game from an addon. The pop-up is hidden now and on the next frame, in case the game shows it after this handler.
-- "Someone you whispered": a whisper check with a whisper in it, or any whisper from you in TOLD_MINUTES.
function F.whispered(key)
	local rec = key and ESH.Whisper and ESH.Whisper.checked(key)
	if rec and (rec.n or 1) > 0 then return true end
	local told = key and F.told[key]
	return told ~= nil and time() - told <= F.TOLD_MINUTES * 60
end
function F.onInvite(name, guid)
	if not (ESH.db and ESH.db.findInvite) then return false end
	local key, full = ESH.Nearby.key(Plain(name))
	if not key or key == ESH.Nearby.selfKey() or not F.whispered(key) then return false end
	if not DeclineGroup then return false end
	DeclineGroup()
	local function Hide() if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end end
	Hide()
	if C_Timer and C_Timer.After then C_Timer.After(0, Hide) end
	F.add(key, full, nil, "invited you: declined. Click Find to tell them and ping", ESH.Nearby.classFromGUID and ESH.Nearby.classFromGUID(Plain(guid)) or nil)
	if F.list[1] and F.list[1].key == key then F.list[1].invite = true end
	ESH.print("Declined %s's party invite. Click Find in the answers box to tell them and ping them.", full)
	if ESH.Log then ESH.Log.add("invite", "Declined %s's party invite", tostring(full)) end
	return true
end

-- (0.65.0, the owner's ask) The Trade button's slash commands: target them as Find does (no star, no ping), then
-- /trade, the game's own command (Blizzard_ChatFrameBase/Shared/SlashCommands.lua, forever branch: InitiateTrade
-- on your target). The game says "too far away" itself when they are out of trade range.
function F.tradeMacro(name)
	local lines = {}
	for line in (F.macro(name) .. "\n"):gmatch("(.-)\n") do
		if not line:find("^/tm") and not line:find("^/ping") then lines[#lines + 1] = line end
	end
	lines[#lines + 1] = "/trade"
	return table.concat(lines, "\n")
end

-- (0.65.0) A unit token for someone in the box, when the game has them in sight now: your target, the player under
-- your mouse, or a nameplate (friendly nameplates on). nil when none.
function F.unitFor(key)
	if not key then return nil end
	local function Is(u) return UnitExists(u) and ESH.Nearby.key(UnitName(u)) == key end
	if Is("target") then return "target" end
	if Is("mouseover") then return "mouseover" end
	for i = 1, 40 do
		local u = "nameplate" .. i
		if Is(u) then return u end
	end
	return nil
end

-- (0.65.0) Whether they are in trade range now: true, false, or nil when the game does not have them in sight.
-- [doc] CheckInteractDistance(unit, distIndex) in the forever branch's PlayerScriptDocumentation.lua, no
-- HasRestrictions; index 2 is the trade distance (general knowledge, unchecked for Forever). Some clients refuse it
-- in combat, so it is called through pcall and reads "not known" then.
F.TRADE_DIST = 2
function F.inTradeRange(key)
	local u = F.unitFor(key)
	if not u or not CheckInteractDistance then return nil end
	local ok, near = pcall(CheckInteractDistance, u, F.TRADE_DIST)
	if not ok then return nil end
	near = Plain(near)
	if near == nil then return nil end
	return near and true or false
end

-------------------------------------------------------------------------------
-- The box
-------------------------------------------------------------------------------

local frame = CreateFrame("Frame", "EnchSellerHelperFindFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, -TOP + ROW_H + 8)
frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
frame:SetFrameStrata("DIALOG")
frame:SetToplevel(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)
frame:SetScript("OnDragStart", function(self) if not Locked() then self:StartMoving() end end)
frame:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local point, _, relPoint, x, y = self:GetPoint(1)
	if ESH.db then ESH.db.findPos = { point, relPoint, x, y } end
end)
frame:Hide()
ESH.backdrop(frame)
F.frame = frame
frame.placesItself = true -- (0.60.0) it keeps its own place (db.findPos), see F.open
frame.secureInside = true -- (0.60.0) no folding in combat (ESH.setCollapsed)
table.insert(ESH.EXTRA_WINDOWS, "EnchSellerHelperFindFrame")
-- (0.60.0) everything but the title bar, so the box folds like the others (S11)
local body = CreateFrame("Frame", "EnchSellerHelperFindFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetPoint("BOTTOMRIGHT")
-- (0.60.0, S21: wow_addon_notes WOW-ADDON-QUICKSTART.md 11, "Escape") Escape closes the box too. It holds secure
-- buttons, so it cannot be in UISpecialFrames (the game would hide it in combat and refuse): a stand-in is, shown and
-- hidden with it. Escape hides the stand-in; its OnHide closes the box out of combat, and in combat shows itself
-- again so that the next Escape after the fight still works.
local standIn = CreateFrame("Frame", "EnchSellerHelperFindEscape", UIParent)
standIn:Hide()
standIn.isStandIn = true
F.standIn = standIn
frame:HookScript("OnShow", function() standIn:Show() end)
frame:HookScript("OnHide", function() standIn:Hide() end)
standIn:SetScript("OnHide", function(self)
	if not frame:IsShown() then return end
	if Locked() then self:Show() else frame:Hide() end
end)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperFindEscape") end
local ui = { rows = {} }
F.ui = ui

local function Close()
	if Locked() then
		F.hideAfterCombat = true
		ESH.print("The answers box closes when combat ends (the game locks it in combat).")
		return
	end
	frame:Hide()
end
F.close = Close

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Answers to your offer")
	ui.title = title
	local close = CreateFrame("Button", "EnchSellerHelperFindClose", frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", Close)
	ESH.collapsible(frame, body, -TOP + ROW_H + 8)
	-- (0.63.0) the box opened by hand with nobody in it
	local empty = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	empty:SetPoint("TOPLEFT", 12, TOP - 4)
	empty:SetPoint("RIGHT", body, "RIGHT", -12, 0)
	empty:SetJustifyH("LEFT")
	empty:SetText("Nobody has answered your offers yet. Whoever whispers you back shows up here, with Find, Reply and Cast; the box opens by itself when someone does.")
	empty:Hide()
	ui.empty = empty
end

-- the texts of a row (safe in combat: font strings only)
local function Paint(row)
	local a = row.answer
	if not a then return end
	local p = ESH.Nearby.people[a.key]
	local class = a.class or (p and p.class)
	local c = class and ((C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
	local hex = (type(c) == "table" and c.r) and ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) or "|cffffffff"
	local level = ESH.Whisper.levelText(p and p.level)
	row.name:SetText(hex .. a.name .. "|r" .. (level ~= "" and ("  |cffccccccLevel " .. level .. "|r") or ""))
	local status = ""
	if a.found == true and a.pingError then
		local wait = a.pingRetry and math.ceil(a.pingRetry - GetTime()) or 0
		status = ("|cffffd040Targeted, but the ping was refused%s%s|r  "):format(
			a.pingError ~= "" and (": " .. a.pingError) or ".", wait > 0 and (" Again in " .. wait .. "s.") or " Click Re-ping.")
	elseif a.found == true then
		status = ("|cff40ff40Found: targeted and pinged%s.|r  "):format((a.pings or 0) > 1 and (" " .. a.pings .. " times") or "")
	elseif a.found == false then status = "|cffff8040Not in sight: they need to be near you.|r  " end
	row.why:SetText(status .. a.why .. ", " .. ESH.ago(time() - a.at))
	row.said:SetText(a.text and ('"' .. a.text .. '"') or "")
	-- (0.34.0) what you gave them, and a Cast button for each enchant you offered them (plain buttons: fine in combat)
	local gave = ESH.Given and ESH.Given.text(a.key)
	row.gaveText:SetText(gave and ("|cff66ccffGave: " .. gave .. "|r") or "|cff777777Gave: nothing yet (found from your trades)|r")
	local ids = F.offered(a.key)
	local slots = ESH.Given and ESH.Given.itemSlots(a.key) -- (0.81.0) what their item in the trade window takes
	for i, b in ipairs(row.casts) do
		local id = ids[i]
		local e = id and ESH.Enchants.get(id)
		b.id = e and id or nil
		if e then
			-- (0.81.0, the owner's ask) green while the item they put in the trade window takes this enchant
			b.fits = slots ~= nil and ESH.Given.fits(slots, id)
			b.fitGlow:SetShown(b.fits)
			b:SetText((b.fits and "|cff40ff40" or (ESH.Given and ESH.Given.has(a.key, id)) and "|cff66ccff" or "") .. (ESH.Given and ESH.Given.short(e.name) or e.name))
			-- (0.63.0, the owner's ask) the skill-up arrow, as the main window shows it, left of the name; the name
			-- stays inside the button (cut with "..." when too long) so the buttons never run into each other
			ESH.paintSkill(b.skill, id)
			local fs = b.GetFontString and b:GetFontString()
			if fs then
				fs:ClearAllPoints()
				fs:SetPoint("LEFT", b, "LEFT", b.skill:IsShown() and 30 or 8, 0)
				fs:SetPoint("RIGHT", b, "RIGHT", -6, 0)
				fs:SetJustifyH("LEFT")
				fs:SetWordWrap(false)
			end
			b.cost:SetText(ESH.Pricing.costAndCount(id)) -- (0.77.0)
			b.cost:Show()
			b:Show()
		else
			b.fits = false
			b.fitGlow:Hide()
			b.cost:Hide()
			b:Hide()
		end
	end
	row.castLabel:SetText(#ids > 0 and "Cast:" or "|cff777777No enchant offered to them by whisper.|r")
end
F.paintRow = Paint
function F.paint() for _, row in ipairs(ui.rows) do Paint(row) end end

-- (0.78.0, the owner's ask: "always keep all 3 enchants visible") A whisper to someone that links enchants (ids).
-- Before, those replaced what you had offered, so the thank-you after a sale left only the enchant just given.
-- Now an offer goes in front and what you offered before fills the row up to F.CASTS; a line that only names
-- enchants already on the buttons changes nothing. thanks: the thank-you, whose enchants only take a free place.
function F.offer(key, ids, thanks)
	if not key or #ids == 0 then return end
	local old = F.offered(key)
	local shown, new = {}, false
	for i = 1, math.min(#old, F.CASTS) do shown[old[i]] = true end
	for _, id in ipairs(ids) do if not shown[id] then new = true end end
	if not new then return end
	local first, second = ids, old
	if thanks then first, second = old, ids end
	local out, has = {}, {}
	for _, id in ipairs(first) do if not has[id] then has[id] = true; out[#out + 1] = id end end
	for _, id in ipairs(second) do
		if #out >= F.CASTS then break end
		if not has[id] then has[id] = true; out[#out + 1] = id end
	end
	F.toldIDs[key] = out
end
F.thanksAt = {} -- [key] = GetTime() the thank-you went to them (Given.sendThanks), so its echo is known for one
F.THANKS_SECONDS = 10

-- (0.34.0) The enchants offered to someone: those the last whisper you sent them linked (this session), else those
-- the addon's whisper to them linked (kept with the whisper check).
function F.offered(key)
	local ids = key and F.toldIDs[key]
	if ids and #ids > 0 then return ids end
	local rec = key and ESH.char and ESH.char.whispered[key]
	if type(rec) == "table" and type(rec.ids) == "table" then return rec.ids end
	return {}
end

-- the Find button's label: Re-ping once they were found. Not in combat (a secure button), layout does it after.
local function Label(row)
	if Locked() then F.layoutAfterCombat = true return end
	row.find:SetText((row.answer and row.answer.found) and "Re-ping" or "Find")
end

for i = 1, F.ROWS do
	local row = CreateFrame("Frame", "EnchSellerHelperFindRow" .. i, body)
	row:SetSize(WIDTH - 24, ROW_H)
	row:SetPoint("TOPLEFT", 12, TOP - (i - 1) * ROW_H)
	row:Hide()

	local name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	name:SetPoint("TOPLEFT", 0, -2)
	name:SetPoint("RIGHT", row, "RIGHT", -210, 0) -- (0.65.0: 60 more, the Trade button)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	row.name = name
	local why = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	why:SetPoint("TOPLEFT", 0, -20)
	why:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	why:SetJustifyH("LEFT")
	why:SetWordWrap(false)
	row.why = why
	local said = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	said:SetPoint("TOPLEFT", 0, -34)
	said:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	said:SetJustifyH("LEFT")
	said:SetWordWrap(false)
	row.said = said
	-- (0.34.0) what you gave them, then the Cast buttons
	local gaveText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	gaveText:SetPoint("TOPLEFT", 0, -50)
	gaveText:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	gaveText:SetJustifyH("LEFT")
	gaveText:SetWordWrap(false)
	row.gaveText = gaveText
	local castLabel = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	castLabel:SetPoint("TOPLEFT", 0, -70)
	row.castLabel = castLabel
	row.casts = {}
	for c = 1, F.CASTS do
		local b = Button(row, "", F.CAST_W, ("EnchSellerHelperFindCast%d_%d"):format(i, c))
		b:SetNormalFontObject("GameFontNormalSmall")
		b:SetHighlightFontObject("GameFontHighlightSmall")
		b:SetPoint("TOPLEFT", F.CAST_X + (c - 1) * (F.CAST_W + F.CAST_GAP), -66)
		-- (0.63.0) the skill-up arrow at the button's left (ESH.makeSkill, as the Classes window)
		b.skill = ESH.makeSkill(b)
		b.skill:SetPoint("LEFT", b, "LEFT", 2, 0)
		b.skill:Hide()
		-- (0.77.0, the owner's ask) under the button: what one cast costs in materials, and how many you can make
		local cost = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		cost:SetPoint("TOPLEFT", F.CAST_X + (c - 1) * (F.CAST_W + F.CAST_GAP) + 8, -89)
		cost:SetWidth(F.CAST_W - 8)
		cost:SetJustifyH("LEFT")
		cost:SetWordWrap(false)
		cost:Hide()
		b.cost = cost
		-- (0.81.0) the green edge around it while their item takes it
		local glow = row:CreateTexture(nil, "BACKGROUND")
		glow:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
		glow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
		glow:SetColorTexture(0.2, 1, 0.2, 0.55)
		glow:Hide()
		b.fitGlow = glow
		b:SetScript("OnClick", function(self) if self.id then ESH.Enchants.cast(self.id) end end)
		Tip(b, function(self)
			local e = self.id and ESH.Enchants.get(self.id)
			if not e then return end
			local given = row.answer and ESH.Given and ESH.Given.has(row.answer.key, self.id)
			-- (0.63.0) the skill-up it gives now, in its colour
			local d = ESH.Enchants.skillUp(self.id)
			local look = d and ESH.Enchants.SKILL_UP[d]
			local skill = look and ("\n\n" .. ("|cff%02x%02x%02x"):format(look.rgb[1] * 255, look.rgb[2] * 255, look.rgb[3] * 255) .. look.what .. ".|r")
				or "\n\n|cff999999No skill-up from it now.|r"
			-- (0.77.0) the mat cost and your price, or why there is none
			local price, raw, pct = ESH.Pricing.price(self.id)
			local money = price and ("Materials for one cost %s; your price is %s (%s)."):format(ESH.Pricing.money(raw), ESH.Pricing.money(price), ESH.Pricing.cutNote(pct))
				or ("No cost: %s."):format(tostring(raw))
			local n = ESH.Enchants.count(self.id)
			skill = "\n\n" .. money .. (n and ("\nYou can make %d now."):format(n) or "\nOpen your Enchanting window once to count how many you can make.") .. skill
			return ("Casts %s, as Cast in the main window: the cursor then waits for the item, in your bags or the trade window's \"Will not be traded\" slot.%s\n\nYou offered it in your whisper to them.%s%s"):format(
				e.name, ESH.Enchants.windowOpen() and "" or " Enchanting is closed: Cast opens it, casts, and closes it again.",
				(self.fits and " |cff40ff40It goes on the item they put in the trade window.|r" or "") .. (given and " |cff66ccffMarked as given to them.|r" or ""), skill)
		end)
		b:Hide()
		row.casts[c] = b
	end

	-- every button is placed against the row itself: a secure button anchored to another frame would lock that frame too
	local dismiss = Button(row, "x", 22, "EnchSellerHelperFindDismiss" .. i)
	dismiss:SetPoint("TOPRIGHT", 0, 0)
	dismiss:SetScript("OnClick", function() F.dismiss(row.answer) end)
	Tip(dismiss, "Take them off this box.")

	local reply = Button(row, "Reply", 56, "EnchSellerHelperFindReply" .. i)
	reply:SetPoint("TOPRIGHT", -26, 0)
	reply:SetScript("OnClick", function()
		local a = row.answer
		if not a then return end
		if ChatFrameUtil and ChatFrameUtil.SendTell then ChatFrameUtil.SendTell(a.name)
		elseif ChatFrame_SendTell then ChatFrame_SendTell(a.name) end
	end)
	Tip(reply, "Opens your chat box to whisper them. Nothing is sent until you press Enter.")

	-- (0.39.0) the owner's call: no Gave button; what you gave them is detected from your trades (Given.lua). The
	-- "Gave:" line takes a right-click to correct it by hand (the Gave box).
	local gave = CreateFrame("Button", "EnchSellerHelperFindGave" .. i, row)
	gave:SetPoint("TOPLEFT", 0, -48)
	gave:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	gave:SetHeight(16)
	gave:RegisterForClicks("RightButtonUp")
	gave:SetScript("OnClick", function(self) local a = row.answer; if a and ESH.Given then ESH.Given.open(a.key, a.name, self) end end)
	Tip(gave, "What you gave them, found by itself: an enchant you cast into a trade with them is marked once the trade completes.\n\nRight-click to correct it by hand.")
	row.gave = gave

	local find = CreateFrame("Button", "EnchSellerHelperFind" .. i, row, "SecureActionButtonTemplate,UIPanelButtonTemplate")
	find:SetSize(56, 20)
	find:SetPoint("TOPRIGHT", -86, 0)
	find:SetText("Find")
	find:RegisterForClicks("LeftButtonUp")
	find:SetAttribute("type", "macro")
	find:SetAttribute("useOnKeyDown", false)
	find:SetScript("PreClick", function()
		local a = row.answer
		if not a then return end
		a.pingError, a.pingRetry = nil, nil
		F.clicked, F.clickedAt, F.inClick = a, GetTime(), true
	end)
	find:SetScript("PostClick", function()
		local a = row.answer
		F.inClick = nil
		if not a then return end
		local k = UnitExists("target") and ESH.Nearby.key(UnitName("target")) or nil
		a.found = (k ~= nil and k == a.key)
		if a.found and not a.pingError then a.pings = (a.pings or 0) + 1 end
		if not a.found then a.pingError, a.pingRetry = nil, nil end
		F.onMyWay(a)
		Label(row)
		Paint(row)
		if not a.found and k then
			ESH.print("Find targeted %s, not %s: the nearest match to the name. Reply and ask where they are.", UnitName("target") or "someone else", a.name)
		elseif not a.found then
			ESH.print("%s is not in sight. /targetexact only reaches someone near you; Reply and ask where they are.", a.name)
		end
	end)
	Tip(find, function()
		local a = row.answer
		return a and ("Targets %s and pings them%s, so you can see where they stand. They must be near enough to be in sight. The ping%s shows to you and your group only.\n\nClick again to ping again: each ping needs its own click. The row says when the game refused the ping, and why."):format(
			a.name, (ESH.db and ESH.db.findMark) and " and puts a star over them" or "", (ESH.db and ESH.db.findMark) and " and the star" or "")
	end)
	-- (0.65.0, the owner's ask) Trade: targets them and opens the trade window (secure, as Find). It lights up green
	-- while they are in trade range, and greys out while they are not or the game cannot see them (F.paintRange).
	local trade = CreateFrame("Button", "EnchSellerHelperFindTrade" .. i, row, "SecureActionButtonTemplate,UIPanelButtonTemplate")
	trade:SetSize(56, 20)
	trade:SetPoint("TOPRIGHT", -146, 0)
	trade:SetText("Trade")
	trade:RegisterForClicks("LeftButtonUp")
	trade:SetAttribute("type", "macro")
	trade:SetAttribute("useOnKeyDown", false)
	local glow = row:CreateTexture(nil, "BACKGROUND")
	glow:SetPoint("TOPLEFT", trade, "TOPLEFT", -3, 3)
	glow:SetPoint("BOTTOMRIGHT", trade, "BOTTOMRIGHT", 3, -3)
	glow:SetColorTexture(0.2, 1, 0.2, 0.55)
	glow:Hide()
	row.tradeGlow = glow
	Tip(trade, function()
		local a = row.answer
		if not a then return end
		local near = row.inRange
		return ("Targets %s and opens a trade with them (the game's /trade).\n\n%s"):format(a.name,
			near == true and "|cff40ff40In trade range now.|r"
			or near == false and "|cffff8040Not in trade range: get closer.|r"
			or "|cff999999Not in sight, so the range is not known: target them (Find) or turn on friendly nameplates.|r")
	end)
	row.trade = trade
	row.find, row.reply, row.dismiss = find, reply, dismiss
	ui.rows[i] = row
end

-- Puts the answers into the rows (their Find buttons' macros), sizes the box and shows or hides it. Not in combat:
-- then it waits for the end of combat.
-- (0.63.0) keep: the box stays open with nobody in it (opened by hand: the main window's Answers button, /esh answers)
function F.layout(keep)
	if Locked() then F.layoutAfterCombat = true return end
	local n = 0
	for i, row in ipairs(ui.rows) do
		local a = F.list[i]
		row.answer = a
		if a then
			n = n + 1
			row.find:SetAttribute("macrotext", F.macro(a.name))
			row.trade:SetAttribute("macrotext", F.tradeMacro(a.name))
			Label(row)
			row:Show()
			Paint(row)
		else
			row.find:SetAttribute("macrotext", nil)
			row.trade:SetAttribute("macrotext", nil)
			row:Hide()
		end
	end
	ESH.setFullHeight(frame, -TOP + math.max(n, 1) * ROW_H + 8)
	ui.empty:SetShown(n == 0)
	F.paintRange()
	if n == 0 and not keep then frame:Hide() end
end

function F.open()
	if ESH.paused then return end -- (0.61.0, S13)
	if Locked() then F.showAfterCombat = true return end
	-- (0.63.0) with nobody in it the box opens anyway (by hand), saying so, instead of a line in chat
	local pos = ESH.db and ESH.db.findPos
	if type(pos) == "table" and pos[1] then
		frame:ClearAllPoints()
		frame:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
	end
	F.layout(true)
	frame:Show()
	ESH.syncCollapsed(frame)
	if frame.Raise then frame:Raise() end
end
function F.toggle() if frame:IsShown() then Close() else F.open() end end

-- Someone answered: on top of the box (once each), and the box opens.
function F.add(key, name, text, why, class)
	for i = #F.list, 1, -1 do
		if F.list[i].key == key then table.remove(F.list, i) end
	end
	table.insert(F.list, 1, { key = key, name = name, text = text, why = why, class = class, at = time() })
	while #F.list > F.ROWS do table.remove(F.list) end
	if Locked() then
		ESH.print("%s %s. The answers box opens when combat ends.", name, why)
		F.showAfterCombat = true
		return
	end
	F.open()
end

-- (0.31.0) The whisper list's Ping button: someone from the list goes into the box to try Find on, with no whisper
-- sent and no whisper check made.
function F.test(p)
	if not (p and p.key and p.name) then return end
	F.add(p.key, p.name, nil, "added to test the ping", p.class)
	if F.list[1] and F.list[1].key == p.key then F.list[1].test = true end -- (0.71.0) Find does not whisper a test
end

function F.dismiss(a)
	for i = #F.list, 1, -1 do
		if F.list[i] == a then table.remove(F.list, i) end
	end
	F.layout()
end

ESH.on("CHAT_MSG_WHISPER", function(text, sender, _, _, _, _, _, _, _, _, _, guid)
	if not (ESH.db and ESH.db.findPopup) then return end
	local key, full = ESH.Nearby.key(sender)
	if not key or key == ESH.Nearby.selfKey() then return end
	local why = F.why(key)
	if not why then return end
	F.add(key, full, Plain(text), why, ESH.Nearby.classFromGUID and ESH.Nearby.classFromGUID(guid) or nil)
end)

-- (0.91.0, the owner's ask) Someone you whispered trades with you without whispering back: they go on top of the box
-- with the Cast buttons of what you offered them, as if they had answered. Any whisper of yours this session counts,
-- and one kept from before a /reload while its check has not run out. A row they already have keeps what they said.
function F.onTrade(key, name)
	if not (ESH.db and ESH.db.findPopup) or not key or key == ESH.Nearby.selfKey() then return end
	local rec = ESH.Whisper.checked(key)
	if not (F.told[key] or (rec and (rec.n or 1) > 0)) then return end -- (n 0: a check from a trade alone)
	local old
	for _, a in ipairs(F.list) do if a.key == key then old = a end end
	F.add(key, name, old and old.text, "is trading with you", old and old.class)
	local new = F.list[1]
	if old and new.key == key then
		new.found, new.pings, new.pingError, new.pingRetry = old.found, old.pings, old.pingError, old.pingRetry
		F.layout()
	end
end
ESH.on("TRADE_SHOW", function()
	local key, full = ESH.Nearby.key(UnitName("NPC"))
	F.onTrade(key, full)
end)

ESH.on("PARTY_INVITE_REQUEST", function(name, _, _, _, _, _, _, guid) F.onInvite(name, guid) end)

-- The game refused a ping (too many at once, pings turned off, ...): its text, for the row whose Find was just
-- clicked. It comes during the click; ERROR_SECONDS allows for one that comes a moment after.
ESH.on("PING_SYSTEM_ERROR", function(err)
	local a = F.clicked
	if not a or not F.clickedAt or GetTime() - F.clickedAt > F.ERROR_SECONDS then return end
	-- one that comes after the click: PostClick has counted that ping already
	if not F.inClick and a.found and not a.pingError and (a.pings or 0) > 0 then a.pings = a.pings - 1 end
	err = Plain(err)
	a.pingError = type(err) == "string" and err or ""
	local cd = C_Ping and C_Ping.GetCooldownInfo and C_Ping.GetCooldownInfo()
	local endMs = type(cd) == "table" and Plain(cd.endTimeMs) or nil
	a.pingRetry = (type(endMs) == "number" and endMs / 1000 > GetTime()) and endMs / 1000 or nil
	for _, row in ipairs(ui.rows) do if row.answer == a then Paint(row) end end
end)

-- (0.32.1) every whisper you send, the addon's or one typed by hand: their answer counts for TOLD_MINUTES
ESH.on("CHAT_MSG_WHISPER_INFORM", function(text, target)
	local key = ESH.Nearby.key(target)
	if key then
		F.told[key] = time()
		-- (0.34.0) the enchants it linked, for the Cast buttons (a line with none keeps what was offered before)
		local ids = ESH.linkIDs(Plain(text))
		local at = F.thanksAt[key]
		if #ids > 0 then
			F.thanksAt[key] = nil
			F.offer(key, ids, at ~= nil and GetTime() - at <= F.THANKS_SECONDS) -- (0.78.0)
		end
	end
end)

ESH.on("PLAYER_REGEN_ENABLED", function()
	local show, hide, lay = F.showAfterCombat, F.hideAfterCombat, F.layoutAfterCombat
	F.showAfterCombat, F.hideAfterCombat, F.layoutAfterCombat = nil, nil, nil
	if hide and not show then frame:Hide() return end
	if show then F.open() elseif lay then F.layout() end
end)

-- (0.65.0) the Trade buttons' light: green in trade range, grey text otherwise. Only textures and font strings
-- change, so it runs in combat too (a secure button may not be enabled or disabled then).
function F.paintRange()
	for _, row in ipairs(ui.rows) do
		local a = row.answer
		local near = nil
		if a then near = F.inTradeRange(a.key) end
		row.inRange = near
		row.tradeGlow:SetShown(near == true)
		local fs = row.trade.GetFontString and row.trade:GetFontString()
		if fs then
			if near == true then fs:SetTextColor(0.25, 1, 0.25) else fs:SetTextColor(0.5, 0.5, 0.5) end
		end
	end
end
do
	local wait = 0
	frame:HookScript("OnUpdate", function(_, elapsed)
		if ESH.paused then return end -- (S13: Pause.lua)
		wait = wait - (elapsed or 0)
		if wait > 0 then return end
		wait = 0.25
		F.paintRange()
	end)
end

-- names, levels and "x min ago" change while the box is up
table.insert(ESH.refreshers, function()
	if frame:IsShown() then for _, row in ipairs(ui.rows) do Paint(row) end end
end)
