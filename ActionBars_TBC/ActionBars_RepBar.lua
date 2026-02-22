-- ActionBars TBC - Reputation Bar
-- Dragonflight-style reputation bar (standalone from DragonflightUI)

local TEX = ActionBarsTBC.Textures
local CONFIG = ActionBarsTBC.CONFIG

-- Rep Bar module
local RepBar = {}
ActionBarsTBC.RepBar = RepBar

function RepBar:Create()
    local sizeX, sizeY = CONFIG.STATUS_BAR_WIDTH, CONFIG.STATUS_BAR_HEIGHT

    local f = CreateFrame("Frame", "ActionBarsTBC_RepBar", UIParent)
    f:SetSize(sizeX, sizeY)
    f:SetPoint("BOTTOM", "ActionBarsTBC_XPBar", "TOP", 0, 0)
    self.frame = f

    -- Background
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(TEX.XP_BG)
    bg:SetTexCoord(0, 0.55517578, 0, 1)
    f.Background = bg

    -- Status bar
    f.Bar = CreateFrame("StatusBar", nil, f)
    f.Bar:SetPoint("TOPLEFT", 0, 0)
    f.Bar:SetPoint("BOTTOMRIGHT", 0, 0)
    f.Bar:SetStatusBarTexture(TEX.REP_BASE)

    -- Border overlay
    local border = f.Bar:CreateTexture(nil, "OVERLAY")
    border:SetTexture(TEX.XP_OVERLAY)
    border:SetTexCoord(0, 0.55517578, 0, 1)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetPoint("BOTTOMRIGHT", 0, 0)
    f.Border = border

    -- Text
    f.Bar:EnableMouse(true)
    f.Text = f.Bar:CreateFontString(nil, "HIGHLIGHT", "SystemFont_Outline_Small")
    f.Text:SetTextColor(1, 1, 1, 1)
    f.Text:SetText("")
    f.Text:SetPoint("CENTER", 0, 1)

    -- Click to open reputation panel
    f.Bar:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and not InCombatLockdown() then
            ToggleCharacter("ReputationFrame")
        end
    end)

    -- Events
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("UPDATE_FACTION")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" then
            if RepBar.needsUpdate then
                RepBar.needsUpdate = false
                RepBar:Update()
            end
        else
            RepBar:Update()
        end
    end)
end

function RepBar:Update()
    local f = self.frame
    if not f then return end

    -- Defer visibility changes until out of combat
    if InCombatLockdown() then
        self.needsUpdate = true
        return
    end

    local name, standing, min, max, value
    if GetWatchedFactionInfo then
        name, standing, min, max, value = GetWatchedFactionInfo()
    end

    if not name then
        f:Hide()
        f:SetHeight(0.00000001)
        return
    end

    f:Show()
    f:SetHeight(CONFIG.STATUS_BAR_HEIGHT)

    local shortLower = FormatLargeNumber(value - min)
    local shortUpper = FormatLargeNumber(max - min)

    f.Text:SetText(name .. " " .. shortLower .. " / " .. shortUpper)
    f.Bar:SetMinMaxValues(0, max - min)
    f.Bar:SetValue(value - min)

    -- Color based on standing
    if standing == 1 or standing == 2 then
        -- Hated, Hostile
        f.Bar:SetStatusBarTexture(TEX.REP_RED)
    elseif standing == 3 then
        -- Unfriendly
        f.Bar:SetStatusBarTexture(TEX.REP_ORANGE)
    elseif standing == 4 then
        -- Neutral
        f.Bar:SetStatusBarTexture(TEX.REP_YELLOW)
    else
        -- Friendly, Honored, Revered, Exalted
        f.Bar:SetStatusBarTexture(TEX.REP_GREEN)
    end
end
