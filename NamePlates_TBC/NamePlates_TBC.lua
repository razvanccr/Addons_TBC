-- NamePlates_TBC v5.0.0
-- MidnightNameplates-inspired nameplates, standalone (no D4Lib dependency)
-- No class coloring for enemies - uses UnitSelectionColor for bar color

local ADDON_VERSION = "5.0.0"

---------------------------------------------------------------------------
-- Media paths (uses NamePlates_TBC media)
---------------------------------------------------------------------------
local MEDIA     = "Interface\\AddOns\\NamePlates_TBC\\media\\"
local BAR_FILL   = MEDIA .. "bar-fill"
local BAR_BG     = MEDIA .. "bar-bg"
local BAR_BORDER = MEDIA .. "bar-border"
local BAR_MASK   = MEDIA .. "bar-mask"
local BAR_TARGET = MEDIA .. "bar-target"
local BAR_1      = MEDIA .. "bar1"
local ARROW_L    = MEDIA .. "arrowright"
local ARROW_R    = MEDIA .. "arrowleft"

-- Dragonflight cast bar textures
local CB_DIR         = MEDIA .. "Castbar\\"
local CB_FILL        = CB_DIR .. "CastingBarStandard2"
local CB_CHANNEL     = CB_DIR .. "CastingBarChannel"
local CB_BG          = CB_DIR .. "CastingBarBackground2"
local CB_FRAME       = CB_DIR .. "CastingBarFrame2"
local CB_MASK        = CB_DIR .. "CastingBarMask"
local CB_SPARK       = CB_DIR .. "CastingBarSpark"
local CB_INTERRUPTED = CB_DIR .. "CastingBarInterrupted2"

-- Shared CastBar_TBC spritesheet for matching visual style
local CB_CBTBC       = "Interface\\AddOns\\CastBar_TBC\\Textures\\"
local CB_SPRITESHEET = CB_CBTBC .. "uicastingbar2x"

---------------------------------------------------------------------------
-- Font size presets
---------------------------------------------------------------------------
local fontSizes = {
    [1]  = "SystemFont_Tiny2",
    [2]  = "SystemFont_Tiny",
    [3]  = "SystemFont_Small",
    [4]  = "SystemFont_Small2",
    [5]  = "SystemFont_Med1",
    [6]  = "SystemFont_Med2",
    [7]  = "SystemFont_Med3",
    [8]  = "SystemFont_Large",
    [9]  = "SystemFont_Huge2",
    [10] = "SystemFont_Huge4",
}

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local NAME            = true
local DEBUFFS         = true
local onlyPlayerDebuffs = true
local widthBars       = {}
local heightBars      = {}
local powerHeightBars = {}
local textObjects     = {}
local oldTarget       = nil
local hookedUnitFrames = {}
local ellipsis        = "..."

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function RGBToHex(r, g, b)
    return string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
end

local function SetFontObj(element, size)
    if fontSizes[size] then
        element:SetFontObject(fontSizes[size])
    end
end

local function UpdateAllFontObjects(size)
    for _, v in pairs(textObjects) do
        SetFontObj(v, size)
    end
end

local function FormatTime(sec)
    if sec >= 60 then
        return string.format("%dm", math.floor(sec / 60))
    else
        return string.format("%d", sec)
    end
end

local function TruncateToPixelWidth(fontstring, text, maxWidth)
    if not text or text == "" then return "" end
    fontstring:SetText(ellipsis)
    local ellipsisWidth = fontstring:GetStringWidth()
    fontstring:SetText("100%")
    local percentWidth = fontstring:GetStringWidth()
    fontstring:SetText(text)
    local maxTextWidth = maxWidth - ellipsisWidth - percentWidth
    if fontstring:GetStringWidth() <= maxTextWidth then return text end
    local truncatedText = text
    for i = string.len(text), 1, -1 do
        local sub = string.sub(text, 1, i)
        fontstring:SetText(sub)
        if fontstring:GetStringWidth() <= maxTextWidth then
            truncatedText = sub .. ellipsis
            break
        end
    end
    return truncatedText
end

---------------------------------------------------------------------------
-- Frame creation helpers
---------------------------------------------------------------------------
local function AddFrameBar(parent, name, w, h, level)
    if parent[name] ~= nil then return end
    parent[name] = CreateFrame("Frame", name, parent)
    parent[name]:SetPoint("CENTER", parent, "CENTER", 0, 0)
    parent[name]:SetSize(w, h)
    parent[name]:SetFrameLevel(level)
end

local function AddStatusBar(parent, name, w, h, level)
    if parent[name] ~= nil then return end
    parent[name] = CreateFrame("StatusBar", name, parent)
    parent[name]:SetPoint("CENTER", parent, "CENTER", 0, 0)
    parent[name]:SetSize(w, h)
    parent[name]:SetFrameLevel(level)
end

local function AddFontString(parent, name, w, h, r, g, b, fontSize, layer, template)
    if parent[name] ~= nil then return end
    parent[name] = parent:CreateFontString(name, layer, template)
    parent[name]:SetSize(w, h)
    parent[name]:SetTextColor(r, g, b)
    parent[name]:SetText("")
    if template == "GameFontNormal" then
        SetFontObj(parent[name], NPTBC_DB["FONTSIZE"])
        textObjects[parent[name]] = parent[name]
    end
    parent[name]:SetShadowColor(0, 0, 0, 1)
    parent[name]:SetShadowOffset(2, -2)
end

local function AddTexture(parent, name, texture, layer, sublevel)
    if parent[name] ~= nil then return end
    parent[name] = parent:CreateTexture(name, layer)
    parent[name]:SetTexture(texture)
    parent[name]:SetAllPoints(parent)
    parent[name]:SetDrawLayer(layer, sublevel)
end

---------------------------------------------------------------------------
-- Hide default Blizzard nameplate UnitFrame
---------------------------------------------------------------------------
local function HideDefault(plate)
    if plate == nil then return end
    if plate.UnitFrame == nil then return end
    local uf = plate.UnitFrame
    uf:Hide()
    uf:SetAlpha(0)
    if ClassNameplateManaBarFrame then
        ClassNameplateManaBarFrame:Hide()
        ClassNameplateManaBarFrame:SetAlpha(0)
    end
    if not hookedUnitFrames[uf] then
        hookedUnitFrames[uf] = true
        local locked = false
        hooksecurefunc(uf, "Show", function(self)
            if locked or self:IsForbidden() then return end
            locked = true
            self:Hide()
            locked = false
        end)
        hooksecurefunc(uf, "SetAlpha", function(self)
            if locked or self:IsForbidden() then return end
            locked = true
            self:SetAlpha(0)
            locked = false
        end)
    end
end

---------------------------------------------------------------------------
-- Update: name + level
---------------------------------------------------------------------------
local function SetName(plate, unit)
    local u = unit or plate.namePlateUnitToken
    if u == nil then return end
    -- FIX: guard before accessing .TEXT to avoid nil crash
    if not plate.NPTBC_NAME or not plate.NPTBC_NAME.TEXT then return end
    local name = UnitName(u) or "?"
    local text = name
    if NPTBC_DB["SHOWLEVEL"] then
        local level = UnitLevel(u)
        if level ~= nil then
            local color = GetQuestDifficultyColor(level)
            if level == -1 then
                level = "??"
                color.r, color.g, color.b = 1, 0, 0
            end
            text = string.format("[%s%s|r] %s", RGBToHex(color.r, color.g, color.b), level, name)
        end
    end
    local n = TruncateToPixelWidth(plate.NPTBC_NAME.TEXT, text, NPTBC_DB["BARWIDTH"])
    plate.NPTBC_NAME.TEXT:SetText(n)
    local _, fs = plate.NPTBC_NAME.TEXT:GetFont()
    if fs then
        plate.NPTBC_NAME:SetHeight(fs)
    end
end

---------------------------------------------------------------------------
-- Update: raid icon
---------------------------------------------------------------------------
local function UpdateRaidIcon(plate, unit)
    local u = unit or plate.namePlateUnitToken
    -- FIX: cache GetRaidTargetIndex result instead of calling twice
    local idx = GetRaidTargetIndex(u)
    if idx then
        plate.RAID.Icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. idx)
    else
        plate.RAID.Icon:SetTexture("")
    end
end

---------------------------------------------------------------------------
-- Update: target arrows
---------------------------------------------------------------------------
local function UpdateArrows(plate)
    if not NPTBC_DB["TARGETARROWS"] then
        plate.NPTBC_TARGET.IconL:Hide()
        plate.NPTBC_TARGET.IconR:Hide()
    else
        plate.NPTBC_TARGET.IconL:Show()
        plate.NPTBC_TARGET.IconR:Show()
    end
end

---------------------------------------------------------------------------
-- Update: target highlight
---------------------------------------------------------------------------
local function UpdateTarget(plate, unit, event)
    -- FIX: removed dead nil checks (unit was already used above, plate checked by callers)
    if not UnitIsUnit(unit, "target") then
        plate.NPTBC_TARGET:Hide()
        UpdateArrows(plate)
        return
    end
    if oldTarget and oldTarget.NPTBC_TARGET then
        oldTarget.NPTBC_TARGET:Hide()
        UpdateArrows(oldTarget)
    end
    plate.NPTBC_TARGET:Show()
    UpdateArrows(plate)
    oldTarget = plate
end

---------------------------------------------------------------------------
-- Update: debuffs
---------------------------------------------------------------------------
local function UpdateDebuffs(plate, unit)
    if not plate or not plate.NPTBC_DEBUFFS then return end
    local frame = plate.NPTBC_DEBUFFS
    for _, icon in ipairs(frame.icons) do
        icon:SetScript("OnUpdate", nil)
        icon:Hide()
    end

    local shown = 0
    local index = 1
    repeat
        local aura = C_UnitAuras.GetAuraDataByIndex(unit, index, "HARMFUL")
        if not aura then break end
        if ((not onlyPlayerDebuffs) or (aura.sourceUnit == "player")) and aura.expirationTime > 0 then
            shown = shown + 1
            if shown > NPTBC_DB["MAXDEBUFFS"] then break end
            local icon = frame.icons[shown]
            if not icon then
                icon = CreateFrame("Frame", nil, frame)
                icon:SetSize(16, 16)
                icon.texture = icon:CreateTexture(nil, "ARTWORK")
                icon.texture:SetAllPoints(true)
                icon.texture:SetTexture(136243)
                icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
                icon.cooldown:SetAllPoints(true)
                icon.cooldown:SetDrawEdge(false)
                icon.cooldown:SetReverse(true)
                icon.cooldown:SetHideCountdownNumbers(true)
                icon.text = icon:CreateFontString(nil, "OVERLAY", "GameFontNormalTiny")
                icon.text:SetPoint("CENTER", icon, "CENTER", 0, 0)
                icon.text:SetTextColor(1, 1, 1)
                icon.amount = icon:CreateFontString(nil, "OVERLAY", "GameFontNormalTiny")
                icon.amount:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
                icon.amount:SetTextColor(1, 1, 1)
                icon:ClearAllPoints()
                if shown == 1 then
                    icon:SetPoint("LEFT", frame, "LEFT", 0, 0)
                else
                    icon:SetPoint("LEFT", frame.icons[shown - 1], "RIGHT", 2, 0)
                end
                frame.icons[shown] = icon
            end
            icon.cooldown:SetCooldown(aura.expirationTime - aura.duration, aura.duration)
            icon.texture:SetTexture(aura.icon)
            icon.amount:SetText(aura.applications > 0 and aura.applications or "")
            icon.expirationTime = aura.expirationTime
            icon:Show()
            icon:SetScript("OnUpdate", function(self)
                if not self.expirationTime then return end
                local remain = self.expirationTime - GetTime()
                if remain >= 0 then
                    self.text:SetText(FormatTime(remain))
                else
                    self:SetScript("OnUpdate", nil)
                    self:Hide()
                end
            end)
        end
        index = index + 1
    until not aura
end

---------------------------------------------------------------------------
-- Update: bar color (UnitSelectionColor, NO class coloring)
---------------------------------------------------------------------------
local function UpdateStatusColor(plate, unit)
    if UnitIsTapDenied(unit) then
        plate.NPTBC_HP:SetStatusBarColor(0.75, 0.75, 0.75, 1)
    elseif UnitSelectionColor then
        local r, g, b = UnitSelectionColor(unit)
        plate.NPTBC_HP:SetStatusBarColor(r, g, b, 1)
    end
end

---------------------------------------------------------------------------
-- Update: health
---------------------------------------------------------------------------
local function UpdateHealth(plate, unit)
    UpdateStatusColor(plate, unit)
    local hp, max = UnitHealth(unit), UnitHealthMax(unit)
    if max == nil or max <= 0 then
        plate.NPTBC_HP.NPTBC_HP_BR:Hide()
        plate.NPTBC_HP:Hide()
        plate.NPTBC_HPTEXT.TEXT_CUR:SetText("")
        plate.NPTBC_HPTEXT.TEXT_PER:SetText("")
        return
    end
    plate.NPTBC_HP:SetMinMaxValues(0, max)
    plate.NPTBC_HP:SetValue(hp)
    plate.NPTBC_HPTEXT.TEXT_PER:SetText(string.format("%0.0f%%", hp / max * 100))
    local _, fs = plate.NPTBC_HPTEXT.TEXT_PER:GetFont()
    if fs then
        plate.NPTBC_HPTEXT:SetHeight(fs)
    end
    plate.NPTBC_HP.NPTBC_HP_BR:Show()
    plate.NPTBC_HP:Show()
end

---------------------------------------------------------------------------
-- Power bar: show / hide
---------------------------------------------------------------------------
local function ShowPowerBar(plate)
    if plate == nil then return end
    if plate.NPTBC == nil then return end
    plate.NPTBC_PO:SetAlpha(1)
    -- Don't restore height while cast bar is visible (cast hides the power bar)
    if not (plate.NPTBC_CB and plate.NPTBC_CB:IsShown()) then
        plate.NPTBC_PO:SetHeight(NPTBC_DB["POWERBARHEIGHT"])
    end
end

local function HidePowerBar(plate)
    if plate == nil then return end
    if plate.NPTBC == nil then return end
    plate.NPTBC_PO:SetAlpha(0)
    plate.NPTBC_PO:SetHeight(0)
    plate.NPTBC_PO.NPTBC_POTEXT.TEXT_CUR:SetText("")
    plate.NPTBC_PO.NPTBC_POTEXT.TEXT_PER:SetText("")
end

---------------------------------------------------------------------------
-- Update: power
---------------------------------------------------------------------------
local function UpdatePower(plate, unit)
    if not NPTBC_DB["POWERBAR"] or UnitCanAttack("player", unit) then
        HidePowerBar(plate)
        return
    end
    local _, powerToken = UnitPowerType(unit)
    if powerToken then
        local color = PowerBarColor[powerToken]
        if color then
            plate.NPTBC_PO:SetStatusBarColor(color.r, color.g, color.b, 1)
        end
    end
    local po, max = UnitPower(unit), UnitPowerMax(unit)
    if max == nil or max <= 0 then
        HidePowerBar(plate)
        return
    end
    plate.NPTBC_PO:SetMinMaxValues(0, max)
    plate.NPTBC_PO:SetValue(po)
    plate.NPTBC_PO.NPTBC_POTEXT.TEXT_CUR:SetText(string.format("%d", po))
    plate.NPTBC_PO.NPTBC_POTEXT.TEXT_PER:SetText(string.format("%0.0f%%", po / max * 100))
    ShowPowerBar(plate)
end

---------------------------------------------------------------------------
-- Cast bar: hide / start / show  (HideCastBar must be defined first)
---------------------------------------------------------------------------
local function HideCastBar(plate)
    if plate == nil then return end
    if plate.NPTBC == nil then return end
    if plate.NPTBC_CB then
        local cb = plate.NPTBC_CB
        cb.NPTBC_CBTEXT.TEXT_CUR:SetText("")
        cb.NPTBC_CBTEXT.TEXT_NAME:SetText("")
        if cb.Spark then cb.Spark:Hide() end
        if cb.Icon then cb.Icon:Hide() end
        cb.interruptTime = nil
        cb.casting    = false
        cb.channeling = false
        cb._pollTimer = 0
        cb:GetStatusBarTexture():SetDesaturated(false)
        cb:Hide()
        -- Only restore power bar for friendly units (not enemies)
        if NPTBC_DB["POWERBAR"] and plate.NPTBC_PO then
            local u = cb.unit
            if u and not UnitCanAttack("player", u) then
                ShowPowerBar(plate)
            end
        end
    end
end

-- StartCastBar: mirrors CastBarDFMixin:StartCast — elapsed-based, channel drains.
-- spellID_hint: spellID from event args, used as fallback if UnitCastingInfo returns nil
-- (UnitCastingInfo is unreliable for enemy nameplate units in TBC Anniversary)
local function StartCastBar(plate, unit, spellID_hint)
    if plate == nil or plate.NPTBC == nil then return end
    local cb = plate.NPTBC_CB
    if not cb then return end

    local name, texture, castValue, maxValue, notInterruptible, isChannel

    -- Try channel info first
    local cn, _, ct, cs, ce, _, cni = UnitChannelInfo(unit)
    if cn and cs and ce and ce > cs then
        name = cn; texture = ct; notInterruptible = cni; isChannel = true
        maxValue  = (ce - cs) / 1000
        castValue = math.max(0, (ce / 1000) - GetTime())
    else
        -- Try regular cast info
        local rn, _, rt, rs, re, _, _, rni = UnitCastingInfo(unit)
        if rn and rs and re and re > rs then
            name = rn; texture = rt; notInterruptible = rni; isChannel = false
            maxValue  = (re - rs) / 1000
            castValue = math.max(0, GetTime() - (rs / 1000))
        elseif spellID_hint then
            -- Fallback: UnitCastingInfo failed (common for hostile nameplate units).
            -- Use GetSpellInfo for name/icon and base castTime for duration.
            -- Duration won't reflect haste but is functional.
            local sn, _, st, _, _, _, sCastTime = GetSpellInfo(spellID_hint)
            if sn and sCastTime and sCastTime > 0 then
                name = sn; texture = st; notInterruptible = false; isChannel = false
                maxValue  = sCastTime / 1000
                castValue = 0
            else
                return  -- Instant cast or unknown spell
            end
        else
            return  -- No cast info available
        end
    end

    if maxValue <= 0 then return end
    HidePowerBar(plate)

    if isChannel then
        cb:SetStatusBarTexture(CB_CHANNEL)
        cb.casting    = false
        cb.channeling = true
    else
        cb:SetStatusBarTexture(CB_FILL)
        cb.casting    = true
        cb.channeling = false
    end

    cb.value    = castValue
    cb.maxValue = maxValue
    cb:GetStatusBarTexture():SetDesaturated(notInterruptible and true or false)
    cb:SetMinMaxValues(0, maxValue)
    cb:SetValue(castValue)
    cb.interruptTime = nil

    cb.NPTBC_CBTEXT.TEXT_NAME:SetText(name)
    cb.NPTBC_CBTEXT.TEXT_CUR:SetText("")

    if cb.Icon then
        if texture then
            cb.Icon:SetTexture(texture)
            cb.Icon:Show()
        else
            cb.Icon:Hide()
        end
    end

    cb:Show()
end

local function ShowCastBar(plate)
    if plate == nil then return end
    if plate.NPTBC == nil then return end
    if plate.NPTBC_CB and plate.NPTBC_CB.unit then
        StartCastBar(plate, plate.NPTBC_CB.unit)
    end
end

---------------------------------------------------------------------------
-- Create the full unit frame on a nameplate (called once per plate)
---------------------------------------------------------------------------
local function AddUF(np)
    if not np.NPTBC then
        AddFrameBar(np, "NPTBC", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 1)
        tinsert(widthBars, np.NPTBC)
        tinsert(heightBars, np.NPTBC)

        -- HEALTH BAR
        AddStatusBar(np, "NPTBC_HP", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 2)
        tinsert(widthBars, np.NPTBC_HP)
        tinsert(heightBars, np.NPTBC_HP)
        np.NPTBC_HP:SetMinMaxValues(0, 100)
        np.NPTBC_HP:SetValue(50)
        np.NPTBC_HP:SetStatusBarTexture(BAR_FILL)
        np.NPTBC_HP:SetStatusBarColor(1, 0, 0, 1)
        np.NPTBC_HP:GetStatusBarTexture():SetMask(BAR_MASK)
        np.NPTBC_HP:GetStatusBarTexture():SetHorizTile(false)

        AddTexture(np.NPTBC_HP, "HP_BG", BAR_FILL, "BACKGROUND")
        np.NPTBC_HP.HP_BG:SetVertexColor(0.15, 0.15, 0.15)
        np.NPTBC_HP.HP_BG:SetAlpha(0.8)
        np.NPTBC_HP.HP_BG:SetMask(BAR_MASK)

        -- Health border
        AddFrameBar(np.NPTBC_HP, "NPTBC_HP_BR", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 10)
        tinsert(widthBars, np.NPTBC_HP.NPTBC_HP_BR)
        tinsert(heightBars, np.NPTBC_HP.NPTBC_HP_BR)
        AddTexture(np.NPTBC_HP.NPTBC_HP_BR, "Texture", BAR_BORDER, "OVERLAY")
        np.NPTBC_HP.NPTBC_HP_BR.Texture:SetVertexColor(0.25, 0.05, 0.05)

        -- Target overlay
        AddFrameBar(np, "NPTBC_TARGET", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 20)
        tinsert(widthBars, np.NPTBC_TARGET)
        tinsert(heightBars, np.NPTBC_TARGET)
        AddTexture(np.NPTBC_TARGET, "Texture", BAR_TARGET, "OVERLAY")

        -- Target arrows
        AddTexture(np.NPTBC_TARGET, "IconL", ARROW_L, "ARTWORK", 2)
        np.NPTBC_TARGET.IconL:SetSize(20, 20)
        np.NPTBC_TARGET.IconL:ClearAllPoints()
        np.NPTBC_TARGET.IconL:SetPoint("RIGHT", np.NPTBC_TARGET, "LEFT", -2, 0)

        AddTexture(np.NPTBC_TARGET, "IconR", ARROW_R, "ARTWORK", 2)
        np.NPTBC_TARGET.IconR:SetSize(20, 20)
        np.NPTBC_TARGET.IconR:ClearAllPoints()
        np.NPTBC_TARGET.IconR:SetPoint("LEFT", np.NPTBC_TARGET, "RIGHT", 2, 0)

        np.NPTBC_TARGET:Hide()

        -- HP text overlay
        AddFrameBar(np, "NPTBC_HPTEXT", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 30)
        tinsert(widthBars, np.NPTBC_HPTEXT)
        tinsert(heightBars, np.NPTBC_HPTEXT)
        AddFontString(np.NPTBC_HPTEXT, "TEXT_CUR", NPTBC_DB["BARWIDTH"], 9, 1, 1, 1, 9, "OVERLAY", "GameFontNormal")
        tinsert(widthBars, np.NPTBC_HPTEXT.TEXT_CUR)
        np.NPTBC_HPTEXT.TEXT_CUR:SetJustifyH("RIGHT")
        AddFontString(np.NPTBC_HPTEXT, "TEXT_PER", NPTBC_DB["BARWIDTH"], 9, 1, 1, 1, 9, "OVERLAY", "GameFontNormal")
        tinsert(widthBars, np.NPTBC_HPTEXT.TEXT_PER)
        np.NPTBC_HPTEXT.TEXT_PER:SetJustifyH("RIGHT")
        np.NPTBC_HPTEXT.TEXT_PER:SetPoint("RIGHT", np.NPTBC_HPTEXT, "RIGHT", -4, 0)

        -- Elite icon
        AddTexture(np.NPTBC_HP, "TYP", nil, "ARTWORK")
        np.NPTBC_HP.TYP:SetAtlas("nameplates-icon-elite-gold")
        np.NPTBC_HP.TYP:SetSize(16, 16)
        np.NPTBC_HP.TYP:ClearAllPoints()
        np.NPTBC_HP.TYP:SetPoint("RIGHT", np.NPTBC_HP, "LEFT", -2, 0)

        -- POWER BAR
        AddStatusBar(np, "NPTBC_PO", NPTBC_DB["BARWIDTH"], NPTBC_DB["POWERBARHEIGHT"], 2)
        tinsert(widthBars, np.NPTBC_PO)
        tinsert(powerHeightBars, np.NPTBC_PO)
        np.NPTBC_PO:SetMinMaxValues(0, 100)
        np.NPTBC_PO:SetValue(50)
        np.NPTBC_PO:ClearAllPoints()
        np.NPTBC_PO:SetPoint("TOP", np.NPTBC_HP, "BOTTOM", 0, 0)
        np.NPTBC_PO:SetStatusBarTexture(BAR_1)
        np.NPTBC_PO:SetStatusBarColor(1, 0, 0, 1)
        np.NPTBC_PO:GetStatusBarTexture():SetMask(BAR_MASK)
        np.NPTBC_PO:GetStatusBarTexture():SetHorizTile(false)

        AddTexture(np.NPTBC_PO, "NPTBC_PO_BG", BAR_BG, "BACKGROUND")

        AddFrameBar(np.NPTBC_PO, "NPTBC_PO_BR", NPTBC_DB["BARWIDTH"], NPTBC_DB["POWERBARHEIGHT"], 10)
        tinsert(widthBars, np.NPTBC_PO.NPTBC_PO_BR)
        tinsert(powerHeightBars, np.NPTBC_PO.NPTBC_PO_BR)
        AddTexture(np.NPTBC_PO.NPTBC_PO_BR, "Texture", BAR_BORDER, "OVERLAY")
        np.NPTBC_PO.NPTBC_PO_BR.Texture:SetVertexColor(0.5, 0.5, 0.5)

        AddFrameBar(np.NPTBC_PO, "NPTBC_POTEXT", NPTBC_DB["BARWIDTH"], 9, 30)
        tinsert(widthBars, np.NPTBC_PO.NPTBC_POTEXT)
        AddFontString(np.NPTBC_PO.NPTBC_POTEXT, "TEXT_CUR", NPTBC_DB["BARWIDTH"], 9, 1, 1, 1, 7, "OVERLAY", "SystemFont_Tiny")
        -- FIX: was np.NPTBC_PO.TEXT_CUR (nil), correct path is np.NPTBC_PO.NPTBC_POTEXT.TEXT_CUR
        tinsert(widthBars, np.NPTBC_PO.NPTBC_POTEXT.TEXT_CUR)
        np.NPTBC_PO.NPTBC_POTEXT.TEXT_CUR:SetJustifyH("LEFT")
        -- FIX: was np.NPTBC_POTEXT (nil at nameplate root), correct is np.NPTBC_PO.NPTBC_POTEXT
        np.NPTBC_PO.NPTBC_POTEXT.TEXT_CUR:SetPoint("LEFT", np.NPTBC_PO.NPTBC_POTEXT, "LEFT", 4, 0)
        AddFontString(np.NPTBC_PO.NPTBC_POTEXT, "TEXT_PER", NPTBC_DB["BARWIDTH"], 9, 1, 1, 1, 7, "OVERLAY", "SystemFont_Tiny")
        -- FIX: was np.NPTBC_PO.TEXT_PER (nil), correct path is np.NPTBC_PO.NPTBC_POTEXT.TEXT_PER
        tinsert(widthBars, np.NPTBC_PO.NPTBC_POTEXT.TEXT_PER)
        np.NPTBC_PO.NPTBC_POTEXT.TEXT_PER:SetJustifyH("RIGHT")
        np.NPTBC_PO.NPTBC_POTEXT.TEXT_PER:SetPoint("RIGHT", np.NPTBC_PO.NPTBC_POTEXT, "RIGHT", -4, 0)

        -- CAST BAR
        AddStatusBar(np, "NPTBC_CB", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 2)
        tinsert(widthBars, np.NPTBC_CB)
        tinsert(heightBars, np.NPTBC_CB)
        np.NPTBC_CB:SetMinMaxValues(0, 100)
        np.NPTBC_CB:SetValue(0)
        np.NPTBC_CB:ClearAllPoints()
        np.NPTBC_CB:SetPoint("TOP", np.NPTBC_PO, "BOTTOM", 0, 0)
        np.NPTBC_CB:SetScript("OnUpdate", function(sel, elapsed)
            if not NPTBC_DB["CASTBAR"] then
                sel.casting = false
                sel.channeling = false
                HideCastBar(np)
                return
            end
            -- interrupted flash: hold for ~0.4s then hide
            if sel.interruptTime then
                if GetTime() < sel.interruptTime then return end
                sel.interruptTime = nil
                sel:GetStatusBarTexture():SetDesaturated(false)
                HideCastBar(np)
                return
            end
            if sel.casting then
                sel.value = sel.value + elapsed
                if sel.value >= sel.maxValue then
                    sel:SetValue(sel.maxValue)
                    HideCastBar(np)
                    return
                end
                sel:SetValue(sel.value)
                sel.NPTBC_CBTEXT.TEXT_CUR:SetText(string.format("%0.1f", sel.maxValue - sel.value) .. "s")
                if sel.Spark then
                    local frac = math.max(0, math.min(1, sel.value / sel.maxValue))
                    sel.Spark:SetPoint("CENTER", sel, "LEFT", frac * sel:GetWidth(), 0)
                    sel.Spark:Show()
                end
            elseif sel.channeling then
                sel.value = sel.value - elapsed
                if sel.value <= 0 then
                    sel:SetValue(0)
                    HideCastBar(np)
                    return
                end
                sel:SetValue(sel.value)
                sel.NPTBC_CBTEXT.TEXT_CUR:SetText(string.format("%0.1f", sel.value) .. "s")
                if sel.Spark then
                    local frac = math.max(0, math.min(1, sel.value / sel.maxValue))
                    sel.Spark:SetPoint("CENTER", sel, "LEFT", frac * sel:GetWidth(), 0)
                    sel.Spark:Show()
                end
            elseif sel.unit then
                -- Polling fallback: catch casts if UnitCastingInfo was delayed at event time
                sel._pollTimer = (sel._pollTimer or 0) + elapsed
                if sel._pollTimer >= 0.15 then
                    sel._pollTimer = 0
                    StartCastBar(np, sel.unit)
                end
            end
        end)

        np.NPTBC_CB:SetStatusBarTexture(CB_FILL)
        np.NPTBC_CB:SetStatusBarColor(1, 1, 1, 1)
        -- no SetMask — matching CastBar_TBC fill style

        -- Background: uicastingbar2x background region (same as CastBar_TBC)
        AddTexture(np.NPTBC_CB, "NPTBC_CB_BG", CB_SPRITESHEET, "BACKGROUND")
        np.NPTBC_CB.NPTBC_CB_BG:ClearAllPoints()
        np.NPTBC_CB.NPTBC_CB_BG:SetPoint("TOPLEFT", np.NPTBC_CB, "TOPLEFT", -1, 1)
        np.NPTBC_CB.NPTBC_CB_BG:SetPoint("BOTTOMRIGHT", np.NPTBC_CB, "BOTTOMRIGHT", 1, -1)
        np.NPTBC_CB.NPTBC_CB_BG:SetTexCoord(0.0009765625, 0.4130859375, 0.3671875, 0.41796875)

        -- Spark: uicastingbar2x spark region (same as CastBar_TBC)
        AddTexture(np.NPTBC_CB, "Spark", CB_SPRITESHEET, "OVERLAY", 3)
        np.NPTBC_CB.Spark:SetTexCoord(0.076171875, 0.0859375, 0.796875, 0.9140625)
        np.NPTBC_CB.Spark:SetSize(6, NPTBC_DB["BARHEIGHT"] + 8)
        np.NPTBC_CB.Spark:SetBlendMode("ADD")
        np.NPTBC_CB.Spark:Hide()

        -- Text below the cast bar: name on left, time on right (matching CastBar_TBC style)
        AddFrameBar(np.NPTBC_CB, "NPTBC_CBTEXT", NPTBC_DB["BARWIDTH"], 12, 30)
        tinsert(widthBars, np.NPTBC_CB.NPTBC_CBTEXT)
        np.NPTBC_CB.NPTBC_CBTEXT:ClearAllPoints()
        np.NPTBC_CB.NPTBC_CBTEXT:SetPoint("TOPLEFT",  np.NPTBC_CB, "BOTTOMLEFT",  0, -2)
        np.NPTBC_CB.NPTBC_CBTEXT:SetPoint("TOPRIGHT", np.NPTBC_CB, "BOTTOMRIGHT", 0, -2)

        AddFontString(np.NPTBC_CB.NPTBC_CBTEXT, "TEXT_CUR", NPTBC_DB["BARWIDTH"], 12, 1, 1, 1, 7, "OVERLAY", "SystemFont_Tiny")
        tinsert(widthBars, np.NPTBC_CB.NPTBC_CBTEXT.TEXT_CUR)
        np.NPTBC_CB.NPTBC_CBTEXT.TEXT_CUR:SetJustifyH("RIGHT")
        np.NPTBC_CB.NPTBC_CBTEXT.TEXT_CUR:SetPoint("RIGHT", np.NPTBC_CB.NPTBC_CBTEXT, "RIGHT", 0, 0)

        AddFontString(np.NPTBC_CB.NPTBC_CBTEXT, "TEXT_NAME", NPTBC_DB["BARWIDTH"], 12, 1, 1, 1, 7, "OVERLAY", "SystemFont_Tiny")
        tinsert(widthBars, np.NPTBC_CB.NPTBC_CBTEXT.TEXT_NAME)
        np.NPTBC_CB.NPTBC_CBTEXT.TEXT_NAME:SetJustifyH("LEFT")
        np.NPTBC_CB.NPTBC_CBTEXT.TEXT_NAME:SetPoint("LEFT", np.NPTBC_CB.NPTBC_CBTEXT, "LEFT", 0, 0)

        -- Spell icon to the LEFT of the cast bar (like CastBar_TBC target bar)
        np.NPTBC_CB.Icon = np.NPTBC_CB:CreateTexture(nil, "ARTWORK", nil, 2)
        np.NPTBC_CB.Icon:SetSize(20, 20)
        np.NPTBC_CB.Icon:ClearAllPoints()
        np.NPTBC_CB.Icon:SetPoint("RIGHT", np.NPTBC_CB, "LEFT", -4, 0)
        np.NPTBC_CB.Icon:Hide()

        -- Raid icon
        AddFrameBar(np, "RAID", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 40)
        tinsert(widthBars, np.RAID)
        tinsert(heightBars, np.RAID)
        AddTexture(np.RAID, "Icon", nil, "ARTWORK", 3)
        np.RAID.Icon:SetSize(16, 16)
        np.RAID.Icon:ClearAllPoints()
        np.RAID.Icon:SetPoint("BOTTOM", np.RAID, "TOP", 0, -4)

        -- Non-interruptible shown via desaturation (like CastBar_TBC), no shield needed

        np.NPTBC_CB:Hide()

        -- NAME TEXT
        -- FIX: moved SetPoint inside the NAME guard to prevent crash if NAME is false
        if NAME then
            AddFrameBar(np, "NPTBC_NAME", NPTBC_DB["BARWIDTH"], NPTBC_DB["BARHEIGHT"], 30)
            tinsert(widthBars, np.NPTBC_NAME)
            AddFontString(np.NPTBC_NAME, "TEXT", NPTBC_DB["BARWIDTH"], 9, 1, 1, 1, 9, "OVERLAY", "GameFontNormal")
            tinsert(widthBars, np.NPTBC_NAME.TEXT)
            np.NPTBC_NAME.TEXT:SetJustifyH("LEFT")
            np.NPTBC_NAME.TEXT:ClearAllPoints()
            np.NPTBC_NAME.TEXT:SetPoint("LEFT", np.NPTBC_NAME, "LEFT", 4, 0)
        end

        -- DEBUFFS
        if DEBUFFS then
            AddFrameBar(np, "NPTBC_DEBUFFS", NPTBC_DB["BARWIDTH"], 16, 30)
            tinsert(widthBars, np.NPTBC_DEBUFFS)
            np.NPTBC_DEBUFFS:SetPoint("BOTTOMLEFT", np.NPTBC_HP, "TOPLEFT", 0, 2)
            np.NPTBC_DEBUFFS:SetSize(NPTBC_DB["BARWIDTH"], 16)
            np.NPTBC_DEBUFFS.icons = {}
        end
    end
end

---------------------------------------------------------------------------
-- Event handlers
---------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("NAME_PLATE_CREATED")
eventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
eventFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
eventFrame:RegisterEvent("UNIT_HEALTH")
eventFrame:RegisterEvent("UNIT_AURA")
eventFrame:RegisterEvent("UNIT_MANA")
eventFrame:RegisterEvent("UNIT_POWER_UPDATE")
eventFrame:RegisterEvent("UNIT_NAME_UPDATE")
eventFrame:RegisterEvent("UNIT_LEVEL")
eventFrame:RegisterEvent("UNIT_FLAGS")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("RAID_TARGET_UPDATE")
eventFrame:RegisterEvent("UNIT_SPELLCAST_START")
eventFrame:RegisterEvent("UNIT_SPELLCAST_STOP")
eventFrame:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE")
eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")

eventFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        NPTBC_DB = NPTBC_DB or {}
        if NPTBC_DB["BARWIDTH"]       == nil then NPTBC_DB["BARWIDTH"]       = 140  end
        if NPTBC_DB["BARHEIGHT"]      == nil then NPTBC_DB["BARHEIGHT"]      = 18   end
        if NPTBC_DB["POWERBARHEIGHT"] == nil then NPTBC_DB["POWERBARHEIGHT"] = math.floor(NPTBC_DB["BARHEIGHT"] / 2) end
        if NPTBC_DB["SHOWLEVEL"]      == nil then NPTBC_DB["SHOWLEVEL"]      = true end
        if NPTBC_DB["POWERBAR"]       == nil then NPTBC_DB["POWERBAR"]       = true end
        if NPTBC_DB["CASTBAR"]     == nil then NPTBC_DB["CASTBAR"]     = true  end
        if NPTBC_DB["TARGETARROWS"] == nil then NPTBC_DB["TARGETARROWS"] = false end
        NPTBC_DB["MAXDEBUFFS"] = NPTBC_DB["MAXDEBUFFS"] or 5
        NPTBC_DB["FONTSIZE"]   = NPTBC_DB["FONTSIZE"]   or 2
        return
    end

    if event == "NAME_PLATE_CREATED" then
        local plate = ...
        if plate == nil then return end
        AddUF(plate)
        return
    end

    if event == "NAME_PLATE_UNIT_ADDED" then
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        HideDefault(plate)
        plate.NPTBC:Show()
        UpdateHealth(plate, unit)
        UpdateDebuffs(plate, unit)
        UpdateTarget(plate, unit, event)
        HideCastBar(plate)
        plate.NPTBC_CB.unit = unit
        -- Show cast bar if unit is already mid-cast when nameplate appears
        if NPTBC_DB["CASTBAR"] then
            ShowCastBar(plate)
        end
        -- UpdatePower runs last so it correctly hides the bar for enemies,
        -- overriding the ShowPowerBar called inside HideCastBar
        UpdatePower(plate, unit)
        local classification = UnitClassification(unit)
        if classification == "elite" then
            plate.NPTBC_HP.TYP:SetAtlas("nameplates-icon-elite-gold")
            plate.NPTBC_HP.TYP:Show()
        elseif classification == "rare" or classification == "rareelite" then
            plate.NPTBC_HP.TYP:SetAtlas("nameplates-icon-elite-silver")
            plate.NPTBC_HP.TYP:Show()
        else
            plate.NPTBC_HP.TYP:Hide()
        end
        SetName(plate, unit)
        UpdateRaidIcon(plate, unit)
        return
    end

    if event == "NAME_PLATE_UNIT_REMOVED" then
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        HideDefault(plate)
        plate.NPTBC:Hide()
        -- FIX: clear stale unit token so OnUpdate doesn't query a dead unit
        plate.NPTBC_CB.unit = nil
        return
    end

    if event == "UNIT_HEALTH" then
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        UpdateHealth(plate, unit)
        return
    end

    if event == "UNIT_AURA" then
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        UpdateDebuffs(plate, unit)
        return
    end

    if event == "UNIT_MANA" or event == "UNIT_POWER_UPDATE" then
        if not NPTBC_DB["POWERBAR"] then return end
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        UpdatePower(plate, unit)
        return
    end

    if event == "UNIT_NAME_UPDATE" then
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        SetName(plate, unit)
        return
    end

    if event == "UNIT_LEVEL" then
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        SetName(plate, unit)
        return
    end

    if event == "UNIT_FLAGS" then
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        UpdateStatusColor(plate, unit)
        return
    end

    if event == "PLAYER_TARGET_CHANGED" then
        local plate = C_NamePlate.GetNamePlateForUnit("target")
        if plate and plate.NPTBC then
            UpdateTarget(plate, "target", event)
        elseif oldTarget and oldTarget.NPTBC_TARGET then
            oldTarget.NPTBC_TARGET:Hide()
            UpdateArrows(oldTarget)
            oldTarget = nil
        end
        return
    end

    if event == "RAID_TARGET_UPDATE" then
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if plate and plate.NPTBC then
                HideDefault(plate)
                UpdateRaidIcon(plate)
            end
        end
        return
    end

    if event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        if not NPTBC_DB["CASTBAR"] then return end
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        HideCastBar(plate)
        return
    end

    if event == "UNIT_SPELLCAST_INTERRUPTED" then
        if not NPTBC_DB["CASTBAR"] then return end
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        if plate.NPTBC_CB then
            local cb = plate.NPTBC_CB
            cb:SetStatusBarTexture(CB_INTERRUPTED)
            cb:GetStatusBarTexture():SetDesaturated(false)
            cb:SetMinMaxValues(0, 1)
            cb:SetValue(1)
            cb.casting    = false
            cb.channeling = false
            cb.interruptTime = GetTime() + 0.4
            if cb.Spark then cb.Spark:Hide() end
            cb:Show()
        end
        return
    end

    if event == "UNIT_SPELLCAST_START" then
        if not NPTBC_DB["CASTBAR"] then return end
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        StartCastBar(plate, unit)
        return
    end

    if event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        if not NPTBC_DB["CASTBAR"] then return end
        local unit = ...
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate == nil then return end
        if plate.NPTBC == nil then return end
        StartCastBar(plate, unit)
        return
    end
end)

---------------------------------------------------------------------------
-- Slash commands: /nptbc
---------------------------------------------------------------------------
SLASH_NPTBC1 = "/nptbc"
SLASH_NPTBC2 = "/nameplates_tbc"
SlashCmdList["NPTBC"] = function(msg)
    msg = string.lower(msg or "")
    local args = {}
    for w in string.gmatch(msg, "%S+") do
        tinsert(args, w)
    end
    local cmd = args[1] or ""
    local val = args[2]

    if cmd == "status" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00========== NamePlates_TBC Status ==========|r")
        DEFAULT_CHAT_FRAME:AddMessage("Version: " .. ADDON_VERSION)
        DEFAULT_CHAT_FRAME:AddMessage("Bar Width: "      .. NPTBC_DB["BARWIDTH"])
        DEFAULT_CHAT_FRAME:AddMessage("Bar Height: "       .. NPTBC_DB["BARHEIGHT"])
        DEFAULT_CHAT_FRAME:AddMessage("Power Bar Height: " .. NPTBC_DB["POWERBARHEIGHT"])
        DEFAULT_CHAT_FRAME:AddMessage("Font Size: "        .. NPTBC_DB["FONTSIZE"])
        DEFAULT_CHAT_FRAME:AddMessage("Show Level: "     .. tostring(NPTBC_DB["SHOWLEVEL"]))
        DEFAULT_CHAT_FRAME:AddMessage("Power Bar: "      .. tostring(NPTBC_DB["POWERBAR"]))
        DEFAULT_CHAT_FRAME:AddMessage("Cast Bar: "       .. tostring(NPTBC_DB["CASTBAR"]))
        DEFAULT_CHAT_FRAME:AddMessage("Target Arrows: "  .. tostring(NPTBC_DB["TARGETARROWS"]))
        DEFAULT_CHAT_FRAME:AddMessage("Max Debuffs: "    .. NPTBC_DB["MAXDEBUFFS"])
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00==========================================|r")

    elseif cmd == "width" and val then
        local n = tonumber(val)
        if n and n >= 80 and n <= 240 then
            NPTBC_DB["BARWIDTH"] = n
            for _, v in ipairs(widthBars) do v:SetWidth(n) end
            for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
                SetName(plate, plate.namePlateUnitToken)
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Bar width set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Width must be 80-240")
        end

    elseif cmd == "height" and val then
        local n = tonumber(val)
        if n and n >= 3 and n <= 30 then
            NPTBC_DB["BARHEIGHT"] = n
            for _, v in ipairs(heightBars) do v:SetHeight(n) end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Bar height set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Height must be 3-30")
        end

    elseif cmd == "powerheight" and val then
        local n = tonumber(val)
        if n and n >= 2 and n <= 20 then
            NPTBC_DB["POWERBARHEIGHT"] = n
            for _, v in ipairs(powerHeightBars) do v:SetHeight(n) end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Power bar height set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Power bar height must be 2-20")
        end

    elseif cmd == "fontsize" and val then
        local n = tonumber(val)
        if n and n >= 1 and n <= 10 then
            NPTBC_DB["FONTSIZE"] = n
            UpdateAllFontObjects(n)
            for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
                SetName(plate, plate.namePlateUnitToken)
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Font size set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Font size must be 1-10")
        end

    elseif cmd == "debuffs" and val then
        local n = tonumber(val)
        if n and n >= 1 and n <= 9 then
            NPTBC_DB["MAXDEBUFFS"] = n
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Max debuffs set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Debuffs must be 1-9")
        end

    elseif cmd == "level" then
        NPTBC_DB["SHOWLEVEL"] = not NPTBC_DB["SHOWLEVEL"]
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            SetName(plate, plate.namePlateUnitToken)
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Show level: " .. tostring(NPTBC_DB["SHOWLEVEL"]))

    elseif cmd == "power" then
        NPTBC_DB["POWERBAR"] = not NPTBC_DB["POWERBAR"]
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if NPTBC_DB["POWERBAR"] then
                ShowPowerBar(plate)
                if plate.NPTBC_CB and plate.NPTBC_CB.unit then
                    UpdatePower(plate, plate.NPTBC_CB.unit)
                end
            else
                HidePowerBar(plate)
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Power bar: " .. tostring(NPTBC_DB["POWERBAR"]))

    elseif cmd == "cast" then
        NPTBC_DB["CASTBAR"] = not NPTBC_DB["CASTBAR"]
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if NPTBC_DB["CASTBAR"] then
                ShowCastBar(plate)
            else
                HideCastBar(plate)
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Cast bar: " .. tostring(NPTBC_DB["CASTBAR"]))

    elseif cmd == "arrows" then
        NPTBC_DB["TARGETARROWS"] = not NPTBC_DB["TARGETARROWS"]
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if plate and plate.NPTBC_TARGET then
                if not NPTBC_DB["TARGETARROWS"] then
                    plate.NPTBC_TARGET.IconL:Hide()
                    plate.NPTBC_TARGET.IconR:Hide()
                elseif plate.NPTBC_TARGET:IsShown() then
                    plate.NPTBC_TARGET.IconL:Show()
                    plate.NPTBC_TARGET.IconR:Show()
                end
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Target arrows: " .. tostring(NPTBC_DB["TARGETARROWS"]))

    elseif cmd == "reload" then
        ReloadUI()

    else
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00NamePlates_TBC v" .. ADDON_VERSION .. " Commands:|r")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc status               - Show current settings")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc width <80-240>       - Set bar width")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc height <3-30>        - Set bar height")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc powerheight <2-20>   - Set power bar height")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc fontsize <1-10>      - Set font size")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc debuffs <1-9>        - Set max debuffs")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc level                - Toggle level display")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc power                - Toggle power bar")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc cast                 - Toggle cast bar")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc arrows               - Toggle target arrows")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc reload               - Reload UI")
    end
end
