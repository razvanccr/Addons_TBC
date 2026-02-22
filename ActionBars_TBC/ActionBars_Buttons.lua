-- ActionBars TBC - Button Styling
-- Dragonflight-style button textures and icon masks (from DragonflightUI)

local TEX = ActionBarsTBC.Textures
local CONFIG = ActionBarsTBC.CONFIG

local Buttons = {}
ActionBarsTBC.Buttons = Buttons

-- Texture coordinates from DragonflightUI uiactionbar2x atlas
local COORDS = {
    -- iconframe (normal state)
    NORMAL = { 0.701171875, 0.880859375, 0.31689453125, 0.36083984375 },
    -- iconframe-border (equipped/border)
    BORDER = { 0.701171875, 0.880859375, 0.36181640625, 0.40576171875 },
    -- iconframe-down (pushed)
    PUSHED = { 0.701171875, 0.880859375, 0.43017578125, 0.47412109375 },
    -- iconframe-mouseover (highlight/checked)
    HIGHLIGHT = { 0.701171875, 0.880859375 + 18 * 0.0001, 0.52001953125, 0.56396484375 + 6 * 0.0001 },
    -- flash
    FLASH = { 0.701172, 0.880859, 0.475098, 0.519043 },
    -- flyout border shadow
    FLYOUT_SHADOW = { 0.701172, 0.904297, 0.163574, 0.214355 },
    -- flyout arrow
    FLYOUT_ARROW = { 0.884766, 0.955078, 0.438965, 0.445801 },
    -- floating BG
    FLOATING_BG = { 0.707031, 0.886719, 0.401367, 0.445312 },
}

-- Style a single action button to match Dragonflight look
function Buttons:StyleButton(btn)
    local textureRef = TEX.ACTIONBAR
    local textureRefTwo = TEX.ACTIONBAR_2X
    local btnName = btn:GetName()

    btn:SetSize(CONFIG.BUTTON_SIZE, CONFIG.BUTTON_SIZE)

    -- Icon
    local icon = _G[btnName .. "Icon"]
    if icon then
        icon:SetSize(CONFIG.BUTTON_SIZE, CONFIG.BUTTON_SIZE)
        btn.Icon = icon

        -- Apply round mask to icon
        local mask
        if btn.IconMask then
            mask = btn.IconMask
        else
            mask = btn:CreateMaskTexture("ActionBarsTBC_IconMask")
        end
        mask:SetAllPoints(icon)
        mask:SetTexture(TEX.MASK_NEW)
        mask:SetSize(CONFIG.BUTTON_SIZE, CONFIG.BUTTON_SIZE)
        btn.Mask = mask
        icon:AddMaskTexture(mask)
    end

    -- Cooldown
    local cd = _G[btnName .. "Cooldown"]
    if cd then
        cd:SetSwipeTexture(TEX.MASK_NEW_ALPHA)
        cd:SetSize(CONFIG.BUTTON_SIZE, CONFIG.BUTTON_SIZE)
        cd:ClearAllPoints()
        cd:SetPoint("TOPLEFT", btn, "TOPLEFT", 0.3, 0)
        cd:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0.2, 0)
    end

    -- FloatingBG — hide the original (it's on the button and would disappear
    -- when Blizzard hides the button). We recreate it on the independent border
    -- frame in ReplaceNormalTexture.
    local floatingBG = _G[btnName .. "FloatingBG"]
    if floatingBG then
        floatingBG:SetAlpha(0)
    end

    -- Border (equipped item glow)
    local border = _G[btnName .. "Border"]
    if border then
        border:ClearAllPoints()
        border:SetSize(46, 45)
        border:SetPoint("TOPLEFT")
        border:SetTexture(textureRefTwo)
        border:SetTexCoord(unpack(COORDS.BORDER))
        border:SetDrawLayer("OVERLAY")
    end

    -- Normal texture (icon frame) — do NOT modify the original NormalTexture
    -- here. It is a child of a secure frame and modifying it taints the button.
    -- ReplaceNormalTexture() handles this by creating an overlay on top and
    -- zeroing the original's alpha.

    -- Pushed texture
    local pushed = btn:GetPushedTexture()
    if pushed then
        pushed:ClearAllPoints()
        pushed:SetSize(46, 45)
        pushed:SetPoint("TOPLEFT")
        pushed:SetTexture(textureRefTwo)
        pushed:SetTexCoord(unpack(COORDS.PUSHED))
    end

    -- Highlight texture (hide default, use fake highlight on top)
    local highlight = btn:GetHighlightTexture()
    if highlight then
        highlight:ClearAllPoints()
        highlight:SetSize(46, 45)
        highlight:SetPoint("TOPLEFT")
        highlight:SetTexture(textureRefTwo)
        highlight:SetTexCoord(unpack(COORDS.HIGHLIGHT))

        -- Create fake highlight on top layer to avoid depth issues
        local ontop = CreateFrame("Frame", btnName .. "ABTBCOnTopFrame", btn)
        ontop:SetFrameStrata("MEDIUM")
        ontop:SetFrameLevel(5)
        ontop:SetPoint("TOPLEFT")
        ontop:SetPoint("BOTTOMRIGHT")

        local fakeHL = ontop:CreateTexture(btnName .. "ABTBCFakeHighlight", "ARTWORK")
        fakeHL:ClearAllPoints()
        fakeHL:SetSize(46, 45)
        fakeHL:SetPoint("TOPLEFT")
        fakeHL:SetTexture(textureRefTwo)
        fakeHL:SetTexCoord(unpack(COORDS.HIGHLIGHT))
        fakeHL:Hide()

        highlight:SetTexture("")

        btn:HookScript("OnEnter", function()
            fakeHL:Show()
        end)
        btn:HookScript("OnLeave", function()
            fakeHL:Hide()
        end)
    end

    -- Checked texture
    if btn.GetCheckedTexture then
        local checked = btn:GetCheckedTexture()
        if checked then
            checked:ClearAllPoints()
            checked:SetSize(46, 45)
            checked:SetPoint("TOPLEFT")
            checked:SetTexture(textureRefTwo)
            checked:SetTexCoord(unpack(COORDS.HIGHLIGHT))
        end
    end

    -- Flyout border shadow
    local flyoutBorderShadow = _G[btnName .. "FlyoutBorderShadow"]
    if flyoutBorderShadow then
        flyoutBorderShadow:ClearAllPoints()
        flyoutBorderShadow:SetSize(52, 52)
        flyoutBorderShadow:SetTexture(textureRefTwo)
        flyoutBorderShadow:SetTexCoord(unpack(COORDS.FLYOUT_SHADOW))
        flyoutBorderShadow:SetPoint("CENTER", icon or btn, "CENTER", -0.3, 0.6)
        flyoutBorderShadow:SetDrawLayer("ARTWORK", -1)
    end

    -- Flyout arrow
    local flyoutArrow = _G[btnName .. "FlyoutArrow"]
    if flyoutArrow then
        flyoutArrow:ClearAllPoints()
        flyoutArrow:SetSize(18, 6)
        flyoutArrow:SetTexture(textureRefTwo)
        flyoutArrow:SetTexCoord(unpack(COORDS.FLYOUT_ARROW))
        flyoutArrow:SetPoint("TOP", btn, "TOP", 0, 6)
    end

    -- Flash
    local flash = _G[btnName .. "Flash"]
    if flash then
        flash:ClearAllPoints()
        flash:SetSize(46, 45)
        flash:SetPoint("TOPLEFT")
        flash:SetTexture(textureRefTwo)
        flash:SetTexCoord(unpack(COORDS.FLASH))
        flash:SetDrawLayer("OVERLAY")
    end

    -- Hide TBC-specific slot background
    if btn.SlotBackground then
        btn.SlotBackground:Hide()
    end

    -- Hotkey text positioning
    local hotkey = btn.HotKey or _G[btnName .. "HotKey"]
    if hotkey then
        hotkey:ClearAllPoints()
        hotkey:SetSize(36, 10)
        hotkey:SetPoint("TOPRIGHT", -5, -5)
    end

    -- Macro name positioning
    local macroName = _G[btnName .. "Name"]
    if macroName then
        macroName:ClearAllPoints()
        macroName:SetSize(46, 10)
        macroName:SetPoint("BOTTOM", 0, 2)
    end

    -- Count text positioning
    local count = _G[btnName .. "Count"]
    if count then
        count:ClearAllPoints()
        count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -5, 5)
        local fontFile, _, flags = count:GetFont()
        if fontFile then
            count:SetFont(fontFile, 16, flags)
        end
    end
end

-- Create the DF-style border frame for a button.
-- The border lives on a SEPARATE frame parented to UIParent, NOT to the
-- action button itself.  This is critical because Blizzard's secure
-- UpdateShownButtons calls SetShown(false) on empty-slot buttons, which
-- hides the entire button and all its children.  By using an independent
-- frame we keep the border visible even when the button is hidden.
function Buttons:ReplaceNormalTexture(btn)
    local btnName = btn:GetName()
    local textureRefTwo = TEX.ACTIONBAR_2X

    -- Make Blizzard's normal texture invisible.
    local normal = btn:GetNormalTexture()
    if normal then
        normal:SetAlpha(0)
    end

    -- Create an independent frame that follows the button's position
    local borderFrame = CreateFrame("Frame", btnName .. "ABTBCBorderFrame", UIParent)
    borderFrame:SetSize(46, 45)
    borderFrame:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    borderFrame:SetScale(btn:GetScale())
    borderFrame:SetFrameStrata("MEDIUM")
    borderFrame:SetFrameLevel(2)

    -- FloatingBG (empty slot background) on the independent frame
    local textureRef = TEX.ACTIONBAR
    local bgTex = borderFrame:CreateTexture(btnName .. "ABTBCFloatingBG", "BACKGROUND")
    bgTex:SetAllPoints()
    bgTex:SetTexture(textureRef)
    bgTex:SetTexCoord(unpack(COORDS.FLOATING_BG))

    -- DF-style icon frame border on the independent frame
    local newNormal = borderFrame:CreateTexture(btnName .. "ABTBCNormalReplacement", "ARTWORK")
    newNormal:SetAllPoints()
    newNormal:SetTexture(textureRefTwo)
    newNormal:SetTexCoord(unpack(COORDS.NORMAL))

    btn.DFNormalTexture = newNormal
    btn.DFBorderFrame = borderFrame
end

-- Style all buttons in a bar
function Buttons:StyleBar(buttons)
    for i = 1, #buttons do
        self:StyleButton(buttons[i])
        self:ReplaceNormalTexture(buttons[i])
    end
end

-- Hook range and usability indicators for all action buttons.
-- Delegates all color decisions to UpdateRangeAndUsable so that range and
-- mana/usability state are always evaluated together, preventing one from
-- overwriting the other inconsistently.
function Buttons:HookRangeIndicator()
    if not ActionButton_UpdateRangeIndicator then return end

    hooksecurefunc("ActionButton_UpdateRangeIndicator", function(btn, checksRange, inRange)
        if not btn or not btn.Icon then return end
        btn.checksRange = checksRange
        btn.inRange = inRange
        Buttons:UpdateRangeAndUsable(btn, checksRange, inRange)
    end)

    -- Hook usability updates so mana/unusable state is also reflected
    if ActionButton_UpdateUsable then
        hooksecurefunc("ActionButton_UpdateUsable", function(btn)
            if not btn or not btn.Icon then return end
            Buttons:UpdateRangeAndUsable(btn, btn.checksRange or false, btn.inRange or false)
        end)
    end
end

function Buttons:UpdateRangeAndUsable(btn, checksRange, inRange)
    local icon = btn.Icon
    if not icon then return end

    local isUsable, notEnoughMana = IsUsableAction(btn.action)

    if isUsable then
        if checksRange and not inRange then
            local c = CONFIG.RANGE_OOR_COLOR
            icon:SetVertexColor(c.r, c.g, c.b, 1.0)
            icon:SetDesaturated(CONFIG.RANGE_OOR_DESATURATE)
        else
            icon:SetVertexColor(1.0, 1.0, 1.0, 1.0)
            icon:SetDesaturated(false)
        end
    else
        if notEnoughMana then
            local c = CONFIG.RANGE_OOM_COLOR
            icon:SetVertexColor(c.r, c.g, c.b, 1.0)
            icon:SetDesaturated(CONFIG.RANGE_OOM_DESATURATE)
        else
            local c = CONFIG.RANGE_NOT_USABLE_COLOR
            icon:SetVertexColor(c.r, c.g, c.b, 1.0)
            icon:SetDesaturated(CONFIG.RANGE_NOT_USABLE_DESATURATE)
        end
    end
end
