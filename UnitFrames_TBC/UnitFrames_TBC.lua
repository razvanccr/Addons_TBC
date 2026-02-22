-- UnitFrames_TBC.lua
-- Dragonflight-inspired player frame skin for TBC 2.4.3
-- Hooks the existing Blizzard PlayerFrame and applies Dragonflight art.

local TEX    = "Interface\\Addons\\UnitFrames_TBC\\Textures\\"
local TEX_UF = TEX .. "Unitframe\\"
local TEX_2X = TEX .. "Unitframe2x\\"

-- TBC power type numbers: 0=Mana, 1=Rage, 2=Focus, 3=Energy
local PLAYER_POWER_TEX = {
    [0] = TEX_UF .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana",
    [1] = TEX_UF .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Rage",
    [2] = TEX_UF .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Focus",
    [3] = TEX_UF .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Energy",
}

-- Safely hide a frame/texture (accepts global name string or object reference)
local function SafeHide(obj)
    if type(obj) == "string" then obj = _G[obj] end
    if obj and obj.Hide then obj:Hide() end
end

-- Safely clear and set a single anchor point
local function SafeAnchor(obj, ...)
    if obj and obj.ClearAllPoints then
        obj:ClearAllPoints()
        obj:SetPoint(...)
    end
end

-- ---------------------------------------------------------------
-- State tracking
-- ---------------------------------------------------------------
local playerBg        = nil   -- custom Dragonflight background texture
local playerDeco      = nil   -- corner embellishment texture
local restFlipbook    = nil   -- custom rest icon frame
local restFlipbookAnim = nil  -- its AnimationGroup
local initialized     = false

-- ---------------------------------------------------------------
-- Health / Mana bar texture updates
-- ---------------------------------------------------------------
local function UpdatePlayerHealthBar()
    local tex = TEX_UF .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Health"
    PlayerFrameHealthBar:GetStatusBarTexture():SetTexture(tex)
    PlayerFrameHealthBar:SetStatusBarColor(1, 1, 1, 1)
end

local function UpdatePlayerManaBar()
    local powerType = UnitPowerType("player")
    local tex = PLAYER_POWER_TEX[powerType] or PLAYER_POWER_TEX[0]
    PlayerFrameManaBar:GetStatusBarTexture():SetTexture(tex)
    PlayerFrameManaBar:SetStatusBarColor(1, 1, 1, 1)
end

-- ---------------------------------------------------------------
-- Rest flipbook animation (replaces Blizzard PlayerRestIcon / ZZZ)
-- Uses the Flipbook animation type available in the Anniversary client.
-- ---------------------------------------------------------------
local function CreateRestFlipbook()
    if restFlipbook then return end

    local f = CreateFrame("Frame", "UFT_RestFlipbook", PlayerFrame)
    f:SetSize(20, 20)
    f:SetPoint("CENTER", PlayerPortrait, "TOPRIGHT", -4, 4)
    f:SetFrameStrata("MEDIUM")
    f:SetFrameLevel(5)
    f:SetScale(1.2)
    f:Hide()

    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    tex:SetTexture(TEX .. "uiunitframerestingflipbook")
    tex:SetTexCoord(0, 7/8, 0, 7/8)

    local animGroup = tex:CreateAnimationGroup()
    local anim = animGroup:CreateAnimation("FlipBook")
    animGroup:SetLooping("REPEAT")
    anim:SetFlipBookFrameWidth(60)
    anim:SetFlipBookFrameHeight(60)
    anim:SetFlipBookRows(7)
    anim:SetFlipBookColumns(6)
    anim:SetFlipBookFrames(42)
    anim:SetDuration(1.5)

    restFlipbook    = f
    restFlipbookAnim = animGroup
end

-- ---------------------------------------------------------------
-- Combat / Resting status tint on the background texture
-- ---------------------------------------------------------------
local function UpdatePlayerStatus()
    if not playerBg then return end

    if PlayerFrame.onHateList or PlayerFrame.inCombat then
        playerBg:SetVertexColor(1.0, 0.0, 0.0, 1.0)
        if playerDeco then playerDeco:Hide() end
        if restFlipbook then restFlipbook:Hide(); restFlipbookAnim:Stop() end
    elseif IsResting() then
        playerBg:SetVertexColor(1.0, 0.88, 0.25, 1.0)
        if playerDeco then playerDeco:Show() end
        if restFlipbook then restFlipbook:Show(); restFlipbookAnim:Play() end
    else
        playerBg:SetVertexColor(1.0, 1.0, 1.0, 1.0)
        if playerDeco then playerDeco:Show() end
        if restFlipbook then restFlipbook:Hide(); restFlipbookAnim:Stop() end
    end
end

-- ---------------------------------------------------------------
-- One-time frame setup (runs on PLAYER_ENTERING_WORLD)
-- ---------------------------------------------------------------
local function SetupPlayerFrame()
    -- Hide the default Blizzard player frame art
    SafeHide(PlayerFrameTexture)
    SafeHide(PlayerFrameBackground)
    SafeHide("PlayerFrameVehicleTexture")

    -- ---- Portrait ----
    -- Center-anchored; -45.5, 6.5 is the exact CENTER equivalent of the
    -- DragonflightUI TOPLEFT+42,-15 in their 232x100 frame.
    SafeAnchor(PlayerPortrait, "CENTER", PlayerFrame, "CENTER", -45.5, 6.5)
    PlayerPortrait:SetDrawLayer("BACKGROUND", -1)
    PlayerPortrait:SetSize(57, 57)

    if PlayerHitIndicator then
        SafeAnchor(PlayerHitIndicator, "CENTER", PlayerPortrait, "CENTER", 0, 0)
    end

    -- ---- Health bar (reposition to Dragonflight layout) ----
    PlayerFrameHealthBar:ClearAllPoints()
    PlayerFrameHealthBar:SetPoint("CENTER", PlayerFrame, "CENTER", 46.95, 5.5)
    PlayerFrameHealthBar:SetSize(124, 20)

    -- ---- Mana / power bar ----
    PlayerFrameManaBar:ClearAllPoints()
    PlayerFrameManaBar:SetPoint("CENTER", PlayerFrame, "CENTER", 46.95, -10)
    PlayerFrameManaBar:SetSize(124, 10.5)

    -- ---- Dragonflight background texture ----
    -- The BLP has a circular alpha cutout for the portrait area,
    -- so the portrait shows through without needing AddMaskTexture.
    if not playerBg then
        playerBg = PlayerFrame:CreateTexture("UFT_PlayerBg", "BACKGROUND", nil, 1)
        playerBg:SetTexture(TEX_2X .. "ui-hud-unitframe-player-portraiton-2x")
        playerBg:SetTexCoord(0, 396/512, 0, 142/256)
        playerBg:SetSize(198, 71)
        playerBg:SetPoint("CENTER", PlayerFrame, "CENTER", 16, 6.05)
    end

    -- ---- Corner embellishment ----
    if not playerDeco then
        playerDeco = PlayerFrame:CreateTexture("UFT_PlayerDeco", "OVERLAY", nil, 5)
        playerDeco:SetTexture(TEX_2X .. "ui-hud-unitframe-player-portraiton-cornerembellishment-2x")
        playerDeco:SetTexCoord(0, 44/64, 0, 44/64)
        playerDeco:SetSize(22, 22)
        playerDeco:SetPoint("CENTER", PlayerFrame, "CENTER", -32 + 1.5, -9.5)
    end

    -- ---- Name & Level text ----
    SafeAnchor(PlayerName, "BOTTOMLEFT", PlayerFrameHealthBar, "TOPLEFT", 0, 1)

    SafeAnchor(PlayerLevelText, "BOTTOMRIGHT", PlayerFrameHealthBar, "TOPRIGHT", -5, 1)
    PlayerLevelText:SetHeight(12)

    -- ---- Health bar text anchors ----
    local dx = 5
    PlayerFrameHealthBarText:ClearAllPoints()
    PlayerFrameHealthBarText:SetPoint("CENTER", PlayerFrameHealthBar, "CENTER", 0, 0)

    PlayerFrameHealthBarTextLeft:ClearAllPoints()
    PlayerFrameHealthBarTextLeft:SetPoint("LEFT", PlayerFrameHealthBar, "LEFT", dx, 0)

    PlayerFrameHealthBarTextRight:ClearAllPoints()
    PlayerFrameHealthBarTextRight:SetPoint("RIGHT", PlayerFrameHealthBar, "RIGHT", -dx, 0)

    -- ---- Mana bar text anchors ----
    local dy = -0.75
    PlayerFrameManaBarText:ClearAllPoints()
    PlayerFrameManaBarText:SetPoint("CENTER", PlayerFrameManaBar, "CENTER", 0, dy)

    PlayerFrameManaBarTextLeft:ClearAllPoints()
    PlayerFrameManaBarTextLeft:SetPoint("LEFT", PlayerFrameManaBar, "LEFT", dx, dy)

    PlayerFrameManaBarTextRight:ClearAllPoints()
    PlayerFrameManaBarTextRight:SetPoint("RIGHT", PlayerFrameManaBar, "RIGHT", -dx, dy)

    -- ---- Status indicators ----
    if PlayerPVPIcon then
        PlayerPVPIcon:ClearAllPoints()
        PlayerPVPIcon:SetPoint("LEFT", PlayerPortrait, "LEFT", -22, -18)
    end

    if PlayerAttackIcon then
        PlayerAttackIcon:ClearAllPoints()
        PlayerAttackIcon:SetPoint("BOTTOMRIGHT", PlayerPortrait, "BOTTOMRIGHT", -3, 0)
        PlayerAttackIcon:SetSize(16, 16)
    end

    if PlayerLeaderIcon then
        PlayerLeaderIcon:ClearAllPoints()
        PlayerLeaderIcon:SetPoint("BOTTOMRIGHT", PlayerPortrait, "TOPLEFT", 10, -10)
    end

    -- Hide ALL Blizzard status/combat/rest animations. These are anchored to
    -- the old portrait position and appear misaligned after repositioning.
    -- Our flipbook + vertex-color tinting replace them.
    SafeHide(PlayerStatusTexture)   -- main animated ring (gold=rest, red=combat)
    SafeHide(PlayerStatusGlow)
    SafeHide(PlayerRestGlow)
    SafeHide(PlayerRestIcon)        -- replaced by our flipbook
    SafeHide(PlayerAttackGlow)
    SafeHide(PlayerAttackBackground)

    -- ---- Rest flipbook (created once, anchored to portrait) ----
    CreateRestFlipbook()

    -- ---- Apply bar textures ----
    UpdatePlayerHealthBar()
    UpdatePlayerManaBar()
    UpdatePlayerStatus()

    initialized = true
end

-- ---------------------------------------------------------------
-- Event registration
-- ---------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("ZONE_CHANGED")
eventFrame:RegisterEvent("ZONE_CHANGED_INDOORS")
eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        SetupPlayerFrame()
    elseif initialized then
        -- Zone change can flip rest state; only need a status refresh
        UpdatePlayerStatus()
    end
end)

-- ---------------------------------------------------------------
-- Hook Blizzard update functions to keep textures correct
-- ---------------------------------------------------------------

-- Health bar value or state changes
PlayerFrameHealthBar:HookScript("OnValueChanged", function()
    UpdatePlayerHealthBar()
end)
PlayerFrameHealthBar:HookScript("OnEvent", function()
    UpdatePlayerHealthBar()
end)
PlayerFrame:HookScript("OnEvent", function()
    if initialized then
        -- Health already covered by PlayerFrameHealthBar:OnValueChanged
        UpdatePlayerStatus()
    end
end)

-- Power type changes (druid shift, etc.)
hooksecurefunc("UnitFrameManaBar_UpdateType", function(manaBar)
    if manaBar == PlayerFrameManaBar and initialized then
        UpdatePlayerManaBar()
    end
end)

-- Status changes (combat enter/leave, rest state)
hooksecurefunc("PlayerFrame_UpdateStatus", function()
    if initialized then
        UpdatePlayerStatus()
        -- Suppress every frame PlayerFrame_UpdateStatus can Show()
        SafeHide(PlayerStatusTexture)
        SafeHide(PlayerStatusGlow)
        SafeHide(PlayerRestGlow)
        SafeHide(PlayerRestIcon)
        SafeHide(PlayerAttackGlow)
        SafeHide(PlayerAttackBackground)
    end
end)

-- Belt-and-suspenders: hook Show() so Blizzard can never re-show them via
-- any other code path. Full list sourced from PlayerFrame_UpdateStatus.
local function HookHide(frame)
    if frame then
        hooksecurefunc(frame, "Show", function() frame:Hide() end)
    end
end
HookHide(PlayerStatusTexture)
HookHide(PlayerStatusGlow)
HookHide(PlayerRestGlow)
HookHide(PlayerRestIcon)
HookHide(PlayerAttackGlow)
HookHide(PlayerAttackBackground)

-- Player frame art refresh (e.g. vehicle exit)
if PlayerFrame_ToPlayerArt then
    hooksecurefunc("PlayerFrame_ToPlayerArt", function()
        if initialized then
            SetupPlayerFrame()
        end
    end)
end

-- PVP status
if PlayerFrame_UpdatePvPStatus then
    hooksecurefunc("PlayerFrame_UpdatePvPStatus", function()
        -- Keep PVP icon at our custom position
        if initialized and PlayerPVPIcon then
            PlayerPVPIcon:ClearAllPoints()
            PlayerPVPIcon:SetPoint("LEFT", PlayerPortrait, "LEFT", -22, -18)
        end
    end)
end
