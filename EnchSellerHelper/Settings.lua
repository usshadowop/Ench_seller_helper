--[[
	Ench Seller Helper  -  the settings window (0.10.0; loaded last, see the .toc): /esh settings, the Settings button
	in the main window, the cog in its title bar (0.12.0), or a right-click on the minimap button.

	* Open the whisper list with the window (db.openWhisper, off to start with): each time the main window opens, the
	  whisper list opens beside it (Window.show), for the enchant last picked for it, else the ticked list.
	* (0.15.0) The answers box (Find.lua): pop up when someone answers an offer (db.findPopup), and whether its Find
	  button also puts the star over them (db.findMark).
	* The settings the slash commands set, in one place: the minimap button (db.minimap.show, /esh minimap), how long
	  a whisper check lasts (db.forgetAfter, /esh forget), how long someone stays on the whisper list after they were
	  last seen (db.nearbyMinutes, /esh nearby), the channel the Trade buttons post in (db.tradeChannel,
	  /esh channel).
* (0.33.0) The window's size (db.scale, ESH.setScale, /esh scale): - and + in steps of 5%, from 70% to 150%; a
  click on the number puts it back to 100%. It sizes the main window, and so the whisper list that is part of it.
* (0.27.0) The universal cut (db.priceDefault, /esh pricepct): the percent over or under the raw mat cost for every
  enchant without one of its own, and (0.29.0) the price {cut} / [cut] put in a line (Pricing.lua).
	* A box keeps what is typed on Enter or when it loses focus; Escape puts back the saved value. A value that makes
	  no sense (letters, under the least allowed) is not kept: the box shows the saved one again.
	* The window folds to its title bar like the others (ESH.collapsible) and Escape closes it.
	* (0.11.0) Its title shows the version you are running. (0.60.0, S7) The only place it is shown: not the main
	  window, the Options page or the minimap button's tooltip any more.
	* (0.60.0, S5) A "?" help icon right of every option (Build's Help), with the same words as its tooltip.
	* (0.13.0) The same settings in the game's own Options, AddOns tab, under "Ench Seller Helper": a canvas panel
	  (S.panel), registered with Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory as the
	  forever branch's Blizzard_Settings.lua has them (Item Sniper registers its panel the same way). The Options
	  window parents the panel to its own area, shows it, and calls its OnRefresh (Blizzard_SettingsPanel.lua,
	  DisplayLayout). Its controls are a second set built by the same code (Build) as the window's; both act on the
	  same saved settings at once, and S.refresh redraws whichever is showing. There is no Apply: a change is kept as
	  it is made, as in the window. The Options window's Defaults button leaves these settings alone (no OnDefault).
]]

local ESH = _G.EnchSellerHelper
local S = {}
ESH.Settings = S
local Tip = ESH.tip

local WIDTH, HEIGHT = 560, 624 -- (0.92.2: 440 wide cut the longest options off, the owner's screenshot; 0.64.0: 28 more, Wave; 0.61.0: 28 more, Pause; 0.59.0: 28 more, Only in capital cities; 0.58.0: 28 more, Enchant requests; 0.53.0: 28 more, Feature explanations; 0.52.0: 28 more, Auto invite; 0.47.0: Price after each enchant moved to the main window's rows; 0.45.0: 28 more, for Price modifier; 0.33.0: 28 taller, for the window size; 0.41.0: 56 more, for the thank-you; 0.42.0: 28 more, the no-materials warning)

local frame = CreateFrame("Frame", "EnchSellerHelperSettingsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 100)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperSettingsFrame") end
S.frame = frame
frame.pauseExempt = true -- (0.61.0, S13) the one window that opens while paused
local body = CreateFrame("Frame", "EnchSellerHelperSettingsFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetPoint("BOTTOMRIGHT")
S.body = body

-- (0.62.0, S17: wow_addon_notes WOW-ADDON-QUICKSTART.md 11, "A window never runs off the screen") The options scroll:
-- they sit on a content frame inside a ScrollFrame, and the window is as tall as they are but at most MAX_SCREEN of
-- the screen's height (S.fit, on each open). The Options, AddOns page scrolls the same way.
S.MAX_SCREEN = 0.85
S.SCROLL_W = 30 -- the scroll bar's room on the right
-- a ScrollFrame on parent from y = top down to the bottom, and its content frame (width w)
local function Scroller(parent, name, top, w)
	local sf = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 0, top)
	sf:SetPoint("BOTTOMRIGHT", -S.SCROLL_W, 8)
	local content = CreateFrame("Frame", name .. "Content", sf)
	content:SetSize(w, 10)
	sf:SetScrollChild(content)
	return sf, content
end
local scroll, content = Scroller(body, "EnchSellerHelperSettingsScroll", -30, WIDTH - S.SCROLL_W)
S.scroll, S.content = scroll, content

-------------------------------------------------------------------------------
-- The controls, built once for the window and once for the Options panel
-------------------------------------------------------------------------------

-- Builds the settings' controls on parent, top down from y = top, each named prefix .. what it is. Returns the set:
-- checks, boxes, minimap (its tick box), channelStatus (the line under the channel box).
local function Build(parent, prefix, top)
	local set = { checks = {}, boxes = {}, helps = {} }

	-- (0.60.0, S5: wow_addon_notes OPTIONS-MENUS.md) the "?" help icon right of an option: Blizzard's round help icon,
	-- its tooltip the option's name and what it does (the same words as the option's own tooltip)
	local function Help(anchor, title, text)
		local b = CreateFrame("Button", nil, parent)
		b:SetSize(14, 14)
		b:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
		local t = b:CreateTexture(nil, "ARTWORK")
		t:SetAllPoints()
		t:SetTexture("Interface\\Common\\help-i")
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(title, 1, 0.82, 0)
			GameTooltip:AddLine(text, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		b.title, b.text = title, text
		set.helps[#set.helps + 1] = b
		return b
	end
	set.Help = Help

	-- a tick box with its text; get() says whether it is ticked, change(on) changes the setting
	local function Check(name, y, text, tip, get, change)
		local c = CreateFrame("CheckButton", prefix .. name, parent, "UICheckButtonTemplate")
		c:SetSize(24, 24)
		c:SetPoint("TOPLEFT", 12, y)
		c:SetScript("OnClick", function(self) change(self:GetChecked() and true or false); ESH.refresh() end)
		Tip(c, tip)
		local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint("LEFT", c, "RIGHT", 4, 0)
		label:SetText(text)
		c.label, c.get = label, get
		c.help = Help(label, (text:gsub("^%s*%.*%s*", "")), tip)
		set.checks[#set.checks + 1] = c
		return c
	end

	-- a box with text before and after it; get() gives the saved value as text, keep(text) keeps it when it makes sense
	local function Box(name, y, before, width, after, tip, get, keep, numeric, x, title) -- (0.90.0: x, title for the help)
		local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint("TOPLEFT", x or 16, y - 4)
		label:SetText(before)
		local e = CreateFrame("EditBox", prefix .. name, parent, "InputBoxTemplate")
		e:SetSize(width, 20)
		e:SetPoint("LEFT", label, "RIGHT", 10, 0)
		e:SetAutoFocus(false)
		if numeric and e.SetNumeric then e:SetNumeric(true) end
		local function Save(self)
			keep(ESH.trim(self:GetText()))
			self:SetText(get())
			self:SetCursorPosition(0)
			ESH.refresh()
		end
		e:SetScript("OnEnterPressed", function(self) Save(self); self:ClearFocus() end)
		e:SetScript("OnEditFocusLost", function(self) if ESH.db and self:GetText() ~= get() then Save(self) end; self:SetCursorPosition(0) end) -- (0.92.2: a long line shows from its start)
		e:SetScript("OnEscapePressed", function(self) self:SetText(get()); self:ClearFocus() end)
		Tip(e, tip)
		local rest = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		rest:SetPoint("LEFT", e, "RIGHT", 8, 0)
		rest:SetText(after)
		e.get = get
		e.help = Help(rest, title or before, tip)
		set.boxes[#set.boxes + 1] = e
		return e
	end

	-- (0.61.0, S13: wow_addon_notes research/OFF-SWITCH.md) Pause first, then the rest 28 lower
	set.pause = Check("Pause", top, "Pause Ench Seller Helper",
		"Ticked: the whole addon is off until you untick it. Nothing runs (no chat scanning for enchant requests, no auto invite, no AH scan, no thank-you whisper) and no window opens; the minimap button and /esh open these settings instead. No /reload needed either way. Same as /esh pause on or off.",
		function() return ESH.paused end,
		function(on) ESH.setPaused(on) end)
	top = top - 28

	Check("OpenWhisper", top, "Open the whisper list whenever the window opens",
		"Each time you open the Ench Seller Helper window (/esh or the minimap button), the whisper list opens beside it.",
		function() return ESH.db.openWhisper end,
		function(on) ESH.db.openWhisper = on end)

	set.minimap = Check("Minimap", top - 26, "Show the minimap button",
		"The Enchanting button on the edge of your minimap (same as /esh minimap on or off).",
		function() return ESH.Minimap and ESH.Minimap.db and ESH.Minimap.db() and ESH.Minimap.db().show end,
		function(on)
			if ESH.Minimap and ESH.Minimap.set then ESH.Minimap.set(on)
			elseif ESH.Minimap and ESH.Minimap.db and ESH.Minimap.db() then ESH.Minimap.db().show = on end
		end)

	-- (0.15.0) the answers box (Find.lua)
	Check("FindPopup", top - 52, "Pop up when someone answers your offer",
		"When someone you whispered an offer to whispers you back, or anyone whispers you within 10 minutes of a Say, Yell or Trade post, or anyone at all whispers you while the Ench Seller Helper window is open, a box shows them with Find (targets and pings them) and Reply. It also comes up when someone you whispered trades with you without answering, with the Cast buttons of what you offered them. /esh find opens it again.",
		function() return ESH.db.findPopup end,
		function(on) ESH.db.findPopup = on end)

	Check("FindMark", top - 78, "Find also puts a star over them",
		"The answers box's Find button also puts the star marker over the person it finds, so you can spot them in a crowd. You and your group see it.",
		function() return ESH.db.findMark end,
		function(on) ESH.db.findMark = on; if ESH.Find then ESH.Find.layout(true) end end)

	-- (0.71.0, the owner's ask) the whisper Find sends to someone it found (Find.onMyWay)
	Check("FindOmw", top - 104, "Find whispers them once it has found them",
		"When the answers box's Find button finds someone (targeted, so in sight), the same click whispers them the line below. Once per person: Re-ping does not whisper again. Nothing is sent when they are not in sight, or to someone the whisper list's Ping button put in the box.",
		function() return ESH.db.findOmw end,
		function(on) ESH.db.findOmw = on end)
	Box("FindOmwLine", top - 132, "Line", 430, "",
		"The whisper Find sends to someone it found. Empty: nothing is sent.",
		function() return tostring(ESH.db.findOmwLine or "") end,
		function(text) ESH.db.findOmwLine = text end)

	-- (0.72.0, the owner's ask) a party invite from someone you whispered (Find.onInvite)
	Check("FindInvite", top - 158, "Decline party invites from people I whispered",
		"When someone you whispered (their check still on, or any whisper from you in the last 30 minutes) invites you to a party, the invite is declined at once and they go on top of the answers box. Your click on Find there whispers them the line below and pings them. The game lets addons send chat and ping only from a click, so those two wait for that click. Invites from anyone else are left alone.",
		function() return ESH.db.findInvite end,
		function(on) ESH.db.findInvite = on end)
	Box("FindInviteLine", top - 186, "Line", 430, "",
		"The whisper Find sends to someone whose invite was declined. Empty: nothing is sent.",
		function() return tostring(ESH.db.findInviteLine or "") end,
		function(text) ESH.db.findInviteLine = text end)

	Box("Forget", top - 222, "Whisper checks last", 44, "minutes (0: until you clear them)",
		"How long a check stays beside someone you whispered. While it is there, whispering them again asks first. Same as /esh forget <minutes>.",
		function() return tostring(ESH.db.forgetAfter) end,
		function(text)
			local n = tonumber(text)
			if n and n >= 0 then ESH.db.forgetAfter = math.floor(n) end
		end, true)

	Box("Nearby", top - 250, "People stay on the whisper list", 44, "minutes after last seen",
		"How long someone stays on the whisper list after you last saw them (their nameplate, a /say, a zone scan). Same as /esh nearby <minutes>.",
		function() return tostring(ESH.db.nearbyMinutes) end,
		function(text)
			local n = tonumber(text)
			if n and n >= 1 then ESH.db.nearbyMinutes = math.floor(n) end
		end, true)

	set.channel = Box("Channel", top - 278, "The Trade buttons post in", 120, "",
		"The channel the Trade buttons and the Trade macro post in: its name (the first joined channel whose name starts with it, \"Trade\" finds \"Trade - City\") or its number. Same as /esh channel.",
		function() return tostring(ESH.db.tradeChannel) end,
		function(text) if text ~= "" then ESH.db.tradeChannel = text end end)

	local status = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	status:SetPoint("TOPLEFT", 16, top - 306)
	status:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
	status:SetJustifyH("LEFT")
	status:SetWordWrap(false)
	set.channelStatus = status

	-- (0.27.0) the universal cut (Pricing.lua): db.priceDefault, the same as /esh pricepct
	Box("Cut", top - 334, "Universal cut", 56, "% over (+) or under (-) the mat cost",
		"Your over- or undercut, in percent of the raw auction house mat cost: -25 for 25% under, +10 for 10% over. It prices every enchant that has no percent of its own in its Price box (same as /esh pricepct). Put {cut} or [cut] in any message or line (the Cut button beside each line puts it in) and it becomes the enchant's price at this cut, with the cut in brackets: \"20s (25% under AH mat cost)\". Empty: 0.",
		function() return ESH.Pricing and ESH.Pricing.pctText(ESH.db.priceDefault) or tostring(ESH.db.priceDefault) end,
		function(text)
			if text == "" then ESH.db.priceDefault = 0 return end
			local n = ESH.Pricing and ESH.Pricing.parsePct(text)
			if n then ESH.db.priceDefault = n end
		end)
	local cutHint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	cutHint:SetPoint("TOPLEFT", 16, top - 362)
	cutHint:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
	cutHint:SetJustifyH("LEFT")
	cutHint:SetWordWrap(false)
	set.cutHint = cutHint

	-- (0.33.0) the main window's size: - and + in steps of 5%, a click on the number puts it back to 100%
	local sizeLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	-- (0.45.0) Price modifier: {price} takes the cut (Pricing.modifierOn)
	Check("PriceModifier", top - 386, "Price modifier: {price} takes your cut",
		"Ticked: {price} in a line (the Price button beside each line puts it in) is the auction house mat cost with your cut on it: 20s of mats at +10% reads 22s. An enchant with its own percent in its Price box uses that instead of the universal cut. Not ticked: {price} is the raw mat cost, 20s. {matcost} is always the raw cost, {cut} always the universal cut with its note.",
		function() return ESH.db.priceModifier end,
		function(on) ESH.db.priceModifier = on end)

	sizeLabel:SetPoint("TOPLEFT", 16, top - 418)
	sizeLabel:SetText("Window size")
	local smaller = ESH.button(parent, "-", 24, prefix .. "ScaleDown")
	smaller:SetPoint("LEFT", sizeLabel, "RIGHT", 10, 0)
	smaller:SetScript("OnClick", function() ESH.setScale(ESH.scale() - ESH.SCALE_STEP) end)
	Tip(smaller, "Makes the main window (and the whisper list beside it) smaller. Same as /esh scale <percent>.")
	local size = ESH.button(parent, "100%", 52, prefix .. "ScaleReset")
	size:SetPoint("LEFT", smaller, "RIGHT", 2, 0)
	size:SetScript("OnClick", function() ESH.setScale(1) end)
	Tip(size, "The main window's size now. Click to put it back to 100%.")
	local bigger = ESH.button(parent, "+", 24, prefix .. "ScaleUp")
	bigger:SetPoint("LEFT", size, "RIGHT", 2, 0)
	bigger:SetScript("OnClick", function() ESH.setScale(ESH.scale() + ESH.SCALE_STEP) end)
	Tip(bigger, "Makes the main window (and the whisper list beside it) bigger. Same as /esh scale <percent>.")
	local sizeHint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	sizeHint:SetPoint("LEFT", bigger, "RIGHT", 8, 0)
	sizeHint:SetText(("main window and whisper list, %d-%d%%"):format(math.floor(ESH.SCALE_MIN * 100 + 0.5), math.floor(ESH.SCALE_MAX * 100 + 0.5)))
	set.scale = { down = smaller, text = size, up = bigger }
	Help(sizeHint, "Window size", "How big the main window is, and the whisper list that is part of it: - and + in steps of 5%, a click on the number puts it back to 100%. Same as /esh scale <percent>.")

	-- (0.41.0) the thank-you whisper (Given.lua)
	Check("Thanks", top - 446, "Whisper a thank-you once a trade you enchanted in completes",
		"(0.63.0) Only once the trade is complete. A small box comes up as the trade completes, with this line and the two below it to choose from; a click sends the one you pick (the game lets addons send chat only from a click). A cancelled trade sends nothing. Once per trade.",
		function() return ESH.db.thanksOn end,
		function(on) ESH.db.thanksOn = on end)
	-- (0.42.0) the no-materials warning (EnchSellerHelper.lua, ESH.send)
	Check("WarnNoMats", top - 558, "Warn before advertising an enchant you have no materials for",
		"Before Say, Yell, Trade or a whisper sends a line with an enchant you cannot make now (no materials or no rod in your bags, the same count as the [n] in the main window), a box asks first: Send anyway or Cancel.",
		function() return ESH.db.warnNoMats end,
		function(on) ESH.db.warnNoMats = on end)
	Box("ThanksLine", top - 474, "Line", 300, "",
		"The thank-you whisper. {enchant} is the enchant's link, {name} their first name. Empty: nothing is sent.",
		function() return tostring(ESH.db.thanksLine or "") end,
		function(text) ESH.db.thanksLine = text end)

	-- (0.79.0) their item already has an enchant (Given.lua)
	Check("AskReplace", top - 586, "Whisper them before replacing an enchant on their item",
		"When you click their item in the trade window with an enchant and it already has one, the game asks you Yes or No. With this ticked they are whispered the line below with that same click, so they can answer before you press Yes. If the game reports it too late for the click, a small box comes up with an Ask them button. Once per trade for each pair of enchants.",
		function() return ESH.db.askReplace end,
		function(on) ESH.db.askReplace = on end)
	local ask = Box("AskReplaceLine", top - 614, "Line", 360, "",
		"The question. {old} is what is on the item now, {new} what you are about to put on it, {item} the item's name, {name} their first name. Empty: nothing is sent.",
		function() return tostring(ESH.db.askReplaceLine or "") end,
		function(text) ESH.db.askReplaceLine = text end)
	-- (0.92.1, the owner's ask) puts the question back to the addon's own
	local askDefault = ESH.button(parent, "Default", 60, prefix .. "AskReplaceDefault")
	askDefault:SetPoint("LEFT", ask.help, "RIGHT", 8, 0)
	askDefault:SetScript("OnClick", function()
		ask:ClearFocus() -- (keeps what was being typed, so it goes first)
		ESH.db.askReplaceLine = ESH.DEFAULTS.askReplaceLine
		ask:SetText(ESH.db.askReplaceLine)
		ask:SetCursorPosition(0)
		ESH.refresh()
	end)
	Tip(askDefault, "Puts the question back to:\n" .. ESH.DEFAULTS.askReplaceLine)

	-- (0.82.0) the thank-you box's other two choices
	Box("ThanksMoreLine", top - 502, "Or", 300, "",
		"The box after a trade, second choice (Any others?). {enchant} is the enchant's link, {name} their first name. Empty: the choice is not shown.",
		function() return tostring(ESH.db.thanksMoreLine or "") end,
		function(text) ESH.db.thanksMoreLine = text end)
	Box("ThanksTipLine", top - 530, "Tip", 300, "",
		"The box after a trade, third choice (For the tip): shown only when they put gold or items in the trade for you. {enchant} is the enchant's link, {name} their first name. Empty: the choice is not shown.",
		function() return tostring(ESH.db.thanksTipLine or "") end,
		function(text) ESH.db.thanksTipLine = text end)
	-- (0.90.0, the owner's ask) the emote each of the three does, on the right of its line
	local function Emote(name, y, key, which)
		Box(name, y, "/", 60, "",
			"The emote you do at them when you click " .. which .. ": any of the game's, without the slash (bow, thank, cheer, wave, salute...). Empty: none. A word the game has no emote for is not kept.",
			function() return tostring(ESH.db[key] or "") end,
			function(text)
				local word = text:gsub("^/+", ""):lower()
				if word ~= "" and not ESH.Whisper.emoteToken(word) then ESH.print("The game has no emote /%s.", (word:gsub("|", ""))) return end
				ESH.db[key] = word
			end, nil, 396, "Emote")
	end
	Emote("ThanksEmote", top - 474, "thanksEmote", "Send thanks")
	Emote("ThanksMoreEmote", top - 502, "thanksMoreEmote", "Any others?")
	Emote("ThanksTipEmote", top - 530, "thanksTipEmote", "For the tip")

	-- (0.52.0) auto invite (Invite.lua); the rest of its settings are in its own window
	local invite = Check("AutoInvite", top - 642, "Auto invite people who ask in chat for my enchants",
		"Watches chat for someone asking for one of your enchants (near spellings and short forms count) and invites them at once. The whisper (\"I can be of assistance...\") goes with one key press or click: bind \"Whisper the newest auto-invited buyer\" in Options, Keybindings, AddOns. More in the Auto invite window (/esh invite).",
		function() return ESH.db.inviteOn end,
		function(on) if ESH.Invite then ESH.Invite.setOn(on) else ESH.db.inviteOn = on end end)
	local more = ESH.button(parent, "More...", 64, prefix .. "AutoInviteMore")
	more:SetPoint("LEFT", invite.help, "RIGHT", 8, 0)
	more:SetScript("OnClick", function() if ESH.Invite then ESH.Invite.toggle() end end) -- (0.69.0, S30: a second click closes it; the same below)
	Tip(more, "Opens the Auto invite window: what it watches, the whisper line, who is waiting for it (/esh invite).")

	-- (0.58.0) enchant requests (Requests.lua): the counts are in its own window
	-- (0.59.0, the owner's ask: "a checkbox to scan chats when in capital cities even if the window is closed")
	local requests = Check("Requests", top - 670, "Scan chats for enchant requests",
		"Reads Say, Yell, Trade, General, LookingForGroup and the other channels, whispers and guild chat, and counts which of your enchants people ask for. It runs all the time while ticked, with every window closed. It sends nothing. The counts are in the Enchant requests window (Open... or /esh requests).",
		function() return ESH.db.requestsOn end,
		function(on) if ESH.Requests then ESH.Requests.setOn(on) else ESH.db.requestsOn = on end end)
	local reqMore = ESH.button(parent, "Open...", 64, prefix .. "RequestsOpen")
	reqMore:SetPoint("LEFT", requests.help, "RIGHT", 8, 0)
	reqMore:SetScript("OnClick", function() if ESH.Requests then ESH.Requests.toggle() end end)
	Tip(reqMore, "Opens the Enchant requests window: each enchant asked for in the last hour, day, week or ever (/esh requests).")
	Check("RequestsCityOnly", top - 698, "    ... only in capital cities",
		"Count only while you are in Undercity, Thunder Bluff, Orgrimmar, Stormwind, Ironforge or Darnassus. Unticked: everywhere. The same tick as Only in cities in the Enchant requests window.",
		function() return ESH.db.requestsCityOnly end,
		function(on) ESH.db.requestsCityOnly = on end)

	-- (0.64.0, the owner's ask) a /wave after the Whisper target macro's whisper (Whisper.whisperTarget)
	Check("Wave", top - 726, "/wave at them after the Whisper target macro whispers them",
		"When the Whisper target macro (/esh whisper) whispers your target, you also /wave at them, in the same key press. Only the macro on your target: clicking names on the whisper list never waves. Nothing when the whisper does not go out (already whispered, no materials, no line).",
		function() return ESH.db.waveOn end,
		function(on) ESH.db.waveOn = on end)

	-- (0.53.0) Feature explanations (Help.lua): a write-up of each feature, Auto mode first
	local helpLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	helpLabel:SetPoint("TOPLEFT", 16, top - 758)
	helpLabel:SetText("Feature explanation")
	local help = ESH.button(parent, "Open...", 70, prefix .. "Help")
	help:SetPoint("LEFT", helpLabel, "RIGHT", 10, 0)
	help:SetScript("OnClick", function() if ESH.Help then ESH.Help.toggle() end end)
	Tip(help, "A short write-up of each feature: auto mode, the lines and their buttons, the words you can put in a line, pricing, the AH scan, the whisper list, class whispers, the answers box, auto invite, macros and more (/esh help).")
	local helpHint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	helpHint:SetPoint("LEFT", help, "RIGHT", 8, 0)
	helpHint:SetText("how each feature works")
	Help(helpHint, "Feature explanation", "Opens a window with a short write-up of each feature of the addon (/esh help).")

	set.bottom = top - 782 -- (0.82.0: the other two thank-yous; 0.79.0: the replace question; 0.72.0: declined invites; 0.71.0: Find's whisper; 0.64.0: Wave; 0.48.1) under the last control (0.53.0: feature explanations; 0.58.0 and 0.59.0: moved down for Enchant requests): keep in step when adding one
	return set
end

-- puts the saved settings into a set's controls (a box being typed in is left alone)
local function Fill(set)
	for _, c in ipairs(set.checks) do c:SetChecked(c.get() and true or false) end
	set.minimap:SetEnabled(ESH.Minimap and ESH.Minimap.set ~= nil)
	for _, e in ipairs(set.boxes) do
		if not e:HasFocus() then e:SetText(e.get()); e:SetCursorPosition(0) end
	end
	local id, name = ESH.tradeChannel()
	if ESH.Pricing then
		set.cutHint:SetText(("{cut} or [cut] in a line puts in the enchant's price, then (%s)"):format(ESH.Pricing.cutNote()))
	end
	local pct = math.floor(ESH.scale() * 100 + 0.5)
	set.scale.text:SetText(pct .. "%")
	set.scale.down:SetEnabled(ESH.scale() > ESH.SCALE_MIN + 0.001)
	set.scale.up:SetEnabled(ESH.scale() < ESH.SCALE_MAX - 0.001)
	set.channelStatus:SetText(id and ("Now: channel " .. id .. ", " .. tostring(name)) or "Not joined here (Trade chat is only in cities); the buttons find it again once you are in it.")
end

-------------------------------------------------------------------------------
-- The window
-------------------------------------------------------------------------------

local ui = Build(content, "EnchSellerHelperSettings", -4)
S.ui = ui
S.listHeight = -ui.bottom + 4
content:SetHeight(S.listHeight)

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	ui.title = title
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)
end

-------------------------------------------------------------------------------
-- (0.13.0) The panel in the game's Options, AddOns tab
-------------------------------------------------------------------------------

local panel = CreateFrame("Frame", "EnchSellerHelperOptionsPanel")
panel:Hide() -- the Options window shows it when its entry is picked
S.panel = panel
local pui

do
	local head = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	head:SetPoint("TOPLEFT", 16, -16)
	head:SetText("Ench Seller Helper")
	local about = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	about:SetPoint("TOPLEFT", 16, -42)
	about:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
	about:SetJustifyH("LEFT")
	about:SetText("Changes are kept as you make them. The same settings are in the addon's own settings window (the cog on its window, or /esh settings).")

	-- (0.62.0, S17) the options scroll here too
	local psf, pcontent = Scroller(panel, "EnchSellerHelperOptionsScroll", -64, 560)
	S.panelScroll, S.panelContent = psf, pcontent
	panel:SetScript("OnShow", function(self)
		local w = self:GetWidth()
		if w and w > 100 then pcontent:SetWidth(w - S.SCROLL_W) end
	end)
	pui = Build(pcontent, "EnchSellerHelperOptions", -8)

	local open = ESH.button(pcontent, "Open Ench Seller Helper", 180, "EnchSellerHelperOptionsOpenWindow")
	open:SetPoint("TOPLEFT", 16, pui.bottom) -- (0.48.1: from Build, so it stays under the last setting; 0.45.0 moved the warning onto it)
	open:SetScript("OnClick", function() ESH.Window.toggle() end)
	Tip(open, "Opens the addon's window (your enchants), as /esh or the minimap button do.")
	pcontent:SetHeight(-pui.bottom + 32)
end
S.panelUI = pui

-- the Options window calls this each time it shows the panel
function panel:OnRefresh() S.refresh() end

do
	-- the forever branch's Blizzard_Settings.lua: Settings.RegisterCanvasLayoutCategory(frame, name) returns the
	-- category; Settings.RegisterAddOnCategory(category) lists it in the AddOns tab
	local ok, category = pcall(function()
		if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
			local c = Settings.RegisterCanvasLayoutCategory(panel, "Ench Seller Helper")
			Settings.RegisterAddOnCategory(c)
			return c
		end
	end)
	S.category = ok and category or nil
end

-------------------------------------------------------------------------------

function S.refresh()
	if not ESH.db then return end
	if frame:IsShown() then
		ui.title:SetText("Ench Seller Helper settings  |cffccccccv" .. ESH.version() .. "|r")
		Fill(ui)
	end
	if panel:IsVisible() then
		Fill(pui)
	end
end
table.insert(ESH.refreshers, S.refresh)

-- (0.62.0, S17) as tall as the options, at most MAX_SCREEN of the screen; the rest scrolls
function S.fit()
	local want = 30 + S.listHeight + 10
	local screen = UIParent and UIParent:GetHeight() or 0
	local h = (screen and screen > 0) and math.min(want, math.floor(screen * S.MAX_SCREEN)) or want
	ESH.setFullHeight(frame, h)
	return h
end

function S.open()
	S.fit()
	frame:Show()
	ESH.syncCollapsed(frame)
	S.refresh()
end
function S.close() frame:Hide() end
function S.toggle() if frame:IsShown() then frame:Hide() else S.open() end end
