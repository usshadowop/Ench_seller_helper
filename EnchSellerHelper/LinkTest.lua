--[[
	Ench Seller Helper  -  TEMPORARY link test (0.37.0, the owner's ask). Remove this file and its line in the .toc
	once the owner has seen the result; nothing else uses it.

	/esh linktest opens a small window with four versions of one enchant's link (the first ticked enchant, else the
	first one listed), each with its length and a "Whisper me" button that whispers it to yourself, one line per
	click (a click, as every send must be):
	  1. as the addon sends it now:  |cff71d5ff|Hspell:7420:0|h[Name]|h|r
	  2. without the ":0":           |cff71d5ff|Hspell:7420|h[Name]|h|r
	  3. without the colour:         |Hspell:7420:0|h[Name]|h
	  4. without both:               |Hspell:7420|h[Name]|h
	Whichever arrives in chat still blue and clickable is a shorter form the game accepts. Nothing here changes
	what the addon's other buttons send.
]]

local ESH = _G.EnchSellerHelper
local LT = {}
ESH.LinkTest = LT
local Tip, Button = ESH.tip, ESH.button

-- the four versions of a link: { label, text }
function LT.variants(link)
	local noZero = link:gsub("|Hspell:(%d+):0|h", "|Hspell:%1|h")
	local noColour = link:gsub("^|c%x%x%x%x%x%x%x%x", ""):gsub("|r$", "")
	local both = noColour:gsub("|Hspell:(%d+):0|h", "|Hspell:%1|h")
	return {
		{ "As sent now", link },
		{ "Without :0", noZero },
		{ "Without the colour", noColour },
		{ "Without both", both },
	}
end

-- the enchant tested: the first ticked, else the first listed
function LT.pick()
	local id = ESH.Enchants.tickedIDs()[1]
	if not id then
		for _, r in ipairs((ESH.Enchants.rows(false, ""))) do if r.id then id = r.id break end end
	end
	return id
end

local frame = CreateFrame("Frame", "EnchSellerHelperLinkTest", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(460, 170)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 160)
frame:SetFrameStrata("DIALOG")
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
frame:Hide()
ESH.backdrop(frame)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperLinkTest") end
LT.frame = frame
local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", 12, -10)
title:SetPoint("RIGHT", frame, "RIGHT", -28, 0)
title:SetJustifyH("LEFT")
title:SetWordWrap(false)
local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 2, 2)
close:SetScript("OnClick", function() frame:Hide() end)
local note = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 12, 10)
note:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
note:SetJustifyH("LEFT")
note:SetText("Temporary test. Each button whispers you one version. Blue and clickable in chat = that form works.")
LT.rows = {}
for i = 1, 4 do
	local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("TOPLEFT", 14, -36 - (i - 1) * 28)
	label:SetWidth(240)
	label:SetJustifyH("LEFT")
	local b = Button(frame, "Whisper me", 100, "EnchSellerHelperLinkTest" .. i)
	b:SetPoint("TOPRIGHT", -14, -32 - (i - 1) * 28)
	b:SetScript("OnClick", function() LT.send(i) end)
	Tip(b, function() local v = LT.current and LT.current[i]; return v and ("Whispers you:\n" .. v[2]) end)
	LT.rows[i] = { label = label, button = b }
end

function LT.paint()
	local id = LT.pick()
	local link = id and ESH.Enchants.link(id)
	if not (link and link:find("|Hspell:", 1, true)) then
		title:SetText("Link test: no enchant with a spell link yet")
		LT.current = nil
		for _, r in ipairs(LT.rows) do r.label:SetText(""); r.button:Disable() end
		return
	end
	title:SetText("Link test: " .. link)
	LT.current = LT.variants(link)
	for i, r in ipairs(LT.rows) do
		local v = LT.current[i]
		r.label:SetText(("%d. %s  |cff888888(%d characters)|r"):format(i, v[1], #v[2]))
		r.button:Enable()
	end
end

-- whispers yourself one version (from its button's click)
function LT.send(i)
	local v = LT.current and LT.current[i]
	if not v then return false end
	local _, me = ESH.Nearby.key(UnitName("player"))
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage
	if not (send and me) then ESH.print("Cannot whisper from here.") return false end
	send(("Link test %d (%s): %s"):format(i, v[1], v[2]), "WHISPER", nil, me)
	return true
end

function LT.open() frame:Show(); LT.paint() end
function LT.toggle() if frame:IsShown() then frame:Hide() else LT.open() end end
