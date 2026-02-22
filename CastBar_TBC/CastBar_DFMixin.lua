-- DragonflightUI-style Castbar Mixin for Classic Anniversary
-- Using EVENT-BASED system (not polling)

local addonPath = "Interface\\AddOns\\CastBar_TBC\\Textures\\"

-- Texture references
local standardRef = addonPath .. "CastingBarStandard2"
local craftingRef = addonPath .. "CastingBarCrafting2"
local channelRef  = addonPath .. "CastingBarChannel"

-- Channel ticks table (lookup by spell name only)
local ChannelTicks = {}

local function AddSpellTicks(spellID, ticks)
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
-- Priest
AddSpellTicks(15407, 3)  -- Mind Flay
AddSpellTicks(402174, 2) -- Penance (SoD)
AddSpellTicks(413259, 2) -- Mind Sear (SoD)
-- Hunter
AddSpellTicks(1510, 6)   -- Volley
-- Druid
AddSpellTicks(740, 4)    -- Tranquility
AddSpellTicks(16914, 10) -- Hurricane
-- Mage
AddSpellTicks(5143, 3)   -- Arcane Missiles Rank 1
AddSpellTicks(5144, 4)   -- Arcane Missiles Rank 2
AddSpellTicks(5145, 5)   -- Arcane Missiles
AddSpellTicks(10, 8)     -- Blizzard
AddSpellTicks(401417, 3) -- Regeneration (SoD)
AddSpellTicks(412510, 3) -- Mass Regeneration (SoD)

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

    -- Icon border (CreateMaskTexture not available in Classic)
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
        local name, text, texture, startTime, endTime = UnitCastingInfo(unit)
        if name and self.casting then
            self.value    = GetTime() - (startTime / 1000)
            self.maxValue = (endTime - startTime) / 1000
            self:SetMinMaxValues(0, self.maxValue)
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        local name, text, texture, startTime, endTime = UnitChannelInfo(unit)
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
    -- Reset per-cast caches
    self._lastSparkPos    = nil
    self._lastCastTimeText = nil

    if isTradeSkill then
        self:SetStatusBarTexture(craftingRef)
    elseif isChannel then
        self:SetStatusBarTexture(channelRef)
    else
        self:SetStatusBarTexture(standardRef)
    end

    -- Classic-compatible desaturation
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
                self.ticks[i]:Show()
                self.ticks[i]:SetPoint('CENTER', self, 'LEFT', i * tickDelta, 0)
                self.ticks[i]:SetHeight(self:GetHeight() + 8)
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

-- Edit Mode integration (uses Blizzard's EditModeSystemMixin directly)

function CastBarDFMixin:RegisterWithEditMode()
    if not EditModeManagerFrame or not Enum or not Enum.EditModeSystem then return end

    -- Selection child frame is required by EditModeSystemMixin
    local selection = CreateFrame("Frame", nil, self, "EditModeSystemSelectionTemplate")
    selection:SetAllPoints(self)
    selection:Hide()
    self.Selection = selection

    -- Required Edit Mode properties
    self.system          = Enum.EditModeSystem.CastBar
    self.systemNameString = "HUD_EDIT_MODE_CAST_BAR_LABEL"
    self.defaultHideSelection = true
    self.snappedFrames   = {}
    self.downKeys        = {}

    -- Stub so ApplySystemAnchor knows we are not a UIParent managed frame
    self.GetManagedFrameContainer = function() return nil end

    -- Copy all of EditModeSystemMixin (skip OnSystemLoad — we handle registration manually)
    for k, v in pairs(EditModeSystemMixin) do
        if k ~= "OnSystemLoad" then
            self[k] = v
        end
    end

    -- Replicate what OnSystemLoad does: override SetScale/SetPoint/ClearAllPoints/visibility
    self.SetScaleBase     = self.SetScale;  self.SetScale     = EditModeSystemMixin.SetScaleOverride
    self.SetPointBase     = self.SetPoint;  self.SetPoint     = EditModeSystemMixin.SetPointOverride
    self.ClearAllPointsBase = self.ClearAllPoints; self.ClearAllPoints = EditModeSystemMixin.ClearAllPointsOverride
    self.SetShownBase     = self.SetShown;  self.SetShown     = EditModeSystemMixin.SetShownOverride
    self.HideBase         = self.Hide;      self.Hide         = EditModeSystemMixin.HideOverride

    -- Setting display info and selection back-reference
    self.settingDisplayInfoMap = EditModeSettingDisplayInfoManager:GetSystemSettingDisplayInfoMap(self.system)
    self.settingsDialogAnchor  = AnchorUtil.CreateAnchor("LEFT", UIParent, "CENTER", 100)
    selection:SetSystem(self)

    -- Override: guard against nil systemInfo / anchorInfo, skip PlayerFrame_AttachCastBar logic.
    -- When anchorInfo is nil (bar never moved from default) we leave positioning to
    -- OnAnyEditModeSystemAnchorChanged which runs after ALL frames are settled.
    self.ApplySystemAnchor = function(s)
        if not s.systemInfo then return end
        if not s.systemInfo.anchorInfo then return end
        EditModeSystemMixin.ApplySystemAnchor(s)
    end

    -- Called after every frame in registeredSystemFrames has applied its anchor.
    -- Use it to sync our default position to wherever PlayerCastingBarFrame settled,
    -- so the bar starts at the Blizzard default location instead of the XML fallback.
    self.OnAnyEditModeSystemAnchorChanged = function(s)
        if s.systemInfo and s.systemInfo.isInDefaultPosition and PlayerCastingBarFrame then
            local point, relativeTo, relativePoint, x, y = PlayerCastingBarFrame:GetPoint()
            if point then
                s:ClearAllPointsBase()
                s:SetPointBase(point, relativeTo, relativePoint, x, y)
            end
        end
    end

    -- Override: position/scale without PlayerFrame_AttachCastBar logic
    self.UpdateSystemSetting = function(s, setting, entireSystemUpdate)
        if not s.systemInfo then return end
        EditModeSystemMixin.UpdateSystemSetting(s, setting, entireSystemUpdate)
        if not s:IsSettingDirty(setting) then return end
        if setting == Enum.EditModeCastBarSetting.BarSize then
            s:SetScaleBase(s:GetSettingValue(Enum.EditModeCastBarSetting.BarSize) / 100)
        elseif setting == Enum.EditModeCastBarSetting.ShowCastTime then
            if s.CastTimeTextCompact then
                s.CastTimeTextCompact:SetShown(s:GetSettingValueBool(Enum.EditModeCastBarSetting.ShowCastTime))
            end
        end
        -- LockToPlayerFrame: intentionally a no-op for this bar
        s:ClearDirtySetting(setting)
    end

    -- Override: hide bar when leaving Edit Mode (unless actively casting)
    self.OnEditModeExit = function(s)
        EditModeSystemMixin.OnEditModeExit(s)
        if not s.casting and not s.channeling then
            s:Hide()
        end
    end

    -- Hide the LockToPlayerFrame slider from the settings dialog
    self.ShouldShowSetting = function(s, setting)
        if not EditModeSystemMixin.ShouldShowSetting(s, setting) then return false end
        if setting == Enum.EditModeCastBarSetting.LockToPlayerFrame then return false end
        return true
    end
end
