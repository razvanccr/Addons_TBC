-- DragonflightUI-style Castbar Mixin for MoP Classic
-- Using EVENT-BASED system (not polling)

local addonPath = "Interface\\AddOns\\CastBar_TBC\\Textures\\"

-- Texture references
local standardRef = addonPath .. "CastingBarStandard2"
local craftingRef = addonPath .. "CastingBarCrafting2"
local channelRef  = addonPath .. "CastingBarChannel"

-- Channel ticks table (lookup by Spell ID for maximum MoP accuracy)
local ChannelTicks = {}

local function AddSpellTicks(spellID, ticks)
    -- In MoP Classic, GetSpellInfo(spellID) returns name, rank, icon, castTime, minRange, maxRange, spellID
    local spellName = GetSpellInfo(spellID)
    if spellName then
        ChannelTicks[spellName] = ticks
    end
end

-- Warlock
AddSpellTicks(5740, 4)   -- Rain of Fire
AddSpellTicks(5138, 5)   -- Drain Mana
AddSpellTicks(689, 5)    -- Drain Life
AddSpellTicks(1120, 5)   -- Drain Soul
AddSpellTicks(755, 10)   -- Health Funnel
AddSpellTicks(1949, 15)  -- Hellfire
AddSpellTicks(103103, 4) -- Malefic Grasp (MoP Affliction)
-- Priest
AddSpellTicks(15407, 3)  -- Mind Flay
AddSpellTicks(47540, 3)  -- Penance (MoP baseline ID)
AddSpellTicks(48045, 5)  -- Mind Sear (MoP baseline ID)
AddSpellTicks(64843, 4)  -- Divine Hymn
AddSpellTicks(64901, 4)  -- Hymn of Hope
-- Hunter
AddSpellTicks(1510, 6)   -- Volley
-- Druid
AddSpellTicks(740, 4)    -- Tranquility
AddSpellTicks(16914, 10) -- Hurricane
-- Mage
AddSpellTicks(5143, 5)   -- Arcane Missiles (MoP is 5 ticks baseline)
AddSpellTicks(10, 8)     -- Blizzard
-- Monk (Added for MoP!)
AddSpellTicks(115175, 4) -- Soothing Mist
AddSpellTicks(113656, 4) -- Fists of Fury

CastBarDFMixin = {}

function CastBarDFMixin:OnLoad(unit)
    self.unit = unit
    self.tickTable = ChannelTicks
    self:AddTicks(15)
    self:SetPrecision(1)
    self:SetCompactLayout(true)

    self.showTicks = true
    self.casting = false
    self.channeling = false

    if self.BorderShield then
        self.BorderShield:ClearAllPoints()
        self.BorderShield:SetPoint('CENTER', self.Icon, 'CENTER', 0, -2.25)
    end

    if self.TextCompact and self.CastTimeTextCompact then
        self.TextCompact:SetPoint('RIGHT', self.CastTimeTextCompact, 'LEFT', -2, 0)
    end

    -- Icon border (CreateMaskTexture not available in MoP Classic either)
    if self.Icon then
        local border = self:CreateTexture(nil, 'OVERLAY')
        border:SetPoint('TOPLEFT', self.Icon, 'TOPLEFT', 0, 0)
        border:SetPoint('BOTTOMRIGHT', self.Icon, 'BOTTOMRIGHT', 0, 0)
        border:SetTexture(addonPath .. 'uiactionbar2x')
        border:SetTexCoord(0.701171875, 0.880859375, 0.31689453125, 0.36083984375)
        self.Icon.Border = border
    end

    -- Register events
    if unit == "player" then
        self:RegisterEvent("UNIT_SPELLCAST_START")
        self:RegisterEvent("UNIT_SPELLCAST_STOP")
        self:RegisterEvent("UNIT_SPELLCAST_FAILED")
        self:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
        self:RegisterEvent("UNIT_SPELLCAST_DELAYED")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
    elseif unit == "target" then
        self:RegisterEvent("UNIT_SPELLCAST_START")
        self:RegisterEvent("UNIT_SPELLCAST_STOP")
        self:RegisterEvent("UNIT_SPELLCAST_FAILED")
        self:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
        self:RegisterEvent("UNIT_SPELLCAST_DELAYED")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
        self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE")
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
    end
end

function CastBarDFMixin:OnEvent(event, ...)
    local unit = ...

    if event == "PLAYER_ENTERING_WORLD" then
        local nameChannel = UnitChannelInfo(self.unit)
        local nameSpell   = UnitCastingInfo(self.unit)
        if nameChannel then
            event = "UNIT_SPELLCAST_CHANNEL_START"
            unit  = self.unit
        elseif nameSpell then
            event = "UNIT_SPELLCAST_START"
            unit  = self.unit
        else
            self:FinishSpell()
            return
        end
    end

    if event == "PLAYER_TARGET_CHANGED" then
        if not UnitExists("target") then
            self:FinishSpell()
            return
        end
        local nameChannel = UnitChannelInfo("target")
        local nameSpell   = UnitCastingInfo("target")
        if nameChannel then
            event = "UNIT_SPELLCAST_CHANNEL_START"
            unit  = "target"
        elseif nameSpell then
            event = "UNIT_SPELLCAST_START"
            unit  = "target"
        else
            self:FinishSpell()
            return
        end
    end

    if unit ~= self.unit then return end

    -- MoP Return signatures:
    -- UnitCastingInfo: name, text, texture, startTime, endTime, isTradeSkill, castID, notInterruptible, spellID
    -- UnitChannelInfo: name, text, texture, startTime, endTime, isTradeSkill, notInterruptible, spellID
    if event == "UNIT_SPELLCAST_START" then
        local name, text, texture, startTime, endTime, isTradeSkill, castID, notInterruptible = UnitCastingInfo(unit)
        if name then
            self:StartCast(name, text, texture, startTime, endTime, isTradeSkill, notInterruptible, false)
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
        local name, text, texture, startTime, endTime, isTradeSkill, notInterruptible = UnitChannelInfo(unit)
        if name then
            self:StartCast(name, text, texture, startTime, endTime, isTradeSkill, notInterruptible, true)
        end
    elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or
           event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        self:FinishSpell()
    elseif event == "UNIT_SPELLCAST_DELAYED" then
        local name, _, _, startTime, endTime = UnitCastingInfo(unit)
        if name and self.casting then
            self.value    = GetTime() - (startTime / 1000)
            self.maxValue = (endTime - startTime) / 1000
            self:SetMinMaxValues(0, self.maxValue)
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        local name, _, _, startTime, endTime = UnitChannelInfo(unit)
        if name and self.channeling then
            self.value    = (endTime / 1000) - GetTime()
            self.maxValue = (endTime - startTime) / 1000
            self:SetMinMaxValues(0, self.maxValue)
        end
    end
end

function CastBarDFMixin:OnUpdate(elapsed)
    if self.casting then
        self.value = self.value + elapsed
        if self.value >= self.maxValue then
            self:SetValue(self.maxValue)
            self:FinishSpell()
            return
        end
    elseif self.channeling then
        self.value = self.value - elapsed
        if self.value <= 0 then
            self:SetValue(0)
            self:FinishSpell()
            return
        end
    else
        return
    end

    self:SetValue(self.value)
    self:UpdateCastTimeText()
    if self.Spark then
        local pos = (self.value / self.maxValue) * self:GetWidth()
        if not self._lastSparkPos or math.abs(pos - self._lastSparkPos) >= 0.5 then
            self.Spark:SetPoint("CENTER", self, "LEFT", pos, 0)
            self._lastSparkPos = pos
        end
    end
end

function CastBarDFMixin:StartCast(name, text, texture, startTime, endTime, isTradeSkill, notInterruptible, isChannel)
    self._lastSparkPos    = nil
    self._lastCastTimeText = nil

    if isTradeSkill then
        self:SetStatusBarTexture(craftingRef)
    elseif isChannel then
        self:SetStatusBarTexture(channelRef)
    else
        self:SetStatusBarTexture(standardRef)
    end

    if notInterruptible and not isTradeSkill then
        self:GetStatusBarTexture():SetDesaturated(true)
    else
        self:GetStatusBarTexture():SetDesaturated(false)
    end

    self:ShowSpark()
    self:HideAllTicks()

    if isChannel then
        self.value    = (endTime / 1000) - GetTime()
        self.maxValue = (endTime - startTime) / 1000
        self.channeling = true
        self.casting    = false

        local tickCount = self:GetTickCount(name)
        if tickCount > 0 then
            local tickDelta = self:GetWidth() / tickCount
            for i = 1, tickCount - 1 do
                if self.ticks[i] then
                    self.ticks[i]:Show()
                    self.ticks[i]:SetPoint('CENTER', self, 'LEFT', i * tickDelta, 0)
                    self.ticks[i]:SetHeight(self:GetHeight() + 8)
                end
            end
        end
    else
        self.value    = GetTime() - (startTime / 1000)
        self.maxValue = (endTime - startTime) / 1000
        self.casting    = true
        self.channeling = false
    end

    self:SetMinMaxValues(0, self.maxValue)
    self:SetValue(self.value)

    if self.Text then
        self.Text:SetText(text or name)
        if self.TextCompact then
            self.TextCompact:SetText(text or name)
        end
    end

    if self.Icon then
        self.Icon:SetTexture(texture)
        self.Icon:SetShown(self.showIcon or false)
        if self.Icon.Border then
            self.Icon.Border:SetShown(self.showIcon or false)
        end
    end

    if self.BorderShield then
        self.BorderShield:SetShown(notInterruptible == true)
    end

    self:SetAlpha(1.0)
    
    self:Show()
    self:UpdateCastTimeText()
end

function CastBarDFMixin:FinishSpell()
    if self.maxValue and self.casting then
        self:SetValue(self.maxValue)
    end
    self:HideSpark()
    self.casting    = false
    self.channeling = false
    self._lastSparkPos    = nil
    self._lastCastTimeText = nil
    
    -- REMOVED retail EditMode hook from frame hiding logic
    self:Hide()
end

function CastBarDFMixin:ShowSpark()
    if self.Spark then
        self.Spark:Show()
        self.Spark:SetSize(6, self:GetHeight() + 8)
    end
end

function CastBarDFMixin:HideSpark()
    if self.Spark then
        self.Spark:Hide()
    end
end

function CastBarDFMixin:UpdateCastTimeText()
    if not self.CastTimeTextCompact then return end

    local seconds = 0
    if self.casting then
        seconds = math.max(0, self.maxValue - self.value)
    elseif self.channeling then
        seconds = math.max(0, self.value)
    end

    local text = string.format('%.' .. self.preci .. 'f', seconds) .. 's'

    if text ~= self._lastCastTimeText then
        self.CastTimeTextCompact:SetText(text)
        self._lastCastTimeText = text
    end
end

function CastBarDFMixin:SetPrecision(preci)
    self.preci = preci
end

function CastBarDFMixin:SetCompactLayout(bCompact)
    self.compactLayout = bCompact
    if self.Text and self.TextCompact then
        if self.compactLayout then
            self.Text:SetShown(false)
            self.TextCompact:SetShown(true)
        else
            self.Text:SetShown(true)
            self.TextCompact:SetShown(false)
        end
    end
end

function CastBarDFMixin:SetIconShown(bShown)
    if self.Icon then
        self.showIcon = bShown
        self.Icon:SetShown(self.showIcon)
        if self.Icon.Border then
            self.Icon.Border:SetShown(self.showIcon)
        end
    end
end

function CastBarDFMixin:AddTicks(count)
    if not self.ticks then
        local ticks = {}
        for i = 1, count do
            local tick = self:CreateTexture(nil, 'OVERLAY')
            tick:SetTexture(addonPath .. 'uicastingbar2x')
            tick:SetTexCoord(0.076171875, 0.0859375, 0.796875, 0.9140625)
            tick:SetVertexColor(0, 0, 0, 0.69)
            tick:SetSize(6, 28)
            tick:SetPoint('CENTER', self, 'LEFT', 320 / 2, 0)
            tick:Hide()
            ticks[i] = tick
        end
        self.ticks = ticks
    end
end

function CastBarDFMixin:HideAllTicks()
    if self.ticks then
        for _, tick in pairs(self.ticks) do
            tick:Hide()
        end
    end
end

function CastBarDFMixin:GetTickCount(spell)
    if not self.showTicks then return 0 end
    return self.tickTable[spell] or 0
end

function CastBarDFMixin:SetShowTicks(showTicks)
    self.showTicks = showTicks
end

-- Replaced Retail EditMode system with a standard Classic Slash Command unlock toggle
function CastBarDFMixin:SetupEditModeMovable()
    self:SetMovable(true)
    self:SetClampedToScreen(true)
    self:RegisterForDrag("LeftButton")

    local highlight = CreateFrame("Frame", nil, self)
    highlight:SetAllPoints(self)
    highlight:Hide()
    local highlightTex = highlight:CreateTexture(nil, "OVERLAY")
    highlightTex:SetAllPoints(highlight)
    highlightTex:SetTexture("Interface\\Buttons\\WHITE8X8")
    highlightTex:SetVertexColor(0.4, 0.8, 1.0, 0.25)
    local label = highlight:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("TOP", highlight, "BOTTOM", 0, -4)
    label:SetText("Cast Bar (Drag Me)")
    self.EditModeHighlight = highlight

    self:HookScript("OnDragStart", function(s) s:StartMoving() end)
    self:HookScript("OnDragStop", function(s)
        s:StopMovingOrSizing()
        local point, _, relativePoint, x, y = s:GetPoint()
        CastBar_TBCDB = CastBar_TBCDB or {}
        CastBar_TBCDB.playerBarPoint = { point = point, relativePoint = relativePoint, x = x, y = y }
    end)

    -- Create slash command to unlock the bar: type /cb unlock or /cb lock
    SLASH_CASTBARMOP1 = "/cb"
    SLASH_CASTBARMOP2 = "/castbar"
    SlashCmdList["CASTBARMOP"] = function(msg)
        if msg == "unlock" then
            self:EnableMouse(true)
            self:SetMinMaxValues(0, 1)
            self:SetValue(0.5)
            if self.TextCompact then self.TextCompact:SetText("Spell Name (Unlocked)") end
            if self.CastTimeTextCompact then self.CastTimeTextCompact:SetText("1.5s") end
            self:SetAlpha(1.0)
            self:Show()
            self.EditModeHighlight:Show()
            print("Castbar UNLOCKED. Drag to move.")
        else
            self:EnableMouse(false)
            self.EditModeHighlight:Hide()
            if not self.casting and not self.channeling then
                self:Hide()
            end
            print("Castbar LOCKED.")
        end
    end
end

-- ---------------------------------------------------------------
-- Target Cast Bar Linker (Smart Buff & Icon Alignment)
-- ---------------------------------------------------------------
local function AnchorTargetCastbar()
    local targetBar
    -- Look for the custom target cast bar frame
    for _, frame in ipairs({_G["CastBar_TBCTarget"], _G["CastBarDFTarget"], _G["TargetCastBar"]}) do
        if frame and frame.unit == "target" then
            targetBar = frame
            break
        end
    end
    
    if not targetBar then
        local f = EnumerateFrames()
        while f do
            if f.unit == "target" and f.StartCast and f.FinishSpell then
                targetBar = f
                break
            end
            f = EnumerateFrames(f)
        end
    end

    if targetBar then
        -- 1. HORIZONTAL ALIGNMENT (Moves the bar right to clear the icon)
        -- Change 25 to a higher or lower number to align it precisely with your layout
        local xOffset = 25 
        
        -- 2. VERTICAL ALIGNMENT (Clears the target aura frames)
        local auraRows = TargetFrame.auraRows or 0
        local yOffset = -5
        
        if auraRows > 0 then
            -- Push down further per row of buffs (approx 34 pixels per row)
            yOffset = -12 - (auraRows * 34)
        else
            -- Base position when there are no buffs/debuffs
            yOffset = -8 
        end

        targetBar:ClearAllPoints()
        targetBar:SetPoint("TOPLEFT", TargetFrameManaBar, "BOTTOMLEFT", xOffset, yOffset)
        return targetBar
    end
end

-- Force it to anchor and recalculate anytime buffs or targets change
local anchorTracker = CreateFrame("Frame")
anchorTracker:RegisterEvent("PLAYER_TARGET_CHANGED")
anchorTracker:RegisterEvent("UNIT_SPELLCAST_START")
anchorTracker:RegisterEvent("UNIT_AURA")
anchorTracker:SetScript("OnEvent", function(self, event, unit)
    if event == "PLAYER_TARGET_CHANGED" or unit == "target" then
        C_Timer.After(0.01, function()
            local targetBar = AnchorTargetCastbar()
            
            -- Secure it so the castbar addon's internal scripts don't pull it away
            if targetBar and not targetBar.isAnchoredByUFT then
                hooksecurefunc(targetBar, "SetPoint", function(self, point, relativeTo)
                    if relativeTo ~= TargetFrameManaBar then
                        AnchorTargetCastbar()
                    end
                end)
                targetBar.isAnchoredByUFT = true
            end
        end)
    end
end)
