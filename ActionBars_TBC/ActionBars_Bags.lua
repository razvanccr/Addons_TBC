-- ActionBars TBC - Bag Styling
-- Dragonflight-style bag buttons with expand/collapse toggle
-- Bags positioned on top of the micro menu at the bottom-right

local TEX = ActionBarsTBC.Textures
local CONFIG = ActionBarsTBC.CONFIG

local Bags = {}
ActionBarsTBC.Bags = Bags

local BAG_SCALE = 0.7
local BAG_SPACING = 2

-- ================================================================
-- Position and scale individual bag slots to the left of backpack
-- ================================================================
function Bags:LayoutBagSlots()
    local anchor = self.toggleBtn
    local offsetX = -BAG_SPACING

    for i = 0, 3 do
        local slot = _G["CharacterBag" .. i .. "Slot"]
        if slot then
            slot:SetScale(BAG_SCALE)
            slot:ClearAllPoints()
            slot:SetPoint("RIGHT", anchor, "LEFT", offsetX, 0)
            anchor = slot
        end
    end

    if KeyRingButton then
        KeyRingButton:SetScale(BAG_SCALE)
        KeyRingButton:ClearAllPoints()
        KeyRingButton:SetPoint("RIGHT", anchor, "LEFT", offsetX, 0)
    end
end

-- ================================================================
-- Toggle expand/collapse of bag slots
-- ================================================================
function Bags:SetExpanded(expanded)
    ActionBarsTBC_DB.bagsExpanded = expanded

    for i = 0, 3 do
        local slot = _G["CharacterBag" .. i .. "Slot"]
        if slot then
            if expanded then
                slot:Show()
            else
                slot:Hide()
            end
        end
    end

    if KeyRingButton then
        if expanded then
            KeyRingButton:Show()
        else
            KeyRingButton:Hide()
        end
    end

    -- Rotate the toggle arrow: 0 = collapsed (arrow points left), pi = expanded (arrow points right)
    if self.toggleBtn then
        local rotation = expanded and math.pi or 0
        self.toggleBtn:GetNormalTexture():SetRotation(rotation)
        self.toggleBtn:GetPushedTexture():SetRotation(rotation)
        self.toggleBtn:GetHighlightTexture():SetRotation(rotation)
    end
end

-- ================================================================
-- Create the expand/collapse toggle arrow button
-- ================================================================
function Bags:CreateToggleButton()
    local base = TEX.BAG_SLOTS

    local f = CreateFrame("Button", "ActionBarsTBC_BagToggle", MainMenuBarBackpackButton)
    f:SetSize(16, 30)
    f:SetScale(0.5)
    f:ClearAllPoints()
    f:SetPoint("RIGHT", MainMenuBarBackpackButton, "LEFT", 0, 0)

    f:SetNormalTexture(base)
    f:SetPushedTexture(base)
    f:SetHighlightTexture(base)

    -- TexCoords for the small arrow region of bagslots2x
    local left, right, top, bottom = 0.951171875, 0.982421875, 0.015625, 0.25
    f:GetNormalTexture():SetTexCoord(left, right, top, bottom)
    f:GetPushedTexture():SetTexCoord(left, right, top, bottom)
    f:GetHighlightTexture():SetTexCoord(left, right, top, bottom)

    f:SetScript("OnClick", function()
        Bags:SetExpanded(not ActionBarsTBC_DB.bagsExpanded)
    end)

    self.toggleBtn = f
end

-- ================================================================
-- Hook Show on bag slots so Blizzard's Layout() can't override us
-- ================================================================
function Bags:HookBagSlotVisibility()
    -- Hook each bag slot: if we're collapsed, immediately re-hide after Blizzard shows it
    for i = 0, 3 do
        local slot = _G["CharacterBag" .. i .. "Slot"]
        if slot then
            hooksecurefunc(slot, "Show", function()
                if not ActionBarsTBC_DB.bagsExpanded then
                    slot:Hide()
                end
            end)
        end
    end

    if KeyRingButton then
        hooksecurefunc(KeyRingButton, "Show", function()
            if not ActionBarsTBC_DB.bagsExpanded then
                KeyRingButton:Hide()
            end
        end)
    end
end

function Bags:Style()
    -- ================================================================
    -- Position bags above the micro menu (micro menu is ~30px tall at y=0)
    -- ================================================================
    local bagYOffset = 38
    ActionBarsTBC.LockFramePosition(MainMenuBarBackpackButton, "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, bagYOffset)
    MainMenuBarBackpackButton.ignoreFramePositionManager = true

    -- Also prevent BagsBar from being repositioned by Blizzard
    if BagsBar then
        BagsBar.ignoreFramePositionManager = true
        ActionBarsTBC.LockFramePosition(BagsBar, "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, bagYOffset)
    end

    -- ================================================================
    -- Style the main backpack button
    -- ================================================================
    do
        local texture = TEX.BIG_BAG
        local highlight = TEX.BIG_BAG_HIGHLIGHT

        MainMenuBarBackpackButton:SetScale(1.0)
        SetItemButtonTexture(MainMenuBarBackpackButton, texture)
        MainMenuBarBackpackButton:SetHighlightTexture(highlight)
        MainMenuBarBackpackButton:SetPushedTexture(highlight)
        MainMenuBarBackpackButton:SetCheckedTexture(highlight)

        MainMenuBarBackpackButtonNormalTexture:Hide()
        MainMenuBarBackpackButtonNormalTexture:SetTexture()

        if not MainMenuBarBackpackButton.ABTBCBorder then
            local cutout = TEX.BAG_CUTOUT
            local border = MainMenuBarBackpackButton:CreateTexture("ActionBarsTBC_BigBagBorder")
            border:SetTexture(cutout)
            border:SetPoint("TOPLEFT", MainMenuBarBackpackButton, "TOPLEFT", 0, 0)
            border:SetPoint("BOTTOMRIGHT", MainMenuBarBackpackButton, "BOTTOMRIGHT", 0, 0)
            MainMenuBarBackpackButton.ABTBCBorder = border
        end
    end

    -- ================================================================
    -- Prevent Blizzard from repositioning bag slots
    -- ================================================================
    for i = 0, 3 do
        local slot = _G["CharacterBag" .. i .. "Slot"]
        if slot then
            slot.ignoreFramePositionManager = true
        end
    end

    if KeyRingButton then
        KeyRingButton.ignoreFramePositionManager = true
    end

    -- ================================================================
    -- Create the toggle arrow, position bag slots, hook visibility, apply saved state
    -- ================================================================
    self:CreateToggleButton()
    self:LayoutBagSlots()
    self:HookBagSlotVisibility()

    if ActionBarsTBC_DB.bagsExpanded == nil then
        ActionBarsTBC_DB.bagsExpanded = false
    end
    self:SetExpanded(ActionBarsTBC_DB.bagsExpanded)
end
