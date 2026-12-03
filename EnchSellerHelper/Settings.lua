--[[
	Ench Seller Helper  -  the settings window (0.10.0; loaded last, see the .toc): /esh settings, the Settings button
	in the main window, the cog in its title bar (0.12.0), or a right-click on the minimap button.

	* Open the whisper list with the window (db.openWhisper, off to start with): each time the main window opens, the
	  whisper list opens beside it (Window.show), for the enchant last picked for it, else the ticked list.
	* The settings the slash commands set, in one place: the minimap button (db.minimap.show, /esh minimap), how long
	  a whisper check lasts (db.forgetAfter, /esh forget), how long someone stays on the whisper list after they were
	  last seen (db.nearbyMinutes, /esh nearby), the channel the Trade buttons post in (db.tradeChannel,
	  /esh channel).
	* A box keeps what is typed on Enter or when it loses focus; Escape puts back the saved value. A value that makes
	  no sense (letters, under the least allowed) is not kept: the box shows the saved one again.
	* The window folds to its title bar like the others (ESH.collapsible) and Escape closes it.
	* (0.11.0) Its title shows the version you are running, as the main window's does.
]]

local ESH = _G.EnchSellerHelper
local S = {}
ESH.Settings = S
local Tip = ESH.tip

local WIDTH, HEIGHT = 440, 214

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
local ui = { checks = {}, boxes = {} }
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

-- a tick box with its text; get() says whether it is ticked, set(on) changes the setting
local function Check(name, y, text, tip, get, set)
	local c = CreateFrame("CheckButton", name, body, "UICheckButtonTemplate")
	c:SetSize(24, 24)
	c:SetPoint("TOPLEFT", 12, y)
	c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); ESH.refresh() end)
	Tip(c, tip)
	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("LEFT", c, "RIGHT", 4, 0)
	label:SetText(text)
	c.label, c.get = label, get
	ui.checks[#ui.checks + 1] = c
	return c
end

-- a box with text before and after it; get() gives the saved value as text, set(text) keeps it when it makes sense
local function Box(name, y, before, width, after, tip, get, set, numeric)
	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("TOPLEFT", 16, y - 4)
	label:SetText(before)
	local e = CreateFrame("EditBox", name, body, "InputBoxTemplate")
	e:SetSize(width, 20)
	e:SetPoint("LEFT", label, "RIGHT", 10, 0)
	e:SetAutoFocus(false)
	if numeric and e.SetNumeric then e:SetNumeric(true) end
	local function Save(self)
		set(ESH.trim(self:GetText()))
		self:SetText(get())
		ESH.refresh()
	end
	e:SetScript("OnEnterPressed", function(self) Save(self); self:ClearFocus() end)
	e:SetScript("OnEditFocusLost", function(self) if ESH.db and self:GetText() ~= get() then Save(self) end end)
	e:SetScript("OnEscapePressed", function(self) self:SetText(get()); self:ClearFocus() end)
	Tip(e, tip)
	local rest = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	rest:SetPoint("LEFT", e, "RIGHT", 8, 0)
	rest:SetText(after)
	e.get = get
	ui.boxes[#ui.boxes + 1] = e
	return e
end

Check("EnchSellerHelperSettingsOpenWhisper", -34, "Open the whisper list whenever the window opens",
	"Each time you open the Ench Seller Helper window (/esh or the minimap button), the whisper list opens beside it.",
	function() return ESH.db.openWhisper end,
	function(on) ESH.db.openWhisper = on end)

ui.minimap = Check("EnchSellerHelperSettingsMinimap", -60, "Show the minimap button",
	"The Enchanting button on the edge of your minimap (same as /esh minimap on or off).",
	function() return ESH.Minimap and ESH.Minimap.db and ESH.Minimap.db() and ESH.Minimap.db().show end,
	function(on)
		if ESH.Minimap and ESH.Minimap.set then ESH.Minimap.set(on)
		elseif ESH.Minimap and ESH.Minimap.db and ESH.Minimap.db() then ESH.Minimap.db().show = on end
	end)

Box("EnchSellerHelperSettingsForget", -96, "Whisper checks last", 44, "minutes (0: until you clear them)",
	"How long a check stays beside someone you whispered. While it is there, whispering them again asks first. Same as /esh forget <minutes>.",
	function() return tostring(ESH.db.forgetAfter) end,
	function(text)
		local n = tonumber(text)
		if n and n >= 0 then ESH.db.forgetAfter = math.floor(n) end
	end, true)

Box("EnchSellerHelperSettingsNearby", -124, "People stay on the whisper list", 44, "minutes after last seen",
	"How long someone stays on the whisper list after you last saw them (their nameplate, a /say, a zone scan). Same as /esh nearby <minutes>.",
	function() return tostring(ESH.db.nearbyMinutes) end,
	function(text)
		local n = tonumber(text)
		if n and n >= 1 then ESH.db.nearbyMinutes = math.floor(n) end
	end, true)

ui.channel = Box("EnchSellerHelperSettingsChannel", -152, "The Trade buttons post in", 120, "",
	"The channel the Trade buttons and the Trade macro post in: its name (the first joined channel whose name starts with it, \"Trade\" finds \"Trade - City\") or its number. Same as /esh channel.",
	function() return tostring(ESH.db.tradeChannel) end,
	function(text) if text ~= "" then ESH.db.tradeChannel = text end end)

do
	local status = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	status:SetPoint("TOPLEFT", 16, -180)
	status:SetPoint("RIGHT", body, "RIGHT", -16, 0)
	status:SetJustifyH("LEFT")
	status:SetWordWrap(false)
	ui.channelStatus = status
end

function S.refresh()
	if not (ESH.db and frame:IsShown()) then return end
	ui.title:SetText("Ench Seller Helper settings  |cffccccccv" .. ESH.version() .. "|r")
	for _, c in ipairs(ui.checks) do c:SetChecked(c.get() and true or false) end
	ui.minimap:SetEnabled(ESH.Minimap and ESH.Minimap.set ~= nil)
	for _, e in ipairs(ui.boxes) do
		if not e:HasFocus() then e:SetText(e.get()) end
	end
	local id, name = ESH.tradeChannel()
	ui.channelStatus:SetText(id and ("Now: channel " .. id .. ", " .. tostring(name)) or "Not joined here (Trade chat is only in cities); the buttons find it again once you are in it.")
end
table.insert(ESH.refreshers, S.refresh)

function S.open()
	frame:Show()
	ESH.syncCollapsed(frame)
	S.refresh()
end
function S.close() frame:Hide() end
function S.toggle() if frame:IsShown() then frame:Hide() else S.open() end end
