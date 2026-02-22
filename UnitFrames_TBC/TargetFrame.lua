-- TargetFrame.lua
-- Dragonflight-inspired target frame skin for TBC 2.4.3

local TEX    = "Interface\\Addons\\UnitFrames_TBC\\Textures\\"
local TEX_UF = TEX .. "Unitframe\\"
local TEX_2X = TEX .. "Unitframe2x\\"

-- TBC power type numbers: 0=Mana, 1=Rage, 2=Focus, 3=Energy
local TARGET_POWER_TEX = {
    [0] = TEX_UF .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana",
    [1] = TEX_UF .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Rage",
    [2] = TEX_UF .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Focus",
    [3] = TEX_UF .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Energy",
}

-- Reaction colours (UnitReaction returns 1-8)
local REACTION_COLORS = {
    [1] = {1.0, 0.0, 0.0}, -- Hated
    [2] = {1.0, 0.0, 0.0}, -- Hostile
    [3] = {1.0, 0.5, 0.0}, -- Unfriendly
    [4] = {1.0, 1.0, 0.0}, -- Neutral
    [5] = {0.0, 1.0, 0.0}, -- Friendly
    [6] = {0.0, 1.0, 0.0}, -- Honored
    [7] = {0.0, 1.0, 0.0}, -- Revered
    [8] = {0.0, 1.0, 0.0}, -- Exalted
}

-- Class colours (TBC classes only)
local CLASS_COLORS = {
    WARRIOR  = {0.78, 0.61, 0.43},
    PALADIN  = {0.96, 0.55, 0.73},
    HUNTER   = {0.67, 0.83, 0.45},
    ROGUE    = {1.00, 0.96, 0.41},
    PRIEST   = {1.00, 1.00, 1.00},
    SHAMAN   = {0.00, 0.44, 0.87},
    MAGE     = {0.25, 0.78, 0.92},
    WARLOCK  = {0.58, 0.51, 0.79},
    DRUID    = {1.00, 0.49, 0.04},
}

local targetBg          = nil
local targetPortExtra   = nil
local targetInitialized = false

-- ---------------------------------------------------------------
-- Health bar texture / colour update
-- ---------------------------------------------------------------
local function UpdateTargetHealthBar()
    if not UnitExists("target") then return end

    local unit = "target"
    local healthTex = TEX_UF .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health"
    local r, g, b = 1, 1, 1

    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        if class and CLASS_COLORS[class] then
            local c = CLASS_COLORS[class]
            r, g, b = c[1], c[2], c[3]
            healthTex = TEX_UF .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health-Status"
        end
    else
        local reaction = UnitReaction(unit, "player")
        if reaction and REACTION_COLORS[reaction] then
            local c = REACTION_COLORS[reaction]
            r, g, b = c[1], c[2], c[3]
            healthTex = TEX_UF .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health-Status"
        end
    end

    TargetFrameHealthBar:GetStatusBarTexture():SetTexture(healthTex)
    TargetFrameHealthBar:SetStatusBarColor(r, g, b, 1)
end

-- ---------------------------------------------------------------
-- Mana bar texture update
-- ---------------------------------------------------------------
local function UpdateTargetManaBar()
    if not UnitExists("target") then return end
    local powerType = UnitPowerType("target")
    local tex = TARGET_POWER_TEX[powerType] or TARGET_POWER_TEX[0]
    local statusTex = TargetFrameManaBar:GetStatusBarTexture()
    statusTex:SetTexture(tex)
    statusTex:SetVertexColor(1, 1, 1, 1)
end

-- ---------------------------------------------------------------
-- Classification portrait ornament (elite / rare / worldboss)
-- ---------------------------------------------------------------
local BOSS_TEX = "Interface\\Addons\\UnitFrames_TBC\\Textures\\uiunitframeboss2x"

local function UpdatePortraitExtra()
    if not targetPortExtra then return end
    if not UnitExists("target") then
        targetPortExtra:Hide()
        return
    end

    local class = UnitClassification("target")
    targetPortExtra:ClearAllPoints()

    if class == "worldboss" then
        targetPortExtra:Show()
        targetPortExtra:SetSize(97, 79)
        targetPortExtra:SetTexCoord(0.001953125, 0.388671875, 0.001953125, 0.31835937)
        targetPortExtra:SetPoint("CENTER", TargetFramePortrait, "CENTER", 13, 1)
    elseif class == "rareelite" or class == "rare" then
        targetPortExtra:Show()
        targetPortExtra:SetSize(78, 77)
        targetPortExtra:SetTexCoord(0.00390625, 0.31640625, 0.64453125, 0.953125)
        targetPortExtra:SetPoint("CENTER", TargetFramePortrait, "CENTER", 4, 1)
    elseif class == "elite" then
        targetPortExtra:Show()
        targetPortExtra:SetSize(78, 77)
        targetPortExtra:SetTexCoord(0.001953125, 0.314453125, 0.322265625, 0.630859375)
        targetPortExtra:SetPoint("CENTER", TargetFramePortrait, "CENTER", 4, 1)
    else
        targetPortExtra:Hide()
    end
end

-- ---------------------------------------------------------------
-- Full re-apply (called on target change and bar events)
-- ---------------------------------------------------------------
local function ReApplyTargetFrame()
    UpdateTargetHealthBar()
    UpdateTargetManaBar()
    UpdatePortraitExtra()
end

-- ---------------------------------------------------------------
-- One-time frame layout setup
-- ---------------------------------------------------------------
local function SetupTargetFrame()
    -- Hide default Blizzard target frame art
    if TargetFrameTextureFrameTexture then TargetFrameTextureFrameTexture:Hide() end
    if TargetFrameBackground          then TargetFrameBackground:Hide()          end

    -- ---- Portrait ----
    TargetFramePortrait:ClearAllPoints()
    TargetFramePortrait:SetPoint("CENTER", TargetFrame, "CENTER", 41, 8)
    TargetFramePortrait:SetDrawLayer("BACKGROUND", -1)
    TargetFramePortrait:SetSize(56, 56)

    -- ---- Dragonflight background texture ----
    if not targetBg then
        targetBg = TargetFrame:CreateTexture("UFT_TargetBg", "BACKGROUND", nil, 1)
        targetBg:SetTexture(TEX_2X .. "ui-hud-unitframe-target-portraiton-2x")
        targetBg:SetTexCoord(0, 384/512, 0, 134/256)
        targetBg:SetSize(192, 67)
        targetBg:SetPoint("CENTER", TargetFrame, "CENTER", -20, 6)
    end

    -- ---- Reposition & resize health bar ----
    TargetFrameHealthBar:ClearAllPoints()
    TargetFrameHealthBar:SetPoint("CENTER", TargetFrame, "CENTER", -50.5, 6)
    TargetFrameHealthBar:SetSize(126, 20)

    -- ---- Reposition & resize mana bar ----
    TargetFrameManaBar:ClearAllPoints()
    TargetFrameManaBar:SetPoint("TOPLEFT", TargetFrameHealthBar, "BOTTOMLEFT", 0, -1)
    TargetFrameManaBar:SetSize(134, 10)

    -- ---- Name background strip ----
    if TargetFrameNameBackground then
        TargetFrameNameBackground:SetTexture(TEX_2X .. "ui-hud-unitframe-target-portraiton-type-2x")
        TargetFrameNameBackground:SetTexCoord(0, 270/512, 0, 35/64)
        TargetFrameNameBackground:SetSize(135, 17.5)
        TargetFrameNameBackground:ClearAllPoints()
        TargetFrameNameBackground:SetPoint("BOTTOMLEFT", TargetFrameHealthBar, "TOPLEFT", -0.5, -3)
    end

    -- ---- Name text ----
    local name = TargetFrameTextureFrameName
    if name then
        name:ClearAllPoints()
        name:SetPoint("BOTTOMRIGHT", TargetFrameHealthBar, "TOPRIGHT", -2, 1)
        name:SetJustifyH("CENTER")
        name:SetJustifyV("MIDDLE")
        name:SetSize(100, 12)
    end

    -- ---- Level text ----
    local lvl = TargetFrameTextureFrameLevelText
    if lvl then
        lvl:ClearAllPoints()
        lvl:SetPoint("BOTTOMLEFT", TargetFrameHealthBar, "TOPLEFT", 5, 1)
        lvl:SetHeight(12)
        lvl:SetJustifyH("LEFT")
    end

    -- ---- Dead / Unconscious text ----
    if TargetFrameTextureFrameDeadText then
        TargetFrameTextureFrameDeadText:ClearAllPoints()
        TargetFrameTextureFrameDeadText:SetPoint("CENTER", TargetFrameHealthBar, "CENTER", 0, 0)
    end
    if TargetFrameTextureFrameUnconsciousText then
        TargetFrameTextureFrameUnconsciousText:ClearAllPoints()
        TargetFrameTextureFrameUnconsciousText:SetPoint("CENTER", TargetFrameHealthBar, "CENTER", 0, 0)
    end

    -- ---- Health & mana bar text anchors ----
    local dx = 5
    if TargetFrameTextureFrame.HealthBarText then
        TargetFrameTextureFrame.HealthBarText:ClearAllPoints()
        TargetFrameTextureFrame.HealthBarText:SetPoint("CENTER", TargetFrameHealthBar, "CENTER", 0, 0)
    end
    if TargetFrameTextureFrame.HealthBarTextLeft then
        TargetFrameTextureFrame.HealthBarTextLeft:ClearAllPoints()
        TargetFrameTextureFrame.HealthBarTextLeft:SetPoint("LEFT", TargetFrameHealthBar, "LEFT", dx, 0)
    end
    if TargetFrameTextureFrame.HealthBarTextRight then
        TargetFrameTextureFrame.HealthBarTextRight:ClearAllPoints()
        TargetFrameTextureFrame.HealthBarTextRight:SetPoint("RIGHT", TargetFrameHealthBar, "RIGHT", -dx, 0)
    end

    local manaTextOffset = -(134 - 126) / 2  -- centre over the wider mana bar
    if TargetFrameTextureFrame.ManaBarText then
        TargetFrameTextureFrame.ManaBarText:ClearAllPoints()
        TargetFrameTextureFrame.ManaBarText:SetPoint("CENTER", TargetFrameManaBar, "CENTER", manaTextOffset, 0)
    end
    if TargetFrameTextureFrame.ManaBarTextLeft then
        TargetFrameTextureFrame.ManaBarTextLeft:ClearAllPoints()
        TargetFrameTextureFrame.ManaBarTextLeft:SetPoint("LEFT", TargetFrameManaBar, "LEFT", dx, 0)
    end
    if TargetFrameTextureFrame.ManaBarTextRight then
        TargetFrameTextureFrame.ManaBarTextRight:ClearAllPoints()
        TargetFrameTextureFrame.ManaBarTextRight:SetPoint("RIGHT", TargetFrameManaBar, "RIGHT", -dx, 0)
    end

    -- ---- Raid target icon ----
    if TargetFrameTextureFrameRaidTargetIcon then
        TargetFrameTextureFrameRaidTargetIcon:ClearAllPoints()
        TargetFrameTextureFrameRaidTargetIcon:SetPoint("CENTER", TargetFramePortrait, "TOP", 0, 2)
    end

    -- ---- PVP icon (TBC layout) ----
    if TargetFrame.pvpIcon then
        TargetFrame.pvpIcon:ClearAllPoints()
        TargetFrame.pvpIcon:SetPoint("LEFT", TargetFramePortrait, "RIGHT", -22, -18)
    end

    -- ---- Portrait extra (elite / rare decoration) ----
    if not targetPortExtra then
        targetPortExtra = TargetFrame:CreateTexture("UFT_TargetPortExtra", "ARTWORK", nil, 3)
        targetPortExtra:SetTexture(BOSS_TEX)
        targetPortExtra:Hide()
    end

    targetInitialized = true
    ReApplyTargetFrame()
end

-- ---------------------------------------------------------------
-- Hook: level-text anchor re-fix (Blizzard resets it sometimes)
-- ---------------------------------------------------------------
if TargetFrame_UpdateLevelTextAnchor then
    hooksecurefunc("TargetFrame_UpdateLevelTextAnchor", function(f)
        if f == TargetFrame and targetInitialized then
            local lvl = TargetFrameTextureFrameLevelText
            if lvl then
                lvl:ClearAllPoints()
                lvl:SetPoint("BOTTOMLEFT", TargetFrameHealthBar, "TOPLEFT", 5, 1)
            end
        end
    end)
end

-- ---------------------------------------------------------------
-- Hook: faction / check faction resets PVP icon position
-- ---------------------------------------------------------------
if TargetFrame_CheckFaction then
    hooksecurefunc("TargetFrame_CheckFaction", function(f)
        if f == TargetFrame and targetInitialized and TargetFrame.pvpIcon then
            TargetFrame.pvpIcon:ClearAllPoints()
            TargetFrame.pvpIcon:SetPoint("LEFT", TargetFramePortrait, "RIGHT", -22, -18)
        end
    end)
end

-- ---------------------------------------------------------------
-- Event frame
-- ---------------------------------------------------------------
local targetEventFrame = CreateFrame("Frame")
targetEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
targetEventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
targetEventFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        SetupTargetFrame()
    elseif event == "PLAYER_TARGET_CHANGED" then
        if targetInitialized then
            ReApplyTargetFrame()
        end
    end
end)

-- ---------------------------------------------------------------
-- Bar hooks to keep textures correct after Blizzard updates
-- ---------------------------------------------------------------
TargetFrameHealthBar:HookScript("OnValueChanged", function()
    if targetInitialized then UpdateTargetHealthBar() end
end)
TargetFrameHealthBar:HookScript("OnEvent", function(self, event, arg1)
    if targetInitialized and event == "UNIT_MAXHEALTH" and arg1 == "target" then
        UpdateTargetHealthBar()
    end
end)

hooksecurefunc("UnitFrameManaBar_UpdateType", function(manaBar)
    if manaBar == TargetFrameManaBar and targetInitialized then
        UpdateTargetManaBar()
    end
end)
