local _, ns = ...
local events = CreateFrame("Frame")
local BUBBLE_LIFETIME = 15
ns.ChatFilterWindows = {5, 10, 15, 30, 60, 120}
local channels = { CHAT_MSG_CHANNEL = "channel", CHAT_MSG_SAY = "say", CHAT_MSG_YELL = "yell" }
local secret = issecretvalue or function() return false end
local function readable(v) return not secret(v) and type(v) == "string" and v ~= "" end

function ns.GetChatFilter()
    local db = ns.GetSettings()
    db.chatFilter = db.chatFilter or {}
    return db.chatFilter
end

function ns.ChatFilterWindow()
    local seconds = tonumber(ns.GetChatFilter().seconds)
    for _, value in ipairs(ns.ChatFilterWindows) do
        if value == seconds then return value end
    end
    return 15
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
    return (s:gsub("[%p]", ""):gsub("，",""):gsub("、",""):gsub("。",""):gsub("／",""):gsub("·","")
        :gsub("！",""):gsub("？",""):gsub("～",""):gsub("：",""))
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

local function burst(msg, key, author, now, window)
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
        if now - old.last >= window then break end
        if similar(row, old) then
            local suppress = old.previous and now - old.previous < window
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
local hidden, keep, muted, decisions = {}, {}, {}, {}
local tick, elapsed, window = nil, 0, 15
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
    local block = not exempt and burst(msg, key, author, now, window)
    decisions[id] = block
    if kind ~= "channel" and cfg.bubbles ~= false and C_ChatBubbles and C_ChatBubbles.GetAllChatBubbles then
        -- Native bubbles expose text but no reliable sender. Prefer showing identical
        -- lines when one belongs to the player or a channel the user excluded.
        if exempt then
            keep[key], muted[key] = now + BUBBLE_LIFETIME, nil
        elseif block and (keep[key] or 0) <= now then
            muted[key] = now + BUBBLE_LIFETIME
        elseif muted[key] then
            muted[key] = nil -- A fresh allowed line can outlive a short detection window.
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
    wipe(keep); wipe(muted); wipe(decisions); wipe(bursts)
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
    window = ns.ChatFilterWindow()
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
