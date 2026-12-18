local _, ns = ...
local EUI = EllesmereUI
local history = C_LootHistory
local events = CreateFrame("Frame")
local labels, matches = {}, {}
local enabled, queued
local playerLists = {}
local hovered, choiceTooltip
local choiceTitles = {NeedButton=NEED or "Need",GreedButton=GREED or "Greed",PassButton=PASS or "Pass"}
local rollStates = Enum.EncounterLootDropRollState or { NeedMainSpec = 0, NeedOffSpec = 1, Greed = 3, Pass = 5 }
local choiceByState = {
    [rollStates.NeedMainSpec] = "NeedButton",
    [rollStates.NeedOffSpec] = "NeedButton",
    [rollStates.Greed] = "GreedButton",
    [rollStates.Pass] = "PassButton",
}
local choices = { "NeedButton", "GreedButton", "PassButton" }
local historyEvents = {
    "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS",
    "LOOT_HISTORY_UPDATE_DROP", "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_CLEAR_HISTORY",
}

local function Plain(value)
    return not (issecretvalue and issecretvalue(value))
end

local function ItemKey(link)
    if Plain(link) and type(link) == "string" then
        return link:match("|H(item:[^|]+)|h") or link:match("^(item:[^|]+)$")
    end
end

local function HideBonusRollMover()
    local registered = EUI._unlockRegisteredElements
    local mover = registered and registered.EUI_BonusRoll
    if EUI.IS_FOREVER and mover then
        mover.isHidden = function() return true end
    end
end

function ns.SetLootRollMovement(enabled)
    if not EUI._InitShifterLootWindows then return end
    EllesmereUIDB = EllesmereUIDB or {}
    EllesmereUIDB.shifterLootUnlock = enabled
    if enabled then
        EllesmereUIDB.shifterLootHideOverlays = false
        EUI._InitShifterLootWindows()
        HideBonusRollMover()
    elseif EUI._DisableShifterLootWindows then
        EUI._DisableShifterLootWindows()
    end
end

local function HideNames(button)
    if hovered==button then
        hovered=nil
        if choiceTooltip then choiceTooltip:Hide() end
    end
end
local function ShowNames(button)
    local data=playerLists[button]
    if not enabled or not data or not button:IsShown() then HideNames(button);return end
    hovered=button
    if not choiceTooltip then
        choiceTooltip=CreateFrame("GameTooltip","BelToolboxLootChoiceTooltip",UIParent,"GameTooltipTemplate")
    end
    choiceTooltip:SetOwner(button,"ANCHOR_NONE")
    choiceTooltip:ClearAllPoints()
    -- Keep Blizzard's explanation (including why Need is unavailable) intact.
    if GameTooltip and GameTooltip:IsShown() and GameTooltip:GetOwner()==button then
        choiceTooltip:SetPoint("TOPLEFT",GameTooltip,"BOTTOMLEFT",0,-2)
    else choiceTooltip:SetPoint("TOPLEFT",button,"TOPRIGHT",4,0)end
    choiceTooltip:SetText(data.title)
    if not data.players then choiceTooltip:AddLine(ns.L("Loot choices unavailable"),.7,.7,.7)
    elseif #data.players==0 then choiceTooltip:AddLine(ns.L("No players have chosen this yet."),.7,.7,.7)
    else
        for _,player in ipairs(data.players)do
            local colors=CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
            local color=colors and player.class and colors[player.class]
            choiceTooltip:AddLine(player.name,color and color.r or 1,color and color.g or 1,color and color.b or 1)
        end
    end
    choiceTooltip:Show()
end
local function Draw(frame, counts, players)
    local buttons = frame.LootButtonContainer or frame
    for _, choice in ipairs(choices) do
        local button = buttons[choice]
        if button and button:IsShown() then
            local label = labels[button]
            if not label then
                label = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
                -- Need and Greed are stacked tightly on Forever's default frame.
                label:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, 2)
                label:SetShadowOffset(1, -1)
                labels[button] = label
                button:HookScript("OnEnter",ShowNames)
                button:HookScript("OnLeave",HideNames)
                button:HookScript("OnHide",HideNames)
            end
            playerLists[button]={title=choiceTitles[choice],players=players and players[choice]}
            label:SetText(counts and tostring(counts[choice] or 0) or "–")
            label:Show()
        end
    end
end

local function DropIdentity(encounterID,key,item)
    return encounterID..":"..key..":"..item
end
local function FindDrops()
    local used, candidates, drops = {}, {}, {}
    for _, match in pairs(matches) do
        used[DropIdentity(match.encounterID,match.key,match.item)] = true
    end
    for _, encounter in ipairs(history.GetAllEncounterInfos() or {}) do
        local encounterID = encounter.encounterID
        if Plain(encounterID) and type(encounterID) == "number" then
            for _, drop in ipairs(history.GetSortedDropsForEncounter(encounterID) or {}) do
                local item = ItemKey(drop.itemHyperlink)
                local key=drop.lootListKey
                if not Plain(key)then key=nil end
                if key==nil then key=drop.lootListID end
                if item and Plain(key) and type(key)=="number"then
                    local identity=DropIdentity(encounterID,key,item)
                    -- Identical items under the same keys remain ambiguous.
                    if drops[identity]==nil then drops[identity]=drop else drops[identity]=false end
                    if not used[identity] and Plain(drop.winner) and Plain(drop.allPassed)
                        and not drop.winner and not drop.allPassed then
                        candidates[item]=candidates[item]or{}
                        candidates[item][#candidates[item]+1]={encounterID=encounterID,key=key,item=item,identity=identity}
                    end
                end
            end
        end
    end
    for _,list in pairs(candidates)do
        table.sort(list,function(a,b)
            if a.encounterID~=b.encounterID then return a.encounterID<b.encounterID end
            return a.key<b.key
        end)
    end
    return candidates,drops
end

local function Update()
    for _, label in pairs(labels) do label:Hide() end
    wipe(playerLists)
    if not enabled then return end

    local active = {}
    local container = GroupLootContainer
    for _, frame in pairs(container and container.rollFrames or {}) do
        local id = frame.rollID
        if frame:IsShown() and Plain(id) and type(id) == "number" then
            local item = ItemKey(GetLootRollItemLink(id))
            active[#active + 1] = { frame = frame, id = id, item = item }
            if matches[id]and matches[id].item~=item then matches[id]=nil end
        end
    end
    -- Forever can file different items under the same encounter/list key.
    -- Read the whole list, and bind repeated items oldest-roll/lowest-key first.
    local candidates,drops=FindDrops()
    table.sort(active,function(a,b)return a.id<b.id end)
    local nextCandidate={}
    for _, roll in ipairs(active) do
        local match = matches[roll.id]
        if not match and roll.item then
            local list=candidates[roll.item]or{}
            local index=nextCandidate[roll.item]or 1
            while list[index]and not drops[list[index].identity]do index=index+1 end
            match=list[index]
            nextCandidate[roll.item]=index+1
            matches[roll.id] = match
        end
        local drop = match and drops[DropIdentity(match.encounterID,match.key,match.item)]
        local counts, players
        if drop and ItemKey(drop.itemHyperlink) == roll.item and Plain(drop.rollInfos) and type(drop.rollInfos) == "table" then
            counts = {}
            players={NeedButton={},GreedButton={},PassButton={}}
            for _, info in ipairs(drop.rollInfos) do
                local state = info.state
                local choice = Plain(state) and choiceByState[state]
                if choice then
                    counts[choice] = (counts[choice] or 0) + 1
                    local name=Plain(info.playerName) and type(info.playerName)=="string" and info.playerName or ns.L("Unknown player")
                    local class=Plain(info.playerClass) and type(info.playerClass)=="string" and info.playerClass or nil
                    players[choice][#players[choice]+1]={name=name,class=class}
                end
            end
            for _,list in pairs(players)do table.sort(list,function(a,b)return a.name<b.name end)end
        end
        Draw(roll.frame, counts, players)
    end
    if hovered then ShowNames(hovered)end
end

local function QueueUpdate()
    if queued or not enabled then return end
    queued = true
    C_Timer.After(0, function()
        queued = nil
        Update()
    end)
end

function ns.RefreshLootRollCounts()
    local wanted = ns.GetEnhancements().lootRollCounts == true and history
        and history.GetAllEncounterInfos and history.GetSortedDropsForEncounter
        and GetLootRollItemLink and true or false
    if wanted == enabled then return end
    enabled = wanted
    for _, event in ipairs(historyEvents) do
        if enabled then events:RegisterEvent(event)
        elseif events:IsEventRegistered(event) then events:UnregisterEvent(event) end
    end
    if enabled then QueueUpdate()
    else
        wipe(matches)
        wipe(playerLists)
        if hovered then HideNames(hovered)end
        for _, label in pairs(labels) do label:Hide() end
    end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, id)
    if event == "PLAYER_LOGIN" then
        C_Timer.After(0, HideBonusRollMover)
        if GroupLootContainer_Update then hooksecurefunc("GroupLootContainer_Update", QueueUpdate) end
        ns.RefreshLootRollCounts()
        return
    end
    if event == "LOOT_HISTORY_CLEAR_HISTORY" or event == "CANCEL_ALL_LOOT_ROLLS" then wipe(matches) end
    if (event == "START_LOOT_ROLL" or event == "CANCEL_LOOT_ROLL") and Plain(id) and type(id) == "number" then
        matches[id] = nil
    end
    QueueUpdate()
end)
