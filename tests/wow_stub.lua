-- A fake World of Warcraft: Forever client, for running Ench Seller Helper headlessly under Lua 5.1.
--
-- Its frame, event and hardware-event core is Item Sniper's tests/wow_stub.lua (usshadowop/item_sniper), cut down
-- to what this addon uses, with what it needs added: chat sending and channels, the profession window
-- (C_TradeSkillUI), units and nameplates, and /who. Like Item Sniper's, it is only what we believe the game does:
-- when the game disagrees, the game wins (fix the stub and say where the knowledge came from).
--
-- The hardware-event rule: W.press(fn) runs fn as a click or key press. A restricted call (HasRestrictions in the
-- forever branch's API documentation: C_ChatInfo.SendChatMessage, C_FriendList.SendWho) made outside one is
-- logged in W.violations. W.click(button) clicks a button that way.

local W = {}
_G.WOWSTUB = W

W.now = 0
W.frames = {}
W.chat = {}             -- lines the addon printed
W.hw = false            -- true while simulating a click / key press
W.violations = {}       -- restricted calls made outside a hardware event
W.sent = {}             -- chat lines sent: { msg, chatType, language, target, t }

function GetTime() return W.now end
function time() return 1700000000 + math.floor(W.now) end
function date() return "d" end
-- your money in copper [general knowledge: GetMoney(), unchecked for Forever]; W.money sets it
function GetMoney() return W.money or 0 end
function InCombatLockdown() return W.combat or false end -- W.combat: in combat
function GetBuildInfo() return "1.60.1", "71139", "Nov 25 2026", 16001 end
C_AddOns = { GetAddOnMetadata = function(_, field) return field == "Version" and W.version or nil end } -- W.version: from the .toc
SOUNDKIT = { ALARM_CLOCK_WARNING_3 = 12889, RAID_WARNING = 8959, TELL_MESSAGE = 3081, LOOT_WINDOW_COIN_SOUND = 120 }
function PlaySound(kit)
	W.sounds = (W.sounds or 0) + 1
	if kit == SOUNDKIT.TELL_MESSAGE then W.whisperSounds = (W.whisperSounds or 0) + 1 end -- (never: the owner's rule)
end
function IsShiftKeyDown() return W.shift or false end
function IsControlKeyDown() return W.ctrl or false end
function IsAltKeyDown() return W.alt or false end
SlashCmdList = {}
UISpecialFrames = {}
Constants = { ChatFrameConstants = { MaxChatChannels = 20 } } -- [doc] ChatConstantsDocumentation
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) W.chat[#W.chat + 1] = msg; if W.verbose then print("  [chat] " .. msg) end end }
W.tooltipLines = {}
GameTooltip = setmetatable({
	SetText = function(_, text) W.tooltipLines[#W.tooltipLines + 1] = tostring(text) end,
	AddLine = function(_, text) W.tooltipLines[#W.tooltipLines + 1] = tostring(text) end,
	SetHyperlink = function(_, link) W.tooltipLink = link end,
}, { __index = function() return function() end end })
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, PRIEST = { r = 1, g = 1, b = 1 } }

-- the chat box: a shift-clicked link goes into it
ChatFrameUtil = {
	InsertLink = function(link) W.inserted = link; return true end,
	-- opens the chat box with "/w name " typed in, ready for the player's own words; sends nothing [ChatFrameUtil.lua]
	SendTell = function(name) W.tellTo = name end,
}

-------------------------------------------------------------------------------
-- frames (Item Sniper's, cut down)
-------------------------------------------------------------------------------

local Frame = {}
Frame.__index = function(t, k)
	if Frame[k] then return Frame[k] end
	-- widget methods are PascalCase; anything else is a plain field
	if type(k) == "string" and k:match("^%u") then return function() end end
	return nil
end
-- Geometry, as the game keeps it (0.95.0, for the column tests): GetNumPoints and GetPoint(i) with the parent named; a
-- second SetPoint for the same point replaces the first; a parent that can change. (GetPoint() with no number answers
-- as the older tests here expect: the last SetPoint as it was called.)
local Geo = {}
function Geo.Add(self, point, rel, relPoint, x, y)
	if rel == nil or type(rel) == "number" then rel, relPoint, x, y = rawget(self, "_parent"), point, rel, relPoint
	elseif type(relPoint) == "number" then relPoint, x, y = point, relPoint, x end
	local pts = rawget(self, "_npts") or {}
	rawset(self, "_npts", pts)
	local n = { point, rel, relPoint or point, x or 0, y or 0 }
	for i, q in ipairs(pts) do if q[1] == point then pts[i] = n return end end
	pts[#pts + 1] = n
end
function Geo.All(self, rel) rel = rel or rawget(self, "_parent"); rawset(self, "_npts", { { "TOPLEFT", rel, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0 } }) end
function Geo.Num(self) return #(rawget(self, "_npts") or {}) end
function Geo.Get(self, i) local q = (rawget(self, "_npts") or {})[i]; if q then return unpack(q, 1, 5) end end
local function NewRegion(parent)
	return setmetatable({ _text = "", _parent = parent, _shown = true }, {
		__index = function(t, k)
			if k == "SetPoint" then return function(self, ...) rawset(self, "_points", { { ... } }); Geo.Add(self, ...) end end
			if k == "SetAllPoints" then return Geo.All end
			if k == "ClearAllPoints" then return function(self) rawset(self, "_npts", nil) end end
			if k == "GetNumPoints" then return Geo.Num end
			if k == "GetPoint" then return Geo.Get end
			if k == "SetParent" then return function(self, p) rawset(self, "_parent", p) end end
			if k == "SetWidth" then return function(self, w) rawset(self, "_w", w) end end
			if k == "GetWidth" then return function(self) return rawget(self, "_w") or 0 end end
			if k == "SetText" then return function(self, s) self._text = s end end
			if k == "GetText" then return function(self) return self._text end end
			if k == "Show" then return function(self) self._shown = true end end
			if k == "Hide" then return function(self) self._shown = false end end
			if k == "SetShown" then return function(self, v) self._shown = v and true or false end end
			if k == "IsShown" then return function(self) return self._shown end end
			if k == "GetParent" then return function(self) return self._parent end end
			if k == "SetTexture" then return function(self, tex) self._texture = tex end end
			if k == "SetAtlas" then return function(self, atlas) self._atlas = atlas; return W.atlases[atlas] ~= nil end end
			if k == "GetAtlas" then return function(self) return self._atlas end end
			-- the file ID behind a texture set by its path (W.iconIDs[path]; nil when the test names none)
			if k == "GetTextureFileID" then return function(self) return W.iconIDs[self._texture] end end
			if k == "SetTextColor" then return function(self, r, g, b, a) self._tc = { r, g, b, a or 1 } end end
			if k == "GetTextColor" then return function(self) local c = self._tc or { 1, 1, 1, 1 }; return c[1], c[2], c[3], c[4] end end
			return function() end
		end })
end
function CreateFrame(kind, name, parent, template)
	local f = setmetatable({ _scripts = {}, _events = {}, _shown = true, _kind = kind, _name = name, _parent = parent, _text = "", _template = template, _attrs = {} }, Frame)
	if name then _G[name] = f end
	W.frames[#W.frames + 1] = f
	-- A secure action button [source: SecureTemplates.xml / SecureTemplates.lua, forever branch]: protected; its
	-- OnClick (SecureActionButton_OnClick) does the action its attributes name; type "macro" runs "macrotext"
	-- through C_Macro.RunMacroText (here W.runMacroText). The frames holding it are locked with it in combat
	-- [general knowledge, not checked for Forever: an addon may not show, hide, move, size or set attributes on a
	-- protected frame, or a frame with a protected frame inside it, in combat].
	if type(template) == "string" and template:find("SecureActionButtonTemplate", 1, true) then
		f._protected = true
		local p = parent
		while p do p._protectedKids = true; p = p._parent end
		f._scripts.OnClick = function(self)
			if self._attrs.type == "macro" and self._attrs.macrotext then W.runMacroText(self._attrs.macrotext) end
		end
	end
	return f
end
local function Fire(self, script, ...)
	local fn = self._scripts[script]
	if fn then return fn(self, ...) end
end
function Frame:IsProtected() return (self._protected or self._protectedKids) and true or false, self._protected and true or false end
-- what an addon may not do to a locked frame in combat lands in W.violations
local function Locked(self, what)
	if W.combat and (self._protected or self._protectedKids) then
		W.violations[#W.violations + 1] = what .. " on " .. tostring(self._name) .. " in combat"
	end
end
function Frame:SetAttribute(k, v) Locked(self, "SetAttribute"); self._attrs[k] = v end
function Frame:GetAttribute(k) return self._attrs[k] end
function Frame:SetScript(h, fn) self._scripts[h] = fn end
function Frame:GetScript(h) return self._scripts[h] end
function Frame:GetName() return self._name end
function Frame:RegisterEvent(e) self._events[e] = true end
function Frame:UnregisterEvent(e) self._events[e] = nil end
-- shown, and visible (shown with every parent shown); OnShow and OnHide fire as the frame's own state changes
function Frame:Show() Locked(self, "Show"); if not self._shown then self._shown = true; Fire(self, "OnShow") end end
function Frame:Hide() Locked(self, "Hide"); if self._shown then self._shown = false; Fire(self, "OnHide") end end
function Frame:SetShown(b) if b then self:Show() else self:Hide() end end
function Frame:IsShown() return self._shown end
function Frame:IsVisible()
	local f = self
	while f do
		if f._shown == false then return false end
		f = f._parent
	end
	return true
end
function Frame:GetParent() return self._parent end
function Frame:CreateTexture() local r = NewRegion(self); self._regions = self._regions or {}; self._regions[#self._regions + 1] = r; return r end
function Frame:CreateFontString(name) local r = NewRegion(self); self._regions = self._regions or {}; self._regions[#self._regions + 1] = r; if name then _G[name] = r end; return r end
function Frame:SetSize(w, h) self._w, self._h = w, h end
-- (0.33.0) A frame's size factor, and whether the mouse is over it: geometric in the game (Region:IsMouseOver), here
-- what a test sets in _mouseOver. [general knowledge of the modern client, not checked for Forever]
function Frame:SetScale(s) self._scale = s end
function Frame:GetScale() return self._scale or 1 end
function Frame:IsMouseOver() return self._mouseOver or false end
function Frame:SetWidth(w) self._w = w end
function Frame:SetHeight(h) Locked(self, "SetHeight"); self._h = h end
function Frame:GetWidth() return self._w or 0 end
function Frame:GetHeight() return self._h or 0 end
function Frame:SetPoint(...) self._points = self._points or {}; self._points[#self._points + 1] = { ... }; Geo.Add(self, ...) end
function Frame:GetPoint(i) if i then return Geo.Get(self, i) end; local p = self._points and self._points[#self._points]; if p then return p[1], p[2], p[3], p[4], p[5] end end
function Frame:ClearAllPoints() self._points, self._npts = nil, nil end
Frame.SetAllPoints, Frame.GetNumPoints = Geo.All, Geo.Num
function Frame:SetParent(p) self._parent = p end
function Frame:GetObjectType() return self._kind end
-- text: a button's label, an edit box's contents (setting an edit box's text fires OnTextChanged, as in the game)
function Frame:SetText(s)
	self._text = s
	self._cursor = nil -- the cursor goes to the end
	if self._kind == "EditBox" then Fire(self, "OnTextChanged", false) end
end
function Frame:GetText() return self._text end
-- An edit box's cursor: the number of letters before it, as GetCursorPosition gives it (the forever branch's
-- ChatFrameUtilOverrides.lua reads the letter before the cursor as strsub(text, pos, pos)). Insert puts text there and
-- moves the cursor past it; the game fires OnTextChanged for it, not as typed (userInput false).
function Frame:GetCursorPosition() return self._cursor or #(self._text or "") end
function Frame:SetCursorPosition(n) self._cursor = n end
function Frame:Insert(s)
	local text, at = self._text or "", self:GetCursorPosition()
	self._text = text:sub(1, at) .. s .. text:sub(at + 1)
	self._cursor = at + #s
	Fire(self, "OnTextChanged", false)
end
function Frame:SetFocus() if not self._focus then self._focus = true; Fire(self, "OnEditFocusGained") end end
function Frame:ClearFocus() if self._focus then self._focus = false; Fire(self, "OnEditFocusLost") end end
function Frame:HasFocus() return self._focus or false end
function Frame:SetChecked(b) self._checked = b end
-- a button's look: the texture is kept, so a test can tell the - from the + of a window's fold button
function Frame:SetNormalTexture(t) self._normal = t end
function Frame:GetChecked() return self._checked end
function Frame:SetEnabled(b) self._disabled = not b end
function Frame:Enable() self._disabled = false end
function Frame:Disable() self._disabled = true end
function Frame:IsEnabled() return not self._disabled end
function Frame:SetMinMaxValues(a, b) self._min, self._max = a, b end
function Frame:GetMinMaxValues() return self._min or 0, self._max or 0 end
function Frame:SetValue(v) self._value = v end
function Frame:GetValue() return self._value or 0 end
UIParent = CreateFrame("Frame", "UIParent")
-- (0.62.0) the UI is 768 tall at the default UI scale (general knowledge of the modern client, not checked for
-- Forever); a test can change it to see a window that would not fit
UIParent:SetSize(1366, 768)
-- (0.41.0) HookScript runs the hook after the script, as the game does
function Frame:HookScript(h, fn)
	local old = self._scripts[h]
	self._scripts[h] = function(...) if old then old(...) end; fn(...) end
end
-- the trade window's Trade (accept) button [source: TradeFrame.xml, forever branch: TradeFrameTradeButton]
CreateFrame("Button", "TradeFrameTradeButton", UIParent)
-- their "Will not be traded" slot [source: TradeFrame.xml]; W.replaceEnchant = { old, new }: a click on it fires
-- TRADE_REPLACE_ENCHANT inside the click (ItemDocumentation.lua: a synchronous event) [sim: not seen in game]
CreateFrame("Button", "TradeRecipientItem7ItemButton", UIParent)
TradeRecipientItem7ItemButton:SetScript("OnClick", function()
	if W.replaceEnchant then W.fire("TRADE_REPLACE_ENCHANT", W.replaceEnchant[1], W.replaceEnchant[2]) end
end)
-- the minimap: 140 across, its centre where W.minimapX/Y say; the cursor where W.cursorX/Y say (GetCursorPosition
-- answers in screen pixels, which the effective scale turns into UI units: 1 here)
Minimap = CreateFrame("Frame", "Minimap", UIParent)
Minimap:SetSize(140, 140)
W.minimapX, W.minimapY = 1000, 600
function Minimap:GetCenter() return W.minimapX, W.minimapY end
function Minimap:GetEffectiveScale() return 1 end
function GetCursorPosition() return W.cursorX or 0, W.cursorY or 0 end

function W.fire(event, ...)
	for _, f in ipairs(W.frames) do
		if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
	end
end
-- time goes on: OnUpdate runs for every visible frame, as in the game
function W.tick(dt)
	W.now = W.now + (dt or 0.05)
	for _, p in ipairs(W.pending) do if not p.done and p.at <= W.now then p.done = true; p.fn() end end
	for _, f in ipairs(W.frames) do
		if f._scripts.OnUpdate and f:IsVisible() then f._scripts.OnUpdate(f, dt) end
	end
end
W.pending = {} -- { at, fn }: the server's answers, due at a time
function W.later(seconds, fn) W.pending[#W.pending + 1] = { at = W.now + seconds, fn = fn } end
function W.run(seconds, dt)
	dt = dt or 0.05
	for _ = 1, math.floor(seconds / dt + 0.5) do W.tick(dt) end
end
function W.press(fn) -- a hardware event: a click or a key press
	W.hw = true
	local ok, err = pcall(fn)
	W.hw = false
	if not ok then error(err, 0) end
end
-- clicks a button as the player would: nothing happens when it is disabled or not visible. A CheckButton ticks or
-- unticks itself before its OnClick runs, as the game's do (the addon's OnClick reads GetChecked).
function W.click(button, mouseButton)
	if not button or button._disabled or not button:IsVisible() then return false end
	if button._kind == "CheckButton" then button._checked = not button._checked end
	W.press(function()
		Fire(button, "PreClick", mouseButton or "LeftButton", false)
		Fire(button, "OnClick", mouseButton or "LeftButton", false)
		Fire(button, "PostClick", mouseButton or "LeftButton", false)
	end)
	return true
end
-- types into an edit box, key by key as the player would (OnTextChanged with userInput true), without Enter
function W.keys(edit, text)
	edit:SetFocus()
	edit._text, edit._cursor = (edit._text or "") .. text, nil
	Fire(edit, "OnTextChanged", true)
end
-- types into an edit box and presses Enter
function W.type(edit, text)
	edit:SetFocus()
	edit:SetText(text)
	W.press(function() Fire(edit, "OnEnterPressed") end)
end
function W.slash(msg) SlashCmdList.ENCHSELLERHELPER(msg) end
W.iconIDs = {}
-- Atlases the game has, by name: only those the addon uses, each seen in the forever branch's own UI code.
-- questlog-icon-setting: SharedUIPanelTemplates.xml (Blizzard_SharedXML/Mainline), UIPanelIconDropdownButtonTemplate,
-- 15 x 16 (useAtlasSize). A test can drop one (W.atlases[name] = nil) to see what happens without it.
W.atlases = { ["questlog-icon-setting"] = { width = 15, height = 16 },
	-- the skill-up arrows: Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua (sizes not in the code)
	["Professions-Icon-Skill-High"] = { width = 15, height = 15 },
	["Professions-Icon-Skill-Medium"] = { width = 15, height = 15 },
	["Professions-Icon-Skill-Low"] = { width = 15, height = 15 } }

-- Macro text as a secure button runs it, for the slash commands the addon's buttons use [source: the forever
-- branch's SlashCommands.lua and Mainline/SlashCommandsOverrides.lua]: /cleartarget; /targetexact Name (TargetUnit
-- with exact matching: only someone the game has around you, W.units, here by name or Name-Realm, any case);
-- /tm [@target,exists] !n (SetRaidTarget unless they already have n; nothing without a target) into W.marks[name];
-- /ping [@target,exists] type (C_Ping.SendMacroPing; nothing without a target) into W.pings. W.macroRuns counts runs.
W.marks, W.pings, W.macroRuns = {}, {}, 0
function W.runMacroText(text)
	W.macroRuns = W.macroRuns + 1
	for line in (text .. "\n"):gmatch("(.-)\n") do
		local cmd, rest = line:match("^/(%S+)%s*(.*)$")
		local t = W.units.target
		if cmd == "cleartarget" then
			W.units.target = nil
			W.fire("PLAYER_TARGET_CHANGED")
		elseif cmd == "targetexact" then
			-- [noexists]: only when nothing is targeted (SecureCmdOptionParse)
			local cond, arg = rest:match("^%[(%a+)%]%s*(.*)$")
			if cond then rest = arg end
			for token, u in pairs(W.units) do
				-- a surname (the unit's "realm" here: UnitName's second value) [source: the owner's screenshot with
				-- 0.31.0: "Pub Axe" on the nameplate, /targetexact Pub-Axe finds nobody. That "Pub Axe" is the form
				-- the game takes is a guess from NameUtil.FormatUnitNameForDisplay, not seen in game]
				local full = u.realm and (u.name .. " " .. u.realm) or u.name
				if (cond ~= "noexists" or not W.units.target) and token ~= "player" and token ~= "target" and u.player and full:lower() == rest:lower() then
					W.units.target = u
					break
				end
			end
			W.fire("PLAYER_TARGET_CHANGED")
		elseif cmd == "trade" then
			-- [source: Blizzard_ChatFrameBase/Shared/SlashCommands.lua, forever branch: /trade = InitiateTrade("target")]
			if t then W.tradesOpened[#W.tradesOpened + 1] = t.name end
		elseif cmd == "tm" then
			local n = tonumber(rest:match("!(%d+)$"))
			if t and n then W.marks[t.name] = n end
		elseif cmd == "ping" then
			-- a refused ping [source: Blizzard_PingUI/Blizzard_PingManager.lua, forever branch: SendPing shows the
			-- result's text through C_PingSecure.DisplayError at once; that PING_SYSTEM_ERROR (PingManagerDocumentation.lua)
			-- then carries it is taken from the event's "error" payload, not seen in game]: W.pingError is that text
			if t and W.pingError then W.fire("PING_SYSTEM_ERROR", W.pingError)
			elseif t then W.pings[#W.pings + 1] = { name = t.name, type = rest:match("(%S+)$") } end
		end
	end
end
-- [source: PingManagerDocumentation.lua and PingManagerSharedDocumentation.lua, forever branch: PingCooldownInfo is
-- { startTimeMs, endTimeMs }, compared with GetTime() * 1000 in Blizzard_PingUI.lua]. W.pingCooldownEnd: seconds.
C_Ping = { GetCooldownInfo = function() return { startTimeMs = 0, endTimeMs = (W.pingCooldownEnd or 0) * 1000 } end }
C_Texture = { GetAtlasInfo = function(name) return W.atlases[name] end }

-- The game's Options window [source: Blizzard_Settings.lua and Blizzard_SettingsPanel.lua, forever branch]:
-- Settings.RegisterCanvasLayoutCategory(frame, name) returns a category (GetID gives its ID);
-- Settings.RegisterAddOnCategory(category) lists it in the AddOns tab (here: W.addonCategories). When the entry is
-- picked, the Options window parents the frame to its own area, shows it and calls its OnRefresh (DisplayLayout);
-- W.showOptions(category) does the showing and the OnRefresh. Leaving the entry hides the frame.
W.addonCategories = {}
Settings = {
	RegisterCanvasLayoutCategory = function(frame, name)
		return { frame = frame, name = name, ID = name, GetID = function(self) return self.ID end }
	end,
	RegisterAddOnCategory = function(category) W.addonCategories[#W.addonCategories + 1] = category end,
}
-- Settings.OpenToCategory(categoryID) opens the Options window on that page (Blizzard_Settings.lua, forever) [source]
function Settings.OpenToCategory(id) W.openedCategory = id end

-- The game's menu system [source: Blizzard_Menu, forever branch, 11_0_0_MenuImplementationGuide.lua]:
-- MenuUtil.CreateContextMenu(owner, generator) opens a menu at the owner and calls generator(owner, root); root has
-- CreateTitle(text), CreateCheckbox(text, isSelected, setSelected), CreateButton(text, onClick), CreateDivider().
-- Here: W.menu is the last menu's items, { kind, text, isSelected, set } in order; W.menuPick(text) clicks one.
MenuUtil = {
	CreateContextMenu = function(owner, generator)
		local items = {}
		local root = {
			CreateTitle = function(_, text) items[#items + 1] = { kind = "title", text = text } end,
			CreateCheckbox = function(_, text, isSelected, setSelected) items[#items + 1] = { kind = "checkbox", text = text, isSelected = isSelected, set = setSelected } end,
			CreateButton = function(_, text, onClick) items[#items + 1] = { kind = "button", text = text, set = onClick } end,
			CreateDivider = function() items[#items + 1] = { kind = "divider" } end,
		}
		generator(owner, root)
		W.menu, W.menuOwner = items, owner
	end,
}
function W.menuItem(text)
	for _, it in ipairs(W.menu or {}) do if it.text == text then return it end end
end
function W.menuPick(text) local it = W.menuItem(text); it.set() end

function W.showOptions(category)
	category.frame:Show()
	if rawget(category.frame, "OnRefresh") then category.frame:OnRefresh() end
end
function W.hideOptions(category) category.frame:Hide() end

-- Macros: the calls the game's own macro window makes [source: Blizzard_MacroUI.lua, Blizzard_MacroIconSelector.lua
-- and MacroConstantsDocumentation.lua, forever branch]. CreateMacro(name, icon, body, perCharacter) returns the new
-- macro's index: general macros 1 .. 120, a character's 121 .. 150. EditMacro(index, name, icon, body);
-- GetMacroInfo(index) returns name, icon, body; GetNumMacros() the general and character counts; PickupMacro(index)
-- puts it on the cursor (W.cursor). W.macros[index] = { name, icon, body }.
Constants.MacroConsts = { MAX_ACCOUNT_MACROS = 120, MAX_CHARACTER_MACROS = 30 }
W.macros = {}
function CreateMacro(name, icon, body, perCharacter)
	local from, to = perCharacter and 121 or 1, perCharacter and 150 or 120
	for i = from, to do
		if not W.macros[i] then W.macros[i] = { name = name, icon = icon, body = body or "" } return i end
	end
	error("too many macros")
end
function EditMacro(index, name, icon, body)
	local m = W.macros[index]
	if not m then return nil end
	if name then m.name = name end
	if icon then m.icon = icon end
	if body then m.body = body end
	return index
end
function GetMacroInfo(index) local m = W.macros[index]; if m then return m.name, m.icon, m.body end end
function GetNumMacros()
	local general, char = 0, 0
	for i in pairs(W.macros) do if i <= 120 then general = general + 1 else char = char + 1 end end
	return general, char
end
function PickupMacro(index) W.cursor = index end
-- presses a macro on an action bar (a hardware event): its /esh lines run inside the press, one after another
function W.macro(name)
	for _, m in pairs(W.macros) do
		if m.name == name then
			W.press(function()
				for line in (m.body .. "\n"):gmatch("(.-)\n") do
					local cmd, rest = line:match("^(/%S+)%s*(.-)%s*$")
					if cmd == "/esh" or cmd == "/enchseller" then SlashCmdList.ENCHSELLERHELPER(rest) end
				end
			end)
			return true
		end
	end
	return false
end
local function restricted(name)
	if not W.hw then W.violations[#W.violations + 1] = name end
end

-------------------------------------------------------------------------------
-- chat: sending and channels
-------------------------------------------------------------------------------

-- [doc] ChatInfoDocumentation: C_ChatInfo.SendChatMessage(message, chatType, languageID, target), HasRestrictions.
-- No global SendChatMessage: on Forever it exists only while "loadDeprecationFallbacks" is on, which it is not to
-- start with [source: Blizzard_DeprecatedChatInfo].
C_ChatInfo = {
	SendChatMessage = function(msg, chatType, language, target)
		restricted("SendChatMessage")
		W.sent[#W.sent + 1] = { msg = msg, chatType = chatType or "SAY", language = language, target = target, t = W.now }
		if #msg > 255 then W.tooLong = (W.tooLong or 0) + 1 end
	end,
	-- [doc] ChatInfoDocumentation (forever): PerformEmote(emoteName, targetName, suppressMoveError), HasRestrictions
	PerformEmote = function(emote, target)
		restricted("PerformEmote")
		W.emotes[#W.emotes + 1] = { emote = emote, target = target, t = W.now }
	end,
}
W.emotes = {}
-- typed emote -> token, as ChatFrameUtil.ImportEmoteTokensToHash fills it [source: forever branch]
hash_EmoteTokenList = { ["/BOW"] = "BOW", ["/WAVE"] = "WAVE", ["/THANK"] = "THANK", ["/TY"] = "THANK", ["/CHEER"] = "CHEER" }
-- W.channels[number] = name: the channels you are in. GetChannelName(number) answers 0 for one you are not in.
W.channels = { [1] = "General - Stormwind City", [2] = "Trade - City", [4] = "LocalDefense - Stormwind City" }
function GetChannelName(x)
	if type(x) == "number" then
		local name = W.channels[x]
		if name then return x, name end
		return 0, nil
	end
	for n, name in pairs(W.channels) do if name == x then return n, name end end
	return 0, nil
end

-------------------------------------------------------------------------------
-- units and nameplates
-------------------------------------------------------------------------------

-- W.units[token] = { name, realm, player, faction, class, level }; "player" is you. A nameplate is a token
-- "nameplateN" that exists. W.guids[guid] = the same for a chat line's sender (GetPlayerInfoByGUID).
W.units = { player = { name = "Tester", player = true, faction = "Alliance", class = "MAGE", level = 60 } }
W.guids = {}
function GetRealmName() return "Forever" end
function GetNormalizedRealmName() return "Forever" end
function UnitExists(u) return W.units[u] ~= nil end
W.tradesOpened = {}
-- [doc] PlayerScriptDocumentation (forever): CheckInteractDistance(unit, distIndex) -> bool. Here a unit's
-- tradeRange field says whether it is in range (index 2, trade, by general knowledge).
function CheckInteractDistance(u, i) local x = W.units[u]; return x ~= nil and i == 2 and x.tradeRange == true end
function UnitName(u) local x = W.units[u]; if x then return x.name, x.realm end end
function UnitIsPlayer(u) local x = W.units[u]; return x and x.player or false end
function UnitIsUnit(a, b) return W.units[a] ~= nil and W.units[a] == W.units[b] end
function UnitFactionGroup(u) local x = W.units[u]; if x then return x.faction, x.faction end end
function UnitClass(u) local x = W.units[u]; if x then return x.class, x.class end end
-- The game's classes: GetNumClasses, GetClassInfo(i) -> name, file, id. Forever's client knows all thirteen
-- (UICharacterClassConstantsDocumentation.lua, forever branch), in the class ID order of the modern client.
W.classes = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK", "DRUID", "DEMONHUNTER", "EVOKER" }
W.classNames = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest", DEATHKNIGHT = "Death Knight",
	SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", MONK = "Monk", DRUID = "Druid", DEMONHUNTER = "Demon Hunter", EVOKER = "Evoker" }
function GetNumClasses() return #W.classes end
function GetClassInfo(i) local f = W.classes[i]; if f then return W.classNames[f], f, i end end
-- (0.81.0) GetTradeTargetItemLink(slot) [source: TradeFrame.xml]; W.tradeTarget[slot].equip is what
-- C_Item.GetItemInfoInstant gives as the 4th value (itemEquipLoc) [source: ItemDocumentation.lua] for that link
function GetTradeTargetItemLink(slot) local x = W.tradeTarget[slot]; if x and x.equip then return "|Hitem:1:" .. x.equip .. "|h[" .. x.name .. "]|h" end end
-- (0.40.0) the trade window's other side: GetTradeTargetItemInfo(slot) -> name, texture, quantity, quality, isUsable,
-- enchantment [general knowledge of the modern client's TradeFrame, not checked for Forever]; W.tradeTarget[slot]
W.tradeTarget = {}
-- (0.82.0) their gold in the trade [source: MoneyFrame.lua]
function GetTargetTradeMoney() return W.tradeMoney or 0 end
function GetTradeTargetItemInfo(slot) local x = W.tradeTarget[slot]; if x then return x.name, 0, 1, 1, true, x.enchantment end end
function UnitLevel(u) local x = W.units[u]; return x and x.level or 0 end
function GetPlayerInfoByGUID(guid) local x = W.guids[guid]; if x then return x.class, x.class, "Human", "Human", 2, x.name, x.realm end end
-- (secret values: W.secret is a value the game would not let the addon read)
function issecretvalue(v) return W.secret ~= nil and v == W.secret end

-------------------------------------------------------------------------------
-- zones and /who
-------------------------------------------------------------------------------

W.zone = "Stormwind City"
function GetRealZoneText() return W.zone end
function GetZoneText() return W.zone end
WHO_TAG_ZONE = "z-"
Enum = { SocialWhoOrigin = { Unknown = 0, Social = 1, Chat = 2, Item = 3 },
	-- [doc] TradeSkillUITypesDocumentation and ProfessionConstantsDocumentation, forever branch
	TradeskillRelativeDifficulty = { Optimal = 0, Medium = 1, Easy = 2, Trivial = 3 },
	CraftingReagentType = { Modifying = 0, Basic = 1, Finishing = 2, Automatic = 3 } }
-- [doc] FriendListDocumentation: SendWho(filter, origin, filters) is HasRestrictions; the answer is WHO_LIST_UPDATE
W.who = { toUi = false, sent = {}, results = {} }
C_FriendList = {
	SendWho = function(filter, origin)
		restricted("SendWho")
		W.who.sent[#W.who.sent + 1] = { filter = filter, origin = origin, toUi = W.who.toUi, t = W.now }
	end,
	SetWhoToUi = function(b) W.who.toUi = b and true or false end,
	GetNumWhoResults = function() return #W.who.results, W.who.total or #W.who.results end,
	GetWhoInfo = function(i) return W.who.results[i] end,
}
-- the server answers the last /who: results = { { fullName, level, classStr, filename, area, fullGuildName } }
function W.answerWho(results, total)
	W.who.results, W.who.total = results, total
	W.fire("WHO_LIST_UPDATE")
end

-------------------------------------------------------------------------------
-- the profession window (C_TradeSkillUI)
-------------------------------------------------------------------------------

-- W.trade = nil (no window open) or { prof = { professionID, professionName, skillLevel, maxSkillLevel },
-- recipes = { [id] = { name, learned, icon, isEnchantingRecipe, hyperlink, difficulty, ups, reagents, craftable } },
-- linked, guild, npc, ready }.
-- (0.16.0) [doc: TradeSkillUIDocumentation / TradeSkillUITypesDocumentation, forever branch] the recipe info's
-- relativeDifficulty (Enum.TradeskillRelativeDifficulty 0 Optimal .. 3 Trivial; here difficulty, nil: none given),
-- numSkillUps (ups, 1 when not given) and canSkillUp (a difficulty under 3); GetRecipeSchematic(id, isRecraft)'s
-- reagentSlotSchematics, one required Basic slot per { item, need } in reagents; GetCraftableCount(id), the
-- window's own number: craftable when given (it may count more than your bags), else from your bags (W.bags).
-- W.noRecipeLink: this client has no C_TradeSkillUI.GetRecipeLink (the addon falls back).
local function T() return W.trade end
C_TradeSkillUI = {
	GetBaseProfessionInfo = function() return T() and T().prof end,
	IsTradeSkillReady = function() return T() ~= nil and T().ready ~= false end,
	IsTradeSkillLinked = function() return T() and T().linked or false end,
	IsTradeSkillGuild = function() return T() and T().guild or false end,
	IsNPCCrafting = function() return T() and T().npc or false end,
	GetAllRecipeIDs = function()
		local ids = {}
		for id in pairs(T() and T().recipes or {}) do ids[#ids + 1] = id end
		table.sort(ids)
		return ids
	end,
	GetRecipeInfo = function(id)
		local r = T() and T().recipes[id]
		if not r then return nil end
		return { recipeID = id, name = r.name, learned = r.learned ~= false, icon = r.icon or 136244, isEnchantingRecipe = r.isEnchantingRecipe or false,
			isDummyRecipe = false, hyperlink = r.hyperlink, relativeDifficulty = r.difficulty,
			numSkillUps = r.ups or 1, canSkillUp = r.difficulty ~= nil and r.difficulty < 3 }
	end,
	GetRecipeSchematic = function(id)
		local r = T() and T().recipes[id]
		local slots = {}
		for i, g in ipairs(r and r.reagents or {}) do
			slots[i] = { reagents = { { itemID = g.item } }, reagentType = 1, quantityRequired = g.need, required = true, dataSlotIndex = i, slotIndex = i }
		end
		return { recipeID = id, outputItemID = nil, reagentSlotSchematics = slots }
	end,
	-- (0.66.0) [doc: TradeSkillUIDocumentation / TradeSkillUITypesDocumentation, forever branch] the rods a recipe
	-- needs: { { name, met, type = Enum.RecipeRequirementType.Totem } }. Here a recipe's tools = { "Runed Copper Rod" },
	-- met when an item of that name is in your bags (W.bags with W.itemNames), or W.toolMet[name] says otherwise.
	-- Whether GetCraftableCount counts the rod is not known; here it does not (the owner's report: auto picked it).
	GetRecipeRequirements = function(id)
		local r = T() and T().recipes[id]
		local out = {}
		for _, name in ipairs(r and r.tools or {}) do
			local met = W.toolMet[name]
			if met == nil then
				met = false
				for item, n in pairs(W.bags) do if n > 0 and W.itemNames[item] == name then met = true end end
			end
			out[#out + 1] = { name = name, met = met, type = Enum.RecipeRequirementType.Totem }
		end
		return out
	end,
	GetCraftableCount = function(id)
		local r = T() and T().recipes[id]
		if not r then return 0 end
		if r.craftable then return r.craftable end
		local can
		for _, g in ipairs(r.reagents or {}) do
			local k = math.floor((W.bags[g.item] or 0) / g.need)
			can = can and math.min(can, k) or k
		end
		return can or 0
	end,
	OpenTradeSkill = function(skillLine) W.openedTrade = skillLine end,
	-- (0.22.0) closing the profession: the game fires TRADE_SKILL_CLOSE, and its frame hides on it
	-- [Blizzard_ProfessionsFrame.lua, forever branch: OnTradeSkillClosed]
	CloseTradeSkill = function() W.closedTrade = (W.closedTrade or 0) + 1; W.trade = nil; W.fire("TRADE_SKILL_CLOSE") end,
	-- true while the recipe list is being rebuilt (the profession frame waits for it on TRADE_SKILL_LIST_UPDATE)
	IsDataSourceChanging = function() return W.sourceChanging or false end,
	-- (0.21.0) the game's Create button's call [doc: TradeSkillUIDocumentation, forever branch]. For an enchant the
	-- cursor then waits for an item (W.targeting). The owner found it does nothing with the Enchanting window closed
	-- (0.21.0). Whether it works outside a click is not known: W.craftNeedsClick says.
	CraftRecipe = function(id, n)
		W.crafted[#W.crafted + 1] = { id = id, n = n, hw = W.hw }
		if T() and (W.hw or not W.craftNeedsClick) then W.targeting = id end
	end,
}
W.crafted = {}
function SpellIsTargeting() return W.targeting ~= nil end
function SpellStopTargeting() W.targeting = nil end
function UnitCastingInfo(unit) if unit == "player" and W.castingSpell then return W.castingSpell end end
setmetatable(C_TradeSkillUI, { __index = function(_, k)
	if k == "GetRecipeLink" and not W.noRecipeLink then
		return function(id)
			local r = T() and T().recipes[id]
			if not r then return nil end
			return "|cffffd000|Henchant:" .. id .. "|h[" .. r.name .. "]|h|r"
		end
	end
end })
function W.recipeLink(id, name) return "|cffffd000|Henchant:" .. id .. "|h[" .. name .. "]|h|r" end

-- Items in your bags: W.bags[itemID] = count; W.itemNames[itemID] = name [doc: ItemDocumentation, forever branch:
-- C_Item.GetItemCount(item, includeBank, ...) counts your bags unless asked for more; C_Item.GetItemNameByID]
W.bags, W.itemNames, W.toolMet = {}, {}, {}
-- (0.66.0) [doc: ContainerDocumentation / ContainerSharedDocumentation, forever branch] your bags slot by slot:
-- here every item of W.bags in the backpack (bag 0), one slot each, with its link "|h[Name]|h" when W.itemNames
-- has the name; the other bags empty.
NUM_BAG_SLOTS, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4, 5
local function BagList()
	local ids = {}
	for id, n in pairs(W.bags) do if n > 0 then ids[#ids + 1] = id end end
	table.sort(ids)
	return ids
end
C_Container = {
	GetContainerNumSlots = function(bag) return bag == 0 and 16 + #BagList() or (bag <= 4 and 12 or 0) end,
	GetContainerItemInfo = function(bag, slot)
		if bag ~= 0 then return nil end
		local id = BagList()[slot]
		if not id then return nil end
		local name = W.itemNames[id]
		return { itemID = id, stackCount = W.bags[id], hyperlink = name and ("|cffffffff|Hitem:" .. id .. "|h[" .. name .. "]|h|r") or nil }
	end,
}
C_Item = {
	GetItemCount = function(id) return W.bags[id] or 0 end,
	GetItemNameByID = function(id) return W.itemNames[id] end,
}

-- The spell link, blue, named after the spell: C_Spell.GetSpellLink(7420) gives "[Enchant Chest - Inferior Stamina]"
-- in blue with no profession window open [game: the owner's whisper macro, 0.4.0]. W.spellNames[id] = the spell's
-- name (nil: no such spell, no link); W.noSpellLink: the call gives nothing (the addon falls back).
W.spellNames = {}
function W.spellLink(id, name) return "|cff71d5ff|Hspell:" .. id .. ":0|h[" .. name .. "]|h|r" end
C_Spell = { GetSpellLink = function(id)
	if W.noSpellLink or not W.spellNames[id] then return nil end
	return W.spellLink(id, W.spellNames[id])
end }

-- (0.43.0) Item info and the auction house, as far as Scan.lua uses them.
-- GetItemInfo(id): name, link, quality, itemLevel, ... ; nil until the client has the item [doc: ItemDocumentation,
-- forever branch]. W.itemLevels[id] = level (nil: not loaded yet; RequestLoadItemDataByID lands it in W.loadRequests).
W.itemLevels, W.loadRequests = {}, {}
C_Item.GetItemInfoInstant = function(link)
	local equip = tostring(link):match("|Hitem:1:([%w_]+)|h")
	if equip then return 1, "Armor", "Cloth", equip, 0, 4, 1 end
end
C_Item.GetItemInfo = function(id)
	local level = W.itemLevels[id]
	if level then return W.itemNames[id] or ("item " .. id), nil, 1, level end
end
C_Item.RequestLoadItemDataByID = function(id) W.loadRequests[#W.loadRequests + 1] = id end
-- C_AuctionHouse [doc: AuctionHouseDocumentation.lua, forever branch]: MakeItemKey(itemID, itemLevel, suffix) ->
-- { itemID, itemLevel, itemSuffix, battlePetSpeciesID }; SearchForItemKeys(keys, sorts), not restricted, answered by
-- AUCTION_HOUSE_BROWSE_RESULTS_UPDATED and read with GetBrowseResults() -> { itemKey, totalQuantity, minPrice, ... };
-- HasFullBrowseResults(); IsThrottledMessageSystemReady(). Forever files commodities under the key with the item's
-- level [game: wow_addon_notes quick start, section 5]: W.ah.listed[id] = { level, minPrice, totalQuantity } answers
-- only a key with that level. W.ah.searches: every SearchForItemKeys, { keys, hw }. W.answerAH() answers the last.
W.ah = { listed = {}, searches = {}, ready = true, results = {}, full = true }
C_AuctionHouse = {
	MakeItemKey = function(id, level, suffix) return { itemID = id, itemLevel = level or 0, itemSuffix = suffix or 0, battlePetSpeciesID = 0 } end,
	SearchForItemKeys = function(keys, sorts) W.ah.searches[#W.ah.searches + 1] = { keys = keys, sorts = sorts, hw = W.hw } end,
	GetBrowseResults = function() return W.ah.results end,
	HasFullBrowseResults = function() return W.ah.full end,
	IsThrottledMessageSystemReady = function() return W.ah.ready end,
}
function W.answerAH()
	local q = W.ah.searches[#W.ah.searches]
	W.ah.results = {}
	for _, key in ipairs(q and q.keys or {}) do
		local l = W.ah.listed[key.itemID]
		if l and l.level == key.itemLevel then
			W.ah.results[#W.ah.results + 1] = { itemKey = key, minPrice = l.minPrice, totalQuantity = l.totalQuantity, containsOwnerItem = false }
		end
	end
	W.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
end
-- (0.74.0, the Restock window) one item's price rows and a commodity purchase [doc: AuctionHouseDocumentation.lua,
-- forever branch; the order of events and the timings are the game's as wow_addon_notes quick start section 5 has them]:
-- SendSearchQuery(itemKey, sorts, separateOwnerItems) and RefreshCommoditySearchResults(itemID) (only for a key
-- HasSearchResults says is held), answered by COMMODITY_SEARCH_RESULTS_UPDATED(itemID) while the rows are still
-- empty and then COMMODITY_SEARCH_RESULTS_RECEIVED [game]; GetNumCommoditySearchResults(itemID) /
-- GetCommoditySearchResultInfo(itemID, i) -> { unitPrice, quantity, numOwnerItems }. StartCommoditiesPurchase(itemID,
-- qty) is HasRestrictions; its quote is COMMODITY_PRICE_UPDATED(unitPrice, totalPrice), from the cheapest rows; then
-- ConfirmCommoditiesPurchase (not restricted) or CancelCommoditiesPurchase; COMMODITY_PURCHASE_SUCCEEDED / _FAILED.
-- A key with the wrong level answers no rows (Forever files commodities under the item's level [game]).
-- W.ah.rows[id] = { level, { unitPrice, quantity }, ... } is what is listed; W.ah.queries every search or refresh
-- { id, level, refresh, hw }; W.answerRows() answers the last; W.ah.started / confirmed / cancelled the purchase
-- calls; W.quote() sends the quote of the last start; W.purchased(ok) its end (the units go to W.mail, not the bags).
W.ah.rows, W.ah.queries, W.ah.held, W.ah.got = {}, {}, {}, {}
W.ah.started, W.ah.confirmed, W.ah.cancelled = {}, {}, 0
W.mail = {}
C_AuctionHouse.SendSearchQuery = function(key, sorts, separate)
	W.ah.queries[#W.ah.queries + 1] = { id = key.itemID, level = key.itemLevel, refresh = false, hw = W.hw }
	W.ah.got[key.itemID] = nil
end
C_AuctionHouse.RefreshCommoditySearchResults = function(id)
	W.ah.queries[#W.ah.queries + 1] = { id = id, level = W.ah.held[id], refresh = true, hw = W.hw }
	W.ah.got[id] = nil
end
C_AuctionHouse.HasSearchResults = function(key) return W.ah.held[key.itemID] == key.itemLevel end
C_AuctionHouse.GetNumCommoditySearchResults = function(id) return #(W.ah.got[id] or {}) end
C_AuctionHouse.GetCommoditySearchResultInfo = function(id, i) return (W.ah.got[id] or {})[i] end
C_AuctionHouse.GetItemKeyInfo = function(key) if W.ah.gear and W.ah.gear[key.itemID] then return { isCommodity = false } end return { isCommodity = true } end
function W.answerRows()
	local q = W.ah.queries[#W.ah.queries]
	if not q then return end
	W.fire("COMMODITY_SEARCH_RESULTS_UPDATED", q.id) -- (named while its rows are still empty [game])
	local listed, rows = W.ah.rows[q.id], {}
	if listed and listed.level == q.level then
		for _, r in ipairs(listed) do rows[#rows + 1] = { unitPrice = r[1], quantity = r[2], numOwnerItems = r[3] or 0 } end
		table.sort(rows, function(a, b) return a.unitPrice < b.unitPrice end)
	end
	W.ah.got[q.id] = rows
	W.ah.held = { [q.id] = q.level }
	W.fire("COMMODITY_SEARCH_RESULTS_RECEIVED")
end
C_AuctionHouse.StartCommoditiesPurchase = function(id, qty)
	restricted("StartCommoditiesPurchase")
	W.ah.started[#W.ah.started + 1] = { id = id, qty = qty, hw = W.hw }
end
C_AuctionHouse.ConfirmCommoditiesPurchase = function(id, qty) W.ah.confirmed[#W.ah.confirmed + 1] = { id = id, qty = qty } end
C_AuctionHouse.CancelCommoditiesPurchase = function() W.ah.cancelled = W.ah.cancelled + 1 end
-- the quote of the last purchase started: the cheapest units listed now (nil rows: no price)
function W.quote()
	local p = W.ah.started[#W.ah.started]
	local listed = p and W.ah.rows[p.id]
	local rows, left, total = {}, p and p.qty or 0, 0
	for _, r in ipairs(listed or {}) do rows[#rows + 1] = r end
	table.sort(rows, function(a, b) return a[1] < b[1] end)
	for _, r in ipairs(rows) do
		local take = math.min(left, r[2])
		total, left = total + take * r[1], left - take
	end
	if not p or left > 0 then W.fire("COMMODITY_PRICE_UNAVAILABLE") return end
	W.fire("COMMODITY_PRICE_UPDATED", math.floor(total / p.qty), total)
end
function W.purchased(ok)
	local c = W.ah.confirmed[#W.ah.confirmed]
	if ok and c then
		W.mail[c.id] = (W.mail[c.id] or 0) + c.qty
		W.fire("COMMODITY_PURCHASE_SUCCEEDED")
	else W.fire("COMMODITY_PURCHASE_FAILED") end
end
Enum.AuctionHouseSortOrder = { Price = 0, Name = 1 }
Enum.RecipeRequirementType = { SpellFocus = 0, Totem = 1, Area = 2 } -- (0.66.0) [doc: TradeSkillUITypesDocumentation, forever branch]

-------------------------------------------------------------------------------
-- (0.51.0) groups and invites
-------------------------------------------------------------------------------

-- [doc] PartyInfoDocumentation (forever branch): C_PartyInfo.InviteUnit(targetName), no HasRestrictions, so an event
-- handler may call it; it is logged anyway, with whether a hardware event was on (W.invites[i].hw).
-- W.group = { raid, lead, assist, members = { [lower-case name] = true }, n }: nil = not in a group.
W.invites = {}
C_PartyInfo = {
	InviteUnit = function(name) W.invites[#W.invites + 1] = { name = name, t = W.now, hw = W.hw } end,
}
function IsInGroup() return W.group ~= nil end
function IsInRaid() return W.group ~= nil and W.group.raid or false end
function GetNumGroupMembers() return W.group and (W.group.n or 2) or 0 end
function UnitIsGroupLeader(u) return u == "player" and W.group ~= nil and W.group.lead or false end
function UnitIsGroupAssistant(u) return u == "player" and W.group ~= nil and W.group.assist or false end
function UnitInParty(n) return W.group ~= nil and not W.group.raid and W.group.members[tostring(n):lower()] or false end
function UnitInRaid(n) if W.group and W.group.raid and W.group.members[tostring(n):lower()] then return 1 end end
W.bindingKeys = {} -- [binding name] = "F5"
function GetBindingKey(name) return W.bindingKeys[name] end
ERR_ALREADY_IN_GROUP_S = "%s is already in a group." -- GlobalStrings

-- (0.72.0) A party invite. [source] Blizzard_StaticPopup_Game/GameDialogDefs.lua (forever branch): the PARTY_INVITE
-- pop-up's Decline calls the global DeclineGroup(); StaticPopup_Hide(which) hides a pop-up. PARTY_INVITE_REQUEST's
-- payload (PartyInfoDocumentation.lua): name, isTank, isHealer, isDamage, isNativeRealm, isCrossShard,
-- allowMultipleRoles, inviterGUID, questSessionActive. Whether an addon may call DeclineGroup is not seen in game.
W.declined, W.popupsHidden = 0, {}
function DeclineGroup() W.declined = W.declined + 1 end
function StaticPopup_Hide(which) W.popupsHidden[#W.popupsHidden + 1] = which end

return W
