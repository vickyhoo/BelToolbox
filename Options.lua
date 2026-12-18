local addonName, ns = ...
local EUI = _G.EllesmereUI
if not EUI or type(EUI.RegisterPlugin) ~= "function" then return end

local L = ns.L
local title = L("Tooltips")
local page = L("Status Display")

local function BuildToolbarPage(parent,yOffset,key,title,refresh)
    local W=EUI.Widgets
    local y=yOffset
    local _,h
    local function Row(widget,...) _,h=W[widget](W,parent,...);y=y-h end
    local function Toggle(field,text,default)
        Row("Toggle",L(text),y,
            function()local v=ns.Toolbars.Settings(key)[field];if v==nil then return default end;return v end,
            function(v)ns.Toolbars.Settings(key)[field]=v;refresh()end)
    end
    Row("SectionHeader",L(title),y)
    Toggle("enabled","Enable chat bar",true)
    Row("Dropdown",L("Chat bar style"),y,{text=L("Text"),blocks=L("Color blocks"),labeled=L("Color blocks with labels")},
        ns.GetChatBarStyle,function(v)ns.Toolbars.Settings(key).style=v;refresh()end,{"text","blocks","labeled"})
    Row("Dropdown",L("Button size"),y,{[18]="18",[22]="22",[26]="26",[30]="30"},
        function()return ns.Toolbars.Size(key)end,
        function(v)ns.Toolbars.Settings(key).size=v;refresh()end,{18,22,26,30})
    Toggle("vertical","Vertical layout",false)
    Row("Slider",L("Color block width"),y,24,100,1,
        function()return ns.Toolbars.Settings(key).blockWidth or 48 end,
        function(v)ns.Toolbars.Settings(key).blockWidth=v;refresh()end)
    Row("Slider",L("Button spacing"),y,0,16,1,
        function()local db=ns.Toolbars.Settings(key);return db.spacing or(ns.GetChatBarStyle()=="text"and 2 or 6)end,
        function(v)ns.Toolbars.Settings(key).spacing=v;refresh()end)
    Row("SectionHeader",L("Toolbar buttons"),y)
    for _,data in ipairs(ns.ChatBarButtons)do
        local field=data.key
        local row
        row,h=W:Toggle(parent,L(data.title),y,
            function()local db=ns.Toolbars.Settings(key);return not db.buttons or db.buttons[field]~=false end,
            function(v)local db=ns.Toolbars.Settings(key);db.buttons=db.buttons or {};db.buttons[field]=v;refresh()end)
        y=y-h
        if EUI.BuildInlineCog and not EUI._prebuilding then
            local cogRows={
                    {type="colorpicker",label=L("Color block color"),
                        get=function()return ns.GetChatButtonColor(field,"block")end,
                        set=function(r,g,b)ns.SetChatButtonColor(field,"block",r,g,b)end},
                    {type="colorpicker",label=L("Font color"),
                        get=function()return ns.GetChatButtonColor(field,"text")end,
                        set=function(r,g,b)ns.SetChatButtonColor(field,"text",r,g,b)end},
                    {type="button",label=L("Restore default colors"),action=function()ns.ResetChatButtonColors(field)end},
                }
            if field=="journal"then
                table.insert(cogRows,1,{type="dropdown",label=L("Open journal addon"),
                    values={dungeonsforever="DungeonsForever",needroll="NeedRoll"},order={"dungeonsforever","needroll"},
                    get=ns.GetChatJournalTarget,
                    set=function(v)ns.Toolbars.Settings(key).journalTarget=v;refresh()end})
            end
            EUI.BuildInlineCog(row,{
                title=field=="journal"and L("Dungeon journal settings")or L(data.title).." — "..L("Chat button colors"),minWidth=280,
                anchorTo=row,relPoint="RIGHT",gap=70,chain=false,rows=cogRows,
            })
        end
    end
    Row("Button",L("Reset position"),y,function()ns.Toolbars.Settings(key).position=nil;refresh()end)
    return math.abs(y)+12
end

local registered = EUI.RegisterPlugin(addonName, {
    label = L("Bel Toolbox"),
    position = "bottom",
    modules = {
        {
            key="ProfessionProfit",title=L("Profession Helper"),pages={L("Recipe Profit")},
            description=L("Show estimated profit in the recipe list while preserving native skill-up arrows. Uses installed price providers; no auction scanning is added."),
            buildPage=function(_,parent,yOffset)
                local W=EUI.Widgets;local y=yOffset;local _,h
                _,h=W:SectionHeader(parent,L("Recipe Profit"),y);y=y-h
                _,h=W:Toggle(parent,L("Enable recipe list profit"),y,
                    function()return ns.GetProfessionProfitSettings().enabled~=false end,
                    function(v)ns.GetProfessionProfitSettings().enabled=v;ns.RefreshProfessionProfit()end,
                    L("Shows profit per craft for the selected sale method. Missing prices show a dash. When CraftProfit row tags are enabled, its tags take priority to avoid duplicates."));y=y-h
                _,h=W:Dropdown(parent,L("Sale method"),y,{auction=L("Auction House"),vendor=L("Sell to vendor")},
                    function()return ns.GetProfessionProfitSettings().saleMode or "auction"end,
                    function(v)ns.GetProfessionProfitSettings().saleMode=v;ns.RefreshProfessionProfit()end,
                    {"auction","vendor"});y=y-h
                local available=ns.GetProfessionPriceSources()
                local choices={auto=L("Automatic")}
                for _,source in ipairs({{"auctionator","Auctionator"},{"tsm","TradeSkillMaster"},{"craftprofit","CraftProfit"}})do
                    choices[source[1]]=source[2].." ("..L(available[source[1]] and "API available" or "Not loaded")..")"
                end
                _,h=W:Dropdown(parent,L("Price source"),y,choices,
                    function()return ns.GetProfessionProfitSettings().source or "auto"end,
                    function(v)ns.GetProfessionProfitSettings().source=v;ns.RefreshProfessionProfit()end,
                    {"auto","auctionator","tsm","craftprofit"});y=y-h
                _,h=W:Slider(parent,L("Auction cut (%)"),y,0,30,1,
                    function()return ns.GetProfessionProfitSettings().ahCut or 5 end,
                    function(v)ns.GetProfessionProfitSettings().ahCut=v;ns.RefreshProfessionProfit()end);y=y-h
                _,h=W:Toggle(parent,L("Recipe names by skill-up difficulty"),y,
                    function()return ns.GetProfessionProfitSettings().difficulty~=false end,
                    function(v)ns.GetProfessionProfitSettings().difficulty=v;ns.RefreshProfessionProfit()end,
                    L("Color learned recipe names orange, yellow, green or gray. Native skill-up arrows remain unchanged."));y=y-h
                _,h=W:Toggle(parent,L("Profession cooldown reminders"),y,
                    function()return ns.GetSettings().craftingCooldownAlerts==true end,
                    ns.SetProfessionCooldownAlerts,
                    L("Show ready and remaining profession cooldowns in chat at login, and notify once when each cooldown finishes online."));y=y-h
                return math.abs(y)+12
            end,
        },
        {
            key="RaidToolsExtension",title=L("EUI Raid Tools Extension"),pages={L("EUI Raid Tools Extension")},
            description=L("Customize the compact EUI raid tools background and attach a reset-instances button. Applies only to Compact Band mode."),
            buildPage=function(_,parent,yOffset)
                local W=EUI.Widgets;local y=yOffset;local _,h
                _,h=W:SectionHeader(parent,L("Compact Band"),y);y=y-h
                _,h=W:Toggle(parent,L("Custom compact background"),y,
                    function()return ns.GetRaidExtensionSettings().customBackground~=false end,
                    function(v)ns.GetRaidExtensionSettings().customBackground=v;ns.RefreshRaidToolsExtension()end);y=y-h
                _,h=W:ColorPicker(parent,L("Background color and opacity"),y,ns.GetRaidCompactColor,
                    function(r,g,b,a)ns.GetRaidExtensionSettings().color={r,g,b,a};ns.RefreshRaidToolsExtension()end,true);y=y-h
                _,h=W:Toggle(parent,L("Custom marker opacity"),y,
                    function()return ns.GetRaidExtensionSettings().customMarkerOpacity~=false end,
                    function(v)ns.GetRaidExtensionSettings().customMarkerOpacity=v;ns.RefreshRaidToolsExtension()end);y=y-h
                for _,state in ipairs({{false,"Marker opacity without a target"},{true,"Marker opacity with a target"}})do
                    local hasTarget=state[1]
                    _,h=W:Slider(parent,L(state[2]),y,0,100,1,
                        function()return math.floor(ns.GetRaidMarkerOpacity(hasTarget)*100+.5)end,
                        function(v)
                            ns.GetRaidExtensionSettings()[hasTarget and "markerAlphaTarget"or "markerAlphaNoTarget"]=v/100
                            ns.RefreshRaidToolsExtension()
                        end,L("0% is invisible; 100% is fully visible. Applies to the eight compact marker icons."));y=y-h
                end
                _,h=W:Toggle(parent,L("Show reset-instances button"),y,
                    function()return ns.GetRaidExtensionSettings().resetButton~=false end,
                    function(v)ns.GetRaidExtensionSettings().resetButton=v;ns.RefreshRaidToolsExtension()end);y=y-h
                _,h=W:Button(parent,L("Restore default background"),y,function()
                    ns.GetRaidExtensionSettings().color=nil;ns.RefreshRaidToolsExtension()
                end);y=y-h
                return math.abs(y)+12
            end,
        },

        {
            key="QuickFocus",title=L("Quick Focus"),pages={L("Quick Focus")},
            description=L("Set focus with a shortcut and optionally apply a control marker. Mouseover takes priority over your target."),
            buildPage=function(_,parent,yOffset)
                local W=EUI.Widgets;local y=yOffset;local _,h
                local function Toggle(key,text,default)
                    _,h=W:Toggle(parent,L(text),y,
                        function()local v=ns.GetFocusSettings()[key];if v==nil then return default end;return v end,
                        function(v)ns.GetFocusSettings()[key]=v;ns.RefreshQuickFocus()end);y=y-h
                end
                _,h=W:SectionHeader(parent,L("Quick Focus"),y);y=y-h
                Toggle("enabled","Enable quick focus",true)
                _,h=W:Dropdown(parent,L("Focus shortcut"),y,
                    {['SHIFT-BUTTON1']=L("Shift + left click"),['CTRL-BUTTON1']=L("Ctrl + left click"),['ALT-BUTTON1']=L("Alt + left click"),['ALT-F']="Alt + F",['SHIFT-F']="Shift + F"},
                    function()return ns.GetFocusSettings().binding or "SHIFT-BUTTON1"end,
                    function(v)ns.GetFocusSettings().binding=v;ns.RefreshQuickFocus()end,
                    {"SHIFT-BUTTON1","CTRL-BUTTON1","ALT-BUTTON1","ALT-F","SHIFT-F"});y=y-h
                Toggle("markEnabled","Mark the focus target",true)
                local markers={};for i,key in ipairs({"Star","Circle","Diamond","Triangle","Moon","Square","Cross","Skull"})do markers[i]=L(key)end
                _,h=W:Dropdown(parent,L("Control marker"),y,markers,
                    function()return ns.GetFocusSettings().marker or 3 end,
                    function(v)ns.GetFocusSettings().marker=v;ns.RefreshQuickFocus()end,{1,2,3,4,5,6,7,8});y=y-h
                Toggle("overwrite","Replace existing target markers",false)
                return math.abs(y)+12
            end,
        },
        {
            key="Enhancements",title=L("Interface Enhancements"),pages={L("Interface Enhancements")},
            description=L("Map and window movement and known recipe colors."),
            buildPage=function(_,parent,yOffset)
                local W=EUI.Widgets;local y=yOffset;local _,h
                local function Header(key)_,h=W:SectionHeader(parent,L(key),y);y=y-h end
                local function Toggle(text,get,set,tip)
                    _,h=W:Toggle(parent,L(text),y,get,set,tip and L(tip));y=y-h
                    return _
                end
                Header("Map and Blizzard windows")
                Toggle("Enable map and window movement",ns.IsWindowMovementEnabled,ns.SetWindowMovement,
                    "Uses EUI Shifter. Shift-drag to move; Shift-mousewheel to scale and save. Ctrl makes temporary adjustments. Drag the map title bar in windowed mode.")
                Toggle("Map corner resize handle",function()return ns.GetEnhancements().mapCornerResize~=false end,
                    function(v)ns.GetEnhancements().mapCornerResize=v;ns.RefreshMapResize()end,
                    "Drag the bottom-right corner to resize. Windowed mode only. The size is saved with EUI window settings.")
                if EUI._InitShifterLootWindows then
                    Toggle("Move loot roll windows in EUI Unlock Mode",
                        function()return EllesmereUIDB and EllesmereUIDB.shifterLootUnlock and not EllesmereUIDB.shifterLootHideOverlays end,
                        ns.SetLootRollMovement,
                        "Drag Group Loot in EUI Unlock Mode. This also shows EUI's Alert Toast mover.")
                end
                Toggle("Show loot roll choice counts",function()return ns.GetEnhancements().lootRollCounts==true end,
                    function(v)ns.GetEnhancements().lootRollCounts=v;ns.RefreshLootRollCounts()end,
                    "Show Need, Greed, and Pass counts on the original loot roll buttons.")
                local transportRow=Toggle("Ship and zeppelin timers",function()return ns.GetTransportSettings().enabled==true end,
                    function(v)ns.GetTransportSettings().enabled=v;ns.RefreshTransportTimers()end,
                    "Show arrival or departure countdowns on the selected map icons. Stand still aboard a moving boat or airship to calibrate.")
                if EUI.BuildInlineCog and not EUI._prebuilding then
                    EUI.BuildInlineCog(transportRow,{
                        title=L("Ship and zeppelin timer settings"),minWidth=300,
                        anchorTo=transportRow,relPoint="RIGHT",gap=70,chain=false,
                        rows={
                            {type="toggle",label=L("EUI icon countdowns"),
                                get=function()return ns.GetTransportSettings().eui~=false end,
                                set=function(v)ns.GetTransportSettings().eui=v;ns.RefreshTransportTimers()end},
                            {type="toggle",label=L("OpenMap icon countdowns"),
                                get=function()return ns.GetTransportSettings().openmap~=false end,
                                set=function(v)ns.GetTransportSettings().openmap=v;ns.RefreshTransportTimers()end},
                        },
                    })
                end
                Header("Trading")
                local receiptRow=Toggle("Trade receipt whispers",function()return ns.GetEnhancements().tradeReceipt==true end,
                    function(v)ns.GetEnhancements().tradeReceipt=v;ns.RefreshTradeReceipt()end,
                    "Whisper items and gold after a confirmed successful trade. Disabled by default.")
                if EUI.BuildInlineCog and not EUI._prebuilding then
                    EUI.BuildInlineCog(receiptRow,{
                        title=L("Trade receipt settings"),minWidth=280,
                        anchorTo=receiptRow,relPoint="RIGHT",gap=70,chain=false,
                        rows={{type="toggle",label=L("Include received items and gold"),
                            get=function()return ns.GetEnhancements().tradeReceiptReceived~=false end,
                            set=function(v)ns.GetEnhancements().tradeReceiptReceived=v end}},
                    })
                end
                Header("Minimap")
                Toggle("Collect the ItemRack minimap button",function()return ns.GetEnhancements().collectItemRack==true end,
                    function(v)ns.GetEnhancements().collectItemRack=v;ns.RefreshItemRackButton()end,
                    "Let EUI group the ItemRack Forever button. Keep the minimap button enabled in ItemRack's settings.")
                Header("Chat filtering")
                local filterRow=Toggle("Filter public chat ads",function()return ns.GetChatFilter().enabled==true end,
                    function(v)ns.GetChatFilter().enabled=v;ns.RefreshChatFilter()end,
                    "Filter spam and Chinese service ads in chat and speech bubbles. No keywords required. Your own messages are exempt.")
                if EUI.BuildInlineCog and not EUI._prebuilding then
                    local function FilterOption(key,label,default)
                        return {type="toggle",label=L(label),
                            get=function()local v=ns.GetChatFilter()[key];if v==nil then return default end;return v end,
                            set=function(v)ns.GetChatFilter()[key]=v;ns.RefreshChatFilter()end}
                    end
                    EUI.BuildInlineCog(filterRow,{
                        title=L("Chat filtering"),minWidth=420,
                        anchorTo=filterRow,relPoint="RIGHT",gap=70,chain=false,
                        rows={
                            FilterOption("channel","Public channels (General, Trade, etc.)",true),
                            FilterOption("say","Say (/say)",true),
                            FilterOption("yell","Yell (/yell)",true),
                            FilterOption("bubbles","Hide matching speech bubbles",true),
                            FilterOption("enchant","Enchanting ads and price lists",true),
                            FilterOption("mage","Mage food, water and portal ads",true),
                            FilterOption("burst","Hide similar messages from the third in 15s",true),
                            FilterOption("repeatLong","Hide repeated long messages for 60s",false),
                            {type="input",label=L("Block words (comma-separated)"),inputWidth=185,inputJustify="LEFT",commitOnBlur=true,
                                get=function()return ns.GetChatFilter().words or "" end,
                                set=function(v)ns.GetChatFilter().words=v;ns.RefreshChatFilter()end},
                        },
                    })
                end
                Header("Chat Copy Window")
                Toggle("Enable chat copy enhancements",ns.IsChatCopyEnabled,
                    function(v)local db=ns.GetSettings();db.chatCopy=db.chatCopy or {};db.chatCopy.enabled=v;ns.RefreshChatCopy()end,
                    "Disable to restore EUI's original copy window, text and layout.")
                Toggle("Move and resize chat copy window",function()local db=ns.GetSettings().chatCopy;return not db or db.resizable~=false end,
                    function(v)local db=ns.GetSettings();db.chatCopy=db.chatCopy or {};db.chatCopy.resizable=v;ns.RefreshChatCopy()end,
                    "Drag the title to move or the bottom-right corner to resize. Position and size are remembered.")
                Toggle("Search copied chat",function()local db=ns.GetSettings().chatCopy;return not db or db.searchable~=false end,
                    function(v)local db=ns.GetSettings();db.chatCopy=db.chatCopy or {};db.chatCopy.searchable=v;ns.RefreshChatCopy()end)
                Toggle("Channel colors in copied chat",function()local db=ns.GetSettings().chatCopy;return not db or db.channelColors~=false end,
                    function(v)local db=ns.GetSettings();db.chatCopy=db.chatCopy or {};db.chatCopy.channelColors=v;ns.RefreshChatCopy()end,
                    "Preserve each message's original channel color and inline link colors in EUI's chat copy window.")
                Toggle("Class-colored names in copied chat",function()local db=ns.GetSettings().chatCopy;return not db or db.classNames~=false end,
                    function(v)local db=ns.GetSettings();db.chatCopy=db.chatCopy or {};db.chatCopy.classNames=v;ns.RefreshChatCopy()end,
                    "Preserve EUI's player colors first, then fill missing name colors from other messages and known class information.")
                Header("Data Bars")
                local microRow=Toggle("Bel Toolbox icons",function()return ns.GetEnhancements().belMicroMenuIcons~=false end,
                    function(v)ns.GetEnhancements().belMicroMenuIcons=v;ns.RefreshMicroMenuIcons()end,
                    "Use original Bel Toolbox icons for custom data-bar micro menus. Blizzard icon style is preserved.")
                if EUI.BuildInlineCog and not EUI._prebuilding then
                    EUI.BuildInlineCog(microRow,{
                        title=L("Bel Toolbox icon settings"),minWidth=280,
                        anchorTo=microRow,relPoint="RIGHT",gap=70,chain=false,
                        rows={{type="toggle",label=L("Color icons by class"),
                            get=function()return ns.GetEnhancements().belMicroMenuClassColor==true end,
                            set=function(v)ns.GetEnhancements().belMicroMenuClassColor=v;ns.RefreshMicroMenuIcons()end}},
                    })
                end
                Header("Spell learning")
                Toggle("Newly learned spells",function()return ns.GetEnhancements().newSpells==true end,
                    function(v)ns.GetEnhancements().newSpells=v;ns.RefreshNewSpells()end,
                    "Show newly learned active spells and ranks in a draggable panel.")
                Header("Player Frame")
                Toggle("Animated resting indicator",function()return ns.GetEnhancements().animatedRestIndicator~=false end,
                    function(v)ns.GetEnhancements().animatedRestIndicator=v;ns.RefreshRestIndicator()end,
                    "Replace the player-frame ZZZ text with the clock's animated resting icon. Visibility and position follow EUI's Rested Indicator settings.")
                Header("Resource Bars")
                Toggle("Resource health bar heal prediction",function()return ns.GetEnhancements().resourceHealPrediction==true end,
                    function(v)ns.GetEnhancements().resourceHealPrediction=v;ns.RefreshResourceHealPrediction()end,
                    "Show incoming heals after current health on EUI's resource health bar. Requires the EUI Resource Bars module and its health bar. Excess healing is clipped at maximum health.")
                Header("Known Recipes")
                Toggle("Color learned recipes",function()return ns.GetEnhancements().knownRecipes~=false end,
                    function(v)ns.GetEnhancements().knownRecipes=v;ns.RefreshKnownRecipes()end,
                    "Learned recipes have a green tint and check mark in supported item slots. Unknown recipes keep their normal appearance.")
                Header("Item Highlights")
                local sparkleRow=Toggle("Quest item sparkles",function()return ns.GetEnhancements().lootSparkles~=false end,
                    function(v)ns.GetEnhancements().lootSparkles=v;ns.RefreshLootSparkles()end,
                    "Enable native quest-object sparkles by disabling normal and raid outlines. Disabling restores saved settings. Fully exit and relaunch the game to clear existing sparkles; /reload is not enough. Changes apply after combat.")
                -- EUI's search prebuild uses placeholder rows without font metrics.
                if EUI._prebuilding then return math.abs(y)+12 end
                local sparkleHint=EUI.MakeFont(sparkleRow,12,nil,1,.78,.35,1)
                sparkleHint:SetPoint("TOPLEFT",sparkleRow,"BOTTOMLEFT",20,-8)
                sparkleHint:SetPoint("TOPRIGHT",sparkleRow,"BOTTOMRIGHT",-20,-8)
                sparkleHint:SetJustifyH("LEFT")
                sparkleHint:SetWordWrap(true)
                sparkleHint:SetText(L("After disabling, fully exit and relaunch the game to clear existing sparkles. /reload is not enough."))
                y=y-math.max(32,sparkleHint:GetStringHeight())-16
                return math.abs(y)+12
            end,
        },

        {
            key="ChatBar",title=L("Chat Bar"),pages={L("Chat Bar")},
            description=L("Quick chat channels and useful shortcuts."),
            buildPage=function(_,parent,y)return BuildToolbarPage(parent,y,"chatBar","Chat Bar",ns.RefreshChatBar)end,
        },
        {
            key = "InventoryMail",
            title = L("Bags and Mail"),
            description = L("Bag shortcuts and mail recipient contacts."),
            pages = { L("Bags and Mail") },
            buildPage = function(pageName, parent, yOffset)
                local W=EUI.Widgets
                local y=yOffset
                local _,h
                _,h=W:SectionHeader(parent,L("Bag Shortcuts"),y);y=y-h
                _,h=W:Toggle(parent,L("Auto weapon buff"),y,
                    function()return ns.GetBagActionSettings().weaponBuff==true end,
                    function(v)ns.GetBagActionSettings().weaponBuff=v;ns.RefreshBagActions()end,
                    L("Right-click a supported stone, oil, poison or lure to apply it to a compatible equipped weapon. Off by default. Merchant, bank, mail, trade and auction clicks are preserved."));y=y-h
                _,h=W:Toggle(parent,L("Comprehend scrolls"),y,
                    function()return ns.GetBagActionSettings().comprehendScrolls~=false end,
                    function(v)ns.GetBagActionSettings().comprehendScrolls=v;ns.RefreshBagActions()end,
                    L("Mages who know Comprehend Scroll can right-click a comprehension scroll to cast on it. Out of combat only; no modifier keys."));y=y-h
                _,h=W:SectionHeader(parent,L("Mail Contacts"),y);y=y-h
                _,h=W:Toggle(parent,L("Show contacts button at the mailbox"),y,
                    function()return ns.GetSettings().mailContactsEnabled~=false end,
                    function(value)ns.GetSettings().mailContactsEnabled=value;ns.RefreshMailContacts()end);y=y-h
                return math.abs(y)+12
            end,
        },
        {
            key="Consumables",title=L("Consumables"),pages={L("Consumables")},
            description=L("Quick-use consumables with per-character choices and EUI quick keybindings."),
            buildPage=function(_,parent,yOffset)
                local W=EUI.Widgets;local y=yOffset;local _,h
                _,h=W:SectionHeader(parent,L("Consumables"),y);y=y-h
                _,h=W:Toggle(parent,L("Enable consumables bar"),y,
                    function()return ns.Consumables.Settings().enabled==true end,
                    function(v)ns.Consumables.Settings().enabled=v;ns.RefreshConsumables()end,
                    L("Hover to expand. Left-click an item to use it; right-click to set the default."));y=y-h
                _,h=W:Toggle(parent,L("Hide empty categories"),y,
                    function()return ns.Consumables.Settings().hideEmpty==true end,
                    function(v)ns.Consumables.Settings().hideEmpty=v;ns.RefreshConsumables()end,
                    L("Hide categories with no eligible items. Empty slots remain visible in Quick Keybind Mode (/kb)."));y=y-h
                _,h=W:Slider(parent,L("Buttons per row"),y,1,#ns.ConsumableCategories,1,
                    function()return ns.Consumables.Settings().perLine or 7 end,
                    function(v)ns.Consumables.Settings().perLine=v;ns.RefreshConsumables()end,
                    L("The bar wraps into a new row after this many buttons."));y=y-h
                _,h=W:Slider(parent,L("Button size"),y,18,64,1,
                    function()return ns.Toolbars.Size("consumables")end,
                    function(v)ns.Consumables.Settings().size=v;ns.RefreshConsumables()end);y=y-h
                _,h=W:Slider(parent,L("Button spacing"),y,0,16,1,
                    function()return ns.Consumables.Settings().spacing or 2 end,
                    function(v)ns.Consumables.Settings().spacing=v;ns.RefreshConsumables()end);y=y-h
                _,h=W:Dropdown(parent,L("Bar growth direction"),y,
                    {CENTER=L("Grow centered"),LEFT=L("Grow left"),RIGHT=L("Grow right")},
                    function()return ns.Toolbars.Growth(ns.Consumables.Settings())end,ns.Consumables.SetGrowth,
                    {"CENTER","LEFT","RIGHT"});y=y-h
                local orderRow
                orderRow,h=W:DualRow(parent,y,{type="label",text=L("Categories and order")},nil);y=y-h
                if EUI.BuildReorderCBDropdown then
                    local items={}
                    for _,category in ipairs(ns.Consumables.Ordered())do items[#items+1]={key=category.key,label=L(category.label)}end
                    local dropdown,refresh=EUI.BuildReorderCBDropdown(orderRow,240,orderRow:GetFrameLevel()+2,items,
                        function(key)local db=ns.Consumables.Settings();return not db.categories or db.categories[key]~=false end,
                        function(key,value)
                            local db=ns.Consumables.Settings();db.categories=db.categories or {};db.categories[key]=value
                            ns.RefreshConsumables()
                        end,{
                            grip=true,hint=L("Drag to reorder categories"),canReorder=function()return not InCombatLockdown()end,
                            setOrder=function(keys)
                                local order={};for i,key in ipairs(keys)do order[i]=key end
                                ns.Consumables.Settings().order=order;ns.RefreshConsumables()
                            end,
                            openOrder=function()local keys={};for _,category in ipairs(ns.Consumables.Ordered())do keys[#keys+1]=category.key end;return keys end,
                            summaryLabel=function()return L("Drag to reorder categories")end,
                        })
                    dropdown:SetPoint("RIGHT",orderRow,"RIGHT",-20,0)
                    if refresh and EUI.RegisterWidgetRefresh then EUI.RegisterWidgetRefresh(refresh)end
                end
                _,h=W:SectionHeader(parent,L("Quick Keybind Mode (/kb)"),y,
                    L("Open EUI's quick keybinding mode, hover a consumable button and press a key. Save or cancel in that window. Move the bar with EUI Unlock Mode."));y=y-h
                _,h=W:Button(parent,L("Reset position"),y,
                    function()ns.Consumables.Settings().position=nil;ns.RefreshConsumables()end);y=y-h
                return math.abs(y)+12
            end,
        },
        {
            key = "MageBar",
            title = L("Mage Bar"),
            description = L("Teleports, portals, mana gems, water and food. Hover to expand; click to cast the last selected spell."),
            pages = { L("Mage Bar") },
            buildPage = function(pageName, parent, yOffset)
                local W = EUI.Widgets
                local y = yOffset
                local _, h
                _, h = W:SectionHeader(parent, L("Mage Bar"), y); y=y-h
                local function Toggle(key, label, default)
                    _, h = W:Toggle(parent, L(label), y,
                        function() local v=ns.GetMageSettings()[key]; if v==nil then return default end; return v end,
                        function(value) ns.GetMageSettings()[key]=value; ns.RefreshMageBar() end)
                    y=y-h
                end
                Toggle("enabled", "Enable mage travel bar", true)
                _,h=W:Toggle(parent,L("Mage trade helper"),y,
                    function()return ns.GetMageSettings().tradeHelper==true end,
                    function(v)ns.GetMageSettings().tradeHelper=v;ns.RefreshMageTrade()end,
                    L("One-click food and water trading with bag counts. Conjure and select ranks on the Mage Bar."));y=y-h
                _,h=W:Slider(parent,L("Button size"),y,18,64,1,ns.GetMageSize,
                    function(value)ns.GetMageSettings().size=value;ns.RefreshMageBar()end);y=y-h
                _,h=W:Slider(parent,L("Button spacing"),y,0,16,1,ns.GetMageSpacing,
                    function(value)ns.GetMageSettings().spacing=value;ns.RefreshMageBar()end);y=y-h
                _,h=W:Slider(parent,L("Buttons per row"),y,1,#ns.MageCategories,1,
                    function()return ns.GetMageSettings().perRow or #ns.MageCategories end,
                    function(value)ns.GetMageSettings().perRow=value;ns.RefreshMageBar()end);y=y-h
                _,h=W:Dropdown(parent,L("Bar growth direction"),y,
                    {CENTER=L("Grow centered"),LEFT=L("Grow left"),RIGHT=L("Grow right")},
                    function()return ns.Toolbars.Growth(ns.GetMageSettings())end,ns.SetMageGrowth,
                    {"CENTER","LEFT","RIGHT"});y=y-h
                _, h = W:Dropdown(parent, L("Expansion direction"), y,
                    { AUTO=L("Automatic"), UP=L("Up"), DOWN=L("Down"), LEFT=L("Left"), RIGHT=L("Right") },
                    ns.GetMageDirection,
                    function(value) ns.GetMageSettings().direction=value; ns.RefreshMageBar() end,
                    { "AUTO", "UP", "DOWN", "LEFT", "RIGHT" })
                y=y-h
                local orderRow
                orderRow,h=W:DualRow(parent,y,{type="label",text=L("Categories and order")},nil);y=y-h
                if EUI.BuildReorderCBDropdown then
                    local items={}
                    for _,data in ipairs(ns.GetMageOrder())do items[#items+1]={key=data.key,label=L(data.label)}end
                    local dropdown,refresh=EUI.BuildReorderCBDropdown(orderRow,240,orderRow:GetFrameLevel()+2,items,
                        function(key)local db=ns.GetMageSettings();return not db.categories or db.categories[key]~=false end,
                        function(key,value)
                            local db=ns.GetMageSettings();db.categories=db.categories or {};db.categories[key]=value;ns.RefreshMageBar()
                        end,{
                            grip=true,hint=L("Drag to reorder categories"),canReorder=function()return not InCombatLockdown()end,
                            setOrder=ns.SetMageOrder,
                            openOrder=function()local keys={};for _,data in ipairs(ns.GetMageOrder())do keys[#keys+1]=data.key end;return keys end,
                            summaryLabel=function()return L("Drag to reorder categories")end,
                        })
                    dropdown:SetPoint("RIGHT",orderRow,"RIGHT",-20,0)
                    if refresh and EUI.RegisterWidgetRefresh then EUI.RegisterWidgetRefresh(refresh)end
                end
                return math.abs(y)+12
            end,
        },
        {
            key = "Merchant",
            title = L("Merchant Assistant"),
            description = L("Buy individual items through EUI Bulk Buy."),
            pages = { L("Bulk Purchase") },
            buildPage = function(pageName, parent, yOffset)
                local W = EUI.Widgets
                local y = yOffset
                local _, h
                _, h = W:SectionHeader(parent, L("Bulk Purchase"), y); y = y - h
                _, h = W:Toggle(parent, L("Enhance EUI Bulk Buy"), y,
                    function() return ns.GetMerchantSettings().enabled ~= false end,
                    function(value)
                        ns.GetMerchantSettings().enabled = value
                        ns.RefreshMerchantAssistant()
                    end,
                    L("Enables EUI Bulk Buy. Shift-left-click a vendor item to buy ordinary gold items by the piece. Currency-cost and unique items keep EUI's behavior.")); y = y - h
                return math.abs(y) + 12
            end,
        },
        {
            key = "Tooltips",
            title = title,
            description = L("Show AFK and DND status in player tooltips."),
            pages = { page, L("Tooltip Colors") },
            buildPage = function(pageName, parent, yOffset)
                local W = EUI.Widgets
                local y = yOffset
                local _, h
                if pageName == L("Tooltip Colors") then
                _,h=W:SectionHeader(parent,L("Tooltip Colors"),y);y=y-h
                local function ColorToggle(key,label)
                    _,h=W:Toggle(parent,L(label),y,
                        function()return ns.GetTooltipColorSettings()[key]~=false end,
                        function(value)ns.GetTooltipColorSettings()[key]=value;ns.RefreshTooltipColors()end)
                    y=y-h
                end
                ColorToggle("enabled","Enable tooltip colors")
                ColorToggle("unitBorder","Unit border by class or reaction")
                ColorToggle("itemBorder","Item border by quality")
                ColorToggle("unitName","Unit name by class or reaction")
                ColorToggle("guild","Color guild names")
                ColorToggle("level","Level color by difficulty")
                ColorToggle("class","Color class text")
                ColorToggle("faction","Color faction text")
                    return math.abs(y) + 12
                end

                _, h = W:SectionHeader(parent, page, y)
                y = y - h

                local function Toggle(label, key, tooltip)
                    _, h = W:Toggle(parent, label, y,
                        function() return ns.GetSettings()[key] ~= false end,
                        function(value) ns.GetSettings()[key] = value end,
                        tooltip)
                    y = y - h
                end

                Toggle(L("Show item title icons"), "itemTitleIcons",
                    L("Show an item icon to the left of its tooltip name."))
                Toggle(L("Show equipment item level"), "itemLevel",
                    L("Show item level in equipment tooltips that do not already display it."))
                Toggle(L("Show crate filling costs"), "crateCosts",
                    L("Show the estimated auction cost of each material bundle for Waylaid Crates."))
                Toggle(L("Show recipe material costs"), "recipeCosts",
                    L("Show estimated auction costs for required materials when recipe data is available."))
                Toggle(L("Show disenchant preview"), "disenchantPreview",
                    L("Show possible disenchant materials, estimated chances and auction prices in equipment tooltips."))
                Toggle(L("Show spell title icons"), "spellTitleIcons",
                    L("Show spell and aura icons to the left of their tooltip names."))
                Toggle(L("Enable status tooltips"), "enabled",
                    L("Show status beside the player name in angle brackets."))
                Toggle(L("Show AFK status"), "showAFK",
                    L("Show AFK text in the client language."))
                Toggle(L("Show DND status"), "showDND",
                    L("Show DND text in the client language."))
                return math.abs(y) + 12
            end,
        },
    },
})

if registered then
    SLASH_BELTOOLBOX1 = "/beltoolbox"
    SLASH_BELTOOLBOX2 = "/bel"
    SlashCmdList.BELTOOLBOX = function()
        EUI.OpenPlugin(addonName, "Tooltips", page)
    end
end
