-- ActionBars TBC - Main
-- Dragonflight-style action bars for Anniversary/TBC (standalone)
-- Adapted from DragonflightUI by Karl-Heinz Schneider

local VERSION = "1.0.0"
local CONFIG = ActionBarsTBC.CONFIG

local debugMode = false

-- ============================================================================
-- Frame references for bar positioning
-- ============================================================================
local barFrames = {}

-- ============================================================================
-- Hide Blizzard default art and decorations
-- ============================================================================
local function HideGryphons()
    if MainMenuBarLeftEndCap then MainMenuBarLeftEndCap:Hide() end
    if MainMenuBarRightEndCap then MainMenuBarRightEndCap:Hide() end
    if MainMenuBarTexture0 then MainMenuBarTexture0:Hide() end
    if MainMenuBarTexture1 then MainMenuBarTexture1:Hide() end
    if MainMenuBarTexture2 then MainMenuBarTexture2:Hide() end
    if MainMenuBarTexture3 then MainMenuBarTexture3:Hide() end
end

local function HideDefaultActionbarArt()
    -- Hide the status tracking bar manager (TBC)
    if StatusTrackingBarManager then
        StatusTrackingBarManager:Hide()
    end

    -- Hide stance bar art
    if StanceBar then
        local artParts = { "BackgroundArtLeft", "BackgroundArtMiddle", "BackgroundArtRight" }
        for _, v in ipairs(artParts) do
            if StanceBar[v] then
                StanceBar[v]:Hide()
                StanceBar[v]:ClearAllPoints()
                StanceBar[v]:SetTexture("")
            end
        end
    end

    -- Do NOT hide or alpha-out MainActionBar — it is the secure parent of
    -- ActionButton1-12.  Hiding it breaks drag/drop; SetAlpha(0) makes the
    -- buttons invisible.  Instead hide only its decorative sub-frames.
    if MainActionBar then
        if MainActionBar.EndCaps then
            MainActionBar.EndCaps:Hide()
        end
        if MainActionBar.QuickKeybindBottomShadow then MainActionBar.QuickKeybindBottomShadow:Hide() end
        if MainActionBar.QuickKeybindRightShadow then MainActionBar.QuickKeybindRightShadow:Hide() end
        if MainActionBar.QuickKeybindGlowLarge then MainActionBar.QuickKeybindGlowLarge:Hide() end
        if MainActionBar.QuickKeybindGlowSmall then MainActionBar.QuickKeybindGlowSmall:Hide() end
    end

    -- Hide MainMenuBar art (pre-TBC style)
    if MainMenuBar then
        MainMenuBar:SetSize(1, 1)
    end

    -- Hide XP and rep bars (we replace them)
    if MainMenuExpBar then
        MainMenuExpBar:Hide()
        hooksecurefunc(MainMenuExpBar, "Show", function()
            MainMenuExpBar:Hide()
        end)
    end
    if ReputationWatchBar then
        ReputationWatchBar:Hide()
        hooksecurefunc(ReputationWatchBar, "Show", function()
            ReputationWatchBar:Hide()
        end)
    end
    if MainMenuBarMaxLevelBar then
        MainMenuBarMaxLevelBar:Hide()
        hooksecurefunc(MainMenuBarMaxLevelBar, "Show", function()
            MainMenuBarMaxLevelBar:Hide()
        end)
    end

    -- Hide stance bar left/middle/right art (Classic style) — guard each separately
    if StanceBarLeft then StanceBarLeft:Hide() end
    if StanceBarMiddle then StanceBarMiddle:Hide() end
    if StanceBarRight then
        StanceBarRight:Hide()
        hooksecurefunc(StanceBarRight, "Show", function()
            if StanceBarLeft then StanceBarLeft:Hide() end
            if StanceBarMiddle then StanceBarMiddle:Hide() end
            StanceBarRight:Hide()
        end)
    end
end

-- ============================================================================
-- Remove Blizzard actionbar slide animations
-- ============================================================================
local function RemoveActionbarAnimations()
    local function removeAnim(bar)
        if not bar then return end
        local group = bar.slideOut
        if not group then return end

        for _, anim in ipairs({ group:GetAnimations() }) do
            if anim:GetObjectType() == "Translation" then
                anim:SetOffset(0, 0)
                anim:SetDuration(0.0001)
            end
        end
    end
    removeAnim(MainMenuBar)
    removeAnim(MultiBarRight)
    removeAnim(MultiBarLeft)
end

-- ============================================================================
-- Hide/show side bars (4 & 5) based on UI action bar settings
-- ============================================================================
local function SetBarVisible(baseName, count, anchorFrame, visible)
    if anchorFrame then
        if visible then anchorFrame:Show() else anchorFrame:Hide() end
    end
    for i = 1, count do
        local btn = _G[baseName .. i]
        if btn and btn.DFBorderFrame then
            if visible then btn.DFBorderFrame:Show() else btn.DFBorderFrame:Hide() end
        end
    end
end

local function HideSideBarsIfDisabled()
    -- Don't touch frames during combat to avoid ADDON_ACTION_BLOCKED
    if InCombatLockdown() then return end

    -- Use IsShown() directly on the Blizzard bar frames.  The MultiBarX_IsVisible()
    -- helper functions exist on the Anniversary client but return false at
    -- PLAYER_LOGIN time even for enabled bars (they depend on the action bar
    -- controller being fully ticked), causing DFBorderFrames to be incorrectly
    -- hidden.  IsShown() reflects the actual current frame state and is reliable
    -- once PLAYER_ENTERING_WORLD has fired.
    local bar2Visible = MultiBarBottomLeft ~= nil and MultiBarBottomLeft:IsShown()
    local bar3Visible = MultiBarBottomRight ~= nil and MultiBarBottomRight:IsShown()
    local bar4Visible = MultiBarLeft ~= nil and MultiBarLeft:IsShown()
    local bar5Visible = MultiBarRight ~= nil and MultiBarRight:IsShown()

    SetBarVisible("MultiBarLeftButton", 12, barFrames[4], bar4Visible)
    SetBarVisible("MultiBarRightButton", 12, barFrames[5], bar5Visible)
    SetBarVisible("MultiBarBottomLeftButton", 12, barFrames[2], bar2Visible)
    SetBarVisible("MultiBarBottomRightButton", 12, barFrames[3], bar3Visible)
end

-- Hook Blizzard's Show/Hide on the multibar parent frames so our DFBorderFrames
-- stay in sync when the player toggles bars in Interface Options.
local function HookMultiBarVisibility()
    if MultiBarLeft then
        hooksecurefunc(MultiBarLeft, "Show", function()
            if not InCombatLockdown() then
                SetBarVisible("MultiBarLeftButton", 12, barFrames[4], true)
            end
        end)
        hooksecurefunc(MultiBarLeft, "Hide", function()
            if not InCombatLockdown() then
                SetBarVisible("MultiBarLeftButton", 12, barFrames[4], false)
            end
        end)
    end
    if MultiBarRight then
        hooksecurefunc(MultiBarRight, "Show", function()
            if not InCombatLockdown() then
                SetBarVisible("MultiBarRightButton", 12, barFrames[5], true)
            end
        end)
        hooksecurefunc(MultiBarRight, "Hide", function()
            if not InCombatLockdown() then
                SetBarVisible("MultiBarRightButton", 12, barFrames[5], false)
            end
        end)
    end
end

-- ============================================================================
-- Position buttons within a bar (must be defined before RepositionBars)
-- ============================================================================
local function PositionButtons(baseName, count, anchorFrame, layout, rows)
    local btnSize = CONFIG.BUTTON_SIZE * CONFIG.BUTTON_SCALE
    local spacing = CONFIG.BUTTON_SPACING

    if layout == "horizontal" then
        for i = 1, count do
            local btn = _G[baseName .. i]
            if btn then
                btn:SetScale(CONFIG.BUTTON_SCALE)
                btn:ClearAllPoints()
                btn:SetPoint("BOTTOMLEFT", anchorFrame, "BOTTOMLEFT", (i - 1) * (btnSize + spacing) / CONFIG.BUTTON_SCALE, 0)
            end
        end
    elseif layout == "grid" then
        local cols = math.ceil(count / rows)
        for i = 1, count do
            local btn = _G[baseName .. i]
            if btn then
                btn:SetScale(CONFIG.BUTTON_SCALE)
                btn:ClearAllPoints()
                local col = ((i - 1) % cols)
                local row = math.floor((i - 1) / cols)
                btn:SetPoint("BOTTOMLEFT", anchorFrame, "BOTTOMLEFT",
                    col * (btnSize + spacing) / CONFIG.BUTTON_SCALE,
                    (rows - 1 - row) * (btnSize + spacing) / CONFIG.BUTTON_SCALE)
            end
        end
    end
end

-- ============================================================================
-- Set up bar positions and button spacing
-- ============================================================================
local function RepositionBars()
    -- Prevent Blizzard from repositioning our bars
    if ActionButton1 then
        ActionButton1.ignoreFramePositionManager = true
    end
    if MultiBarBottomLeft then
        MultiBarBottomLeft.ignoreFramePositionManager = true
    end
    if MultiBarBottomRight then
        MultiBarBottomRight.ignoreFramePositionManager = true
    end
    if MultiBarLeft then
        MultiBarLeft.ignoreFramePositionManager = true
    end
    if MultiBarRight then
        MultiBarRight.ignoreFramePositionManager = true
    end

    -- Bar width in screen pixels: 12 buttons at scaled size + 11 gaps
    local btnScreenSize = CONFIG.BUTTON_SIZE * CONFIG.BUTTON_SCALE
    local spacing = CONFIG.BUTTON_SPACING
    local barWidth = 12 * btnScreenSize + 11 * spacing
    local barHeight = btnScreenSize

    -- Create anchor frames for our bars
    -- Bar 1: Main action bar (bottom center, above rep bar)
    local bar1Frame = CreateFrame("Frame", "ActionBarsTBC_Bar1Frame", UIParent)
    bar1Frame:SetSize(barWidth, barHeight)
    bar1Frame:SetPoint("BOTTOM", "ActionBarsTBC_RepBar", "TOP", 0, 2)
    barFrames[1] = bar1Frame

    -- Bar 2: MultiBarBottomLeft (above bar 1)
    local bar2Frame = CreateFrame("Frame", "ActionBarsTBC_Bar2Frame", UIParent)
    bar2Frame:SetSize(barWidth, barHeight)
    bar2Frame:SetPoint("BOTTOM", bar1Frame, "TOP", 0, CONFIG.BUTTON_PADDING)
    barFrames[2] = bar2Frame

    -- Bar 3: MultiBarBottomRight (above bar 2)
    local bar3Frame = CreateFrame("Frame", "ActionBarsTBC_Bar3Frame", UIParent)
    bar3Frame:SetSize(barWidth, barHeight)
    bar3Frame:SetPoint("BOTTOM", bar2Frame, "TOP", 0, CONFIG.BUTTON_PADDING)
    barFrames[3] = bar3Frame

    -- Bar 4: MultiBarRight (right side, stacked vertically with 3 rows)
    local bar4Frame = CreateFrame("Frame", "ActionBarsTBC_Bar4Frame", UIParent)
    local sideBarBtnCount = CONFIG.SIDE_BAR_BUTTONS / CONFIG.SIDE_BAR_ROWS
    local sideBarWidth = sideBarBtnCount * btnScreenSize + (sideBarBtnCount - 1) * spacing
    local sideBarHeight = CONFIG.SIDE_BAR_ROWS * btnScreenSize + (CONFIG.SIDE_BAR_ROWS - 1) * spacing
    bar4Frame:SetSize(sideBarWidth, sideBarHeight)
    bar4Frame:SetPoint("RIGHT", bar2Frame, "LEFT", -64, 0)
    barFrames[4] = bar4Frame

    -- Bar 5: MultiBarLeft (left side, stacked vertically with 3 rows)
    local bar5Frame = CreateFrame("Frame", "ActionBarsTBC_Bar5Frame", UIParent)
    bar5Frame:SetSize(sideBarWidth, sideBarHeight)
    bar5Frame:SetPoint("LEFT", bar2Frame, "RIGHT", 64, 0)
    barFrames[5] = bar5Frame

    -- Position the actual action buttons
    PositionButtons("ActionButton", CONFIG.BAR1_BUTTONS, bar1Frame, "horizontal", 1)
    PositionButtons("MultiBarBottomLeftButton", 12, bar2Frame, "horizontal", 1)
    PositionButtons("MultiBarBottomRightButton", 12, bar3Frame, "horizontal", 1)
    PositionButtons("MultiBarLeftButton", 12, bar4Frame, "grid", CONFIG.SIDE_BAR_ROWS)
    PositionButtons("MultiBarRightButton", 12, bar5Frame, "grid", CONFIG.SIDE_BAR_ROWS)

    -- Hide side bars (4 & 5) if not enabled in the UI.
    HideSideBarsIfDisabled()

    -- Stance bar positioning: place all stance buttons in a tight row, scaled down
    local stanceScale = 0.75  -- 75% of default size
    if StanceButton1 then
        StanceButton1:SetScale(stanceScale)
        StanceButton1:ClearAllPoints()
        StanceButton1:SetPoint("BOTTOMLEFT", bar3Frame, "TOPLEFT", 0, 4)
        StanceButton1.ignoreFramePositionManager = true

        for i = 2, NUM_STANCE_SLOTS or 10 do
            local btn = _G["StanceButton" .. i]
            local prevBtn = _G["StanceButton" .. (i - 1)]
            if btn and prevBtn then
                btn:SetScale(stanceScale)
                btn:ClearAllPoints()
                btn:SetPoint("LEFT", prevBtn, "RIGHT", spacing, 0)
                btn.ignoreFramePositionManager = true
            end
        end
    end
end

-- ============================================================================
-- Pet bar styling
-- ============================================================================
local function StylePetBar()
    if PetActionBarFrame then
        PetActionBarFrame:ClearAllPoints()
        PetActionBarFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        PetActionBarFrame.ignoreFramePositionManager = true
    end

    -- Hide sliding textures
    if SlidingActionBarTexture0 then SlidingActionBarTexture0:SetTexture("") end
    if SlidingActionBarTexture1 then SlidingActionBarTexture1:SetTexture("") end

    for i = 1, 10 do
        local btn = _G["PetActionButton" .. i]
        if btn then
            btn:SetSize(30, 30)
            local normalTex2 = _G["PetActionButton" .. i .. "NormalTexture2"]
            if normalTex2 then normalTex2:SetSize(50, 50) end
        end
    end

    -- Spacing
    for i = 2, 10 do
        local btn = _G["PetActionButton" .. i]
        local prevBtn = _G["PetActionButton" .. (i - 1)]
        if btn and prevBtn then
            btn:ClearAllPoints()
            btn:SetPoint("LEFT", prevBtn, "RIGHT", 7, 0)
        end
    end

    -- Position pet bar above bar 3
    if PetActionButton1 and barFrames[3] then
        PetActionButton1:ClearAllPoints()
        PetActionButton1:SetPoint("BOTTOMLEFT", barFrames[3], "TOPLEFT", 0, 4)
    end
end

-- ============================================================================
-- Reposition action bar page up/down arrows next to the last action button
-- ============================================================================
local function RepositionPageArrows()
    local firstBtn = ActionButton1
    if not firstBtn then return end

    local upBtn = ActionBarUpButton
    local downBtn = ActionBarDownButton
    local pageText = MainMenuBarPageNumber

    -- Classic Anniversary uses MainActionBar.ActionBarPageNumber sub-frames
    if MainActionBar and MainActionBar.ActionBarPageNumber then
        local pageFrame = MainActionBar.ActionBarPageNumber
        upBtn = upBtn or pageFrame.UpButton
        downBtn = downBtn or pageFrame.DownButton
        pageText = pageText or pageFrame.Text
    end

    -- Create a small container frame anchored just left of ActionButton1
    local container = CreateFrame("Frame", "ActionBarsTBC_PageFrame", UIParent)
    container:SetSize(25, 40)
    container:SetPoint("RIGHT", firstBtn, "LEFT", -2, 0)
    container:SetScale(CONFIG.BUTTON_SCALE)
    container:SetFrameStrata("MEDIUM")
    container:SetFrameLevel(6)

    if upBtn then
        upBtn:SetParent(container)
        upBtn:ClearAllPoints()
        upBtn:SetPoint("CENTER", container, "TOP", 0, -4)
        upBtn:SetFrameStrata("MEDIUM")
        upBtn:SetFrameLevel(7)
        upBtn.ignoreFramePositionManager = true
    end

    if downBtn then
        downBtn:SetParent(container)
        downBtn:ClearAllPoints()
        downBtn:SetPoint("CENTER", container, "BOTTOM", 0, 4)
        downBtn:SetFrameStrata("MEDIUM")
        downBtn:SetFrameLevel(7)
        downBtn.ignoreFramePositionManager = true
    end

    if pageText then
        pageText:SetParent(container)
        pageText:ClearAllPoints()
        pageText:SetPoint("CENTER", container, "CENTER", 0, 0)
        pageText:SetJustifyH("CENTER")

        -- Blizzard re-anchors the page text on page changes; re-apply our position
        hooksecurefunc(pageText, "SetPoint", function()
            if pageText._repositioning then return end
            pageText._repositioning = true
            pageText:ClearAllPoints()
            pageText:SetPoint("CENTER", container, "CENTER", 0, 0)
            pageText._repositioning = false
        end)
    end
end

-- ============================================================================
-- Hide the green latency/performance bar
-- ============================================================================
local function HideLatencyBar()
    local perfBars = {
        "MainMenuBarPerformanceBar",
        "MainMenuBarPerformanceBarFrame",
        "MainMenuBarPerformanceBarFrameButton",
    }
    for _, name in ipairs(perfBars) do
        local f = _G[name]
        if f then
            f:Hide()
            f:SetAlpha(0)
            if f.UnregisterAllEvents then f:UnregisterAllEvents() end
            hooksecurefunc(f, "Show", function(self) self:Hide() end)
        end
    end

    -- StreamingIcon (download indicator)
    if StreamingIcon then
        StreamingIcon:Hide()
        StreamingIcon:SetAlpha(0)
    end
end

-- ============================================================================
-- Reposition the built-in FPS display (Ctrl+R) above the action bars
-- ============================================================================
local function RepositionFramerateDisplay()
    if not FramerateLabel then return end
    local microAnchor = ActionBarsTBC.MicroMenu and ActionBarsTBC.MicroMenu.anchorFrame
    if microAnchor then
        FramerateLabel:ClearAllPoints()
        FramerateLabel:SetPoint("RIGHT", microAnchor, "LEFT", -50, 0)
    end
end

-- ============================================================================
-- Always show action bars CVar (controls both bar visibility and empty-slot grid)
-- ============================================================================
local function ForceShowActionBars()
    SetCVar("alwaysShowActionBars", 1)
end

-- ============================================================================
-- Main initialization
-- ============================================================================
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ActionBars TBC]|r v" .. VERSION .. " loaded. Type /ab for commands.")

        -- Initialize saved variables
        ActionBarsTBC_DB = ActionBarsTBC_DB or {}

        ForceShowActionBars()

        -- Hide default Blizzard art
        HideGryphons()
        HideDefaultActionbarArt()
        RemoveActionbarAnimations()
        HideLatencyBar()

        -- Create XP and Rep bars first (other things anchor to them)
        ActionBarsTBC.XPBar:Create()
        ActionBarsTBC.XPBar:Update()

        ActionBarsTBC.RepBar:Create()
        ActionBarsTBC.RepBar:Update()

        -- Reposition action bars
        RepositionBars()

        -- Style all action buttons with Dragonflight textures
        local allBars = {
            { base = "ActionButton", count = 12 },
            { base = "MultiBarBottomLeftButton", count = 12 },
            { base = "MultiBarBottomRightButton", count = 12 },
            { base = "MultiBarLeftButton", count = 12 },
            { base = "MultiBarRightButton", count = 12 },
        }

        for _, barInfo in ipairs(allBars) do
            local buttons = {}
            for i = 1, barInfo.count do
                local btn = _G[barInfo.base .. i]
                if btn then
                    table.insert(buttons, btn)
                end
            end
            ActionBarsTBC.Buttons:StyleBar(buttons)
        end

        -- Hook Blizzard multibar Show/Hide so toggling in Interface Options
        -- keeps our DFBorderFrames in sync going forward.
        HookMultiBarVisibility()

        -- Hook range indicator
        ActionBarsTBC.Buttons:HookRangeIndicator()

        -- Style pet bar
        StylePetBar()

        -- Reposition micro menu FIRST (bags anchor on top of it)
        if CONFIG.STYLE_MICRO_MENU then
            ActionBarsTBC.MicroMenu:Reposition()
        end

        -- Style bags (positioned on top of micro menu)
        if CONFIG.STYLE_BAGS then
            ActionBarsTBC.Bags:Style()
        end

        -- Vehicle exit button & possess bar
        ActionBarsTBC.VehiclePossess:Init()

        -- Position the up/down page arrows next to the action bar
        RepositionPageArrows()

        -- Move the built-in FPS display (Ctrl+R) above the action bars
        RepositionFramerateDisplay()

        -- Listen for bar visibility changes (user toggling bars in UI settings).
        -- PLAYER_ENTERING_WORLD fires after the action bar controller has fully
        -- initialized, so IsShown() values are stable — use it for the first
        -- hide pass now that DFBorderFrames exist from StyleBar above.
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("CVAR_UPDATE")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("UPDATE_MULTI_CAST_ACTIONBAR")
    elseif event == "PLAYER_ENTERING_WORLD"
        or event == "CVAR_UPDATE"
        or event == "UPDATE_MULTI_CAST_ACTIONBAR" then
        HideSideBarsIfDisabled()
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- Retry bar visibility updates that were skipped during combat
        HideSideBarsIfDisabled()
    end
end)

-- ============================================================================
-- Slash commands
-- ============================================================================
SLASH_ACTIONBARSTBC1 = "/ab"
SLASH_ACTIONBARSTBC2 = "/actionbars"
SlashCmdList["ACTIONBARSTBC"] = function(msg)
    if msg == "status" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff========== ActionBars TBC Status ==========|r")
        DEFAULT_CHAT_FRAME:AddMessage("Version: " .. VERSION)
        DEFAULT_CHAT_FRAME:AddMessage("Button size: " .. CONFIG.BUTTON_SIZE .. " (scale " .. CONFIG.BUTTON_SCALE .. ")")
        DEFAULT_CHAT_FRAME:AddMessage("Gryphons hidden: " .. (CONFIG.HIDE_GRYPHONS and "|cff00FF00YES|r" or "|cffFF0000NO|r"))
        DEFAULT_CHAT_FRAME:AddMessage("XP bar: " .. (CONFIG.SHOW_XP_BAR and "|cff00FF00ON|r" or "|cffFF0000OFF|r"))
        DEFAULT_CHAT_FRAME:AddMessage("Rep bar: " .. (CONFIG.SHOW_REP_BAR and "|cff00FF00ON|r" or "|cffFF0000OFF|r"))
        DEFAULT_CHAT_FRAME:AddMessage("Debug: " .. (debugMode and "|cff00FF00ON|r" or "|cffFF0000OFF|r"))
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff==========================================|r")

    elseif msg == "debug" then
        debugMode = not debugMode
        DEFAULT_CHAT_FRAME:AddMessage("Debug mode: " .. (debugMode and "|cff00FF00ON|r" or "|cffFF0000OFF|r"))

    elseif msg == "reload" then
        ReloadUI()

    else
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ActionBars TBC] Commands:|r")
        DEFAULT_CHAT_FRAME:AddMessage("/ab status - Show detailed status")
        DEFAULT_CHAT_FRAME:AddMessage("/ab debug - Toggle debug mode")
        DEFAULT_CHAT_FRAME:AddMessage("/ab reload - Reload UI")
    end
end
