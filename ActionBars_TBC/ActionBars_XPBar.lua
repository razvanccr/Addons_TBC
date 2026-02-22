-- ActionBars TBC - XP Bar
-- Dragonflight-style XP bar (standalone from DragonflightUI)

local TEX = ActionBarsTBC.Textures
local CONFIG = ActionBarsTBC.CONFIG

-- XP Bar module
local XPBar = {}
ActionBarsTBC.XPBar = XPBar

function XPBar:Create()
    local sizeX, sizeY = CONFIG.STATUS_BAR_WIDTH, CONFIG.STATUS_BAR_HEIGHT

    local f = CreateFrame("Frame", "ActionBarsTBC_XPBar", UIParent)
    f:SetSize(sizeX, sizeY)
    f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 5)
    self.frame = f

    -- Background
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(TEX.XP_BG)
    bg:SetTexCoord(0, 0.55517578, 0, 1)
    f.Background = bg

    -- Main XP bar
    f.Bar = CreateFrame("StatusBar", nil, f)
    f.Bar:SetPoint("TOPLEFT", 0, 0)
    f.Bar:SetPoint("BOTTOMRIGHT", 0, 0)
    f.Bar:SetStatusBarTexture(TEX.XP_MAIN)
    f.Bar:GetStatusBarTexture():SetDrawLayer("ARTWORK", 1)
    f.Bar:SetFrameLevel(4)

    -- Rested XP bar (behind main bar)
    f.RestedBar = CreateFrame("StatusBar", nil, f)
    f.RestedBar:SetPoint("TOPLEFT", 0, 0)
    f.RestedBar:SetPoint("BOTTOMRIGHT", 0, 0)

    f.RestedBar.Texture = f.RestedBar:CreateTexture(nil, "BORDER")
    f.RestedBar.Texture:SetTexture(TEX.XP_RESTED_BG)
    f.RestedBar.Texture:SetAllPoints()
    f.RestedBar:SetStatusBarTexture(f.RestedBar.Texture)
    f.RestedBar:GetStatusBarTexture():SetDrawLayer("ARTWORK", 0)
    f.RestedBar:SetFrameLevel(3)
    f.RestedBar:SetAlpha(0.69)

    -- Rested bar mark
    local restedBarMarkSizeX, restedBarMarkSizeY = 14, 20
    local restedBarMarkOffsetX, restedBarMarkOffsetY = -1, 2

    f.RestedBarMark = CreateFrame("Frame", nil, f)
    f.RestedBarMark:SetPoint("CENTER", restedBarMarkOffsetX, restedBarMarkOffsetY)
    f.RestedBarMark:SetSize(restedBarMarkSizeX, restedBarMarkSizeY)

    f.RestedBarMark.Texture = f.RestedBarMark:CreateTexture(nil, "OVERLAY")
    f.RestedBarMark.Texture:SetTexture(TEX.XP_BAR_2X)
    f.RestedBarMark.Texture:SetTexCoord(1170 / 2048, 1192 / 2048, 201 / 256, 231 / 256)
    f.RestedBarMark.Texture:SetAllPoints()

    -- Border overlay
    local border = f.Bar:CreateTexture(nil, "OVERLAY")
    border:SetTexture(TEX.XP_OVERLAY)
    border:SetTexCoord(0, 0.55517578, 0, 1)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetPoint("BOTTOMRIGHT", 0, 0)
    border:SetPoint("CENTER")
    f.Border = border

    -- Text (shown on mouseover by default)
    f.Bar:EnableMouse(true)

    f.Text = f.Bar:CreateFontString(nil, "HIGHLIGHT", "SystemFont_Outline_Small")
    f.Text:SetTextColor(1, 1, 1, 1)
    f.Text:SetText("")
    f.Text:ClearAllPoints()
    f.Text:SetParent(f.Bar)
    f.Text:SetPoint("CENTER", 0, 1.5)

    f.TextPercent = f.Bar:CreateFontString(nil, "HIGHLIGHT", "SystemFont_Outline_Small")
    f.TextPercent:SetTextColor(1, 1, 1, 1)
    f.TextPercent:SetText("")
    f.TextPercent:ClearAllPoints()
    f.TextPercent:SetParent(f.Bar)
    f.TextPercent:SetPoint("LEFT", f.Text, "RIGHT", 0, 0)

    -- Tooltip
    self:SetupTooltip()

    -- Events
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_XP_UPDATE")
    f:RegisterEvent("UPDATE_EXHAUSTION")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" then
            -- Deferred update after leaving combat
            if XPBar.needsUpdate then
                XPBar.needsUpdate = false
                XPBar:Update()
            end
        else
            XPBar:Update()
        end
    end)
end

function XPBar:SetupTooltip()
    local f = self.frame
    f.Bar:SetScript("OnEnter", function(bar)
        local playerMaxXP = UnitXPMax("player")
        if playerMaxXP == 0 then return end  -- guard against division by zero

        local label = XPBAR_LABEL
        GameTooltip_AddNewbieTip(bar, label, 1.0, 1.0, 1.0, NEWBIE_TOOLTIP_XPBAR, 1)
        GameTooltip.canAddRestStateLine = 1

        local exhaustionStateID, exhaustionStateName, exhaustionStateMultiplier = GetRestState()
        if exhaustionStateMultiplier then
            exhaustionStateMultiplier = exhaustionStateMultiplier * 100
            local restedText = format(EXHAUST_TOOLTIP1, exhaustionStateName, exhaustionStateMultiplier)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(restedText)
        end

        local playerCurrXP = UnitXP("player")
        local playerPercent = 100 * playerCurrXP / playerMaxXP
        local playerXPLeft = playerMaxXP - playerCurrXP
        local playerXPLeftPercent = 100 - playerPercent

        local restedXP = GetXPExhaustion() or 0
        local restedMax = playerMaxXP * 1.5
        local restedPercent = 100 * restedXP / restedMax

        GameTooltip:AddDoubleLine(" ")
        GameTooltip:AddDoubleLine("XP: ",
            "|cFFFFFFFF" .. FormatLargeNumber(playerCurrXP) .. "/" ..
            FormatLargeNumber(playerMaxXP) .. " (" .. string.format("%.2f", playerPercent) .. "%)")
        GameTooltip:AddDoubleLine("XP left:",
            "|cFFFFFFFF" .. FormatLargeNumber(playerXPLeft) .. " (" ..
            string.format("%.2f", playerXPLeftPercent) .. "%)")
        GameTooltip:AddDoubleLine("Rested: ",
            "|cFFFFFFFF" .. FormatLargeNumber(restedXP) .. " (" ..
            string.format("%.2f", restedPercent) .. "%)")

        GameTooltip:Show()
    end)

    f.Bar:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

function XPBar:Update()
    local f = self.frame
    if not f then return end

    -- Defer visibility changes until out of combat
    if InCombatLockdown() then
        self.needsUpdate = true
        return
    end

    local showXP = UnitLevel("player") < GetMaxPlayerLevel()

    if not showXP then
        f:Hide()
        f:SetHeight(0.00000001)
        return
    end

    f:Show()
    f:SetHeight(CONFIG.STATUS_BAR_HEIGHT)

    local playerCurrXP = UnitXP("player")
    local playerMaxXP = UnitXPMax("player")
    if playerMaxXP == 0 then return end  -- guard against division by zero

    -- Exhaustion state determines bar color
    local exhaustionStateID = GetRestState()
    if exhaustionStateID == 1 then
        f.Bar:SetStatusBarTexture(TEX.XP_RESTED)
    else
        f.Bar:SetStatusBarTexture(TEX.XP_MAIN)
    end

    local playerPercent = 100 * playerCurrXP / playerMaxXP

    local restedXP = GetXPExhaustion() or 0
    local sizeX = CONFIG.STATUS_BAR_WIDTH

    -- Rested bar
    if restedXP > 0 then
        f.RestedBar:Show()
        f.RestedBar:SetMinMaxValues(0, playerMaxXP)

        if (playerCurrXP + restedXP > playerMaxXP) then
            f.RestedBar:SetValue(playerMaxXP)
            f.RestedBarMark:Hide()
        else
            f.RestedBar:SetValue(playerCurrXP + restedXP)
            f.RestedBarMark:Show()
            f.RestedBarMark:ClearAllPoints()
            f.RestedBarMark:SetPoint("LEFT",
                (playerCurrXP + restedXP) / playerMaxXP * sizeX - 1 - 7, 2)
        end
    else
        f.RestedBar:Hide()
        f.RestedBarMark:Hide()
    end

    -- Main bar
    f.Bar:SetMinMaxValues(0, playerMaxXP)
    f.Bar:SetValue(playerCurrXP)

    -- Text
    local shortCurr = FormatLargeNumber(playerCurrXP)
    local shortMax = FormatLargeNumber(playerMaxXP)
    f.Text:SetText("XP: " .. shortCurr .. "/" .. shortMax)

    local restedMax = playerMaxXP * 1.5
    local restedPercent = 100 * restedXP / restedMax
    local textPercent = " = " .. string.format("%.1f", playerPercent) .. "%"
    if restedPercent > 0 then
        textPercent = textPercent .. " (" .. string.format("%.1f", restedPercent) .. " % Rested)"
    end
    f.TextPercent:SetText(textPercent)
end
