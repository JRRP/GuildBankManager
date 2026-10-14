local ADDON, GBM = ...

local UI, content, tabTitle, tabDesc, status, progressBar, stopButton, auctionButton, profilePanel, restockPanel, previewPanel, activityPanel, onboardingPanel, layoutPanel
local selectedTab = 1
local ruleFilter = ""
local COLORS

local function FormatDuration(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return ("%d seconds"):format(seconds)
end

local function RefreshStatus()
    if not status then return end
    if stopButton then
        if GBM.executing then
            stopButton.gbmBaseColor={0.34,0.055,0.055,1}
            stopButton:SetBackdropColor(unpack(stopButton.gbmBaseColor))
            stopButton:SetBackdropBorderColor(0.72,0.12,0.12,1)
            stopButton:GetHighlightTexture():SetVertexColor(1,0.15,0.15,0.28)
        else
            stopButton.gbmBaseColor=COLORS.button
            stopButton:SetBackdropColor(unpack(COLORS.button))
            stopButton:SetBackdropBorderColor(unpack(COLORS.border))
            stopButton:GetHighlightTexture():SetVertexColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],0.22)
        end
    end
    if GBM.executing then
        if progressBar then progressBar:SetMinMaxValues(0,math.max(1,GBM.executorTotalMoves or 1)); progressBar:SetValue(GBM.executorProcessed or 0); progressBar:Show() end
        local state = GBM.executorPending and "waiting for bank" or "preparing next move"
        local action=(GBM.executorPending and GBM.executorPending.action) or (GBM.queue and GBM.queue[1])
        if action and action.why then state=action.why.." — "..state end
        local elapsed = GetTime() - (GBM.executorStartedAt or GetTime())
        status:SetText(("%s: %d / %d moves complete — %s — %s elapsed"):format(
            GBM.executorLabel or "Sorting",
            GBM.executorProcessed or 0,
            GBM.executorTotalMoves or 0,
            state,
            FormatDuration(elapsed)
        ))
    elseif GBM.lastSortDuration then
        if progressBar then progressBar:Hide() end
        status:SetText(("%s complete: %d moves — %s elapsed"):format(
            GBM.lastSortLabel or "Sorting",
            GBM.lastSortMoves or 0,
            FormatDuration(GBM.lastSortDuration)
        ))
    else
        if progressBar then progressBar:Hide() end
        status:SetText(GBM.bankOpen and "Guild bank open." or "Open the guild bank before scanning or sorting.")
    end
end
local tabButtons = {}
local modeButtons = {}
local modeDropdown, modeMenu, modeDismiss
local MODE_LABELS={public="SORTED",storage="STORAGE",ignore="IGNORED"}
local MODE_TEXT_COLORS={
    public={0.39,0.83,0.44},
    storage={0.95,0.78,0.15},
    ignore={0.84,0.48,0.15},
}

StaticPopupDialogs["GBM_CONFIRM_TAB_MODE"]={
    text="Change this tab mode?",
    button1=YES,
    button2=CANCEL,
    OnShow=function(self,data)
        self.Text:SetFormattedText(
            "Change %s from Sorted to %s?\n\nThis will permanently delete %d configured item rule(s).",
            data.name,MODE_LABELS[data.mode] or string.upper(data.mode),data.count
        )
    end,
    OnAccept=function(self,data)
        GBM:SetTabMode(data.tab,data.mode)
        GBM:RefreshUI()
    end,
    timeout=0,
    whileDead=true,
    hideOnEscape=true,
    preferredIndex=3,
}

StaticPopupDialogs["GBM_CONFIRM_PROFILE_LOAD"]={
    text="Load profile?",
    button1="Load",button2=CANCEL,
    OnShow=function(self,data) self.Text:SetText(data.summary) end,
    OnAccept=function(_,data) local ok,err=GBM:LoadProfile(data.name); GBM:Print(ok and "Profile loaded." or err); if ok then GBM:RefreshUI() end end,
    timeout=0,whileDead=true,hideOnEscape=true,preferredIndex=3,
}

COLORS = {
    bg={0.035,0.04,0.045,0.98}, panel={0.07,0.075,0.085,0.96},
    button={0.10,0.11,0.12,1}, hover={0.14,0.16,0.18,1},
    border={0.20,0.22,0.24,1}, accent={0.15,0.55,0.85,1},
}

local function SetBackdrop(frame,bg,border)
    frame:SetBackdrop({
        bgFile="Interface\\Buttons\\WHITE8x8",
        edgeFile="Interface\\Buttons\\WHITE8x8",
        edgeSize=1,
    })
    frame:SetBackdropColor(unpack(bg))
    frame:SetBackdropBorderColor(unpack(border))
end

local function DarkButton(parent,text)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b.gbmBaseColor=COLORS.button
    SetBackdrop(b,COLORS.button,COLORS.border)
    b:SetNormalFontObject("GameFontHighlightSmall")
    b:SetText(text or "")
    b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
    b:GetHighlightTexture():SetVertexColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],0.22)
    b:SetPushedTextOffset(1,-1)
    b:HookScript("OnMouseDown",function(self) if self:IsEnabled() then self:SetBackdropColor(0.06,0.07,0.08,1) end end)
    b:HookScript("OnMouseUp",function(self) if self:IsEnabled() then self:SetBackdropColor(unpack(self.gbmBaseColor or COLORS.button)) end end)
    return b
end

local function WindowCloseButton(parent,onClick)
    local close=CreateFrame("Button",nil,parent)
    close:SetSize(32,28); close:SetPoint("TOPRIGHT",-4,-2)
    local icon=close:CreateTexture(nil,"OVERLAY")
    icon:SetSize(20,20); icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\AddOns\\GuildBankManager\\Textures\\GBM-Remove")
    icon:SetVertexColor(0.82,0.86,0.89,1)
    close:SetScript("OnEnter",function() icon:SetVertexColor(1,0.22,0.22,1) end)
    close:SetScript("OnLeave",function() icon:SetVertexColor(0.82,0.86,0.89,1) end)
    close:SetScript("OnMouseDown",function() icon:SetVertexColor(1,0.75,0.75,1); icon:ClearAllPoints(); icon:SetPoint("CENTER",1,-1) end)
    close:SetScript("OnMouseUp",function() icon:ClearAllPoints(); icon:SetPoint("CENTER"); icon:SetVertexColor(1,0.22,0.22,1) end)
    close:SetScript("OnClick",onClick)
    return close
end

local function AddChevron(button,direction,color,size)
    local r,g,b=unpack(color or COLORS.accent)
    size=size or 12
    local arrow=button:CreateTexture(nil,"OVERLAY")
    arrow:SetSize(size,size); arrow:SetPoint("CENTER")
    arrow:SetTexture("Interface\\AddOns\\GuildBankManager\\Textures\\GBM-Chevron")
    arrow:SetRotation(direction=="up" and math.pi or 0)
    arrow:SetVertexColor(r,g,b,1)
    button.gbmChevron={arrow}
end

local function PositionArrow(parent,direction)
    local b=DarkButton(parent,"")
    b:SetSize(25,24); b:SetBackdropBorderColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],0.75)
    AddChevron(b,direction,COLORS.accent,14)
    b:HookScript("OnEnter",function(self) if self:IsEnabled() then for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(0.35,0.78,1,1) end end end)
    b:HookScript("OnLeave",function(self) if self:IsEnabled() then for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(unpack(COLORS.accent)) end end end)
    b:HookScript("OnMouseDown",function(self) if self:IsEnabled() then for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(0.85,0.94,1,1) end end end)
    b:HookScript("OnMouseUp",function(self) if self:IsEnabled() then for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(0.35,0.78,1,1) end end end)
    b:SetScript("OnDisable",function(self)
        self:EnableMouse(false)
        self:SetBackdropColor(unpack(self.gbmBaseColor or COLORS.button))
        self:SetAlpha(1); self:SetBackdropBorderColor(0.25,0.27,0.29,1)
        for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(0.38,0.40,0.43,1) end
    end)
    b:SetScript("OnEnable",function(self)
        self:EnableMouse(true)
        self:SetAlpha(1); self:SetBackdropBorderColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],0.75)
        for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(unpack(COLORS.accent)) end
    end)
    return b
end

local function SkinScrollArrow(button,direction)
    if not button then return end
    local function HideTexture(texture) if texture then texture:SetAlpha(0) end end
    HideTexture(button:GetNormalTexture()); HideTexture(button:GetPushedTexture())
    HideTexture(button:GetDisabledTexture()); HideTexture(button:GetHighlightTexture())
    local bg=button:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.07,0.075,0.085,1)
    AddChevron(button,direction,{0.55,0.60,0.65},10)
    button:HookScript("OnEnter",function(self) for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(unpack(COLORS.accent)) end end)
    button:HookScript("OnLeave",function(self) for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(0.55,0.60,0.65,1) end end)
    button:HookScript("OnMouseDown",function(self) for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(0.85,0.94,1,1) end end)
    button:HookScript("OnMouseUp",function(self) for _,arrow in ipairs(self.gbmChevron or {}) do arrow:SetVertexColor(unpack(COLORS.accent)) end end)
end

local function SkinScrollFrame(scroll)
    local bar=scroll and scroll.ScrollBar
    if not bar or bar.gbmSkinned then return end
    bar.gbmSkinned=true
    local upButton=bar.ScrollUpButton or scroll.ScrollUpButton
    local downButton=bar.ScrollDownButton or scroll.ScrollDownButton
    local track=CreateFrame("Frame",nil,bar,"BackdropTemplate")
    track:SetWidth(12); track:SetPoint("TOP",upButton,"BOTTOM",0,-1); track:SetPoint("BOTTOM",downButton,"TOP",0,1); track:SetFrameLevel(math.max(0,bar:GetFrameLevel()-1))
    SetBackdrop(track,{0.035,0.04,0.045,1},{0.13,0.15,0.17,1})
    local thumb=bar:GetThumbTexture()
    if thumb then thumb:SetTexture("Interface\\Buttons\\WHITE8x8"); thumb:SetVertexColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],0.85); thumb:SetWidth(8) end
    SkinScrollArrow(upButton,"up")
    SkinScrollArrow(downButton,"down")
end

local function WipeChildren(frame)
    local children = {frame:GetChildren()}
    for _, c in ipairs(children) do
        c:Hide()
        c:SetParent(nil)
    end
    local regions = {frame:GetRegions()}
    for _, r in ipairs(regions) do r:Hide() end
end

local function CursorItem()
    local typ, id, link = GetCursorInfo()
    if typ == "item" then return id, link end
end

local function ActualTabName(tab)
    local name = GetGuildBankTabInfo(tab)
    if name and name ~= "" then
        if GBM.db and GBM.db.tabs and GBM.db.tabs[tab] then
            GBM.db.tabs[tab].name = name
        end
        return name
    end
    local cfg = GBM.db and GBM.db.tabs and GBM.db.tabs[tab]
    return (cfg and cfg.name) or ("Tab " .. tab)
end

local function ShortName(name, maxChars)
    name = tostring(name or "")
    if #name <= maxChars then return name end
    return name:sub(1, math.max(1, maxChars - 1)) .. "…"
end

local function FitButtonText(button,text,maxWidth)
    button:SetText(text)
    local fs=button:GetFontString()
    if not fs then return end
    local font,_,flags=fs:GetFont()
    local size=12
    fs:SetFont(font,size,flags)
    while fs:GetStringWidth()>maxWidth and size>8 do
        size=size-1
        fs:SetFont(font,size,flags)
    end
end

local function CreatePanel(parent, x, y, w, h)
    local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    p:SetPoint("TOPLEFT", x, y)
    p:SetSize(w, h)
    SetBackdrop(p,COLORS.panel,COLORS.border)
    return p
end

local function MakeNumberBox(parent, x, value, onSave, allowDecimal, yOffset)
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetSize(40,22); e:SetPoint("LEFT",x,yOffset or 6); e:SetAutoFocus(false); e:SetNumeric(not allowDecimal); e:SetText(tostring(value))
    SetBackdrop(e,{0.025,0.03,0.035,1},COLORS.border)
    e:SetFontObject("ChatFontNormal"); e:SetTextInsets(0,0,0,0); e:SetJustifyH("CENTER"); e:SetTextColor(0.9,0.9,0.9)
    local saving = false
    local function Save()
        if saving then return end
        saving = true
        local n = tonumber(e:GetText())
        if n then onSave(n) end
        e:ClearFocus()
        saving = false
        GBM:RefreshUI()
    end
    e:SetScript("OnEnterPressed",Save)
    e:SetScript("OnEditFocusLost",function() if not saving then Save() end end)
    local function Step(direction)
        local current=tonumber(e:GetText()) or tonumber(value) or 0
        e:SetText(tostring(current+direction*(allowDecimal and 0.5 or 1)))
        Save() -- The rule's onSave applies its minimum and integer constraints.
    end
    local arrows={}
    for _,direction in ipairs({"up","down"}) do
        local arrow=DarkButton(e,"")
        arrow:SetSize(16,13)
        if direction=="up" then
            arrow:SetPoint("TOPLEFT",e,"TOPRIGHT",0,0)
        else
            arrow:SetPoint("BOTTOMLEFT",e,"BOTTOMRIGHT",0,0)
        end
        AddChevron(arrow,direction,COLORS.accent,9)
        -- Save on press so a focus-loss refresh cannot consume the click.
        arrow:HookScript("OnMouseDown",function(_,button) if button=="LeftButton" then Step(direction=="up" and 1 or -1) end end)
        arrow:Hide()
        arrows[#arrows+1]=arrow
    end
    e:SetScript("OnUpdate",function()
        local hovered=e:IsMouseOver() or arrows[1]:IsMouseOver() or arrows[2]:IsMouseOver()
        for _,arrow in ipairs(arrows) do arrow:SetShown(hovered) end
    end)
    return e
end

local function CountStock(itemID,mode,tabOnly)
    local total=0
    for tab,td in pairs(GBM.bank.tabs or {}) do
        if (not tabOnly or tab==tabOnly) and (not mode or td.mode==mode) then
            for _,slot in pairs(td.slots or {}) do
                if slot.itemID==itemID then total=total+(slot.count or 0) end
            end
        end
    end
    return total
end

local function RuleRow(parent, rule, index, y)
    local r = CreateFrame("Frame", nil, parent,"BackdropTemplate")
    r:SetSize(748,58); r:SetPoint("TOPLEFT",0,y)
    SetBackdrop(r,{0.055,0.06,0.07,0.85},{0.13,0.14,0.16,1})

    local icon = r:CreateTexture(nil,"ARTWORK")
    icon:SetSize(30,30); icon:SetPoint("LEFT",8,0); icon:SetTexture(rule.icon or C_Item.GetItemIconByID(rule.itemID))
    local quality=r:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    quality:SetPoint("TOPLEFT",icon,"TOPLEFT",-5,5); quality:SetText(GBM:GetCraftedQualityMarkup(rule.itemID,rule.link,21) or "")
    local iconHit=CreateFrame("Button",nil,r); iconHit:SetAllPoints(icon)
    iconHit:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:"..rule.itemID); GameTooltip:Show() end)
    iconHit:SetScript("OnLeave",function() GameTooltip:Hide() end)

    local n = r:CreateFontString(nil,"OVERLAY","GameFontNormal")
    local displayLink=rule.link and rule.link:gsub("|A:[^|]+|a","")
    n:SetPoint("TOPLEFT",48,-9); n:SetWidth(246); n:SetHeight(18); n:SetWordWrap(false); n:SetJustifyH("LEFT"); n:SetText(displayLink or rule.name or ("Item "..rule.itemID))

    local stack=MakeNumberBox(r,310,rule.stackSize,function(v) rule.stackSize=math.max(1,math.floor(v)) end,false,0)
    local slots=MakeNumberBox(r,398,rule.slots,function(v) rule.slots=math.max(0,math.floor(v)) end,false,0)
    local backup=MakeNumberBox(r,486,rule.reserveMultiplier or GBM.db.options.backupMultiplier or 2,function(v) rule.reserveMultiplier=math.max(0,v) end,true,0)
    stack:SetSize(64,26); slots:SetSize(64,26); backup:SetSize(64,26)

    local target=(rule.stackSize or 1)*(rule.slots or 0)
    local current=CountStock(rule.itemID,"public",selectedTab)
    local stored=CountStock(rule.itemID,"storage")
    local mult=rule.reserveMultiplier or GBM.db.options.backupMultiplier or 2
    local buy=math.max(0,target+math.ceil(target*mult)-current-stored)
    local reserveTarget=math.ceil(target*mult)
    local sortedStat=r:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    sortedStat:SetPoint("BOTTOMLEFT",48,9); sortedStat:SetWidth(246); sortedStat:SetJustifyH("LEFT"); sortedStat:SetWordWrap(false)
    sortedStat:SetText(("%d/%d sorted  |  %d/%d reserve"):format(current,target,stored,reserveTarget))
    local buyStat=r:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    buyStat:SetPoint("LEFT",566,0); buyStat:SetWidth(52); buyStat:SetJustifyH("CENTER"); buyStat:SetText(tostring(buy))

    local rem = DarkButton(r,"")
    rem:SetSize(25,24); rem:SetPoint("RIGHT",-12,0)
    rem.gbmBaseColor={0.34,0.055,0.055,1}
    rem:SetBackdropColor(unpack(rem.gbmBaseColor))
    rem:SetBackdropBorderColor(0.72,0.12,0.12,1)
    rem:GetHighlightTexture():SetVertexColor(1,0.15,0.15,0.28)
    local removeIcon=rem:CreateTexture(nil,"OVERLAY")
    removeIcon:SetSize(20,20); removeIcon:SetPoint("CENTER")
    removeIcon:SetTexture("Interface\\AddOns\\GuildBankManager\\Textures\\GBM-Remove")
    removeIcon:SetVertexColor(0.95,0.28,0.28,1)
    rem:SetScript("OnClick",function() GBM:RemoveRule(selectedTab,index); GBM:RefreshUI() end)
    rem:SetScript("OnEnter",function(self) removeIcon:SetVertexColor(1,0.48,0.48,1); GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:AddLine("Remove item rule",1,0.25,0.25); GameTooltip:Show() end)
    rem:SetScript("OnLeave",function() removeIcon:SetVertexColor(0.95,0.28,0.28,1); GameTooltip:Hide() end)
    rem:HookScript("OnMouseDown",function() removeIcon:SetVertexColor(1,0.85,0.85,1) end)
    rem:HookScript("OnMouseUp",function() removeIcon:SetVertexColor(1,0.48,0.48,1) end)
    local ruleCount=#(GBM.db.tabs[selectedTab].rules or {})
    local up=PositionArrow(r,"up")
    up:SetPoint("LEFT",630,0); up:SetEnabled(index>1)
    up:SetScript("OnClick",function() GBM:MoveRule(selectedTab,index,-1); GBM:RefreshUI() end)
    local down=PositionArrow(r,"down")
    down:SetPoint("LEFT",660,0); down:SetEnabled(index<ruleCount)
    down:SetScript("OnClick",function() GBM:MoveRule(selectedTab,index,1); GBM:RefreshUI() end)
end

local function DropBox(parent)
    local b = CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(748,38)
    SetBackdrop(b,{0.035,0.04,0.05,1},COLORS.accent)
    local fs = b:CreateFontString(nil,"OVERLAY","GameFontNormal")
    fs:SetPoint("CENTER"); fs:SetText("Drag an item here to add it to " .. ActualTabName(selectedTab))
    fs:SetTextColor(unpack(COLORS.accent))
    local function Drop()
        local id,link=CursorItem()
        if not id then GBM:Print("Drag an item from your bags or guild bank onto the box."); return end
        ClearCursor(); GBM:AddRule(selectedTab,id,link); GBM:RefreshUI()
    end
    b:SetScript("OnReceiveDrag",Drop); b:SetScript("OnClick",Drop)
    return b
end

local function ToggleProfileManager()
    if not profilePanel then
        profilePanel=CreateFrame("Frame",nil,UI,"BackdropTemplate")
        profilePanel:SetSize(680,460); profilePanel:SetPoint("CENTER"); profilePanel:SetFrameStrata("DIALOG")
        SetBackdrop(profilePanel,{0.025,0.03,0.035,0.99},COLORS.accent)
        profilePanel:Hide()

        local heading=profilePanel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        heading:SetPoint("TOPLEFT",14,-14); heading:SetText("Profile Manager"); heading:SetTextColor(0.25,0.65,0.95)

        WindowCloseButton(profilePanel,function() profilePanel:Hide() end)

        local name=CreateFrame("EditBox",nil,profilePanel,"BackdropTemplate")
        name:SetSize(220,26); name:SetPoint("TOPLEFT",14,-48); name:SetAutoFocus(false); name:SetMaxLetters(40)
        name:SetFontObject("ChatFontNormal"); name:SetTextInsets(7,7,0,0)
        SetBackdrop(name,{0.02,0.025,0.03,1},COLORS.border)
        profilePanel.nameBox=name

        local listPanel=CreateFrame("Frame",nil,profilePanel,"BackdropTemplate")
        listPanel:SetPoint("TOPLEFT",14,-84); listPanel:SetSize(220,310)
        SetBackdrop(listPanel,COLORS.panel,COLORS.border)
        profilePanel.listButtons={}
        for i=1,10 do
            local b=DarkButton(listPanel,"")
            b:SetSize(202,25); b:SetPoint("TOPLEFT",9,-8-(i-1)*29)
            profilePanel.listButtons[i]=b
        end

        local textPanel=CreateFrame("Frame",nil,profilePanel,"BackdropTemplate")
        textPanel:SetPoint("TOPLEFT",246,-48); textPanel:SetSize(420,346)
        SetBackdrop(textPanel,{0.02,0.025,0.03,1},COLORS.border)
        local scroll=CreateFrame("ScrollFrame",nil,textPanel,"UIPanelScrollFrameTemplate")
        SkinScrollFrame(scroll)
        scroll:SetPoint("TOPLEFT",8,-8); scroll:SetPoint("BOTTOMRIGHT",-28,8)
        local edit=CreateFrame("EditBox",nil,scroll)
        edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetFontObject("ChatFontNormal")
        edit:SetSize(370,330); edit:SetTextInsets(4,4,4,4); edit:SetJustifyH("LEFT"); edit:SetJustifyV("TOP")
        edit:SetScript("OnTextChanged",function(self)
            local _,lines=self:GetText():gsub("\n","")
            self:SetHeight(math.max(330,(lines+2)*15))
        end)
        edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        scroll:SetScrollChild(edit); profilePanel.textBox=edit

        local function RefreshProfiles()
            local names=GBM:GetProfileNames()
            for i,b in ipairs(profilePanel.listButtons) do
                local profileName=names[i]
                b:SetShown(profileName~=nil)
                if profileName then
                    b:SetText(ShortName(profileName,28))
                    b:SetScript("OnClick",function()
                        name:SetText(profileName)
                        local profile=GBM.db.profiles[profileName]
                        edit:SetText(GBM:ExportTabs(profile.tabs,profile.backupMultiplier))
                    end)
                end
            end
        end
        profilePanel.RefreshProfiles=RefreshProfiles

        local save=DarkButton(profilePanel,"SAVE CURRENT")
        save:SetSize(105,28); save:SetPoint("BOTTOMLEFT",14,18)
        save:SetScript("OnClick",function()
            local ok,err=GBM:SaveProfile(name:GetText())
            GBM:Print(ok and "Profile saved." or err); if ok then RefreshProfiles() end
        end)
        local load=DarkButton(profilePanel,"LOAD")
        load:SetSize(72,28); load:SetPoint("LEFT",save,"RIGHT",6,0)
        load:SetScript("OnClick",function()
            local profileName=name:GetText(); local profile=GBM.db.profiles[profileName]
            if not profile then GBM:Print("Profile not found."); return end
            local changed,added,removed=0,0,0
            for tab=1,GBM.MAX_TABS do
                local current=GBM.db.tabs[tab] or {}; local incoming=profile.tabs[tab] or {}
                if current.mode~=incoming.mode then changed=changed+1 end
                local a=#(current.rules or {}); local b=#(incoming.rules or {})
                if b>a then added=added+(b-a) elseif a>b then removed=removed+(a-b) end
            end
            StaticPopup_Show("GBM_CONFIRM_PROFILE_LOAD",nil,nil,{name=profileName,summary=("Load '%s'?\n\n%d tab mode(s) change, %d rule(s) added, %d removed."):format(profileName,changed,added,removed)})
        end)
        local del=DarkButton(profilePanel,"DELETE")
        del:SetSize(72,28); del:SetPoint("LEFT",load,"RIGHT",6,0)
        del:SetScript("OnClick",function()
            local ok,err=GBM:DeleteProfile(name:GetText())
            GBM:Print(ok and "Profile deleted." or err)
            if ok then name:SetText(""); edit:SetText(""); RefreshProfiles() end
        end)
        local export=DarkButton(profilePanel,"EXPORT CURRENT")
        export:SetSize(125,28); export:SetPoint("LEFT",del,"RIGHT",18,0)
        export:SetScript("OnClick",function() edit:SetText(GBM:ExportTabs()); edit:HighlightText(); edit:SetFocus() end)
        local import=DarkButton(profilePanel,"IMPORT & LOAD")
        import:SetSize(125,28); import:SetPoint("LEFT",export,"RIGHT",6,0)
        import:SetBackdropBorderColor(unpack(COLORS.accent))
        import:SetScript("OnClick",function()
            local ok,err=GBM:ImportProfile(name:GetText(),edit:GetText())
            GBM:Print(ok and "Profile imported and loaded." or err)
            if ok then RefreshProfiles(); GBM:RefreshUI() end
        end)
    end
    profilePanel:SetShown(not profilePanel:IsShown())
    if profilePanel:IsShown() then
        profilePanel.RefreshProfiles()
    end
end

local function ShowRestockPreview(entries,total)
    if not restockPanel then
        restockPanel=CreateFrame("Frame",nil,UI,"BackdropTemplate")
        restockPanel:SetSize(620,440); restockPanel:SetPoint("CENTER"); restockPanel:SetFrameStrata("DIALOG")
        SetBackdrop(restockPanel,{0.025,0.03,0.035,0.99},COLORS.accent)
        local title=restockPanel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        title:SetPoint("TOPLEFT",14,-14); title:SetText("Auctionator Restock Preview"); title:SetTextColor(0.25,0.65,0.95)
        WindowCloseButton(restockPanel,function() restockPanel:Hide() end)
        local textPanel=CreateFrame("Frame",nil,restockPanel,"BackdropTemplate")
        textPanel:SetPoint("TOPLEFT",14,-48); textPanel:SetPoint("BOTTOMRIGHT",-14,58)
        SetBackdrop(textPanel,{0.02,0.025,0.03,1},COLORS.border)
        local scroll=CreateFrame("ScrollFrame",nil,textPanel,"UIPanelScrollFrameTemplate")
        SkinScrollFrame(scroll)
        scroll:SetPoint("TOPLEFT",8,-8); scroll:SetPoint("BOTTOMRIGHT",-28,8)
        local edit=CreateFrame("EditBox",nil,scroll)
        edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetFontObject("ChatFontNormal")
        edit:SetSize(545,320); edit:SetTextInsets(4,4,4,4); edit:SetJustifyH("LEFT"); edit:SetJustifyV("TOP")
        edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        edit:SetScript("OnTextChanged",function(self)
            local _,lines=self:GetText():gsub("\n","")
            self:SetHeight(math.max(320,(lines+2)*15))
        end)
        scroll:SetScrollChild(edit); restockPanel.textBox=edit
        local create=DarkButton(restockPanel,"CREATE / REPLACE LIST")
        create:SetSize(190,30); create:SetPoint("BOTTOMRIGHT",-14,16); create:SetBackdropBorderColor(unpack(COLORS.accent))
        create:SetScript("OnClick",function()
            local ok,nameOrError=GBM:CreateAuctionatorList(restockPanel.entries or {})
            if ok then
                GBM:Print(("Auctionator list '%s' updated with %d item(s)."):format(nameOrError,#(restockPanel.entries or {})))
                restockPanel:Hide()
            else
                GBM:Print(nameOrError)
            end
        end)
    end
    restockPanel.entries=entries
    local estimated,priced=0,0
    for _,entry in ipairs(entries) do if entry.estimatedCost then estimated=estimated+entry.estimatedCost; priced=priced+1 end end
    local estimateText=priced>0 and (" • Estimated cost %s (%d/%d priced)"):format(GetMoneyString(estimated,true),priced,#entries) or " • No cached Auctionator prices"
    local lines={("%d item(s), %d total unit(s) to buy%s"):format(#entries,total,estimateText),""}
    for _,entry in ipairs(entries) do
        local price=entry.estimatedCost and (" • %s each • %s total"):format(GetMoneyString(entry.unitPrice,true),GetMoneyString(entry.estimatedCost,true)) or " • price unavailable"
        table.insert(lines,("%s - Sorted %d/%d, Storage %d/%d, Buy %d%s"):format(
            entry.name,entry.currentPublic,entry.publicTarget,entry.currentStorage,entry.storageTarget,entry.missing,price
        ))
    end
    if #entries==0 then table.insert(lines,"All configured items meet their Sorted and Storage reserve targets.") end
    restockPanel.textBox:SetText(table.concat(lines,"\n"))
    restockPanel:Show()
end

local function TextPanel(existing,titleText,width,height)
    if existing then if existing.title then existing.title:SetText(titleText) end; return existing end
    local panel=CreateFrame("Frame",nil,UI,"BackdropTemplate")
    panel:SetSize(width or 700,height or 500); panel:SetPoint("CENTER"); panel:SetFrameStrata("DIALOG")
    SetBackdrop(panel,{0.025,0.03,0.035,0.995},COLORS.accent)
    local title=panel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    title:SetPoint("TOPLEFT",16,-15); title:SetText(titleText); title:SetTextColor(0.25,0.65,0.95)
    panel.title=title
    WindowCloseButton(panel,function() panel:Hide() end)
    local box=CreateFrame("Frame",nil,panel,"BackdropTemplate"); box:SetPoint("TOPLEFT",14,-48); box:SetPoint("BOTTOMRIGHT",-14,52)
    SetBackdrop(box,{0.02,0.025,0.03,1},COLORS.border)
    local scroll=CreateFrame("ScrollFrame",nil,box,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",8,-8); scroll:SetPoint("BOTTOMRIGHT",-28,8)
    SkinScrollFrame(scroll)
    local text=CreateFrame("EditBox",nil,scroll); text:SetMultiLine(true); text:SetAutoFocus(false); text:SetFontObject("ChatFontNormal")
    text:SetWidth((width or 700)-70); text:SetTextInsets(4,4,4,4); text:SetJustifyH("LEFT"); text:SetJustifyV("TOP")
    text:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    text:SetScript("OnTextChanged",function(self) local _,lines=self:GetText():gsub("\n",""); self:SetHeight(math.max((height or 500)-120,(lines+2)*15)) end)
    scroll:SetScrollChild(text); panel.textBox=text
    return panel
end

local function BuildWarnings()
    local warnings={}
    local hasStorage=false
    local storageFree=0
    for tab=1,GBM.MAX_TABS do
        local cfg=GBM.db.tabs[tab]
        local td=GBM.bank.tabs[tab]
        if cfg.mode=="storage" then
            hasStorage=true
            if td then for _,slot in pairs(td.slots or {}) do if not slot.itemID then storageFree=storageFree+1 end end end
        end
        if cfg.mode=="public" then
            local slots=0
            local seen={}
            for _,rule in ipairs(cfg.rules or {}) do
                slots=slots+(rule.slots or 0)
                if seen[rule.itemID] then table.insert(warnings,("Tab %d has a duplicate rule for %s."):format(tab,rule.name or rule.itemID)) end
                seen[rule.itemID]=true
            end
            if slots>GBM.SLOTS_PER_TAB then table.insert(warnings,("Tab %d uses %d of 98 slots."):format(tab,slots)) end
            if td and (not td.canDeposit or not td.canWithdraw) then table.insert(warnings,("Tab %d needs deposit and withdrawal permission."):format(tab)) end
        end
    end
    if not hasStorage then table.insert(warnings,"No Storage tab is configured.") end
    if hasStorage and storageFree<5 then table.insert(warnings,("Storage has only %d empty slot(s); partial-stack capacity may still be available."):format(storageFree)) end
    return warnings
end

function GBM:ShowPlanPreview()
    if not self.bankOpen then self:Print("Open the guild bank before previewing."); return end
    self:QueryConfiguredTabs()
    C_Timer.After(0.4,function()
        if not GBM.bankOpen then return end
        GBM:ScanBank()
        local plan,why=GBM:BuildPlan()
        previewPanel=TextPanel(previewPanel,"Dry Run — No Items Will Move",720,520)
        local warnings=BuildWarnings()
        local lines={}
        if plan then
            table.insert(lines,("READY • %d move(s) planned • %d warning(s)"):format(#plan,#warnings))
        else
            table.insert(lines,"BLOCKED • "..tostring(why))
        end
        table.insert(lines,"")
        if #warnings>0 then table.insert(lines,"WARNINGS"); for _,warning in ipairs(warnings) do table.insert(lines,"• "..warning) end; table.insert(lines,"") end
        table.insert(lines,"MOVE PLAN")
        for i,action in ipairs(plan or {}) do
            table.insert(lines,("%d. %s%s — Tab %d:%d → Tab %d:%d"):format(i,action.kind,action.amount and (" "..action.amount) or "",action.srcTab,action.srcSlot,action.dstTab,action.dstSlot))
            table.insert(lines,"    "..(action.why or "bank organization"))
        end
        if plan and #plan==0 then table.insert(lines,"The bank already matches every configured rule. Nice.") end
        previewPanel.textBox:SetText(table.concat(lines,"\n")); previewPanel:Show()
    end)
end

local function ShowActivity()
    activityPanel=TextPanel(activityPanel,"Recent Activity — This Session",700,480)
    GBM:RefreshActivityLog(); activityPanel:Show()
end

function GBM:RefreshActivityLog()
    if not activityPanel or not activityPanel.textBox then return end
    local lines={}
    for _,entry in ipairs(self.activityLog or {}) do table.insert(lines,("[%s] %s"):format(entry.time,entry.message)) end
    if #lines==0 then lines[1]="No moves yet. Previewing a plan does not change the bank." end
    activityPanel.textBox:SetText(table.concat(lines,"\n"))
end

local function ShowLayoutGrid()
    if not layoutPanel then
        layoutPanel=CreateFrame("Frame",nil,UI,"BackdropTemplate")
        layoutPanel:SetSize(560,390); layoutPanel:SetPoint("CENTER"); layoutPanel:SetFrameStrata("DIALOG")
        SetBackdrop(layoutPanel,{0.025,0.03,0.035,0.995},COLORS.accent)
        local title=layoutPanel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        title:SetPoint("TOPLEFT",14,-14); title:SetTextColor(0.25,0.65,0.95); layoutPanel.title=title
        WindowCloseButton(layoutPanel,function() layoutPanel:Hide() end)
        local help=layoutPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        help:SetPoint("TOPLEFT",14,-40); help:SetText("Hover a slot to compare its current contents with the configured target.")
        local grid=CreateFrame("Frame",nil,layoutPanel,"BackdropTemplate")
        grid:SetPoint("TOPLEFT",14,-62); grid:SetSize(532,245); SetBackdrop(grid,{0.018,0.022,0.026,1},COLORS.border)
        layoutPanel.cells={}
        for slot=1,GBM.SLOTS_PER_TAB do
            local cell=CreateFrame("Button",nil,grid,"BackdropTemplate")
            -- Blizzard numbers guild-bank slots from top to bottom in each
            -- column, then continues at the top of the next column.
            local row=(slot-1)%7; local col=math.floor((slot-1)/7)
            cell:SetSize(34,32); cell:SetPoint("TOPLEFT",8+col*37,-8-row*34)
            SetBackdrop(cell,{0.04,0.045,0.05,1},{0.14,0.16,0.18,1})
            local icon=cell:CreateTexture(nil,"ARTWORK"); icon:SetPoint("TOPLEFT",3,-3); icon:SetPoint("BOTTOMRIGHT",-3,3); icon:SetTexCoord(0.08,0.92,0.08,0.92); cell.icon=icon
            local count=cell:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall"); count:SetPoint("BOTTOMRIGHT",-2,2); cell.count=count
            local quality=cell:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); quality:SetPoint("TOPLEFT",1,-1); cell.quality=quality
            cell:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:AddLine(("Slot %d"):format(self.gbmSlot or 0),1,1,1)
                if self.gbmDesired then GameTooltip:AddLine(("Target: %s × %d"):format(self.gbmDesired.name or ("Item "..self.gbmDesired.itemID),self.gbmDesired.stackSize or 1),0.35,0.78,1) else GameTooltip:AddLine("Not managed by this layout",0.65,0.68,0.72) end
                if self.gbmActual and self.gbmActual.itemID then
                    local name=C_Item.GetItemInfo(self.gbmActual.itemID) or ("Item "..self.gbmActual.itemID)
                    GameTooltip:AddLine(("Current: %s × %d"):format(name,self.gbmActual.count or 0),1,1,1)
                else GameTooltip:AddLine("Current: Empty",0.65,0.68,0.72) end
                GameTooltip:AddLine(self.gbmStateText or "",unpack(self.gbmStateColor or {1,1,1})); GameTooltip:Show()
            end)
            cell:SetScript("OnLeave",GameTooltip_Hide)
            layoutPanel.cells[slot]=cell
        end
        local summary=layoutPanel:CreateFontString(nil,"OVERLAY","GameFontNormal")
        summary:SetPoint("TOPLEFT",14,-318); layoutPanel.summary=summary
        local legend=layoutPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        legend:SetPoint("TOPLEFT",14,-345); legend:SetText("|cff63d46f■|r Correct    |cfff2c629■|r Short    |cff269ce8■|r Empty target    |cffff4f4f■|r Conflict    |cff59616b■|r Unmanaged")
    end

    local cfg=GBM.db.tabs[selectedTab]
    local td=GBM.bank.tabs and GBM.bank.tabs[selectedTab]
    local desired={}
    for _,rule in ipairs(cfg.rules or {}) do for _=1,(rule.slots or 0) do if #desired<GBM.SLOTS_PER_TAB then table.insert(desired,rule) end end end
    local totals={correct=0,short=0,missing=0,conflict=0}
    local stateColors={correct={0.39,0.83,0.44},short={0.95,0.78,0.15},missing={0.15,0.55,0.85},conflict={1,0.22,0.22},unmanaged={0.20,0.22,0.24}}
    for slot,cell in ipairs(layoutPanel.cells) do
        local wanted=desired[slot]; local actual=td and td.slots and td.slots[slot]
        local state,stateText="unmanaged","Unmanaged slot"
        if wanted then
            if not actual or not actual.itemID then state="missing"; stateText="Configured slot is empty"; totals.missing=totals.missing+1
            elseif actual.itemID~=wanted.itemID then state="conflict"; stateText="Wrong item occupies this configured slot"; totals.conflict=totals.conflict+1
            elseif (actual.count or 0)==(wanted.stackSize or 1) then state="correct"; stateText="Correct item and stack count"; totals.correct=totals.correct+1
            else state="short"; stateText=(actual.count or 0)>(wanted.stackSize or 1) and "Stack has excess items" or "Stack is short"; totals.short=totals.short+1 end
        end
        local shownItem=(actual and actual.itemID and actual) or wanted
        cell.icon:SetTexture(shownItem and (shownItem.icon or C_Item.GetItemIconByID(shownItem.itemID)) or nil)
        cell.icon:SetAlpha(actual and actual.itemID and 1 or (wanted and 0.38 or 0))
        if actual and actual.itemID then
            cell.count:SetText(tostring(actual.count or 0)); cell.count:SetTextColor(1,1,1,1)
        elseif wanted then
            cell.count:SetText(tostring(wanted.stackSize or 1)); cell.count:SetTextColor(0.25,0.70,1,1)
        else
            cell.count:SetText("")
        end
        cell.quality:SetText(shownItem and GBM:GetCraftedQualityMarkup(shownItem.itemID,shownItem.link,15) or "")
        cell.gbmSlot=slot; cell.gbmDesired=wanted; cell.gbmActual=actual; cell.gbmStateText=stateText; cell.gbmStateColor=stateColors[state]
        cell:SetBackdropBorderColor(unpack(stateColors[state])); cell:SetBackdropColor(stateColors[state][1]*0.12,stateColors[state][2]*0.12,stateColors[state][3]*0.12,1)
    end
    layoutPanel.title:SetText("Visual Layout — "..ActualTabName(selectedTab))
    layoutPanel.summary:SetText(("%d configured slots  •  |cff63d46f%d correct|r  •  |cfff2c629%d short|r  •  |cff269ce8%d empty|r  •  |cffff4f4f%d conflicts|r"):format(#desired,totals.correct,totals.short,totals.missing,totals.conflict))
    layoutPanel:Show()
end

local function ShowOnboarding()
    onboardingPanel=TextPanel(onboardingPanel,"Welcome to Guild Bank Manager",620,420)
    onboardingPanel.textBox:SetText("QUICK SETUP\n\n1. Choose a guild tab and mark it STORAGE.\n2. Choose a distribution tab and mark it SORTED.\n3. Drag an item into the rule area.\n4. Set its stack size, slot count, and reserve multiplier.\n5. Use PREVIEW PLAN before RUN SORT.\n\nTip: GBM never intentionally touches IGNORED tabs or unconfigured tail slots.")
    if not onboardingPanel.done then
        local done=DarkButton(onboardingPanel,"GOT IT"); done:SetSize(110,28); done:SetPoint("BOTTOMRIGHT",-14,14)
        done:SetScript("OnClick",function() GBM.db.options.onboardingComplete=true; onboardingPanel:Hide() end); onboardingPanel.done=done
    end
    onboardingPanel:Show()
end

local function RefreshTabButtons()
    local n = math.min(GetNumGuildBankTabs() or GBM.MAX_TABS, GBM.MAX_TABS)
    for i = 1, GBM.MAX_TABS do
        local b = tabButtons[i]
        if b then
            local name = ActualTabName(i)
            local td=GBM.bank.tabs and GBM.bank.tabs[i]
            local cfg=GBM.db.tabs[i]
            local label=name
            if td and cfg and cfg.mode=="public" and #(cfg.rules or {})>0 then
                local desired,current=0,0
                for _,rule in ipairs(cfg.rules) do
                    local target=(rule.stackSize or 1)*(rule.slots or 0)
                    desired=desired+target
                    current=current+math.min(CountStock(rule.itemID,"public",i),target)
                end
                if desired>0 and current>0 then
                    local stocked=math.floor(current/desired*100+0.5)
                    label=name.."\n"..stocked.."%"
                end
            end
            label=label.."\n"..(MODE_LABELS[(cfg and cfg.mode) or "ignore"] or "IGNORED")
            FitButtonText(b,label,130)
            local color=MODE_TEXT_COLORS[(cfg and cfg.mode) or "ignore"]
            if b:GetFontString() and color then b:GetFontString():SetTextColor(unpack(color)) end
            b:SetShown(i <= n or (GetNumGuildBankTabs() or 0) == 0)
            if i == selectedTab then
                b:LockHighlight()
            else
                b:UnlockHighlight()
            end
        end
    end
end

local function RefreshModeButtons(mode)
    if modeMenu then modeMenu:Hide(); modeDismiss:Hide() end
    if modeDropdown then
        modeDropdown:SetText(MODE_LABELS[mode] or string.upper(mode))
        modeDropdown:GetFontString():SetTextColor(unpack(MODE_TEXT_COLORS[mode] or COLORS.accent))
    end
    for m,b in pairs(modeButtons) do
        local color=MODE_TEXT_COLORS[m]
        if b:GetFontString() and color then b:GetFontString():SetTextColor(unpack(color)) end
        if m == mode then b:LockHighlight() else b:UnlockHighlight() end
    end
end

function GBM:RefreshUI()
    if not UI or not UI:IsShown() then return end

    local n = GetNumGuildBankTabs() or 0
    if n > 0 and selectedTab > n then selectedTab = n end
    if selectedTab < 1 then selectedTab = 1 end

    RefreshTabButtons()
    if auctionButton then
        local entries=self:BuildRestockList()
        local estimated,priced=0,0
        for _,entry in ipairs(entries) do
            if entry.estimatedCost then estimated=estimated+entry.estimatedCost; priced=priced+1 end
        end
        if priced>0 then
            local partial=priced<#entries and "+" or ""
            auctionButton:SetText("BUILD AUCTION LIST\nEST. "..GetMoneyString(estimated,true)..partial)
        else
            auctionButton:SetText("BUILD AUCTION LIST")
        end
        auctionButton:SetWidth(math.max(auctionButton.gbmLabelWidth,auctionButton:GetFontString():GetStringWidth())+24)
    end
    if UI.defaultReserveBox and not UI.defaultReserveBox:HasFocus() then
        UI.defaultReserveBox:SetText(tostring(self.db.options.backupMultiplier or 2))
    end

    local cfg = self.db.tabs[selectedTab]
    local realName = ActualTabName(selectedTab)
    tabTitle:SetText(realName .. "  —")
    tabTitle:SetWidth(math.min(280,tabTitle:GetStringWidth()+2))
    tabDesc:SetWidth(672-tabTitle:GetWidth())
    local titleColor=MODE_TEXT_COLORS[cfg.mode]
    if titleColor then tabTitle:SetTextColor(unpack(titleColor)) end
    RefreshModeButtons(cfg.mode)
    WipeChildren(content)

    if cfg.mode == "public" then
        local desired,current=0,0
        for _,rule in ipairs(cfg.rules) do desired=desired+(rule.stackSize or 1)*(rule.slots or 0); current=current+math.min(CountStock(rule.itemID,"public",selectedTab),(rule.stackSize or 1)*(rule.slots or 0)) end
        local health=desired>0 and math.floor(current/desired*100+0.5) or 100
        tabDesc:SetText(("%d%% stocked • %d/%d desired units."):format(health,current,desired))
        local showSearch=#cfg.rules>5
        local headerY=showSearch and -42 or -4
        if showSearch then
            local search=CreateFrame("EditBox",nil,content,"BackdropTemplate"); search:SetSize(300,24); search:SetPoint("TOPLEFT",0,-4); search:SetAutoFocus(false)
            SetBackdrop(search,{0.025,0.03,0.035,1},COLORS.border); search:SetFontObject("ChatFontNormal"); search:SetTextInsets(7,7,0,0); search:SetText(ruleFilter~="" and ruleFilter or "Search rules…")
            search:SetScript("OnEditFocusGained",function(self) if self:GetText()=="Search rules…" then self:SetText("") end end)
            search:SetScript("OnEnterPressed",function(self) ruleFilter=strtrim(self:GetText()):lower(); self:ClearFocus(); GBM:RefreshUI() end)
            local clear=DarkButton(content,"CLEAR"); clear:SetSize(70,24); clear:SetPoint("LEFT",search,"RIGHT",6,0); clear:SetScript("OnClick",function() ruleFilter=""; GBM:RefreshUI() end)
        else
            ruleFilter=""
        end
        for _,column in ipairs({{"Item / physical order",48,246},{"Per stack",310,64},{"Slots",398,64},{"Backup X",486,64},{"To buy",566,52},{"Reorder",628,62}}) do
            local heading=content:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
            heading:SetPoint("TOPLEFT",column[2],headerY); heading:SetWidth(column[3]); heading:SetJustifyH(column[2]==48 and "LEFT" or "CENTER"); heading:SetText(column[1])
        end
        local y = headerY-22
        local shown=0
        for i,rule in ipairs(cfg.rules) do
            local name=rule.name or ("Item "..rule.itemID)
            local matches=ruleFilter=="" or name:lower():find(ruleFilter,1,true) or tostring(rule.itemID):find(ruleFilter,1,true)
            if matches then
                RuleRow(content,rule,i,y); y=y-62; shown=shown+1
            end
        end
        if shown==0 then
            local empty=content:CreateFontString(nil,"OVERLAY","GameFontHighlight")
            empty:SetPoint("TOPLEFT",48,y-12); empty:SetText(ruleFilter~="" and "No matching rules." or "Add an item below to create your first rule."); y=y-48
        end
        local drop = DropBox(content); drop:SetPoint("TOPLEFT",0,y-8); y=y-50
        content:SetHeight(math.max(430,-y+20))
    elseif cfg.mode == "storage" then
        tabDesc:SetText("Shared stock for Sorted tabs. No item rules needed.")
        local fs = content:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        fs:SetPoint("TOPLEFT",8,-16); fs:SetWidth(445); fs:SetJustifyH("LEFT")
        fs:SetText("Shared Storage\n\nDump anything here. GBM only removes items when a configured Sorted tab needs them. There is no per-item storage layout.")
        content:SetHeight(430)
    else
        tabDesc:SetText("No items moved into or out of this tab.")
        local fs = content:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        fs:SetPoint("TOPLEFT",8,-16); fs:SetWidth(445); fs:SetJustifyH("LEFT")
        fs:SetText("Ignored by Guild Bank Manager\n\nUse this for anything GBM should never touch.")
        content:SetHeight(430)
    end

    RefreshStatus()
end

local function BuildUI()
    if UI then return end

    UI = CreateFrame("Frame","GuildBankManagerFrame",UIParent,"BackdropTemplate")
    table.insert(UISpecialFrames,"GuildBankManagerFrame")
    UI:SetSize(1000,580)
    UI:SetScale(math.min(1,(UIParent:GetWidth()-24)/1000,(UIParent:GetHeight()-24)/580))
    local savedPosition=GBM.db.options.windowPosition
    if type(savedPosition)=="table" and tonumber(savedPosition.x) and tonumber(savedPosition.y) then
        UI:SetPoint("CENTER",UIParent,"CENTER",tonumber(savedPosition.x),tonumber(savedPosition.y))
    else
        UI:SetPoint("CENTER")
    end
    UI:SetMovable(true); UI:EnableMouse(true); UI:RegisterForDrag("LeftButton"); UI:SetClampedToScreen(true)
    SetBackdrop(UI,COLORS.bg,{0.12,0.14,0.16,1})
    UI:SetScript("OnDragStart",UI.StartMoving)
    UI:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local x,y=self:GetCenter()
        local parentX,parentY=UIParent:GetCenter()
        if x and y and parentX and parentY then
            GBM.db.options.windowPosition={x=x-parentX,y=y-parentY}
        end
    end)
    UI:Hide()
    UI:SetScript("OnUpdate",function(self, elapsed)
        self.statusElapsed = (self.statusElapsed or 0) + elapsed
        if self.statusElapsed >= 1 then
            self.statusElapsed = 0
            RefreshStatus()
        end
    end)
    local header=CreateFrame("Frame",nil,UI,"BackdropTemplate")
    header:SetPoint("TOPLEFT",1,-1); header:SetPoint("TOPRIGHT",-1,-1); header:SetHeight(30)
    SetBackdrop(header,{0.055,0.06,0.07,1},{0.12,0.14,0.16,1})
    local title=header:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    title:SetPoint("CENTER",0,0); title:SetJustifyH("CENTER"); title:SetText("Guild Bank Manager"); title:SetTextColor(0.25,0.65,0.95)
    local mainClose=WindowCloseButton(header,function() UI:Hide() end)
    mainClose:ClearAllPoints(); mainClose:SetSize(28,28); mainClose:SetPoint("RIGHT",header,"RIGHT",-4,0)

    local tabRail=CreatePanel(UI,14,-44,152,478)
    -- Keep tab navigation separate from the rule ledger.
    for i = 1, GBM.MAX_TABS do
        local b = DarkButton(UI,"Tab "..i)
        b:SetSize(140,53)
        b:SetPoint("TOPLEFT",20,-50-(i-1)*59)
        b:SetText("Tab "..i)
        b:SetScript("OnClick",function()
            if layoutPanel and layoutPanel:IsShown() then layoutPanel:Hide() end
            selectedTab=i
            GBM:RefreshUI()
        end)
        tabButtons[i] = b
    end

    tabTitle = UI:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    tabTitle:SetPoint("TOPLEFT",180,-52); tabTitle:SetJustifyH("LEFT"); tabTitle:SetWordWrap(false)

    modeDropdown=DarkButton(UI,"")
    modeDropdown:SetSize(104,27); modeDropdown:SetPoint("LEFT",tabTitle,"RIGHT",6,0)
    local modeLabel=modeDropdown:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    modeLabel:SetPoint("LEFT",10,0)
    modeDropdown:SetFontString(modeLabel)
    AddChevron(modeDropdown,"down",COLORS.accent,10)
    modeDropdown.gbmChevron[1]:ClearAllPoints()
    modeDropdown.gbmChevron[1]:SetPoint("RIGHT",-9,0)
    modeDismiss=CreateFrame("Button",nil,UI)
    modeDismiss:SetAllPoints(UI); modeDismiss:SetFrameLevel(UI:GetFrameLevel()+40); modeDismiss:Hide()
    modeMenu=CreateFrame("Frame",nil,UI,"BackdropTemplate")
    modeMenu:SetSize(104,94); modeMenu:SetPoint("TOPLEFT",modeDropdown,"BOTTOMLEFT",0,-2)
    modeMenu:SetFrameLevel(modeDismiss:GetFrameLevel()+2); modeMenu:EnableMouse(true)
    SetBackdrop(modeMenu,COLORS.panel,COLORS.border); modeMenu:Hide()
    modeDismiss:SetScript("OnClick",function() modeMenu:Hide(); modeDismiss:Hide() end)
    modeDropdown:SetScript("OnClick",function() modeDismiss:Show(); modeMenu:Show() end)
    UI:HookScript("OnHide",function() modeMenu:Hide(); modeDismiss:Hide() end)

    local function ModeButton(text, mode, row)
        local b = DarkButton(modeMenu,text)
        b:SetSize(96,26); b:SetPoint("TOPLEFT",4,-4-(row-1)*30); b:SetText(text)
        b:SetScript("OnClick",function()
            modeMenu:Hide(); modeDismiss:Hide()
            local cfg=GBM.db.tabs[selectedTab]
            if cfg.mode==mode then return end
            if cfg.mode=="public" and mode~="public" and #(cfg.rules or {})>0 then
                StaticPopup_Show("GBM_CONFIRM_TAB_MODE",nil,nil,{
                    tab=selectedTab,mode=mode,count=#cfg.rules,name=ActualTabName(selectedTab),
                })
                return
            end
            GBM:SetTabMode(selectedTab,mode)
            GBM:RefreshUI()
        end)
        modeButtons[mode] = b
    end
    ModeButton("SORTED","public",1)
    ModeButton("STORAGE","storage",2)
    ModeButton("IGNORED","ignore",3)

    tabDesc = UI:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    tabDesc:SetPoint("LEFT",modeDropdown,"RIGHT",12,0)
    tabDesc:SetHeight(27); tabDesc:SetJustifyH("LEFT"); tabDesc:SetWordWrap(false)

    local leftPanel = CreatePanel(UI, 180, -78, 806, 404)
    local scroll = CreateFrame("ScrollFrame",nil,leftPanel,"UIPanelScrollFrameTemplate")
    SkinScrollFrame(scroll)
    scroll:SetPoint("TOPLEFT",14,-14); scroll:SetPoint("BOTTOMRIGHT",-32,14)
    content = CreateFrame("Frame",nil,scroll); content:SetSize(748,390); scroll:SetScrollChild(content)

    local operationsPanel = CreatePanel(UI, 771, -36, 215, 278)
    operationsPanel:SetFrameLevel(UI:GetFrameLevel()+30); operationsPanel:EnableMouse(true); operationsPanel:Hide()
    local tools=CreateFrame("Button",nil,header)
    tools:SetSize(28,28); tools:SetPoint("RIGHT",mainClose,"LEFT",-4,0)
    local gearIcon=tools:CreateTexture(nil,"OVERLAY")
    gearIcon:SetSize(20,20); gearIcon:SetPoint("CENTER")
    gearIcon:SetTexture("Interface\\AddOns\\GuildBankManager\\Textures\\GBM-Settings")
    gearIcon:SetVertexColor(0.82,0.86,0.89,1)
    tools:SetScript("OnEnter",function(self)
        gearIcon:SetVertexColor(unpack(COLORS.accent))
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM"); GameTooltip:SetText("Settings"); GameTooltip:Show()
    end)
    tools:SetScript("OnLeave",function()
        gearIcon:SetVertexColor(0.82,0.86,0.89,1)
        GameTooltip:Hide()
    end)
    tools:SetScript("OnMouseDown",function() gearIcon:ClearAllPoints(); gearIcon:SetPoint("CENTER",1,-1) end)
    tools:SetScript("OnMouseUp",function() gearIcon:ClearAllPoints(); gearIcon:SetPoint("CENTER") end)
    tools:SetScript("OnClick",function() operationsPanel:SetShown(not operationsPanel:IsShown()) end)
    UI:HookScript("OnHide",function() operationsPanel:Hide() end)
    local operationsTitle=operationsPanel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    operationsTitle:SetPoint("TOPLEFT",14,-14); operationsTitle:SetWidth(187); operationsTitle:SetJustifyH("CENTER")
    operationsTitle:SetText("Settings"); operationsTitle:SetTextColor(0.25,0.65,0.95)
    local operationsDesc=operationsPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    operationsDesc:SetPoint("TOPLEFT",14,-42); operationsDesc:SetWidth(187); operationsDesc:SetJustifyH("CENTER")
    operationsDesc:SetText("Preferences and saved profiles")

    local preview=DarkButton(UI,"PREVIEW PLAN")
    preview:SetSize(preview:GetFontString():GetStringWidth()+24,32)
    preview:SetScript("OnClick",function() GBM:ShowPlanPreview() end)

    local sort=DarkButton(UI,"RUN SORT")
    sort:SetSize(154,32); sort:SetPoint("TOPLEFT",826,-496); sort:SetBackdropBorderColor(unpack(COLORS.accent))
    sort:SetScript("OnClick",function() GBM:BeginSort() end)
    preview:SetPoint("RIGHT",sort,"LEFT",-10,0)

    local storageSort=DarkButton(UI,"SORT STORAGE")
    storageSort:SetSize(storageSort:GetFontString():GetStringWidth()+24,32)
    storageSort:SetScript("OnClick",function() GBM:BeginStorageSort() end)

    auctionButton=DarkButton(UI,"BUILD AUCTION LIST")
    auctionButton.gbmLabelWidth=auctionButton:GetFontString():GetStringWidth()
    auctionButton:SetSize(auctionButton.gbmLabelWidth+24,32); auctionButton:SetPoint("RIGHT",preview,"LEFT",-10,0)
    storageSort:SetPoint("RIGHT",auctionButton,"LEFT",-10,0)
    auctionButton:SetScript("OnClick",function() GBM:BeginAuctionatorRestock(ShowRestockPreview) end)

    local divider=operationsPanel:CreateTexture(nil,"ARTWORK")
    divider:SetColorTexture(0.20,0.22,0.24,1); divider:SetHeight(1); divider:SetPoint("TOPLEFT",14,-140); divider:SetPoint("TOPRIGHT",-14,-140)

    local grid=DarkButton(UI,"VISUAL LAYOUT")
    grid:SetSize(grid:GetFontString():GetStringWidth()+24,32); grid:SetPoint("RIGHT",storageSort,"LEFT",-10,0); grid:SetScript("OnClick",ShowLayoutGrid)

    local activity=DarkButton(operationsPanel,"ACTIVITY")
    activity:SetSize(187,28); activity:SetPoint("TOPLEFT",14,-68); activity:SetScript("OnClick",ShowActivity)

    local profiles=DarkButton(operationsPanel,"MANAGE PROFILES")
    profiles:SetSize(187,28); profiles:SetPoint("TOPLEFT",14,-102)
    profiles:SetScript("OnClick",ToggleProfileManager)
    for _,button in ipairs({storageSort,auctionButton,grid,activity,profiles}) do
        button:HookScript("OnClick",function() operationsPanel:Hide() end)
    end

    local autoOpen=CreateFrame("CheckButton",nil,operationsPanel,"BackdropTemplate")
    autoOpen:SetSize(16,16); autoOpen:SetPoint("TOPLEFT",17,-156)
    SetBackdrop(autoOpen,{0.045,0.05,0.06,1},COLORS.border)
    autoOpen:SetChecked(GBM.db.options.autoOpenWithGuildBank)
    local autoOpenLabel=operationsPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    autoOpenLabel:SetPoint("LEFT",autoOpen,"RIGHT",7,0); autoOpenLabel:SetText("Auto-open with guild bank")
    autoOpen:SetHitRectInsets(0,-165,0,0)
    local function RefreshAutoCheck(self)
        if self:GetChecked() then
            self:SetBackdropColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],1)
            self:SetBackdropBorderColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],1)
        else
            self:SetBackdropColor(0.045,0.05,0.06,1)
            self:SetBackdropBorderColor(unpack(COLORS.border))
        end
    end
    RefreshAutoCheck(autoOpen)
    autoOpen:SetScript("OnClick",function(self)
        GBM.db.options.autoOpenWithGuildBank=not not self:GetChecked()
        RefreshAutoCheck(self)
    end)
    autoOpen:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(COLORS.accent)) end)
    autoOpen:SetScript("OnLeave",RefreshAutoCheck)

    local autoClose=CreateFrame("CheckButton",nil,operationsPanel,"BackdropTemplate")
    autoClose:SetSize(16,16); autoClose:SetPoint("TOPLEFT",17,-182)
    SetBackdrop(autoClose,{0.045,0.05,0.06,1},COLORS.border)
    autoClose:SetChecked(GBM.db.options.autoCloseWithGuildBank)
    local autoCloseLabel=operationsPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    autoCloseLabel:SetPoint("LEFT",autoClose,"RIGHT",7,0); autoCloseLabel:SetText("Auto-close with guild bank")
    autoClose:SetHitRectInsets(0,-165,0,0)
    RefreshAutoCheck(autoClose)
    autoClose:SetScript("OnClick",function(self)
        GBM.db.options.autoCloseWithGuildBank=not not self:GetChecked()
        RefreshAutoCheck(self)
    end)
    autoClose:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(COLORS.accent)) end)
    autoClose:SetScript("OnLeave",RefreshAutoCheck)

    local sound=CreateFrame("CheckButton",nil,operationsPanel,"BackdropTemplate")
    sound:SetSize(16,16); sound:SetPoint("TOPLEFT",17,-208); SetBackdrop(sound,{0.045,0.05,0.06,1},COLORS.border); sound:SetChecked(GBM.db.options.completionSound)
    local soundLabel=operationsPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); soundLabel:SetPoint("LEFT",sound,"RIGHT",7,0); soundLabel:SetText("Completion sound")
    sound:SetHitRectInsets(0,-165,0,0); RefreshAutoCheck(sound)
    sound:SetScript("OnClick",function(self) GBM.db.options.completionSound=not not self:GetChecked(); RefreshAutoCheck(self) end)
    sound:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(COLORS.accent)) end); sound:SetScript("OnLeave",RefreshAutoCheck)

    local reserveLabel=operationsPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    reserveLabel:SetPoint("TOPLEFT",17,-244); reserveLabel:SetText("Default backup X")
    local reserveBox=CreateFrame("EditBox",nil,operationsPanel,"BackdropTemplate")
    reserveBox:SetSize(46,24); reserveBox:SetPoint("TOPRIGHT",-17,-236); reserveBox:SetAutoFocus(false)
    reserveBox:SetFontObject("ChatFontNormal"); reserveBox:SetTextInsets(0,0,0,0); reserveBox:SetJustifyH("CENTER"); reserveBox:SetText(tostring(GBM.db.options.backupMultiplier or 2))
    SetBackdrop(reserveBox,{0.02,0.025,0.03,1},COLORS.border)
    local function SaveDefaultReserve(self)
        local value=tonumber(self:GetText())
        if value and value>=0 and value<=100 then GBM.db.options.backupMultiplier=value else self:SetText(tostring(GBM.db.options.backupMultiplier or 2)) end
        self:ClearFocus(); GBM:RefreshUI()
    end
    reserveBox:SetScript("OnEnterPressed",SaveDefaultReserve)
    reserveBox:SetScript("OnEditFocusLost",function(self)
        local value=tonumber(self:GetText())
        if value and value>=0 and value<=100 then GBM.db.options.backupMultiplier=value else self:SetText(tostring(GBM.db.options.backupMultiplier or 2)) end
    end)
    UI.defaultReserveBox=reserveBox

    -- Dedicated status bar.  The old summary text and status text occupied the
    -- same bottom-left area, which caused messages such as "Guild bank open."
    -- to draw over the summary.  Keep the status in its own panel instead.
    local statusPanel = CreatePanel(UI, 14, -541, 972, 30)
    progressBar=CreateFrame("StatusBar",nil,statusPanel,"BackdropTemplate")
    progressBar:SetPoint("TOPLEFT",1,-1); progressBar:SetPoint("BOTTOMRIGHT",-1,1); progressBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8"); progressBar:SetStatusBarColor(COLORS.accent[1],COLORS.accent[2],COLORS.accent[3],0.22); progressBar:Hide()
    status = statusPanel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    status:SetPoint("LEFT",12,0)
    status:SetWidth(866)
    status:SetJustifyH("LEFT")
    status:SetWordWrap(false)
    stopButton=DarkButton(statusPanel,"STOP"); stopButton:SetSize(62,22); stopButton:SetPoint("RIGHT",-4,0)
    stopButton:SetScript("OnClick",function() if GBM.executing then GBM:StopExecutor("Sort cancelled by player."); GBM:RefreshUI() end end)

end

function GBM:ShowUI()
    BuildUI()
    UI:Show()
    if self.bankOpen then self:QueryConfiguredTabs() end
    self:RefreshUI()
    if not self.db.options.onboardingComplete then ShowOnboarding() end
end

function GBM:HideUI()
    if UI then UI:Hide() end
end

function GBM:ToggleUI()
    BuildUI()
    if UI:IsShown() then UI:Hide() else self:ShowUI() end
end
