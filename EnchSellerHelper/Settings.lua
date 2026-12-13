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
	* (0.11.0) Its title shows the version you are running, as the main window's does.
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

local WIDTH, HEIGHT = 440, 456 -- (0.47.0: Price after each enchant moved to the main window's rows; 0.45.0: 28 more, for Price modifier; 0.33.0: 28 taller, for the window size; 0.41.0: 56 more, for the thank-you; 0.42.0: 28 more, the no-materials warning)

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
local body = CreateFrame("Frame", "EnchSellerHelperSettingsFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
S.body = body

-------------------------------------------------------------------------------
-- The controls, built once for the window and once for the Options panel
-------------------------------------------------------------------------------

-- Builds the settings' controls on parent, top down from y = top, each named prefix .. what it is. Returns the set:
-- checks, boxes, minimap (its tick box), channelStatus (the line under the channel box).
local function Build(parent, prefix, top)
	local set = { checks = {}, boxes = {} }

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
		c.label, c.get, c.change = label, get, change -- (0.49.0: change, for the cog's menu)
		set.checks[#set.checks + 1] = c
		return c
	end

	-- a box with text before and after it; get() gives the saved value as text, keep(text) keeps it when it makes sense
	local function Box(name, y, before, width, after, tip, get, keep, numeric)
		local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint("TOPLEFT", 16, y - 4)
		label:SetText(before)
		local e = CreateFrame("EditBox", prefix .. name, parent, "InputBoxTemplate")
		e:SetSize(width, 20)
		e:SetPoint("LEFT", label, "RIGHT", 10, 0)
		e:SetAutoFocus(false)
		if numeric and e.SetNumeric then e:SetNumeric(true) end
		local function Save(self)
			keep(ESH.trim(self:GetText()))
			self:SetText(get())
			ESH.refresh()
		end
		e:SetScript("OnEnterPressed", function(self) Save(self); self:ClearFocus() end)
		e:SetScript("OnEditFocusLost", function(self) if ESH.db and self:GetText() ~= get() then Save(self) end end)
		e:SetScript("OnEscapePressed", function(self) self:SetText(get()); self:ClearFocus() end)
		Tip(e, tip)
		local rest = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		rest:SetPoint("LEFT", e, "RIGHT", 8, 0)
		rest:SetText(after)
		e.get = get
		set.boxes[#set.boxes + 1] = e
		return e
	end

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
		"When someone you whispered an offer to whispers you back, or anyone whispers you within 10 minutes of a Say, Yell or Trade post, or anyone at all whispers you while the Ench Seller Helper window is open, a box shows them with Find (targets and pings them) and Reply. /esh find opens it again.",
		function() return ESH.db.findPopup end,
		function(on) ESH.db.findPopup = on end)

	Check("FindMark", top - 78, "Find also puts a star over them",
		"The answers box's Find button also puts the star marker over the person it finds, so you can spot them in a crowd. You and your group see it.",
		function() return ESH.db.findMark end,
		function(on) ESH.db.findMark = on; if ESH.Find then ESH.Find.layout() end end)

	Box("Forget", top - 114, "Whisper checks last", 44, "minutes (0: until you clear them)",
		"How long a check stays beside someone you whispered. While it is there, whispering them again asks first. Same as /esh forget <minutes>.",
		function() return tostring(ESH.db.forgetAfter) end,
		function(text)
			local n = tonumber(text)
			if n and n >= 0 then ESH.db.forgetAfter = math.floor(n) end
		end, true)

	Box("Nearby", top - 142, "People stay on the whisper list", 44, "minutes after last seen",
		"How long someone stays on the whisper list after you last saw them (their nameplate, a /say, a zone scan). Same as /esh nearby <minutes>.",
		function() return tostring(ESH.db.nearbyMinutes) end,
		function(text)
			local n = tonumber(text)
			if n and n >= 1 then ESH.db.nearbyMinutes = math.floor(n) end
		end, true)

	set.channel = Box("Channel", top - 170, "The Trade buttons post in", 120, "",
		"The channel the Trade buttons and the Trade macro post in: its name (the first joined channel whose name starts with it, \"Trade\" finds \"Trade - City\") or its number. Same as /esh channel.",
		function() return tostring(ESH.db.tradeChannel) end,
		function(text) if text ~= "" then ESH.db.tradeChannel = text end end)

	local status = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	status:SetPoint("TOPLEFT", 16, top - 198)
	status:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
	status:SetJustifyH("LEFT")
	status:SetWordWrap(false)
	set.channelStatus = status

	-- (0.27.0) the universal cut (Pricing.lua): db.priceDefault, the same as /esh pricepct
	Box("Cut", top - 226, "Universal cut", 56, "% over (+) or under (-) the mat cost",
		"Your over- or undercut, in percent of the raw auction house mat cost: -25 for 25% under, +10 for 10% over. It prices every enchant that has no percent of its own in its Price box (same as /esh pricepct). Put {cut} or [cut] in any message or line (the Cut button beside each line puts it in) and it becomes the enchant's price at this cut, with the cut in brackets: \"20s (25% under AH mat cost)\". Empty: 0.",
		function() return ESH.Pricing and ESH.Pricing.pctText(ESH.db.priceDefault) or tostring(ESH.db.priceDefault) end,
		function(text)
			if text == "" then ESH.db.priceDefault = 0 return end
			local n = ESH.Pricing and ESH.Pricing.parsePct(text)
			if n then ESH.db.priceDefault = n end
		end)
	local cutHint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	cutHint:SetPoint("TOPLEFT", 16, top - 254)
	cutHint:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
	cutHint:SetJustifyH("LEFT")
	cutHint:SetWordWrap(false)
	set.cutHint = cutHint

	-- (0.33.0) the main window's size: - and + in steps of 5%, a click on the number puts it back to 100%
	local sizeLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	-- (0.45.0) Price modifier: {price} takes the cut (Pricing.modifierOn)
	Check("PriceModifier", top - 278, "Price modifier: {price} takes your cut",
		"Ticked: {price} in a line (the Price button beside each line puts it in) is the auction house mat cost with your cut on it: 20s of mats at +10% reads 22s. An enchant with its own percent in its Price box uses that instead of the universal cut. Not ticked: {price} is the raw mat cost, 20s. {matcost} is always the raw cost, {cut} always the universal cut with its note.",
		function() return ESH.db.priceModifier end,
		function(on) ESH.db.priceModifier = on end)

	sizeLabel:SetPoint("TOPLEFT", 16, top - 310)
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

	-- (0.41.0) the thank-you whisper (Given.lua)
	Check("Thanks", top - 338, "Whisper a thank-you when you click Trade after enchanting",
		"When you click Trade (accept) in a trade where you cast one of your enchants, the person gets the line below as a whisper, once per trade. It goes with that click because the game lets addons send chat only from a click. They get it even if they then cancel the trade.",
		function() return ESH.db.thanksOn end,
		function(on) ESH.db.thanksOn = on end)
	-- (0.42.0) the no-materials warning (EnchSellerHelper.lua, ESH.send)
	Check("WarnNoMats", top - 394, "Warn before advertising an enchant you have no materials for",
		"Before Say, Yell, Trade or a whisper sends a line with an enchant you cannot make now (no materials in your bags, the same count as the [n] in the main window), a box asks first: Send anyway or Cancel.",
		function() return ESH.db.warnNoMats end,
		function(on) ESH.db.warnNoMats = on end)
	Box("ThanksLine", top - 366, "Line", 330, "",
		"The thank-you whisper. {enchant} is the enchant's link, {name} their first name. Empty: nothing is sent.",
		function() return tostring(ESH.db.thanksLine or "") end,
		function(text) ESH.db.thanksLine = text end)

	set.bottom = top - 422 -- (0.48.1) under the last control (the no-materials warning): keep in step when adding one
	return set
end

-- puts the saved settings into a set's controls (a box being typed in is left alone)
local function Fill(set)
	for _, c in ipairs(set.checks) do c:SetChecked(c.get() and true or false) end
	set.minimap:SetEnabled(ESH.Minimap and ESH.Minimap.set ~= nil)
	for _, e in ipairs(set.boxes) do
		if not e:HasFocus() then e:SetText(e.get()) end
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

local ui = Build(body, "EnchSellerHelperSettings", -34)
S.ui = ui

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
	local version = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	version:SetPoint("BOTTOMLEFT", head, "BOTTOMRIGHT", 8, 1)
	local about = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	about:SetPoint("TOPLEFT", 16, -42)
	about:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
	about:SetJustifyH("LEFT")
	about:SetText("Changes are kept as you make them. The same settings are in the addon's own settings window (the cog on its window, or /esh settings).")

	pui = Build(panel, "EnchSellerHelperOptions", -72)
	pui.version = version

	local open = ESH.button(panel, "Open Ench Seller Helper", 180, "EnchSellerHelperOptionsOpenWindow")
	open:SetPoint("TOPLEFT", 16, pui.bottom) -- (0.48.1: from Build, so it stays under the last setting; 0.45.0 moved the warning onto it)
	open:SetScript("OnClick", function() ESH.Window.show() end)
	Tip(open, "Opens the addon's window (your enchants), as /esh or the minimap button do.")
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
		pui.version:SetText("v" .. ESH.version())
		Fill(pui)
	end
end
table.insert(ESH.refreshers, S.refresh)

function S.open()
	frame:Show()
	ESH.syncCollapsed(frame)
	S.refresh()
end
function S.close() frame:Hide() end
function S.toggle() if frame:IsShown() then frame:Hide() else S.open() end end

-- (0.49.0) the page in the game's Options, AddOns tab (the owner's standard, wow_addon_notes OPTIONS-MENUS.md):
-- Settings.OpenToCategory(category:GetID()) [source, forever]. Its C_SettingsUtil call is HasRestrictions [doc], so
-- this is called from a click only. Without the page: the settings window.
function S.openOptions()
	if S.category and Settings and Settings.OpenToCategory then
		local ok = pcall(Settings.OpenToCategory, S.category:GetID())
		if ok then return end
	end
	S.open()
end

-- (0.49.0) The cog's pop-up menu (OPTIONS-MENUS.md): the game's menu system, MenuUtil.CreateContextMenu(owner,
-- generator) with CreateTitle / CreateCheckbox / CreateDivider / CreateButton (Blizzard_Menu, forever branch)
-- [source]. Its tick boxes are the settings window's (Build's Check: the same text, get and change), read each time
-- the menu opens; then the settings window, and "All options..." for the Options page. Without MenuUtil: the window.
function S.menu(owner)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then S.toggle() return end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle("Ench Seller Helper")
		for _, c in ipairs(ui.checks) do
			if c.change and c:IsEnabled() then
				root:CreateCheckbox(c.label:GetText(),
					function() return c.get() and true or false end,
					function() c.change(not c.get()); ESH.refresh() end)
			end
		end
		root:CreateDivider()
		root:CreateButton("Settings window...", function() S.open() end)
		root:CreateButton("All options...", function() S.openOptions() end)
	end)
end
