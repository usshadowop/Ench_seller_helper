--[[
	Ench Seller Helper  -  the main window (/esh): your enchants, each with a tick box, Say, Yell, Trade, Whisper
	and Msg.

	* (0.17.0) At the top, the lines, the owner's call: All, with a tick box (ticked: every button sends it), then
	  Say, Yell, Trade and Whisper, each button's own (empty: the All line; see ESH.lineFor). {enchant} is where the
	  link goes; {enchant1}, {enchant2}, ... the first, second, ... ticked enchant (the number on its icon). Right of
	  each line, its length as it would go out now (chat takes 255 characters, the links included); under them, the
	  line last clicked into in full: with the ticked list when two or more are ticked, else the first enchant listed.
	* (0.18.0) The 1, 2 and 3 beside each line put {enchant1}, {enchant2}, {enchant3} in it where the cursor is
	  (Win.putSlot); All puts {enchant} (0.44.0: always; it holds every ticked enchant) (Win.putAll). A line is kept as you type, so a button clicked straight after sends what the line shows.
	* The ticked list (0.6.0): the tick box on a row puts that enchant in it. The list bar's Say, Yell, Trade and
	  Whisper send every ticked enchant in one line (ESH.LIST, see the core); Untick all empties it.
	* One row per enchant, grouped by slot. Shift-click a name: its link goes into your chat box. Hover: the game's
	  tooltip for it.
	* Say, Yell, Trade: send the enchant's message there at once (ESH.send). Whisper: opens the whisper panel for
	  that enchant (Whisper.lua). Msg: a message for this enchant alone; a gold * on the button means it has one.
	* (0.21.0) Cast: casts the enchant (Enchants.cast); the cursor then waits for the item, in your bags or the
	  trade window's "Will not be traded" slot. (0.24.0) At the very left of the row, before the tick box (the
	  owner's call).
	* (0.24.0) Left of Say, the enchant's variable ({bracer1}, Enchants.var): a click puts it where you are typing
	  (the Classes window's message or an enchant's own message, when you are in one), else in the line last clicked
	  into (Win.putVar). Any line with it sends that enchant's link there. The window is 66 pixels wider for it.
	* (0.26.0) Left of the variable, the enchant's price (Pricing.lua: its materials at the auction house's prices, your
	  percent over or under); green when its buttons send the price line. A click opens the Price box. The window is
	  62 pixels wider for it.
	* (0.16.0) Before each name, the skill-up arrow (orange, yellow or green; the skill points beside an orange one
	  when over 1); after it, "[n]": how many you can make. Both as the game's Enchanting list shows them
	  (Enchants.lua: skillUp, count). The count follows your bags (BAG_UPDATE_DELAYED).
	* Find: only enchants whose name has that text. All recipes: rods, wands and oils too.
	* Escape closes the window; it can be dragged, and remembers where it was (db.pos).
	* (0.10.0) With "Open the whisper list whenever the window opens" ticked (db.openWhisper, Settings.lua), the
	  whisper list opens with it, for the enchant last picked for it, else the ticked list. Settings: the button
	  beside Macros, or (0.12.0) the cog in the title bar, left of the - / +.
	* (0.7.0) The - / + button beside the close button folds the window to its title bar and back (ESH.collapsible,
	  below; the whisper panel has one too).
]]

local ESH = _G.EnchSellerHelper
local Win = {}
ESH.Window = Win
function Win.lineWord(kind) return (kind == "ALL" and "All") or (kind == "AUTO" and "Auto") or ESH.KINDS[kind] end

local WIDTH, ROW_H, ROWS, ROWS_Y = 818, 22, 15, -238 -- (0.55.0: 22 lower, for the Auto line)
-- (0.16.0) the room a name has when the game has not laid the row out yet: the row (WIDTH - 40) less the tick box,
-- icon and skill-up arrow (70; 0.24.0: Cast before them, 48 more) and the buttons (270; 0.24.0: the variable, 70
-- more; 0.26.0: the price, 62 more) and a gap
local NAME_W = WIDTH - 40 - 118 - 402 - 6
local HEIGHT = -ROWS_Y + ROWS * ROW_H + 34

local function Tip(widget, text)
	widget:SetScript("OnEnter", function(self)
		local t = type(text) == "function" and text(self) or text
		if not t then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(t, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
ESH.tip = Tip

local function Button(parent, text, width, name)
	local b = CreateFrame("Button", name, parent, "UIPanelButtonTemplate")
	b:SetSize(width, 20)
	b:SetText(text)
	return b
end
ESH.button = Button

local function Backdrop(f)
	if f.SetBackdrop then
		f:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 14,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		f:SetBackdropColor(0, 0, 0, 1)
	end
	-- (0.60.0, S12 in wow_addon_notes) opaque: a solid fill under everything, 3 px inside the border, so no row of a
	-- window behind shows through (the dialog background texture alone lets some through)
	if not f.solidFill then
		local fill = f:CreateTexture(nil, "BACKGROUND", nil, -8)
		fill:SetPoint("TOPLEFT", 3, -3)
		fill:SetPoint("BOTTOMRIGHT", -3, 3)
		fill:SetColorTexture(0.05, 0.05, 0.06, 1)
		f.solidFill = fill
	end
end
ESH.backdrop = Backdrop

-- puts a link into the chat box being typed in (or opens one), as a shift-click on an item does
-------------------------------------------------------------------------------
-- (0.7.0) Folding a window to its title bar: the - / + button beside its close button, as Item Sniper's windows
-- have (its Windows.lua, 1.79.0; in game there). A folded window stays open and keeps working (the whisper list
-- keeps filling): only its body is hidden, and it is as tall as its title bar. db.collapsed[window name] = true keeps
-- it so between sessions. Each window keeps everything but its title and the buttons beside it in one body frame, so
-- folding is: hide the body, set the height. Popups that want an answer (an enchant's message box, "Whisper again?")
-- do not fold, as in Item Sniper.
-------------------------------------------------------------------------------

ESH.COLLAPSED_H = 28 -- Item Sniper's title bar height
ESH.COG_ATLAS = "questlog-icon-setting" -- (0.12.0) the settings cog's first look; since 0.60.0 only if the gear is missing
-- (0.60.0, S5) the owner's yellow gear, the same in every addon of his: wow_addon_notes assets/Gear.tga, copied here
ESH.GEAR = "Interface\\AddOns\\EnchSellerHelper\\media\\Gear.tga"
-- (0.60.0, S5: wow_addon_notes OPTIONS-MENUS.md) title-bar buttons from the right: the X (32 wide at +2, so its
-- left edge is at -30), 4 px, the cog (16), 4 px, the - / + (16). A window with no cog has its - / + where the cog
-- would be.
ESH.TITLE_X1, ESH.TITLE_X2 = -34, -54

local function CollapseLook(frame)
	local which = frame.isCollapsed and "Plus" or "Minus"
	frame.collapseButton:SetNormalTexture("Interface\\Buttons\\UI-" .. which .. "Button-Up")
	frame.collapseButton:SetPushedTexture("Interface\\Buttons\\UI-" .. which .. "Button-Down")
end

-- Folds (on) or unfolds a window given a button by ESH.collapsible, and keeps that for the next session.
function ESH.setCollapsed(frame, on)
	if type(frame) ~= "table" or not frame.collapseButton then return end
	on = on and true or false
	-- (0.60.0) a window holding a secure button (the answers box) cannot hide its body or change size in combat
	if frame.secureInside and InCombatLockdown() and (frame.isCollapsed or false) ~= on then
		ESH.print("The answers box folds after combat (the game locks it in combat).")
		return
	end
	if ESH.db then ESH.db.collapsed[frame:GetName()] = on or nil end
	if (frame.isCollapsed or false) == on then return end
	-- the title bar stays where it is: a window placed by any point but its top is placed by its top left corner
	local p, rel = frame:GetPoint(1)
	if type(p) == "string" and not p:find("^TOP") and (rel == nil or rel == UIParent) then
		local left, top = frame:GetLeft(), frame:GetTop()
		if left and top then
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
			if frame.savePlace then frame.savePlace(frame) end
		end
	end
	frame.isCollapsed = on
	frame.collapseBody:SetShown(not on)
	frame:SetHeight(on and ESH.COLLAPSED_H or frame.fullHeight)
	CollapseLook(frame)
	if ESH.paintMinimizeAll then ESH.paintMinimizeAll() end
end

-- (0.62.0, S16) Minimize all: the open windows that fold (the whisper list too, which sits on the main window)
function ESH.openFoldable()
	local list = {}
	local function Add(f) if type(f) == "table" and f.collapseButton and f:IsVisible() then list[#list + 1] = f end end
	for _, f in ipairs(ESH.windows()) do Add(f) end
	Add(_G.EnchSellerHelperWhisperFrame)
	return list
end
-- true when every open window that folds is folded (and at least one is open)
function ESH.allMinimized()
	local list = ESH.openFoldable()
	if #list == 0 then return false end
	for _, f in ipairs(list) do if not f.isCollapsed then return false end end
	return true
end
-- folds (on) or unfolds every open window, each through setCollapsed, so each is kept as a click would keep it
function ESH.minimizeAll(on)
	for _, f in ipairs(ESH.openFoldable()) do
		if (f.isCollapsed or false) ~= (on and true or false) then ESH.setCollapsed(f, on) end
	end
	ESH.paintMinimizeAll()
end
function ESH.paintMinimizeAll()
	local b = ESH.Window and ESH.Window.ui and ESH.Window.ui.minimizeAll
	if not b then return end
	local which = ESH.allMinimized() and "Plus" or "Minus"
	b:SetNormalTexture("Interface\\Buttons\\UI-" .. which .. "Button-Up")
	b:SetPushedTexture("Interface\\Buttons\\UI-" .. which .. "Button-Down")
	local t = b.GetNormalTexture and b:GetNormalTexture()
	if t and t.SetVertexColor then t:SetVertexColor(1, 0.82, 0) end -- gold, to tell it from the window's own - / +
end

-- (0.69.0, S29) Close all: every shown top-level window of the addon closes, the main one too, exactly as one press
-- of Escape does (S21): every frame of ours in UISpecialFrames is hidden, stand-ins included (a stand-in closes its
-- secure window out of combat and keeps it for after the fight). By S20 the addon then sleeps. Returns how many.
function ESH.closeAll()
	local n = 0
	for _, name in ipairs(UISpecialFrames or {}) do
		local f = type(name) == "string" and name:find("^EnchSellerHelper") and _G[name]
		if type(f) == "table" and f.IsShown and f:IsShown() then n = n + 1; f:Hide() end
	end
	return n
end

-- Puts a window back the way it was left (db.collapsed): each time it is shown.
-- (0.60.0) a window whose height follows what it shows (the answers box, the AH mats window): the height it has
-- unfolded; while folded it stays as tall as its title bar
function ESH.setFullHeight(frame, h)
	frame.fullHeight = h
	if not frame.isCollapsed then frame:SetHeight(h) end
end

function ESH.syncCollapsed(frame)
	if type(frame) == "table" and frame.collapseButton and ESH.db then ESH.setCollapsed(frame, ESH.db.collapsed[frame:GetName()]) end
end

-- Gives a (named) window its - / + button. body: the frame that holds everything but the title bar; height: the
-- window's unfolded height.
function ESH.collapsible(frame, body, height)
	local b = CreateFrame("Button", frame:GetName() .. "CollapseButton", frame)
	b:SetSize(16, 16)
	b:SetPoint("TOPRIGHT", ESH.TITLE_X1, -7) -- (0.60.0: 4 px clear of the X; was -26)
	b:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
	b:SetScript("OnClick", function() ESH.setCollapsed(frame, not frame.isCollapsed) end)
	Tip(b, function()
		return frame.isCollapsed and "Expand this window." or "Collapse this window to its title bar. It stays open and keeps working; click again to expand it."
	end)
	frame.collapseButton, frame.collapseBody, frame.fullHeight = b, body, height
	CollapseLook(frame)
	return b
end

-------------------------------------------------------------------------------
-- (0.60.0) Every window of the addon, for what they all do alike (wow_addon_notes S11, S12, S21):
-- * the window opened or clicked last is in front: Raise on show and on a mouse press (all are DIALOG and Toplevel);
-- * a window the addon does not place itself keeps where it was dragged (db.places[name]), between sessions.
-- The list: every frame named in UISpecialFrames whose name starts with EnchSellerHelper (that is every top-level
-- window: the tests check it), less the stand-ins (stand.isStandIn), plus ESH.EXTRA_WINDOWS (a window that cannot be
-- in UISpecialFrames itself: the answers box, which has a stand-in). Hooked at PLAYER_LOGIN, when every file has set
-- its own scripts (a SetScript after a HookScript would drop the hook).
-------------------------------------------------------------------------------

ESH.EXTRA_WINDOWS = {}
function ESH.windows()
	local list, seen = {}, {}
	local function Add(f)
		if type(f) == "table" and not seen[f] and not f.isStandIn then seen[f] = true; list[#list + 1] = f end
	end
	for _, name in ipairs(UISpecialFrames or {}) do
		if type(name) == "string" and name:find("^EnchSellerHelper") then Add(_G[name]) end
	end
	for _, name in ipairs(ESH.EXTRA_WINDOWS) do Add(_G[name]) end
	return list
end

local function Raise(self) if self.Raise then self:Raise() end end
local function KeepPlace(self)
	local point, _, relPoint, x, y = self:GetPoint(1)
	if ESH.db and point then ESH.db.places[self:GetName()] = { point, relPoint, x, y } end
end
-- puts a window where it was dragged last (db.places), if it was
function ESH.restorePlace(f)
	local p = ESH.db and ESH.db.places[f:GetName()]
	if type(p) == "table" and p[1] then
		f:ClearAllPoints()
		f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
	end
end
ESH.on("PLAYER_LOGIN", function()
	local wh = _G.EnchSellerHelperWhisperFrame
	if wh and not wh.hookedByWindows then
		wh.hookedByWindows = true
		wh:HookScript("OnShow", function() ESH.paintMinimizeAll() end) -- (pause-exempt: only a button's look)
		wh:HookScript("OnHide", function() ESH.paintMinimizeAll() end) -- (pause-exempt: only a button's look)
	end
	for _, f in ipairs(ESH.windows()) do
		if not f.hookedByWindows then
			f.hookedByWindows = true
			f:HookScript("OnShow", Raise)
			f:HookScript("OnMouseDown", Raise)
			f:HookScript("OnShow", function() ESH.paintMinimizeAll() end) -- (0.62.0) Minimize all's look follows (pause-exempt: only a button's look)
			f:HookScript("OnHide", function() ESH.paintMinimizeAll() end) -- (pause-exempt: only a button's look)
			if not f.savePlace and not f.placesItself then
				f.savePlace = KeepPlace -- (ESH.setCollapsed moves a window's anchor to its top and keeps it this way)
				f:HookScript("OnDragStop", KeepPlace)
				ESH.restorePlace(f)
			end
		end
	end
end)

local function InsertLink(link)
	if ChatFrameUtil and ChatFrameUtil.InsertLink and ChatFrameUtil.InsertLink(link) then return true end
	if ChatEdit_InsertLink and ChatEdit_InsertLink(link) then return true end
	if ChatFrameUtil and ChatFrameUtil.OpenChat then ChatFrameUtil.OpenChat(link) return true end
	if ChatFrame_OpenChat then ChatFrame_OpenChat(link) return true end
	return false
end
ESH.insertLink = InsertLink

-------------------------------------------------------------------------------
-- The frame
-------------------------------------------------------------------------------

local win = CreateFrame("Frame", "EnchSellerHelperFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
win:SetSize(WIDTH, HEIGHT)
win:SetPoint("CENTER", UIParent, "CENTER", -150, 40)
win:SetFrameStrata("DIALOG") -- (0.60.0, S12: was HIGH, under every other window of the addon, which are DIALOG)
win:SetToplevel(true)
win:SetMovable(true)
win:EnableMouse(true)
win:EnableMouseWheel(true)
win:RegisterForDrag("LeftButton")
win:SetClampedToScreen(true)
win:Hide()
Backdrop(win)
win:SetScript("OnDragStart", function(self) self:StartMoving() end)
local function SavePlace(self)
	local point, _, relPoint, x, y = self:GetPoint(1)
	if ESH.db then ESH.db.pos = { point, relPoint, x, y } end
end
win.savePlace = SavePlace
win:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	SavePlace(self)
end)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperFrame") end
Win.frame = win
Win.HEIGHT = HEIGHT
-- everything but the title bar (the title, close, - / +): hidden while the window is folded
local body = CreateFrame("Frame", "EnchSellerHelperFrameBody", win)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
Win.body = body
local ui = { rows = {}, offset = 0, list = {}, find = "" }
Win.ui = ui

do -- the title, the default message and its preview
	local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	ui.title = title
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() win:Hide() end)
	ESH.collapsible(win, body, HEIGHT)

	-- (0.12.0) The settings cog, in the title bar (0.49.0: right beside the X, the - / + left of it; there when folded). The
	-- game's own settings icon: the forever branch's UIPanelIconDropdownButtonTemplate (SharedUIPanelTemplates.xml)
	-- is the atlas questlog-icon-setting at 15 x 16, with the same atlas added at 0.4 alpha as its highlight. Should
	-- the atlas be missing, the gear item icon stands in. (0.60.0, S5) The owner's yellow gear (ESH.GEAR) instead.
	local cog = CreateFrame("Button", "EnchSellerHelperSettingsCog", win)
	cog:SetSize(16, 16)
	cog:SetPoint("TOPRIGHT", ESH.TITLE_X1, -7) -- (0.49.0: right beside the X; 0.60.0: 4 px clear of it, S5)
	win.collapseButton:SetPoint("TOPRIGHT", ESH.TITLE_X2, -7)
	local icon = cog:CreateTexture(nil, "ARTWORK")
	icon:SetSize(15, 16)
	icon:SetPoint("CENTER")
	local glow = cog:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints(icon)
	glow:SetBlendMode("ADD")
	glow:SetAlpha(0.4)
	icon:SetSize(16, 16)
	for _, t in ipairs({ icon, glow }) do t:SetTexture(ESH.GEAR) end
	cog.icon = icon
	cog:SetScript("OnMouseDown", function() icon:SetPoint("CENTER", 1, -1) end)
	cog:SetScript("OnMouseUp", function() icon:SetPoint("CENTER", 0, 0) end)
	-- (0.50.0, the owner's call) the addon's own settings window, straight away (0.49.0 tried a drop-down menu)
	cog:SetScript("OnClick", function() ESH.Settings.toggle() end)
	Tip(cog, "Options\n\n|cffccccccOpens the settings window. The same settings are in Escape > Options > AddOns > Ench Seller Helper.|r")
	ui.cog = cog

	-- (0.62.0, S16: wow_addon_notes WOW-ADDON-QUICKSTART.md 11, "Minimize all") 20 px left of the window's own - / +,
	-- tinted gold: folds every open window of the addon to its title bar (they stay open and keep working); when all of
	-- them are folded it shows + and unfolds them all. /esh windows minimize | expand does the same.
	local all = CreateFrame("Button", "EnchSellerHelperMinimizeAll", win)
	all:SetSize(16, 16)
	all:SetPoint("TOPRIGHT", ESH.TITLE_X2 - 20, -7)
	all:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
	all:SetScript("OnClick", function() ESH.minimizeAll(not ESH.allMinimized()) end)
	Tip(all, function()
		return ESH.allMinimized() and "Expand all: unfold every open Ench Seller Helper window." or
			"Minimize all: fold every open Ench Seller Helper window to its title bar. They stay open and keep working; click again to expand them all."
	end)
	ui.minimizeAll = all

	-- (0.69.0, S29: wow_addon_notes WOW-ADDON-QUICKSTART.md 11, "Close all") 20 px left of Minimize all, the game's X
	-- art tinted the same gold: closes every open window of the addon, this one too, as Escape does. /esh windows close.
	local closeAll = CreateFrame("Button", "EnchSellerHelperCloseAll", win)
	closeAll:SetSize(16, 16)
	closeAll:SetPoint("TOPRIGHT", ESH.TITLE_X2 - 40, -7)
	closeAll:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
	closeAll:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
	closeAll:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
	for _, t in ipairs({ closeAll:GetNormalTexture(), closeAll:GetPushedTexture() }) do
		if t and t.SetVertexColor then t:SetVertexColor(1, 0.82, 0) end
	end
	closeAll:SetScript("OnClick", function() ESH.closeAll() end)
	Tip(closeAll, "Close all: every open Ench Seller Helper window closes, this one too (what Escape does). Also /esh windows close.")
	ui.closeAll = closeAll

	-- (0.92.0, the owner's ask) the sales report (Sales.lua), in the title bar: the button bar has no room left
	local report = ESH.button(body, "Report", 60, "EnchSellerHelperReportButton")
	report:SetPoint("TOPRIGHT", body, "TOPRIGHT", ESH.TITLE_X2 - 64, -4)
	report:SetScript("OnClick", function() ESH.Sales.toggle() end)
	Tip(report, "The sales report: for each enchant how many you sold, the gold and tips that came in, the mats and the profit. Also /esh report.")

	-- (0.57.1, the owner: the tooltips covered the line boxes, so typing was hard) every tooltip of the lines and
	-- their buttons opens under the lines (below the preview), lined up with what the mouse is on, never over them;
	-- and clicking into a box hides it
	local tipAnchor = CreateFrame("Frame", nil, body)
	tipAnchor:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -182)
	tipAnchor:SetSize(1, 1)
	local Tip = function(widget, text)
		widget:SetScript("OnEnter", function(self)
			local t = type(text) == "function" and text(self) or text
			if not t then return end
			GameTooltip:SetOwner(self, "ANCHOR_NONE")
			GameTooltip:ClearAllPoints()
			local x = (self.GetLeft and self:GetLeft() and body:GetLeft()) and (self:GetLeft() - body:GetLeft()) or 0
			GameTooltip:SetPoint("TOPLEFT", tipAnchor, "TOPLEFT", x, 0)
			GameTooltip:SetText(t, 1, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	-- (0.17.0) The lines: All (its tick box: every button sends it), then one per button. Each keeps what is typed
	-- on Enter or a click elsewhere; Escape puts back what was kept.
	local useAll = CreateFrame("CheckButton", "EnchSellerHelperUseAllCheck", body, "UICheckButtonTemplate")
	useAll:SetSize(22, 22)
	useAll:SetPoint("TOPLEFT", 8, -32)
	useAll:SetScript("OnClick", function(self)
		ESH.db.useAll = self:GetChecked() and true or false
		ui.previewKind = nil
		ESH.refresh()
	end)
	Tip(useAll, "Ticked: every button (Say, Yell, Trade, Whisper, and the macros) sends the All line.\nUnticked: each button sends its own line below; an empty one sends the All line.")
	ui.useAll = useAll
	-- (0.86.0, the owner's ask) the Auto row's tick, as the All row's: ticked, every button sends the Auto line in
	-- auto mode; unticked, each button keeps its own line and auto mode only picks the enchants for {enchant}
	local useAuto = CreateFrame("CheckButton", "EnchSellerHelperUseAutoLineCheck", body, "UICheckButtonTemplate")
	useAuto:SetSize(20, 20)
	useAuto:SetPoint("TOPLEFT", 84, -33 - 5 * 22) -- (0.87.0) right of the Auto tick and its word, in front of the line
	useAuto:SetScript("OnClick", function(self)
		ESH.setAutoOwnLines(not self:GetChecked())
	end)
	Tip(useAuto, "While Auto is ticked (left of this box):\n\n|cffffffffTicked:|r every button (Say, Yell, Trade, Whisper, and the macros) sends the Auto line.\n" ..
		"|cffffffffUnticked:|r each button sends its own line above (an empty one: the All line), and auto mode only picks the enchants that go where {enchant} is: " ..
		"your materials, skill-ups first, their class for a whisper, the Max limit. {enchant1}, {enchant2} ... are the first, second ... it picks. " ..
		"A line's $ tick puts the prices in, as Price on this row does.")
	ui.useAuto = useAuto
	ui.lines = {}
	local LINE_TIP = {
		ALL = "The All line: what every button sends while the tick box left of it is ticked, and what a button with an empty line sends.",
		SAY = "What Say sends (the rows' Say, the bar's Say and the Say macro). Empty: the All line.",
		YELL = "What Yell sends. Empty: the All line.",
		TRADE = "What Trade sends. Empty: the All line.",
		WHISPER = "What a whisper sends (the whisper list, the Whisper target macro). Empty: the All line.",
		-- (0.56.1, the owner: "hard to read") short; the words and examples follow in the edit box's own tooltip
		AUTO = "The Auto line: while Auto is ticked, every button sends this line.\nAuto off: each button sends its own line above.\nEmpty, or its tick box off: auto mode fills each button's own line.",
	}
	local KEYS = { "ALL", unpack(ESH.LINE_KINDS) }
	KEYS[#KEYS + 1] = "AUTO" -- (0.55.0) under Whisper
	for i, kind in ipairs(KEYS) do
		local y = -33 - (i - 1) * 22
		local word = Win.lineWord(kind)
		local isAuto = kind == "AUTO"
		local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("TOPLEFT", 34, y - 5)
		label:SetText(isAuto and "" or (word .. ":")) -- (0.87.0) the Auto row's word is the Auto tick's (Auto.lua)
		local edit = CreateFrame("EditBox", "EnchSellerHelperMessageEdit" .. (kind == "ALL" and "" or word), body, "InputBoxTemplate")
		edit:SetSize(WIDTH - 88 - 314, 20) -- (0.29.0: 36 less, for Cut; 0.45.0: 44 less, for Price; 0.47.0: 36 less, for the price tick)
		edit:SetPoint("TOPLEFT", 88, y)
		-- (0.87.0, the owner's yes) the Auto row holds all of auto mode: Auto, its line's tick, the line, Loc / All / Cut,
		-- then Price, Cut, Loc and Max (Auto.buildUI), so the line is shorter than the others
		if isAuto then
			edit:SetSize(202, 20) -- (0.92.0: 220, before the mode button; 0.88.0: 270, before the Skill tick)
			edit:SetPoint("TOPLEFT", 112, y)
		end
		edit:SetAutoFocus(false)
		edit:SetMaxLetters(ESH.MAX_CHAT)
		local hint = edit:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		hint:SetPoint("LEFT", 2, 0)
		hint:SetText(isAuto and "empty: each button's own line" or "empty: sends the All line")
		hint:Hide()
		local len = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		len:SetWidth(72)
		len:SetJustifyH("LEFT")
		len:SetWordWrap(false)
		local function Kept()
			if isAuto then return ESH.db.autoLine or "" end
			return kind == "ALL" and ESH.db.message or (ESH.db.kindMessages[kind] or "")
		end
		-- (0.18.0) kept as typed: clicking a button does not take the focus off a box in this game, so a line kept
		-- only on Enter would send the old text from a click straight after typing
		local function Keep(self)
			if isAuto then ESH.setAutoLine(self:GetText())
			elseif kind == "ALL" then ESH.setDefaultTemplate(self:GetText()) else ESH.setLine(kind, self:GetText()) end
		end
		local function Save(self) Keep(self); self:SetText(Kept()) end
		local before -- the line when you clicked into it: Escape puts it back
		edit:SetScript("OnEnterPressed", function(self) Save(self); self:ClearFocus() end)
		edit:SetScript("OnEditFocusLost", function(self) if ESH.db and self:GetText() ~= Kept() then Save(self) end end)
		edit:SetScript("OnEscapePressed", function(self)
			self:SetText(before or Kept())
			Keep(self)
			self:ClearFocus()
		end)
		edit:SetScript("OnEditFocusGained", function(self)
			before = Kept(); ui.previewKind = kind; Win.paintLines()
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end -- (0.57.1) out of the way while typing
		end)
		edit:SetScript("OnTextChanged", function(self, userInput)
			if userInput and ESH.db then Keep(self) else Win.paintLines() end
		end)
		if isAuto then
			-- (0.55.0) the Auto line's own buttons: {loc}, {enchant}, {cutnote} at the cursor; no 1/2/3, Price or $ (auto
			-- mode picks the enchants; the row's Price tick puts each one's price after it)
			-- (0.56.1, the owner's ask) the words explained, with examples
			Tip(edit, ESH.yellowWords(LINE_TIP.AUTO .. "\n\n|cffffd100{enchant}|r the enchants auto mode picks (with prices after them when Price is ticked)\n" ..
				"|cffffd100{loc}|r UC-, TB- or Org-, the city you are in (Loc ticked; else nothing)\n" ..
				"|cffffd100{cutnote}|r (25% under AH mat cost), your universal cut (Cut ticked; else nothing)\n\n" ..
				"Examples:\n{loc}WTS {enchant} {cutnote} pst\n{loc} Enchanting! {enchant}, your mats or mine {cutnote}\n\n" ..
				"More in Settings > Feature explanation > Auto line: words. Kept as you type; Escape puts back what was there."))
			local prev = edit
			for n, spec in ipairs({ { "Loc", "{loc}", 34, "Puts {loc} in the Auto line, where the cursor is: the city code (UC-, TB-, Org-) while Loc is ticked, nothing otherwise. With {loc} in the line the code goes there instead of in front. Example: \"{loc}WTS {enchant}\" goes out as \"UC-WTS [Boots ...]\"." },
				{ "All", "{enchant}", 30, "Puts {enchant} in the Auto line, where the cursor is: the enchants auto mode picks, \" / \" between them, each with its price after it when Price is ticked." },
				{ "Cut", "{cutnote}", 34, "Puts {cutnote} in the Auto line, where the cursor is: your universal cut (Settings) in brackets, \"(25% under AH mat cost)\", while Cut is ticked, nothing otherwise. Without it the cut goes right after the list. Example: \"WTS {enchant} {cutnote} pst\" goes out as \"WTS [Boots ...] 22s (25% under AH mat cost) pst\"." } }) do
				local b = Button(body, spec[1], spec[3], ("EnchSellerHelperSlotAuto%s"):format(spec[1]))
				b:SetPoint("LEFT", prev, "RIGHT", n == 1 and 6 or 2, 0)
				b:SetScript("OnClick", function() Win.putText(edit, spec[2]); Keep(edit) end)
				Tip(b, spec[4])
				prev = b
			end
			len:SetPoint("TOPLEFT", body, "TOPLEFT", 724, y - 5) -- (0.87.0) under the other lines' lengths
			local lenHover = CreateFrame("Frame", "EnchSellerHelperLineLenAuto", body)
			lenHover:SetPoint("TOPLEFT", len, "TOPLEFT", 0, 4)
			lenHover:SetPoint("BOTTOMRIGHT", len, "BOTTOMRIGHT", 0, -4)
			lenHover:EnableMouse(true)
			ui.lines[kind] = { edit = edit, label = label, len = len, hint = hint, kept = Kept, keep = Keep }
			local lineRef = ui.lines[kind]
			Tip(lenHover, function() return lineRef.full end)
		else
		Tip(edit, LINE_TIP[kind] .. "\n\n{enchant} is where the link goes (without it, in front). {enchant1}, {enchant2} ... are the first, second ... ticked enchant (the number on its icon), so you can put words between them: the 1, 2 and 3 buttons put them in. {bracer1}, {boots2} ... (the button beside each enchant) is that enchant, ticked or not. Kept as you type; Escape puts back what was there.")

		-- (0.18.0) 1, 2, 3: put {enchant1}, {enchant2}, {enchant3} in the line where the cursor is
		local prev = edit
		for n = 1, 3 do
			local b = Button(body, tostring(n), 22, ("EnchSellerHelperSlot%s%d"):format(word, n))
			b:SetPoint("LEFT", prev, "RIGHT", n == 1 and 6 or 2, 0)
			b:SetScript("OnClick", function() Win.putSlot(edit, n); Keep(edit) end)
			Tip(b, ("Puts {enchant%d} in the %s line, where the cursor is: the %s ticked enchant (the number %d on its icon)."):format(n, word, ({ "first", "second", "third" })[n], n))
			prev = b
		end
		local all = Button(body, "All", 30, ("EnchSellerHelperSlot%sAll"):format(word))
		all:SetPoint("LEFT", prev, "RIGHT", 2, 0)
		all:SetScript("OnClick", function() Win.putAll(edit); Keep(edit) end)
		Tip(all, ("Puts {enchant} in the %s line, where the cursor is: every ticked enchant, however many, with \" / \" between them. {price}, {cut} ... beside it list each one's price in the same order. For your own words between them, use the 1, 2 and 3 buttons instead."):format(word))
		-- (0.29.0) Cut: puts {cut} in, the enchant's price at the universal cut (Settings)
		local cut = Button(body, "Cut", 34, ("EnchSellerHelperSlot%sCut"):format(word))
		cut:SetPoint("LEFT", all, "RIGHT", 2, 0)
		cut:SetScript("OnClick", function() Win.putText(edit, "{cut}"); Keep(edit) end)
		Tip(cut, function()
			return ("Puts {cut} in the %s line, where the cursor is: the enchant's price at your universal cut (Settings), with the cut in brackets, \"20s (%s)\". With several ticked enchants, it lists each one's price in the ticked order (\"9s / 41c (...)\"); {cut1}, {cut2} ... for one each."):format(word, ESH.Pricing and ESH.Pricing.cutNote() or "25% under AH mat cost")
		end)
		-- (0.45.0) Price: puts {price} in, the scanned mat cost (with the cut when Settings' Price modifier is ticked)
		local price = Button(body, "Price", 42, ("EnchSellerHelperSlot%sPrice"):format(word))
		price:SetPoint("LEFT", cut, "RIGHT", 2, 0)
		price:SetScript("OnClick", function() Win.putText(edit, "{price}"); Keep(edit) end)
		Tip(price, function()
			local on = ESH.Pricing and ESH.Pricing.modifierOn()
			return ("Puts {price} in the %s line, where the cursor is: the enchant's price from the auction house mat scan. %s With several ticked enchants, it lists each one's price in the ticked order; {price1}, {price2} ... for one each."):format(word,
				on and ("Price modifier is ticked in Settings, so your cut is taken off or put on (now %s; an enchant's own percent in its Price box comes first)."):format(ESH.Pricing.pctText(ESH.Pricing.cut()))
				or "Price modifier is not ticked in Settings, so it is the raw mat cost; tick it to put your cut on.")
		end)
		-- (0.47.0) the price tick: this line puts each enchant's price right after its link (ESH.priceAfterOn)
		local pa = CreateFrame("CheckButton", ("EnchSellerHelperPriceAfter%s"):format(word), body, "UICheckButtonTemplate")
		pa:SetSize(20, 20)
		pa:SetPoint("LEFT", price, "RIGHT", 1, 0)
		pa:SetScript("OnClick", function(self) ESH.setPriceAfter(kind, self:GetChecked()) end)
		Tip(pa, function()
			return ("Ticked: the %s line puts each enchant's price right after it: \"[Boots - Minor Agility] 22s / [Bracer - Minor Health] 11s\". %s The price is {price}'s, so Settings' Price modifier decides whether your cut is on it (now %s). An enchant with no price for a material goes in without one. {price} still works as before."):format(word,
				kind == "ALL" and "It counts for every button that sends the All line." or ("It counts while %s sends its own line; when %s sends the All line, the All row's tick counts. A class whisper follows the Whisper row."):format(word, word),
				(ESH.Pricing and ESH.Pricing.modifierOn()) and "on" or "off")
		end)
		local paText = body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		paText:SetPoint("LEFT", pa, "RIGHT", 0, 0)
		paText:SetText("$")
		len:SetPoint("LEFT", pa, "RIGHT", 10, 0)
		-- (0.48.0) the mouse over the length: the whole line as it goes out (Win.paintLines keeps it in .full)
		local lenHover = CreateFrame("Frame", ("EnchSellerHelperLineLen%s"):format(word), body)
		lenHover:SetPoint("TOPLEFT", len, "TOPLEFT", 0, 4)
		lenHover:SetPoint("BOTTOMRIGHT", len, "BOTTOMRIGHT", 0, -4)
		lenHover:EnableMouse(true)
		ui.lines[kind] = { edit = edit, label = label, len = len, hint = hint, kept = Kept, keep = Keep, priceAfter = pa }
		local lineRef = ui.lines[kind]
		Tip(lenHover, function() return lineRef.full end)
		if kind == "ALL" then ui.edit = edit end
		end
	end

	local preview = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	preview:SetPoint("TOPLEFT", 14, -168)
	preview:SetPoint("RIGHT", win, "RIGHT", -14, 0)
	preview:SetJustifyH("LEFT")
	preview:SetWordWrap(false)
	ui.preview = preview
	-- (0.48.0, the owner's ask) the line under the rows is cut off at the window's edge: the mouse over it shows the
	-- whole message, wrapped, in a tooltip (Win.paintLines keeps it in ui.previewFull)
	local hover = CreateFrame("Frame", "EnchSellerHelperPreviewHover", body)
	hover:SetPoint("TOPLEFT", preview, "TOPLEFT", 0, 3)
	hover:SetPoint("BOTTOMRIGHT", preview, "BOTTOMRIGHT", 0, -3)
	hover:EnableMouse(true)
	Tip(hover, function() return ui.previewFull end)
end

do -- Find, All recipes, Open Enchanting
	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", 12, -190)
	label:SetText("Find:")
	local find = CreateFrame("EditBox", "EnchSellerHelperFindEdit", body, "InputBoxTemplate")
	find:SetSize(70, 20) -- (0.74.0: 120, less room for Restock)
	find:SetPoint("TOPLEFT", 50, -185)
	find:SetAutoFocus(false)
	find:SetScript("OnTextChanged", function(self) ui.find = self:GetText() or ""; ui.offset = 0; Win.refresh() end)
	find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	find:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
	Tip(find, "Only enchants whose name has this text: boots, agility, minor ...")
	ui.find_edit = find

	local all = CreateFrame("CheckButton", "EnchSellerHelperAllCheck", body, "UICheckButtonTemplate")
	all:SetSize(22, 22)
	all:SetPoint("TOPLEFT", 130, -184) -- (0.74.0: 182)
	all:SetScript("OnClick", function(self) ESH.db.showAll = self:GetChecked() and true or false; ui.offset = 0; Win.refresh() end)
	Tip(all, "Show every Enchanting recipe you know, rods, wands and oils too, not only the enchants.")
	local allText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	allText:SetPoint("LEFT", all, "RIGHT", 2, 0)
	allText:SetText("All recipes")
	ui.all = all

	local open = Button(body, "Open Enchanting", 110, "EnchSellerHelperOpenButton") -- (0.68.0: 120, less room for Log)
	open:SetPoint("TOPRIGHT", -14, -185)
	open:SetScript("OnClick", function() ESH.Enchants.open() end)
	Tip(open, "Opens your Enchanting window. Your enchants are read each time it opens, so new ones you learn show up here.")

	local macros = Button(body, "Macros", 60, "EnchSellerHelperMacrosButton")
	macros:SetPoint("RIGHT", open, "LEFT", -6, 0)
	macros:SetScript("OnClick", function() ESH.Macros.toggle() end)
	Tip(macros, "Make action-bar macros for each kind of message: Whisper target, Say, Yell, Trade. Each sends your ticked list; the whisper one whispers your target and checks them off.")

	local settings = Button(body, "Settings", 64, "EnchSellerHelperSettingsButton")
	settings:SetPoint("RIGHT", macros, "LEFT", -6, 0)
	settings:SetScript("OnClick", function() ESH.Settings.toggle() end)

	-- (0.20.0) class whispers (Classes.lua)
	local classes = Button(body, "Classes", 62, "EnchSellerHelperClassesButton")
	classes:SetPoint("RIGHT", settings, "LEFT", -6, 0)
	classes:SetScript("OnClick", function() ESH.Classes.toggle() end)
	Tip(classes, "Class whispers: give a class a whisper of its own, with its own enchants. Someone of that class on the whisper list (or your target, with the Whisper target macro) is whispered that instead of the ticked list.")
	-- (0.43.0) the auction house scan of your materials (Scan.lua)
	local mats = Button(body, "AH mats", 64, "EnchSellerHelperMatsButton")
	mats:SetPoint("RIGHT", classes, "LEFT", -6, 0)
	mats:SetScript("OnClick", function() ESH.Scan.toggle() end)
	-- (0.63.0, the owner's ask) the answers box (Find.lua), also opened by itself when someone answers
	local answers = Button(body, "Answers", 64, "EnchSellerHelperAnswersButton")
	answers:SetPoint("RIGHT", mats, "LEFT", -6, 0)
	answers:SetScript("OnClick", function() ESH.Find.toggle() end)
	-- (0.68.0, S25) the log (Log.lua)
	local log = Button(body, "Log", 40, "EnchSellerHelperLogButton")
	log:SetPoint("RIGHT", answers, "LEFT", -6, 0)
	log:SetScript("OnClick", function() ESH.Log.toggle() end)
	-- (0.74.0) the Restock window (Restock.lua)
	local restock = Button(body, "Restock", 62, "EnchSellerHelperRestockButton")
	restock:SetPoint("RIGHT", log, "LEFT", -6, 0)
	restock:SetScript("OnClick", function() ESH.Restock.toggle() end)
	Tip(restock, "The Restock window: type how many casts of each enchant you want to hold the materials for. It lists what that takes, what you have and what is short, prices it at the auction house, and its Buy button buys the next material, one purchase per click, never over what you pay at most. /esh restock opens it too.")
	Tip(log, "The log: everything the addon did and saw, with the time: lines sent, whispers in and out, invites, requests, trades, gold, AH scans, settings changed, pause, commands, errors. A tick box per kind, Find, Clear. /esh log opens it too.")
	Tip(answers, "Opens or closes the answers box: whoever answered your offers, with Find (target and ping them), Reply, what you gave them, and a Cast button for each enchant you offered them, with its skill-up arrow.")
	Tip(mats, "Every material your recipes take, with its price and where the price comes from, and when the auction house was last scanned. With this window open at the auction house, the addon scans the materials' prices by itself.")
	Tip(settings, "The settings (the cog in the title bar opens them too): the window's size, open the whisper list with this window, the answers box, the minimap button, how long whisper checks last, how long people stay on the whisper list, the Trade channel, the universal cut.")
end

-------------------------------------------------------------------------------
-- Sending buttons (a row's, and the list bar's)
-------------------------------------------------------------------------------

local KIND_TEXT = { SAY = "Say", YELL = "Yell", TRADE = "Trade" }
local KIND_TIP = {
	SAY = "Say this enchant's message (heard around you).",
	YELL = "Yell this enchant's message (heard across the zone).",
	TRADE = "Post this enchant's message in the Trade channel.",
}
local LIST_TIP = {
	SAY = "Say every ticked enchant in one line (heard around you).",
	YELL = "Yell every ticked enchant in one line (heard across the zone).",
	TRADE = "Post every ticked enchant in one line in the Trade channel.",
}

-- list: the list bar's button (the ticked list), else a row's (its enchant)
local function SendTip(kind, list)
	return function(self)
		local id = list and ESH.LIST or self:GetParent().id
		local msg, why = ESH.buildMessage(id, kind)
		local lines = { (list and LIST_TIP or KIND_TIP)[kind], "" , msg and ("|cffffffff" .. msg .. "|r") or ("|cffff6060Will not send: " .. tostring(why) .. "|r") }
		if kind == "TRADE" then
			local chan, name = ESH.tradeChannel()
			lines[#lines + 1] = chan and ("Channel " .. chan .. ": " .. tostring(name)) or ("|cffff8800You are not in the " .. tostring(ESH.db.tradeChannel) .. " channel here (only in cities).|r")
		end
		if ESH.lastSent[kind] then lines[#lines + 1] = "Last sent " .. ESH.ago(time() - ESH.lastSent[kind]) .. "." end
		return table.concat(lines, "\n")
	end
end

do -- the list bar: what is ticked, and the buttons that send it all in one line
	local count = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	count:SetPoint("TOPLEFT", 14, -216)
	count:SetJustifyH("LEFT")
	count:SetWordWrap(false)
	ui.tickCount = count

	local untick = Button(body, "Untick all", 80, "EnchSellerHelperUntickButton")
	untick:SetPoint("TOPRIGHT", -14, -211)
	untick:SetScript("OnClick", function() ESH.Enchants.untickAll() end)
	Tip(untick, "Empty the ticked list.")
	local whisper = Button(body, "Whisper", 66, "EnchSellerHelperListWhisper")
	whisper:SetPoint("RIGHT", untick, "LEFT", -10, 0)
	whisper:SetScript("OnClick", function() ESH.Whisper.toggleFor(ESH.LIST) end)
	Tip(whisper, "Opens the whisper list for the ticked list: click a name to whisper them every ticked enchant in one line; a check marks who you have whispered.")
	ui.listSend = { WHISPER = whisper }
	local prev = whisper
	for _, kind in ipairs({ "TRADE", "YELL", "SAY" }) do
		local b = Button(body, KIND_TEXT[kind], kind == "TRADE" and 52 or 46, "EnchSellerHelperList" .. KIND_TEXT[kind])
		b:SetPoint("RIGHT", prev, "LEFT", -4, 0)
		b:SetScript("OnClick", function() ESH.send(ESH.LIST, kind) end)
		Tip(b, SendTip(kind, true))
		ui.listSend[kind] = b
		prev = b
	end
	count:SetPoint("RIGHT", prev, "LEFT", -8, 0)
	local line = body:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 0.12)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", 12, ROWS_Y + 3)
	line:SetPoint("TOPRIGHT", -12, ROWS_Y + 3)
end

-------------------------------------------------------------------------------
-- The rows
-------------------------------------------------------------------------------

-- (0.95.0, S34) show and hide the parts of a row: each is anchored to the one beside it, and the name takes the room
local columns = select(2, ...).Columns.New({ id = "main", name = "Enchants", win = body, x = 1, y = ROWS_Y - 5, chain = true, flex = "name",
	redraw = function() ESH.refresh() end, cols = {
		{ key = "cast", label = "Cast", w = 44 }, { key = "tick", label = "Tick box", w = 22 }, { key = "skill", label = "Skill-up arrow", w = 26 }, { key = "name", label = "Enchant", w = NAME_W },
		{ key = "var", label = "{variable}", w = 64 }, { key = "price", label = "Price", w = 56 }, { key = "SAY", label = "Say", w = 46 }, { key = "YELL", label = "Yell", w = 46 },
		{ key = "TRADE", label = "Trade", w = 52 }, { key = "whisper", label = "Whisper", w = 66 }, { key = "msg", label = "Msg", w = 44 } } })

local function MakeRow(i)
	local row = CreateFrame("Frame", nil, body)
	row:SetSize(WIDTH - 40, ROW_H)
	row:SetPoint("TOPLEFT", 12, ROWS_Y - (i - 1) * ROW_H)

	local sel = row:CreateTexture(nil, "BACKGROUND")
	sel:SetAllPoints()
	sel:SetColorTexture(0.2, 0.5, 1, 0.18)
	sel:Hide()
	row.sel = sel

	local header = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	header:SetPoint("LEFT", 2, 0)
	row.header = header

	local cast = Button(row, "Cast", 44)
	cast:SetPoint("LEFT", 0, 0)
	-- the tick box: in the ticked list or not
	local tick = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	tick:SetSize(22, 22)
	tick:SetPoint("LEFT", cast, "RIGHT", 4, 0) -- (0.24.0) right of Cast
	tick:SetScript("OnClick", function(self) ESH.Enchants.tick(self:GetParent().id, self:GetChecked() and true or false) end)
	Tip(tick, "Tick to add this enchant to the ticked list: Say, Yell, Trade and Whisper above the list send every ticked enchant in one line, in the order you ticked them. The number on its icon is its place: {enchant1}, {enchant2} ... in a line.")
	row.tick = tick

	local icon = row:CreateTexture(nil, "ARTWORK")
	icon:SetSize(18, 18)
	icon:SetPoint("LEFT", tick, "RIGHT", 2, 0)
	row.icon = icon
	-- (0.17.0) its place in the ticked list, as a stack count on an item: {enchant1}, {enchant2} ... in a line
	local order = row:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	order:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 3, -2)
	order:Hide()
	row.order = order

	-- (0.16.0) the skill-up arrow, laid out as the game's recipe list does it (Blizzard_ProfessionsRecipeList.xml:
	-- a 26 x 15 button, the arrow at its right, the skill points left of the arrow)
	local skill = CreateFrame("Button", nil, row)
	skill:SetSize(26, 15)
	skill:SetPoint("LEFT", icon, "RIGHT", 0, 0)
	local arrow = skill:CreateTexture(nil, "OVERLAY")
	arrow:SetPoint("RIGHT", 0, -1)
	local ups = skill:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	ups:SetPoint("RIGHT", arrow, "LEFT", 0, 1)
	skill.icon, skill.text = arrow, ups
	skill:SetScript("OnEnter", function(self)
		local id = self:GetParent().id
		if not id then return end
		local d, n = ESH.Enchants.skillUp(id)
		if not d then return end
		local look = ESH.Enchants.SKILL_UP[d]
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local game = type(_G[look.game]) == "string" and _G[look.game] or nil
		local ok, line = pcall(string.format, game or "%s", game and n or look.what)
		GameTooltip:SetText(ok and line or look.what, ESH.Enchants.skillColor(d))
		if game then GameTooltip:AddLine(look.what .. ".", 1, 1, 1, true) end
		if n > 1 then GameTooltip:AddLine(("%d skill points each time."):format(n), 1, 1, 1, true) end
		if ESH.char and ESH.char.readAt then
			GameTooltip:AddLine("As of your Enchanting window " .. (ESH.Enchants.windowOpen() and "now." or (ESH.ago(time() - ESH.char.readAt) .. ".")), 0.6, 0.6, 0.6, true)
		end
		GameTooltip:Show()
	end)
	skill:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.skill = skill

	-- the buttons, right to left
	local msg = Button(row, "Msg", 44)
	msg:SetPoint("RIGHT", 0, 0)
	msg:SetScript("OnClick", function(self) -- (0.69.0, S30) a second click on the same enchant's closes the box, as Cancel does
		local id = self:GetParent().id
		if Win.box:IsShown() and Win.box.id == id then Win.box:Hide() else Win.editMessage(id) end
	end)
	Tip(msg, function(self)
		local id = self:GetParent().id
		local t, own, from = ESH.template(id)
		if from == "price" then return "This enchant's buttons send the price line (the Price button beside it):\n|cffffffff" .. t .. "|r\n\nClick to give it a message of its own instead, for every button." end
		if not own then return "This enchant goes out with each button's line (the lines at the top).\n\nClick to give it a message of its own, for every button." end
		return "This enchant's own message, for every button:\n|cffffffff" .. t .. "|r\n\nClick to change it."
	end)
	row.msg = msg
	local whisper = Button(row, "Whisper", 66)
	whisper:SetPoint("RIGHT", msg, "LEFT", -4, 0)
	whisper:SetScript("OnClick", function(self) ESH.Whisper.toggleFor(self:GetParent().id) end)
	Tip(whisper, "Opens the whisper list: the people around you. Click a name to whisper them this enchant's message; a check marks who you have whispered.")
	row.whisper = whisper
	local prev = whisper
	row.send = {}
	for _, kind in ipairs({ "TRADE", "YELL", "SAY" }) do
		local b = Button(row, KIND_TEXT[kind], kind == "TRADE" and 52 or 46)
		b:SetPoint("RIGHT", prev, "LEFT", -4, 0)
		b:SetScript("OnClick", function(self) ESH.send(self:GetParent().id, kind) end)
		Tip(b, SendTip(kind))
		row.send[kind] = b
		prev = b
	end
	-- (0.26.0) the price: opens the Price box (Pricing.lua); shows the price when the materials' prices are known
	local price = Button(row, "Price", 56)
	price:SetNormalFontObject("GameFontNormalSmall")
	price:SetHighlightFontObject("GameFontHighlightSmall")
	price:SetPoint("RIGHT", prev, "LEFT", -6, 0)
	price:SetScript("OnClick", function(self) ESH.Pricing.toggleFor(self:GetParent().id) end)
	Tip(price, function(self) return ESH.Pricing.tip(self:GetParent().id) end)
	row.price = price
	prev = price
	-- (0.21.0) Cast: the enchant, from here; (0.24.0) at the very left, before the tick box
	cast:SetScript("OnClick", function(self) ESH.Enchants.cast(self:GetParent().id) end)
	Tip(cast, function(self)
		local id = self:GetParent().id
		local e = id and ESH.Enchants.get(id)
		if not e then return end
		local n = ESH.Enchants.count(id)
		local lines = { e.enchant and ("Casts " .. e.name .. ". The cursor then waits for the item: click it in your bags, or the customer's item in the trade window's \"Will not be traded\" slot. Right-click or Escape cancels.")
			or ("Makes " .. e.name .. ".") }
		if not ESH.Enchants.windowOpen() then
			-- (0.22.0) the game casts it only with Enchanting open
			lines[#lines + 1] = "Enchanting is closed: Cast opens it, casts, and closes it again once the enchant is on (or you cancel)."
		end
		local rod = ESH.Enchants.missingTool(id) -- (0.66.0)
		if rod then lines[#lines + 1] = ("|cffff6060You have no %s: it needs one.|r"):format(rod)
		elseif n then lines[#lines + 1] = (n > 0 and ("You can make %d."):format(n)) or "|cffff6060You are out of materials for it.|r" end
		return table.concat(lines, "\n\n")
	end)
	row.cast = cast
	-- (0.24.0) its variable: a click puts it where you are typing, or in the line last clicked into
	local var = Button(row, "", 64)
	var:SetNormalFontObject("GameFontNormalSmall")
	var:SetHighlightFontObject("GameFontHighlightSmall")
	var:SetPoint("RIGHT", prev, "LEFT", -6, 0)
	var:SetScript("OnClick", function(self) Win.putVar(self:GetParent().id) end)
	Tip(var, function(self)
		local id = self:GetParent().id
		local v, e = id and ESH.Enchants.var(id), id and ESH.Enchants.get(id)
		if not (v and e) then return end
		return ("{%s} is %s: put in any line, an enchant's own message or a class whisper, its link goes there, ticked or not.\n\nClick to put it where you are typing, else in the %s line (the line you last clicked into)."):format(
			v, e.name, Win.lineWord(Win.lastLine()))
	end)
	row.var = var
	prev = var

	-- the name: hover for the game's tooltip, shift-click to put the link in chat
	local name = CreateFrame("Button", nil, row)
	name:SetPoint("LEFT", skill, "RIGHT", 2, 0)
	name:SetPoint("RIGHT", prev, "LEFT", -6, 0)
	name:SetHeight(ROW_H)
	local text = name:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("LEFT")
	text:SetHeight(ROW_H)
	text:SetJustifyH("LEFT")
	text:SetWordWrap(false)
	name.text = text
	-- (0.16.0) "[n]", right after the name as in the game's list; the name gives way to it when space runs out
	local count = name:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	count:SetPoint("LEFT", text, "RIGHT", 4, 0)
	row.count = count
	-- (0.37.0) the classes it is useful for, after the count (or the name)
	local codes = name:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	codes:SetPoint("LEFT", count, "RIGHT", 6, 0)
	codes:SetWordWrap(false)
	row.codes = codes
	name:SetScript("OnClick", function(self)
		local id = self:GetParent().id
		if not id then return end
		if IsShiftKeyDown() then InsertLink(ESH.Enchants.link(id))
		-- (0.84.0, the owner's choice) not in auto mode: a stray click on a name had the next whispers send that one
		-- enchant instead of the Auto line. The row's Whisper button still picks it.
		elseif ESH.Whisper.isOpen() and not (ESH.Auto and ESH.Auto.on()) then ESH.Whisper.open(id) end
	end)
	name:SetScript("OnEnter", function(self)
		local id = self:GetParent().id
		local e = id and ESH.Enchants.get(id)
		if not e then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local link = ESH.Enchants.link(id)
		local ok = link:find("|H", 1, true) ~= nil and pcall(GameTooltip.SetHyperlink, GameTooltip, link)
		if not ok then GameTooltip:SetText(e.name, 1, 1, 1, 1, true) end
		-- (0.16.0) how many you can make, and from what
		local n, from = ESH.Enchants.count(id)
		if n then
			GameTooltip:AddLine(("You can make %d%s."):format(n, from == "window" and " (as your Enchanting window counts it)" or " with what is in your bags"), 1, 1, 1, true)
			for _, m in ipairs(ESH.Enchants.materials(id)) do
				local short = m.have < (tonumber(m.need) or 0)
				GameTooltip:AddLine(("  %d x %s  (you have %d)"):format(m.need, m.name, m.have), short and 1 or 0.8, short and 0.4 or 0.8, short and 0.4 or 0.8, true)
			end
			-- (0.66.0) the rod it needs, red when you have none
			local rod = ESH.Enchants.missingTool(id)
			for _, t in ipairs(ESH.Enchants.tools(id)) do
				local miss = t == rod
				GameTooltip:AddLine(("  %s  (%s)"):format(t, miss and "you have none" or "you have it"), miss and 1 or 0.8, miss and 0.4 or 0.8, miss and 0.4 or 0.8, true)
			end
		else
			GameTooltip:AddLine("Open your Enchanting window once to count how many you can make.", 0.6, 0.6, 0.6, true)
		end
		GameTooltip:AddLine("Shift-click: put the link in your chat box.", 0.6, 0.8, 1, true)
		GameTooltip:Show()
	end)
	name:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.name = name

	columns:Row({ cast = cast, tick = tick, skill = skill, name = name, var = var, price = price, SAY = row.send.SAY, YELL = row.send.YELL, TRADE = row.send.TRADE, whisper = whisper, msg = msg })
	ui.rows[i] = row
	return row
end
for i = 1, ROWS do MakeRow(i) end

local function ShowEnchant(row, on)
	row.tick:SetShown(on)
	row.icon:SetShown(on)
	row.name:SetShown(on)
	if not on then row.skill:Hide(); row.order:Hide(); row.codes:Hide() end
	row.msg:SetShown(on)
	row.cast:SetShown(on)
	row.var:SetShown(on)
	row.price:SetShown(on)
	row.whisper:SetShown(on)
	for _, b in pairs(row.send) do b:SetShown(on) end
	row.header:SetShown(not on)
end

-- the scroll bar, beside the rows
do
	local bar = CreateFrame("Slider", "EnchSellerHelperScrollBar", body)
	bar:SetOrientation("VERTICAL")
	bar:EnableMouse(true)
	bar:SetSize(12, ROWS * ROW_H)
	bar:SetPoint("TOPRIGHT", -10, ROWS_Y)
	bar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(1, 1, 1, 0.06)
	bar:SetScript("OnValueChanged", function(_, value)
		if ui.drawing then return end
		local v = math.floor((value or 0) + 0.5)
		if v ~= ui.offset then ui.offset = v; Win.refresh() end
	end)
	ui.bar = bar
end

win:SetScript("OnMouseWheel", function(_, delta)
	ui.offset = math.max(0, math.min(math.max(0, #ui.list - ROWS), ui.offset - delta * 3))
	Win.refresh()
end)

local status = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetPoint("BOTTOMLEFT", 14, 12)
status:SetPoint("RIGHT", win, "RIGHT", -14, 0)
status:SetJustifyH("LEFT")
status:SetWordWrap(false)
ui.status = status

local empty = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
empty:SetPoint("TOPLEFT", 30, ROWS_Y - 40)
empty:SetPoint("RIGHT", win, "RIGHT", -30, 0)
empty:SetJustifyH("CENTER")
ui.empty = empty

-------------------------------------------------------------------------------
-- Drawing
-------------------------------------------------------------------------------

-- (0.18.0) Puts text ({enchant1}, {bracer1} ...) in a line where its cursor is, with a space before or after it
-- where a word or another {...} touches it. The game's macro window inserts the same way
-- (ChatFrameUtilOverrides.lua, forever branch: GetCursorPosition, the letter before it, Insert).
function Win.putText(edit, slot)
	if not edit:HasFocus() then edit:SetFocus() end
	local text = edit:GetText() or ""
	local pos = edit:GetCursorPosition() or #text
	if text:sub(pos, pos):match("[%w}]") then slot = " " .. slot end
	if text:sub(pos + 1, pos + 1):match("[%w{]") then slot = slot .. " " end
	edit:Insert(slot)
end

function Win.putSlot(edit, n) Win.putText(edit, ("{enchant%d}"):format(n)) end

-- (0.19.0) All: a place for every enchant where the cursor is. (0.44.0, the owner's call) always one {enchant}, which
-- holds however many are ticked ("A / B / C"); the 1, 2, 3 buttons are for words between them.
function Win.putAll(edit) Win.putText(edit, "{enchant}") end

-- (0.24.0) the line an enchant's variable goes into from the main window: All while it is used for every button,
-- else the line last clicked into (All to start with)
function Win.lastLine() return (ESH.db and ESH.db.useAll) and "ALL" or ui.previewKind or "ALL" end
-- Win.lineWord: near the top (the line rows need it)

-- (0.17.0) The lines as typed, each as it would go out now, with the ticked list when two or more are ticked, else
-- the first enchant listed (or the one ticked): its length right of it, and the line last clicked into in full under
-- them. Runs as you type, so it reads the boxes, not what is kept.
local function Typed(kind)
	local t = ESH.trim(ui.lines[kind].edit:GetText() or "")
	if kind == "ALL" and t == "" then t = ESH.DEFAULT_MESSAGE end
	return t
end
local function Effective(kind)
	-- (0.55.0) in auto mode the Auto line, when it has anything in it, is every button's
	if ESH.Auto and ESH.Auto.on() and ui.lines.AUTO and not ESH.Auto.ownLines() then
		local a = ESH.trim(ui.lines.AUTO.edit:GetText() or "")
		if a ~= "" then return a end
	end
	if kind == "AUTO" then return Typed("ALL") end
	if kind == "ALL" or ESH.db.useAll then return Typed("ALL") end
	local t = Typed(kind)
	return t ~= "" and t or Typed("ALL")
end
function Win.paintLines()
	if not (ESH.db and win:IsShown() and ui.lines) then return end
	local ticked = ESH.Enchants.tickedIDs()
	local links, many, ids
	if #ticked > 1 then
		links, many, ids = ESH.tickedLinks(), true, ticked
	else
		local id = ticked[1]
		if not id then for _, r in ipairs(ui.list) do if r.id then id = r.id break end end end
		links, ids = id and ESH.Enchants.link(id), { id }
	end
	local auto = ESH.Auto and ESH.Auto.on() -- (0.51.0) the lines as auto mode fills them
	if auto then links, many = true, true end
	local function Raw(kind)
		local key = (kind == "ALL" or kind == "AUTO" or ESH.db.useAll or Typed(kind) == "") and "ALL" or kind
		if auto then return ESH.Auto.build(Effective(kind), nil, ESH.Auto.ownPrice(key)) end
		if not links then return nil end
		return ESH.fill(Effective(kind), links, ids, ESH.priceAfterOn(key))
	end
	-- (0.85.0, the owner's yes) nothing ticked, Auto off, and the line does not name its enchants: the bar, the macros
	-- and the whisper list send nothing (ESH.rawMessageFor), so the first enchant's link here is only an example of the
	-- length and is said to be one, never shown as what goes out
	local function Example(kind) return #ticked == 0 and not auto and not ESH.onlyNamed(Effective(kind)) end
	-- (0.54.0) with the Loc tick's city code in front, as it goes out
	local function Out(kind)
		local out, why, extra = Raw(kind)
		return ESH.withLoc(out), why, extra
	end
	local function Len(out)
		local len = ("%d/%d"):format(#out, ESH.MAX_CHAT)
		return #out > ESH.MAX_CHAT and ("|cffff6060" .. len .. "|r") or len
	end
	for kind, line in pairs(ui.lines) do
		local used = kind == "ALL" or not ESH.db.useAll
		-- (0.55.0) auto mode with an Auto line: that line is every button's, the others rest
		local ownLines = ESH.Auto and ESH.Auto.ownLines() -- (0.86.0) the Auto row's tick is off: the Auto line rests
		local autoLine = auto and not ownLines and ui.lines.AUTO and ESH.trim(ui.lines.AUTO.edit:GetText() or "") ~= ""
		if kind == "AUTO" then used = (auto and not ownLines) and true or false elseif autoLine then used = false end
		local empty = (line.edit:GetText() or "") == ""
		line.edit:SetAlpha(used and 1 or 0.45)
		line.label:SetAlpha(used and 1 or 0.45)
		line.hint:SetShown(kind ~= "ALL" and empty and not line.edit:HasFocus())
		local out, why = nil, nil
		if used and links then out, why = Out(kind) end
		line.len:SetText((not used or not links) and "" or (out and Len(out) or "|cffff6060will not send|r"))
		-- (0.48.0) the whole line, for the tooltip on its length
		local word = Win.lineWord(kind)
		if not used then
			line.full = (kind == "AUTO" and auto and "The Auto line is not used: its tick box is off, so each button sends its own line with the enchants auto mode picks.")
				or (kind == "AUTO" and "The Auto line is used only while Auto is ticked, at the left of this row.")
				or (autoLine and ("%s is not used while Auto is ticked: every button sends the Auto line."):format(word))
				or ("%s is not used while every button sends the All line."):format(word)
		elseif not links then line.full = nil
		elseif out and Example(kind) then line.full = ("%s: no enchant is ticked, so the bar, the macros and the whisper list send nothing.\n\nWith one enchant it would be (%s):\n\n|cffffffff%s|r"):format(word, Len(out), out)
		elseif out then line.full = ("%s goes out as (%s):\n\n|cffffffff%s|r"):format(word, Len(out), out)
		else line.full = ("|cffff6060%s will not send: %s|r"):format(word, tostring(why)) end
	end

	local kind = ESH.db.useAll and "ALL" or ui.previewKind or "SAY"
	local word = (ESH.db.useAll and "Every button") or Win.lineWord(kind)
	local out, why, left = Out(kind)
	if auto then
		local n = type(left) == "table" and #left or 0
		ui.tickCount:SetText(out and ("Auto%s: %d enchant%s |cff888888(%d/%d)|r"):format(ESH.Auto.mode() > 1 and " " .. ESH.Auto.mode() or "", n, n == 1 and "" or "s", #out, ESH.MAX_CHAT) or "Auto: |cffff6060nothing to send|r")
		if out then
			ui.preview:SetText(("%s, auto (%s): %s"):format(word, Len(out), out))
			ui.previewFull = ("%s, auto mode (%s); a whisper keeps only what their class wants:\n\n|cffffffff%s|r"):format(word, Len(out), out)
		else
			ui.preview:SetText(("|cffff6060%s will not send: %s|r"):format(word, tostring(why)))
			ui.previewFull = ui.preview:GetText()
		end
		return
	end
	local leftOut = (many and left and left > 0) and ("  |cff888888(leaves out %d of the ticked)|r"):format(left) or ""
	if #ticked == 0 then
		ui.tickCount:SetText("|cff888888Tick enchants to send several in one line.|r")
	elseif not out then
		ui.tickCount:SetText(("Ticked: %d |cffff6060will not send|r"):format(#ticked))
	else
		ui.tickCount:SetText(("Ticked: %d %s(%d/%d)|r"):format(#ticked, #out > ESH.MAX_CHAT and "|cffff6060too long " or "|cff888888", #out, ESH.MAX_CHAT))
	end
	if not links then
		ui.preview:SetText("{enchant} is where the link goes; {enchant1}, {enchant2} ... the first, second ... ticked enchant.")
		ui.previewFull = nil
	elseif not out then
		ui.preview:SetText(("|cffff6060%s will not send: %s|r"):format(word, tostring(why)))
		ui.previewFull = ui.preview:GetText()
	elseif Example(kind) then
		ui.preview:SetText(("|cffff6060%s: nothing to send, no enchant is ticked.|r Tick some, turn on Auto, or use a row's own button."):format(word))
		ui.previewFull = ("%s: no enchant is ticked, so the bar, the macros and the whisper list send nothing. Tick enchants, turn on Auto, or use the buttons on an enchant's own row.\n\nWith one enchant it would be (%s):\n\n|cffffffff%s|r"):format(word, Len(out), out)
	elseif many then
		ui.preview:SetText(("%s, ticked list (%s): %s%s"):format(word, Len(out), out, leftOut))
		ui.previewFull = ("%s, ticked list (%s):%s\n\n|cffffffff%s|r"):format(word, Len(out), leftOut, out)
	else
		ui.preview:SetText(("%s goes out as (%s): %s"):format(word, Len(out), out))
		ui.previewFull = ("%s goes out as (%s):\n\n|cffffffff%s|r"):format(word, Len(out), out)
	end
end

-- (0.38.0) an enchant's name as the main window lists it: "Enchant Bracer - Minor Deflection" -> "Minor Deflection"
function Win.shortName(e)
	local name = tostring(e and e.name or "?")
	return name:match("^Enchant%s.-%s%-%s(.+)$") or name
end

function Win.refresh()
	if not (ESH.db and win:IsShown()) then return end
	ui.drawing = true
	ui.title:SetText("Ench Seller Helper") -- (0.60.0, S7: the version is shown in the settings window only)
	for _, line in pairs(ui.lines) do
		if not line.edit:HasFocus() then line.edit:SetText(line.kept()) end
	end
	ui.useAll:SetChecked(ESH.db.useAll and true or false)
	ui.useAuto:SetChecked(not ESH.db.autoOwnLines)
	ui.useAuto:SetAlpha((ESH.Auto and ESH.Auto.on()) and 1 or 0.5)
	for key, line in pairs(ui.lines) do if line.priceAfter then line.priceAfter:SetChecked(ESH.priceAfterOn(key)) end end -- (0.47.0)
	ui.all:SetChecked(ESH.db.showAll and true or false)

	local list, count = ESH.Enchants.rows(ESH.db.showAll, ui.find)
	ui.list = list
	ui.offset = math.max(0, math.min(ui.offset, math.max(0, #list - ROWS)))
	ui.bar:SetMinMaxValues(0, math.max(0, #list - ROWS))
	ui.bar:SetValue(ui.offset)
	ui.bar:SetShown(#list > ROWS)

	-- the ticked list (its place in it: {enchant1}, {enchant2} ...), the lines' lengths, the preview
	local ticked, isTicked = ESH.Enchants.tickedIDs(), {}
	for i, id in ipairs(ticked) do isTicked[id] = i end
	-- (0.24.0) a line that names its enchants ({bracer1}) needs nothing ticked
	for kind, b in pairs(ui.listSend) do b:SetEnabled(#ticked > 0 or ESH.onlyNamed((ESH.lineFor(kind)))) end
	-- (0.20.0) the whisper list is of use with nothing ticked when a class has a whisper of its own
	if ESH.Classes and ESH.Classes.any() then ui.listSend.WHISPER:SetEnabled(true) end
	-- (0.51.0) auto mode picks its own enchants: the bar is always on (Auto.lua)
	if ESH.Auto then
		ESH.Auto.paint()
		if ESH.Auto.on() then for _, b in pairs(ui.listSend) do b:SetEnabled(true) end end
	end
	Win.paintLines()

	for i, row in ipairs(ui.rows) do
		local r = list[ui.offset + i]
		row.id = r and r.id or nil
		if not r then
			row:Hide()
		elseif r.header then
			row:Show()
			ShowEnchant(row, false)
			row.sel:Hide()
			row.header:SetText(r.header)
		else
			row:Show()
			ShowEnchant(row, true)
			row.icon:SetTexture(r.e.icon or "Interface\\Icons\\Trade_Engraving")
			-- (0.38.0) the owner's ask: under its slot heading an enchant shows without "Enchant <slot> - " (the
			-- heading says it): "Minor Deflection" under Bracer. Display only: links and chat keep the full name.
			row.name.text:SetText(r.e.enchant and Win.shortName(r.e) or ("|cffaaaaaa" .. tostring(r.e.name) .. "|r"))
			-- (0.16.0) the skill-up arrow, as the game's list: the number only beside an orange arrow, when over 1
			local d, ups = ESH.Enchants.skillUp(r.id)
			if d then
				local look = ESH.Enchants.SKILL_UP[d]
				local hasAtlas = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(look.atlas)
				if hasAtlas then
					row.skill.icon:SetAtlas(look.atlas, true)
					row.skill.icon:Show()
				else
					row.skill.icon:Hide()
				end
				local showUps = (d == 0 and ups > 1) or not hasAtlas
				row.skill.text:SetText(hasAtlas and tostring(ups) or ("+" .. (ups > 1 and ups or "")))
				row.skill.text:SetTextColor(ESH.Enchants.skillColor(d))
				row.skill.text:SetShown(showUps)
				row.skill:Show()
			else
				row.skill:Hide()
			end
			-- how many you can make: "[n]" when over 0, as the game's list
			local n = ESH.Enchants.count(r.id)
			local showCount = n ~= nil and n > 0
			row.count:SetText(showCount and ("[%d]"):format(n) or "")
			-- (0.37.0) then the classes it is useful for, as three-letter codes (Classes.codesFor)
			local codes = ESH.Classes and ESH.Classes.codesFor(r.id) or ""
			row.codes:ClearAllPoints()
			row.codes:SetPoint("LEFT", showCount and row.count or row.name.text, "RIGHT", 6, 0)
			row.codes:SetText(codes)
			row.codes:SetShown(codes ~= "")
			row.count:SetShown(showCount)
			local room = row.name:GetWidth()
			if not room or room <= 0 then room = NAME_W end
			row.name.text:SetWidth(room)
			local textW = row.name.text:GetStringWidth()
			if textW then
				local codesW = codes ~= "" and ((row.codes:GetStringWidth() or 60) + 6) or 0
				row.name.text:SetWidth(math.max(1, math.min(room - (showCount and ((row.count:GetStringWidth() or 24) + 4) or 0) - codesW, textW)))
			end
			row.var:SetText("{" .. tostring(ESH.Enchants.var(r.id) or "?") .. "}")
			local _, own, from = ESH.template(r.id)
			row.msg:SetText((own and from ~= "price") and "Msg|cffffd100*|r" or "Msg")
			-- (0.26.0) the price: what Pricing works out from the materials' prices, else "Price"
			local price = ESH.Pricing.price(r.id)
			row.price:SetText(price and ((from == "price" and "|cff40ff40" or "") .. ESH.Pricing.money(price) .. (from == "price" and "|r" or "")) or "|cff999999Price|r")
			row.tick:SetChecked(isTicked[r.id] and true or false)
			row.order:SetText(isTicked[r.id] and tostring(isTicked[r.id]) or "")
			row.order:SetShown(isTicked[r.id] ~= nil and #ticked > 1)
			local whisperFor = ESH.Whisper.isOpen() and ESH.Whisper.picked()
			row.sel:SetShown(whisperFor == r.id or (whisperFor == ESH.LIST and isTicked[r.id]) or (whisperFor and ESH.priceOf(whisperFor) == r.id) or false)
		end
	end

	local known = 0
	for _ in pairs(ESH.char.enchants) do known = known + 1 end
	if known == 0 then
		ui.empty:SetText("No enchants yet.\n\nOpen your Enchanting window once (the Open Enchanting button, or your spellbook):\nyour enchants are read from it and listed here.")
		ui.empty:Show()
	elseif count == 0 then
		ui.empty:SetText(ui.find ~= "" and "No enchant matches that." or "No enchants among your recipes: tick All recipes to see them all.")
		ui.empty:Show()
	else
		ui.empty:Hide()
	end
	local skill = ESH.char.skill and ("Enchanting " .. ESH.char.skill .. "/" .. tostring(ESH.char.maxSkill or "?")) or "Enchanting"
	local read = ESH.char.readAt and (", read " .. ESH.ago(time() - ESH.char.readAt)) or ""
	ui.status:SetText(("%d enchant(s) listed. %s%s; %s. Shift-click a name to link it in chat; Cast casts it."):format(count, skill, read, ESH.Scan and ESH.Scan.short() or ""))
	ui.drawing = false
end
table.insert(ESH.refreshers, Win.refresh)

-- (0.36.0) The skill-up arrow and "[n]" for other windows (the Classes window), drawn as the rows here draw them.
-- makeSkill: a 26 x 15 frame, the arrow at its right and the skill points left of it (as the game's recipe list).
function ESH.makeSkill(parent)
	local skill = CreateFrame("Frame", nil, parent)
	skill:SetSize(26, 15)
	local arrow = skill:CreateTexture(nil, "OVERLAY")
	arrow:SetPoint("RIGHT", 0, -1)
	local ups = skill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	ups:SetPoint("RIGHT", arrow, "LEFT", 0, 1)
	skill.icon, skill.text = arrow, ups
	return skill
end
-- Shows an enchant's arrow (hidden when it gives no skill now) on a frame from makeSkill.
function ESH.paintSkill(skill, id)
	if not id then skill:Hide() return end
	local d, n = ESH.Enchants.skillUp(id)
	if not d then skill:Hide() return end
	n = tonumber(n) or 1
	local look = ESH.Enchants.SKILL_UP[d]
	local hasAtlas = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(look.atlas)
	if hasAtlas then skill.icon:SetAtlas(look.atlas, true); skill.icon:Show() else skill.icon:Hide() end
	skill.text:SetText(hasAtlas and tostring(n) or ("+" .. (n > 1 and n or "")))
	skill.text:SetTextColor(ESH.Enchants.skillColor(d))
	skill.text:SetShown((d == 0 and n > 1) or not hasAtlas)
	skill:Show()
end
-- " [n]" (how many you can make) after a name, as the rows here; "" when none or not known.
function ESH.countText(id)
	local n = id and ESH.Enchants.count(id)
	return (n and n > 0) and ("  |cffffffff[%d]|r"):format(n) or ""
end

win:SetScript("OnShow", function() Win.refresh() end)
win:SetScript("OnHide", function() if ESH.Whisper then ESH.Whisper.close() end end)

-- (0.33.0) The window's size (ESH.scale, Settings' - and +, /esh scale). The whisper list is part of the window, so it
-- follows. The saved place (db.pos) is in the window's own scale, so the window keeps its anchor and grows from it.
function Win.applyScale()
	if win.SetScale then win:SetScale(ESH.scale()) end
end

function Win.show()
	-- (0.61.0, S13) paused: the settings instead, where the Pause tick is
	if ESH.paused then if ESH.Settings then ESH.Settings.open() end return end
	Win.applyScale()
	if ESH.db and type(ESH.db.pos) == "table" and ESH.db.pos[1] then
		local p = ESH.db.pos
		win:ClearAllPoints()
		win:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
	end
	win:Show()
	ESH.syncCollapsed(win)
	if ESH.db and ESH.db.openWhisper and ESH.Whisper and not ESH.Whisper.isOpen() then
		ESH.Whisper.open(ESH.Whisper.recipeID)
	end
	Win.refresh()
end
function Win.hide() win:Hide() end
-- (0.16.0) how many you can make follows your bags
ESH.on("BAG_UPDATE_DELAYED", function() Win.refresh() end)
function Win.toggle()
	if ESH.paused and ESH.Settings then ESH.Settings.toggle() return end -- (0.61.0) the key binding and the minimap button too
	if win:IsShown() then win:Hide() else Win.show() end
end
function Win.isShown() return win:IsShown() and true or false end

-------------------------------------------------------------------------------
-- An enchant's own message
-------------------------------------------------------------------------------

local box = CreateFrame("Frame", "EnchSellerHelperOwnMessageFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
box:SetSize(540, 128)
box:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
box:SetFrameStrata("DIALOG")
box:EnableMouse(true)
box:Hide()
Backdrop(box)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperOwnMessageFrame") end
Win.box = box
do
	local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetPoint("RIGHT", box, "RIGHT", -12, 0)
	title:SetJustifyH("LEFT")
	title:SetWordWrap(false)
	box.title = title
	local edit = CreateFrame("EditBox", "EnchSellerHelperOwnMessageEdit", box, "InputBoxTemplate")
	edit:SetSize(510, 20)
	edit:SetPoint("TOPLEFT", 18, -32)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(ESH.MAX_CHAT)
	box.edit = edit
	local info = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	info:SetPoint("TOPLEFT", 14, -58)
	info:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	info:SetJustifyH("LEFT")
	info:SetWordWrap(false)
	box.info = info
	local function Update()
		local id = box.id
		if not id then return end
		local t = ESH.trim(edit:GetText())
		if t == "" then
			box.info:SetText("Empty: it goes out with each button's line. {enchant} is where the link goes.")
			return
		end
		local out, why = ESH.fill(t, ESH.Enchants.link(id), { id }, ESH.priceAfterOn("ALL"))
		if not out then box.info:SetText("|cffff6060Will not send: " .. tostring(why) .. "|r") return end
		local color = #out > ESH.MAX_CHAT and "|cffff6060" or ""
		box.info:SetText(("%s%d/%d|r with the link, for every button. Empty: each button's line. {enchant} is where the link goes."):format(color, #out, ESH.MAX_CHAT))
	end
	box.update = Update
	edit:SetScript("OnTextChanged", Update)
	local save = Button(box, "Save", 90, "EnchSellerHelperOwnMessageSave")
	save:SetPoint("BOTTOMRIGHT", -12, 12)
	local function Save() ESH.setTemplate(box.id, edit:GetText()); box:Hide() end
	save:SetScript("OnClick", Save)
	edit:SetScript("OnEnterPressed", Save)
	edit:SetScript("OnEscapePressed", function() box:Hide() end)
	local default = Button(box, "Use default", 100, "EnchSellerHelperOwnMessageDefault")
	default:SetPoint("RIGHT", save, "LEFT", -6, 0)
	default:SetScript("OnClick", function() ESH.setTemplate(box.id, nil); box:Hide() end)
	Tip(default, "Forget this enchant's own message: it goes out with each button's line again.")
	local cancel = Button(box, "Cancel", 80, "EnchSellerHelperOwnMessageCancel")
	cancel:SetPoint("RIGHT", default, "LEFT", -6, 0)
	cancel:SetScript("OnClick", function() box:Hide() end)
	box:SetScript("OnHide", function() edit:ClearFocus() end)
end

-- (0.24.0) Puts an enchant's variable ({bracer1}) where you are typing: the Classes window's message or an enchant's
-- own message when the cursor is in one (a click on a button leaves it there), else the line last clicked into.
function Win.putVar(recipeID)
	local v = recipeID and ESH.Enchants.var(recipeID)
	if not v then return end
	local text = "{" .. v .. "}"
	local C = ESH.Classes
	if C and C.frame:IsShown() and C.ui.edit:HasFocus() then C.put(text) return end
	if box:IsShown() and box.edit:HasFocus() then Win.putText(box.edit, text); box.update() return end
	local line = ui.lines[Win.lastLine()]
	Win.putText(line.edit, text)
	line.keep(line.edit)
end

function Win.editMessage(recipeID)
	local e = recipeID and ESH.Enchants.get(recipeID)
	if not e then return end
	box.id = recipeID
	box.title:SetText("Message for " .. tostring(e.name))
	local own = ESH.db.messages[recipeID]
	box.edit:SetText(type(own) == "string" and own or "")
	box:Show()
	box.edit:SetFocus()
	box.update()
end
