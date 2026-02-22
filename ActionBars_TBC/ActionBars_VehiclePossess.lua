-- ActionBars TBC - Vehicle Exit Button & Possess Bar
-- Repositions the vehicle leave button and possess bar to work with our layout

local ADDON_NAME = "ActionBars_TBC"
local CONFIG = ActionBarsTBC.CONFIG

local VehiclePossess = {}
ActionBarsTBC.VehiclePossess = VehiclePossess

-- ============================================================================
-- Vehicle Exit Button
-- ============================================================================
-- Blizzard's MainMenuBarVehicleLeaveButton shows when entering a vehicle or
-- taxi. We reposition it near our action bars and handle show/hide events.

local function UpdateVehicleButton()
    local btn = MainMenuBarVehicleLeaveButton
    if not btn then return end

    local showButton = false

    if CanExitVehicle and CanExitVehicle() then
        showButton = true
    elseif UnitOnTaxi and UnitOnTaxi("player") then
        showButton = true
    end

    -- Also check ActionBarController state if available
    if showButton and ActionBarController_GetCurrentActionBarState and LE_ACTIONBAR_STATE_MAIN then
        if ActionBarController_GetCurrentActionBarState() ~= LE_ACTIONBAR_STATE_MAIN then
            showButton = false
        end
    end

    if showButton then
        btn:Show()
        btn:Enable()
    else
        btn:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
        btn:UnlockHighlight()
        btn:Hide()
    end
end

function VehiclePossess:SetupVehicleButton()
    local btn = MainMenuBarVehicleLeaveButton
    if not btn then return end

    -- Create an anchor frame for the vehicle leave button
    local anchor = CreateFrame("Frame", "ActionBarsTBC_VehicleLeaveAnchor", UIParent)
    anchor:SetSize(32, 32)
    anchor:SetPoint("CENTER", UIParent, "CENTER", -215, -285)
    self.vehicleAnchor = anchor

    -- Reposition the Blizzard button onto our anchor
    btn.ignoreFramePositionManager = true
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    btn:SetScale(1.25)

    -- Register events for show/hide logic
    local eventFrame = CreateFrame("Frame")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
    eventFrame:RegisterEvent("UPDATE_MULTI_CAST_ACTIONBAR")
    eventFrame:RegisterEvent("UNIT_ENTERED_VEHICLE")
    eventFrame:RegisterEvent("UNIT_EXITED_VEHICLE")
    eventFrame:RegisterEvent("VEHICLE_UPDATE")

    eventFrame:SetScript("OnEvent", function(self, event, ...)
        UpdateVehicleButton()
    end)
end

-- ============================================================================
-- Possess Bar
-- ============================================================================
-- PossessBarFrame contains PossessButton1 and PossessButton2.
-- Shown during Mind Control and similar effects.
-- We reposition it above bar 3 (or bar 2 if bar 3 is hidden).

function VehiclePossess:SetupPossessBar()
    if not PossessBarFrame then return end

    PossessBarFrame.ignoreFramePositionManager = true

    -- Hide default possess bar background art
    if PossessBackground1 then PossessBackground1:SetTexture("") end
    if PossessBackground2 then PossessBackground2:SetTexture("") end

    -- Move the Blizzard PossessActionBar ghost off-screen if it exists
    if PossessActionBar then
        PossessActionBar:SetClampedToScreen(false)
        PossessActionBar.ignoreFramePositionManager = true
        PossessActionBar:ClearAllPoints()
        PossessActionBar:SetPoint("BOTTOM", UIParent, "TOP", 0, 500)
    end

    -- Position the possess bar above our action bars
    self:RepositionPossessBar()

    -- Re-anchor when possess bar is shown (Blizzard may re-position it)
    hooksecurefunc(PossessBarFrame, "Show", function()
        VehiclePossess:RepositionPossessBar()
    end)
end

function VehiclePossess:RepositionPossessBar()
    if not PossessBarFrame then return end

    -- Determine the anchor: prefer bar 3 frame, fall back to bar 2, then bar 1
    local anchorFrame = _G["ActionBarsTBC_Bar3Frame"]
        or _G["ActionBarsTBC_Bar2Frame"]
        or _G["ActionBarsTBC_Bar1Frame"]

    if not anchorFrame then return end

    -- If player has stances, add offset to avoid overlapping the stance bar
    local yOffset = 2
    local numStances = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
    if numStances > 0 and StanceButton1 then
        -- Stance buttons are scaled to 0.75, default size ~36
        local stanceHeight = 36 * 0.75
        yOffset = yOffset + stanceHeight + 4
    end

    PossessBarFrame:ClearAllPoints()
    PossessBarFrame:SetPoint("BOTTOMLEFT", anchorFrame, "TOPLEFT", -4, yOffset)
    PossessBarFrame:SetScale(1.0)

    -- Tighten possess button spacing
    if PossessButton1 and PossessButton2 then
        PossessButton2:ClearAllPoints()
        PossessButton2:SetPoint("LEFT", PossessButton1, "RIGHT", 4, 0)
    end
end

-- ============================================================================
-- Init (called from ActionBars_Main.lua)
-- ============================================================================
function VehiclePossess:Init()
    self:SetupVehicleButton()
    self:SetupPossessBar()
end
