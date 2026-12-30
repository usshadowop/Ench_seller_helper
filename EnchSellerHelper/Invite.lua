--[[
	Ench Seller Helper  -  auto invite (0.52.0): the owner's ask. "It watches chats for a mention (fuzzy matching) of
	any enchant I have. When it is detected it auto invites the person, then also whispers them: I can be of
	assistance, where are you? I'll come to you." Speed first when it is on.

	* Off to start with (db.inviteOn). /esh invite opens its window; /esh invite on | off; a tick in Settings; a key
	  binding turns it on and off.
	* What it watches (db.inviteFrom[kind], I.FROM): Say, Yell, every numbered channel (General, Trade, LFG ...: one
	  tick for all of them), whispers to you, and (off to start with) guild chat.
	* The match (I.match): the line is made plain (colour codes and link codes out, the link's [name] kept), lower
	  case, cut into words. Each word becomes a known word (I.canon: an alias, the word itself, a word it starts
	  ("stam" -> stamina, at least 3 letters), or one letter off for words of 5+ letters with the same first letter
	  (2 off from 8 letters): "stamnia", "bracre"), kept per word in a cache that is emptied when the enchant list
	  changes. An enchant matches when every one of its effect's own words is there (not the grade: minor, lesser,
	  ...; not "weapon"), and its slot is too (aliases: wrist, feet, back, hands, 2h, ...), except that an effect word
	  no slot shares ("crusader", "fiery", "lifestealing") is enough by itself. A grade in the line must be the
	  enchant's own when the enchant has one ("greater stam" does not match Minor Stamina; "stam" matches all of
	  them). A link to one of your enchants matches outright. Lines that read like another seller (WTS, selling, LF
	  work, your mats, tips) never match.
	* On a match, in the same moment the line arrives: C_PartyInfo.InviteUnit(sender as chat gave it) (not
	  HasRestrictions in the forever branch's PartyInfoDocumentation, so an event may call it: [doc], not yet seen in
	  game), a sound that is not the whisper sound, a line in chat, and the person goes on top of the waiting list in
	  the Auto invite window, which opens.
	* Not invited: yourself; anyone already in your group; anyone invited in the last db.inviteGap minutes (5);
	  when you are in a group and not its leader (or a raid assistant); when your party is full (5) and not a raid
	  (the game would ask to make a raid).
	* The whisper CANNOT go by itself: C_ChatInfo.SendChatMessage is HasRestrictions on Forever and the owner's rule
	  is chat only from a click. The fastest allowed way: the waiting row's Whisper button, the key binding "Whisper
	  the newest auto-invited buyer" (one key press, nothing to aim at), or /esh invite whisper in an action-bar macro.
	  Each press sends the line to one person. The line is db.inviteLine ({name}: their first name, {enchant}: the
	  link of the enchant they asked for). Someone with a whisper check (Whisper.checked) shows "Again" on the button:
	  that click is the asking. The whisper makes a check like the whisper list's.
	* (0.56.0) Location specific (db.inviteLocOnly, off to start with), the owner's ask: only lines that also name the
	  city you are in (ESH.locCode: UC, TB, Org) are answered. I.namesHere(text): the code itself ("TB", "UC", "Org",
	  "Ogri"), the city's name as one word or two ("Thunder Bluff", "thunderbluff"), one letter off or two letters
	  swapped from 7 letters ("tunderbluff", "thudnerbluff"), two off from 10; any first letter. Outside those three
	  cities the zone's own name is used the same way; with no zone name nothing is answered.
	* Only your own enchants: the index is the character's learned enchants (Enchanting read at least once), no rods
	  or oils.
	* CHAT_MSG_SYSTEM: "X is already in a group" and "You have invited X" are noted on the waiting row (the game's
	  ERR_ALREADY_IN_GROUP_S / ERR_INVITE_PLAYER_S, English copies kept).
]]

local ESH = _G.EnchSellerHelper
local I = {}
ESH.Invite = I

I.DEFAULT_LINE = "I can be of assistance, where are you? I'll come to you."
I.FROM = { -- the ticks, in the window's order: kind, the events, on to start with, the words
	{ kind = "SAY", events = { "CHAT_MSG_SAY" }, on = true, text = "Say" },
	{ kind = "YELL", events = { "CHAT_MSG_YELL" }, on = true, text = "Yell" },
	{ kind = "CHANNEL", events = { "CHAT_MSG_CHANNEL" }, on = true, text = "Channels (Trade, General, LFG ...)" },
	{ kind = "WHISPER", events = { "CHAT_MSG_WHISPER" }, on = true, text = "Whispers to you" },
	{ kind = "GUILD", events = { "CHAT_MSG_GUILD" }, on = false, text = "Guild" },
}
I.MAX_WAITING = 5      -- rows in the waiting list
I.WAIT_MINUTES = 10    -- a waiting row goes after this long
I.recent = {}          -- [key] = time() of the last invite (this session)
I.waiting = {}         -- { key, name, short, id, label, text, t, note }, newest first

local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

function I.on() return ESH.db and ESH.db.inviteOn and true or false end
function I.from(kind)
	local f = ESH.db and ESH.db.inviteFrom
	if type(f) == "table" and f[kind] ~= nil then return f[kind] and true or false end
	for _, k in ipairs(I.FROM) do if k.kind == kind then return k.on end end
	return false
end
function I.gap() return math.max(0, tonumber(ESH.db and ESH.db.inviteGap) or 5) end
function I.line()
	local l = ESH.db and ESH.db.inviteLine
	if type(l) ~= "string" then return I.DEFAULT_LINE end
	return l
end

ESH.on("ADDON_LOADED", function(name)
	if name ~= ESH.name or not ESH.db then return end
	local db = ESH.db
	if db.inviteOn == nil then db.inviteOn = false end
	if db.inviteLine == nil then db.inviteLine = I.DEFAULT_LINE end
	if db.inviteGap == nil then db.inviteGap = 5 end
	if db.inviteSound == nil then db.inviteSound = true end
	if db.inviteLocOnly == nil then db.inviteLocOnly = false end -- (0.56.0)
	if type(db.inviteFrom) ~= "table" then db.inviteFrom = {} end
	for _, k in ipairs(I.FROM) do if db.inviteFrom[k.kind] == nil then db.inviteFrom[k.kind] = k.on end end
end)

-------------------------------------------------------------------------------
-- Words
-------------------------------------------------------------------------------

-- slot words -> the slot as the variables have it (Enchants.varPrefix: "2H Weapon" -> "2hweapon")
local SLOT_ALIAS = {
	bracer = "bracer", bracers = "bracer", wrist = "bracer", wrists = "bracer", bracelet = "bracer", bracelets = "bracer", bracr = "bracer",
	wrsit = "bracer", wirst = "bracer", vambrace = "bracer", vambraces = "bracer", wristguards = "bracer", armguards = "bracer", -- (0.93.0, with the others below)
	boots = "boots", boot = "boots", feet = "boots", foot = "boots",
	chest = "chest", robe = "chest", chestpiece = "chest", breastplate = "chest", bp = "chest",
	cloak = "cloak", cape = "cloak", back = "cloak", cloke = "cloak",
	gloves = "gloves", glove = "gloves", hands = "gloves", hand = "gloves",
	shield = "shield", offhand = "shield",
	weapon = "weapon", wep = "weapon", weap = "weapon", wpn = "weapon", ["1h"] = "weapon", mainhand = "weapon",
	["2h"] = "2hweapon", ["2hand"] = "2hweapon", ["2hander"] = "2hweapon", ["2hweapon"] = "2hweapon", twohand = "2hweapon", twohander = "2hweapon",
}
-- common short forms of effect words (anything else: the start of the word, or a near spelling)
local EFFECT_ALIAS = {
	sta = "stamina", stam = "stamina", stamn = "stamina", stama = "stamina", stammy = "stamina",
	str = "strength", agi = "agility", agil = "agility", int = "intellect", intel = "intellect", intelect = "intellect", intelligence = "intellect",
	spi = "spirit", spr = "spirit", def = "defense", defence = "defense",
	hp = "health", mp = "mana", ms = "speed", run = "speed", runspeed = "speed",
	res = "resistance", resist = "resistance", fr = "resistance",
	ap = "power", sp = "power", heal = "healing", heals = "healing",
	lifesteal = "lifestealing", beastslaying = "beastslayer",
	armor = "protection", armour = "protection", absorb = "absorption", absorbtion = "absorption", insite = "insight",
}
local GRADES = { minor = true, lesser = true, greater = true, superior = true, major = true, mighty = true }
-- words that a slot-less match must not rest on: stats any slot can have
local COMMON = { stamina = true, strength = true, agility = true, intellect = true, spirit = true, defense = true,
	health = true, mana = true, resistance = true, protection = true, absorption = true, deflection = true, armor = true,
	healing = true, power = true, speed = true, stats = true, all = true, damage = true, striking = true, impact = true,
	fire = true, frost = true, shadow = true, nature = true, arcane = true, skill = true, weapon = true, of = true, the = true }
-- words of someone selling, not buying
local SELLER = { wts = true, selling = true, lfw = true, tips = true, tip = true }
local SELLER_PHRASES = { "lf work", "lf customers", "your mats", "ur mats", "you mats", "can enchant", "enchanter here" }

I.GRADES, I.SLOTS = GRADES, SLOT_ALIAS

local index -- { enchants = { { id, slot, grade, words = { ... }, label } }, vocab = { word = true }, slotsOf = { word = n } , links = { [id] = true } }
local cache = {} -- [raw word] = known word or false
local indexFor   -- the enchants table and count it was built from

-- edit distance with a swap of two letters counting as one ("stamnia", "bracre"); words are short
local function Near(a, b, max)
	local la, lb = #a, #b
	if math.abs(la - lb) > max then return false end
	local d = {}
	for i = 0, la do d[i] = { [0] = i } end
	for j = 0, lb do d[0][j] = j end
	for i = 1, la do
		local ca = a:byte(i)
		for j = 1, lb do
			local cb = b:byte(j)
			local v = math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + ((ca == cb) and 0 or 1))
			if i > 1 and j > 1 and ca == b:byte(j - 1) and a:byte(i - 1) == cb then v = math.min(v, d[i - 2][j - 2] + 1) end
			d[i][j] = v
		end
	end
	return d[la][lb] <= max
end

local function Build()
	local enchants = ESH.char and ESH.char.enchants or {}
	local n = 0
	for _ in pairs(enchants) do n = n + 1 end
	if index and indexFor == enchants and index.n == n then return index end
	index = { enchants = {}, vocab = {}, slotsOf = {}, links = {}, n = n }
	for word in pairs(GRADES) do index.vocab[word] = true end
	for _, slot in pairs(SLOT_ALIAS) do index.vocab[slot] = true end
	for _, word in pairs(EFFECT_ALIAS) do index.vocab[word] = true end
	local seen = {} -- [word] = { [slot] = true }
	for id, e in pairs(enchants) do
		if type(e) == "table" and e.enchant and type(e.name) == "string" then
			local slot = e.slot and tostring(e.slot):lower():gsub("[^%w]", "") or nil
			local effect = e.name:match(" %- (.+)$") or e.name:gsub("^Enchant%s*", "")
			local ent = { id = id, slot = slot, words = {}, label = e.name }
			for w in effect:lower():gmatch("[%w]+") do
				if GRADES[w] then ent.grade = w
				elseif w ~= "weapon" and w ~= "of" and w ~= "the" and not w:match("^%d+$") then
					ent.words[#ent.words + 1] = w
					index.vocab[w] = true
					seen[w] = seen[w] or {}
					seen[w][slot or "?"] = true
				end
			end
			if #ent.words > 0 then index.enchants[#index.enchants + 1] = ent end
			index.links[id] = true
		end
	end
	for w, slots in pairs(seen) do
		local c = 0
		for _ in pairs(slots) do c = c + 1 end
		index.slotsOf[w] = c
	end
	index.list = {}
	for w in pairs(index.vocab) do index.list[#index.list + 1] = w end
	table.sort(index.list)
	indexFor = enchants
	cache = {}
	return index
end
I.build = function() index = nil; return Build() end

-- the known word a word of the line stands for, or nil
function I.canon(w)
	local c = cache[w]
	if c ~= nil then return c or nil end
	local idx = index or Build()
	c = SLOT_ALIAS[w] or EFFECT_ALIAS[w]
	if not c and idx.vocab[w] then c = w end
	if not c and #w > 3 and w:sub(-1) == "s" and idx.vocab[w:sub(1, -2)] then c = w:sub(1, -2) end
	if not c and #w >= 3 then
		for _, v in ipairs(idx.list) do
			if #v > #w and v:sub(1, #w) == w then c = v break end
		end
	end
	if not c and #w >= 5 then
		local max = #w >= 8 and 2 or 1
		local first = w:sub(1, 1)
		for _, v in ipairs(idx.list) do
			if v:sub(1, 1) == first and Near(w, v, max) then c = v break end
		end
	end
	cache[w] = c or false
	return c
end

-- a chat line made plain: no colour codes, no link codes (a link's [name] stays), lower case
function I.plain(text)
	text = tostring(text or "")
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
	text = text:lower():gsub("two[%s%-]?hand", "2h"):gsub("2[%s%-]hand", "2h")
	return text
end

local function Seller(text)
	for _, p in ipairs(SELLER_PHRASES) do if text:find(p, 1, true) then return true end end
	for w in text:gmatch("[%w]+") do if SELLER[w] then return true end end
	return false
end

I.seller = Seller -- (0.58.0) Requests.lua skips other sellers' lines the same way

-- The enchant a chat line asks for: its recipeID and name, or nil. Fast: one pass over the words, a cached lookup each.
-- fits (0.70.0, Requests.lua): a function(label, id) an enchant must also pass, for the rank the line names; auto
-- invite passes none.
function I.match(text, fits)
	if type(text) ~= "string" or text == "" then return nil end
	local idx = Build()
	if #idx.enchants == 0 then return nil end
	-- a link to one of your enchants (a spell or an enchant link)
	for id in text:gmatch("|H[se][pn][ec][lh]%a*:(%d+)") do
		id = tonumber(id)
		if id and idx.links[id] and ESH.char.enchants[id] then return id, ESH.char.enchants[id].name end
	end
	local plain = I.plain(text)
	if Seller(plain) then return nil end
	local has, grades = {}, {}
	for w in plain:gmatch("[%w]+") do
		local c = I.canon(w)
		if c then
			has[c] = true
			if GRADES[c] then grades[#grades + 1] = c end
		end
	end
	local best, bestScore
	for _, ent in ipairs(idx.enchants) do
		local all = true
		for _, w in ipairs(ent.words) do if not has[w] then all = false break end end
		if all then
			local slotOK = ent.slot and has[ent.slot]
			if not slotOK then
				-- no slot named: only an effect word that is not a common stat and belongs to one slot of yours
				for _, w in ipairs(ent.words) do
					if not COMMON[w] and (idx.slotsOf[w] or 0) == 1 then slotOK = true break end
				end
			end
			local gradeOK = true
			if slotOK and #grades > 0 and ent.grade then
				gradeOK = false
				for _, g in ipairs(grades) do if g == ent.grade then gradeOK = true end end
			end
			if slotOK and gradeOK and (not fits or fits(ent.label, ent.id)) then
				local score = #ent.words + (ent.grade and has[ent.grade] and 1 or 0)
				if not bestScore or score > bestScore then best, bestScore = ent, score end
			end
		end
	end
	if best then return best.id, best.label end
	return nil
end

-------------------------------------------------------------------------------
-- (0.56.0) Location specific: does the line name the city you are in?
-------------------------------------------------------------------------------

-- each city: its short codes (exact words) and its full name (fuzzy, as one word)
I.CITIES = {
	UC = { codes = { uc = true, ucity = true }, names = { "undercity" } },
	TB = { codes = { tb = true, tbluff = true }, names = { "thunderbluff" } },
	Org = { codes = { org = true, orgs = true, og = true, ogri = true, orgri = true, orgrim = true }, names = { "orgrimmar", "orgrimar" } },
}
function I.locOnly() return ESH.db and ESH.db.inviteLocOnly and true or false end

-- what the line must name now: { codes, names }, and the place's name; nil when there is nothing to go by
function I.here()
	local code = ESH.locCode and ESH.locCode()
	if code and I.CITIES[code] then
		local zone = (GetRealZoneText and GetRealZoneText()) or code
		return I.CITIES[code], zone ~= "" and zone or code
	end
	local zone = (GetRealZoneText and GetRealZoneText()) or ""
	local one = zone:lower():gsub("^the%s+", ""):gsub("[^%w]", "") -- "The Crossroads": "crossroads"
	if #one < 4 then return nil end
	return { codes = {}, names = { one } }, zone
end

local function NearName(w, name)
	if w == name then return true end
	if #w < 7 then return false end
	return Near(w, name, (#name >= 10 and #w >= 10) and 2 or 1)
end

-- true when the line names the place (I.here()'s, or the one given)
function I.namesHere(text, place)
	place = place or I.here()
	if not place then return false end
	local words = {}
	for w in I.plain(text):gmatch("[%w]+") do words[#words + 1] = w end
	for i, w in ipairs(words) do
		if place.codes[w] then return true end
		local two = words[i + 1] and (w .. words[i + 1]) or nil
		for _, name in ipairs(place.names) do
			if NearName(w, name) or (two and NearName(two, name)) then return true end
		end
	end
	return false
end

-------------------------------------------------------------------------------
-- Inviting (from the chat event itself: InviteUnit is not restricted)
-------------------------------------------------------------------------------

local function InGroupWith(name, short)
	if not (IsInGroup and IsInGroup()) then return false end
	for _, n in ipairs({ name, short }) do
		if n and ((UnitInParty and UnitInParty(n)) or (UnitInRaid and UnitInRaid(n))) then return true end
	end
	return false
end

-- why you cannot invite now, or nil
function I.cannot()
	if not (IsInGroup and IsInGroup()) then return nil end
	local raid = IsInRaid and IsInRaid()
	local lead = UnitIsGroupLeader and UnitIsGroupLeader("player")
	local assist = raid and UnitIsGroupAssistant and UnitIsGroupAssistant("player")
	if not (lead or assist) then return "you are in a group and not its leader" end
	if not raid and GetNumGroupMembers and GetNumGroupMembers() >= 5 then return "your party is full" end
	return nil
end

local function Invite(name)
	local fn = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
	if not fn then return false end
	return pcall(fn, name)
end

local function Sound()
	if not (ESH.db and ESH.db.inviteSound and PlaySound and SOUNDKIT) then return end
	-- never SOUNDKIT's whisper sound (the owner's rule)
	local kit = SOUNDKIT.READY_CHECK or SOUNDKIT.RAID_WARNING
	if kit then pcall(PlaySound, kit) end
end

local function Prune()
	local now = time()
	for i = #I.waiting, 1, -1 do
		local w = I.waiting[i]
		if i > I.MAX_WAITING or now - (w.t or 0) > I.WAIT_MINUTES * 60 then table.remove(I.waiting, i) end
	end
end

-- A chat line came in (kind: one of I.FROM's). Returns the waiting row when it invited.
function I.heard(kind, text, sender)
	if not I.on() or not I.from(kind) then return nil end
	text, sender = Plain(text), Plain(sender)
	if type(text) ~= "string" or type(sender) ~= "string" or sender == "" then return nil end
	local key, full, short = ESH.Nearby.key(sender)
	if not key or key == ESH.Nearby.selfKey() then return nil end
	local last = I.recent[key]
	if last and time() - last < I.gap() * 60 then return nil end
	local id, label = I.match(text)
	if not id then return nil end
	-- (0.56.0) location specific: the line must name where you are too
	if I.locOnly() then
		local place, placeName = I.here()
		if not place then
			if not I.locWarned or time() - I.locWarned > 60 then
				I.locWarned = time()
				ESH.print("Auto invite: %s asked for %s, not invited: Location specific is ticked and the addon cannot tell where you are.", full, label)
			end
			return nil
		end
		if not I.namesHere(text, place) then return nil end
	end
	if InGroupWith(sender, short) then return nil end
	local why = I.cannot()
	if why then
		if not I.warned or time() - I.warned > 60 then
			I.warned = time()
			ESH.print("Auto invite: %s asked for %s, not invited: %s.", full, label, why)
		end
		return nil
	end
	I.recent[key] = time()
	local ok = Invite(sender)
	local w = { key = key, name = full, sender = sender, short = short, id = id, label = label, text = text, t = time(), kind = kind,
		note = ok and "invited" or "the invite failed" }
	for i = #I.waiting, 1, -1 do if I.waiting[i].key == key then table.remove(I.waiting, i) end end
	table.insert(I.waiting, 1, w)
	Prune()
	Sound()
	local key1 = GetBindingKey and GetBindingKey("ENCHSELLERHELPER_INVITE_WHISPER")
	ESH.print("Auto invite: |cffffd100%s|r asked for %s%s. %s to whisper them.", full, label, ok and " - invited" or " - the invite failed",
		key1 and ("Press " .. key1) or "Click Whisper in the Auto invite box")
	I.open()
	return w
end

for _, k in ipairs(I.FROM) do
	for _, ev in ipairs(k.events) do
		ESH.on(ev, function(text, sender) I.heard(k.kind, text, sender) end)
	end
end

-- the game's own lines about an invite, noted on the waiting row
local function Pattern(global, english)
	local s = type(global) == "string" and global or english
	s = s:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)"):gsub("%%s", "(.+)")
	return s
end
ESH.on("CHAT_MSG_SYSTEM", function(text)
	text = Plain(text)
	if type(text) ~= "string" or #I.waiting == 0 then return end
	local function Note(pattern, note)
		local who = text:match(pattern)
		if not who then return end
		local key = ESH.Nearby.key(who)
		for _, w in ipairs(I.waiting) do if w.key == key then w.note = note end end
		I.paint()
	end
	Note(Pattern(ERR_ALREADY_IN_GROUP_S, "%s is already in a group."), "already in a group")
	Note(Pattern(ERR_INVITE_PLAYER_S, "You have invited %s to join your group."), "invited")
	Note(Pattern(ERR_DECLINE_GROUP_S, "%s declines your group invitation."), "declined the invite")
	Note(Pattern(ERR_JOINED_GROUP_S, "%s joins the party."), "joined")
end)

-------------------------------------------------------------------------------
-- The whisper (a click or a key press only)
-------------------------------------------------------------------------------

-- the line for a waiting row, or nil and why
function I.message(w)
	local line = ESH.trim(I.line())
	if line == "" then return nil, "the Auto invite line is empty" end
	local link = (ESH.Enchants.link and ESH.Enchants.link(w.id)) or w.label or ""
	line = line:gsub("{[Nn][Aa][Mm][Ee]}", function() return w.short or w.name end)
	line = line:gsub("{[Ee][Nn][Cc][Hh][Aa][Nn][Tt]}", function() return link end)
	if #line > ESH.MAX_CHAT then return nil, "the Auto invite line is over 255 characters" end
	return line
end

-- Whispers a waiting row's person the line (from a click or a key press). Returns true when it went out.
function I.whisper(w)
	if not w then ESH.print("Auto invite: nobody is waiting for a whisper.") return false end
	local msg, why = I.message(w)
	if not msg then ESH.print("Not sent: %s", why) return false end
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if not send then return false end
	send(msg, "WHISPER", nil, w.sender or w.name)
	if ESH.Log then ESH.Log.sent("WHISPER", msg, w.sender or w.name) end -- (0.68.0, S25)
	local recs = ESH.char and ESH.char.whispered
	if recs then
		local old = recs[w.key]
		recs[w.key] = { t = time(), name = w.name, enchant = "your Auto invite line", n = ((type(old) == "table" and old.n) or 0) + 1, ids = { w.id } }
	end
	for i = #I.waiting, 1, -1 do if I.waiting[i] == w then table.remove(I.waiting, i) end end
	ESH.refresh()
	I.paint()
	return true
end

-- the key binding and /esh invite whisper: the newest waiting person
function I.whisperNewest()
	Prune()
	return I.whisper(I.waiting[1])
end

function I.setOn(on)
	ESH.db.inviteOn = on and true or false
	if on then
		local n = #Build().enchants
		ESH.print("Auto invite is |cff00ff00on|r: people asking in chat for one of your %d enchants are invited at once.%s", n,
			n == 0 and " Open your Enchanting window once so the addon knows your enchants." or "")
	else
		ESH.print("Auto invite is off.")
	end
	ESH.refresh()
end
function I.toggleOn() I.setOn(not I.on()) end

-------------------------------------------------------------------------------
-- The Auto invite window
-------------------------------------------------------------------------------

local Tip = ESH.tip
local WIDTH, HEIGHT = 440, 354 -- (0.56.0: 24 more, Location specific)
local ROWS = I.MAX_WAITING

local frame = CreateFrame("Frame", "EnchSellerHelperInviteFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 260, 60)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperInviteFrame") end
I.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperInviteFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
local ui = { rows = {}, from = {} }
I.ui = ui

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Auto invite")
	ui.title = title
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	local on = CreateFrame("CheckButton", "EnchSellerHelperInviteOn", body, "UICheckButtonTemplate")
	on:SetSize(24, 24)
	on:SetPoint("TOPLEFT", 12, -30)
	on:SetScript("OnClick", function(self) I.setOn(self:GetChecked() and true or false) end)
	Tip(on, "Watches chat for someone asking for one of your enchants (near spellings and short forms count: \"bracer stam\", \"crusadr\") and invites them the moment the line comes in. The whisper is one key press or click away: the game lets addons send chat only from a click or key press.")
	local onText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	onText:SetPoint("LEFT", on, "RIGHT", 4, 0)
	onText:SetText("On: invite people who ask for my enchants")
	ui.on = on

	local fromText = body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	fromText:SetPoint("TOPLEFT", 16, -58)
	fromText:SetText("Watch:")
	local SPOT = { { 60, -54 }, { 130, -54 }, { 200, -54 }, { 60, -74 }, { 200, -74 } }
	for i, k in ipairs(I.FROM) do
		local c = CreateFrame("CheckButton", "EnchSellerHelperInviteFrom" .. k.kind, body, "UICheckButtonTemplate")
		c:SetSize(20, 20)
		c:SetPoint("TOPLEFT", SPOT[i][1], SPOT[i][2])
		c:SetScript("OnClick", function(self) ESH.db.inviteFrom[k.kind] = self:GetChecked() and true or false end)
		local t = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		t:SetPoint("LEFT", c, "RIGHT", 2, 0)
		t:SetText(k.text)
		c.kind = k.kind
		ui.from[#ui.from + 1] = c
	end

	-- (0.56.0) location specific
	local loc = CreateFrame("CheckButton", "EnchSellerHelperInviteLocOnly", body, "UICheckButtonTemplate")
	loc:SetSize(20, 20)
	loc:SetPoint("TOPLEFT", 14, -98)
	loc:SetScript("OnClick", function(self) ESH.db.inviteLocOnly = self:GetChecked() and true or false; I.paint() end)
	Tip(loc, function()
		local _, name = I.here()
		return "Only invite when the line also names the city you are in: its short code or its name, misspelled or not (Thunder Bluff: TB, Thunderbluff, Thudnerbluff, tunderbluff; Undercity: UC; Orgrimmar: Org). Elsewhere, the zone's own name.\n\nNow: " .. (name or "the addon cannot tell where you are, so nobody would be invited")
	end)
	local locText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	locText:SetPoint("LEFT", loc, "RIGHT", 2, 0)
	ui.loc, ui.locText = loc, locText

	local lineText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	lineText:SetPoint("TOPLEFT", 16, -128)
	lineText:SetText("Whisper")
	local line = CreateFrame("EditBox", "EnchSellerHelperInviteLine", body, "InputBoxTemplate")
	line:SetSize(350, 20)
	line:SetPoint("LEFT", lineText, "RIGHT", 10, 0)
	line:SetAutoFocus(false)
	line:SetScript("OnTextChanged", function(self, user) if user and ESH.db then ESH.db.inviteLine = self:GetText() end end)
	line:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	line:SetScript("OnEscapePressed", function(self) self:SetText(I.line()); self:ClearFocus() end)
	Tip(line, "The whisper the Whisper button and the key binding send. {name}: their first name, {enchant}: the link of the enchant they asked for. Empty: nothing is sent.")
	ui.line = line

	local gapText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	gapText:SetPoint("TOPLEFT", 16, -156)
	gapText:SetText("Invite the same person again after")
	local gap = CreateFrame("EditBox", "EnchSellerHelperInviteGap", body, "InputBoxTemplate")
	gap:SetSize(36, 20)
	gap:SetPoint("LEFT", gapText, "RIGHT", 10, 0)
	gap:SetAutoFocus(false)
	if gap.SetNumeric then gap:SetNumeric(true) end
	local function SaveGap(self)
		local n = tonumber(self:GetText())
		if n and n >= 0 then ESH.db.inviteGap = math.floor(n) end
		self:SetText(tostring(I.gap()))
	end
	gap:SetScript("OnEnterPressed", function(self) SaveGap(self); self:ClearFocus() end)
	gap:SetScript("OnEditFocusLost", SaveGap)
	Tip(gap, "Minutes before someone already invited can be invited again when they ask again.")
	local gapRest = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	gapRest:SetPoint("LEFT", gap, "RIGHT", 8, 0)
	gapRest:SetText("min")
	ui.gap = gap

	local sound = CreateFrame("CheckButton", "EnchSellerHelperInviteSound", body, "UICheckButtonTemplate")
	sound:SetSize(20, 20)
	sound:SetPoint("LEFT", gapRest, "RIGHT", 16, 0)
	sound:SetScript("OnClick", function(self) ESH.db.inviteSound = self:GetChecked() and true or false end)
	local soundText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	soundText:SetPoint("LEFT", sound, "RIGHT", 2, 0)
	soundText:SetText("Sound")
	Tip(sound, "A sound when someone is invited (the ready check sound, never the whisper sound).")
	ui.sound = sound

	local head = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	head:SetPoint("TOPLEFT", 16, -186)
	head:SetText("Invited, waiting for your whisper")
	ui.head = head
	local hint = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("TOPLEFT", 16, -202)
	hint:SetPoint("RIGHT", body, "RIGHT", -16, 0)
	hint:SetJustifyH("LEFT")
	ui.hint = hint

	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, body)
		r:SetSize(WIDTH - 24, 26)
		r:SetPoint("TOPLEFT", 12, -218 - (i - 1) * 26)
		local b = ESH.button(r, "Whisper", 70, "EnchSellerHelperInviteWhisper" .. i)
		b:SetPoint("LEFT", 0, 0)
		b:SetScript("OnClick", function() I.whisper(r.w) end)
		Tip(b, function() return r.w and ("Whisper " .. r.w.name .. ":\n" .. (I.message(r.w) or "(nothing: the line is empty)")) end)
		local x = CreateFrame("Button", "EnchSellerHelperInviteDismiss" .. i, r, "UIPanelCloseButton")
		x:SetSize(22, 22)
		x:SetPoint("RIGHT", 0, 0)
		x:SetScript("OnClick", function()
			for j = #I.waiting, 1, -1 do if I.waiting[j] == r.w then table.remove(I.waiting, j) end end
			I.paint()
		end)
		local t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		t:SetPoint("LEFT", b, "RIGHT", 6, 0)
		t:SetPoint("RIGHT", x, "LEFT", -4, 0)
		t:SetJustifyH("LEFT")
		t:SetWordWrap(false)
		r.button, r.text, r.dismiss = b, t, x
		local area = CreateFrame("Frame", nil, r)
		area:SetPoint("TOPLEFT", t, "TOPLEFT")
		area:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT")
		area:EnableMouse(true)
		Tip(area, function() return r.w and (r.w.name .. " (" .. r.w.kind:lower() .. "):\n" .. tostring(r.w.text)) end)
		ui.rows[i] = r
	end
end

function I.paint()
	if not frame:IsShown() or not ESH.db then return end
	Prune()
	ui.title:SetText("Auto invite  " .. (I.on() and "|cff00ff00on|r" or "|cffff6060off|r"))
	ui.on:SetChecked(I.on())
	for _, c in ipairs(ui.from) do c:SetChecked(I.from(c.kind)) end
	if not ui.line:HasFocus() then ui.line:SetText(I.line()) end
	if not ui.gap:HasFocus() then ui.gap:SetText(tostring(I.gap())) end
	ui.sound:SetChecked(ESH.db.inviteSound and true or false)
	ui.loc:SetChecked(I.locOnly())
	local _, here = I.here()
	ui.locText:SetText("Location specific: only when they name where I am |cffaaaaaa(now " .. (here or "unknown") .. ")|r")
	local key = GetBindingKey and GetBindingKey("ENCHSELLERHELPER_INVITE_WHISPER")
	ui.hint:SetText(key and ("Press " .. key .. " to whisper the top one.") or
		"Fastest: bind a key to \"Whisper the newest auto-invited buyer\" (Options, Keybindings, AddOns).")
	for i, r in ipairs(ui.rows) do
		local w = I.waiting[i]
		r.w = w
		if w then
			local again = ESH.Whisper and ESH.Whisper.checked and ESH.Whisper.checked(w.key)
			r.button:SetText(again and "Again" or "Whisper")
			r.text:SetText(("|cffffd100%s|r  %s  |cffaaaaaa%s, %s|r"):format(w.name, ESH.Given and ESH.Given.short and ESH.Given.short(w.label) or w.label,
				w.note or "", ESH.ago(time() - w.t)))
			r:Show()
		else
			r:Hide()
		end
	end
end
table.insert(ESH.refreshers, I.paint)
ESH.on("ZONE_CHANGED_NEW_AREA", function() I.paint() end) -- (0.56.0) the "now ..." beside Location specific

function I.open()
	frame:Show()
	if frame.Raise then frame:Raise() end
	ESH.syncCollapsed(frame)
	I.paint()
end
function I.toggle() if frame:IsShown() then frame:Hide() else I.open() end end

-- /esh invite [on|off|whisper]
function I.slash(rest)
	rest = ESH.trim(rest):lower()
	if rest == "on" then I.setOn(true)
	elseif rest == "off" then I.setOn(false)
	elseif rest == "whisper" or rest == "w" then I.whisperNewest()
	elseif rest:match("^test ") then
		local id, label = I.match(rest:sub(6))
		local line = rest:sub(6)
		local where = I.locOnly() and (I.namesHere(line) and ", and it names where you are" or ", but it does not name where you are (Location specific is ticked)") or ""
		ESH.print("Auto invite would %s%s", id and ("match " .. label) or "not match that line", id and where or "")
	else I.toggle() end
end

BINDING_NAME_ENCHSELLERHELPER_INVITE_WHISPER = "Whisper the newest auto-invited buyer"
BINDING_NAME_ENCHSELLERHELPER_INVITE_TOGGLE = "Turn auto invite on or off"
