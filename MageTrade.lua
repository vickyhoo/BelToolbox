-- One physical click places one existing bag stack. Conjuring and rank
-- selection stay on the Mage Bar; this module never accepts a trade.
local _,ns=...
local panel,buttons,trading=nil,{},false
local skin
local function SkinPanel()
    if not panel or not skin then return end
    skin.Shell(panel)
    skin.Font(panel.title,1,1,1)
    for _,button in pairs(buttons)do
        skin.Button(button)
        if button.GetFontString then skin.Font(button:GetFontString())end
        if skin.StateButtonLabel then skin.StateButtonLabel(button)end
    end
end
-- EUI's public facade owns fonts, button states and live theme changes.
-- Keep it for this lazily-created panel, including late skin registration.
if EllesmereUI and EllesmereUI.RegisterSkin then
    EllesmereUI.RegisterSkin("BelToolbox",function(api)
        skin=api
        SkinPanel()
    end)
end
local _,class=UnitClass("player")
local catalog={}
for _,category in ipairs(ns.MageCategories)do
    if category.key=="food"or category.key=="water"then
        for rank,spell in ipairs(category.spells)do
            local id=ns.MageConjuredItems[spell]
            if id then catalog[id]={kind=category.key,rank=rank}end
        end
    end
end
local function Plain(v)return not(issecretvalue and issecretvalue(v))end
local function Wanted()return class=="MAGE"and ns.GetMageSettings().tradeHelper==true end
local function Collect(kind)
    local main=_G["BelToolboxMage"..kind]
    local spell=main and main.activeSpell or(ns.GetMageSettings().lastSpells or{})[kind]
    local preferred=spell and ns.MageConjuredItems[spell]
    local list,total={},0
    for bag=0,NUM_BAG_SLOTS or 4 do
        for slot=1,C_Container.GetContainerNumSlots(bag)do
            local info=C_Container.GetContainerItemInfo(bag,slot)
            if info and Plain(info.itemID)and Plain(info.stackCount)then
                local data=catalog[info.itemID]
                if data and data.kind==kind and type(info.stackCount)=="number"and info.stackCount>0 then
                    total=total+info.stackCount
                    if Plain(info.isLocked)and not info.isLocked then
                        list[#list+1]={bag=bag,slot=slot,id=info.itemID,count=info.stackCount,rank=data.rank,preferred=info.itemID==preferred}
                    end
                end
            end
        end
    end
    table.sort(list,function(a,b)
        if a.preferred~=b.preferred then return a.preferred end
        if not preferred and a.rank~=b.rank then return a.rank>b.rank end
        if a.count~=b.count then return a.count<b.count end
        if a.bag~=b.bag then return a.bag<b.bag end
        return a.slot<b.slot
    end)
    return list,total
end
local function Say(key)print(ns.L("Bel Toolbox")..": "..ns.L(key))end
local function Give(kind)
    if not Wanted()or not trading or not TradeFrame or not TradeFrame:IsShown()or InCombatLockdown()then return end
    if GetCursorInfo()then Say("Put down the cursor item first.");return end
    local free
    for slot=1,6 do
        local name=GetTradePlayerItemInfo(slot)
        local link=GetTradePlayerItemLink(slot)
        if Plain(name)and Plain(link)and not name and not link then free=slot;break end
    end
    if not free then Say("No empty trade slots.");return end
    local stacks=Collect(kind)
    local stack=stacks[1]
    if not stack then Say("No unlocked conjured stack available.");return end
    C_Container.PickupContainerItem(stack.bag,stack.slot)
    if CursorHasItem()then ClickTradeButton(free)end
    if CursorHasItem()then ClearCursor()end
end
local function Build()
    panel=CreateFrame("Frame","BelToolboxMageTrade",TradeFrame,"BackdropTemplate")
    panel:SetSize(172,100);panel:SetPoint("TOPLEFT",TradeFrame,"TOPRIGHT",6,-28);panel:SetClampedToScreen(true)
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    panel:SetBackdropColor(.06,.07,.08,.95);panel:SetBackdropBorderColor(.4,.35,.3,1)
    local title=panel:CreateFontString(nil,"OVERLAY","GameFontNormal")
    panel.title=title
    title:SetPoint("TOP",0,-8);title:SetText(ns.L("Mage trade helper"))
    for index,kind in ipairs({"water","food"})do
        local button=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        button:SetSize(156,28);button:SetPoint("TOPLEFT",8,-25-(index-1)*32)
        button:SetScript("OnClick",function()Give(kind)end)
        button:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(ns.L("Click to add one conjured stack. Existing trade items are preserved."),1,1,1,1,true)
            local stacks=Collect(kind)
            if stacks[1]then
                local name,_,_,_,level=C_Item.GetItemInfo(stacks[1].id)
                if name then GameTooltip:AddLine(name,1,1,1)end
                if Plain(level)and type(level)=="number"then GameTooltip:AddLine(ns.L("Created item requires level %d",math.max(1,level)),.4,1,.4)end
            end
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave",function()GameTooltip:Hide()end)
        buttons[kind]=button
    end
    SkinPanel()
end
function ns.RefreshMageTrade()
    if not Wanted()or not trading or not TradeFrame or not TradeFrame:IsShown()then if panel then panel:Hide()end;return end
    if not panel then Build()end
    for kind,button in pairs(buttons)do
        local stacks,total=Collect(kind)
        button:SetText(ns.L(kind=="water"and "Give water (%d)"or "Give food (%d)",total))
        button:SetEnabled(not InCombatLockdown()and #stacks>0)
    end
    panel:Show()
end
local events=CreateFrame("Frame")
for _,event in ipairs({"TRADE_SHOW","TRADE_CLOSED","TRADE_REQUEST_CANCEL","BAG_UPDATE_DELAYED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"})do events:RegisterEvent(event)end
events:SetScript("OnEvent",function(_,event)
    if event=="TRADE_SHOW"then trading=true
    elseif event=="TRADE_CLOSED"or event=="TRADE_REQUEST_CANCEL"then trading=false end
    if trading or panel then ns.RefreshMageTrade()end
end)
