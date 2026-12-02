--[[
	Ench Seller Helper  -  the main window (/esh): your enchants, each with a tick box, Say, Yell, Trade, Whisper
	and Msg.

	* The message box at the top is the default message; {enchant} is where the link goes. The line under it shows
	  what goes out, with its length (chat takes 255 characters, the links included): the ticked list's line when
	  something is ticked, else the first enchant listed with the default message.
	* The ticked list (0.6.0): the tick box on a row puts that enchant in it. The list bar's Say, Yell, Trade and
	  Whisper send every ticked enchant in one line (ESH.LIST, see the core); Untick all empties it.
	* One row per enchant, grouped by slot. Shift-click a name: its link goes into your chat box. Hover: the game's
	  tooltip for it.
	* Say, Yell, Trade: send the enchant's message there at once (ESH.send). Whisper: opens the whisper panel for
	  that enchant (Whisper.lua). Msg: a message for this enchant alone; a gold * on the button means it has one.
	* Find: only enchants whose name has that text. All recipes: rods, wands and oils too.
	* Escape closes the window; it can be dragged, and remembers where it was (db.pos).
]]

local ESH = _G.EnchSellerHelper
local Win = {}
ESH.Window = Win

local WIDTH, ROW_H, ROWS, ROWS_Y = 640, 22, 15, -128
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
		f:SetBackdropColor(0, 0, 0, 0.92)
	end
end
ESH.backdrop = Backdrop

-- puts a link into the chat box being typed in (or opens one), as a shift-click on an item does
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
win:SetFrameStrata("HIGH")
win:SetToplevel(true)
win:SetMovable(true)
win:EnableMouse(true)
win:EnableMouseWheel(true)
win:RegisterForDrag("LeftButton")
win:SetClampedToScreen(true)
win:Hide()
Backdrop(win)
win:SetScript("OnDragStart", function(self) self:StartMoving() end)
win:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local point, _, relPoint, x, y = self:GetPoint(1)
	if ESH.db then ESH.db.pos = { point, relPoint, x, y } end
end)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperFrame") end
Win.frame = win
local ui = { rows = {}, offset = 0, list = {}, find = "" }
Win.ui = ui

do -- the title, the default message and its preview
	local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	ui.title = title
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() win:Hide() end)

	local label = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", 12, -38)
	label:SetText("Message:")
	local edit = CreateFrame("EditBox", "EnchSellerHelperMessageEdit", win, "InputBoxTemplate")
	edit:SetSize(WIDTH - 90, 20)
	edit:SetPoint("TOPLEFT", 76, -33)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(ESH.MAX_CHAT)
	local function Save(self)
		ESH.setDefaultTemplate(self:GetText())
		self:SetText(ESH.db.message)
	end
	edit:SetScript("OnEnterPressed", function(self) Save(self); self:ClearFocus() end)
	edit:SetScript("OnEditFocusLost", function(self) if ESH.db and self:GetText() ~= ESH.db.message then Save(self) end end)
	edit:SetScript("OnEscapePressed", function(self) self:SetText(ESH.db.message); self:ClearFocus() end)
	Tip(edit, "The message each button sends, unless an enchant has its own (its Msg button). {enchant} is where the enchant's link goes; without it the link goes in front. Enter keeps it.")
	ui.edit = edit

	local preview = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	preview:SetPoint("TOPLEFT", 14, -58)
	preview:SetPoint("RIGHT", win, "RIGHT", -14, 0)
	preview:SetJustifyH("LEFT")
	preview:SetWordWrap(false)
	ui.preview = preview
end

do -- Find, All recipes, Open Enchanting
	local label = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", 12, -80)
	label:SetText("Find:")
	local find = CreateFrame("EditBox", "EnchSellerHelperFindEdit", win, "InputBoxTemplate")
	find:SetSize(160, 20)
	find:SetPoint("TOPLEFT", 50, -75)
	find:SetAutoFocus(false)
	find:SetScript("OnTextChanged", function(self) ui.find = self:GetText() or ""; ui.offset = 0; Win.refresh() end)
	find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	find:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
	Tip(find, "Only enchants whose name has this text: boots, agility, minor ...")
	ui.find_edit = find

	local all = CreateFrame("CheckButton", "EnchSellerHelperAllCheck", win, "UICheckButtonTemplate")
	all:SetSize(22, 22)
	all:SetPoint("TOPLEFT", 222, -74)
	all:SetScript("OnClick", function(self) ESH.db.showAll = self:GetChecked() and true or false; ui.offset = 0; Win.refresh() end)
	Tip(all, "Show every Enchanting recipe you know, rods, wands and oils too, not only the enchants.")
	local allText = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	allText:SetPoint("LEFT", all, "RIGHT", 2, 0)
	allText:SetText("All recipes")
	ui.all = all

	local open = Button(win, "Open Enchanting", 120, "EnchSellerHelperOpenButton")
	open:SetPoint("TOPRIGHT", -14, -75)
	open:SetScript("OnClick", function() ESH.Enchants.open() end)
	Tip(open, "Opens your Enchanting window. Your enchants are read each time it opens, so new ones you learn show up here.")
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
		local msg, why = ESH.buildMessage(id)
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
	local count = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	count:SetPoint("TOPLEFT", 14, -106)
	count:SetJustifyH("LEFT")
	count:SetWordWrap(false)
	ui.tickCount = count

	local untick = Button(win, "Untick all", 80, "EnchSellerHelperUntickButton")
	untick:SetPoint("TOPRIGHT", -14, -101)
	untick:SetScript("OnClick", function() ESH.Enchants.untickAll() end)
	Tip(untick, "Empty the ticked list.")
	local whisper = Button(win, "Whisper", 66, "EnchSellerHelperListWhisper")
	whisper:SetPoint("RIGHT", untick, "LEFT", -10, 0)
	whisper:SetScript("OnClick", function() ESH.Whisper.open(ESH.LIST) end)
	Tip(whisper, "Opens the whisper list for the ticked list: click a name to whisper them every ticked enchant in one line; a check marks who you have whispered.")
	ui.listSend = { WHISPER = whisper }
	local prev = whisper
	for _, kind in ipairs({ "TRADE", "YELL", "SAY" }) do
		local b = Button(win, KIND_TEXT[kind], kind == "TRADE" and 52 or 46, "EnchSellerHelperList" .. KIND_TEXT[kind])
		b:SetPoint("RIGHT", prev, "LEFT", -4, 0)
		b:SetScript("OnClick", function() ESH.send(ESH.LIST, kind) end)
		Tip(b, SendTip(kind, true))
		ui.listSend[kind] = b
		prev = b
	end
	count:SetPoint("RIGHT", prev, "LEFT", -8, 0)
	local line = win:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 0.12)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", 12, ROWS_Y + 3)
	line:SetPoint("TOPRIGHT", -12, ROWS_Y + 3)
end

-------------------------------------------------------------------------------
-- The rows
-------------------------------------------------------------------------------

local function MakeRow(i)
	local row = CreateFrame("Frame", nil, win)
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

	-- the tick box: in the ticked list or not
	local tick = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	tick:SetSize(22, 22)
	tick:SetPoint("LEFT", 0, 0)
	tick:SetScript("OnClick", function(self) ESH.Enchants.tick(self:GetParent().id, self:GetChecked() and true or false) end)
	Tip(tick, "Tick to add this enchant to the ticked list: Say, Yell, Trade and Whisper above the list send every ticked enchant in one line, in the order you ticked them.")
	row.tick = tick

	local icon = row:CreateTexture(nil, "ARTWORK")
	icon:SetSize(18, 18)
	icon:SetPoint("LEFT", tick, "RIGHT", 2, 0)
	row.icon = icon

	-- the buttons, right to left
	local msg = Button(row, "Msg", 44)
	msg:SetPoint("RIGHT", 0, 0)
	msg:SetScript("OnClick", function(self) Win.editMessage(self:GetParent().id) end)
	Tip(msg, function(self)
		local id = self:GetParent().id
		local t, own = ESH.template(id)
		return (own and "This enchant's own message:\n" or "This enchant uses the default message:\n") .. "|cffffffff" .. t .. "|r\n\nClick to give it a message of its own."
	end)
	row.msg = msg
	local whisper = Button(row, "Whisper", 66)
	whisper:SetPoint("RIGHT", msg, "LEFT", -4, 0)
	whisper:SetScript("OnClick", function(self) ESH.Whisper.open(self:GetParent().id) end)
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

	-- the name: hover for the game's tooltip, shift-click to put the link in chat
	local name = CreateFrame("Button", nil, row)
	name:SetPoint("LEFT", icon, "RIGHT", 4, 0)
	name:SetPoint("RIGHT", prev, "LEFT", -6, 0)
	name:SetHeight(ROW_H)
	local text = name:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetAllPoints()
	text:SetJustifyH("LEFT")
	text:SetWordWrap(false)
	name.text = text
	name:SetScript("OnClick", function(self)
		local id = self:GetParent().id
		if not id then return end
		if IsShiftKeyDown() then InsertLink(ESH.Enchants.link(id))
		elseif ESH.Whisper.isOpen() then ESH.Whisper.open(id) end
	end)
	name:SetScript("OnEnter", function(self)
		local id = self:GetParent().id
		local e = id and ESH.Enchants.get(id)
		if not e then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local link = ESH.Enchants.link(id)
		local ok = link:find("|H", 1, true) ~= nil and pcall(GameTooltip.SetHyperlink, GameTooltip, link)
		if not ok then GameTooltip:SetText(e.name, 1, 1, 1, 1, true) end
		GameTooltip:AddLine("Shift-click: put the link in your chat box.", 0.6, 0.8, 1, true)
		GameTooltip:Show()
	end)
	name:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.name = name

	ui.rows[i] = row
	return row
end
for i = 1, ROWS do MakeRow(i) end

local function ShowEnchant(row, on)
	row.tick:SetShown(on)
	row.icon:SetShown(on)
	row.name:SetShown(on)
	row.msg:SetShown(on)
	row.whisper:SetShown(on)
	for _, b in pairs(row.send) do b:SetShown(on) end
	row.header:SetShown(not on)
end

-- the scroll bar, beside the rows
do
	local bar = CreateFrame("Slider", "EnchSellerHelperScrollBar", win)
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

local status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetPoint("BOTTOMLEFT", 14, 12)
status:SetPoint("RIGHT", win, "RIGHT", -14, 0)
status:SetJustifyH("LEFT")
status:SetWordWrap(false)
ui.status = status

local empty = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
empty:SetPoint("TOPLEFT", 30, ROWS_Y - 40)
empty:SetPoint("RIGHT", win, "RIGHT", -30, 0)
empty:SetJustifyH("CENTER")
ui.empty = empty

-------------------------------------------------------------------------------
-- Drawing
-------------------------------------------------------------------------------

function Win.refresh()
	if not (ESH.db and win:IsShown()) then return end
	ui.drawing = true
	ui.title:SetText("Ench Seller Helper  |cff888888v" .. ESH.version() .. "|r")
	if not ui.edit:HasFocus() then ui.edit:SetText(ESH.db.message) end
	ui.all:SetChecked(ESH.db.showAll and true or false)

	local list, count = ESH.Enchants.rows(ESH.db.showAll, ui.find)
	ui.list = list
	ui.offset = math.max(0, math.min(ui.offset, math.max(0, #list - ROWS)))
	ui.bar:SetMinMaxValues(0, math.max(0, #list - ROWS))
	ui.bar:SetValue(ui.offset)
	ui.bar:SetShown(#list > ROWS)

	-- the ticked list: how many, and its line's length
	local ticked, isTicked = ESH.Enchants.tickedIDs(), {}
	for _, id in ipairs(ticked) do isTicked[id] = true end
	local listLine = ESH.messageFor(ESH.LIST)
	local tooLong = listLine and #listLine > ESH.MAX_CHAT
	if #ticked == 0 then
		ui.tickCount:SetText("|cff888888Tick enchants to send several in one line.|r")
	else
		ui.tickCount:SetText(("Ticked: %d %s(%d/%d)|r"):format(#ticked, tooLong and "|cffff6060too long " or "|cff888888", #listLine, ESH.MAX_CHAT))
	end
	for _, b in pairs(ui.listSend) do b:SetEnabled(#ticked > 0) end

	-- what goes out: the ticked list's line, else the default message with the first enchant on the list
	local first
	for _, r in ipairs(list) do if r.id then first = r.id break end end
	if listLine then
		local len = ("%d/%d"):format(#listLine, ESH.MAX_CHAT)
		if tooLong then len = "|cffff6060" .. len .. "|r" end
		ui.preview:SetText(("Ticked list goes out as (%s): %s"):format(len, listLine))
	elseif first then
		local out = ESH.fill(ESH.db.message, ESH.Enchants.link(first))
		ui.preview:SetText(("Goes out as (%d/%d): %s"):format(#out, ESH.MAX_CHAT, out))
	else
		ui.preview:SetText("{enchant} is where the link goes.")
	end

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
			row.name.text:SetText(r.e.enchant and r.e.name or ("|cffaaaaaa" .. tostring(r.e.name) .. "|r"))
			local _, own = ESH.template(r.id)
			row.msg:SetText(own and "Msg|cffffd100*|r" or "Msg")
			row.tick:SetChecked(isTicked[r.id] or false)
			local whisperFor = ESH.Whisper.isOpen() and ESH.Whisper.recipeID
			row.sel:SetShown(whisperFor == r.id or (whisperFor == ESH.LIST and isTicked[r.id]) or false)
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
	ui.status:SetText(("%d enchant(s) listed. %s%s. Shift-click a name to link it in chat."):format(count, skill, read))
	ui.drawing = false
end
table.insert(ESH.refreshers, Win.refresh)

win:SetScript("OnShow", function() Win.refresh() end)
win:SetScript("OnHide", function() if ESH.Whisper then ESH.Whisper.close() end end)

function Win.show()
	if ESH.db and type(ESH.db.pos) == "table" and ESH.db.pos[1] then
		local p = ESH.db.pos
		win:ClearAllPoints()
		win:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
	end
	win:Show()
	Win.refresh()
end
function Win.hide() win:Hide() end
function Win.toggle() if win:IsShown() then win:Hide() else Win.show() end end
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
		local out = ESH.fill(t ~= "" and t or ESH.db.message, ESH.Enchants.link(id))
		local color = #out > ESH.MAX_CHAT and "|cffff6060" or ""
		box.info:SetText(("%s%d/%d|r with the link. Empty: the default message. {enchant} is where the link goes."):format(color, #out, ESH.MAX_CHAT))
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
	Tip(default, "Forget this enchant's own message: it goes out with the default message again.")
	local cancel = Button(box, "Cancel", 80, "EnchSellerHelperOwnMessageCancel")
	cancel:SetPoint("RIGHT", default, "LEFT", -6, 0)
	cancel:SetScript("OnClick", function() box:Hide() end)
	box:SetScript("OnHide", function() edit:ClearFocus() end)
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
