-- ActionBars TBC - Micro Menu
-- Positions micro menu at the bottom-right, with bags on top
-- Layout based on DragonflightUI: micro menu at BOTTOMRIGHT (0,0), bags at (0,50)

local CONFIG = ActionBarsTBC.CONFIG

local MicroMenu = {}
ActionBarsTBC.MicroMenu = MicroMenu

function MicroMenu:Reposition()
    local microScale = 0.85  -- 85% of default size
    if MicroMenuContainer then
        MicroMenuContainer.ignoreFramePositionManager = true
        MicroMenuContainer:SetScale(microScale)
        ActionBarsTBC.LockFramePosition(MicroMenuContainer, "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
        self.anchorFrame = MicroMenuContainer
    elseif _G["MicroMenu"] then
        -- Access the Blizzard global explicitly to avoid shadowing by this local module table
        local blizzMicroMenu = _G["MicroMenu"]
        blizzMicroMenu.ignoreFramePositionManager = true
        blizzMicroMenu:SetScale(microScale)
        ActionBarsTBC.LockFramePosition(blizzMicroMenu, "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
        self.anchorFrame = blizzMicroMenu
    else
        if CharacterMicroButton then
            self.anchorFrame = CharacterMicroButton
        end
    end
end
