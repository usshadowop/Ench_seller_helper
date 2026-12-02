--[[
	Ench Seller Helper  -  the people around you, for the whisper list.

	The game has no "players near me" call, so the list is made from what it does show (all [doc], forever branch):
	* "near": players whose nameplates are up (nameplate1..40, NAME_PLATE_UNIT_ADDED), your target and the player
	  under your mouse. Nameplates show friendly players only with friendly nameplates turned on in the game's
	  options; without them this source sees only your target and mouseover.
	* "say": who said something or emoted around you (CHAT_MSG_SAY, CHAT_MSG_EMOTE, CHAT_MSG_TEXT_EMOTE).
	* "yell": who yelled (CHAT_MSG_YELL; a yell reaches the zone).
	* "trade": who spoke in the Trade channel (CHAT_MSG_CHANNEL; the same channel the Trade button uses).
	* "who": a zone scan, C_FriendList.SendWho('z-"<zone>"'), only from the Scan zone button: SendWho is
	  HasRestrictions [doc], so a click. Its answer is WHO_LIST_UPDATE, read with GetNumWhoResults / GetWhoInfo. The
	  game sends a /who answer to its Who window only while SetWhoToUi is true (Blizzard's LFG who list sets it on
	  show, off on hide [source]), so a scan sets it for its own answer and puts it back after. At most 50 names.
	Players of the other faction are left out where the game says which faction they are (units): they cannot be
	whispered. You are never on the list. People stay on it db.nearbyMinutes after they were last seen; the list is
	not saved (who is around changes with every login).
]]

local ESH = _G.EnchSellerHelper
local N = {}
ESH.Nearby = N
N.people = {} -- [key] = { key, name (whisper target), short, class, level, guild, zone, seen = { [source] = GetTime() }, last, near }

N.SOURCES = { near = "nearby", say = "said", yell = "yelled", trade = "Trade", who = "/who" }
N.WHO_COOLDOWN = 5 -- seconds between zone scans (the server answers one /who at a time)

local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

local function MyRealm()
	local r = (GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName()) or ""
	return (tostring(r or ""):gsub("[%s%-]", ""))
end

-- The key a player is kept under, the name to whisper and the short name: "Name" for your own realm,
-- "Name-Realm" for another. nil for a name the game will not let an addon read.
function N.key(name, realm)
	name, realm = Plain(name), Plain(realm)
	if type(name) ~= "string" or name == "" then return nil end
	if type(realm) ~= "string" or realm == "" then
		local base, r = name:match("^([^%-]+)%-(.+)$")
		if base then name, realm = base, r end
	end
	realm = type(realm) == "string" and (realm:gsub("[%s%-]", "")) or ""
	if realm:lower() == MyRealm():lower() then realm = "" end
	local full = realm ~= "" and (name .. "-" .. realm) or name
	return full:lower(), full, name
end

function N.selfKey()
	return N.key(UnitName and UnitName("player"))
end

-- Someone was seen (source: near, say, yell, trade or who). extra: { class, level, guild, zone } when known.
function N.see(name, realm, source, extra)
	local key, full, short = N.key(name, realm)
	if not key or key == N.selfKey() then return nil end
	local p = N.people[key]
	if not p then
		p = { key = key, name = full, short = short, seen = {} }
		N.people[key] = p
	end
	local now = GetTime()
	p.seen[source] = now
	p.last = now
	if extra then
		p.class = Plain(extra.class) or p.class
		p.level = Plain(extra.level) or p.level
		p.guild = Plain(extra.guild) or p.guild
		p.zone = Plain(extra.zone) or p.zone
	end
	N.dirty = true
	return p
end

-- a unit token that is a player of your faction, not you: kept as seen near you
local function SeeUnit(unit, source)
	if not (UnitExists and UnitExists(unit) and UnitIsPlayer and UnitIsPlayer(unit)) then return nil end
	if UnitIsUnit and UnitIsUnit(unit, "player") then return nil end
	local mine, theirs = Plain(UnitFactionGroup and UnitFactionGroup("player")), Plain(UnitFactionGroup and UnitFactionGroup(unit))
	if mine and theirs and mine ~= theirs then return nil end
	local name, realm = UnitName(unit)
	local _, class = UnitClass(unit)
	return N.see(name, realm, source or "near", { class = class, level = UnitLevel and UnitLevel(unit) })
end
N.seeUnit = SeeUnit

-- every nameplate that is up now; the people behind them are "near" until their plate goes
function N.scanPlates()
	local now = {}
	for i = 1, 40 do
		local p = SeeUnit("nameplate" .. i, "near")
		if p then now[p.key] = true end
	end
	for key, p in pairs(N.people) do
		local near = now[key] or false
		if p.near ~= near then p.near = near; N.dirty = true end
	end
end

-- the class a chat line's sender is (its GUID), when the game says
local function ClassFromGUID(guid)
	if type(Plain(guid)) ~= "string" or not GetPlayerInfoByGUID then return nil end
	local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
	return ok and class or nil
end

local function OnChat(source)
	return function(_, sender, _, _, _, _, _, _, _, _, _, guid)
		N.see(sender, nil, source, { class = ClassFromGUID(guid) })
	end
end
ESH.on("CHAT_MSG_SAY", OnChat("say"))
ESH.on("CHAT_MSG_EMOTE", OnChat("say"))
ESH.on("CHAT_MSG_TEXT_EMOTE", OnChat("say"))
ESH.on("CHAT_MSG_YELL", OnChat("yell"))
ESH.on("CHAT_MSG_CHANNEL", function(_, sender, _, channelName, _, _, _, channelIndex, channelBaseName, _, _, guid)
	local trade = ESH.tradeChannel and ESH.tradeChannel()
	local base = Plain(channelBaseName) or Plain(channelName)
	local want = ESH.trim(ESH.db and ESH.db.tradeChannel or "Trade"):lower()
	local isTrade = (trade and Plain(channelIndex) == trade)
		or (type(base) == "string" and base:lower():gsub("^%d+%.%s*", ""):sub(1, #want) == want)
	if isTrade then N.see(sender, nil, "trade", { class = ClassFromGUID(guid) }) end
end)
ESH.on("NAME_PLATE_UNIT_ADDED", function(unit) local p = SeeUnit(unit, "near"); if p then p.near = true end end)
ESH.on("PLAYER_TARGET_CHANGED", function() SeeUnit("target", "near") end)
ESH.on("UPDATE_MOUSEOVER_UNIT", function() SeeUnit("mouseover", "near") end)

-------------------------------------------------------------------------------
-- The zone scan (/who): only from a click
-------------------------------------------------------------------------------

function N.zone() return (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "" end

-- seconds until the next scan may go out (0: now)
function N.whoWait()
	if not N.whoAt then return 0 end
	return math.max(0, N.WHO_COOLDOWN - (GetTime() - N.whoAt))
end

function N.scanZone()
	local F = C_FriendList
	if not (F and F.SendWho) then ESH.print("This client has no /who for addons.") return false end
	if C_GameRules and C_GameRules.IsGameRuleActive and Enum and Enum.GameRule and Enum.GameRule.IngameWhoListDisabled
		and C_GameRules.IsGameRuleActive(Enum.GameRule.IngameWhoListDisabled) then
		ESH.print("/who is turned off here.")
		return false
	end
	if N.whoWait() > 0 then ESH.print("One zone scan every %d seconds: wait a moment.", N.WHO_COOLDOWN) return false end
	local zone = N.zone()
	local filter = zone ~= "" and ((WHO_TAG_ZONE or "z-") .. '"' .. zone .. '"') or ""
	if F.SetWhoToUi then F.SetWhoToUi(true) end
	N.whoAt, N.whoPending, N.whoZone = GetTime(), GetTime(), zone
	F.SendWho(filter, Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social or nil)
	ESH.refresh()
	return true
end

local function WhoDone()
	N.whoPending = nil
	-- give the game's own /who back its usual way, unless its Who window is open (it wants the answers then)
	local F = C_FriendList
	if F and F.SetWhoToUi and not (LFGParentFrame and LFGParentFrame:IsShown()) then F.SetWhoToUi(false) end
end

ESH.on("WHO_LIST_UPDATE", function()
	if not N.whoPending then return end -- someone else's /who: not a scan of where you are
	local F = C_FriendList
	local shown, total = F.GetNumWhoResults()
	local n = 0
	for i = 1, shown or 0 do
		local info = F.GetWhoInfo(i)
		if type(info) == "table" and N.see(info.fullName, nil, "who", { class = info.filename, level = info.level, guild = info.fullGuildName, zone = info.area }) then
			n = n + 1
		end
	end
	WhoDone()
	ESH.print("Zone scan: %d player(s) in %s%s.", n, N.whoZone ~= "" and N.whoZone or "this zone",
		(total and shown and total > shown) and (" (the game lists %d of %d)"):format(shown, total) or "")
	ESH.refresh()
end)

do -- nameplates once a second; a scan with no answer gives up after a few seconds
	local f = CreateFrame("Frame")
	local nextAt = 0
	f:SetScript("OnUpdate", function()
		local now = GetTime()
		if N.whoPending and now - N.whoPending > 6 then
			WhoDone()
			ESH.print("Zone scan: no answer from the server. Try again in a moment.")
			ESH.refresh()
		end
		if now < nextAt then return end
		nextAt = now + 1
		N.scanPlates()
	end)
	N.ticker = f
end

-------------------------------------------------------------------------------
-- The list
-------------------------------------------------------------------------------

-- People seen in the last db.nearbyMinutes (and those whose nameplate is up), oldest dropped.
function N.list()
	local keep = (ESH.db and ESH.db.nearbyMinutes or 15) * 60
	local now = GetTime()
	local out = {}
	for key, p in pairs(N.people) do
		if p.near or now - (p.last or 0) <= keep then
			out[#out + 1] = p
		else
			N.people[key] = nil
		end
	end
	return out
end

-- "nearby, said" : where someone was seen, newest first
function N.sourcesText(p)
	local list = {}
	for source, t in pairs(p.seen) do list[#list + 1] = { source = source, t = t } end
	table.sort(list, function(a, b) return a.t > b.t end)
	local words = {}
	for _, s in ipairs(list) do words[#words + 1] = N.SOURCES[s.source] or s.source end
	return table.concat(words, ", ")
end

function N.forgetAll()
	N.people = {}
	ESH.refresh()
end
