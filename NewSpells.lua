local _,ns=...
local L=ns.L
local events=CreateFrame("Frame")
local panel,buttons,page
local spells,listed,pending={},{},{}
local queued,drag
local knownSpells
local checkSpellbook
local generation=0
local PAGE_SIZE=8
local MAX_ACTION_SLOTS=180
local dismissed={}
-- Toggleable hunter abilities can be flagged passive on Forever.
local toggles={[1494]=true,[19878]=true,[19879]=true,[19880]=true,[19882]=true,
    [19883]=true,[19884]=true,[19885]=true,[13163]=true,[13165]=true,
    [5118]=true,[13159]=true,[13161]=true,[20043]=true,[14318]=true,
    [14319]=true,[14320]=true,[14321]=true,[14322]=true}
-- Profession-rank grants are not usable class abilities.
local professionRanks={[25229]=true,[25230]=true,[28894]=true,[28895]=true,[28897]=true}
local function Enabled()return ns.GetEnhancements().newSpells==true end
local function Plain(value)return not (issecretvalue and issecretvalue(value))end
local function SpellSlot(id)
    local book=C_SpellBook
    if not book or not book.FindSpellBookSlotForSpell then return end
    return book.FindSpellBookSlotForSpell(id,true,true)
end
local function Eligible(id,slot,bank,info)
    if professionRanks[id]then return false end
    info=info or (C_SpellBook.GetSpellBookItemInfo and C_SpellBook.GetSpellBookItemInfo(slot,bank))
    if info and (info.isTradeSkill or info.isTradeskill or (info.isHidden and not toggles[id]))then return false end
    local kind=info and info.itemType or C_SpellBook.GetSpellBookItemType(slot,bank)
    if kind~=Enum.SpellBookItemType.Spell and kind~=Enum.SpellBookItemType.Flyout then return false end
    local passive
    if info then passive=info.isPassive else passive=C_SpellBook.IsSpellBookItemPassive(slot,bank)end
    return not passive or toggles[id]==true
end
local function Pickup(id)
    local slot,bank=SpellSlot(id)
    if not slot then return end
    if C_SpellBook.PickupSpellBookItem and C_SpellBook.GetSpellBookItemType(slot,bank)==Enum.SpellBookItemType.Spell then
        C_SpellBook.PickupSpellBookItem(slot,bank)
    else C_Spell.PickupSpell(id)end
end
local function RemoveSpell(id)
    if id then dismissed[id]=true end
    for index,spell in ipairs(spells)do
        if spell==id then table.remove(spells,index);listed[id]=nil;return end
    end
end
local function StopDrag()
    if not drag then return end
    drag=nil
    events:UnregisterEvent("ACTIONBAR_SLOT_CHANGED")
    events:SetScript("OnUpdate",nil)
end
local function Rank(id)
    local text=C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
    return Plain(text)and type(text)=="string"and tonumber(text:match("%d+"))
end
local function LowerRankSlots(id)
    local slots={}
    local rank=Rank(id)
    local name=rank and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    if not Plain(name)or type(name)~="string"or name==""or not PlaceAction or not ClearCursor or not GetActionInfo then return slots end
    for slot=1,MAX_ACTION_SLOTS do
        local kind,old=GetActionInfo(slot)
        if Plain(kind)and Plain(old)and kind=="spell"and type(old)=="number"and old~=id then
            local oldName=C_Spell.GetSpellName(old)
            local oldRank=Plain(oldName)and oldName==name and Rank(old)
            if oldRank and oldRank<rank then slots[#slots+1]=slot end
        end
    end
    return slots
end
local function Upgrade(id)
    if not id or InCombatLockdown()or GetCursorInfo()or not SpellSlot(id)then return end
    local slots=LowerRankSlots(id)
    if #slots==0 then return end
    for _,slot in ipairs(slots)do
        if not pcall(Pickup,id)then return end
        local cursorKind,_,_,cursorSpell=GetCursorInfo()
        if cursorKind~="spell"then return end
        if not Plain(cursorSpell)or (cursorSpell and cursorSpell~=id)then ClearCursor();return end
        local placed=pcall(PlaceAction,slot)
        ClearCursor()
        local kind,actual=GetActionInfo(slot)
        if not placed or not Plain(kind)or not Plain(actual)or kind~="spell"or actual~=id then return end
    end
    RemoveSpell(id)
end
local function CheckDrag()
    local kind,_,_,spell=GetCursorInfo()
    if kind~="spell"or (drag.cursorSpell and Plain(spell)and spell~=drag.cursorSpell)then StopDrag()end
end
local function Build()
    panel=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    panel:SetSize(340,144);panel:SetPoint("CENTER",0,100)
    panel:SetFrameStrata("DIALOG");panel:SetClampedToScreen(true)
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    panel:SetBackdropColor(.09,.09,.09,.96);panel:SetBackdropBorderColor(.45,.38,.29,1)
    panel:EnableMouse(true);panel:SetMovable(true);panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",panel.StartMoving)
    panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
    local title=panel:CreateFontString(nil,"OVERLAY","GameFontNormal")
    title:SetPoint("TOP",0,-9);title:SetText(L("Newly learned spells"))
    local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",0,0);close:SetScript("OnClick",function()panel:Hide()end)
    panel.hint=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    panel.hint:SetPoint("BOTTOM",0,10)
    buttons={}
end
local function Show()
    if not Enabled()or InCombatLockdown()or #spells==0 then if panel then panel:Hide()end;return end
    if not panel then Build()end
    local pages=math.ceil(#spells/PAGE_SIZE)
    page=math.max(1,math.min(page or pages,pages))
    for i=1,PAGE_SIZE do
        local button=buttons[i]
        if not button then
            button=CreateFrame("Button",nil,panel)
            button:SetSize(34,34);button:SetPoint("TOPLEFT",12+(i-1)*40,-33)
            button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            button.icon=button:CreateTexture(nil,"ARTWORK");button.icon:SetAllPoints()
            button:RegisterForDrag("LeftButton");button:RegisterForClicks("RightButtonUp")
            button:SetScript("OnDragStart",function(self)
                if self.spell and not InCombatLockdown()and not GetCursorInfo()and SpellSlot(self.spell)then
                    Pickup(self.spell)
                    local kind,_,_,cursorSpell=GetCursorInfo()
                    if kind=="spell"then
                        drag={spell=self.spell,cursorSpell=Plain(cursorSpell)and cursorSpell or nil}
                        events:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
                        -- Check cancellations on the next frame, after the action-slot event can run.
                        events:SetScript("OnUpdate",CheckDrag)
                    end
                end
            end)
            button:SetScript("OnClick",function(self)
                RemoveSpell(self.spell)
                GameTooltip:Hide();Show()
            end)
            button:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:SetSpellByID(self.spell);GameTooltip:Show()
            end)
            button:SetScript("OnLeave",function()GameTooltip:Hide()end)
            local upgrade=CreateFrame("Button",nil,button,"UIPanelButtonTemplate")
            button.upgrade=upgrade
            upgrade:SetSize(34,19);upgrade:SetPoint("TOP",button,"BOTTOM",0,-3);upgrade:SetText("+")
            upgrade:SetScript("OnClick",function()
                if InCombatLockdown()then return end
                GameTooltip:Hide();Upgrade(button.spell);Show()
            end)
            upgrade:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:SetText(L("Replace lower ranks on the action bars"))
                GameTooltip:Show()
            end)
            upgrade:SetScript("OnLeave",function()GameTooltip:Hide()end)
            buttons[i]=button
        end
        local id=spells[(page-1)*PAGE_SIZE+i]
        button.spell=id
        if id then button.icon:SetTexture(C_Spell.GetSpellTexture(id)or 134400)end
        button.upgrade:SetShown(id~=nil and #LowerRankSlots(id)>0)
        button:SetShown(id~=nil)
    end
    if not panel.previous then
        local function PageButton(label,offset,delta)
            local button=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
            button:SetSize(25,20);button:SetPoint("BOTTOM",offset,27);button:SetText(label)
            button:SetScript("OnClick",function()page=page+delta;Show()end)
            return button
        end
        panel.previous=PageButton("<",-45,-1);panel.next=PageButton(">",45,1)
        panel.counter=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        panel.counter:SetPoint("BOTTOM",0,32)
    end
    panel.previous:SetShown(pages>1);panel.next:SetShown(pages>1)
    panel.counter:SetShown(pages>1);panel.counter:SetText(page.."/"..pages)
    panel.hint:SetText(L("Drag to your action bar. Right-click to dismiss."))
    panel:Show()
end
local function AddSpell(id)
    if dismissed[id]then return false end
    local slot,bank=SpellSlot(id)
    if not slot then return nil end
    if listed[id]or not Eligible(id,slot,bank)then return false end
    if knownSpells then knownSpells[id]=true end
    spells[#spells+1]=id;listed[id]=true
    return true
end
local function ReadSpellbook()
    local book=C_SpellBook
    if not book or not book.GetNumSpellBookSkillLines or not book.GetSpellBookSkillLineInfo
        or not book.GetSpellBookItemInfo then return end
    local bank=Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local active={}
    for index=1,book.GetNumSpellBookSkillLines()or 0 do
        local line=book.GetSpellBookSkillLineInfo(index)
        if line and not line.offSpecID then
            for slot=line.itemIndexOffset+1,line.itemIndexOffset+line.numSpellBookItems do
                local info=book.GetSpellBookItemInfo(slot,bank)
                if info and info.itemType==Enum.SpellBookItemType.Spell
                    and Plain(info.spellID)and type(info.spellID)=="number"and info.spellID>0
                    and Eligible(info.spellID,slot,bank,info)then
                    active[info.spellID]=true
                elseif info and Enum.SpellBookItemType.Flyout and info.itemType==Enum.SpellBookItemType.Flyout
                    and GetFlyoutInfo and GetFlyoutSlotInfo then
                    local flyout=info.actionID
                    if Plain(flyout)and type(flyout)=="number"then
                        local _,_,count=GetFlyoutInfo(flyout)
                        for child=1,count or 0 do
                            local id,override,known=GetFlyoutSlotInfo(flyout,child)
                            if known and Plain(id)and type(id)=="number"and not professionRanks[id]
                                and (toggles[id]or not(C_Spell.IsSpellPassive and C_Spell.IsSpellPassive(id)))then active[id]=true end
                        end
                    end
                end
            end
        end
    end
    if next(active)then return active end
end
local function Flush()
    queued=nil
    if not Enabled()or InCombatLockdown()then return end
    if checkSpellbook then
        checkSpellbook=nil
        local current=ReadSpellbook()
        if current then
            if knownSpells then
                local learned={}
                for id in pairs(current)do if not knownSpells[id]then learned[#learned+1]=id end end
                table.sort(learned)
                for _,id in ipairs(learned)do pending[#pending+1]=id end
            end
            knownSpells=knownSpells or{}
            for id in pairs(current)do knownSpells[id]=true end
        end
    end
    local added,retry
    for _,id in ipairs(pending)do
        local result=AddSpell(id)
        if result then added=true
        elseif result==nil then retry=retry or {};retry[#retry+1]=id end
    end
    pending={}
    if added then page=nil;Show()end
    if retry then
        local current=generation
        C_Timer.After(.5,function()
            if current~=generation or not Enabled()then return end
            if InCombatLockdown()then for _,id in ipairs(retry)do pending[#pending+1]=id end;return end
            local found
            for _,id in ipairs(retry)do if AddSpell(id)then found=true end end
            if found then page=nil;Show()end
        end)
    end
end
local function QueueFlush()
    if queued or InCombatLockdown()then return end
    queued=true
    local current=generation
    C_Timer.After(.15,function()if current==generation then Flush()end end)
end
function ns.RefreshNewSpells()
    if Enabled()then
        knownSpells=knownSpells or ReadSpellbook()
        events:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
        events:RegisterEvent("SPELLS_CHANGED")
    else
        generation=generation+1;queued=nil;knownSpells=nil;checkSpellbook=nil
        StopDrag()
        events:UnregisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
        events:UnregisterEvent("SPELLS_CHANGED")
        spells,listed,pending={},{},{};page=nil
        if panel then panel:Hide()end
    end
end
events:RegisterEvent("PLAYER_LOGIN");events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function(_,event,id,_,guildPerk)
    if event=="PLAYER_LOGIN"then ns.RefreshNewSpells()
    elseif event=="PLAYER_REGEN_ENABLED"then if #pending>0 or checkSpellbook then Flush()end
    elseif event=="SPELLS_CHANGED"then
        checkSpellbook=true;QueueFlush()
    elseif event=="ACTIONBAR_SLOT_CHANGED"then
        if not drag or not Plain(id)or type(id)~="number"or id<=0 then return end
        local kind,spell=GetActionInfo(id)
        if Plain(kind)and Plain(spell)and kind=="spell"and spell and (spell==drag.spell or spell==drag.cursorSpell)then
            RemoveSpell(drag.spell);StopDrag()
            Show()
        end
    elseif event=="LEARNED_SPELL_IN_SKILL_LINE"and Plain(id)and type(id)=="number"and id>0 and Plain(guildPerk)and not guildPerk then
        pending[#pending+1]=id
        QueueFlush()
    end
end)
SLASH_BELNEWSPELLS1="/belnewspells"
SlashCmdList.BELNEWSPELLS=Show
SLASH_BELNEWSPELLDEBUG1="/belnewspelldebug"
SlashCmdList.BELNEWSPELLDEBUG=function()
    for _,id in ipairs(spells)do
        local slot,bank=SpellSlot(id)
        local kind=slot and C_SpellBook.GetSpellBookItemType(slot,bank)
        print("Bel Toolbox: new-spell id="..id.." slot="..tostring(slot).." type="..tostring(kind)
            .." icon="..tostring(C_Spell.GetSpellTexture(id)))
    end
end
