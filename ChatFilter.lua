local _, ns = ...
local events = CreateFrame("Frame")
local channels = { CHAT_MSG_CHANNEL = "channel", CHAT_MSG_SAY = "say", CHAT_MSG_YELL = "yell" }
local secret = issecretvalue or function() return false end
local function readable(v) return not secret(v) and type(v) == "string" and v ~= "" end

function ns.GetChatFilter()
    local db = ns.GetSettings()
    db.chatFilter = db.chatFilter or {}
    return db.chatFilter
end

-- Keep the visible link label. A raid marker may be a token in chat but a texture in a bubble.
local markers = { ["星星"]=true, ["星形"]=true, ["圆圈"]=true, ["大饼"]=true, ["菱形"]=true,
    ["钻石"]=true, ["三角"]=true, ["三角形"]=true, ["月亮"]=true, ["方块"]=true, ["十字"]=true,
    ["红叉"]=true, ["骷髅"]=true, star=true, circle=true, diamond=true, triangle=true,
    moon=true, square=true, cross=true, skull=true }
local function stripMarker(token)
    if markers[token:lower()] or token:lower():match("^rt[1-8]$") then return "" end
end
local function plain(s)
    return (s:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
        :gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", "")
        :gsub("{([^{}]+)}", stripMarker):gsub("%s+", ""):gsub("　", ""):lower())
end
local function compact(s)
    return (s:gsub("Ｆ","f"):gsub("ｆ","f"):gsub("Ｍ","m"):gsub("ｍ","m")
        :gsub("[%p]", ""):gsub("，",""):gsub("、",""):gsub("。",""):gsub("／",""):gsub("·",""))
end
local function has(s, terms, needed)
    needed = needed or 1
    for _, term in ipairs(terms) do
        if s:find(term, 1, true) then
            needed = needed - 1
            if needed == 0 then return true end
        end
    end
    return false
end

local enchant = {"附魔","代附","付魔","附磨","符魔"}
local effects = {"十字军","灼热","洞察","启示","寒冬之力","冰寒","邪恶武器","烈焰","吸血",
    "65法","55法","100治","15敏","25敏","8速","4属","16法","150血"}
local gear = {"武器","项链","头腿","护腕","手套","胸","披风","鞋","靴","盾牌","副手"}
local stats = {"敏","智","耐","速","属性","治疗","法伤","法强","力量","防御","精神"}
local services = {"代工","手工","包材","包料","来料","自备","秒回","全套","齐全","全系","全配方",
    "低价","便宜","良心价","白菜价","价格表","满级","专业附魔","专业fm","代附魔","代fm","接单","送吃喝"}
local sales = {"直接交易","点交易","交易我","请交易","密我","私聊我","出售","甩卖","需要的m"}
local water = {"大水","魔法水","法师水","晶水","55水","55级水","吃喝","搓水","造水","大面包","魔法面包","法师面包","卖水","卖面包"}
local portals = {"开门","传送门","暴风门","铁炉堡门","奥格门","幽暗门","雷霆门","达纳苏斯门"}
local dungeons = {"钥匙","门任务","副本","黑上","黑下","厄运","通灵","斯坦索姆","黑龙","熔火","stsm"}
local buyers = {"求购","求个","求附","求fm","找附","找fm","谁会","请问","有没有","有附魔师吗","有附魔吗","有fm吗",
    "找法师","求法师","来个法师","求水","求大水","求开","求门","求吃喝","谁卖","买水","买大水","求传送","求面包"}
local extra = {}
local function ad(key, cfg)
    local s = compact(key)
    if has(s, extra) then return true end
    if has(s, buyers) or s:find("^求") or (s:find("^找") and not s:find("^找我")) or s:find("^收") then return false end

    local price = s:find("%d+g") or s:find("%d+金") or s:find("%d+银") or s:find("一金")
    local selling = price or has(s, sales)
    if cfg.enchant ~= false then
        local fm = has(s, enchant) or s:find("%f[%a]fm%f[%A]")
        if fm and (selling or has(s, services) or has(s, effects, 2)) then return true end
        if has(s, effects, 3) or (has(s, effects) and (has(s, services) or (selling and has(s, effects, 2)))) then return true end
        -- A list of slots and bonuses often omits the profession and every spell name.
        if #s >= 45 and has(s, gear, 3) and has(s, stats, 3) and s:find("%d+%D+%d+%D+%d+") then return true end
    end
    if cfg.mage ~= false then
        local food = has(s, water)
        local portal = has(s, portals) and not has(s, dungeons)
        if (food or portal) and not s:find("自备吃喝") and not s:find("带好吃喝") then
            if selling or (food and portal) or s:find("卖") or s:find("专业开门") or s:find("代开门") then return true end
        end
    end
    return false
end

local function mine(author, guid)
    local player = UnitGUID("player")
    if readable(guid) and readable(player) then return guid == player end
    local name, realm = UnitFullName("player")
    if not readable(name) then return true end
    if not readable(realm) then realm = GetNormalizedRealmName() end
    return author == name or (readable(realm) and author == name.."-"..realm)
end

-- A rolling window only needs the two most recent arrivals per message family.
-- Keep the original sample so small edits cannot drift into unrelated messages.
local bursts = {}
local function pairsOf(row)
    if not row.pairs then
        local counts, previous = {}, nil
        for char in row.text:gmatch("[^\128-\191][\128-\191]*") do
            if previous then
                local pair = previous .. char
                counts[pair] = (counts[pair] or 0) + 1
            end
            previous = char
        end
        row.pairs = counts
    end
    return row.pairs
end

local function similar(a, b)
    if a.guard ~= b.guard then return false end
    if a.text == b.text then return true end
    if a.size < 12 or b.size < 12 then return false end
    -- Require 80% overlap in adjacent UTF-8 character pairs, counting repeats.
    local required = 0.8 * (math.max(a.size, b.size) - 1)
    if math.min(a.size, b.size) - 1 < required then return false end
    local counts, hits = pairsOf(b), 0
    for pair, n in pairs(pairsOf(a)) do
        if counts[pair] then
            hits = hits + math.min(n, counts[pair])
            if hits >= required then return true end
        end
    end
    return false
end

local function burst(msg, key, author, now)
    local text = compact(key)
    if text == "" then text = key end
    local _, size = text:gsub("[^\128-\191]", "")
    -- Keep prices, quantities and linked IDs distinct. Short replies like "+1"
    -- are common from multiple players, so only combine those per speaker.
    local guard = size < 4 and author or ""
    for num in key:gmatch("%d+%.?%d*") do guard = guard .. ":" .. num end
    for link in msg:gmatch("|H([^|]+)|h") do guard = guard .. "|" .. link end
    local row = {text=text, size=size, guard=guard, last=now}
    for i = #bursts, 1, -1 do
        local old = bursts[i]
        if now - old.last >= 15 then break end
        if similar(row, old) then
            local suppress = old.previous and now - old.previous < 15
            old.previous, old.last = old.last, now
            table.remove(bursts, i)
            bursts[#bursts+1] = old
            return suppress == true
        end
    end
    if #bursts >= 256 then table.remove(bursts, 1) end
    bursts[#bursts+1] = row
    return false
end

-- Chat filters can run once per tab (or never if another addon already filtered the
-- message). Also listen for the original Say/Yell event so bubbles work independently.
local hidden, keep, muted, repeats, decisions = {}, {}, {}, {}, {}
local tick, nextSweep, elapsed = nil, nil, 0
local function decide(_, event, msg, author, _, _, _, _, _, _, _, _, line, guid)
    local cfg = ns.GetChatFilter()
    local kind = channels[event]
    if not cfg.enabled or not kind or not readable(msg) or not readable(author) or secret(guid) then return false end
    local now = GetTime()
    if now ~= tick then wipe(decisions); tick = now end
    local id = not secret(line) and line and line ~= 0 and line or event..author..msg
    if decisions[id] ~= nil then return decisions[id] end
    local key = plain(msg)
    if key == "" then return false end
    local exempt = cfg[kind] == false or mine(author, guid)
    local block = not exempt and ad(key, cfg)
    if not exempt and not block and cfg.burst ~= false then
        block = burst(msg, key, author, now)
    end
    if not exempt and not block and cfg.repeatLong then
        local _, length = key:gsub("[^\128-\191]", "")
        if length >= 12 then
            if not nextSweep or now >= nextSweep then
                for k, expiry in pairs(repeats) do if expiry <= now then repeats[k] = nil end end
                nextSweep = now + 15
            end
            block = (repeats[key] or 0) > now
            if not block then repeats[key] = now + 60 end
        end
    end
    decisions[id] = block
    if kind ~= "channel" and cfg.bubbles ~= false and C_ChatBubbles and C_ChatBubbles.GetAllChatBubbles then
        -- Native bubbles expose text but no reliable sender. Prefer showing identical
        -- lines when one belongs to the player or a channel the user excluded.
        if exempt then
            keep[key], muted[key] = now + 15, nil
        elseif block and (keep[key] or 0) <= now then
            muted[key] = now + 15
        else
            return block
        end
        elapsed = 0.1 -- check on the next frame, then briefly poll for late/recycled bubbles
        events:Show()
    end
    return block
end

-- EUI draws a separate UIParent overlay, leaving the native text at alpha zero.
-- Learn its outer -> overlay association only on a cache miss for a matching ad.
local overlays, nextLookup = {}, 0
local function findOverlay(outer, now)
    local cb = EllesmereUI and EllesmereUI.ChatBubbles
    if not cb or not cb.DB then return end
    local cfg = cb.DB(false)
    if not cfg or not cfg.enabled then return end
    if not overlays[outer] and now >= nextLookup then
        nextLookup = now + 1
        for _, f in ipairs({UIParent:GetChildren()}) do
            if type(f) == "table" and type(rawget(f,"outer")) == "table" and not f:IsForbidden()
                and readable(rawget(f,"channel")) and rawget(f,"text") and rawget(f,"bg") then
                overlays[f.outer] = f
            end
        end
    end
    return overlays[outer]
end

local function restore(f, alpha)
    if not f:IsForbidden() and not f:IsProtected() and f:GetAlpha() == 0 then f:SetAlpha(alpha) end
end
local function release(f)
    pcall(restore, f, hidden[f])
    hidden[f] = nil
end
local function clear()
    for f in pairs(hidden) do release(f) end
    wipe(keep); wipe(muted); wipe(decisions); wipe(repeats); wipe(bursts)
    events:Hide()
end

local function checkBubble(outer, now, active)
    if outer:IsForbidden() or not outer:IsShown() then return end
    local child = outer:GetChildren()
    if not child or child:IsForbidden() or not child:IsShown() or not child.String then return end
    local text = child.String:GetText()
    if not readable(text) then return end
    local key = plain(text)
    if not muted[key] then return end
    local f = child
    if child:GetAlpha() == 0 then
        local overlay = findOverlay(outer, now)
        if overlay and overlay:IsShown() and overlay.outer == outer then
            hidden[child] = nil -- EUI now owns the native child's alpha.
            if overlay.channel ~= "say" and overlay.channel ~= "yell" then return end
            local shown = overlay.text:GetText()
            if not readable(shown) or plain(shown) ~= key then return end
            f = overlay
        end
    end
    if f:IsForbidden() or f:IsProtected() then return end
    local alpha = f:GetAlpha()
    if secret(alpha) then return end
    if alpha > 0 then
        f:SetAlpha(0)
        hidden[f] = alpha
    end
    active[f] = true
end

local active = {}
events:SetScript("OnUpdate", function(self, dt)
    elapsed = elapsed + dt
    if elapsed < 0.1 then return end
    elapsed = 0
    local now = GetTime()
    for k, t in pairs(keep) do if t <= now then keep[k] = nil end end
    for k, t in pairs(muted) do if t <= now then muted[k] = nil end end
    wipe(active)
    if next(muted) and not IsInInstance() then
        local ok, list = pcall(C_ChatBubbles.GetAllChatBubbles, false)
        if ok and type(list) == "table" then
            -- A frame can become forbidden between enumeration and reading its children.
            for _, outer in ipairs(list) do pcall(checkBubble, outer, now, active) end
        end
    end
    for f in pairs(hidden) do if not active[f] then release(f) end end
    if not next(muted) and not next(keep) then self:Hide() end
end)

local registered = {}
function ns.RefreshChatFilter()
    clear()
    local cfg = ns.GetChatFilter()
    wipe(extra)
    for word in (cfg.words or ""):gsub("，", ","):gmatch("[^,]+") do
        local term = compact(plain(word))
        if term ~= "" then extra[#extra+1] = term end
    end
    local add = ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
    local remove = ChatFrameUtil and ChatFrameUtil.RemoveMessageEventFilter or ChatFrame_RemoveMessageEventFilter
    events:UnregisterAllEvents()
    if cfg.enabled then
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("PLAYER_LOGOUT")
    end
    for event, kind in pairs(channels) do
        if cfg.enabled and cfg[kind] ~= false then
            if add and not registered[event] then add(event, decide); registered[event] = true end
        elseif registered[event] and remove then
            remove(event, decide)
            registered[event] = nil
        end
        if cfg.enabled and cfg.bubbles ~= false and kind ~= "channel" then events:RegisterEvent(event) end
    end
end

events:Hide()
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then ns.RefreshChatFilter()
    elseif channels[event] then decide(self, event, ...)
    else clear() end
end)
